// Draws the App Store header: the Bible's own cross references, with the five arcs of the mark in the middle.
// swift scripts/header.swift app/Sources/Resources/arcs.json brand/header/header.png [safe]
// 5244 x 2950, no alpha (Apple's universal size, used for the header and for search). Apple's art safe area is
// 1402 x 962 at (1921, 660); "safe" draws it, and the 21:9 crop, for checking.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let W = 5244.0, H = 2950.0
let safe = CGRect(x: 1921, y: 660, width: 1402, height: 962)
let args = CommandLine.arguments
struct File: Decodable { let verses: [Int]; let arcs: [[Int]] }
let file = try JSONDecoder().decode(File.self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0, space: space,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.translateBy(x: 0, y: H); ctx.scaleBy(x: 1, y: -1)   // y down, like the spec

func rgb(_ hex: UInt32, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space, components: [Double(hex >> 16 & 255) / 255, Double(hex >> 8 & 255) / 255, Double(hex & 255) / 255, a])!
}
let stops: [UInt32] = [0xf2c14e, 0xf28a52, 0xef6b86, 0xa98af2, 0x6ea8ff]   // --arc-1 to --arc-5, dark
func arcColour(_ t: Double, _ a: Double) -> CGColor {
    let f = min(3.9999, max(0, t) * 4), i = Int(f), u = f - Double(i)
    func mix(_ s: UInt32) -> Double { let x = Double(stops[i] >> s & 255), y = Double(stops[i + 1] >> s & 255); return (x + (y - x) * u) / 255 }
    return CGColor(colorSpace: space, components: [mix(16), mix(8), mix(0), a])!
}

// night navy, the icon's tile
let bg = CGGradient(colorsSpace: space, colors: [rgb(0x0a1530), rgb(0x14254f), rgb(0x070f24)] as CFArray, locations: [0, 0.55, 1])!
ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: H), options: [])

let base = 1600.0, n = Double(file.verses.count), step = W * 1.04 / n, left = -W * 0.02
func x(_ i: Int) -> Double { left + (Double(i) + 0.5) * step }
func half(_ a: Double, _ b: Double, _ ratio: Double, up: Bool = true) -> CGPath {
    let r = (b - a) / 2, p = CGMutablePath(), k = 0.5523, h = (up ? -1 : 1) * r * ratio, c = a + r
    p.move(to: CGPoint(x: a, y: base))
    p.addCurve(to: CGPoint(x: c, y: base + h), control1: CGPoint(x: a, y: base + k * h), control2: CGPoint(x: c - k * r, y: base + h))
    p.addCurve(to: CGPoint(x: b, y: base), control1: CGPoint(x: c + k * r, y: base + h), control2: CGPoint(x: b, y: base + k * h))
    return p
}
let top = Double(file.arcs.map { $0[2] }.max() ?? 1)
for (up, dim) in [(false, 0.22), (true, 1.0)] {   // the reflection first, then the map
    for arc in file.arcs.reversed() {
        let a = min(arc[0], arc[1]), b = max(arc[0], arc[1])
        let reach = pow(Double(b - a) / (n - 1), 0.45), w = pow(Double(arc[2]) / top, 0.4)
        ctx.setStrokeColor(arcColour(reach, (0.10 + 0.40 * w) * dim))
        ctx.setLineWidth(1.6 + 3 * w)
        ctx.addPath(half(x(a), x(b), up ? 0.58 : 0.40, up: up)); ctx.strokePath()
    }
}
let fade = CGGradient(colorsSpace: space, colors: [rgb(0x070f24, 0), rgb(0x070f24, 1)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(fade, start: CGPoint(x: 0, y: base + 60), end: CGPoint(x: 0, y: base + 1000), options: .drawsAfterEndLocation)

// quiet behind the mark, so it reads at phone size
let hush = CGGradient(colorsSpace: space, colors: [rgb(0x0d1a3a, 0.93), rgb(0x0d1a3a, 0.75), rgb(0x0d1a3a, 0)] as CFArray, locations: [0, 0.6, 1])!
ctx.saveGState(); ctx.clip(to: CGRect(x: 0, y: 0, width: W, height: base))
ctx.drawRadialGradient(hush, startCenter: CGPoint(x: safe.midX, y: base), startRadius: 0, endCenter: CGPoint(x: safe.midX, y: base), endRadius: 1050, options: [])
ctx.restoreGState()

// the mark: BRAND.md spans on its 1024 grid, base 696, stroke 58, longest first
let scale = 1240.0 / 736, ox = safe.midX - 512 * scale
ctx.setLineCap(.round); ctx.setLineWidth(58 * scale)
for (i, s) in [(144.0, 880.0), (144, 624), (400, 880), (272, 528), (656, 816)].enumerated() {
    let a = ox + s.0 * scale, b = ox + s.1 * scale, p = CGMutablePath()
    p.addArc(center: CGPoint(x: (a + b) / 2, y: base - 29 * scale), radius: (b - a) / 2, startAngle: .pi, endAngle: 0, clockwise: false)
    ctx.setStrokeColor(rgb(stops[4 - i])); ctx.addPath(p); ctx.strokePath()
}

if args.contains("safe") {
    ctx.setLineWidth(10); ctx.setStrokeColor(rgb(0xff0000)); ctx.stroke(safe)
    ctx.setStrokeColor(rgb(0x00ff00)); let h = W * 1646 / 3840; ctx.stroke(CGRect(x: 0, y: (H - h) / 2, width: W, height: h))
}
let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
precondition(CGImageDestinationFinalize(out), "could not write \(args[2])")
