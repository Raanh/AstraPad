// Star Compass. All metal, constellations and glints are original vector paths.
// Coordinates start at noon and increase clockwise. The menu rotates only the
// transparent focus light, leaving the highlights on the instrument stationary.
import AppKit

private let tau = CGFloat.pi * 2
private let hub = CGPoint(x:512,y:512)
private let brass = [0x5C2D12,0xF5AE49,0xFFF9BD,0xBD772E,0x7B431D,0xFFCE65,0xFFF4AE,0x884619]
private let bronze = [0x321908,0xA96936,0xF6CE89,0xAA6433,0x57341E,0x93542C,0x59351D]
private let steel = [0x352A27,0x665144,0x50403E,0x332D30,0x27232A,0x554240,0x65534B]
private var seed: UInt64 = 512
private func rand() -> CGFloat {
    seed = seed &* 6364136223846793005 &+ 1
    return CGFloat(seed >> 40)/16777216
}
private func at(_ o:CGPoint,_ r:CGFloat,_ a:CGFloat)->CGPoint {
    CGPoint(x:o.x+sin(a)*r,y:o.y-cos(a)*r)
}
private func circle(_ p:CGPoint,_ r:CGFloat)->CGRect {
    CGRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r)
}
private func line(_ c:CGContext,_ x:CGPoint,_ y:CGPoint,_ color:CGColor,_ w:CGFloat) {
    c.setStrokeColor(color); c.setLineWidth(w); c.move(to:x); c.addLine(to:y); c.strokePath()
}
private func path(_ c:CGContext,_ pts:[CGPoint]) {
    c.beginPath(); c.addLines(between:pts); c.closePath()
}
private func ramp(_ cs:[CGColor])->CGGradient {
    CGGradient(colorsSpace:CGColorSpace(name:CGColorSpace.sRGB)!,colors:cs as CFArray,locations:nil)!
}
private func light(_ c:CGContext,_ p:CGPoint,_ r:CGFloat,_ colors:[CGColor]) {
    c.drawRadialGradient(ramp(colors),startCenter:p,startRadius:0,endCenter:p,endRadius:r,options:[])
}
private func shine(_ c:CGContext,_ p:CGPoint,_ r:CGFloat,_ colors:[Int],_ reverse:Bool=false) {
    c.saveGState(); c.addEllipse(in:circle(p,r)); c.clip()
    let a:CGFloat = reverse ? 2.45 : -0.69
    c.drawLinearGradient(ramp(colors.map{ink($0)}),start:at(p,r,a),end:at(p,-r,a),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    c.restoreGState()
}
private func star(_ c:CGContext, _ p:CGPoint,_ r:CGFloat, _ color:Int=0xFFCF68) {
    light(c,p,r*1.6,[ink(color,0.65),ink(color,0.12),ink(color,0)])
    let pts=(0..<8).map { at(p,$0%2==0 ? r : r*0.19,CGFloat($0)*tau/8) }
    path(c,pts); c.setFillColor(ink(0xFFF9DA)); c.fillPath()
}
private func metalDust(_ c:CGContext, _ o:CGPoint,_ r:CGFloat,_ width:CGFloat,_ count:Int) {
    for _ in 0..<count {
        let a=rand()*tau, d=r-rand()*width
        let color = ink(rand()<0.5 ? 0x0F0804 : 0xFFE9B8,0.04+rand()*0.16)
        line(c,at(o,d,a),at(o,d-rand()*1.8,a+rand()*0.02),color,0.5+rand()*1.1)
    }
}
private func spike(_ c:CGContext,_ origin:CGPoint,_ a:CGFloat,_ w:CGFloat,_ l:CGFloat) {
    let v=[at(origin,l,a),at(origin,w,a+tau/4),at(origin,w*0.68,a+tau/2),at(origin,w,a-tau/4)]
    path(c,v); c.setLineWidth(4); c.setStrokeColor(ink(0x170F0C)); c.strokePath()
    for i in 0..<4 {
        path(c,[origin,v[i],v[(i+1)%4]])
        c.setFillColor(ink([0xA8591C,0x733314,0xFBA834,0xFFD66C][i])); c.fillPath()
    }
    path(c,v); c.setLineWidth(1.6); c.setStrokeColor(ink(0xFFD38C)); c.strokePath()
    line(c,origin,v[0],ink(0xFFFBDC),1.6)
}
private func sky(_ c:CGContext,_ o:CGPoint,_ r:CGFloat,_ count:Int) {
    light(c,o,r,[ink(0x162E50),ink(0x111F39),ink(0x0C152B),ink(0x070D1C)])
    c.saveGState(); c.addEllipse(in:circle(o,r-1)); c.clip()
    for _ in 0..<40 {
        let p=at(o,r*rand(),tau*rand())
        let blue = rand()<0.48 ? 0x346EB1 : 0x393876
        light(c,p,r*0.58,[ink(blue,0.16),ink(blue,0.05),ink(blue,0)])
    }
    for _ in 0..<count {
        let p=at(o,r*sqrt(rand()),tau*rand())
        let size = 0.25+rand()
        c.setFillColor(ink(0xD5EDFF,0.12+rand()*0.54)); c.fillEllipse(in:circle(p,size))
    }
    c.restoreGState()
}
private func dial(_ c:CGContext) {
    light(c,hub,478,[ink(0,0.93),ink(0,0.92),ink(0,0.75),ink(0,0.0)])
    shine(c,hub,436,[0x100C09,0x09090B])
    shine(c,hub,433,bronze)
    shine(c,hub,431,brass)
    shine(c,hub,428,bronze,true)
    shine(c,hub,425,[0x100F15,0x30222A])
    shine(c,hub,422,steel)
    metalDust(c,hub,422,24,14200)
    for i in 0..<240 {
        let a=CGFloat(i)*tau/240
        let length:CGFloat = i%12==0 ? 17 : (i%3==0 ? 10 : 5)
        let weight:CGFloat = i%3==0 ? 2.6 : 1.4
        line(c, at(hub,398,a+0.0026), at(hub,398+length,a+0.0026),ink(0xFFD58D,0.48),weight)
        line(c, at(hub,398,a), at(hub,398+length,a),ink(0x0D0909,0.96),weight)
    }
    shine(c,hub,400,[0x100C0B,0x231C1B])
    shine(c,hub,397,brass,true)
    shine(c,hub,394,bronze)
    sky(c,hub,390,2200)
    // Each line of stars travels through the open space between two icons.
    for i in 0..<5 {
        let a=(CGFloat(i)+0.5)*tau/5
        var prev:CGPoint?
        for j in 0..<7 {
            let d=223+CGFloat(j)*21 + rand()*16
            let p=at(hub,d,a+rand()*0.25-0.125)
            if let q=prev {line(c,q,p,ink(0xC0D6FF,0.48),1.1)}
            if j%3==1 {
                star(c,p,5+rand()*3,0xB6CEFF)
            } else {
                c.setFillColor(ink(0xE2EAFF,0.85)); c.fillEllipse(in:circle(p,1.9))
            }
            prev=p
        }
        let p=at(hub,155,a), q=at(hub,396,a)
        line(c,p,q,ink(0x020204,0.82),12)
        line(c,p,q,ink(0x825025),7)
        line(c,at(hub,155,a-0.012),at(hub,396,a-0.005),ink(0xFFD683,0.84),2.3)
        line(c,at(hub,155,a+0.016),at(hub,396,a+0.006),ink(0xD49351,0.6),1.2)
    }
    for i in 0..<10 {
        let a=CGFloat(i)*tau/10
        let major = i%2==0
        spike(c,at(hub,414,a),a,major ? 20 : 10,major ? 73 : 23)
    }
    for a:CGFloat in [-0.86,0.84,2.1,3.8] {star(c,at(hub,431,a),8)}
    shine(c,hub,179,[0x100F13,0x040608])
    shine(c,hub,174,bronze)
    shine(c,hub,170,brass)
    shine(c,hub,165,bronze,true)
    shine(c,hub,161,brass,true)
    shine(c,hub,159,[0x0A0704,0x140B01])
    sky(c,hub,155,300)
    star(c,at(hub,168,0),17)
    star(c,at(hub,171,2.67),7)
}
private func medal(_ c:CGContext,_ p:CGPoint,_ active:Bool) {
    light(c,p,127,[ink(0,0.9),ink(0,0.75),ink(0,0.92),ink(0,0)])
    shine(c,p,106,[0x100B08,0x030507])
    shine(c,p,103,active ? brass : bronze)
    shine(c,p,99,brass,true)
    shine(c,p,96,bronze)
    shine(c,p,92,active ? brass : steel,true)
    shine(c,p,90,[0x141722,0x0C1322,0x080C16,0x171C2C])
    metalDust(c,p,102,11,1200)
    if active {
        light(c,p,89,[ink(0x5D2804,0.47),ink(0xFF8F00,0.22),ink(0xE68418,0.68)])
        for i in 0..<14 {
            c.setStrokeColor(ink(0xFF9B17,0.07)); c.setLineWidth(2+CGFloat(i)*2.3)
            c.strokeEllipse(in:circle(p,99))
        }
        c.setStrokeColor(ink(0xFFF3AC)); c.setLineWidth(3.2); c.strokeEllipse(in:circle(p,99))
        star(c,at(p,99,-0.97),17); star(c,at(p,99,1.3),9)
    } else {
        star(c,at(p,98,-0.71),7)
    }
}
texture("Menu/Wheel",1024,1024) { c in dial(c) }
texture("Menu/Medals",512,256) { c in
    medal(c,CGPoint(x:128,y:128),false)
    medal(c,CGPoint(x:384,y:128),true)
}
texture("Menu/Light",512,512) { c in
    c.scaleBy(x:0.5,y:0.5)
    let half=tau/10-0.013
    let pts=(0...90).map {at(hub,389,CGFloat($0)/45*half-half)}
        + (0...90).map {at(hub,176,half-CGFloat($0)/45*half)}
    path(c,pts); c.clip()
    light(c,at(hub,303,0),290,[ink(0xFFAB16,0.86),ink(0xEB6606,0.5),ink(0x8B3E08,0.3),ink(0x8B3E08,0)])
    for _ in 0..<82 {
        let p=at(hub,182+rand()*208,(rand()*2-1)*half)
        star(c,p,1.4+rand()*3.8)
    }
}
// The world remains visible beneath the options. Increase contrast only
// behind text and controls, including at the edges on ultrawide displays.
texture("Menu/Veil",512,256) { c in
    let colors=[ink(0x030611,0.55),ink(0x030611,0.78),ink(0x040815,0.84),ink(0x040815,0.66),
                ink(0x03060D,0.52),ink(0x030710,0.37),ink(0x04070F,0.86)]
    c.drawLinearGradient(ramp(colors),start:CGPoint(x:0,y:0),end:CGPoint(x:0,y:256),options:[])
    c.saveGState(); c.scaleBy(x:1,y:0.68)
    light(c,CGPoint(x:392,y:118),225,[ink(0x0C1424,0.88),ink(0x0B101D,0.63),ink(0x0B101D,0)])
    c.restoreGState()
}

// The spell dial is shown at 256 UI units. Keep the 60-unit selection radius
// and eight sectors aligned with the game's stick directions, even for gaps.
texture("Menu/SpellWheel",512,512) { c in
    c.scaleBy(x:0.5,y:0.5)
    seed = 814
    light(c,hub,492,[ink(0,0.96),ink(0,0.95),ink(0,0.87),ink(0,0)])
    shine(c,hub,418,[0x070709,0x151016])
    shine(c,hub,413,bronze)
    shine(c,hub,407,brass)
    shine(c,hub,404,bronze,true)
    shine(c,hub,398,[0x0B0B11,0x291E1B])
    shine(c,hub,394,steel)
    metalDust(c,hub,409,30,6400)
    for i in 0..<128 {
        let a = CGFloat(i)*tau/128
        let outer: CGFloat = i%4 == 0 ? 393 : 387
        line(c,at(hub,375,a),at(hub,outer,a),ink(0x00010A,0.85),5)
        line(c,at(hub,375,a),at(hub,outer,a),ink(0xFFD58D,0.64),2)
    }
    shine(c,hub,377,brass,true)
    shine(c,hub,373,bronze)
    sky(c,hub,368,950)

    for i in 0..<8 {
        let a = CGFloat(i)*tau/8
        let mid = a + tau/16
        line(c,at(hub,108,mid),at(hub,373,mid),ink(0x05060D,0.92),9)
        line(c,at(hub,108,mid),at(hub,373,mid),ink(0xD29044,0.66),3)
        let pin = at(hub,370,mid)
        shine(c,pin,9,[0x0A0805,0x19131B])
        shine(c,pin,6,brass)

        let point = at(hub,240,a)
        light(c,point,70,[ink(0x76A5DC,0.19),ink(0x689EFF,0.06),ink(0x528DFF,0)])
        star(c,point,15,0xA7D6FF)
        spike(c,at(hub,398,a),a,i%2 == 0 ? 15 : 11,i%2 == 0 ? 55 : 32)
    }

    shine(c,hub,118,[0x06080D,0x22140F])
    shine(c,hub,114,bronze)
    shine(c,hub,110,brass,true)
    shine(c,hub,106,bronze,true)
    sky(c,hub,100,90)
    star(c,at(hub,110,-tau/8),12)
    star(c,at(hub,110,tau*3/8),7)
}

// White light takes the current theme's accent at runtime. The pointer sits
// beyond the spell icon so it stays visible as the highlighted icon grows.
texture("Menu/SpellFocus",512,512) { c in
    c.scaleBy(x:0.5,y:0.5)
    let half = tau/16 - 0.008
    let arc = (0...60).map {at(hub,369,CGFloat($0)/30*half-half)}
        + (0...60).map {at(hub,116,half-CGFloat($0)/30*half)}
    c.saveGState()
    path(c,arc)
    c.clip()
    light(c,at(hub,332,0),280,[ink(0xFFFFFF,0.78),ink(0xFFFFFF,0.41),ink(0xFFFFFF,0.08)])
    path(c,arc)
    c.setLineWidth(10)
    c.setStrokeColor(ink(0xFFFFFF,0.89))
    c.strokePath()
    c.restoreGState()
    let tip = [at(hub,358,-0.080),at(hub,325,0),at(hub,358,0.080),at(hub,347,0)]
    path(c,tip)
    c.setStrokeColor(ink(0,0.78))
    c.setLineWidth(7)
    c.strokePath()
    path(c,tip)
    c.setFillColor(ink(0xFFFFFF))
    c.fillPath()
}
