import SwiftUI

/// The city, the gourd and the cattle.
extension Fireside {
    /// `repented` is nil while Jonah is still preaching, then the seconds since the city took it to heart.
    func nineveh(_ g: GraphicsContext, _ t: Double, repented: Double?) {
        sky(g, [0x202552, 0x8a5474, 0xf2ab63], to: 700)
        glow(g, 1180, 470, 600, 0xffc474, 0.5)
        city(g)
        box(g, -100, 750, 2120, 430, 0x8d5f45)
        palm(g, 1720, 800, 0.9, t)
        // Jonah on his rock, arm out
        fill(g, blob([380, 900, 400, 740, 520, 735, 660, 730, 680, 900, 530, 930, 380, 900]), 0x4a3140)
        fill(g, blob([520, 520, 450, 560, 450, 745, 530, 750, 610, 745, 590, 560, 520, 520]), 0x7a5a3c)
        prophet(g, 522, 480, angry: 0)
        let jab = sin(t * 2.6) * 14
        line(g, 578, 590, 690, 516 + jab, 0x7a5a3c, 34)
        oval(g, 704, 508 + jab, 18, 15, 0xc08660)
        // the city listens in its best clothes, then puts on sackcloth one by one, down to the cattle
        let clothes: [UInt32] = [0x3f6f8a, 0x8a3f57, 0x4f7a4a, 0x9a7436, 0x6a4f8c]
        for row in 0..<2 {
            for i in 0..<7 {
                let n = row * 7 + i
                let down = repented.map { ease(($0 - 0.3 - Double((n * 5) % 14) * 0.16) / 0.7) } ?? 0
                let bow = 16 * down + 6 * down * max(0, sin(t * 1.1 + Double(n) * 0.8))
                penitent(g, 750 + Double(i) * 122 + Double(row) * 58, 772 + Double(row) * 86, bow, 0.85 + Double(row) * 0.2,
                         robe: down > 0.4 ? 0x5d4330 : clothes[n % clothes.count], mourning: down > 0.4)
            }
        }
        let cloth = repented.map { ease(($0 - 2.6) / 0.7) } ?? 0
        cow(g, 800, 966, 0.9, t, cloth: cloth)
        cow(g, 1380, 968, 0.98, t + 1.7, cloth: cloth)
    }

    func city(_ g: GraphicsContext) {
        for (i, w) in [520.0, 400, 290, 190, 100].enumerated() {
            box(g, 1180 - w / 2, 520 - Double(i) * 74, w, 76, i % 2 == 0 ? 0x6d3f55 : 0x7b4a5c)
        }
        box(g, -100, 540, 2120, 220, 0x54304a)
        for i in 0..<30 { box(g, -100 + Double(i) * 74, 510, 40, 34, 0x54304a) }
        for x in [260.0, 700, 1500] {
            box(g, x, 430, 150, 330, 0x46283f)
            for i in 0..<3 { box(g, x + Double(i) * 56, 402, 36, 30, 0x46283f) }
            box(g, x + 56, 490, 38, 60, 0xffc56e, 0.8)
        }
        fill(g, blob([1040, 760, 1040, 590, 1120, 590, 1200, 590, 1200, 760, 1120, 760, 1040, 760]), 0x231026)
    }

