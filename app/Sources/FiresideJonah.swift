import SwiftUI

/// The well, then Jonah at sea, in the fish and on the beach.
extension Fireside {
    // MARK: - The stories he tells

    func well(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        sky(g, [0x2b2458, 0x9c4a72, 0xf6a95c], to: 760)
        glow(g, 960, 640, 560, 0xffc36b, 0.55)
        oval(g, 960, 640, 150, 150, 0xffdc92)
        fill(g, blob([-100, 720, 250, 590, 540, 700, 800, 750, 1100, 700, 1420, 610, 1700, 690, 2020, 640, 2020, 820, 960, 820, -100, 820]), 0x6b3a5c)
        box(g, -100, 770, 2120, 420, 0x3a1f36)
        palm(g, 300, 850, 1.2, t)
        palm(g, 1640, 830, 0.95, t + 3)
        for i in 0..<5 {
            let x = 380 + Double(i) * 74 + since * 46, y = 250 + rand(i) * 90 - since * 4, flap = sin(t * 7 + Double(i)) * 9
            line(g, x - 18, y - flap, x, y, 0x2a1430, 4)
            line(g, x, y, x + 18, y - flap, 0x2a1430, 4)
        }
        let ink: UInt32 = 0x231126
        var her = g
        let coming = ease(since / 4)
        her.translateBy(x: -330 * (1 - coming), y: coming < 1 ? -abs(sin(since * 5)) * 9 : 0)
        // the woman, her jar on her shoulder
        fill(her, blob([640, 560, 560, 620, 540, 900, 650, 915, 760, 900, 720, 640, 640, 560]), ink)
        oval(her, 646, 530, 46, 52, ink)
        fill(her, blob([600, 520, 640, 440, 700, 515, 715, 620, 680, 640, 660, 560, 600, 520]), ink)
        fill(her, blob([540, 470, 500, 520, 540, 570, 600, 570, 605, 510, 590, 470, 540, 470]), ink)
        line(her, 650, 620, 588, 560, ink, 26)
        // the well
        box(g, 800, 760, 320, 170, 0x4a2c40)
        for row in 0..<4 {
            for i in 0..<5 {
                let x = 806 + Double(i) * 64 + (row % 2 == 0 ? 0 : 26)
                box(g, x, 766 + Double(row) * 41, 52, 30, 0x5c3a4e)
            }
        }
        oval(g, 960, 760, 176, 34, 0x6d4659)
        oval(g, 960, 758, 140, 22, 0x190b1c)
        line(g, 815, 760, 815, 470, ink, 20)
        line(g, 1105, 760, 1105, 470, ink, 20)
        line(g, 790, 478, 1130, 478, ink, 24)
        let swing = sin(t * 1.2) * 16
        line(g, 960, 480, 960 + swing, 660, 0xd9b48a, 5)
        fill(g, blob([926 + swing, 660, 960 + swing, 650, 994 + swing, 660, 982 + swing, 718, 960 + swing, 722, 938 + swing, 718, 926 + swing, 660]), 0x2e1728)
        // Jesus on the rim, asking
        glow(g, 1225, 520, 150, 0xffe0a0, 0.45)
        fill(g, blob([1225, 560, 1130, 600, 1110, 780, 1080, 910, 1200, 920, 1350, 915, 1330, 640, 1225, 560]), ink)
        oval(g, 1222, 522, 48, 56, ink)
        fill(g, blob([1190, 500, 1230, 446, 1290, 515, 1300, 600, 1250, 590, 1210, 580, 1190, 500]), ink)
        line(g, 1170, 640, 1070, 700 + sin(t * 1.6) * 8, ink, 34)
        oval(g, 1056, 698 + sin(t * 1.6) * 8, 22, 16, ink)
    }

