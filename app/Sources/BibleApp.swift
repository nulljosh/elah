import SwiftUI
#if os(iOS)
#endif

@main
struct BibleApp: App {
    /// The Bible is the main tab: every launch opens there, whichever tab was last used. A -tab launch flag still wins.
    init() { UserDefaults.standard.removeObject(forKey: "tab") }

    var body: some Scene {
        WindowGroup { RootView() }
        #if os(macOS)
        .defaultSize(width: 760, height: 900)
        #endif
    }
}

struct RootView: View {
    @AppStorage("tab") private var tab = "bible"
    @StateObject private var marks = Marks()
    var body: some View {
        TabView(selection: $tab) {
            ReaderView()
                .tabItem { Label("Bible", systemImage: "book") }.tag("bible")
            TodayView { tab = "bible" }
                .tabItem { Label("Today", systemImage: "sun.max") }.tag("today")
            ArcMapView(open: open)
                .tabItem { Label("Map", systemImage: "rainbow") }.tag("map")
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }.tag("settings")
        }
        .environmentObject(marks)
        .font(Theme.sans(17))
        .tint(Theme.accent)
        .overlay {
            if !splashing && welcomed && seen != Self.version {
                WhatsNew(version: Self.version) { withAnimation(.easeOut(duration: 0.25)) { seen = Self.version } }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay { if splashing { Splash { splashing = false } } }
    }
    @State private var splashing = true
    @AppStorage("welcomed") private var welcomed = false
    /// The version whose What's New was last shown; first-run users finish the walkthrough instead. QA: -welcomed YES -seenVersion 2.3.0 skips both.
    @AppStorage("seenVersion") private var seen = ""
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""

    /// The Map opens a chapter by setting it, then showing the Bible tab. The reader stops listening on the change.
    private func open(_ p: Place) {
        UserDefaults.standard.set(p.book, forKey: "book"); UserDefaults.standard.set(p.chapter, forKey: "chapter"); tab = "bible"
    }
}

/// The icon's arcs draw themselves, the tile fills in under them, then it opens out of the way. About a second, once per launch.
struct Splash: View {
    let done: () -> Void
    @State private var drawn: CGFloat = 0
    @State private var filled = false
    @State private var leaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Rectangle().fill(.background).ignoresSafeArea()
            ZStack {
                RoundedRectangle(cornerRadius: 27, style: .continuous).fill(Theme.iconTile).opacity(filled ? 1 : 0)
                ArcMark(drawn: drawn).padding(10)
            }
            .frame(width: 120, height: 120)
            .scaleEffect(leaving ? 1.6 : 1)
        }
        .opacity(leaving ? 0 : 1)
        .accessibilityHidden(true)
        .task {
            if reduceMotion { filled = true; drawn = 1; try? await Task.sleep(for: .milliseconds(300)) } else {
                withAnimation(.easeInOut(duration: 0.55)) { drawn = 1 }
                try? await Task.sleep(for: .milliseconds(450))
                withAnimation(.easeIn(duration: 0.25)) { filled = true }
                try? await Task.sleep(for: .milliseconds(300))
            }
            withAnimation(.easeIn(duration: 0.3)) { leaving = true }
            try? await Task.sleep(for: .milliseconds(300))
            done()
        }
    }
}

struct ReaderView: View {
    @AppStorage("book") private var book = Place.home.book
    @AppStorage("chapter") private var chapter = Place.home.chapter
    @AppStorage("textSize") private var textSize = 19.0
    @AppStorage("version") private var version = Version.kjv.rawValue
    @State private var picking = false
    @State private var plans = false
    @ObservedObject private var pro = ProStore.shared
    @State private var reading = false
    @State private var searching = UserDefaults.standard.bool(forKey: "showSearch")
    @Environment(\.horizontalSizeClass) private var width
    @AppStorage("serif") private var serif = false
    @AppStorage("spacing") private var spacing = 0.35
    @AppStorage("links") private var links = true
    @AppStorage("welcomed") private var welcomed = false
    @AppStorage("seenVersion") private var seen = ""
    @AppStorage("jumpVerse") private var jump = 0
    @AppStorage("trail") private var trail = ""
    @State private var flash: Int?
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var marks: Marks
    @StateObject private var speaker = Speaker()
    private let bible = Bible.shared
    @LinkPalette private var linkColour

    private var place: Place { Place(book: book, chapter: chapter) }
    private var current: Version { Version.reading(version, pro: pro.isPro) }
    private var text: [String] { bible.verses(place, current) }

