// AstraPad hotbar artwork. Concatenate with Canvas.swift to run.
// Work in 80-unit icon coordinates, keeping the mask and swipes registered
// even though the game attaches one to the 1.2x frame and one to the icon.
private let mint = 0x53F9DA
private let night = 0x050D18
private let frost = 0xE5FFFC
private let gold = 0xFFBD55

private func outline(_ half: CGFloat = 40, _ radius: CGFloat = 11) -> CGPath {
    let box = CGRect(x: -half, y: -half, width: 2 * half, height: 2 * half)
    return CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

private func stroke(_ c: CGContext, _ path: CGPath, _ width: CGFloat, _ color: CGColor) {
    c.setLineWidth(width)
    c.setStrokeColor(color)
    c.addPath(path)
    c.strokePath()
}

private func fill(_ c: CGContext, _ path: CGPath, _ color: CGColor) {
    c.setFillColor(color)
    c.addPath(path)
    c.fillPath()
}

private func sheen(_ c: CGContext, _ path: CGPath, _ width: CGFloat, _ colors: [CGColor]) {
    c.saveGState()
    c.setLineWidth(width)
    c.addPath(path)
    c.replacePathWithStrokedPath()
    c.clip()
    let gradient = CGGradient(colorsSpace: nil, colors: colors as CFArray, locations: nil)!
    c.drawLinearGradient(gradient, start: CGPoint(x: -5, y: -44), end: CGPoint(x: 5, y: 44),
                         options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.restoreGState()
}

private func halo(_ c: CGContext, _ path: CGPath, _ color: Int, _ extent: Int, _ alpha: CGFloat) {
    for step in (1...extent).reversed() {
        let opacity = alpha * 3 / CGFloat(extent) * pow(1 - CGFloat(step - 1) / CGFloat(extent), 2)
        stroke(c, path, CGFloat(2 * step), ink(color, opacity))
    }
}

private func slot(_ c: CGContext, empty: Bool) {
    let rim = outline()
    c.saveGState()
    c.translateBy(x: 0, y: 2.5)
    halo(c, rim, 0x00040D, 7, 0.9)
    c.restoreGState()
    if empty {
        fill(c, rim, ink(0x0B1927, 0.79))
        stroke(c, rim, 6, ink(night, 0.9))
        sheen(c, rim, 1.8, [ink(0x405463), ink(0x304352), ink(0x556D79)])
        // A quiet central plus distinguishes an open slot from a disabled spell.
        c.setLineCap(.round)
        c.setStrokeColor(ink(0xA5C9CB, 0.35))
        c.setLineWidth(2.6)
        c.strokeLineSegments(between: [CGPoint(x: -7, y: 0), CGPoint(x: 7, y: 0),
                                       CGPoint(x: 0, y: -7), CGPoint(x: 0, y: 7)])
        return
    }
    halo(c, rim, night, 8, 0.82)
    stroke(c, rim, 7, ink(night))
    sheen(c, rim, 2.6, [ink(0xB4D7DC), ink(0x5D7889), ink(0x354A5E), ink(0x74939F)])
    sheen(c, outline(37, 8), 1.1, [ink(frost, 0.36), ink(frost, 0.04), ink(night, 0.34)])
}

// One straight run followed by a quarter circle. Advancing exactly one
// side in nine steps makes step 9 coincide with the next spark at step 0.
private func sparkPoint(_ distance: CGFloat) -> CGPoint {
    let straight: CGFloat = 58
    let r: CGFloat = 11
    let span = straight + r * .pi / 2
    let side = floor(distance / span)
    let offset = distance - side * span
    let rotation = CGAffineTransform(rotationAngle: side * .pi / 2)
    if offset < straight {
        return CGPoint(x: offset - 29, y: -40).applying(rotation)
    }
    let angle = (offset - straight) / r
    return CGPoint(x: 29 + r * sin(angle), y: -29 - r * cos(angle)).applying(rotation)
}

private func proc(_ c: CGContext, _ frame: Int) {
    let span: CGFloat = 58 + 11 * .pi / 2
    let head = span * CGFloat(frame) / 9
    halo(c, outline(), 0xFFA42B, 6, 0.65)
    stroke(c, outline(), 3, ink(gold, 0.80))
    c.setLineCap(.round)
    c.setLineJoin(.round)
    for _ in 0..<4 {
        for (length, width, color) in [(48, 9.0, ink(gold, 0.18)), (36, 5.0, ink(gold, 0.86)),
                                       (24, 3.8, ink(0xFFE898)), (13, 3.2, ink(0xFFFFF3))] {
            let streak = CGMutablePath()
            streak.addLines(between: (0...length).map { sparkPoint(head - CGFloat($0)) })
            stroke(c, streak, CGFloat(width), color)
        }
        let p = sparkPoint(head)
        let star = CGMutablePath()
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4
            let r: CGFloat = i % 2 == 0 ? 5 : 2.5
            let dot = CGPoint(x: p.x + r * cos(a), y: p.y + r * sin(a))
            if i == 0 { star.move(to: dot) } else { star.addLine(to: dot) }
        }
        star.closeSubpath()
        fill(c, star, ink(0xFFFFF0))
        c.rotate(by: .pi / 2)
    }
}

texture("Crossbar/Frame", 512, 512) { c in
    // CrossbarView.FRAME.fit places an 80px icon at (8,6) inside each
    // 96px tile. The current-action halo has its own centered 144px tile.
    func cell(_ x: Int, _ y: Int, _ size: Int = 96, _ draw: () -> Void) {
        c.saveGState()
        c.translateBy(x: CGFloat(x), y: CGFloat(y))
        c.clip(to: CGRect(x: 1, y: 1, width: size - 2, height: size - 2))
        if size == 96 { c.translateBy(x: 48, y: 46) }
        else { c.translateBy(x: 72, y: 72.8) }
        draw()
        c.restoreGState()
    }
    cell(0, 0) { slot(c, empty: false) }
    cell(384, 0) { slot(c, empty: true) }
    cell(192, 0) {
        halo(c, outline(36, 7), mint, 9, 0.90)
        stroke(c, outline(38, 9), 4, ink(frost, 0.92))
    }
    cell(0, 96, 144) {
        halo(c, outline(), mint, 24, 0.98)
        stroke(c, outline(), 5, ink(mint, 0.86))
        stroke(c, outline(), 2.5, ink(frost))
    }
    for i in 0..<9 {
        cell(144 + (i % 3) * 96, 96 + (i / 3) * 96) { proc(c, i) }
    }
}

texture("IconMask", 128, 128) { c in
    c.scaleBy(x: 128 / 96.0, y: 128 / 96.0)
    c.translateBy(x: 48, y: 46)
    fill(c, outline(), ink(0xFFFFFF))
}

private func swipe(_ name: String, _ draw: (CGContext) -> Void) {
    texture("Crossbar/" + name, 128, 128) { c in
        c.translateBy(x: 64, y: 64)
        c.scaleBy(x: 1.6, y: 1.6)
        c.addPath(outline())
        c.clip()
        draw(c)
    }
}

// Normal cooldowns are tinted by the game. The two recast sweeps are
// complementary sectors, with a circular meter just inside the icon.
swipe("IconSwipe") { c in fill(c, outline(), ink(0xFFFFFF)) }
private let meter = CGPath(ellipseIn: CGRect(x: -34, y: -34, width: 68, height: 68), transform: nil)
swipe("RecastDark") { c in
    fill(c, outline(), ink(night, 0.71))
    stroke(c, meter, 5, ink(night, 0.49))
    stroke(c, meter, 1.7, ink(0xA3C4CC, 0.29))
}
swipe("RecastLight") { c in
    stroke(c, meter, 6.2, ink(night, 0.78))
    stroke(c, meter, 3.7, ink(mint, 0.93))
    stroke(c, meter, 1.3, ink(frost, 0.92))
}
swipe("RecastReady") { c in
    halo(c, outline(35, 7), mint, 17, 1)
    stroke(c, outline(35, 7), 3.5, ink(frost, 0.89))
}
texture("Crossbar/RecastEdge", 32, 128) { c in
    // Thin radial sweep hand. Symmetric end fades work in either orientation.
    let colors = [ink(mint, 0), ink(mint, 0.28), ink(frost), ink(mint, 0.28), ink(mint, 0)]
    let gradient = CGGradient(colorsSpace: nil, colors: colors as CFArray, locations: nil)!
    c.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 64), end: CGPoint(x: 32, y: 64), options: [])
    c.setBlendMode(.destinationIn)
    let fade = [ink(frost, 0), ink(frost), ink(frost), ink(frost), ink(frost, 0)]
    let taper = CGGradient(colorsSpace: nil, colors: fade as CFArray, locations: nil)!
    c.drawLinearGradient(taper, start: CGPoint(x: 16, y: 0), end: CGPoint(x: 16, y: 128), options: [])
}
