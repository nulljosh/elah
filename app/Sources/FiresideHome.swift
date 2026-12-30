import SwiftUI

/// A memory: learning the words at his mother's knee.
extension Fireside {
    /// Lamplight, and a window that turns to morning on "waking" and back to night on "lying down".
    func home(_ g: GraphicsContext, _ t: Double) {
        let lines = story.cues.filter { $0.scene == "home" }
        let second = lines.count > 1 ? lines[1].start : .infinity
        let dawn = ease((t - second - 0.2) / 0.8) * (1 - ease((t - second - 2.1) / 0.9))
        let flicker = wobble(t * 5.5, 1)

        box(g, -100, -100, 2120, 1300, 0x3b2519)
        for i in 0..<70 { oval(g, rand(i) * 1920, rand(i + 70) * 820, 30 + rand(i + 9) * 60, 12, 0x4a3020, 0.35) }
        box(g, -100, 840, 2120, 340, 0x25160f)
        glow(g, 1270, 420, 820 + 30 * flicker, 0xffa54a, 0.34)

        var window = Path()
        window.move(to: pt(540, 540))
        window.addLine(to: pt(540, 300))
        window.addArc(center: pt(700, 300), radius: 160, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        window.addLine(to: pt(860, 540))
        window.closeSubpath()
        var out = g
        out.clip(to: window)
        box(out, 540, 130, 320, 420, 0x131c42)
        for i in 0..<26 { oval(out, 545 + rand(i + 300) * 310, 140 + rand(i + 340) * 300, 2.4, 2.4, 0xeef2ff, 0.4 + 0.5 * abs(sin(t + Double(i)))) }
        oval(out, 772, 252, 30, 30, 0xf4f1dc, 1 - dawn)
        var day = out
        day.opacity = dawn
        day.fill(window, with: .linearGradient(Gradient(colors: [rgb(0x7d8fd0), rgb(0xf7a77a), rgb(0xffe3a6)]), startPoint: pt(700, 140), endPoint: pt(700, 520)))
        oval(day, 700, 560 - 110 * dawn, 62, 62, 0xfff3c4)
        fill(out, blob([520, 500, 600, 440, 690, 490, 780, 450, 880, 500, 880, 560, 700, 560, 520, 560, 520, 500]), 0x1b1630)
        g.stroke(window, with: .color(rgb(0x6d4a2f)), lineWidth: 24)
        line(g, 700, 145, 700, 540, 0x6d4a2f, 12)
        line(g, 520, 552, 880, 552, 0x7d5636, 26)

        // the lamp on its ledge, and a jar
        line(g, 1180, 476, 1380, 476, 0x6d4a2f, 22)
        fill(g, blob([1225, 440, 1232, 476, 1285, 474, 1340, 462, 1352, 436, 1300, 432, 1225, 440]), 0xb4693c)
        glow(g, 1348, 410, 120, 0xffd27a, 0.7)
        oval(g, 1348 + 2 * flicker, 408, 13, 28 + 5 * flicker, 0xffb52e)
        oval(g, 1348 + 2 * flicker, 416, 6, 14, 0xfff2c0)
        fill(g, blob([1400, 700, 1340, 760, 1368, 860, 1400, 878, 1466, 860, 1496, 760, 1436, 700, 1430, 670, 1444, 650, 1400, 646, 1392, 650, 1406, 670, 1400, 700]), 0x9a5a36)
        line(g, 1352, 770, 1482, 770, 0xc98a5a, 8)
        fill(g, blob([520, 850, 900, 820, 1360, 850, 1420, 910, 900, 930, 470, 910, 520, 850]), 0x6b3a35)
        for i in 0..<8 { line(g, 560 + Double(i) * 110, 866, 590 + Double(i) * 108, 912, 0xc9a26a, 7, 0.6) }

        mother(g, t)
        child(g, t)
    }

    private func mother(_ g: GraphicsContext, _ t: Double) {
        let rock = sin(t * 1.1) * 5
        fill(g, blob([860 + rock, 500, 740, 540, 720, 700, 690, 860, 800, 880, 1010, 885, 1100, 830, 1105, 760, 1040, 735, 990, 725, 970, 640, 950, 530, 860 + rock, 500]), 0x34507f)
        line(g, 830, 640, 800, 850, 0x24395e, 9)
        line(g, 900, 760, 1070, 770, 0x46659a, 12)

        var head = g
        head.translateBy(x: 900 + rock, y: 448)
        head.rotate(by: .radians(0.16 + 0.02 * sin(t * 0.9)))
        fill(head, blob([0, -92, 92, -88, 86, 20, 98, 120, 40, 110, -20, 140, -96, 120, -100, 40, -90, -80, -50, -96, 0, -92]), 0xd9c7a4)
        oval(head, 14, 0, 56, 66, 0xc98a64)
        fill(head, blob([-46, -30, -20, -74, 16, -62, 58, -66, 68, -22, 46, -44, 16, -40, -20, -48, -46, -30]), 0x3a2213)
        for x in [-2.0, 42] {
            var lid = Path()
            lid.move(to: pt(x - 11, -6))
            lid.addQuadCurve(to: pt(x + 11, -6), control: pt(x, 4))
            head.stroke(lid, with: .color(rgb(0x3a1f10)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            line(head, x - 12, -20, x + 12, -22, 0x4a2a18, 5)
        }
        line(head, 24, -2, 30, 18, 0x9a6040, 5)
        var smile = Path()
        smile.move(to: pt(6, 34))
        smile.addQuadCurve(to: pt(40, 32), control: pt(24, 47))
        head.stroke(smile, with: .color(rgb(0x8d4a40)), style: StrokeStyle(lineWidth: 6, lineCap: .round))

        // her arm round him
        var arm = Path()
        arm.move(to: pt(935 + rock, 555))
        arm.addQuadCurve(to: pt(1010, 668), control: pt(950, 650))
        arm.addQuadCurve(to: pt(1108, 662), control: pt(1055, 682))
        g.stroke(arm, with: .color(rgb(0x1f3252)), style: StrokeStyle(lineWidth: 58, lineCap: .round, lineJoin: .round))
        g.stroke(arm, with: .color(rgb(0x3d5c91)), style: StrokeStyle(lineWidth: 48, lineCap: .round, lineJoin: .round))
    }

    /// The boy, looking up and saying it after her: his mouth moves with the words.
    private func child(_ g: GraphicsContext, _ t: Double) {
        let speech = mouth(at: time)
        fill(g, blob([1140, 632, 1085, 650, 1072, 760, 1052, 862, 1140, 872, 1232, 862, 1206, 760, 1196, 650, 1140, 632]), 0xe9d8bc)
        line(g, 1100, 700, 1188, 704, 0x9b2f2a, 12)
        var head = g
        head.translateBy(x: 1140, y: 590)
        head.rotate(by: .radians(-0.2 + 0.03 * sin(t * 1.4)))
        oval(head, 0, 0, 52, 56, 0xd59a70)
        for i in 0..<12 {
            let a = -Double.pi * 1.08 + Double(i) * 0.29
            oval(head, cos(a) * 48 + 6, sin(a) * 50 - 2, 19, 19, i % 2 == 0 ? 0x472a17 : 0x5c381d)
        }
        let blink = t.truncatingRemainder(dividingBy: 3.3) < 0.14 ? 2.0 : 10.0
        for x in [-28.0, 8] {
            oval(head, x, -4, 10, blink, 0xf5ead9)
            oval(head, x - 3, -7, 6, min(blink, 7), 0x2a1608)
            line(head, x - 11, -22, x + 9, -24, 0x4a2a18, 5)
        }
        line(head, -14, 4, -18, 16, 0x9a6040, 4)
        oval(head, -11, 29, 9 + speech.wide * 4, 3 + speech.open * 11, 0x6e2c24)
        oval(head, 22, 16, 11, 8, 0xc4705a, 0.35)
        line(g, 1108, 670, 1048, 738, 0xe9d8bc, 30)
        oval(g, 1042, 744, 17, 14, 0xd59a70)
    }
}
