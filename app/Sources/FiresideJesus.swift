import SwiftUI

/// The man himself.
extension Fireside {
    // MARK: - Jesus

    func jesus(_ context: GraphicsContext, _ t: Double, welcome: Double) {
        let speech = mouth(at: time)
        let blessing = quoting * (1 - welcome)
        let phrase = (t + 2).truncatingRemainder(dividingBy: 7.4)
        let open = mixD((1 - blessing) * ease(phrase / 0.7) * ease((2.8 - phrase) / 0.7), 1, welcome)
        let beat = (t + 0.7 * sin(t * 0.31)).truncatingRemainder(dividingBy: 3.8)
        let blink = beat < 0.18 ? sin(beat / 0.18 * .pi) : 0
        let breath = sin(t * 1.5) * 3

        var g = context
        g.translateBy(x: 800, y: 352)

        // hair behind, halo behind that
        var head = g
        head.translateBy(x: sin(t * 0.53) * 4, y: sin(t * 1.3) * 2 + speech.open * 3 + 90)
        head.rotate(by: .radians(0.028 * sin(t * 0.71) + 0.014 * sin(t * 1.9)))
        head.translateBy(x: 0, y: -90)
        glow(head, 0, -20, 290, 0xffd27a, 0.34)
        head.stroke(Path(ellipseIn: CGRect(x: -168, y: -188, width: 336, height: 336)), with: .color(rgb(0xffdf9a, 0.45)), lineWidth: 5)
        fill(head, blob([0, -148, 138, -150, 128, 0, 120, 90, 176, 190, 150, 262, 84, 232, 40, 270, 0, 210, -40, 270, -84, 232, -150, 262, -176, 190, -120, 90, -128, 0, -138, -150, 0, -148]), 0x3a2213)

        // tunic, mantle, lap
        fill(g, blob([-78, 140 + breath, -200, 160 + breath, -232, 262, -250, 390, -330, 520, -390, 600, -200, 600, 0, 630, 200, 600, 390, 600, 330, 520, 250, 390, 232, 262, 200, 160 + breath, 78, 140 + breath, 0, 182, -78, 140 + breath]),
             linear: [0x9d8a72, 0xe9dcc0, 0xffdfae], from: -300, to: 300)
        fill(g, blob([52, 146 + breath, 180, 156 + breath, 224, 252, 250, 400, 300, 540, 250, 590, 120, 585, 0, 600, -150, 560, -90, 470, 40, 372, 70, 250, 52, 146 + breath]),
             linear: [0x5e1c1f, 0x9b2f2a, 0xd0563a], from: -150, to: 290)
        for (a, b, c, d) in [(-150.0, 300.0, -170.0, 470.0), (-90, 260, -60, 420), (130, 260, 160, 470), (190, 330, 232, 500)] {
            line(g, a, b, c, d, 0x3a1a12, 7, 0.28)
        }
        line(g, -60, 162 + breath, 0, 196 + breath, 0x8a6a48, 8, 0.7)
        line(g, 0, 196 + breath, 60, 162 + breath, 0x8a6a48, 8, 0.7)
        oval(g, -195, 566, 150, 62, 0xc9b598)
        oval(g, 195, 566, 150, 62, 0xe8c99c)

        // arms: his right hand rises in blessing for scripture, his left opens while he tells
        let rest = pt(-168, 510), raised = pt(-248, 196)
        let blessHand = mix(rest, raised, blessing)
        arm(g, pt(-188, 246), mix(pt(-276, 420), pt(-288, 396), blessing), blessHand, 0xd8c8ab)
        hand(g, blessHand, angle: mixD(3.45, 6.24, blessing), curl: mixD(0.3, 0, blessing), blessing: blessing)
        let openHand = mix(pt(168, 510), pt(262, 352 + sin(t * 2.4) * 10), open)
        arm(g, pt(188, 246), mix(pt(276, 420), pt(264, 424), open), openHand, 0xe9d3ae)
        hand(g, openHand, angle: mixD(2.83, 0.75, open), curl: mixD(0.3, 0.1, open), blessing: 0)

        face(head, t, speech: speech, blink: blink, lift: max(blessing, speech.open * 0.5))
    }

