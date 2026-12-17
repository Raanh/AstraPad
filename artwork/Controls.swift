// AstraPad controller art. Run with Canvas.swift from the project root.
// Coordinates are pixel bounds in CrossbarView.CROSS and CrossbarEdit.cells.
private enum Controls {
    static let night = 0x05101D
    static let slate = 0x112539
    static let mist = 0xAACADC
    static let mint = 0x53F9DA
    static let gold = 0xFFCE73
    static let white = 0xF5FDFF

    static func lines(_ points: [(CGFloat,CGFloat)], closed: Bool = false) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        if closed { path.closeSubpath() }
        return path
    }

    static func panel(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ cut: CGFloat) -> CGPath {
        lines([(x+cut,y), (x+w-cut,y), (x+w,y+cut), (x+w,y+h-cut),
               (x+w-cut,y+h), (x+cut,y+h), (x,y+h-cut), (x,y+cut)], closed: true)
    }

    static func paint(_ c: CGContext, _ path: CGPath, _ color: Int, _ alpha: CGFloat = 1) {
        c.setFillColor(ink(color, alpha))
        c.addPath(path)
        c.fillPath()
    }

    static func line(_ c: CGContext, _ path: CGPath, _ color: Int, _ width: CGFloat,
                     _ alpha: CGFloat = 1) {
        c.setStrokeColor(ink(color, alpha))
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.setLineWidth(width)
        c.addPath(path)
        c.strokePath()
    }

    // The slot badges share art with the smaller center guides. Give each
    // stroke an ink surround that reads over both spell art and bare terrain.
    static func face(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat,
                     _ index: Int, shapes: Bool) {
        c.saveGState()
        defer { c.restoreGState() }
        c.translateBy(x: x, y: y)
        c.scaleBy(x: size/32, y: size/32)
        let mark = CGMutablePath()
        let color: Int
        switch (shapes, index) {
        case (true,0):
            color = 0xFF9CD9
            mark.addRect(CGRect(x: 6, y: 6, width: 20, height: 20))
        case (true,1):
            color = mint
            mark.addPath(lines([(16,5),(27,25),(5,25)], closed: true))
        case (true,2):
            color = 0xFF857C
            mark.addEllipse(in: CGRect(x: 5.5, y: 5.5, width: 21, height: 21))
        case (false,1): // Y
            color = 0xFFE36A
            mark.addPath(lines([(7,6),(16,17),(25,6)]))
            mark.addPath(lines([(16,17),(16,26)]))
        case (false,2): // B
            color = 0xFF8179
            mark.move(to: CGPoint(x: 9, y: 5.5))
            mark.addLine(to: CGPoint(x: 18.5, y: 5.5))
            mark.addCurve(to: CGPoint(x: 18.5, y: 15.5),
                          control1: CGPoint(x: 26, y: 5.5), control2: CGPoint(x: 26, y: 15.5))
            mark.addCurve(to: CGPoint(x: 18.5, y: 26.5),
                          control1: CGPoint(x: 28, y: 15.5), control2: CGPoint(x: 28, y: 26.5))
            mark.addLine(to: CGPoint(x: 9, y: 26.5))
            mark.closeSubpath()
            mark.addPath(lines([(9,15.5),(19,15.5)]))
        case (false,3): // A
            color = 0x92FD90
            mark.addPath(lines([(6,26),(15,6),(17,6),(26,26)]))
            mark.addPath(lines([(10,19),(22,19)]))
        default: // X and cross
            color = shapes ? 0x90C4FF : 0x64CDFF
            mark.addPath(lines([(7,6),(25,26)]))
            mark.addPath(lines([(25,6),(7,26)]))
        }
        let thickness: CGFloat = shapes ? 4.7 : 5
        line(c, mark, night, thickness + 3.8)
        line(c, mark, color, thickness)
    }

    // Generic hints show physical position in top, left, right, bottom order.
    // The active dot grows inward so each cell retains a 1px clear perimeter.
    static func physicalFaces(_ c: CGContext) {
        let directions: [(CGFloat, CGFloat)] = [(0,-1), (-1,0), (1,0), (0,1)]
        for cell in directions.indices {
            for (index, direction) in directions.enumerated() {
                let active = index == cell
                let distance: CGFloat = active ? 7.5 : 9.5
                let radius: CGFloat = active ? 7.5 : 5.5
                let x = 144 + CGFloat(cell * 32) + direction.0 * distance
                let y = 304 + direction.1 * distance
                let dot = CGRect(x: x-radius, y: y-radius, width: radius*2, height: radius*2)
                c.setFillColor(ink(night))
                c.fillEllipse(in: dot)
                c.setFillColor(ink(active ? 0x8FFFEB : 0x90AABC))
                c.fillEllipse(in: dot.insetBy(dx: 2.25, dy: 2.25))
            }
        }
    }

    static func arrows(_ c: CGContext) {
        // Right, left, up, down in texture order, independent of slot order.
        for (i, turn) in [1,-1,0,2].enumerated() {
            c.saveGState()
            c.translateBy(x: 144 + CGFloat(i)*32, y: 272)
            c.rotate(by: CGFloat(turn) * .pi / 2)
            let arrow = lines([(0,-13),(13,1),(6,1),(6,10),(4,12),
                               (-4,12),(-6,10),(-6,1),(-13,1)], closed: true)
            line(c, arrow, night, 4)
            paint(c, arrow, white)
            paint(c, lines([(-6,6),(6,6),(6,10),(4,12),(-4,12),(-6,10)], closed: true), mint)
            c.restoreGState()
        }
    }

    static func lock(_ c: CGContext, x: CGFloat, locked: Bool) {
        c.saveGState()
        defer { c.restoreGState() }
        c.translateBy(x: x, y: 2)
        let arch = CGMutablePath()
        let left: CGFloat = locked ? 10 : 6
        let top: CGFloat = locked ? 7 : 5
        arch.move(to: CGPoint(x: left, y: locked ? 22 : 13))
        arch.addCurve(to: CGPoint(x: left+9, y: top), control1: CGPoint(x: left, y: top+2),
                      control2: CGPoint(x: left+4, y: top))
        arch.addCurve(to: CGPoint(x: left+18, y: top+9), control1: CGPoint(x: left+14, y: top),
                      control2: CGPoint(x: left+18, y: top+3))
        arch.addLine(to: CGPoint(x: left+18, y: 22))
        line(c, arch, night, 9)
        line(c, arch, white, 5)
        let body = panel(4,20,30,21,4)
        line(c, body, night, 5)
        paint(c, body, locked ? gold : mint)
        c.setFillColor(ink(night))
        c.fillEllipse(in: CGRect(x: 15, y: 24, width: 8, height: 8))
        c.fill(CGRect(x: 17, y: 28, width: 4, height: 9))
    }

    static func panels(_ c: CGContext) {
        // Keep both 16px stretch lanes of the 9-slice free of ornament.
        let plate = panel(6,6,196,196,19)
        line(c, plate, night, 10, 0.6)
        paint(c, plate, night, 0.88)
        line(c, plate, mist, 2, 0.62)
        line(c, panel(11,11,186,186,16), slate, 4)
        for i in 0..<4 {
            c.saveGState()
            c.translateBy(x: 104, y: 104)
            c.rotate(by: CGFloat(i) * .pi/2)
            line(c, lines([(-98,-58),(-98,-79),(-79,-98),(-58,-98)]), mint, 4)
            paint(c, lines([(-86,-79),(-79,-86),(-72,-79),(-79,-72)], closed: true), mint)
            c.restoreGState()
        }
        // Divider with a central compass point.
        line(c, lines([(219,9),(219,140)]), night, 7, 0.9)
        line(c, lines([(219,9),(219,140)]), mist, 3)
        let point = lines([(219,59),(225,74),(219,89),(213,74)], closed: true)
        line(c, point, night, 3)
        paint(c, point, mint)

        // Set key and help label. Only their center strips scale horizontally.
        let box = panel(255,13.5,83,28,6)
        line(c, box, night, 7)
        paint(c, box, slate)
        line(c, box, mist, 2.5)
        let help = panel(176,342,308,54,13)
        line(c, help, night, 6, 0.85)
        paint(c, help, night, 0.94)
        line(c, help, mist, 2, 0.72)
        for x: CGFloat in [187,473] {
            line(c, lines([(x,361),(x,377)]), mint, 3)
        }

        // Additive highlight with a hollow center for the white set number.
        let selected = panel(251,66,60,60,13)
        line(c, selected, gold, 14, 0.12)
        line(c, selected, gold, 8, 0.23)
        line(c, selected, gold, 3.5)
        lock(c, x: 361, locked: false)
        lock(c, x: 401, locked: true)
    }

    static func editor(_ c: CGContext, shapes: Bool) {
        // Only PAD2 (80,40,40,40) and PADBACK (108,120,108,40) are read.
        let key = CGPath(ellipseIn: CGRect(x: 82, y: 42, width: 36, height: 36), transform: nil)
        paint(c, key, night)
        line(c, key, mist, 2)
        face(c, 84, 44, 32, 2, shapes: shapes)

        let back = panel(111,123,102,34,7)
        paint(c, back, night)
        line(c, back, mist, 2.5)
        if shapes {
            // Touch surface and lower click indicator.
            for row in 0..<3 {
                for col in 0..<10 {
                    c.setFillColor(ink(mist, 0.85))
                    c.fillEllipse(in: CGRect(x: 124 + col*8, y: 129 + row*6, width: 4, height: 4))
                }
            }
            line(c, lines([(151,151),(173,151)]), mint, 3)
        } else {
            // BACK, drawn on a 12×18 grid.
            c.saveGState()
            c.translateBy(x: 126, y: 131)
            let word = CGMutablePath()
            word.addPath(lines([(0,0),(9,0),(12,3),(12,6),(9,9),(12,12),(12,15),(9,18),(0,18)], closed: true))
            word.addPath(lines([(0,9),(9,9)]))
            word.addPath(lines([(19,18),(25,0),(27,0),(33,18)]))
            word.addPath(lines([(22,12),(30,12)]))
            word.addPath(lines([(52,2),(50,0),(43,0),(40,3),(40,15),(43,18),(50,18),(52,16)]))
            word.addPath(lines([(60,0),(60,18)]))
            word.addPath(lines([(72,0),(60,10)]))
            word.addPath(lines([(65,6),(72,18)]))
            line(c, word, white, 3.7)
            c.restoreGState()
        }
    }

    static func render() {
        texture("Crossbar/Cross",512,512) { c in
            panels(c)
            arrows(c)
            physicalFaces(c)
            for i in 0..<4 {
                face(c, CGFloat(i*32), 256, 32, i, shapes: true)
                face(c, CGFloat(i*32), 288, 32, i, shapes: false)
            }
        }
        for shapes in [false,true] {
            texture(shapes ? "Menu/ButtonsPS" : "Menu/ButtonsXbox",512,256) { c in
                editor(c, shapes: shapes)
            }
        }
        texture("Menu/BandMask",256,64) { c in
            // Lua handles the horizontal fades. Soften just the vertical edges.
            for row in 0..<64 {
                let t = min(1, CGFloat(min(row,63-row))/7)
                c.setFillColor(ink(0xFFFFFF, t*t*(3-2*t)))
                c.fill(CGRect(x: 0, y: row, width: 256, height: 1))
            }
        }
    }
}

Controls.render()
