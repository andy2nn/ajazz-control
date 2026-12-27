import Foundation

struct Radio {
    let port: FeaturePort
    var pause: (Double) -> Void = { Thread.sleep(forTimeInterval: $0) }
    enum Query: UInt8 { case identity = 0x8f, sensor = 0xd3, dpi = 0xd4 }

    static func padded(_ bytes: [UInt8]) -> [UInt8] {
        bytes + [UInt8](repeating: 0, count: 64 - bytes.count)
    }
    static func stamped(_ bytes: [UInt8]) -> [UInt8] {
        var data = bytes
        data[7] = ~bytes.prefix(7).reduce(UInt8(0), &+)
        return data
    }
    func select() throws {
        try port.send(Self.padded([0xf6, 5]))
        pause(0.01)
    }
    func ready(_ index: Int) throws {
        for _ in 0..<5 {
            pause(0.1)
            try port.send(Self.padded([0xf7]))
            pause(0.01)
            let s = try port.receive()
            guard s.count == 64, s[0] <= 1, s[3] <= 1, s[4] <= 1, s[5] <= 1 else {
                throw Failure("Некорректный статус ресивера")
            }
            if s[4] == 0 && s[index] == 1 { return }
        }
        throw Failure("Мышь не ответила. Разбудите её и повторите чтение.")
    }
    func fetch(_ kind: Query, profile: UInt8 = 0) throws -> [UInt8] {
        guard profile < 8 else { throw Failure("Неизвестный профиль") }
        try ready(5)
        try port.send(Self.stamped(Self.padded([kind.rawValue, profile])))
        try ready(0)
        try port.send(Self.padded([0xfc]))
        pause(0.01)
        let data = try port.receive()
        guard data.count == 64, data.first == kind.rawValue else {
            throw Failure(String(format:"Нет ответа на %02X",kind.rawValue))
        }
        return data
    }
    // Model IDs observed in AJAZZ's receiver family. Labels are hints,
    // never a reason to run the AJ159 settings protocol on another model.
    static let models: [UInt32:String] = [
        1754:"AJ159 PRO", 1755:"AJ159 APEX", 2349:"AJ159 APEX",
        1851:"AJ179 PRO", 1852:"AJ179 APEX", 2360:"AJ179 APEX",
        2616:"AJ179 TITAN", 2070:"AJ139 V2 MAX"
    ]

    private func radioID() throws -> UInt32 {
        try select()
        let data = try fetch(.identity)
        return data[1...4].reversed().reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
    }
    func identify() throws -> UInt32 {
        let id = try radioID()
        guard id == 1755 else { throw Failure("Неизвестный ID мыши: \(id)") }
        return id
    }

}

enum Change {
    case dpi(Int), rate(Int)
}

struct MouseState: Equatable {
    static let codes: [Int:UInt8] = [125:8,250:4,500:2,1000:1,2000:132,4000:130,8000:129]
    let id: UInt32
    let sensor, stages: [UInt8]
    let rate: Int
    var profile: Int { Int(sensor[8]) }
    var slot: Int { Int(stages[2]) }
    var count: Int { Int(stages[3]) }
    func value(_ index: Int, y: Bool = false) -> Int {
        let start = (y ? 24 : 8) + index * 2
        return Int(stages[start]) + Int(stages[start+1]) * 256
    }
    static func allowed(_ dpi: Int) -> Bool { (50...42000).contains(dpi) && dpi % 50 == 0 }

    init(id: UInt32, sensor: [UInt8], stages: [UInt8]) throws {
        guard id == 1755, sensor.count == 64, stages.count == 64,
              sensor[0] == 0xd3, stages[0] == 0xd4, sensor[8] < 8,
              sensor[8] == stages[1], stages[3] > 0, stages[3] <= 8,
              stages[2] < stages[3],
              let hz = Self.codes.first(where: { $0.value == sensor[9] })?.key else {
            throw Failure("Неизвестная модель или повреждённые настройки. Запись заблокирована.")
        }
        // Read responses on 1755 echo the request checksum, even when the active slot is nonzero.
        for block in [sensor, stages] {
            let requestCheck = ~(block[0] &+ block[1])
            guard block[7] == requestCheck || block[7] == Radio.stamped(block)[7] else {
                throw Failure("Неизвестная контрольная сумма настроек")
            }
        }
        self.id = id
        self.sensor = sensor
        self.stages = stages
        self.rate = hz
        for i in 0..<count {
            guard Self.allowed(value(i)), Self.allowed(value(i,y:true)) else {
                throw Failure("Неизвестный формат осей DPI")
            }
        }
    }

    var token: String { Data(sensor + stages).base64EncodedString() }
    var info: [String:Any] {
        ["liftCode":Int(sensor[52]), "model":Int(id), "profile":profile, "slot":slot, "rate":rate,
         "dpi":value(slot), "vertical":value(slot,y:true),
         "levels":(0..<count).map { value($0) }, "token":token]
    }

