// AstraPad party artwork. Concatenate after Canvas.swift and run with Swift.
// All marks are paths. The WoW client supplies class art, roles and text.
private let sea = 0x53F9DA, pearl = 0xE2FBFF, midnight = 0x081321

private func facet(_ points: [(CGFloat, CGFloat)]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
    path.closeSubpath()
    return path
}

private func plate(_ left: CGFloat, _ top: CGFloat, _ right: CGFloat, _ bottom: CGFloat,
                   _ cut: CGFloat) -> CGPath {
    facet([(left+cut,top),(right-cut,top),(right,top+cut),(right,bottom-cut),
           (right-cut,bottom),(left+cut,bottom),(left,bottom-cut),(left,top+cut)])
}

private func fill(_ c: CGContext, _ path: CGPath, _ color: Int, _ alpha: CGFloat = 1) {
    c.setFillColor(ink(color, alpha))
    c.addPath(path)
    c.fillPath()
}

private func edge(_ c: CGContext, _ path: CGPath, _ width: CGFloat, _ color: Int, _ alpha: CGFloat = 1) {
    c.setStrokeColor(ink(color, alpha))
    c.setLineWidth(width)
    c.addPath(path)
    c.strokePath()
}

// Aura slots have a 3:4 aspect ratio. A point below the icon marks a
// beneficial effect. The opposing point above a debuff meets its dispel bar.
private func aura(_ c: CGContext, _ debuff: Bool, _ draw: () -> Void) {
    c.saveGState()
    if debuff {
        c.translateBy(x: 0, y: 128)
        c.scaleBy(x: 1, y: -1)
    }
    draw()
    c.restoreGState()
}

private let window = plate(8, 8, 88, 104, 7)
private func auraFrame(_ c: CGContext, _ debuff: Bool) {
    let rim = plate(6, 6, 90, 106, 9)
    let tint = debuff ? 0xFF786F : sea
    let tip = facet([(26,104),(70,104),(48,120)])
    fill(c, tip, midnight)
    edge(c, tip, 4, midnight)
    edge(c, rim, 10, midnight)
    edge(c, rim, 4, tint)
    fill(c, facet([(32,104),(64,104),(48,116)]), tint)
    fill(c, facet([(48,103),(60,103),(48,114)]), pearl, 0.62)
    fill(c, facet([(4,15),(15,4),(40,4),(18,8),(4,30)]), pearl, 0.72)
}

texture("PartyDetails", 256, 128) { c in
    for harmful in [false, true] {
        aura(c, harmful) { auraFrame(c, harmful) }
        c.translateBy(x: 96, y: 0)
    }
    // A 50 x 50 opening for live class art or a portrait.
    let frame = plate(5, 5, 59, 59, 8)
    edge(c, frame, 8, midnight)
    edge(c, frame, 3, 0x91B6CB)
    fill(c, facet([(3,13),(13,3),(38,3),(14,7),(3,21)]), pearl)
    fill(c, facet([(61,51),(51,61),(27,61),(51,56),(61,41)]), sea)

    c.translateBy(x: 0, y: 64)
    let badge = plate(5, 5, 59, 59, 12)
    fill(c, badge, midnight)
    edge(c, badge, 8, midnight)
    edge(c, badge, 4, sea)
    fill(c, facet([(8,18),(18,8),(46,8),(56,18),(56,23),(8,40)]), sea, 0.15)
}

texture("StatusGloss", 256, 128) { c in
    for harmful in [false, true] {
        aura(c, harmful) {
            c.addPath(window)
            c.clip()
            if harmful {
                c.translateBy(x: 0, y: 112)
                c.scaleBy(x: 1, y: -1)
            }
            fill(c, facet([(6,6),(90,6),(90,25),(6,60)]), pearl, 0.14)
            fill(c, facet([(6,6),(56,6),(6,48)]), pearl, 0.15)
            fill(c, facet([(6,97),(90,67),(90,106),(6,106)]), midnight, 0.17)
        }
        c.translateBy(x: 96, y: 0)
    }
}

for harmful in [false, true] {
    texture(harmful ? "StatusDebuffMask" : "StatusBuffMask", 128, 128) { c in
        // WoW stretches the mask over the full 96 x 128 slot.
        c.scaleBy(x: 128.0 / 96.0, y: 1)
        aura(c, harmful) { fill(c, window, 0xFFFFFF) }
    }
}

texture("StatusCleanse", 128, 32) { c in
    let wing = facet([(3,7),(52,7),(64,3),(76,7),(125,7),(114,17),(80,17),(64,29),(48,17),(14,17)])
    edge(c, wing, 4, midnight)
    fill(c, wing, 0x70DFFF)
    fill(c, facet([(8,8),(120,8),(109,13),(19,13)]), pearl)
    fill(c, facet([(52,12),(64,5),(76,12),(64,24)]), 0xFFFFFF)
}

// Nine-slices reserve 16px per corner. Keep every detail in the corners
// or along a continuous edge so the middle can stretch with the party row.
for state in ["Hard", "Soft", "Both"] {
    texture("Party" + state, 64, 64) { c in
        let soft = state != "Hard"
        let accent = soft ? 0xFFD06C : sea
        let frame = plate(6, 6, 58, 58, 6)
        fill(c, frame, midnight, 0.66)
        edge(c, frame, 6, midnight, 0.85)
        edge(c, frame, soft ? 2 : 1.5, accent)
        if state == "Both" {
            edge(c, plate(3, 3, 61, 61, 8), 1.5, sea)
        }
        if soft {
            fill(c, facet([(4,12),(9,15),(9,49),(4,52)]), accent)
        }
        fill(c, facet([(5,12),(12,5),(16,5),(5,16)]), pearl)
        fill(c, facet([(59,52),(52,59),(48,59),(59,48)]), pearl)
    }
}
