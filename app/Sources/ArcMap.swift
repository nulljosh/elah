import SwiftUI

/// The Bible's cross references as one picture, after Chris Harrison and Christoph Römhild (2007): every chapter is a bar
/// along the bottom, Genesis to Revelation, and every arc joins two chapters that cite each other. Tap or drag along the
/// chapters to light one up, then open any chapter it reaches. Data: OpenBible.info cross references (CC BY), the top
/// 7,000 chapter pairs by votes (Resources/arcs.json, the same file the landing footer draws).
final class ArcMap {
    static let shared = ArcMap()
    let verses: [Int]
    let arcs: [Arc]
    let starts: [Int]
    private let byChapter: [Int: [Arc]]

    struct Arc: Hashable { let a: Int, b: Int, weight: Int; var span: Int { b - a } }

    init(bible: Bible = .shared) {
        struct File: Decodable { let verses: [Int]; let arcs: [[Int]] }
        let file = Bundle.main.url(forResource: "arcs", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode(File.self, from: $0) }
        verses = file?.verses ?? []
        arcs = (file?.arcs ?? []).compactMap { $0.count == 3 ? Arc(a: min($0[0], $0[1]), b: max($0[0], $0[1]), weight: $0[2]) : nil }
        var s: [Int] = [], n = 0
        for book in bible.books { s.append(n); n += book.chapters.count }
        starts = s
        var map: [Int: [Arc]] = [:]
        for arc in arcs { map[arc.a, default: []].append(arc); map[arc.b, default: []].append(arc) }
        byChapter = map.mapValues { $0.sorted { $0.weight > $1.weight } }
    }

    var count: Int { verses.count }
    var maxWeight: Int { arcs.map(\.weight).max() ?? 1 }

    func index(_ p: Place) -> Int { starts.indices.contains(p.book) ? starts[p.book] + p.chapter - 1 : 0 }

    func place(_ i: Int) -> Place {
        let book = max(0, (starts.lastIndex { $0 <= i }) ?? 0)
        return Place(book: book, chapter: i - starts[book] + 1)
    }

    /// The chapters this one reaches, strongest first.
    func links(_ i: Int) -> [(chapter: Int, weight: Int)] {
        (byChapter[i] ?? []).map { ($0.a == i ? $0.b : $0.a, $0.weight) }
    }

    func arcs(touching i: Int) -> [Arc] { byChapter[i] ?? [] }

}


extension Theme {
    /// The arc palette, mirrors --arc-1 to --arc-5 in brand/tokens.css: ochre for neighbours to Elah blue across the Bible.
    static let arcLight: [UInt32] = [0xd99a22, 0xd0612f, 0xb8324f, 0x6a3fa8, 0x1745a8]
    static let arcDark: [UInt32] = [0xf2c14e, 0xf28a52, 0xef6b86, 0xa98af2, 0x6ea8ff]

    /// A colour along the palette, t from 0 (ochre) to 1 (blue).
    static func arc(_ t: Double, dark: Bool) -> Color { blend(dark ? arcDark : arcLight, t) }

    /// A colour along any list of stops, t from 0 to 1.
    static func blend(_ stops: [UInt32], _ t: Double) -> Color {
        let f = min(Double(stops.count - 1) - 0.0001, max(0, t) * Double(stops.count - 1))
        let i = Int(f), u = f - Double(i)
        func c(_ hex: UInt32, _ shift: UInt32) -> Double { Double(hex >> shift & 0xff) / 255 }
        let a: UInt32 = stops[i], b: UInt32 = stops[i + 1]
        func mix(_ shift: UInt32) -> Double { let x: Double = c(a, shift), y: Double = c(b, shift); return x + (y - x) * u }
        return Color(red: mix(16), green: mix(8), blue: mix(0))
    }
}

/// Where an arc sits on the palette: how far it reaches, eased so the many short links still read warm.
func arcReach(_ span: Int, of count: Int) -> Double { pow(Double(span) / Double(max(1, count - 1)), 0.45) }

