import SwiftUI

/// The fire on the shore and whoever sits at it.
extension Fireside {
    // MARK: - Around the fire

    /// 0 to 1 while he is quoting scripture: his hand goes up and the camera leans in.
    var quoting: Double {
        var spans: [(from: Double, to: Double)] = []
        for cue in story.cues where cue.ref != nil {
            if let last = spans.last, cue.start - last.to < 0.6 { spans[spans.count - 1].to = cue.end } else { spans.append((cue.start, cue.end)) }
        }
        return spans.reduce(0) { max($0, min(ease((time - $1.from + 0.3) / 0.9), ease(($1.to - time + 0.7) / 0.9))) }
    }

    func fireside(_ context: GraphicsContext, _ t: Double, guest: Double?) {
        var g = context
        let near = 1 + 0.16 * quoting * (1 - ease((guest ?? 0) / 1.4))
        g.translateBy(x: 840, y: 420)
        g.scaleBy(x: near, y: near)
        g.translateBy(x: -840, y: -420)
        sky(g, [0x070b1c, 0x171e4a, 0x4a3763], to: 740)
        stars(g, t, 170, below: 600)
        glow(g, 1600, 170, 260, 0xbfd0ff, 0.22)
        oval(g, 1600, 170, 56, 56, 0xf4f1dc)
        oval(g, 1578, 156, 12, 12, 0xd9d5bd)
        oval(g, 1618, 190, 8, 8, 0xd9d5bd)
        let fall = (t + 6).truncatingRemainder(dividingBy: 11) / 0.9
        if fall < 1 { line(g, 300 + 420 * fall, 70 + 160 * fall, 380 + 420 * fall, 100 + 160 * fall, 0xffffff, 3, sin(fall * .pi)) }
        // hills, the lake of Galilee, the near bank
        fill(g, blob([-100, 700, 200, 560, 520, 660, 820, 720, 1100, 640, 1400, 540, 1700, 650, 1900, 700, 2020, 640, 2020, 800, 2020, 800, 960, 800, -100, 800]), 0x1d2146)
        box(g, -100, 690, 2120, 90, 0x222c5c)
        for i in 0..<46 {
            let x = rand(i) * 1960 - 20, y = 698 + rand(i + 90) * 70
            let shine = 0.12 + 0.18 * max(0, sin(t * 1.3 + rand(i + 7) * 9))
            line(g, x, y, x + 24 + rand(i + 3) * 50, y, 0xcfdcff, 3, shine)
        }
        fill(g, blob([-100, 770, 300, 735, 700, 775, 1100, 800, 1500, 765, 1800, 740, 2020, 760, 2020, 1180, 2020, 1180, 960, 1180, -100, 1180]), 0x17111f)
        olive(g, 190, 800, 1.25, t)
        olive(g, 1780, 790, 1.0, t + 2)

        let flicker = 1 + 0.08 * wobble(t * 2.2, 1) + 0.05 * wobble(t * 5.1, 4)
        glow(g, 1253, 850, 760 * flicker, 0xff8a2a, 0.34)
        fill(g, blob([470, 960, 470, 820, 640, 790, 760, 760, 930, 800, 1100, 850, 1070, 965, 760, 1010, 430, 960]), 0x2b2030)
        if let guest { g.drawLayer { var layer = $0; layer.opacity = ease(guest / 0.8); layer.drawLayer { traveller($0, t, guest) } } }
        jesus(g, t, welcome: ease((guest ?? 0) / 1.4))
        campfire(g, t, 1258, 884)
        glow(g, 1253, 870, 250 * flicker, 0xffc060, 0.28)
    }

