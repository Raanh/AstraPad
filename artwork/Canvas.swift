// Shared by the AstraPad vector programs. All coordinates are top-left,
// measured in texture pixels. This file reads no source images or fonts.
import AppKit

func ink(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    let c = [16,8,0].map { CGFloat((hex >> $0) & 255) / 255 }
    return CGColor(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                   components: c + [alpha])!
}

func texture(_ name: String, _ width: Int, _ height: Int, _ draw: (CGContext) -> Void) {
    precondition(width > 0 && height > 0 && width <= 2048 && height <= 2048)
    precondition(!name.contains("..") && !name.hasPrefix("/"))
    let bytes = width * 4
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                        bytesPerRow: bytes, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.clear(CGRect(x: 0, y: 0, width: width, height: height))
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setShouldAntialias(true)
    ctx.saveGState()
    draw(ctx)
    ctx.restoreGState()
    ctx.flush()

    // Both formats are written from the same drawing. Previews never enter
    // the addon. The WoW client expects uncompressed bottom-up BGRA data.
    let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let preview = base.appendingPathComponent("build/preview/\(name).png")
    let file = base.appendingPathComponent(name == "Icon" ? "AstraPad/Icon.tga" : "AstraPad/Media/Textures/\(name).tga")
    for url in [file,preview] {
        try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    }
    let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: preview, options: .atomic)

    var tga = Data([0,0,2, 0,0,0,0,0, 0,0,0,0, UInt8(width & 255),UInt8(width >> 8),
                    UInt8(height & 255),UInt8(height >> 8), 32,8])
    tga.reserveCapacity(18 + bytes * height)
    let pixels = ctx.data!.assumingMemoryBound(to: UInt8.self)
    for row in (0..<height).reversed() {
        for x in 0..<width {
            let p = pixels + row * bytes + x * 4
            let alpha = Int(p[3])
            for i in [2,1,0] {
                tga.append(alpha == 0 ? 0 : UInt8(clamping: (Int(p[i]) * 255 + alpha/2) / alpha))
            }
            tga.append(p[3])
        }
    }
    try! tga.write(to: file, options: .atomic)
    print("\(name)  \(width) × \(height)")
}

