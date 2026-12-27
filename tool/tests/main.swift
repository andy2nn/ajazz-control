import Foundation
final class Mock: FeaturePort {
    var writes = [[UInt8]]()
    var response = Array(repeating: UInt8(0), count: 64)
    func send(_ bytes: [UInt8]) throws { writes.append(bytes) }
    func receive() throws -> [UInt8] { response }
}
let mock = Mock()
let protocolModel = Apex(port: mock)
mock.response.replaceSubrange(0..<7, with: [0,0,72,1,0,1,2])
let result = try protocolModel.telemetry()
precondition(result["charge"] as? Int == 72)
precondition(mock.writes == [[0xf7]+Array(repeating:0,count:63)])
for field in [0,1,2] {
    var bad = mock.response
    bad[field] = 255
    precondition((try? Apex.parse(bad)) == nil)
}
precondition((try? Apex.parse([0])) == nil)
let empty = try Apex.parse(Array(repeating:0,count:64))
precondition(empty["charge"] == nil && empty["ready"] as? Bool == false)
let calendar = Calendar(identifier:.gregorian)
try protocolModel.clock(calendar.date(from: DateComponents(year:2026,month:7,day:19,hour:15,minute:57,second:4))!)
let expected: [UInt8] = [40,0,0,0,0,0,0,215,7,234,7,19,15,57,4]
precondition(mock.writes.last == expected + Array(repeating:0,count:49))
print("Telemetry and RTC mock checks passed")

mock.response[0] = 1
let stable = try protocolModel.telemetry()
precondition(stable["charge"] as? Int == 72)
mock.response[5] = 0
let sleeping = try Apex.parse(mock.response)
precondition(sleeping["charge"] == nil && sleeping["ready"] as? Bool == false)
mock.response[5] = 1
mock.response[4] = 1
let stale = try protocolModel.telemetry()
precondition(stale["charge"] == nil && stale["ready"] as? Bool == false)
precondition(mock.writes.suffix(2).allSatisfy { $0[0] == 0xf7 })
mock.response[4] = 0
mock.response[2] = 0
let unknown = try Apex.parse(mock.response)
precondition(unknown["charge"] == nil)
mock.response[2] = 100
let full = try Apex.parse(mock.response)
precondition(full["charge"] as? Int == 100)
try protocolModel.clock(calendar.date(from:DateComponents(year:2028,month:2,day:29,hour:0,minute:0,second:0))!)
precondition(Array(mock.writes.last![8...14]) == [7,236,2,29,0,0,0])
print("Offline, stale cache, zero, 100%, midnight and leap day passed")
print("Local status variant passed")

let dockMock = Mock()
let dock = Apex(port: dockMock)
dockMock.response.replaceSubrange(0..<5, with: [0xad,4,1,0,0])
let versions = try dock.displayVersions()
precondition(versions == (260,0))
precondition(dockMock.writes == [[0xad,0,0,0,0,0,0,0x52]+Array(repeating:0,count:56)])
for invalid in [dockMock.writes[0], [0xad,4,1], Array(repeating: UInt8(0),count:64)] {
    dockMock.response = invalid
    let bad = try? dock.displayVersions()
    precondition(bad == nil)
}
print("Dock version query, echo and malformed responses passed")

func hid(_ key: String, _ product: String, vid: Int = 0x3151, pid: Int = 0x5007,
         port: Int = 1, pointer: Bool = true, dock: Bool = false, transport: String = "USB") -> MouseInterface {
    MouseInterface(key:key,vid:vid,pid:pid,location:port,product:product,manufacturer:"",
                   transport:transport,pointer:pointer,control:dock)
}
let usbMouse = hid("01","AJAZZ 2.4G 8K")
let config = hid("02","AJAZZ 2.4G 8K",pointer:false,dock:true)
let other = hid("03","AJAZZ AJ179 Pro",pid:0x5008,port:2)
let bt = hid("04","AJAZZ AJ999 MAX",vid:0,pid:0,port:0,transport:"Bluetooth")
let hidden = hid("05","Keyboard AJAZZ",pid:999,pointer:false)
let unrelated = hid("06","Mouse",pid:0x9234)
let inventory = MouseInterface.inventory([usbMouse,config,other,bt,hidden,unrelated])
precondition(inventory.count == 3)
precondition(inventory[0]["id"] as? String == "02" && inventory[0]["supported"] as? Bool == true)
precondition(inventory[1]["name"] as? String == "AJ179 PRO" && inventory[1]["supported"] as? Bool == false)
precondition(inventory[2]["name"] as? String == "AJ999 MAX" && inventory[2]["supported"] as? Bool == false)
let duplicate = hid("07","AJAZZ 2.4G 8K",port:3,pointer:false,dock:true)
precondition(MouseInterface.inventory([config,duplicate]).allSatisfy { $0["supported"] as? Bool == false })
precondition(MouseInterface.inventory([usbMouse])[0]["supported"] as? Bool == false)
let possible = hid("08","Mouse",vid:0x3554,pid:0xf564)
precondition(MouseInterface.inventory([possible])[0]["tentative"] as? Bool == true)
print("Discovery, grouping, ambiguous docks, Bluetooth, no capabilities from names: passed")
