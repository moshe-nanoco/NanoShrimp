import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct LogoExporter {
    static func frame(size: Int, time: Double? = nil) -> CGImage {
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(size))
        context.scaleBy(x: CGFloat(size)/256, y: -CGFloat(size)/256)
        if time == nil {
            context.addPath(CGPath(roundedRect: CGRect(x: 12, y: 12, width: 232, height: 232),
                                   cornerWidth: 53, cornerHeight: 53, transform: nil))
            context.clip()
        }
        let gradient = CGGradient(colorSpace: CGColorSpaceCreateDeviceRGB(),
                                  colorComponents: [0.09,0.36,0.34,1, 0.025,0.14,0.18,1],
                                  locations: [0, 1], count: 2)!
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 80, y: 256),
                                   options: [.drawsAfterEndLocation])
        if time == nil {
            context.translateBy(x: 8, y: 18)
            context.scaleBy(x: 0.94, y: 0.91)
        }
        Shrimp(c: context).draw(time: time ?? 0, style: time == nil ? .icon : .mascot)
        return context.makeImage()!
    }

    static func main() {
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let file = "build/NanoShrimp.iconset/icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
                let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: file) as CFURL,
                                                                 UTType.png.identifier as CFString, 1, nil)!
                CGImageDestinationAddImage(destination, frame(size: size * scale), nil)
                precondition(CGImageDestinationFinalize(destination))
            }
        }
        if CommandLine.arguments.contains("--gif") {
            let count = Int(Shrimp.duration * 20)
            let url = URL(fileURLWithPath: "build/NanoShrimp.gif")
            let gif = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, count, nil)!
            let loop = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]]
            CGImageDestinationSetProperties(gif, loop as CFDictionary)
            let speed = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]]
            for index in 0..<count {
                autoreleasepool {
                    let image = frame(size: 420, time: Double(index)/20)
                    CGImageDestinationAddImage(gif, image, speed as CFDictionary)
                }
            }
            precondition(CGImageDestinationFinalize(gif))
        }
    }
}