extension Bible {
    /// How far a cross reference reaches on the arc palette, 0 (next door) to 1 (across the Bible). With no target,
    /// the verse's strongest reference; nil when it has none.
    func reach(_ from: VerseRef, to: VerseRef? = nil) -> Double? {
        guard let t = to ?? crossRefs(from).first else { return nil }
        let m = ArcMap.shared
        return arcReach(abs(m.index(t.place) - m.index(from.place)), of: m.count)
    }
}

/// One upper half ellipse from x0 to x1 on the baseline.
private func arcPath(_ x0: CGFloat, _ x1: CGFloat, base: CGFloat, ratio: CGFloat) -> Path {
    let rx = (x1 - x0) / 2, ry = rx * ratio, cx = x0 + rx, k: CGFloat = 0.5523
    var p = Path()
    p.move(to: CGPoint(x: x0, y: base))
    p.addCurve(to: CGPoint(x: cx, y: base - ry), control1: CGPoint(x: x0, y: base - k * ry), control2: CGPoint(x: cx - k * rx, y: base - ry))
    p.addCurve(to: CGPoint(x: x1, y: base), control1: CGPoint(x: cx + k * rx, y: base - ry), control2: CGPoint(x: x1, y: base - k * ry))
    return p
}

/// The geometry both layers share, so the bright arcs sit exactly on the faint ones.
private struct Layout {
    let size: CGSize, count: Int
    var from = 0.0, zoom = 1.0   // the first chapter in view, and how far in
    var pad: CGFloat { 8 }
    var step: CGFloat { (size.width - 2 * pad) / CGFloat(max(1, count)) * zoom }
    var span: Double { Double(count) / zoom }
    func sees(_ a: Int, _ b: Int) -> Bool { Double(b) >= from - 1 && Double(a) <= from + span }
    var base: CGFloat { size.height - min(size.height * 0.20, 72) }   // on a full screen the arcs get the room
    var barMax: CGFloat { min(size.height * 0.16, 60) }
    var ratio: CGFloat { base * 0.96 / max(1, (size.width - 2 * pad) / 2) }   // the widest arc just fits
    func x(_ i: Int) -> CGFloat { pad + (CGFloat(Double(i) - from) + 0.5) * step }
    func chapter(at x: CGFloat) -> Int { min(count - 1, max(0, Int(Double((x - pad) / step) + from))) }
}

/// Every arc, drawn once, bucketed by colour and weight so it is a few dozen strokes rather than seven thousand.
private struct ArcField: View, Equatable {
    let dark: Bool
    var from = 0.0, zoom = 1.0
    var filter = MapFilter.all
    var book = 0..<0
    static func == (l: Self, r: Self) -> Bool { l.dark == r.dark && l.from == r.from && l.zoom == r.zoom && l.filter == r.filter && l.book == r.book }
    var body: some View {
        Canvas { ctx, size in
            let map = ArcMap.shared, L = Layout(size: size, count: map.count, from: from, zoom: zoom), buckets = 24, maxW = Double(map.maxWeight)
            guard map.count > 0 else { return }
            var paths = [[Path]](repeating: [Path](repeating: Path(), count: 3), count: buckets)
            for arc in map.arcs where L.sees(arc.a, arc.b) && map.shows(arc, filter, book: book) {
                let t: Double = arcReach(arc.span, of: map.count) * Double(buckets)
                let c: Int = min(buckets - 1, Int(t))
                let strength: Double = (Double(arc.weight) / maxW).squareRoot() * 3
                let w: Int = min(2, Int(strength))
                paths[c][w].addPath(arcPath(L.x(arc.a), L.x(arc.b), base: L.base, ratio: L.ratio))
            }
            for c in 0..<buckets {
                let colour: Color = Theme.arc((Double(c) + 0.5) / Double(buckets), dark: dark)
                let dim: Double = 0.35   // dimmed, so the selected chapter's own arcs stand out on top
                for w in 0..<3 {
                    let alpha: Double = (0.28 + 0.24 * Double(w)) * dim
                    ctx.stroke(paths[c][w], with: GraphicsContext.Shading.color(colour.opacity(alpha)), lineWidth: 0.6)
                }
            }
            // the chapters: one bar each, hanging below the baseline by verse count, coloured by place in the canon
            let maxV: CGFloat = CGFloat(map.verses.max() ?? 1)
            let barAlpha: Double = 0.45
            let barWidth: CGFloat = max(0.6, L.step * 0.8)
            for (i, v) in map.verses.enumerated() where L.sees(i, i) {
                let x: CGFloat = L.x(i) - L.step / 2
                let h: CGFloat = L.barMax * CGFloat(v) / maxV
                let colour: Color = Theme.arc(Double(i) / Double(map.count - 1), dark: dark)
                ctx.fill(Path(CGRect(x: x, y: L.base + 2, width: barWidth, height: h)), with: GraphicsContext.Shading.color(colour.opacity(barAlpha)))
            }
        }
        .drawingGroup()
    }
}