    func face(_ g: GraphicsContext, _ t: Double, speech: (open: Double, wide: Double), blink: Double, lift: Double) {
        let drop = speech.open * 12
        fill(g, blob([-44, 70, -48, 170, 0, 184, 48, 170, 44, 70, 0, 100, -44, 70]), 0xa86f4c)
        fill(g, blob([0, -116, 92, -112, 90, -20, 90, 52, 62, 94, 36, 130, 0, 132, -36, 130, -62, 94, -90, 52, -90, -20, -92, -112, 0, -116]),
             linear: [0xa96e4b, 0xcd9168, 0xeeac79], from: -90, to: 90)
        oval(g, -54, 24, 20, 13, 0xc4705a, 0.28)
        oval(g, 56, 24, 20, 13, 0xe0805a, 0.28)

        // beard, its chin dropping with the jaw
        fill(g, blob([-88, -8, -92, 66, -74, 112, -58, 164 + drop, 0, 186 + drop, 58, 164 + drop, 74, 112, 92, 66, 88, -8, 70, 56, 46, 48, 20, 40, 0, 46, -20, 40, -46, 48, -70, 56, -88, -8]), 0x47291a)
        for i in 0..<11 {
            let x = -55 + Double(i) * 11, top = 104 + rand(i + 20) * 16 - abs(x) * 0.3, end = 150 + rand(i + 31) * 24 - abs(x) * 0.45 + drop
            var strand = Path()
            strand.move(to: pt(x, top))
            strand.addCurve(to: pt(x * 0.82, end), control1: pt(x * 1.3, top + 18), control2: pt(x * 0.7, end - 16))
            g.stroke(strand, with: .color(rgb(i % 3 == 0 ? 0x8a5330 : 0x66402a, 0.55)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }

        // mouth
        let y = 74 + speech.open * 5, w = 24 + speech.wide * 14, h = speech.open * 34
        if h < 4 {
            var smile = Path()
            smile.move(to: pt(-w + 2, y - 2))
            smile.addQuadCurve(to: pt(w - 2, y - 2), control: pt(0, y + 9))
            g.stroke(smile, with: .color(rgb(0x8d4a40)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        } else {
            let lips = blob([-w, y, -w * 0.5, y - h * 0.45 - 3, 0, y - h * 0.4 - 2, w * 0.5, y - h * 0.45 - 3, w, y, w * 0.6, y + h, 0, y + h, -w * 0.6, y + h, -w, y])
            fill(g, lips, 0x2a0f0d)
            var inside = g
            inside.clip(to: lips)
            box(inside, -w, y - h * 0.45 - 4, w * 2, 8 + h * 0.14, 0xf3e7d3)
            oval(inside, 0, y + h * 0.95, w * 0.6, h * 0.34, 0xb95a55)
            g.stroke(lips, with: .color(rgb(0x9b564a)), lineWidth: 5)
        }
        // moustache over the top of the mouth
        fill(g, blob([0, 50, 26, 42, 40, 62, 46, 76, 62, 90, 38, 84, 24, 66, 0, 66, -24, 66, -38, 84, -62, 90, -46, 76, -40, 62, -26, 42, 0, 50]), 0x523020)

        // nose
        var nose = Path()
        nose.move(to: pt(-10, -22))
        nose.addQuadCurve(to: pt(-19, 33), control: pt(-9, 8))
        nose.addQuadCurve(to: pt(17, 33), control: pt(0, 47))
        g.stroke(nose, with: .color(rgb(0x8a5236, 0.85)), style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))
        line(g, 7, -16, 11, 20, 0xf6c08f, 7, 0.55)

        // eyes and brows
        let gaze = 3.5 * sin(t * 0.43) + 1.5
        for side in [-1.0, 1.0] {
            let cx = side * 41.0, open = 11.5 * (1 - blink)
            oval(g, cx, -16, 25, 17, 0x8f5a3d, 0.35)
            let eye = blob([cx - 20, -14, cx, -14 - open * 1.7, cx + 20, -14, cx, -14 + open * 1.15, cx - 20, -14])
            if open > 1.5 {
                fill(g, eye, 0xf5ead9)
                var inside = g
                inside.clip(to: eye)
                oval(inside, cx + gaze, -15, 9.5, 9.5, 0x5a3519)
                oval(inside, cx + gaze, -15, 4.5, 4.5, 0x120a05)
                oval(inside, cx + gaze + 3, -18, 2.6, 2.6, 0xffffff)
            }
            var lid = Path()
            lid.move(to: pt(cx - 21, -14))
            lid.addQuadCurve(to: pt(cx + 21, -14), control: pt(cx, -14 - open * 1.9 + blink * 7))
            g.stroke(lid, with: .color(rgb(0x3a1f10)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            var brow = Path()
            brow.move(to: pt(side * 17, -41 - lift * 7))
            brow.addQuadCurve(to: pt(side * 68, -35 - lift * 2), control: pt(side * 42, -54 - lift * 7))
            g.stroke(brow, with: .color(rgb(0x3f2415)), style: StrokeStyle(lineWidth: 9.5, lineCap: .round))
        }

        // hair over the brow, parted in the middle
        for side in [-1.0, 1.0] {
            let s = side
            fill(g, blob([0, -120, s * 80, -138, s * 104, -62, s * 118, -6, s * 104, 46, s * 112, 112, s * 142, 162, s * 100, 154, s * 90, 96, s * 74, 40, s * 90, -10, s * 80, -70, s * 40, -84, s * 12, -92, 0, -120]), s < 0 ? 0x472a17 : 0x5c381d)
            var strand = Path()
            strand.move(to: pt(s * 14, -114))
            strand.addQuadCurve(to: pt(s * 98, -14), control: pt(s * 92, -100))
            strand.addQuadCurve(to: pt(s * 122, 146), control: pt(s * 84, 80))
            g.stroke(strand, with: .color(rgb(s > 0 ? 0xc07a3e : 0x7a4a28, 0.55)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }

    /// A robe sleeve that opens toward the cuff, and the wrist coming out of it.
    func arm(_ g: GraphicsContext, _ shoulder: CGPoint, _ elbow: CGPoint, _ wrist: CGPoint, _ color: UInt32) {
        let cuff = mix(elbow, wrist, 0.7)
        let along = atan2(cuff.y - elbow.y, cuff.x - elbow.x), nx = -sin(along), ny = cos(along)
        var upper = Path()
        upper.move(to: shoulder)
        upper.addQuadCurve(to: elbow, control: mix(shoulder, elbow, 0.5))
        let round = StrokeStyle(lineWidth: 80, lineCap: .round)
        var sleeve = upper.strokedPath(round)
        var fore = Path()
        fore.addLines([pt(elbow.x + nx * 40, elbow.y + ny * 40), pt(cuff.x + nx * 54, cuff.y + ny * 54),
                       pt(cuff.x - nx * 54, cuff.y - ny * 54), pt(elbow.x - nx * 40, elbow.y - ny * 40)])
        fore.closeSubpath()
        sleeve = Path(sleeve.cgPath.union(fore.cgPath))
        g.stroke(sleeve, with: .color(rgb(0x6d5540, 0.7)), style: StrokeStyle(lineWidth: 9, lineJoin: .round))
        fill(g, sleeve, color)
        var mouth = g
        mouth.translateBy(x: cuff.x, y: cuff.y)
        mouth.rotate(by: .radians(along))
        oval(mouth, 0, 0, 15, 53, 0x7a6248)
        line(g, cuff.x, cuff.y, wrist.x, wrist.y, 0xd4936a, 34)
    }

    /// angle 0 points the fingers up; curl folds them; blessing keeps two up and folds two.
    func hand(_ context: GraphicsContext, _ at: CGPoint, angle: Double, curl: Double, blessing: Double) {
        var g = context
        g.translateBy(x: at.x, y: at.y)
        g.rotate(by: .radians(angle))
        for (i, x) in [-21.0, -7, 7, 21].enumerated() {
            let folded = blessing > 0.5 && i < 2 ? 0.88 : curl
            let length = (i == 0 ? 36 : i == 3 ? 46 : 54) * (1 - folded * 0.75)
            line(g, x, -30, x * 1.12, -30 - length, 0x7d4a30, 17)
            line(g, x, -30, x * 1.12, -30 - length, 0xd99a70, 13)
        }
        line(g, 24, -2, 46, -30 + curl * 16, 0x7d4a30, 20)
        line(g, 24, -2, 46, -30 + curl * 16, 0xd99a70, 16)
        fill(g, blob([-29, -34, 0, -44, 29, -34, 34, 6, 18, 30, 0, 36, -18, 30, -34, 6, -29, -34]), 0xd4936a)
    }

    func mouth(at time: Double) -> (open: Double, wide: Double) {
        let shapes: [(open: Double, wide: Double)] = [(0, 0.5), (0.2, 0.6), (0.55, 0.05), (0.42, 1), (0.95, 0.65)]
        guard time >= 0, time <= story.duration else { return shapes[0] }
        var lo = 0, hi = story.mouth.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if story.mouth[mid][0] <= time { lo = mid + 1 } else { hi = mid }
        }
        guard lo > 0 else { return shapes[0] }
        let now = shapes[Int(story.mouth[lo - 1][1])]
        let then = lo > 1 ? shapes[Int(story.mouth[lo - 2][1])] : shapes[0]
        let k = ease((time - story.mouth[lo - 1][0]) / 0.09)
        return (mixD(then.open, now.open, k), mixD(then.wide, now.wide, k))
    }
}
