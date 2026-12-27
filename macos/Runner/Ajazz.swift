import Foundation
import IOKit
import IOKit.hid

struct Failure: LocalizedError {
    let errorDescription: String?
    init(_ reason: String) { errorDescription = reason }
}

protocol FeaturePort {
    func send(_ bytes: [UInt8]) throws
    func receive() throws -> [UInt8]
}

struct Target {
    let vendor, product, page, usage, size: Int
    static let dock = Target(vendor: 0x3151, product: 0x5007, page: 0xffff, usage: 2, size: 64)
}

struct HIDPort: FeaturePort {
    let device: IOHIDDevice
    let size: Int

    static func connect<T>(_ target: Target, selected: String? = nil, action: (HIDPort) throws -> T) throws -> T {
        let manager = IOHIDManagerCreate(nil, 0)
        let match = ["VendorID":target.vendor, "ProductID":target.product,
                     "PrimaryUsagePage":target.page, "PrimaryUsage":target.usage]
        IOHIDManagerSetDeviceMatching(manager, match as CFDictionary)
        guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
              let device = devices.first else { throw Failure("Док 3151:5007 не найден. Проверьте USB.") }
        guard devices.count == 1, Discovery.matchesDock(device),
              selected == nil || selected == Discovery.key(device)
        else { throw Failure("Устройство изменилось или подключено несколько доков. Обновите список.") }
        try check(IOHIDDeviceOpen(device, 0), "Открытие HID")
        defer { IOHIDDeviceClose(device, 0) }
        return try action(HIDPort(device: device, size: target.size))
    }

    static func check(_ code: IOReturn, _ step: String) throws {
        if code != kIOReturnSuccess {
            throw Failure(step + String(format: " • IOKit 0x%08X", code))
        }
    }

    func send(_ bytes: [UInt8]) throws {
        guard bytes.count == size else { throw Failure("Неверная длина команды") }
        try Self.check(IOHIDDeviceSetReport(device, kIOHIDReportTypeFeature, 0, bytes, size), "SET_FEATURE")
    }

    func receive() throws -> [UInt8] {
        var length = size
        var data = [UInt8](repeating: 0, count: size)
        try Self.check(IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, 0, &data, &length), "GET_FEATURE")
        guard length == size else { throw Failure("Короткий ответ HID: \(length)") }
        return data
    }
}

struct Apex {
    let port: FeaturePort

    func status() throws -> [UInt8] {
        try port.send([0xf7] + Array(repeating: 0, count: 63))
        Thread.sleep(forTimeInterval: 0.05)
        return try port.receive()
    }

    func clock(_ now: Date) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let year = calendar.component(.year, from: now)
        var bytes = [UInt8](repeating: 0, count: 64)
        bytes[0] = 0x28
        bytes[7] = 0xd7
        bytes[8] = UInt8(year >> 8)
        bytes[9] = UInt8(truncatingIfNeeded: year)
        for (i, field) in [Calendar.Component.month, .day, .hour, .minute, .second].enumerated() {
            bytes[10+i] = UInt8(calendar.component(field, from: now))
        }
        try port.send(bytes)
    }
}

enum ReadCommand: UInt8 { case profile = 0x85, options = 0xd3, stages = 0xd4, buttons = 0xd0 }

extension Apex {
    func query(_ command: ReadCommand, profile: UInt8 = 0) throws -> [UInt8] {
        var request = [UInt8](repeating: 0, count: 64)
        request[0] = command.rawValue
        request[1] = profile
        request[7] = ~(request[0] &+ profile)
        try port.send(request)
        Thread.sleep(forTimeInterval: 0.08)
        return try port.receive()
    }
}

extension Apex {
    static func parse(_ frame: [UInt8]) throws -> [String:Any] {
        guard frame.count == 64, frame[0] <= 1, frame[1] == 0,
              frame[2] <= 100, frame[3] <= 1, frame[4] <= 1, frame[5] <= 1 else {
            throw Failure("Некорректный кадр телеметрии")
        }
        // F7[4] indicates lost RF link. The last battery value may still be present.
        let ready = frame[4] == 0 && frame[5] == 1
        var result: [String:Any] = ["ready": ready, "header": frame.prefix(8).map {
            String(format: "%02X", $0)
        }.joined(separator: " ")]
        if ready && frame[2] > 0 { result["charge"] = Int(frame[2]) }
        return result
    }

    func telemetry() throws -> [String:Any] {
        let first = try status()
        if let result = try? Self.parse(first), result["charge"] != nil {
            if first[0] == 0 { return result }
            Thread.sleep(forTimeInterval: 0.1)
            let next = try port.receive()
            if next.prefix(7) == first.prefix(7) { return result }
        }
        // Re-request a fresh status instead of reading the same buffer after a delay.
        Thread.sleep(forTimeInterval: 0.12)
        let retry = try status()
        let result = try Self.parse(retry)
        if retry[0] == 1 && result["charge"] != nil {
            Thread.sleep(forTimeInterval: 0.1)
            guard try port.receive().prefix(7) == retry.prefix(7) else {
                throw Failure("Нестабильная телеметрия")
            }
        }
        return result
    }

    static func read(selected: String? = nil) throws -> [String:Any] {
        try HIDPort.connect(.dock,selected:selected) { try Apex(port: $0).telemetry() }
    }
}

extension Apex {
    // Official APEX dangle_3950b GETOLED_VERSION. Both fields are little-endian.
    func displayVersions() throws -> (oled: Int, flash: Int) {
        var request = [UInt8](repeating: 0, count: 64)
        request[0] = 0xad
        request[7] = ~request[0]
        try port.send(request)
        Thread.sleep(forTimeInterval: 0.05)
        let reply = try port.receive()
        guard reply.count == 64, reply[0] == 0xad, reply != request else {
            throw Failure("Нет ответа о версии дисплея")
        }
        return (Int(reply[2])*256 + Int(reply[1]), Int(reply[4])*256 + Int(reply[3]))
    }
}

