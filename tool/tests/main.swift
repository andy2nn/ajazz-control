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