    var body: some View {
        NavigationStack {
            kjv
            .toolbar { toolbar }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .sheet(isPresented: $picking) { BookPicker(place: place) { go($0) } }
            .sheet(isPresented: $searching) { SearchView { go($0) } }
            .proPlans($plans)
            .onChange(of: place) { speaker.stop() }   // the Map and Today change the chapter too
            .onChange(of: version) { speaker.stop() }
            .onReceive(NotificationCenter.default.publisher(for: StoryPlayer.started)) { _ in speaker.stop() }
            .onAppear { picking = UserDefaults.standard.bool(forKey: "showBooks")}
            .task { if UserDefaults.standard.bool(forKey: "showPlayer") { speaker.preview(text, at: 12) }
                if UserDefaults.standard.bool(forKey: "showReading") { try? await Task.sleep(for: .seconds(1)); reading = true } }
        }
        .tint(Theme.accent)
    }

    private var kjv: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button { picking = true } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(bible.title(place)).font(serif ? .system(.largeTitle, design: .serif).bold() : Theme.sans(34, .bold, relativeTo: .largeTitle))
                            .multilineTextAlignment(.leading)
                        Image(systemName: "chevron.down").font(.headline).foregroundStyle(Theme.secondary).accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint("Choose another book or chapter")
                .padding(.bottom, 8)
                if !welcomed { Walkthrough { withAnimation(.easeOut(duration: 0.25)) { welcomed = true; seen = RootView.version } }.padding(.bottom, 8) }
                if let plate = Plate.at(place).first { ChapterPlate(plate: plate).padding(.bottom, 12) }
                ForEach(Array(text.enumerated()), id: \.offset) { i, v in
                    if !v.isEmpty {
                        let ref = VerseRef(place: place, verse: i + 1)
                        ForEach(Plate.at(place).dropFirst().filter { $0.verse == i + 1 }) { ChapterPlate(plate: $0).padding(.vertical, 12) }
                        VerseRow(number: i + 1, text: v, size: textSize, serif: serif, spacing: spacing, speaking: speaker.verse == i + 1 || flash == i + 1, marks: marks, ref: ref, cite: "\(bible.title(place)):\(i + 1) \(current.rawValue)",
                                 link: links && pro.isPro ? bible.reach(ref).map { linkColour($0, scheme == .dark) } : nil)
                            .id(i + 1)
                    }
                }
                HStack {
                    if let p = bible.previous(place) { chapterButton("chevron.left", bible.title(p)) { go(p) } }
                    Spacer()
                    if let n = bible.next(place) { chapterButton("chevron.right", bible.title(n)) { go(n) } }
                }
                .padding(.top, 24)
            }
            .frame(maxWidth: Theme.measure, alignment: .leading)
            .padding(.horizontal, Theme.page).padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .id("\(place.book).\(place.chapter).\(version)")
        .task(id: "\(place.book).\(place.chapter).\(jump)") {
            guard jump > 0 else { return }
            let target = jump
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(target, anchor: .center) }
            flash = target; jump = 0
            try? await Task.sleep(for: .seconds(1.4))
            if flash == target { flash = nil }
        }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                if let last = trail.split(separator: ",").last.map(String.init), let back = Marks.ref(last) { backBar(back) }
                if speaker.active { listenBar }
            }
        }
    }

    /// Walks back along the chain of cross references, one verse at a time.
    private func backBar(_ r: VerseRef) -> some View {
        Button {
            trail = trail.split(separator: ",").dropLast().joined(separator: ",")
            speaker.stop(); book = r.place.book; chapter = r.place.chapter; jump = r.verse
        } label: {
            Label("Back to \(bible.title(r.place)):\(r.verse)", systemImage: "arrow.uturn.backward")
                .font(.subheadline.weight(.semibold)).padding(.horizontal, 16).frame(height: Theme.control)
        }
        .buttonStyle(.plain).foregroundStyle(Theme.accent)
        .background(.regularMaterial, in: Capsule())
        .padding(.bottom, 8)
    }

    private var listenBar: some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Listening").font(.caption).foregroundStyle(Theme.secondary)
                Text("\(bible.title(place)):\(speaker.verse ?? 1)").font(.subheadline.weight(.semibold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer()
            Group {
                Button { speaker.skip(-1) } label: { Image(systemName: "backward.fill") }.accessibilityLabel("Previous verse")
                Button { speaker.toggle(text) } label: { Image(systemName: speaker.playing ? "pause.fill" : "play.fill") }
                    .accessibilityLabel(speaker.playing ? "Pause" : "Play")
                Button { speaker.skip(1) } label: { Image(systemName: "forward.fill") }.accessibilityLabel("Next verse")
                Menu {
                    ForEach([0.75, 1.0, 1.25, 1.5], id: \.self) { r in
                        Button { speaker.setRate(r) } label: { if speaker.rate == r { Label(rateLabel(r), systemImage: "checkmark") } else { Text(rateLabel(r)) } }
                    }
                } label: { Text(rateLabel(speaker.rate)).font(.subheadline.weight(.semibold)).monospacedDigit() }
                    .accessibilityLabel("Speed \(rateLabel(speaker.rate))")
                Button { speaker.stop() } label: { Image(systemName: "xmark") }.accessibilityLabel("Stop listening")
            }
            .frame(width: 40, height: 44)
            .contentShape(Rectangle())
            .buttonStyle(.plain)
            .foregroundStyle(Theme.accent)
        }
        .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 6)
        .background(.regularMaterial, in: Capsule())
        .padding(.horizontal, 12).padding(.bottom, 8)
        .frame(maxWidth: Theme.measure)
    }

    private func rateLabel(_ r: Double) -> String { r == 1 ? "1x" : String(format: "%gx", r) }

    private func chapterButton(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: icon).frame(height: Theme.control).padding(.horizontal, 16).contentShape(Capsule()) }
            .buttonStyle(.plain).background(Theme.surface, in: Capsule())
            .accessibilityLabel(title)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button { go(.home) } label: { Label("Home", systemImage: "house").labelStyle(.iconOnly) } // opens 1 Timothy 2; icon only, no title
        }
        ToolbarItem(placement: .principal) {
            Button { picking = true } label: {
                Text(bible.title(place)).font(.headline).lineLimit(1).fixedSize()
                    .padding(.horizontal, 14).padding(.vertical, 6).background(Theme.surface, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Choose book and chapter, now \(bible.title(place))")
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { searching = true } label: { Label("Search", systemImage: "magnifyingglass") }
            // An iPhone has no room for a fourth button beside the title, so there the version is in the Reading sheet.
            if width != .compact {
                Menu {
                    VersionPicker { plans = true }
                } label: { Text(current.rawValue).font(.subheadline.weight(.semibold)) }
                .accessibilityLabel("Version, now \(current.title)")
            }
            Button { speaker.toggle(text) } label: {
                Label(speaker.playing ? "Pause" : "Listen", systemImage: speaker.playing ? "pause.fill" : "headphones")
            }
            Button { reading = true } label: { Label("Reading Settings", systemImage: "textformat.size") }
                .popover(isPresented: $reading) { ReadingSettings().presentationCompactAdaptation(.sheet).presentationDetents([.height(700), .large]) }
        }
    }

    private func go(_ p: Place) { speaker.stop(); trail = ""; book = p.book; chapter = p.chapter }
}

