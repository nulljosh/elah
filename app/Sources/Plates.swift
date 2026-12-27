import ImageIO
import SwiftUI

/// One of Gustave Doré's Bible engravings (1866, public domain), set at the verse it shows.
/// The files in Plates/ are halftone dot masks made from the Wikimedia Commons scans by scripts/gen_plates.py, tinted with the band colours.
struct Plate: Identifiable, Hashable, Decodable {
    let id: String          // file name, plate-<id>.png
    let title: String
    let book: Int
    let chapter: Int
    let verse: Int
    let ratio: Double       // width over height
    var place: Place { Place(book: book, chapter: chapter) }
    var subject: String { Bundle.main.localizedString(forKey: title, value: title, table: nil) }
    /// "David Slays Goliath, 1 Samuel 17:51"
    var cite: String { "\(subject), \(Bible.shared.title(place)):\(verse)" }

    /// Every plate in canon order.
    static let all: [Plate] = Bundle.main.url(forResource: "plates", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Plate].self, from: $0) } ?? []
    private static let byPlace = Dictionary(grouping: all, by: \.place)

    /// A chapter's plates by verse: the first heads the chapter, the others sit above their verses.
    static func at(_ p: Place) -> [Plate] { byPlace[p] ?? [] }

    private static let cache = NSCache<NSString, CGImage>()

    /// Decoded at the size it is drawn, so the strip on Today never holds every plate at full size.
    func image(_ pixels: Int) -> CGImage? {
        let key = "\(id)-\(pixels)" as NSString
        if let hit = Self.cache.object(forKey: key) { return hit }
        guard let url = Bundle.main.url(forResource: "plate-\(id)", withExtension: "png"), let file = CGImageSourceCreateWithURL(url as CFURL, nil),
              let made = CGImageSourceCreateThumbnailAtIndex(file, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: pixels,
                                                                       kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        Self.cache.setObject(made, forKey: key, cost: made.bytesPerRow * made.height)
        return made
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
    var pixels = 1200
    var body: some View {
        Rectangle().fill(Theme.band)
            .overlay {
                if let image = plate.image(pixels) {
                    Rectangle().fill(Theme.bandArt).mask { Image(decorative: image, scale: 1).resizable().interpolation(.high).scaledToFill() }
                }
            }
            .clipped()
            .accessibilityElement()
            .accessibilityLabel("Engraving by Gustave Doré: \(plate.subject)")
    }
}

/// A plate in the reader, whole, with the verse it shows and its credit.
struct ChapterPlate: View {
    let plate: Plate
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PlateView(plate: plate).aspectRatio(plate.ratio, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .frame(maxHeight: 560, alignment: .leading)
            Text("\(plate.cite). Gustave Doré, 1866.").font(Theme.sans(13, relativeTo: .footnote)).foregroundStyle(Theme.secondary)
        }
    }
}

/// Every plate in canon order, each opening its chapter.
struct PlateStrip: View {
    let open: (Place) -> Void
    private let bible = Bible.shared
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 12) {
                ForEach(Plate.all) { plate in
                    Button { open(plate.place) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            PlateView(plate: plate, pixels: 640).frame(width: 168, height: 112).clipShape(RoundedRectangle(cornerRadius: 12))
                            Text(plate.subject).font(Theme.sans(15, .semibold)).lineLimit(1)
                            Text("\(bible.title(plate.place)):\(plate.verse)").font(Theme.sans(13)).foregroundStyle(Theme.secondary)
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
