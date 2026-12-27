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
    func selected() throws -> String {
        guard let args = call.arguments as? [String:Any], let key = args["device"] as? String,
              !key.isEmpty else { throw Failure("Выберите устройство") }
        return key
    }
    switch call.method {
    case "devices": return Discovery.list()
    case "status": return try Radio.inspect(selected:selected())
    case "telemetry": return try Apex.read(selected:selected())
    case "applyDpi", "applyRate":
        guard let args = call.arguments as? [String:Any], let token = args["token"] as? String,
              let value = args["value"] as? Int else { throw Failure("Проверьте выбранное значение") }
        let change: Change = call.method == "applyDpi" ? .dpi(value) : .rate(value)
        let dir = try profiles().deletingLastPathComponent().appendingPathComponent("Backups")
        return try HIDPort.connect(.dock,selected:selected()) { port in
            try Radio(port:port).apply(change,token:token) { try Radio.backup($0,in:dir) }.info
        }
    case "display":
        guard let args = call.arguments as? [String:Any], let slot = args["slot"] as? Int,
              let rgba = args["rgba"] as? FlutterStandardTypedData else { throw Failure("Нет кадра") }
        let frame = try DockFrame(slot:slot,rgba:Array(rgba.data))
        try HIDPort.connect(.dock,selected:selected()) { port in
            guard try Radio(port:port).identify() == 1755 else { throw Failure("Другая модель мыши") }
            try frame.transfer(to:port,progress:progress)
        }
        return frame.count
    case "syncClock":
        return try HIDPort.connect(.dock,selected:selected()) { port -> Int64 in
            guard try Radio(port:port).identify() == 1755 else { throw Failure("Другая модель мыши") }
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
            if call.method == "language" || call.method == "setLanguage" {
                if call.method == "setLanguage" {
                    guard let code = call.arguments as? String, ["ru","en","zh"].contains(code) else {
                        result(FlutterError(code:"language",message:"Invalid language",details:nil)); return
                    }
                    UserDefaults.standard.set(code,forKey:"interfaceLanguage")
                }
                let code = UserDefaults.standard.string(forKey:"interfaceLanguage") ?? "ru"
                AppMenu.update(code)
                result(call.method == "language" ? code : nil)
                return
            }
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

// Only labels belonging to the app's MainMenu.xib are changed. System services
// and the contents of file panels follow the user's macOS language.
private enum AppMenu {
    static let labels: [(String,String,String)] = [
        ("About AJAZZ Control","Об AJAZZ Control","关于 AJAZZ Control"),
        ("Services","Службы","服务"),
        ("Hide AJAZZ Control","Скрыть AJAZZ Control","隐藏 AJAZZ Control"),
        ("Hide Others","Скрыть остальные","隐藏其他"),
        ("Show All","Показать все","全部显示"),
        ("Quit AJAZZ Control","Завершить AJAZZ Control","退出 AJAZZ Control"),
        ("Edit","Правка","编辑"),
        ("Undo","Отменить","撤销"),("Redo","Повторить","重做"),
        ("Cut","Вырезать","剪切"),("Copy","Скопировать","拷贝"),
        ("Paste","Вставить","粘贴"),("Delete","Удалить","删除"),
        ("Paste and Match Style","Вставить с согласованием стиля","粘贴并匹配样式"),
        ("Select All","Выбрать всё","全选"),
        ("Find","Поиск","查找"),("Find…","Найти…","查找…"),
        ("Find and Replace…","Найти и заменить…","查找和替换…"),
        ("Find Next","Найти далее","查找下一个"),("Find Previous","Найти предыдущее","查找上一个"),
        ("Use Selection for Find","Искать выделенное","使用所选内容查找"),
        ("Jump to Selection","Перейти к выделенному","跳到所选内容"),
        ("Spelling and Grammar","Правописание и грамматика","拼写和语法"),
        ("Show Spelling and Grammar","Показать правописание и грамматику","显示拼写和语法"),
        ("Check Document Now","Проверить документ","立即检查文稿"),
        ("Check Spelling While Typing","Проверять при вводе","键入时检查拼写"),
        ("Check Grammar With Spelling","Проверять грамматику","随拼写检查语法"),
        ("Correct Spelling Automatically","Исправлять автоматически","自动纠正拼写"),
        ("Substitutions","Замены","替换"),("Show Substitutions","Показать замены","显示替换"),
        ("Smart Copy/Paste","Умное копирование и вставка","智能拷贝和粘贴"),
        ("Smart Quotes","Умные кавычки","智能引号"),("Smart Dashes","Умные тире","智能破折号"),
        ("Smart Links","Умные ссылки","智能链接"),("Data Detectors","Распознавание данных","数据检测器"),
        ("Text Replacement","Замена текста","文本替换"),
        ("Transformations","Преобразования","转换"),
        ("Make Upper Case","В верхний регистр","转为大写"),
        ("Make Lower Case","В нижний регистр","转为小写"),
        ("Capitalize","С прописной буквы","首字母大写"),
        ("Speech","Речь","语音"),("Start Speaking","Начать озвучивание","开始朗读"),
        ("Stop Speaking","Остановить озвучивание","停止朗读"),
        ("View","Вид","显示"),("Enter Full Screen","На весь экран","进入全屏幕"),
        ("Exit Full Screen","Выйти из полноэкранного режима","退出全屏幕"),
        ("Window","Окно","窗口"),("Minimize","Свернуть","最小化"),
        ("Zoom","Изменить масштаб","缩放"),("Bring All to Front","Все окна на передний план","前置全部窗口"),
        ("Help","Справка","帮助")
    ]

    @MainActor static func update(_ code: String) {
        func visit(_ menu: NSMenu) {
            for item in menu.items {
                if item.title == "Preferences…" && item.action == nil { item.isHidden = true }
                let name = item.title.replacingOccurrences(of:"APP_NAME",with:"AJAZZ Control")
                if let row = labels.first(where: { $0.0 == name || $0.1 == name || $0.2 == name }) {
                    item.title = code == "en" ? row.0 : code == "zh" ? row.2 : row.1
                    item.submenu?.title = item.title
                    if row.0 == "Services" { continue }
                }
                if let child = item.submenu { visit(child) }
            }
        }
        if let root = NSApp.mainMenu { visit(root) }
    }
}