struct BookPicker: View {
    let place: Place
    let pick: (Place) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var open: Int?
    private let bible = Bible.shared
    private let columns = [GridItem(.adaptive(minimum: 52), spacing: 8)]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    section("Old Testament", 0..<39)
                    section("New Testament", 39..<bible.books.count)
                }
                .onAppear { open = place.book; proxy.scrollTo(place.book, anchor: .top) }
            }
            .navigationTitle("Books")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 560)
        #endif
    }

    private func section(_ title: LocalizedStringKey, _ range: Range<Int>) -> some View {
        Section(title) {
            ForEach(range, id: \.self) { i in
                let b = bible.books[i]
                Button { withAnimation(.easeInOut(duration: 0.2)) { open = open == i ? nil : i } } label: {
                    HStack {
                        Text(b.name).foregroundStyle(i == place.book ? Theme.accent : .primary)
                        Spacer()
                        Image(systemName: open == i ? "chevron.up" : "chevron.down").foregroundStyle(.secondary).font(.footnote).accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(open == i ? "Expanded" : "Collapsed")
                .id(i)
                if open == i {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(1...b.chapters.count, id: \.self) { c in
                            Button("\(c)") { pick(Place(book: i, chapter: c)); dismiss() }
                                .buttonStyle(.plain).frame(maxWidth: .infinity, minHeight: 44)
                                .background(place == Place(book: i, chapter: c) ? Theme.accent.opacity(0.2) : Theme.surface, in: RoundedRectangle(cornerRadius: 10))
                                .accessibilityAddTraits(place == Place(book: i, chapter: c) ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 0)
        #endif
    }
}

