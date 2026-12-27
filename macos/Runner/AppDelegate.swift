import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  static func main() {
    if CommandLine.arguments.contains("--list-devices") {
      let devices = Discovery.list().map { $0.filter { $0.key != "id" } }
      if let json = try? JSONSerialization.data(withJSONObject:devices,options:[.sortedKeys]) {
        print(String(decoding:json,as:UTF8.self))
        exit(0)
      }
      exit(1)
    }
    if CommandLine.arguments.contains("--dock-version") {
      do {
        print(try HIDPort.connect(.dock) { try Apex(port: $0).displayVersions() })
        exit(0)
      } catch { print(error.localizedDescription); exit(1) }
    }
    if CommandLine.arguments.contains("--battery-check") {
      do {
        for i in 0..<4 {
          if i > 0 { Thread.sleep(forTimeInterval: 5) }
          let sample = try Apex.read()
          print(ISO8601DateFormatter.string(from:Date(), timeZone:.current, formatOptions:[.withInternetDateTime]),sample)
        }
        exit(0)
      } catch { print(error.localizedDescription); exit(1) }
    }
    if CommandLine.arguments.contains("--diagnose") {
      do { var status = try Radio.inspect()
        if var mouse = status["mouse"] as? [String:Any] {
          mouse.removeValue(forKey:"token")
          status["mouse"] = mouse
        }
        print(status)
        exit(status["mouse"] == nil ? 1 : 0) }
      catch { print(error.localizedDescription); exit(1) }
    }
    _ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