    func campfire(_ g: GraphicsContext, _ t: Double, _ x: Double, _ y: Double) {
        for i in 0..<9 {
            let a = Double(i) / 9 * 2 * .pi
            oval(g, x + cos(a) * 130, y + sin(a) * 30 - 4, 34, 22, i % 2 == 0 ? 0x4a3b40 : 0x5a4648)
        }
        line(g, x - 110, y + 6, x + 80, y - 40, 0x4b2a18, 34)
        line(g, x + 110, y + 4, x - 76, y - 38, 0x5c331b, 34)
        let tongues: [(dx: Double, w: Double, h: Double, color: UInt32)] = [
            (-48, 52, 150, 0xc8321e), (46, 56, 170, 0xd9431f), (0, 82, 250, 0xf06a1c),
            (-22, 52, 185, 0xff9a22), (26, 48, 160, 0xffb52e), (2, 34, 112, 0xffe27a), (0, 18, 62, 0xfff6d5),
        ]
        for (i, f) in tongues.enumerated() {
            let s = Double(i) * 1.9
            let h = f.h * (1 + 0.16 * wobble(t * 4.3, s) + 0.09 * wobble(t * 9.1, s + 3))
            let lean = 20 * wobble(t * 3.1, s + 1), bx = x + f.dx, by = y - 16
            var flame = Path()
            flame.move(to: pt(bx - f.w, by - 26))
            flame.addCurve(to: pt(bx + lean, by - h), control1: pt(bx - f.w * 1.05, by - h * 0.55), control2: pt(bx + lean * 0.2 - 10, by - h * 0.62))
            flame.addCurve(to: pt(bx + f.w, by - 26), control1: pt(bx + lean + 14, by - h * 0.58), control2: pt(bx + f.w * 1.1, by - h * 0.5))
            flame.addQuadCurve(to: pt(bx - f.w, by - 26), control: pt(bx, by + 30))
            g.fill(flame, with: .color(rgb(f.color, 0.93)))
        }
        for i in 0..<38 {
            let life = 2.2 + rand(i) * 2.4
            let age = (t + rand(i + 50) * 9).truncatingRemainder(dividingBy: life) / life
            let ex = x + (rand(i + 9) - 0.5) * 130 + sin(t * 1.7 + Double(i)) * 34 * age
            let ey = y - 90 - age * (260 + rand(i + 4) * 260)
            oval(g, ex, ey, 3.6 * (1 - age) + 0.6, 3.6 * (1 - age) + 0.6, 0xffb347, 1 - age)
        }
    }

    /// The stranger: walks in from the dark and sits across the fire.
    func traveller(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        let walk = ease(since / 3.2)
        var p = g
        p.translateBy(x: 1800 - 400 * walk, y: 690 + (walk < 1 ? abs(sin(since * 6)) * -12 : 40 * ease((since - 3.2) / 0.8)))
        line(p, -74, -60, -110, 250, 0x6b4a30, 12)
        fill(p, blob([0, -20, -90, 20, -100, 250, 0, 280, 100, 250, 90, 20, 0, -20]), 0x2f3b4f)
        oval(p, -2, -52, 46, 54, 0x8a5a41)
        fill(p, blob([-52, -30, -66, -124, 0, -122, 66, -124, 52, -30, 34, -92, 0, -90, -34, -92, -52, -30]), 0x3d4a62)
        fill(p, blob([-30, -34, -34, 26, 0, 34, 34, 26, 30, -34, 0, -10, -30, -34]), 0x2a1c14)
        for side in [-17.0, 13] {
            oval(p, side, -58, 8, 5, 0xe9d9c3)
            oval(p, side - 2, -58, 4, 4, 0x140c08)
            line(p, side - 11, -70, side + 9, -72, 0x2a1c14, 5)
        }
        line(p, -4, -56, -9, -36, 0x6a402c, 5)
        line(p, -16, -22, 10, -22, 0xb06a52, 5, walk)
        line(p, -88, 28, -97, 236, 0xff9a4a, 9, 0.6 * walk)   // firelight along the side that faces the fire
        line(p, -58, -84, -46, -34, 0xff9a4a, 6, 0.6 * walk)
    }
}
