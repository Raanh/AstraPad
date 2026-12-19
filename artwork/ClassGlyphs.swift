// Class shortcut artwork, rendered after Canvas.swift. The tile, trim and
// controller labels are separate in-game layers shared with the crossbar.
private enum ClassGlyphs {
    static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    static func facet(_ vertices: [(CGFloat,CGFloat)]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: vertices.map { p($0.0,$0.1) })
        path.closeSubpath()
        return path
    }

    static func aura(_ c: CGContext, _ color: Int) {
        let center = p(64,64)
        let ramp = CGGradient(colorsSpace:nil, colors:[ink(color,0.52),ink(color,0)] as CFArray, locations:nil)!
        c.drawRadialGradient(ramp,startCenter:center,startRadius:4,endCenter:center,endRadius:62,options:[])
    }

    static func wash(_ c: CGContext, _ path: CGPath, _ colors: [Int]) {
        c.saveGState()
        let box = path.boundingBoxOfPath
        c.addPath(path)
        c.clip()
        let ramp = CGGradient(colorsSpace: nil, colors: colors.map { ink($0) } as CFArray, locations: nil)!
        c.drawLinearGradient(ramp, start: p(64,box.minY), end: p(64,box.maxY), options: [])
        c.restoreGState()
    }

    static func relief(_ c: CGContext, _ path: CGPath, _ colors: [Int]) {
        c.saveGState()
        c.setLineJoin(.round)
        c.setLineWidth(4)
        c.setStrokeColor(ink(0x1C0E13,0.96))
        c.setShadow(offset: .zero, blur: 5, color: ink(0x05040D,0.8))
        c.addPath(path)
        c.strokePath()
        c.restoreGState()
        wash(c,path,colors)
        c.saveGState()
        c.addPath(path)
        c.clip()
        c.translateBy(x: 0, y: 3)
        c.addPath(path)
        c.setStrokeColor(ink(0xFFFFFF,0.44))
        c.setLineWidth(4)
        c.strokePath()
        c.restoreGState()
    }

    // Three hooked talons, with a bright edge facing into each cut.
    static func claw(_ c: CGContext) {
        aura(c,0x993AFF)
        for (x,y,length) in [(65,10,83),(98,8,109),(118,33,83)] as [(CGFloat,CGFloat,CGFloat)] {
            let talon = CGMutablePath()
            talon.move(to:p(x,y))
            talon.addQuadCurve(to:p(x-55,y+length),control:p(x-54,y+28))
            talon.addQuadCurve(to:p(x+1,y+26),control:p(x-32,y+length*0.52))
            talon.addLine(to:p(x-4,y+24))
            talon.closeSubpath()
            relief(c,talon,[0xF9F3FF,0xDFACFF,0xB452FF,0x7429BC])
            let tip = CGMutablePath()
            tip.move(to:p(x,y))
            tip.addQuadCurve(to:p(x-55,y+length),control:p(x-54,y+28))
            tip.addQuadCurve(to:p(x,y),control:p(x-42,y+32))
            wash(c,tip,[0xFFFFFF,0xF5D6FF,0xC276FF])
        }
    }

    static func paw(_ c: CGContext, _ colors: [Int]) {
        let toes: [(CGFloat,CGFloat,CGFloat,CGFloat)] = [
            (23,54,-0.43,16), (49,30,-0.16,18), (79,30,0.16,18), (105,54,0.43,16)
        ]
        for (x,y,angle,radius) in toes {
            c.saveGState()
            c.translateBy(x:x,y:y)
            c.rotate(by:angle)
            relief(c,CGPath(ellipseIn:CGRect(x:-11,y:-radius,width:22,height:radius*2),transform:nil),colors)
            c.restoreGState()
        }
        let pad = CGMutablePath()
        pad.move(to:p(64,55))
        pad.addCurve(to:p(96,83),control1:p(80,55),control2:p(81,70))
        pad.addCurve(to:p(83,111),control1:p(110,97),control2:p(99,114))
        pad.addCurve(to:p(45,111),control1:p(70,109),control2:p(58,109))
        pad.addCurve(to:p(32,83),control1:p(29,114),control2:p(18,97))
        pad.addCurve(to:p(64,55),control1:p(47,70),control2:p(48,55))
        pad.closeSubpath()
        relief(c,pad,colors)
    }

    static func beast(_ c: CGContext) {
        aura(c,0x84AD22)
        c.saveGState()
        c.translateBy(x:6,y:20)
        c.scaleBy(x:0.91,y:0.86)
        paw(c,[0xFFFFCE,0xD6F579,0x78AB2B])
        c.restoreGState()
        for (x,y) in [(17,33),(47,5),(81,5),(111,33)] as [(CGFloat,CGFloat)] {
            relief(c,facet([(x,y),(x+6,y+17),(x-6,y+17)]),[0xFFFFFF,0xFFC65D])
        }
    }

    static func spark(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
        let shape = CGMutablePath()
        shape.move(to:p(x,y-size))
        for (dx,dy) in [(0.8,0.0),(0,1.0),(-0.8,0.0),(0,-1.0)] as [(CGFloat,CGFloat)] {
            shape.addQuadCurve(to:p(x+dx*size,y+dy*size),control:p(x,y))
        }
        shape.closeSubpath()
        wash(c,shape,[0xFFFFE9,0xF8FFE5,0xD9FF7F])
    }

    static func fire(_ c: CGContext) {
        aura(c,0x57E600)
        let flame = CGMutablePath()
        flame.move(to:p(56,9))
        flame.addCurve(to:p(86,68),control1:p(84,26),control2:p(90,41))
        flame.addQuadCurve(to:p(101,53),control:p(97,64))
        flame.addCurve(to:p(65,118),control1:p(118,87),control2:p(100,118))
        flame.addCurve(to:p(28,57),control1:p(29,118),control2:p(9,88))
        flame.addQuadCurve(to:p(37,76),control:p(27,69))
        flame.addCurve(to:p(56,9),control1:p(34,48),control2:p(69,41))
        flame.closeSubpath()
        relief(c,flame,[0xEEFF84,0xA7FF12,0x35D618,0x00964C])

        let core = CGMutablePath()
        core.move(to:p(67,49))
        core.addCurve(to:p(81,87),control1:p(68,65),control2:p(79,70))
        core.addQuadCurve(to:p(87,79),control:p(86,84))
        core.addCurve(to:p(65,114),control1:p(92,99),control2:p(80,114))
        core.addCurve(to:p(67,49),control1:p(31,113),control2:p(43,82))
        core.closeSubpath()
        wash(c,core,[0xA1FF30,0xE2FF64,0xFFFFE5])
        spark(c,30,35,16)
        spark(c,97,30,12)
    }

    static func arrow(_ c: CGContext) {
        aura(c,0x93C433)
        // Fletching, shaft and two facets of the broadhead.
        relief(c,facet([(15,79),(47,47),(47,81),(81,81),(49,113),(15,113)]),
            [0xE7FF9A,0x80DF49,0x268F4B])
        relief(c,facet([(10,110),(84,36),(92,44),(18,118)]),[0xFFFECD,0xFFDA74,0xDE8834])
        relief(c,facet([(116,12),(98,81),(78,50),(47,30)]),[0xFFFFFF,0xBBFAF2,0x64A8C8])
        wash(c,facet([(116,12),(78,50),(98,81)]),[0xF5FFFE,0x76CFE6,0x3B6C9E])
        wash(c,facet([(116,12),(84,54),(78,50),(73,45)]),[0xFFFFFF,0xF8FFFF])
        spark(c,100,17,13)
    }

    static func forms(_ c: CGContext) {
        aura(c,0xFF8F27)
        // Symmetric leaf tips wrap around a smaller amber paw.
        for side in [-1,1] as [CGFloat] {
            c.saveGState()
            c.translateBy(x:64,y:0)
            c.scaleBy(x:side,y:1)
            let leaf = CGMutablePath()
            leaf.move(to:p(3,116))
            leaf.addCurve(to:p(56,48),control1:p(28,92),control2:p(47,98))
            leaf.addQuadCurve(to:p(3,116),control:p(66,111))
            relief(c,leaf,[0xEBFF98,0x9DEB4B,0x269453])
            let vein = CGMutablePath()
            vein.move(to:p(3,116))
            vein.addQuadCurve(to:p(51,80),control:p(44,100))
            vein.addQuadCurve(to:p(3,116),control:p(45,105))
            wash(c,vein,[0xDAFC6D,0xEEFFAF])
            c.restoreGState()
        }
        c.saveGState()
        c.translateBy(x:16,y:2)
        c.scaleBy(x:0.75,y:0.80)
        paw(c,[0xFFF9BD,0xFFC557,0xFC7221])
        c.restoreGState()
    }

    static let gold = [0xFFFAD1,0xFFD25B,0xCC6B24]

    static func holy(_ c: CGContext) {
        aura(c,0xFFA421)
        let halo = CGPath(ellipseIn:CGRect(x:27,y:24,width:74,height:74),transform:nil)
        relief(c,halo.copy(strokingWithWidth:8,lineCap:.round,lineJoin:.round,miterLimit:1),gold)
        for side in [-1,1] as [CGFloat] {
            c.saveGState()
            c.translateBy(x:64,y:0)
            c.scaleBy(x:side,y:1)
            relief(c,facet([(17,48),(57,32),(49,54),(38,58),(46,62),(31,75),(14,69)]),gold)
            c.restoreGState()
        }
        relief(c,facet([(64,6),(78,44),(111,57),(77,71),(64,121),(51,71),(17,57),(50,44)]),
            [0xFFFFF8,0xFFE972,0xFFA523])
        wash(c,facet([(64,18),(70,51),(98,57),(70,64),(64,102),(58,64),(30,57),(58,51)]),
            [0xFFF9D1,0xFFFFFF,0xFFF6CD])
        wash(c,facet([(64,45),(72,57),(64,69),(56,57)]),[0xFFF9FD,0xFF87CC,0xC74883])
    }

    static func swords(_ c: CGContext) {
        aura(c,0xE34825)
        for side in [-1,1] as [CGFloat] {
            c.saveGState()
            c.translateBy(x:64,y:64)
            c.scaleBy(x:side,y:1)
            c.rotate(by:.pi/4)
            relief(c,facet([(-7,70),(-7,30),(7,30),(7,70)]),[0xFFCB57,0xEC5838,0x8B1524])
            relief(c,facet([(0,-73),(12,-52),(10,32),(-10,32),(-12,-52)]),
                [0xFFFFFF,0xD4EEFF,0x829EC4])
            wash(c,facet([(0,-73),(12,-52),(10,32),(0,32)]),[0xDEEFFF,0x78ADD8,0x365482])
            wash(c,facet([(0,-73),(2,31),(-3,31)]),[0xFFFFFF,0xE7FFFF])
            relief(c,facet([(-29,21),(-11,25),(11,25),(29,21),(23,37),(0,42),(-23,37)]),gold)
            relief(c,facet([(0,23),(10,33),(0,44),(-10,33)]),[0xFFDD78,0xFF503B,0x9A1533])
            relief(c,facet([(-11,61),(11,61),(8,73),(-8,73)]),gold)
            c.restoreGState()
        }
    }
}

// Row-major order matches classSlots in ClassWheels.lua. Last cell is empty.
texture("Menu/ClassGlyphs",512,256) { c in
    let cells = [ClassGlyphs.claw,ClassGlyphs.fire,ClassGlyphs.beast,ClassGlyphs.arrow,
                 ClassGlyphs.forms,ClassGlyphs.holy,ClassGlyphs.swords]
    for (index,draw) in cells.enumerated() {
        c.saveGState()
        c.translateBy(x:CGFloat(index%4)*128,y:CGFloat(index/4)*128)
        // Keep soft shadows out of the adjacent icon at fractional UI scales.
        c.clip(to:CGRect(x:2,y:2,width:124,height:124))
        draw(c)
        c.restoreGState()
    }
}