    func sea(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        sky(g, [0x080d1c, 0x1c2846, 0x3d527a], to: 700)
        for i in 0..<9 {
            let x = (rand(i) * 2200 + t * (14 + rand(i + 2) * 20)).truncatingRemainder(dividingBy: 2400) - 240
            oval(g, x, 90 + rand(i + 5) * 220, 220 + rand(i + 1) * 120, 56, 0x2b3658, 0.75)
        }
        let strike = (since + 4.3).truncatingRemainder(dividingBy: 4.6)
        if strike < 0.28 {
            box(g, -100, -100, 2120, 900, 0xdde8ff, 0.3 * (1 - strike / 0.28))
            var bolt = Path()
            bolt.addLines([pt(1420, 60), pt(1360, 250), pt(1420, 260), pt(1330, 500)])
            g.stroke(bolt, with: .color(rgb(0xf4f7ff)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .miter))
        }
        waves(g, t, 620, 24, 0x2c4470, speed: 0.9)
        // the ship, pitching
        var ship = g
        ship.translateBy(x: 600 - 170 * ease((since - 4) / 8), y: 610 + sin(t * 1.7) * 22)   // sails off and leaves him
        ship.rotate(by: .radians(sin(t * 1.3) * 0.13))
        line(ship, 0, 0, 0, -270, 0x1a1016, 16)
        fill(ship, blob([10, -260, 180, -190, 130, -60, 60, -80, 10, -70, 10, -260]), 0xc9bfa8)
        fill(ship, blob([-210, -20, -240, -80, -170, -40, 0, -26, 170, -40, 240, -90, 200, 10, 120, 80, 0, 80, -150, 70, -210, -20]), 0x2a1a18)
        waves(g, t, 690, 34, 0x21365c, speed: 1.2)
        // Jonah goes over the side and bobs there until the verse, when the great fish takes him
        let verse = story.cues.first { $0.scene == "sea" && $0.ref != nil }?.start ?? .infinity
        let gulp = min(max((t - verse - 0.5) / 2.4, 0), 1), lunge = sin(gulp * .pi)
        let rise = ease((since - 3) / 4)
        whale(g, 1210 - 130 * lunge, 1190 - 480 * rise - 70 * lunge + sin(t * 1.4) * 14, gape: max(0.3 * ease((since - 6) / 1.5), lunge), 1)
        if since > 1.4 && gulp < 0.64 {
            let k = min((since - 1.4) / 1.8, 1), taken = ease(gulp / 0.6)
            let x = 640 + 170 * k, y = 470 - sin(k * .pi) * 170 + 260 * k + (k >= 1 ? sin(t * 3) * 14 : 0)
            jonah(g, mixD(x, 900, taken), mixD(y, 740, taken), spin: k < 1 ? k * 6.28 : sin(t * 2) * 0.3, scale: 0.8 * (1 - ease((gulp - 0.42) / 0.22)))
        }
        waves(g, t, 790, 40, 0x172a4a, speed: 1.6)
        waves(g, t + 3, 900, 36, 0x0e1c34, speed: 2.0)
        rain(g, t)
    }

    func belly(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        box(g, -100, -100, 2120, 1300, 0x14060d)
        glow(g, 960, 620, 900, 0x8a2f45, 0.6)
        let breathe = 1 + 0.025 * sin(t * 1.4)
        for i in 0..<6 {
            let r = (330 + Double(i) * 150) * breathe
            for side in [-1.0, 1.0] {
                var rib = Path()
                rib.move(to: pt(960 + side * 60, 640 - r * 0.78))
                rib.addQuadCurve(to: pt(960 + side * r * 0.8, 900), control: pt(960 + side * r * 1.05, 640 - r * 0.6))
                g.stroke(rib, with: .color(rgb(0xc9848a, 0.34 - Double(i) * 0.04)), style: StrokeStyle(lineWidth: 34, lineCap: .round))
            }
        }
        // three days: a moon for each night
        for day in 0..<3 {
            let lit = ease((since - Double(day) * 1.2) / 0.6)
            let x = 840 + Double(day) * 120
            glow(g, x, 170, 80, 0xcfe0ff, 0.5 * lit)
            g.fill(blob([x + 12, 138, x - 48, 170, x + 12, 202, x - 18, 170, x + 12, 138]), with: .color(rgb(0xeef3ff, 0.16 + 0.84 * lit)))
        }
        waves(g, t, 850, 14, 0x3a1830, speed: 0.8)
        let bob = sin(t * 1.4) * 9
        glow(g, 1090, 760 + bob, 260, 0xffc066, 0.5)
        box(g, 750, 858 + bob, 420, 34, 0x5a3520)
        box(g, 780, 890 + bob, 360, 22, 0x472819)
        // Jonah on his knees, praying
        fill(g, blob([880, 660 + bob, 820, 700 + bob, 800, 860 + bob, 920, 866 + bob, 1040, 860 + bob, 960, 700 + bob, 880, 660 + bob]), 0x7a5a3c)
        oval(g, 884, 630 + bob, 40, 46, 0xc08660)
        fill(g, blob([844, 616 + bob, 880, 560 + bob, 926, 610 + bob, 900, 600 + bob, 844, 616 + bob]), 0x3a2416)
        fill(g, blob([852, 646 + bob, 866, 700 + bob, 892, 704 + bob, 918, 694 + bob, 920, 650 + bob, 886, 668 + bob, 852, 646 + bob]), 0x3a2416)
        line(g, 866, 628 + bob, 878, 628 + bob, 0x241208, 5)
        line(g, 896, 628 + bob, 908, 628 + bob, 0x241208, 5)
        line(g, 900, 730 + bob, 974, 716 + bob, 0x8c6a48, 30)
        oval(g, 986, 704 + bob, 16, 24, 0xc08660)
        line(g, 1090, 858 + bob, 1090, 792 + bob, 0x8a6a40, 8)
        oval(g, 1090, 778 + bob, 13, 20 + 3 * wobble(t * 8, 2), 0xffd27a)
        waves(g, t + 2, 940, 18, 0x240d1f, speed: 1.1)
    }

