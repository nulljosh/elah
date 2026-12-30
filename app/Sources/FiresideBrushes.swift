import SwiftUI

/// Scenery and the small drawing helpers every scene uses.
extension Fireside {
    // MARK: - Scenery

    func sky(_ g: GraphicsContext, _ colors: [UInt32], to y: Double) {
        g.fill(Path(CGRect(x: -100, y: -100, width: 2120, height: 1300)),
               with: .linearGradient(Gradient(colors: colors.map { rgb($0) }), startPoint: pt(0, 0), endPoint: pt(0, y)))
    }

    func stars(_ g: GraphicsContext, _ t: Double, _ count: Int, below: Double) {
        for i in 0..<count {
            let r = 1 + rand(i + 2) * 2.2
            oval(g, rand(i) * 1920, rand(i + 1000) * below, r, r, 0xeef2ff, 0.35 + 0.5 * abs(sin(t * (0.4 + rand(i + 3)) + Double(i))))
        }
    }

    func olive(_ context: GraphicsContext, _ x: Double, _ y: Double, _ scale: Double, _ t: Double) {
        var g = context
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        line(g, 0, 0, -16, -110, 0x120c18, 36)
        line(g, -16, -110, 34, -190, 0x120c18, 24)
        line(g, -16, -110, -70, -180, 0x120c18, 20)
        let sway = sin(t * 0.8) * 6
        for (dx, dy, r) in [(-90.0, -215.0, 76.0), (-10, -262, 96), (74, -220, 74), (20, -198, 70)] {
            oval(g, dx + sway, dy, r, r * 0.68, 0x161a2e)
        }
    }

    func palm(_ g: GraphicsContext, _ x: Double, _ y: Double, _ scale: Double, _ t: Double) {
        var p = g
        p.translateBy(x: x, y: y)
        p.scaleBy(x: scale, y: scale)
        var trunk = Path()
        trunk.move(to: pt(0, 0))
        trunk.addQuadCurve(to: pt(36, -360), control: pt(-20, -200))
        p.stroke(trunk, with: .color(rgb(0x2a1428)), style: StrokeStyle(lineWidth: 30, lineCap: .round))
        for i in 0..<7 {
            let a = -Double.pi + Double(i) * .pi / 6 + sin(t * 0.9 + Double(i)) * 0.05
            let ex = 36 + cos(a) * 170, ey = -360 + sin(a) * 110 + 60
            fill(p, blob([36, -360, (36 + ex) / 2, ey - 150, ex, ey, (36 + ex) / 2, ey - 90, 36, -360]), 0x2a1428)
        }
    }

    func waves(_ g: GraphicsContext, _ t: Double, _ y: Double, _ height: Double, _ color: UInt32, speed: Double) {
        var water = Path()
        water.move(to: pt(-100, 1200))
        for x in stride(from: -100.0, through: 2020, by: 20) {
            water.addLine(to: pt(x, y + sin(x / 130 + t * speed * 1.7) * height + sin(x / 57 - t * speed * 2.3) * height * 0.35))
        }
        water.addLine(to: pt(2020, 1200))
        fill(g, water, color)
    }

    func rain(_ g: GraphicsContext, _ t: Double) {
        for i in 0..<170 {
            let y = (rand(i) * 1200 + t * 1500).truncatingRemainder(dividingBy: 1200) - 80
            let x = rand(i + 500) * 2100 - y * 0.18
            line(g, x, y, x - 8, y + 42, 0xb9cbee, 2, 0.35)
        }
    }

    // MARK: - Brushes

    func rgb(_ hex: UInt32, _ opacity: Double = 1) -> Color { Color(hex: hex).opacity(opacity) }
    func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
    func rand(_ i: Int) -> Double { let v = sin(Double(i) * 12.9898 + 4.1) * 43758.5453; return v - v.rounded(.down) }
    func wobble(_ t: Double, _ seed: Double) -> Double { sin(t + seed) * 0.6 + sin(t * 1.7 + seed * 2.3) * 0.4 }
    func ease(_ x: Double) -> Double { let k = min(max(x, 0), 1); return k * k * (3 - 2 * k) }
    func mixD(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
    func mix(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }

    /// A closed shape of soft curves: a start point, then (control, end) pairs.
    func blob(_ n: [Double]) -> Path {
        var p = Path()
        p.move(to: pt(n[0], n[1]))
        var i = 2
        while i + 3 < n.count {
            p.addQuadCurve(to: pt(n[i + 2], n[i + 3]), control: pt(n[i], n[i + 1]))
            i += 4
        }
        p.closeSubpath()
        return p
    }
    func fill(_ g: GraphicsContext, _ path: Path, _ color: UInt32) { g.fill(path, with: .color(rgb(color))) }
    func fill(_ g: GraphicsContext, _ path: Path, linear colors: [UInt32], from: Double, to: Double) {
        g.fill(path, with: .linearGradient(Gradient(colors: colors.map { rgb($0) }), startPoint: pt(from, 0), endPoint: pt(to, 0)))
    }
    func box(_ g: GraphicsContext, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: UInt32, _ opacity: Double = 1) {
        g.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(rgb(color, opacity)))
    }
    func oval(_ g: GraphicsContext, _ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ color: UInt32, _ opacity: Double = 1) {
        g.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(rgb(color, opacity)))
    }
    func line(_ g: GraphicsContext, _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ color: UInt32, _ width: Double, _ opacity: Double = 1) {
        var p = Path()
        p.move(to: pt(x1, y1))
        p.addLine(to: pt(x2, y2))
        g.stroke(p, with: .color(rgb(color, opacity)), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
    func glow(_ context: GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ color: UInt32, _ opacity: Double) {
        guard opacity > 0 else { return }
        var g = context
        g.blendMode = .plusLighter
        g.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
               with: .radialGradient(Gradient(colors: [rgb(color, opacity), rgb(color, opacity * 0.35), rgb(color, 0)]), center: pt(x, y), startRadius: 0, endRadius: r))
    }
}
