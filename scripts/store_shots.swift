// Puts a caption over each raw picture from the Shots workflow, at the sizes the App Store takes.
// swift scripts/store_shots.swift <folder of raw iphone-*, ipad-*, mac-* pictures> screenshots
import AppKit

// Pro is named on the pictures that show it: Apple wants that said (guideline 2.3.2).
let captions: [(shot: String, line: String, pro: Bool)] = [
    ("01-map", "See how the whole\nBible connects", true),
    ("04-creation", "Doré’s engravings,\neach at its verse", false),
    ("03-refs", "Tap a verse, see\nwhere it points", true),
    ("02-today", "A new verse\nevery day", false),
    ("05-story", "Stories told\naround the fire", true),
    ("06-lions", "All offline,\nno account", false),
    ("09-dark", "Made for reading\nat night", false),
]
let args = CommandLine.arguments, raw = URL(fileURLWithPath: args[1]), out = URL(fileURLWithPath: args[2])
let fonts = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("fonts")
for f in ["ElahSans-Bold.ttf", "ElahSans-Semibold.ttf"] {
    precondition(CTFontManagerRegisterFontsForURL(fonts.appendingPathComponent(f) as CFURL, .process, nil), "no font \(f)")
}
func colour(_ h: UInt32) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }

for (device, canvas) in [("iphone", CGSize(width: 1320, height: 2868)), ("ipad", CGSize(width: 2064, height: 2752)), ("mac", CGSize(width: 2880, height: 1800))] {
    let folder = out.appendingPathComponent(device)
    var n = 0
    for c in captions {
        guard let data = try? Data(contentsOf: raw.appendingPathComponent("\(device)-\(c.shot).png")), let shot = NSBitmapImageRep(data: data)?.cgImage else {
            print("missing \(device)-\(c.shot)"); continue
        }
        n += 1
        let ctx = CGContext(data: nil, width: Int(canvas.width), height: Int(canvas.height), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.interpolationQuality = .high
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGradient(starting: colour(0x14254f), ending: colour(0x070f24))!.draw(in: CGRect(origin: .zero, size: canvas), angle: -90)

        // the caption at the top, or down the left on the wide Mac picture
        let mac = device == "mac", size: CGFloat = mac ? 104 : canvas.width * (device == "ipad" ? 0.066 : 0.086)
        let style = NSMutableParagraphStyle(); style.alignment = mac ? .left : .center; style.lineHeightMultiple = 0.98
        let text = NSMutableAttributedString(string: c.line, attributes: [
            .font: NSFont(name: "ElahSans-Bold", size: size)!, .foregroundColor: NSColor.white, .kern: -size * 0.02, .paragraphStyle: style])
        let pro = NSAttributedString(string: "\nWith Elah Pro", attributes: [
            .font: NSFont(name: "ElahSans-Semibold", size: size * 0.42)!, .foregroundColor: colour(0xf2c14e), .paragraphStyle: style])
        if c.pro { text.append(pro) }
        let pad = mac ? 140 : canvas.width * 0.06, column = mac ? 1000 : canvas.width - 2 * pad
        let h = text.boundingRect(with: CGSize(width: column, height: 2000), options: .usesLineFragmentOrigin).height
        let band = canvas.height * (device == "ipad" ? 0.2 : 0.185)   // the same on every picture, so they line up in a row
        let y = mac ? (canvas.height - h) / 2 : canvas.height - band / 2 - h / 2 - canvas.height * 0.012
        text.draw(with: CGRect(x: pad, y: y, width: column, height: h), options: .usesLineFragmentOrigin)

        let sw = CGFloat(shot.width), sh = CGFloat(shot.height)
        let frame: CGRect
        if mac {
            let w = min(1560, (canvas.height - 240) * sw / sh), hh = w * sh / sw
            frame = CGRect(x: canvas.width - w - 130, y: (canvas.height - hh) / 2, width: w, height: hh)
        } else {   // runs off the bottom edge
            let w = canvas.width * 0.86, hh = w * sh / sw
            frame = CGRect(x: (canvas.width - w) / 2, y: canvas.height - band - hh, width: w, height: hh)
        }
        ctx.saveGState()
        if !mac { ctx.addPath(CGPath(roundedRect: frame, cornerWidth: canvas.width * (device == "ipad" ? 0.03 : 0.11), cornerHeight: canvas.width * (device == "ipad" ? 0.03 : 0.11), transform: nil)); ctx.clip() }
        ctx.draw(shot, in: frame)
        ctx.restoreGState()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
            .write(to: folder.appendingPathComponent(String(format: "%02d-%@.png", n, String(c.shot.dropFirst(3)))))
    }
    print(device, n)
}
