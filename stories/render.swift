// Draws the app's own Fireside view to video frames. Built and run by make.py.
//   render story.json                        raw RGBA frames on stdout, 1920x1080 at 25 fps
//   render story.json --sheet out.png t t t  the frames at those seconds on one page
import SwiftUI
import UniformTypeIdentifiers

@main @MainActor
struct Render {
    static func main() throws {
        let args = CommandLine.arguments
        let story = try JSONDecoder().decode(Story.self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
        let lead = 4.0, tail = 5.0, fps = 25.0

        func frame(_ t: Double, scale: CGFloat) -> CGImage {
            let renderer = ImageRenderer(content: Fireside(story: story, time: t, captions: true).frame(width: 1920, height: 1080))
            renderer.scale = scale
            renderer.isOpaque = true
            return renderer.cgImage!
        }
        func canvas(_ w: Int, _ h: Int) -> CGContext {
            CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        }

        if args.count > 4, args[2] == "--sheet" {
            let times = args[4...].compactMap(Double.init), cols = times.count > 4 ? 3 : min(2, times.count)
            let w = 1920 / cols, h = w * 9 / 16   // the fewer the times, the bigger each still
            let rows = (times.count + cols - 1) / cols
            let page = canvas(cols * w, rows * h)
            for (i, t) in times.enumerated() {
                page.draw(frame(t, scale: CGFloat(w) / 1920), in: CGRect(x: i % cols * w, y: (rows - 1 - i / cols) * h, width: w, height: h))
            }
            let file = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[3]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
            CGImageDestinationAddImage(file, page.makeImage()!, nil)
            CGImageDestinationFinalize(file)
            return
        }

        let page = canvas(1920, 1080)
        for k in 0..<Int((lead + story.duration + tail) * fps) {
            try autoreleasepool {
                page.draw(frame(Double(k) / fps - lead, scale: 1), in: CGRect(x: 0, y: 0, width: 1920, height: 1080))
                try FileHandle.standardOutput.write(contentsOf: Data(bytesNoCopy: page.data!, count: 1920 * 1080 * 4, deallocator: .none))
            }
        }
    }
}