/// Where one verse's cross references land, drawn on the whole Bible: the white dot is the verse's chapter.
struct VerseArcs: View {
    let from: Place, to: [Place]
    var body: some View {
        Canvas { ctx, size in
            let map = ArcMap.shared, L = Layout(size: size, count: map.count), a = map.index(from)
            ctx.fill(Path(CGRect(x: L.pad, y: L.base, width: size.width - 2 * L.pad, height: 1)), with: .color(.white.opacity(0.3)))
            for b in to.map(map.index) where b != a {
                let colour = Theme.arc(arcReach(abs(b - a), of: map.count), dark: true)
                ctx.stroke(arcPath(L.x(min(a, b)), L.x(max(a, b)), base: L.base, ratio: L.ratio), with: .color(colour), lineWidth: 1.8)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: L.x(a) - 4, y: L.base - 4, width: 8, height: 8)), with: .color(.white))
        }
        .frame(height: 120)
        .background(Theme.iconTile, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityHidden(true)
    }
}

struct ArcMapView: View {
    let open: (Place) -> Void
    @AppStorage("mapChapter") private var selected = -1   // -1 until chosen: start on the home chapter
    @ObservedObject private var pro = ProStore.shared
    @State private var plans = false
    @State private var filter = MapFilter(rawValue: UserDefaults.standard.string(forKey: "mapShow") ?? "") ?? .all   // QA: -mapShow book
    @State private var zoom = max(1, UserDefaults.standard.double(forKey: "mapZoom"))   // QA: -mapZoom 8
    @State private var from = 0.0
    @State private var panStart: Double?
    @State private var pinch: (zoom: Double, under: Double)?
    private var map: ArcMap { ArcMap.shared }   // decoded the first time the Map is shown, not at launch
    private let bible = Bible.shared

    private var chapter: Int { selected < 0 ? map.index(.home) : min(selected, map.count - 1) }

