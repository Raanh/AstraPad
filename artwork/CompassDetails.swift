// AstraPad Star Compass. Run with Canvas.swift from the project root.
// Prompts stay unlettered so the current controller's labels are drawn in Lua.
private enum CompassDetails {
    typealias Stop = (CGFloat, Int, CGFloat)

    static func ramp(_ stops: [Stop]) -> CGGradient {
        let colors = stops.map { ink($0.1, $0.2) }
        return CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                          colors: colors as CFArray, locations: stops.map { $0.0 })!
    }

    static func wash(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
                     _ color: Int, _ alpha: CGFloat) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: rx, y: ry)
        let glow = ramp([(0,color,alpha), (0.32,color,alpha * 0.63),
                         (0.7,color,alpha * 0.15), (1,color,0)])
        c.drawRadialGradient(glow, startCenter: .zero, startRadius: 0,
                            endCenter: .zero, endRadius: 1, options: [])
        c.restoreGState()
    }

    static func stroke(_ c: CGContext, _ shape: CGPath, _ width: CGFloat,
                       _ color: Int, _ alpha: CGFloat = 1) {
        c.setStrokeColor(ink(color, alpha))
        c.setLineJoin(.round)
        c.setLineWidth(width)
        c.addPath(shape)
        c.strokePath()
    }

    // A repeatable distribution of fine flecks keeps the brushed metal and
    // drifting light identical across consecutive builds.
    struct Grain {
        var seed: UInt32 = 0xA576A
        mutating func next() -> CGFloat {
            seed = 1664525 &* seed &+ 1013904223
            return CGFloat(seed >> 8) / 16777216
        }
    }

    static func bumper() -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -56, y: 33))
        path.addLine(to: CGPoint(x: -56, y: 4))
        path.addCurve(to: CGPoint(x: 0, y: -56),
                      control1: CGPoint(x: -56, y: -49), control2: CGPoint(x: -39, y: -56))
        path.addCurve(to: CGPoint(x: 56, y: 4),
                      control1: CGPoint(x: 39, y: -56), control2: CGPoint(x: 56, y: -49))
        path.addLine(to: CGPoint(x: 56, y: 33))
        path.addQuadCurve(to: CGPoint(x: 42, y: 54), control: CGPoint(x: 56, y: 54))
        path.addLine(to: CGPoint(x: -42, y: 54))
        path.addQuadCurve(to: CGPoint(x: -56, y: 33), control: CGPoint(x: -56, y: 54))
        path.closeSubpath()
        return path
    }

    static func dpad() -> CGPath {
        let points: [CGPoint] = [
            .init(x: 21, y: -56), .init(x: 21, y: -21), .init(x: 56, y: -21),
            .init(x: 56, y: 21), .init(x: 21, y: 21), .init(x: 21, y: 56),
            .init(x: -21, y: 56), .init(x: -21, y: 21), .init(x: -56, y: 21),
            .init(x: -56, y: -21), .init(x: -21, y: -21), .init(x: -21, y: -56)
        ]
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -56))
        for (i,p) in points.enumerated() {
            path.addArc(tangent1End: p, tangent2End: points[(i+1) % points.count],
                        radius: i % 3 == 1 ? 3 : 8)
        }
        path.closeSubpath()
        return path
    }

    enum Key { case shoulder, green, red, cross, round, square }

    static func cap(_ c: CGContext, _ key: Key) {
        let shape: CGPath
        let box = CGRect(x: -56, y: -56, width: 112, height: 112)
        switch key {
        case .shoulder: shape = bumper()
        case .cross: shape = dpad()
        case .square: shape = CGPath(roundedRect: box, cornerWidth: 22, cornerHeight: 22, transform: nil)
        default: shape = CGPath(ellipseIn: box, transform: nil)
        }
        let edge: CGFloat = key == .shoulder ? 10 : key == .cross ? 5 : 6
        let metal: [Int]
        let enamel: [Int]
        switch key {
        case .green:
            metal = [0xFFFCC7, 0xFEDA66, 0x9B7509, 0x62470E, 0xECC645]
            enamel = [0x9CCB20, 0x487B00, 0x174400, 0x182903]
        case .red:
            metal = [0xFFF4D8, 0xFFD379, 0xDA783A, 0x702307, 0xFFAB54]
            enamel = [0xED433A, 0xB6150B, 0x780400, 0x3D0607]
        case .shoulder:
            metal = [0xFFFAEE, 0xDBC3AE, 0x8A7568, 0x39251D, 0xD5B296]
            enamel = [0x393336, 0x161316, 0x101014, 0x231A18]
        case .cross, .round, .square:
            metal = [0xFFF4DA, 0xFFCE8D, 0xAC7344, 0x4F301D, 0xD49955]
            enamel = [0x5D504D, 0x352F33, 0x1C1B21, 0x393133]
        }
        // Ground shadow, polished rim, then a narrow recessed inner lip.
        c.saveGState()
        c.translateBy(x: 0, y: 2)
        stroke(c, shape, 8, 0x040207, 0.48)
        c.restoreGState()
        stroke(c, shape, 4.5, 0x0C0708)
        c.addPath(shape)
        c.clip()
        let from = CGPoint(x: -9, y: -56), to = CGPoint(x: 6, y: 56)
        func surface(_ colors: [Stop]) {
            c.drawLinearGradient(ramp(colors), start: from, end: to,
                                 options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        surface([(0,enamel[0],1), (0.28,enamel[1],1), (0.76,enamel[2],1), (1,enamel[3],1)])
        wash(c, -12, -32, 54, 29, 0xFFFFEF, key == .red || key == .green ? 0.21 : 0.12)
        wash(c, 9, 44, 44, 22, enamel[0], 0.39)
        if key == .cross {
            wash(c, -7, -16, 54, 58, 0xEEDCC0, 0.13)
            wash(c, 2, 45, 28, 16, 0xAF8D68, 0.28)
        }
        var grain = Grain()
        for _ in 0..<800 {
            let x = grain.next() * 112 - 56, y = grain.next() * 112 - 56
            c.setFillColor(ink(0xFFEAD2, grain.next() * 0.065))
            c.fill(CGRect(x: x, y: y, width: 1.4, height: 1))
        }
        stroke(c, shape, 2 * edge + 14, 0x070309, 0.16)
        stroke(c, shape, 2 * edge + 7, 0x070309, 0.43)
        stroke(c, shape, 2 * edge + 4, 0x170D0C)
        c.addPath(shape)
        c.setLineWidth(2 * edge)
        c.replacePathWithStrokedPath()
        c.clip()
        surface([(0,metal[0],1), (0.13,metal[1],1), (0.34,metal[2],1), (0.51,metal[3],1),
                 (0.60,metal[2],1), (0.78,metal[3],1), (0.93,metal[4],1), (1,metal[3],1)])
        wash(c, -42, -31, 19, 19, 0xFFFCE9, 1)
        wash(c, 44, 32, 12, 12, 0xFFF2CD, 0.72)
        stroke(c, shape, 3.2, 0xFFF2D6, 0.51)
        stroke(c, shape, 2 * edge - 4, 0x1E0F09, 0.16)
        wash(c, -9, -53, 26, 6, 0xFFFDE9, 0.98)
        wash(c, 2, 53, 24, 5, metal[1], 0.53)
        if key == .cross {
            for x: CGFloat in [-38,38] {
                wash(c, x, -19, 17, 4, 0xFFF1CB, 0.86)
                wash(c, x, 18, 12, 4, 0xFFDFA9, 0.57)
            }
        }
    }

    static func focus(_ c: CGContext) {
        // Keep the value side calm. The low, narrow caustic catches the
        // bottom of the label without competing with its lettering.
        wash(c, 235, 64, 231, 60, 0xD56E09, 0.19)
        wash(c, 143, 63, 141, 61, 0xC75C00, 0.29)
        wash(c, 164, 77, 117, 35, 0xFE9200, 0.26)
        var grain = Grain()
        for _ in 0..<84 {
            let x = 170 + (grain.next() - grain.next()) * 119
            let y = 73 + (grain.next() - grain.next()) * 52
            wash(c, x, y, 4 + grain.next() * 34, 2 + grain.next() * 14,
                 0xF7970A, grain.next() * 0.085)
        }
        wash(c, 169, 82, 87, 11, 0xFFAA14, 0.34)
        wash(c, 169, 83, 107, 3.5, 0xFFB722, 0.61)
        wash(c, 164, 83, 46, 1.4, 0xFFE17B, 0.71)
        for _ in 0..<175 {
            let x = 171 + (grain.next() - grain.next()) * 109
            let y = 70 + (grain.next() - grain.next()) * 47
            let w = 0.5 + grain.next() * 2.8
            c.setFillColor(ink(0xFFBB42, grain.next() * 0.44))
            c.fillEllipse(in: CGRect(x: x, y: y, width: w, height: 0.7 + grain.next() * 2.3))
        }
    }

    static func rule(_ c: CGContext, footer: Bool) {
        func band(_ height: CGFloat, _ alpha: CGFloat, _ colors: [Int]) {
            c.saveGState()
            c.clip(to: CGRect(x: 0, y: 32-height/2, width: 512, height: height))
            let light = ramp([(0,colors[0],0), (0.13,colors[1],alpha*0.8), (0.25,colors[2],alpha),
                              (0.5,colors[1],alpha), (0.65,colors[2],alpha),
                              (0.86,colors[1],alpha*0.8), (1,colors[0],0)])
            c.drawLinearGradient(light, start: CGPoint(x: 2, y: 0), end: CGPoint(x: 510, y: 0), options: [])
            c.restoreGState()
        }
        wash(c, 256, 32, 253, footer ? 26 : 15, 0xF69009, footer ? 0.27 : 0.12)
        band(footer ? 10 : 8, 0.64, [0x312123,0x23140C,0x4E2612])
        band(footer ? 6 : 3.8, 0.95, [0xB88657,0xE49538,0xFBCD84])
        band(footer ? 3 : 1.6, footer ? 1 : 0.66, [0xDCAB5E,0xFFDFA6,0xFFF6D6])
        for x: CGFloat in footer ? [142,214,278,382] : [113,228,372,414] {
            wash(c, x, 32, 19, 6, 0xFFD265, footer ? 0.74 : 0.41)
            wash(c, x, 32, 4, 5, 0xFFEDBE, 0.67)
        }
    }

    static func render() {
        texture("Menu/Details", 512, 512) { c in
            let keys: [Key] = [.shoulder, .green, .red, .cross, .round, .square]
            for (i,key) in keys.enumerated() {
                c.saveGState()
                c.translateBy(x: CGFloat(i % 4) * 128 + 64, y: CGFloat(i / 4) * 128 + 64)
                cap(c, key)
                c.restoreGState()
            }
            c.translateBy(x: 0, y: 256)
            focus(c)
            c.translateBy(x: 0, y: 128)
            rule(c, footer: false)
            c.translateBy(x: 0, y: 64)
            rule(c, footer: true)
        }
    }
}

CompassDetails.render()
