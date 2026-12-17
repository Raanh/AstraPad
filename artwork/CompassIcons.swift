// AstraPad Star Compass. Concatenate with Canvas.swift to render.
// Each path uses a 128 × 128 cell, with (64, 64) as the optical center.
private enum CompassIcons {
    typealias Point = (CGFloat, CGFloat)
    static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    static func path(_ points: [Point], closed: Bool = false) -> CGPath {
        let q = CGMutablePath()
        q.addLines(between: points.map { p($0.0, $0.1) })
        if closed { q.closeSubpath() }
        return q
    }

    static func outline(_ shape: CGPath, _ thickness: CGFloat) -> CGPath {
        shape.copy(strokingWithWidth: thickness, lineCap: .round, lineJoin: .round, miterLimit: 2)
    }

    static func fill(_ c: CGContext, _ shape: CGPath, _ color: CGColor) {
        c.setFillColor(color)
        c.addPath(shape)
        c.fillPath()
    }

    static func metal(_ c: CGContext, _ shape: CGPath, _ colors: [Int]) {
        c.saveGState()
        c.addPath(shape)
        c.clip()
        let box = shape.boundingBoxOfPath
        let gradient = CGGradient(colorsSpace: nil, colors: colors.map { ink($0) } as CFArray, locations: nil)!
        c.drawLinearGradient(gradient, start: p(64,box.minY), end: p(64,box.maxY), options: [])
        c.restoreGState()
    }

    static func shade(_ c: CGContext, _ shape: CGPath) {
        c.saveGState()
        c.translateBy(x: 0, y: 2)
        c.setShadow(offset: .zero, blur: 4, color: ink(0x08020C,0.9))
        fill(c, shape, ink(0x140914,0.9))
        c.restoreGState()
    }

    // Thin warm lower lip, ivory face, a trace of specular light at the top.
    static func ivory(_ c: CGContext, _ shape: CGPath) {
        shade(c, shape)
        metal(c, shape, [0xE2B779,0xC48B4C,0x955725])
        c.saveGState()
        c.addPath(shape)
        c.clip()
        c.translateBy(x: 0, y: -1.6)
        metal(c, shape, [0xFFFFF6,0xFFF2D4,0xFFE0A6])
        c.restoreGState()
    }

    static func squares(_ c: CGContext, columns: Int) {
        let horizontal = columns == 3
        let side: CGFloat = horizontal ? 27 : 40
        let step = side + 10
        let boxes = CGMutablePath()
        for row in 0..<(horizontal ? 1 : 2) {
            for col in 0..<columns {
                let x = 64 + step * (CGFloat(col) - CGFloat(columns-1)/2) - side/2
                let y = 64 + (horizontal ? 0 : step * (CGFloat(row)-0.5)) - side/2
                boxes.addRoundedRect(in: CGRect(x:x,y:y,width:side,height:side), cornerWidth:5, cornerHeight:5)
            }
        }
        ivory(c, outline(boxes, 5.5))
    }

    static func triggers(_ c: CGContext) {
        let cap = CGMutablePath()
        cap.move(to: p(10,78))
        cap.addLine(to: p(15,56))
        cap.addCurve(to:p(32,45), control1:p(17,49), control2:p(23,46))
        cap.addLine(to:p(51,42))
        cap.addQuadCurve(to:p(57,49), control:p(58,41))
        cap.addLine(to:p(54,70))
        cap.addQuadCurve(to:p(47,77), control:p(53,77))
        cap.addLine(to:p(40,78))
        cap.addCurve(to:p(25,85), control1:p(34,78), control2:p(31,85))
        cap.addLine(to:p(15,86))
        cap.addQuadCurve(to:p(10,78), control:p(7,86))
        cap.closeSubpath()
        let caps = CGMutablePath()
        caps.addPath(cap)
        caps.addPath(cap, transform:CGAffineTransform(a:-1,b:0,c:0,d:1,tx:128,ty:0))
        ivory(c, outline(caps,4.6))

        // Lua fills both caps with the active controller’s trigger names.
    }

    static func party(_ c: CGContext) {
        let heads = CGMutablePath()
        heads.addEllipse(in:CGRect(x:52,y:30,width:24,height:24))
        for x in [21,87] { heads.addEllipse(in:CGRect(x:x,y:39,width:20,height:20)) }
        ivory(c, heads)
        let group = CGMutablePath()
        group.move(to:p(42,95))
        group.addLine(to:p(42,85))
        group.addCurve(to:p(86,85), control1:p(42,55), control2:p(86,55))
        group.addLine(to:p(86,95))
        group.closeSubpath()
        let side = CGMutablePath()
        side.move(to:p(32,94))
        side.addLine(to:p(13,94))
        side.addLine(to:p(13,86))
        side.addCurve(to:p(35,68), control1:p(13,73), control2:p(22,65))
        group.addPath(side)
        group.addPath(side, transform:CGAffineTransform(a:-1,b:0,c:0,d:1,tx:128,ty:0))
        ivory(c, outline(group,5.75))
    }

