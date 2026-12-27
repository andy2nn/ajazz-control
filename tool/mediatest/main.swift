import Foundation
import ImageIO

let frame = Data(Array(repeating:[UInt8(0),210,212,255],count:128*128).flatMap{$0})
let png = try DockMedia.encode(frame,delays:[0])
let thumb = try DockMedia.decodeStill(png)
let gif = try DockMedia.encode(frame + Data(repeating:255,count:frame.count),delays:[200,500])
guard let src = CGImageSourceCreateWithData(gif as CFData,nil),
      CGImageSourceGetCount(src)==2,CGImageSourceCreateImageAtIndex(src,1,nil)?.width == 128,
      thumb.count > 0 else { fatalError("export") }
for (i,delay) in [0.2,0.5].enumerated() {
    let properties = CGImageSourceCopyPropertiesAtIndex(src,i,nil) as! [String:Any]
    let dict = properties[kCGImagePropertyGIFDictionary as String] as! [String:Any]
    precondition(dict[kCGImagePropertyGIFDelayTime as String] as? Double == delay)
}
try gif.write(to:URL(fileURLWithPath:"build/two-frames.gif"))
try png.write(to:URL(fileURLWithPath:"build/single-frame.png"))
print("PNG thumbnail and GIF 128×128, 200/500ms passed")

let folder = URL(fileURLWithPath:"build/dock-samples")
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
let red = Data(Array(repeating:[UInt8(255),0,0,255],count:128*128).flatMap{$0})
let green = Data(Array(repeating:[UInt8(0),255,0,255],count:128*128).flatMap{$0})
try DockMedia.encode(red,delays:[0]).write(to:folder.appendingPathComponent("red.png"))
for ms in [[200,500],[500,200],[200,200]] {
    let output = try DockMedia.encode(red + green,delays:ms)
    try output.write(to:folder.appendingPathComponent("test-\(ms[0])-\(ms[1]).gif"))
    let source = CGImageSourceCreateWithData(output as CFData,nil)!
    for i in 0..<2 {
        let properties = CGImageSourceCopyPropertiesAtIndex(source,i,nil) as! [String:Any]
        let dict = properties[kCGImagePropertyGIFDictionary as String] as! [String:Any]
        precondition(dict[kCGImagePropertyGIFDelayTime as String] as? Double == Double(ms[i])/1000)
    }
}