    func plan(_ change: Change) throws -> (packet:[UInt8], expected:MouseState) {
        var a = sensor, b = stages
        var packet: [UInt8]
        switch change {
        case .dpi(let dpi):
            guard Self.allowed(dpi), value(slot) == value(slot,y:true), value(slot) != dpi else {
                throw Failure("Проверьте шаг 50 DPI, диапазон и совпадение осей.")
            }
            for offset in [8+slot*2,24+slot*2] {
                b[offset] = UInt8(truncatingIfNeeded:dpi)
                b[offset+1] = UInt8(dpi >> 8)
            }
            packet = b
            packet[0] = 0x54
        case .rate(let hz):
            guard let code = Self.codes[hz], hz != rate else { throw Failure("Проверьте частоту") }
            a[9] = code
            packet = a
            packet[0] = 0x53
        }
        return (Radio.stamped(packet), try MouseState(id:id,sensor:a,stages:b))
    }
}

extension Radio {
    func read() throws -> MouseState {
        try settings(for: identify())
    }
    private func settings(for id: UInt32) throws -> MouseState {
        guard id == 1755 else { throw Failure("Другая модель мыши") }
        let sensor = try fetch(.sensor)
        return try MouseState(id:id,sensor:sensor,stages:fetch(.dpi,profile:sensor[8]))
    }
    func apply(_ change: Change, token: String, backup: (MouseState) throws -> Void) throws -> MouseState {
        let before = try read()
        guard before.token == token else { throw Failure("Настройки изменились. Обновите данные и повторите.") }
        let plan = try before.plan(change)
        try backup(before)
        try ready(5)
        do {
            try port.send(plan.packet)
            pause(0.25)
            let after = try read()
            guard after == plan.expected else { throw Failure("Блоки не совпали с ожидаемыми.") }
            return after
        } catch {
            throw Failure("Результат записи не подтверждён. Обновите данные. " + error.localizedDescription)
        }
    }
    static func backup(_ state: MouseState, in dir: URL) throws {
        try FileManager.default.createDirectory(at: dir,withIntermediateDirectories:true)
        let file = dir.appendingPathComponent("AJ159-\(UUID().uuidString).json")
        try JSONSerialization.data(withJSONObject:state.info,options:[.prettyPrinted,.sortedKeys]).write(to:file,options:.atomic)
    }
}

extension Radio {
    static func inspect(selected: String? = nil) throws -> [String:Any] {
        try HIDPort.connect(.dock,selected:selected) { port in
            var info: [String:Any] = [:]
            do { info = try Apex(port:port).telemetry() }
            catch { info["telemetryError"] = error.localizedDescription }
            do {
                let radio = Radio(port:port)
                let id = try radio.radioID()
                info["radioID"] = Int(id)
                guard id == 1755 else {
                    if let hint = models[id] { info["modelHint"] = hint }
                    info["mouseError"] = "Настройки этой модели пока недоступны."
                    return info
                }
                info["mouse"] = try radio.settings(for:id).info
                info["ready"] = true
            } catch { info["mouseError"] = error.localizedDescription }
            return info
        }
    }
}

// Backups are untrusted. Only two validated scalars leave this reader.
// Never send archived blocks to the mouse.
extension Radio {
    static func history(in dir: URL, profile: Int, slot: Int) throws -> [[String:Int]] {
        let fs = FileManager.default
        guard fs.fileExists(atPath: dir.path) else { return [] }
        let keys: Set<URLResourceKey> = [.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey,.contentModificationDateKey]
        let urls = try fs.contentsOfDirectory(at: dir, includingPropertiesForKeys: Array(keys))
        let entries: [[String:Int]] = urls.compactMap { url in
            guard url.lastPathComponent.hasPrefix("AJ159-"), url.pathExtension == "json",
                  let attrs = try? url.resourceValues(forKeys: keys),
                  attrs.isRegularFile == true, attrs.isSymbolicLink == false,
                  let size = attrs.fileSize, size <= 16384,
                  let date = attrs.contentModificationDate,
                  let data = try? Data(contentsOf: url),
                  let item = try? JSONSerialization.jsonObject(with: data) as? [String:Any],
                  item["model"] as? Int == 1755, let token = item["token"] as? String,
                  let raw = Data(base64Encoded: token), raw.count == 128,
                  let state = try? MouseState(id:1755, sensor:Array(raw.prefix(64)), stages:Array(raw.suffix(64))),
                  state.profile == profile, state.slot == slot,
                  state.value(slot) == state.value(slot,y:true) else { return nil }
            return ["dpi":state.value(slot), "rate":state.rate,
                    "date":Int(date.timeIntervalSince1970 * 1000)]
        }
        return Array(entries.sorted { $0["date"]! > $1["date"]! }.prefix(50))
    }
}
