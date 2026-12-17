// Run from the project root on macOS with "sh tools/render.sh".
import AppKit

let source = NSImage(contentsOfFile: "artwork/AstraPad.svg")!
func render(_ size: Int) -> NSBitmapImageRep {
    let dest = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: size * 4, bitsPerPixel: 32)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: dest)!
    NSGraphicsContext.current?.imageInterpolation = .high
    source.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    return dest
}

let preview = render(400).representation(using: .png, properties: [:])!
try preview.write(to: URL(fileURLWithPath: "build/AstraPad-400.png"))
// Uncompressed, bottom-left TGA with straight alpha. AppKit's context uses
// premultiplied RGBA, so restore the original colors for translucent edges.
let icon = render(128)
var data = Data([0,0,2, 0,0,0,0,0, 0,0,0,0, 128,0,128,0, 32,8])
for row in (0..<128).reversed() {
    for x in 0..<128 {
        let rgba = icon.bitmapData! + row * icon.bytesPerRow + x * 4
        let alpha = Int(rgba[3])
        for i in [2,1,0] {
            data.append(alpha == 0 ? 0 : UInt8(clamping: (Int(rgba[i]) * 255 + alpha/2) / alpha))
        }
        data.append(rgba[3])
    }
}
try data.write(to: URL(fileURLWithPath: "AstraPad/Icon.tga"))