    /// Night navy edge to edge, whatever the system's appearance: the arcs take every point of height left over by
    /// the chosen chapter and the chapters it reaches, which sit along the bottom.
    var body: some View {
        VStack(spacing: 0) {
            chart.frame(minHeight: 200, maxHeight: .infinity)
            guide
            detail.padding(.top, 16).padding(.bottom, 12)
        }
        .frame(maxWidth: 1100)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(pro.isPro)
        .accessibilityHidden(!pro.isPro)
        .overlay { if !pro.isPro { locked } }
        .background(Theme.iconTile.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .proPlans($plans)
    }

    /// Without Pro the arcs still show behind this, so it is plain what is being offered.
    private var locked: some View {
        VStack(spacing: 14) {
            Text("The Map").font(Theme.sans(28, .bold, relativeTo: .title))
            Text("Every cross reference in the Bible, drawn as one picture.").font(Theme.sans(15)).multilineTextAlignment(.center)
            Button { plans = true } label: {
                Text("Get Elah Pro").font(.headline).padding(.horizontal, 28).frame(height: Theme.control).contentShape(Capsule())
            }
            .buttonStyle(.plain).background(Theme.button, in: Capsule())
        }
        .foregroundStyle(.white)
        .padding(28)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 28))
        .padding(24)
    }

    private var chart: some View {
        GeometryReader { geo in
            let L = Layout(size: geo.size, count: map.count, from: from, zoom: zoom)
            let book = map.book(around: chapter)
            ZStack {
                ArcField(dark: true, from: from, zoom: zoom, filter: filter, book: filter == .book ? book : 0..<0).equatable()
                Canvas { ctx, size in
                    let L = Layout(size: size, count: map.count, from: from, zoom: zoom)
                    for arc in map.arcs(touching: chapter).reversed() where map.shows(arc, filter, book: book) {
                        let colour: Color = Theme.arc(arcReach(arc.span, of: map.count), dark: true)
                        let path: Path = arcPath(L.x(arc.a), L.x(arc.b), base: L.base, ratio: L.ratio)
                        ctx.stroke(path, with: GraphicsContext.Shading.color(colour), lineWidth: 1.6)
                    }
                    let x: CGFloat = L.x(chapter)
                    var mark = Path()
                    mark.move(to: CGPoint(x: x, y: L.base - 6))
                    mark.addLine(to: CGPoint(x: x, y: size.height))
                    ctx.stroke(mark, with: GraphicsContext.Shading.color(.white), lineWidth: 1.5)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { p in selected = L.chapter(at: p.x) }
            // at full width a drag lights chapters one after another; zoomed in, it slides the view along
            .gesture(DragGesture(minimumDistance: 4).onChanged { d in
                guard pinch == nil else { return }
                if zoom == 1 { selected = L.chapter(at: d.location.x); return }
                let start = panStart ?? from
                panStart = start
                from = clamped(start - Double(d.translation.width / L.step), zoom)
            }.onEnded { _ in panStart = nil })
            .simultaneousGesture(MagnifyGesture().onChanged { m in
                // the chapter under the fingers stays under them
                let at = Double(m.startAnchor.x)
                let start = pinch ?? (zoom, from + at * L.span)
                pinch = start
                zoom = min(24, max(1, start.zoom * m.magnification))
                from = clamped(start.under - at * Double(map.count) / zoom, zoom)
            }.onEnded { _ in pinch = nil })
            .accessibilityElement()
            .accessibilityLabel("Cross reference map")
            .accessibilityValue("\(bible.title(map.place(chapter))), linked to \(map.links(chapter).count) chapters")
            .accessibilityAdjustableAction { d in
                selected = min(map.count - 1, max(0, chapter + (d == .increment ? 1 : -1)))
            }
        }
        .clipped()
        .overlay(alignment: .top) { controls }
        .onAppear { if zoom > 1 { from = clamped(Double(chapter) - Double(map.count) / zoom / 2, zoom) } }
        .onChange(of: selected) {
            // chosen from the list or from a verse while zoomed somewhere else: bring it into view
            let span = Double(map.count) / zoom
            if Double(chapter) < from || Double(chapter) >= from + span { from = clamped(Double(chapter) - span / 2, zoom) }
        }
    }

    private func clamped(_ f: Double, _ zoom: Double) -> Double { min(max(0, f), Double(map.count) - Double(map.count) / zoom) }

    private var controls: some View {
        HStack {
            if zoom > 1 {
                Button { zoom = 1; from = 0 } label: { pill(Label("Whole Bible", systemImage: "arrow.down.right.and.arrow.up.left")) }
                    .buttonStyle(.plain)
            }
            Spacer()
            if zoom < 24 {
                // a mouse cannot pinch, and VoiceOver gets a way in too
                Button {
                    zoom = min(24, zoom * 3)
                    from = clamped(Double(chapter) + 0.5 - Double(map.count) / zoom / 2, zoom)
                } label: { pill(Label("Zoom in", systemImage: "plus.magnifyingglass").labelStyle(.iconOnly)) }
                    .buttonStyle(.plain)
            }
            Menu {
                Picker("Show", selection: $filter) { ForEach(MapFilter.allCases) { Text($0.title).tag($0) } }
            } label: { pill(Label(filter.title, systemImage: "line.3.horizontal.decrease")) }
                .menuStyle(.button).buttonStyle(.plain).fixedSize()
        }
        .padding(.horizontal, 12).padding(.top, 8)
    }

    private func pill(_ label: some View) -> some View {
        label.font(Theme.sans(13, .semibold, relativeTo: .footnote)).foregroundStyle(.white)
            .padding(.horizontal, 14).frame(height: 36).background(.white.opacity(0.14), in: Capsule()).contentShape(Capsule())
    }

    private struct Landmark { let book: Int; let name: String }
    private static let landmarks: [Landmark] = [Landmark(book: 0, name: "Genesis"), Landmark(book: 18, name: "Psalms"), Landmark(book: 22, name: "Isaiah"),
                                                Landmark(book: 39, name: "Matthew"), Landmark(book: 65, name: "Rev.")]

    /// Where the books fall along the bottom.
    private var guide: some View {
        GeometryReader { geo in
            let L = Layout(size: CGSize(width: geo.size.width, height: 1), count: map.count)
            if zoom > 1 {
                // zoomed in, the landmarks are mostly off screen: name the two ends of what is in view
                HStack {
                    Text(bible.title(map.place(Int(from))))
                    Spacer()
                    Text(bible.title(map.place(min(map.count - 1, Int(from + Double(map.count) / zoom) - 1))))
                }
                .font(Theme.sans(11, .semibold, relativeTo: .caption2)).foregroundStyle(.white.opacity(0.75)).padding(.horizontal, 8)
            } else {
                ForEach(Self.landmarks, id: \.book) { mark in
                    Text(mark.name).font(Theme.sans(11, .semibold, relativeTo: .caption2)).foregroundStyle(.white.opacity(0.75))
                        .fixedSize().position(x: min(max(L.x(map.index(Place(book: mark.book, chapter: 1))), 28), geo.size.width - 18), y: 8)
                }
            }
        }
        .frame(height: 16)
        .accessibilityHidden(true)
    }

    private var detail: some View {
        let here = map.place(chapter), book = map.book(around: chapter)
        let shown = Set(map.arcs(touching: chapter).filter { map.shows($0, filter, book: book) }.map { $0.a == chapter ? $0.b : $0.a })
        let links = map.links(chapter).filter { shown.contains($0.chapter) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(bible.title(here)).font(Theme.sans(28, .bold, relativeTo: .title))
                    Text(links.isEmpty ? "No strong links" : "Linked to \(links.count) chapter\(links.count == 1 ? "" : "s")").font(Theme.sans(15)).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Button { open(here) } label: { Text("Read").font(Theme.sans(15, .semibold)).padding(.horizontal, 20).frame(height: 40).contentShape(Capsule()) }
                    .buttonStyle(.plain).background(Theme.button, in: Capsule())
            }
            .padding(.horizontal, Theme.page)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(links, id: \.chapter) { link in
                        let span: Int = abs(link.chapter - chapter)
                        Button { open(map.place(link.chapter)) } label: {
                            HStack(spacing: 8) {
                                Circle().fill(Theme.arc(arcReach(span, of: map.count), dark: true)).frame(width: 10, height: 10)
                                Text(bible.title(map.place(link.chapter))).font(Theme.sans(15, .medium)).fixedSize()
                            }
                            .padding(.horizontal, 14).frame(height: 44).background(.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open \(bible.title(map.place(link.chapter)))")
                    }
                }
                .padding(.horizontal, Theme.page)
            }
            .frame(height: 44)
            .id(chapter)   // a new chapter's list starts at its strongest link
        }
        .foregroundStyle(.white)
    }
}
