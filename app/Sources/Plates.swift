import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Gustave Doré's Bible engravings (1866, public domain), each set as a halftone plate at the chapter it illustrates.
/// The files in Plates/ are dot masks, dithered by hand from the Wikimedia Commons scans, tinted with the band colours.
struct Plate: Identifiable, Hashable {
    let id: String          // file name, plate-<id>.png
    let subject: String
    let place: Place

    static let all: [Plate] = [
        Plate(id: "goliath", subject: String(localized: "David and Goliath"), place: Place(book: 8, chapter: 17)),
        Plate(id: "saul", subject: String(localized: "Saul and David"), place: Place(book: 8, chapter: 18)),
        Plate(id: "spared", subject: String(localized: "David spares Saul"), place: Place(book: 8, chapter: 24)),
        Plate(id: "mourns", subject: String(localized: "David mourns Absalom"), place: Place(book: 9, chapter: 18)),
        Plate(id: "noah", subject: String(localized: "Noah"), place: Place(book: 0, chapter: 8)),
        Plate(id: "abraham", subject: String(localized: "Abraham"), place: Place(book: 0, chapter: 12)),
        Plate(id: "moses", subject: String(localized: "Moses"), place: Place(book: 1, chapter: 32)),
        Plate(id: "samson", subject: String(localized: "Samson"), place: Place(book: 6, chapter: 16)),
        Plate(id: "daniel", subject: String(localized: "Daniel"), place: Place(book: 26, chapter: 6)),
    ]

    static func at(_ p: Place) -> Plate? { all.first { $0.place == p } }

    private static var cache: [String: Image] = [:]

    /// Decoded once, then kept: the reader and Today ask for the same plates again and again.
    var image: Image? {
        if let hit = Self.cache[id] { return hit }
        let made = load()
        Self.cache[id] = made
        return made
    }

    private func load() -> Image? {
        guard let url = Bundle.main.url(forResource: "plate-\(id)", withExtension: "png") else { return nil }
        #if os(iOS)
        return UIImage(contentsOfFile: url.path).map { Image(uiImage: $0) }
        #else
        return NSImage(contentsOf: url).map { Image(nsImage: $0) }
        #endif
    }
}

extension Theme {
    /// The blue band and the engraving tint on it, mirrors --band and --band-art in brand/tokens.css.
    static let band = Color(light: 0x1745a8, dark: 0x12347f)
    static let bandArt = Color(light: 0x9fbaf5, dark: 0x7d9df0)
}

/// One engraving: the dot mask filled with the light band tint on the deep band blue.
struct PlateView: View {
    let plate: Plate
    var body: some View {
        Rectangle().fill(Theme.band)
            .overlay {
                if let image = plate.image {
                    Rectangle().fill(Theme.bandArt).mask { image.resizable().scaledToFill() }
                }
            }
            .clipped()
            .accessibilityElement()
            .accessibilityLabel("Engraving by Gustave Doré: \(plate.subject)")
    }
}

/// The plate at the head of a chapter, with its credit.
struct ChapterPlate: View {
    let plate: Plate
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PlateView(plate: plate).aspectRatio(3 / 2, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text("\(plate.subject). Gustave Doré, 1866.").font(Theme.sans(13, relativeTo: .footnote)).foregroundStyle(Theme.secondary)
        }
    }
}

/// The picture for a chapter Doré has no plate for here: a valley in etched lines, drawn on the device from the chapter itself.
/// The lengths of its King James words shape the hills, and the sun crosses the sky as the book goes on.
struct Etching: View {
    let place: Place