// Passive inventory. Device names and the catalog are hints only. They never
// grant access to a feature report. Do not retain serial numbers or BT addresses.
struct MouseInterface {
    let key: String
    let vid, pid, location: Int
    let product, manufacturer, transport: String
    let pointer, control: Bool

    var pair: String { String(format: "%04X:%04X", vid, pid) }
    var family: String? {
        switch (vid, pid) {
        case (0x3151, 0x5007), (0x3151, 0x4027): return "AJAZZ APEX"
        case (0x3151, 0x5008), (0x3151, 0x4026), (0x3151, 0x402d),
             (0x248a, 0x5c2e), (0x248a, 0x5d2e), (0x248a, 0x5e2e),
             (0x248a, 0x5c2f): return "Серия AJ"
        case (0x3554, 0xf500), (0x3554, 0xf501), (0x3554, 0xf564),
             (0x3554, 0xf567), (0x3554, 0xf545), (0x3554, 0xf547),
             (0x3554, 0xf5d5): return "Серия AJ199"
        default: return nil
        }
    }

    var branded: Bool {
        let text = (manufacturer + " " + product).uppercased()
        return text.contains("AJAZZ") || text.contains("A-JAZZ") || text.contains("黑爵")
    }
    var modelName: String? {
        let text = product.uppercased()
        guard let range = text.range(of: #"\bAJ[ -]?[0-9]{2,4}[A-Z]?(?:[ -](?:APEX|PRO|MAX|MC|TITAN|V[0-9]+|ULTRA|SE|PLUS|LITE))*\b"#,
                                     options: .regularExpression) else { return nil }
        return String(text[range])
    }

    static func inventory(_ interfaces: [MouseInterface]) -> [[String:Any]] {
        let groups = Dictionary(grouping: interfaces) { item in
            item.location > 0 && item.transport == "USB"
                ? "\(item.pair)-\(item.location)" : item.key
        }
        let controls = interfaces.filter(\.control).count
        let rows: [[String:Any]] = groups.values.compactMap { group in
            let members = group.sorted { $0.key < $1.key }
            let controller = members.first(where: \.control)
            let pointer = members.first(where: \.pointer)
            guard let primary = controller ?? pointer else { return nil }
            let branded = members.contains(where: \.branded)
            let model = members.compactMap(\.modelName).first
            guard branded || primary.family != nil || model != nil else { return nil }
            let available = controller != nil && controls == 1
            let name = model ?? (controller != nil ? "AJAZZ 2.4G 8K" :
                (branded && !primary.product.isEmpty ? primary.product : primary.family ?? "Мышь AJAZZ"))
            return ["id":primary.key, "name":name, "pair":primary.pair, "transport":primary.transport,
                    "supported":available, "tentative":!branded,
                    "ambiguous":controller != nil && !available,
                    "family":primary.family ?? ""]
        }
        return rows.sorted {
            if ($0["supported"] as? Bool) != ($1["supported"] as? Bool) { return $0["supported"] as? Bool == true }
            return ($0["id"] as? String ?? "") < ($1["id"] as? String ?? "")
        }
    }
}

enum Discovery {
    static func key(_ device: IOHIDDevice) -> String? {
        var entry: UInt64 = 0
        guard IORegistryEntryGetRegistryEntryID(IOHIDDeviceGetService(device), &entry) == KERN_SUCCESS,
              entry != 0 else { return nil }
        return String(entry)
    }

    static func matchesDock(_ device: IOHIDDevice) -> Bool {
        let t = Target.dock
        func field(_ key: String) -> Any? { IOHIDDeviceGetProperty(device, key as CFString) }
        return field("VendorID") as? Int == t.vendor && field("ProductID") as? Int == t.product
            && field("PrimaryUsagePage") as? Int == t.page && field("PrimaryUsage") as? Int == t.usage
            && field("MaxFeatureReportSize") as? Int == t.size
            && field("Product") as? String == "AJAZZ 2.4G 8K"
            && field("ReportDescriptor") as? Data == Data([6,255,255,9,2,161,1,9,2,21,128,37,127,149,64,117,8,177,2,192])
    }

    static func list() -> [[String:Any]] {
        let manager = IOHIDManagerCreate(nil, 0)
        let dock = Target.dock
        let filters = [
            ["DeviceUsagePage":1,"DeviceUsage":2],
            ["PrimaryUsagePage":1,"PrimaryUsage":2],
            ["VendorID":dock.vendor,"ProductID":dock.product,
             "PrimaryUsagePage":dock.page,"PrimaryUsage":dock.usage]
        ]
        IOHIDManagerSetDeviceMatchingMultiple(manager, filters as CFArray)
        let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> ?? []
        let inputs: [MouseInterface] = devices.compactMap { device in
            guard let id = key(device) else { return nil }
            func number(_ k: String) -> Int { IOHIDDeviceGetProperty(device,k as CFString) as? Int ?? 0 }
            func text(_ k: String) -> String {
                let s = IOHIDDeviceGetProperty(device,k as CFString) as? String ?? ""
                return String(s.prefix(80)).components(separatedBy:.controlCharacters).joined().trimmingCharacters(in:.whitespaces)
            }
            return MouseInterface(key:id, vid:number("VendorID"), pid:number("ProductID"),
                location:number("LocationID"), product:text("Product"), manufacturer:text("Manufacturer"),
                transport:text("Transport"), pointer:IOHIDDeviceConformsTo(device,1,2), control:matchesDock(device))
        }
        return MouseInterface.inventory(inputs)
    }
}