    static func forms(_ c: CGContext) {
        let wing = CGMutablePath()
        wing.move(to:p(25,10))
        wing.addCurve(to:p(60,58), control1:p(22,35), control2:p(62,23))
        wing.addCurve(to:p(25,10), control1:p(49,39), control2:p(7,42))
        wing.move(to:p(12,33))
        wing.addCurve(to:p(54,63), control1:p(21,48), control2:p(42,39))
        wing.addCurve(to:p(12,33), control1:p(36,51), control2:p(13,62))
        wing.move(to:p(18,58))
        wing.addCurve(to:p(49,70), control1:p(27,65), control2:p(40,57))
        wing.addCurve(to:p(18,58), control1:p(40,66), control2:p(24,80))

        let plume = CGMutablePath()
        plume.addPath(wing)
        plume.addPath(wing, transform:CGAffineTransform(a:-1,b:0,c:0,d:1,tx:128,ty:0))
        plume.addPath(path([(64,48),(68,55),(64,62),(60,55)],closed:true))
        plume.move(to:p(48,55))
        plume.addQuadCurve(to:p(64,71), control:p(57,60))
        plume.addQuadCurve(to:p(80,55), control:p(71,60))
        plume.addQuadCurve(to:p(69,79), control:p(72,69))
        plume.addCurve(to:p(63,120), control1:p(82,97), control2:p(70,103))
        plume.addCurve(to:p(48,55), control1:p(66,92), control2:p(70,85))
        plume.move(to:p(58,82))
        plume.addQuadCurve(to:p(58,108), control:p(46,94))
        plume.addQuadCurve(to:p(58,82), control:p(63,94))
        ivory(c,plume)
    }

    static func controller(_ c: CGContext) {
        let body = CGMutablePath()
        body.move(to:p(64,39))
        body.addLine(to:p(49,39))
        body.addCurve(to:p(20,46), control1:p(39,29), control2:p(26,33))
        body.addCurve(to:p(13,86), control1:p(15,56), control2:p(11,76))
        body.addCurve(to:p(33,89), control1:p(15,97), control2:p(25,98))
        body.addLine(to:p(44,78))
        body.addQuadCurve(to:p(53,75), control:p(47,75))
        body.addLine(to:p(75,75))
        body.addQuadCurve(to:p(84,78), control:p(81,75))
        body.addLine(to:p(95,89))
        body.addCurve(to:p(115,86), control1:p(103,98), control2:p(113,97))
        body.addCurve(to:p(108,46), control1:p(117,76), control2:p(113,56))
        body.addCurve(to:p(79,39), control1:p(102,33), control2:p(89,29))
        body.closeSubpath()
        ivory(c,outline(body,5))
        let controls = CGMutablePath()
        controls.addRect(CGRect(x:34,y:47,width:7,height:22))
        controls.addRect(CGRect(x:26.5,y:54.5,width:22,height:7))
        for (x,y) in [(91,48),(101,58),(91,68),(81,58)] {
            controls.addEllipse(in:CGRect(x:x-4,y:y-4,width:8,height:8))
        }
        ivory(c,controls)
    }

    static func star(_ c: CGContext) {
        let center = p(64,64)
        let glow = CGGradient(colorsSpace:nil,
            colors:[ink(0xFFF5B7), ink(0xFFB02B,0.58), ink(0xF9950E,0.18), ink(0xF9950E,0)] as CFArray,
            locations:[0,0.20,0.51,1])!
        c.drawRadialGradient(glow, startCenter:center, startRadius:0, endCenter:center, endRadius:63, options:[])
        for i in 0..<4 {
            c.saveGState()
            c.translateBy(x:64,y:64)
            c.rotate(by:CGFloat(i) * .pi / 2)
            let tip: CGFloat = i%2 == 0 ? 56 : 52
            fill(c,path([(0,-tip),(-9,-9),(0,0)],closed:true),ink(0xFFE781))
            fill(c,path([(0,-tip),(9,-9),(0,0)],closed:true),ink(0xFFA611))
            fill(c,path([(0,-tip),(-1.6,0),(1.6,0)],closed:true),ink(0xFFFFDC))
            c.restoreGState()
        }
        fill(c,path([(64,48),(69,59),(80,64),(69,69),(64,80),(59,69),(48,64),(59,59)],closed:true),
             ink(0xFFFFEE))
    }

    static func arrow(_ c: CGContext) {
        let shape = path([(18,64),(103,12),(90,64),(103,116)],closed:true)
        shade(c,shape)
        metal(c,shape,[0xFFFBE0,0xFFDF71,0xE68B13,0x7E3607])
        fill(c,path([(25,64),(98,19),(72,64)],closed:true),ink(0xFFCA49))
        fill(c,path([(98,19),(86,64),(72,64)],closed:true),ink(0xE77D0B))
        fill(c,path([(25,64),(98,109),(72,64)],closed:true),ink(0x9E490D))
        fill(c,path([(98,109),(86,64),(72,64)],closed:true),ink(0xC05E0B))
        fill(c,path([(18,64),(72,62),(90,64),(72,66)],closed:true),ink(0xFFF6B7))
        fill(c,path([(103,12),(73,66),(70,64)],closed:true),ink(0xFFFFD1))
    }

    static func render() {
        texture("Menu/Glyphs",512,256) { c in
            let cells: [(CGContext)->Void] = [
                { squares($0,columns:3) }, triggers, party, { squares($0,columns:2) },
                forms, controller, star, arrow
            ]
            for (index,draw) in cells.enumerated() {
                c.saveGState()
                c.translateBy(x:CGFloat(index%4)*128,y:CGFloat(index/4)*128)
                c.clip(to:CGRect(x:0,y:0,width:128,height:128))
                draw(c)
                c.restoreGState()
            }
        }
    }
}

CompassIcons.render()