    /// Three ridges, far to near, from the first, middle and last third of the chapter: seven heights each, 0 to 1.
    static func ridges(_ p: Place, in bible: Bible = .shared) -> [[Double]] {
        let words: [Double] = bible.verses(p).flatMap { $0.split(separator: " ") }.map { Double($0.count) }
        guard !words.isEmpty else { return [] }
        /// Part i of n, never empty.
        func part(_ list: [Double], _ i: Int, of n: Int) -> [Double] {
            let start = i * list.count / n
            return Array(list[start..<max(start + 1, (i + 1) * list.count / n)])
        }
        return (0..<3).map { layer in
            let third = part(words, layer, of: 3)
            let means: [Double] = (0..<7).map { i in
                let some = part(third, i, of: 7)
                return some.reduce(0, +) / Double(some.count)
            }
            let low = means.min() ?? 0, high = means.max() ?? 0
            return means.map { high > low ? ($0 - low) / (high - low) : 0.5 }
        }
    }

    /// The height of a ridge at u, 0 (left) to 1 (right), eased between its points.
    private static func height(_ ridge: [Double], at u: Double) -> Double {
        let f = u * Double(ridge.count - 1), i = min(ridge.count - 2, Int(f)), t = f - Double(i)
        return ridge[i] + (ridge[i + 1] - ridge[i]) * (1 - cos(t * .pi)) / 2
    }

    var body: some View {
        Canvas { ctx, size in
            let w = Double(size.width), h = Double(size.height), ink = GraphicsContext.Shading.color(Theme.bandArt)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.band))
            var sky = Path()
            for y in stride(from: 3.0, to: h, by: 5.0) { sky.move(to: CGPoint(x: 0, y: y)); sky.addLine(to: CGPoint(x: w, y: y)) }
            ctx.stroke(sky, with: ink, lineWidth: 0.7)
            let books = Bible.shared.books
            let chapters = books.indices.contains(place.book) ? books[place.book].chapters.count : 1
            let day = (Double(place.chapter) - 0.5) / Double(chapters), r = h * 0.09
            let sunX: Double = w * (0.1 + 0.8 * day), sunY: Double = h * (0.36 - 0.18 * sin(day * .pi))
            ctx.fill(Path(ellipseIn: CGRect(x: sunX - r, y: sunY - r, width: 2 * r, height: 2 * r)), with: ink)
            for (layer, ridge) in Self.ridges(place).enumerated() {
                let depth = Double(layer), foot = h * (0.62 + 0.16 * depth), rise = h * 0.2
                let top: [CGPoint] = (0...80).map { i in
                    let u = Double(i) / 80
                    return CGPoint(x: u * w, y: foot - rise * Self.height(ridge, at: u))
                }
                var hill = Path()
                hill.addLines(top + [CGPoint(x: w, y: h), CGPoint(x: 0, y: h)])
                hill.closeSubpath()
                ctx.fill(hill, with: .color(Theme.band))   // hides the sky and the hills behind
                var lines = Path()
                for drop in stride(from: 0.0, to: h - foot + rise, by: 4 + depth) { lines.addLines(top.map { CGPoint(x: $0.x, y: $0.y + CGFloat(drop)) }) }
                ctx.stroke(lines, with: ink, lineWidth: CGFloat(1 + 0.5 * depth))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Etching drawn from the words of \(Bible.shared.title(place))")
    }
}

/// The etching at the head of a chapter, set like a plate.
struct ChapterEtching: View {
    let place: Place
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Etching(place: place).aspectRatio(3 / 2, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text("Drawn from the words of \(Bible.shared.title(place)).").font(Theme.sans(13, relativeTo: .footnote)).foregroundStyle(Theme.secondary)
        }
    }
}

/// Every plate in canon order, each opening its chapter.
struct PlateStrip: View {
    let open: (Place) -> Void
    private let bible = Bible.shared
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(Plate.all.sorted { ($0.place.book, $0.place.chapter) < ($1.place.book, $1.place.chapter) }) { plate in
                    Button { open(plate.place) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            PlateView(plate: plate).frame(width: 168, height: 112).clipShape(RoundedRectangle(cornerRadius: 12))
                            Text(plate.subject).font(Theme.sans(15, .semibold)).lineLimit(1)
                            Text(bible.title(plate.place)).font(Theme.sans(13)).foregroundStyle(Theme.secondary)
                        }
                        .frame(width: 168, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(plate.subject), open \(bible.title(plate.place))")
                }
            }
        }
    }
}
