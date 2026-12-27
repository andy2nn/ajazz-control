import Foundation
final class Emulator: FeaturePort {
    var sensor = Radio.padded([0xd3,0,0,0,0,0,0,0x2c,0,1,4])
    var levels = Radio.padded([0xd4,0,2,8,0,0,0,0x2b])
    var ignore = false
    var identity: [UInt8] = [143,219,6]
    var writes = [[UInt8]]()
    var selected: UInt8 = 0
    var last: UInt8 = 0
    init() {
        let list: [UInt8] = [144,1,32,3,176,4,64,6,96,9,128,12,106,24,16,164]
        levels.replaceSubrange(8..<40,with:list+list)
        levels[63] = 255
        sensor[52] = 1
    }
    func send(_ data: [UInt8]) throws {
        precondition(data.count == 64)
        last = data[0]
        switch last {
        case 0xf6: precondition(data == Radio.padded([246,5]))
        case 0xf7,0xfc: break
        case 0x8f,0xd3,0xd4:
            selected = last
            precondition(data[7] == 255-last)
        case 0x54,0x53:
            precondition(data.prefix(8).reduce(0,&+) == 255)
            writes.append(data)
            if !ignore {
                if last == 0x54 {
                    levels = data; levels[0] = 0xd4; levels[7] = 0x2b
                } else {
                    sensor = data; sensor[0] = 0xd3; sensor[7] = 0x2c
                }
            }
        default: fatalError("Unexpected opcode")
        }
    }
    func receive() throws -> [UInt8] {
        if last == 0xf7 { return Radio.padded([1,0,72,1,0,1,2]) }
        precondition(last == 0xfc)
        if selected == 0x8f { return Radio.padded(identity) }
        return selected == 0xd3 ? sensor : levels
    }
}
let device = Emulator()
let r = Radio(port:device,pause:{_ in})
let original = try r.read()
for invalid in [0,49,51,1249,42001,65535,-50] {
    precondition((try? original.plan(.dpi(invalid))) == nil)
}
for invalid in [0,126,999,16000,-1000] {
    precondition((try? original.plan(.rate(invalid))) == nil)
}
for value in [50,1250,42000] {
    let plan = try original.plan(.dpi(value))
    var expected = device.levels
    expected[0] = 84; expected[7] = 161
    for i in [12,28] { expected[i] = UInt8(value%256); expected[i+1] = UInt8(value/256) }
    precondition(plan.packet == expected)
}
for (rate,code) in [(125,8),(250,4),(500,2),(2000,132),(4000,130),(8000,129)] {
    var expected = device.sensor
    expected[0] = 83; expected[7] = 172; expected[9] = UInt8(code)
    let plan = try original.plan(.rate(rate))
    precondition(plan.packet == expected)
}
for (offset,byte) in [(1,1),(2,8),(3,0),(3,9),(7,0)] {
    var bad = device.levels; bad[offset] = UInt8(byte)
    precondition((try? MouseState(id:1755,sensor:device.sensor,stages:bad)) == nil)
}
precondition((try? r.apply(.dpi(1250),token:"expired",backup:{_ in})) == nil)
precondition((try? r.apply(.dpi(1250),token:original.token,backup:{_ in throw Failure("disk")})) == nil)
precondition(device.writes.isEmpty)
for (forward,back) in [(Change.dpi(1250),Change.dpi(1200)),(.rate(500),.rate(1000))] {
    let next = try r.apply(forward,token:original.token,backup:{precondition($0 == original)})
    let restored = try r.apply(back,token:next.token,backup:{_ in})
    precondition(restored == original)
}
device.ignore = true
precondition((try? r.apply(.rate(500),token:original.token,backup:{_ in})) == nil)
precondition(device.writes.count == 5)
print("Byte vectors, boundaries, stale data, backup failure, rollback, rejected write: passed")

func checkHistory() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at:dir) }
    try Radio.backup(original,in:dir)
    try Data("{}".utf8).write(to:dir.appendingPathComponent("AJ159-invalid.json"))
    let entries = try Radio.history(in:dir,profile:original.profile,slot:original.slot)
    precondition(entries.count == 1 && entries[0]["dpi"] == 1200 && entries[0]["rate"] == 1000)
    precondition(entries[0]["token"] == nil)
    let wrong = try Radio.history(in:dir,profile:original.profile,slot:original.slot+1)
    precondition(wrong.isEmpty)
}
try checkHistory()
print("Validated backup history and slot isolation passed")

device.identity = [143,60,7] // 1852, AJ179 APEX
precondition(Radio.models[1852] == "AJ179 APEX")
precondition((try? r.read()) == nil && device.selected == 0x8f)
precondition((try? r.apply(.rate(500),token:original.token,backup:{_ in})) == nil)
precondition(device.writes.count == 5 && device.selected == 0x8f)
print("Non-target radio ID blocked before reading settings or writing")