    /// Jonah's head; `angry` turns him red and knits his brows.
    func prophet(_ g: GraphicsContext, _ x: Double, _ y: Double, angry: Double) {
        oval(g, x, y, 40, 46, 0xc08660)
        oval(g, x, y, 40, 46, 0xd8402c, 0.45 * angry)
        fill(g, blob([x - 32, y + 14, x - 22, y + 90, x + 4, y + 86, x + 34, y + 76, x + 34, y + 14, x + 2, y + 36, x - 32, y + 14]), 0x3a2416)
        fill(g, blob([x - 40, y - 10, x - 12, y - 68, x + 44, y - 14, x + 18, y - 30, x - 40, y - 10]), 0x3a2416)
        oval(g, x - 12, y - 4, 4, 5, 0x1c0e06)
        oval(g, x + 18, y - 4, 4, 5, 0x1c0e06)
        if angry > 0 {
            line(g, x - 24, y - 22, x - 4, y - 12, 0x1c0e06, 6, angry)
            line(g, x + 30, y - 22, x + 10, y - 12, 0x1c0e06, 6, angry)
            var frown = Path()
            frown.move(to: pt(x - 10, y + 30))
            frown.addQuadCurve(to: pt(x + 16, y + 30), control: pt(x + 3, y + 16))
            g.stroke(frown, with: .color(rgb(0xd99a80, angry)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }

    /// Jonah sulking under his plant, until a voice from above asks him a question.
    func gourd(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        sky(g, [0x35468a, 0xc9788a, 0xffd28a], to: 720)
        glow(g, 1420, 300, 520, 0xffe0a0, 0.6)
        oval(g, 1420, 300, 80, 80, 0xfff0bc)
        var far = g
        far.translateBy(x: -40, y: 360)
        far.scaleBy(x: 0.5, y: 0.5)
        city(far)
        box(g, -100, 740, 2120, 440, 0xb98256)
        var stem = Path()
        stem.move(to: pt(1130, 900))
        stem.addCurve(to: pt(960, 360), control1: pt(1210, 660), control2: pt(1180, 330))
        g.stroke(stem, with: .color(rgb(0x3f6b34)), style: StrokeStyle(lineWidth: 24, lineCap: .round))
        for (i, leaf) in [(820.0, 390.0, 120.0), (960, 320, 140), (1110, 370, 125), (890, 290, 100), (1180, 500, 90), (1050, 290, 96)].enumerated() {
            let sway = sin(t * 0.9 + Double(i)) * 7
            oval(g, leaf.0 + sway, leaf.1, leaf.2, leaf.2 * 0.56, i % 2 == 0 ? 0x4f8a3e : 0x3f7434)
            line(g, leaf.0 + sway - leaf.2 * 0.6, leaf.1, leaf.0 + sway + leaf.2 * 0.6, leaf.1 + 10, 0x6fa552, 5)
        }
        fill(g, blob([900, 600, 800, 650, 780, 880, 900, 900, 1080, 880, 1020, 640, 900, 600]), 0x7a5a3c)
        oval(g, 830, 884, 90, 34, 0x6a4a30)
        oval(g, 1000, 884, 90, 34, 0x6a4a30)
        prophet(g, 902, 560, angry: 1)
        line(g, 830, 700, 970, 750, 0x8c6a48, 40)
        line(g, 970, 700, 830, 752, 0x977450, 40)
        oval(g, 830, 752, 18, 16, 0xc08660)
        oval(g, 972, 752, 18, 16, 0xc08660)
        for i in 0..<6 {
            let age = (t * 0.8 + Double(i) / 6).truncatingRemainder(dividingBy: 1)
            oval(g, 902 + (i % 2 == 0 ? -52 : 52) * (1 + age), 500 - 90 * age, 10 + 18 * age, 9 + 14 * age, 0xffffff, 0.75 * (1 - age))
        }
        let voice = ease((since - 3.6) / 1.2)
        var beam = g
        beam.blendMode = .plusLighter
        beam.fill(Path { p in p.addLines([pt(620, -100), pt(860, -100), pt(1090, 900), pt(690, 900)]); p.closeSubpath() },
                  with: .color(rgb(0xffe9a8, 0.3 * voice)))
    }

    /// And also much cattle.
    func cattle(_ g: GraphicsContext, _ t: Double) {
        sky(g, [0x2a2f62, 0x9a5f7c, 0xf6b56a], to: 760)
        glow(g, 960, 520, 700, 0xffce82, 0.55)
        var far = g
        far.translateBy(x: 0, y: 190)
        city(far)
        box(g, -100, 930, 2120, 260, 0x8d5f45)
        cow(g, 1330, 700, 1.9, t + 1.3, cloth: 1)
        cow(g, 620, 690, 2.5, t, cloth: 1)
        cow(g, 1010, 850, 1.3, t + 2.2, cloth: 1)
    }

    func penitent(_ context: GraphicsContext, _ x: Double, _ y: Double, _ bow: Double, _ scale: Double, robe: UInt32, mourning: Bool) {
        var g = context
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        fill(g, blob([0, -78 + bow, -52, -60, -58, 34, 0, 46, 58, 34, 52, -60, 0, -78 + bow]), robe)
        oval(g, 0, -52 + bow, 25, 28, 0xb57d5a)
        fill(g, blob([-32, -34 + bow, -40, -96 + bow, 0, -94 + bow, 40, -96 + bow, 32, -34 + bow, 20, -74 + bow, -20, -74 + bow]), mourning ? 0x6b4e38 : 0xd9c7a4)
        for side in [-9.0, 9] {
            if mourning { line(g, side - 4, -52 + bow, side + 4, -52 + bow, 0x2a160c, 4) } else { oval(g, side, -54 + bow, 3.5, 4.5, 0x1c0e06) }
        }
        if mourning { for i in 0..<4 { line(g, -34 + Double(i) * 22, -6, -28 + Double(i) * 22, 8, 0x3c2a1e, 3) } }
    }

    func cow(_ context: GraphicsContext, _ x: Double, _ y: Double, _ scale: Double, _ t: Double, cloth: Double) {
        var g = context
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        for leg in [-78.0, -40, 36, 72] { line(g, leg, 20, leg, 84, 0xd8c3a5, 24) }
        oval(g, 0, 8, 118, 62, 0xe9d8bc)
        if cloth > 0 {
            var sack = g
            sack.translateBy(x: 0, y: -240 * (1 - cloth))
            sack.opacity = min(cloth * 3, 1)
            fill(sack, blob([-80, -52, 0, -66, 80, -52, 92, 20, 76, 46, 40, 30, 0, 48, -40, 30, -76, 46, -92, 20, -80, -52]), 0x6b4e38)
        }
        let nod = sin(t * 1.6) * 6
        line(g, 112, -66 + nod, 96, -96 + nod, 0xf4ead8, 10)
        line(g, 158, -66 + nod, 176, -96 + nod, 0xf4ead8, 10)
        oval(g, 135, -34 + nod, 46, 48, 0xe9d8bc)
        oval(g, 135, -6 + nod, 36, 24 + 3 * sin(t * 5), 0xd99c8c)
        let blink = t.truncatingRemainder(dividingBy: 3.1) < 0.15 ? 2.0 : 9.0
        for side in [-1.0, 1.0] {
            oval(g, 135 + side * 17, -46 + nod, 7, blink, 0x1c0e06)
            oval(g, 135 + side * 12, -6 + nod, 5, 4, 0x6d382c)
        }
    }
}
