import Foundation
final class Port: FeaturePort {
    var packets = [[UInt8]]()
    var reply = Radio.padded([0,0,72,1,0,1,2])
    func send(_ bytes: [UInt8]) throws { packets.append(bytes) }
    func receive() throws -> [UInt8] { reply }
}
var rgba = Array(repeating:UInt8(255), count:65536)
rgba[1] = 0; rgba[2] = 0
rgba[4] = 0; rgba[6] = 0
rgba[512] = 0; rgba[513] = 0
for bad in [-1,0,6,255] { precondition((try? DockFrame(slot:bad,rgba:rgba)) == nil) }
precondition((try? DockFrame(slot:1,rgba:[1])) == nil)
let test = try DockFrame(slot:5,rgba:rgba)
precondition(test.start == Radio.padded([165,4,1,0,0,128,0,213,0,0,128,128]))
precondition(test.pixels.prefix(4).elementsEqual([248,0,0,31]))
precondition(test.pixels[256...257].elementsEqual([7,224]))
precondition(test.count == 586 && test.packet(585)[6] == 8)
let port = Port()
precondition((try? test.transfer(to:port,wait:{_ in})) == nil && port.packets.count == 1)
port.packets = []
port.reply = Radio.padded([165,1])
try test.transfer(to:port, wait:{_ in})
var result = [UInt8]()
for (i,p) in port.packets.dropFirst().enumerated() {
    precondition(p.count==64 && p.prefix(8).reduce(0,&+) == 255 && p[0]==37 && p[1]==4 && p[2]==1)
    precondition(Int(p[4])+256*Int(p[5]) == i)
    result.append(contentsOf:p[8..<(8+Int(p[6]))])
}
precondition(result==test.pixels)
print("Display framing, 586 packets, slot checks, no-ACK abort, RGB565 round-trip passed")
