import Foundation

// AJ159 APEX receiver 3151:5007. One static image, never erase or switch profiles.
struct DockFrame {
    static let side = 128
    let index: UInt8
    let pixels: [UInt8]
    init(slot: Int, rgba: [UInt8]) throws {
        guard (1...5).contains(slot), rgba.count == 65536 else { throw Failure("Ожидается слот 1–5 и кадр 128 × 128") }
        index = UInt8(slot-1)
        var data = [UInt8]()
        data.reserveCapacity(32768)
        for column in 0..<128 {
            for row in 0..<128 {
                let p = (row*128+column)*4
                guard rgba[p+3] == 255 else { throw Failure("Сведите прозрачность перед передачей") }
                let green = rgba[p+1]
                data.append((rgba[p] & 248) | (green >> 5))
                data.append(((green & 28) << 3) | (rgba[p+2] >> 3))
            }
        }
        pixels = data
    }
    var start: [UInt8] {
        Radio.stamped(Radio.padded([165,index,1,0,0,128,0,0,0,0,128,128]))
    }
    var count: Int { (pixels.count + 55) / 56 }
    func packet(_ number: Int) -> [UInt8] {
        let start = 56*number
        let slice = pixels[start..<min(start+56,pixels.count)]
        var data = Radio.padded([37,index,1,0,UInt8(truncatingIfNeeded:number),UInt8(number>>8),UInt8(slice.count)])
        data.replaceSubrange(8..<(8+slice.count),with:slice)
        return Radio.stamped(data)
    }

    static func ready(_ reply: [UInt8]) -> Bool {
        guard reply.count == 64, reply[1] == 1 else { return false }
        return reply[0] == 0xa5 && reply[2] == 0 && reply[3] == 0
    }

    func transfer(to port: FeaturePort,
                  wait: (Double)->Void = {Thread.sleep(forTimeInterval:$0)},
                  observe: ([UInt8])->Void = {_ in},
                  progress: (Int)->Void = {_ in}) throws {
        try port.send(start)
        var accepted = false
        for _ in 0..<10 {
            wait(0.1)
            let reply = try port.receive()
            observe(reply)
            if reply != start && Self.ready(reply) { accepted = true; break }
        }
        guard accepted else { throw Failure("Док не подтвердил готовность. Данные изображения не отправлены.") }
        wait(0.1)
        for i in 0..<count {
            wait(0.003)
            do { try port.send(packet(i)) }
            catch { throw Failure("Обрыв на пакете \(i+1) из \(count). " + error.localizedDescription) }
            if (i+1)%16 == 0 || i+1 == count { progress(i+1) }
        }
    }
}
