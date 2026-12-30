import SwiftUI
import UserNotifications

/// Where you left off, and one verse a day. The verse is the same for everyone on a given day.
struct TodayView: View {
    let read: () -> Void
    @AppStorage("book") private var book = Place.home.book
    @AppStorage("chapter") private var chapter = Place.home.chapter
    @State private var shareCard: (text: String, cite: String)?
    @State private var telling = UserDefaults.standard.bool(forKey: "showStory")   // QA: -showStory YES -storyTime 40
    @State private var plans = false
    @ObservedObject private var pro = ProStore.shared
    @State private var showingSaved = UserDefaults.standard.bool(forKey: "showSaved")
    @EnvironmentObject private var marks: Marks
    @AppStorage("jumpVerse") private var jump = 0
    @AppStorage("mapChapter") private var mapChapter = -1
    @AppStorage("tab") private var tab = ""
    @AppStorage("verseReminder") private var reminder = false
    @AppStorage("verseMinute") private var minute = 8 * 60
    private let bible = Bible.shared

    static var verses: [String] { VerseOfDay.refs }

    static func ofTheDay(_ date: Date = .now) -> String { VerseOfDay.ofTheDay(date) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day()).textCase(.uppercase)
                            .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        Text("Today").font(Theme.sans(34, .bold, relativeTo: .largeTitle))
                    }
                    .padding(.bottom, 8)
                    if let r = bible.ref(Self.ofTheDay()) { hero(r) }
                    card("Continue reading") {
                        row("book", Text(bible.title(Place(book: book, chapter: chapter))).font(.headline)) { read() }
                    }
                    if let story = Story.aroundTheFire {
                        card("Around the fire") {
                            Button { if pro.isPro { telling = true } else { plans = true } } label: { StoryCard(story: story, locked: !pro.isPro) }
                                .buttonStyle(.plain)
                                .proPlans($plans)
                        }
                    }
                    card("Reading plan") {
                        PlanCard { p in book = p.book; chapter = p.chapter; read() }
                    }
                    card("Saved") {
                        row("bookmark", Text(saved == 0 ? "Press and hold a verse to keep it here." : "Bookmarks, highlights and notes")) { showingSaved = true }
                    }
                    card("Engravings") {
                        PlateStrip { p in book = p.book; chapter = p.chapter; read() }
                    }
                }
                .frame(maxWidth: Theme.measure, alignment: .leading)
                .task { await DailyVerse.schedule(on: reminder, minute: minute) { reminder = $0 } }
                .sheet(isPresented: Binding(get: { shareCard != nil }, set: { if !$0 { shareCard = nil } })) {
                    if let c = shareCard { ShareImageSheet(text: c.text, cite: c.cite) }
                }
                .sheet(isPresented: $showingSaved) {
                    SavedView { p in book = p.book; chapter = p.chapter; showingSaved = false; read() }.environmentObject(marks)
                }
                .sheet(isPresented: $telling) {
                    if let story = Story.aroundTheFire {
                        StoryView(story: story) { r in book = r.place.book; chapter = r.place.chapter; jump = r.verse; read() }
                    }
                }
                .padding(.horizontal, Theme.page).padding(.vertical, 24)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var saved: Int { marks.bookmarks.count + marks.highlights.count + marks.notes.count }

    /// The verse of the day, white on the icon's navy under its arcs: the screen's one loud thing.
    private func hero(_ r: VerseRef) -> some View {
        let text = bible.verses(r.place)[r.verse - 1]
        let cite = "\(bible.title(r.place)):\(r.verse) KJV"
        // an engraving from the verse's chapter, or the nearest in its book, and the arcs from the verse
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        let near = Plate.all.filter { $0.book == r.place.book }.min { abs($0.chapter - r.place.chapter) < abs($1.chapter - r.place.chapter) }
        let plate = Plate.at(r.place).first ?? near ?? (Plate.all.isEmpty ? nil : Plate.all[day % Plate.all.count])
        let refs = bible.crossRefs(r)
        return VStack(alignment: .leading, spacing: 20) {
            if let plate {
                Button { book = plate.book; chapter = plate.chapter; read() } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        PlateView(plate: plate, pixels: 900).aspectRatio(4 / 3, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        Text(plate.cite).font(.footnote).opacity(0.7)
                    }
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 10) {
                ArcMark().frame(width: 32, height: 32).accessibilityHidden(true)
                Text("Verse of the day").textCase(.uppercase).font(.footnote.weight(.semibold)).opacity(0.8)
            }
            Text(text).font(.system(.title2, design: .serif)).lineSpacing(4)
            Text(cite).font(.subheadline.weight(.semibold)).opacity(0.8)
            if !refs.isEmpty {
                Button { mapChapter = ArcMap.shared.index(r.place); tab = "map" } label: {
                    VerseArcs(from: r.place, to: refs.map(\.place))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("See \(bible.title(r.place)) on the Map")
            }
            HStack(spacing: 12) {
                Button { book = r.place.book; chapter = r.place.chapter; read() } label: {
                    Text("Read \(bible.title(r.place))").font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: 0x14254f))
                        .padding(.horizontal, 20).frame(minHeight: 44).background(.white, in: Capsule())
                }
                Button { shareCard = (text, cite) } label: {
                    Label("Share", systemImage: "square.and.arrow.up").font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 20).frame(minHeight: 44).background(.white.opacity(0.16), in: Capsule())
                }
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.iconTile, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.12)))
    }

    private func row(_ icon: String, _ label: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(Theme.accent).accessibilityHidden(true)
                label.multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func card<C: View>(_ title: LocalizedStringKey, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).textCase(.uppercase).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            content()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 28))
    }
}

/// The verse of the day as a local notification. Thirty days are queued ahead, refreshed every time Today appears.
enum DailyVerse {
    static let days = 30

    /// Title and body for each of the next `days` days starting at `from`, at `minute` past midnight.
    static func plan(from: Date = .now, minute: Int, bible: Bible = .shared) -> [(date: Date, cite: String, text: String)] {
        let cal = Calendar.current, start = cal.startOfDay(for: from)
        return (0..<days).compactMap { d in
            guard let day = cal.date(byAdding: .day, value: d, to: start),
                  let fire = cal.date(byAdding: .minute, value: minute, to: day), fire > from,
                  let r = bible.ref(TodayView.ofTheDay(day)) else { return nil }
            return (fire, "\(bible.title(r.place)):\(r.verse)", bible.verses(r.place)[r.verse - 1])
        }
    }

    static func schedule(on: Bool, minute: Int, denied: (Bool) -> Void) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0...days).map { "verse-\($0)" })
        guard on else { return }
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return denied(false) }
        for (i, p) in plan(minute: minute).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = p.cite
            content.body = p.text
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: p.date)
            try? await center.add(UNNotificationRequest(identifier: "verse-\(i)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}
