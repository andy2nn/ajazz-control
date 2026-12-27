import UniformTypeIdentifiers
import Cocoa
import ImageIO
import FlutterMacOS

private let worker = DispatchQueue(label: "ajazz.control.hid")

private func profiles() throws -> URL {
    let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                          appropriateFor: nil, create: true)
    return dir.appendingPathComponent("ajazz-profiles-v1.json")
}

private func performOperation(_ call: FlutterMethodCall, progress: (Int)->Void) throws -> Any? {
    switch call.method {
    case "status": return try Radio.inspect()
    case "telemetry": return try Apex.read()
    case "applyDpi", "applyRate":
        guard let args = call.arguments as? [String:Any], let token = args["token"] as? String,
              let value = args["value"] as? Int else { throw Failure("Проверьте выбранное значение") }
        let change: Change = call.method == "applyDpi" ? .dpi(value) : .rate(value)
        let dir = try profiles().deletingLastPathComponent().appendingPathComponent("Backups")
        return try HIDPort.connect(.dock) { port in
            try Radio(port:port).apply(change,token:token) { try Radio.backup($0,in:dir) }.info
        }
    case "display":
        guard let args = call.arguments as? [String:Any], let slot = args["slot"] as? Int,
              let rgba = args["rgba"] as? FlutterStandardTypedData else { throw Failure("Нет кадра") }
        let frame = try DockFrame(slot:slot,rgba:Array(rgba.data))
        try HIDPort.connect(.dock) { port in
            guard try Radio(port:port).identify() == 1755 else { throw Failure("Другая модель мыши") }
            try frame.transfer(to:port,progress:progress)
        }
        return frame.count
    case "syncClock":
        return try HIDPort.connect(.dock) { port -> Int64 in
            let now = Date()
            try Apex(port:port).clock(now)
            return Int64(now.timeIntervalSince1970 * 1000)
        }
    case "history":
        guard let args = call.arguments as? [String:Any], let profile = args["profile"] as? Int,
              let slot = args["slot"] as? Int else { throw Failure("Не выбрана ступень") }
        let dir = try profiles().deletingLastPathComponent().appendingPathComponent("Backups")
        return try Radio.history(in:dir,profile:profile,slot:slot)
    case "load":
        let url = try profiles()
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try String(contentsOf: url, encoding: .utf8)
    case "save":
        guard let json = call.arguments as? String else { throw Failure("Ошибка профиля") }
        try json.write(to: profiles(), atomically: true, encoding: .utf8)
        return nil
    default: return FlutterMethodNotImplemented
    }
}

class MainFlutterWindow: NSWindow {
    override func awakeFromNib() {
        appearance = NSAppearance(named: .darkAqua)
        let controller = FlutterViewController()
        contentViewController = controller
        contentMinSize = NSSize(width: 720, height: 500)
        setContentSize(NSSize(width: 1080, height: 720))
        center()
        RegisterGeneratedPlugins(registry: controller)
        let channel = FlutterMethodChannel(name: "ajazz/control", binaryMessenger: controller.engine.binaryMessenger)
        channel.setMethodCallHandler { call, result in
            if call.method == "exportFrames" {
                guard let args = call.arguments as? [String:Any], let delays = args["ms"] as? [Int],
                      let frames = args["frames"] as? FlutterStandardTypedData else {
                    result(FlutterError(code:"export",message:"Ошибка кадров",details:nil)); return
                }
                let panel = NSSavePanel()
                panel.allowedContentTypes = delays.count > 1 ? [.gif] : [.png]
                panel.nameFieldStringValue = delays.count > 1 ? "AJAZZ.gif" : "AJAZZ.png"
                panel.begin { response in
                    guard response == .OK, let url = panel.url else { result(false);return }
                    worker.async {
                        do {
                            let file = try DockMedia.encode(frames.data,delays:delays)
                            try file.write(to:url,options:.atomic)
                            DispatchQueue.main.async { result(true) }
                        } catch {
                            DispatchQueue.main.async { result(FlutterError(code:"export",message:error.localizedDescription,details:nil)) }
                        }
                    }
                }
                return
            }
            if call.method == "pick" {
                let panel = NSOpenPanel()
                panel.allowedContentTypes = [.png, .gif, .jpeg, .webP, .bmp, .heic, .tiff]
                panel.canChooseDirectories = false
                panel.begin { response in
                    guard response == .OK, let url = panel.url else { result(nil); return }
                    do {
                        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                              size <= 16*1024*1024 else { throw Failure("Лимит файла — 16 МБ") }
                        let data = try Data(contentsOf:url)
                        let convert = ["tiff","tif","heic","heif"].contains(url.pathExtension.lowercased())
                        result(FlutterStandardTypedData(bytes:convert ? try DockMedia.decodeStill(data) : data))
                    } catch { result(FlutterError(code:"file", message:error.localizedDescription, details:nil)) }
                }
                return
            }
            worker.async {
                let value: Any?
                do { value = try performOperation(call) { sent in
                    DispatchQueue.main.async { channel.invokeMethod("displayProgress",arguments:sent) }
                } }
                catch { value = FlutterError(code:"operation", message:error.localizedDescription, details:nil) }
                DispatchQueue.main.async { result(value) }
            }
        }
        super.awakeFromNib()
    }
}