    func shore(_ g: GraphicsContext, _ t: Double, _ since: Double) {
        sky(g, [0x25306a, 0xb8688a, 0xffc27d], to: 700)
        glow(g, 1300, 650, 520, 0xffd08a, 0.6)
        oval(g, 1300, 660, 110, 110, 0xffe6a8)
        box(g, -100, 650, 2120, 500, 0x2b5a7e)
        waves(g, t, 690, 14, 0x34698c, speed: 1.0)
        whale(g, 660, 800 + sin(t * 1.3) * 10, gape: ease((2 - since) / 1.5), 0.78)
        for i in 0..<22 {
            let age = (since * 0.7 + rand(i)).truncatingRemainder(dividingBy: 1)
            oval(g, 690 + (rand(i + 8) - 0.5) * 220 * age, 650 - 280 * age + 200 * age * age, 8 * (1 - age) + 2, 8 * (1 - age) + 2, 0xe6f3ff, 1 - age)
        }
        waves(g, t + 1, 850, 20, 0x24516f, speed: 1.4)
        fill(g, blob([560, 1180, 700, 900, 1000, 860, 1400, 810, 2020, 800, 2020, 1180, 1290, 1180, 560, 1180]), 0xd8ae72)
        for i in 0..<60 { oval(g, 900 + rand(i) * 1000, 880 + rand(i + 30) * 180, 4, 3, 0xa97f4e, 0.7) }
        let k = min(since / 1.3, 1)
        jonah(g, 860 + 340 * k, 700 - sin(k * .pi) * 330 + 140 * k, spin: k < 1 ? k * 6.28 : 0, scale: 1.15)
        if k >= 1 {
            for i in 0..<4 { line(g, 1176 + Double(i) * 16, 752, 1168 + Double(i) * 18, 800 + sin(t * 3 + Double(i)) * 5, 0x2f6b45, 7) }
        }
    }

    func whale(_ context: GraphicsContext, _ x: Double, _ y: Double, gape: Double, _ scale: Double) {
        var g = context
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        fill(g, blob([250, 20, 420, -20, 470, -180, 540, -230, 520, -150, 590, -110, 500, -100, 460, 120, 250, 140, 250, 20]), 0x35557f)
        fill(g, blob([-300, -40, -270, -250, 0, -230, 270, -210, 330, 60, 300, 260, 0, 270, -260, 270, -300, 80, -300, -40]), 0x3f6390)
        fill(g, blob([-290, 90, -100, 140, 100, 130, 270, 110, 300, 200, 100, 290, -100, 280, -280, 250, -290, 90]), 0x9db6d3)
        for i in 0..<5 { line(g, -220 + Double(i) * 80, 170, -190 + Double(i) * 84, 250, 0x6f8db2, 8) }
        fill(g, blob([-300, -10 - 80 * gape, -180, 40 - 20 * gape, -30, 50, -170, 70 + 90 * gape, -296, 40 + 110 * gape, -250, 40, -300, -10 - 80 * gape]), 0x1a0c18)
        oval(g, -90, -40, 30, 30, 0xf2f6ff)
        oval(g, -98, -38, 16, 17, 0x0d1220)
        oval(g, -104, -46, 6, 6, 0xffffff)
    }

    func jonah(_ context: GraphicsContext, _ x: Double, _ y: Double, spin: Double, scale: Double) {
        guard scale > 0.02 else { return }
        var g = context
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        g.rotate(by: .radians(spin))
        line(g, -24, 40, -44, 108, 0x6e4b33, 26)
        line(g, 24, 40, 46, 108, 0x6e4b33, 26)
        line(g, -30, -10, -86, -54, 0x8c6a48, 22)
        line(g, 30, -10, 86, -54, 0x8c6a48, 22)
        oval(g, 0, 16, 44, 56, 0x9a7650)
        oval(g, 0, -60, 34, 38, 0xc08660)
        fill(g, blob([-34, -70, 0, -122, 34, -70, 0, -88, -34, -70]), 0x3a2416)
        fill(g, blob([-30, -48, -28, -4, 0, 2, 28, -4, 30, -48, 0, -30, -30, -48]), 0x3a2416)
        oval(g, -12, -62, 6, 7, 0xffffff)
        oval(g, 12, -62, 6, 7, 0xffffff)
        oval(g, -12, -61, 3, 3, 0x120a05)
        oval(g, 12, -61, 3, 3, 0x120a05)
        oval(g, 0, -36, 7, 9, 0x2a0f0d)
    }
}
