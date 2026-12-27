import Foundation
import ImageIO
import UniformTypeIdentifiers

enum DockMedia {
    static func decodeStill(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData,nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:2048] as CFDictionary) else {
            throw Failure("Формат изображения не поддерживается")
        }
        let output = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(output,UTType.png.identifier as CFString,1,nil) else {
            throw Failure("Ошибка конвертации")
        }
        CGImageDestinationAddImage(dest,image,nil)
        guard CGImageDestinationFinalize(dest) else { throw Failure("Не удалось прочитать изображение") }
        return output as Data
    }

    static func encode(_ frames: Data, delays: [Int]) throws -> Data {
        let n = delays.count
        guard (1...120).contains(n), frames.count == n * 65536,
              delays.allSatisfy({ (0...655350).contains($0) }) else { throw Failure("Ошибка данных экспорта") }
        let output = NSMutableData()
        let type: UTType = n > 1 ? .gif : .png
        guard let dest = CGImageDestinationCreateWithData(output,type.identifier as CFString,n,nil) else {
            throw Failure("Не удалось создать файл")
        }
        if n>1 {
            CGImageDestinationSetProperties(dest,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        }
        for i in 0..<n {
            let frame = frames.subdata(in:i*65536..<(i+1)*65536)
            guard let source = CGDataProvider(data:frame as CFData),
                  let image = CGImage(width:128,height:128,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:512,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo:CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                    provider:source,decode:nil,shouldInterpolate:false,intent:.defaultIntent)
            else { throw Failure("Ошибка экспорта кадра") }
            let delay = Double(delays[i])/1000
            let meta = [kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:delay,kCGImagePropertyGIFUnclampedDelayTime:delay]]
            CGImageDestinationAddImage(dest,image,n>1 ? meta as CFDictionary : nil)
        }
        guard CGImageDestinationFinalize(dest) else { throw Failure("Не удалось завершить экспорт") }
        return output as Data
    }
}
