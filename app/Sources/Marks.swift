import SwiftUI

/// One verse, as "book.chapter.verse" for storage.
struct VerseRef: Hashable {
    let place: Place
    let verse: Int
    var key: String { "\(place.book).\(place.chapter).\(verse)" }
}

/// Highlights and bookmarks, kept on the device in UserDefaults. No account, no sync yet.
final class Marks: ObservableObject {
    static let colors: [(name: LocalizedStringKey, color: Color)] = [
        ("Yellow", Color(hex: 0xffd84d)), ("Green", Color(hex: 0x7ed98a)),
        ("Blue", Color(hex: 0x7fb2ff)), ("Pink", Color(hex: 0xff9fc4)),
    ]
    private let defaults: UserDefaults
    @Published private(set) var highlights: [String: Int]
    @Published private(set) var bookmarks: Set<String>
    @Published private(set) var notes: [String: String]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        highlights = defaults.dictionary(forKey: "highlights") as? [String: Int] ?? [:]
        bookmarks = Set(defaults.stringArray(forKey: "bookmarks") ?? [])
        notes = defaults.dictionary(forKey: "notes") as? [String: String] ?? [:]
    }

    func note(_ r: VerseRef) -> String? { notes[r.key] }

    func setNote(_ r: VerseRef, _ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        notes[r.key] = t.isEmpty ? nil : t
        defaults.set(notes, forKey: "notes")
    }

    /// "b.c.v" back to a verse, sorted in canon order by the callers.
    static func ref(_ key: String) -> VerseRef? {
        let n = key.split(separator: ".").compactMap { Int($0) }
        return n.count == 3 ? VerseRef(place: Place(book: n[0], chapter: n[1]), verse: n[2]) : nil
    }

    func highlight(_ r: VerseRef) -> Int? { highlights[r.key] }

    func setHighlight(_ r: VerseRef, _ color: Int?) {
        highlights[r.key] = color
        defaults.set(highlights, forKey: "highlights")
    }

    func isBookmarked(_ r: VerseRef) -> Bool { bookmarks.contains(r.key) }

    func toggleBookmark(_ r: VerseRef) {
        if bookmarks.remove(r.key) == nil { bookmarks.insert(r.key) }
        defaults.set(bookmarks.sorted(), forKey: "bookmarks")
    }
}

/// A verse with its number. Press and hold for highlight, copy, share and bookmark.
struct VerseRow: View {
    let number: Int
    let text: String
    let size: Double
    var serif = false
    var spacing = 0.35
    var speaking = false
    @ObservedObject var marks: Marks
    let ref: VerseRef
    let cite: String
    /// The verse's link colour from the arc palette, by how far its strongest cross reference reaches; nil draws plain text.
    /// Dark mode colours the text; light mode keeps text black and colours the number and a 2 pt underline, because
    /// the warm end of the light palette is under 4.5:1 on white and the brand bans darkening it toward brown.
    var link: Color? = nil
    @Environment(\.colorScheme) private var scheme
    @State private var editing = false
    @State private var sharingImage = false
    @State private var showingRefs = false
    @State private var showingPlans = false
    @State private var draft = ""

    var body: some View {
        let mark = marks.highlight(ref)
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            (Text("\(number) ").font(.system(size: size * 0.6, weight: .semibold)).foregroundColor(link ?? Theme.secondary)
             + Text(text).font(serif ? .system(size: size, design: .serif) : Theme.sans(size))
                .foregroundColor(scheme == .dark ? link ?? .primary : .primary)
                .underline(link != nil, color: (link ?? .clear).opacity(scheme == .dark ? 0.35 : 1)))
                .lineSpacing(size * spacing)
            if marks.note(ref) != nil {
                Image(systemName: "note.text").font(.caption).foregroundStyle(Theme.accent).padding(.leading, 6)
                    .accessibilityLabel("Has a note")
            }
            if marks.isBookmarked(ref) {
                Image(systemName: "bookmark.fill").font(.caption).foregroundStyle(Theme.accent).padding(.leading, 6)
                    .accessibilityLabel("Bookmarked")
            }
        }
        .padding(.horizontal, 4).padding(.vertical, 2)
        .background(mark.map { Marks.colors[$0].color.opacity(0.35) } ?? .clear, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.accent, lineWidth: speaking ? 2 : 0))
        .animation(.easeInOut(duration: 0.2), value: speaking)
        .contentShape(Rectangle())
        .onTapGesture { if link != nil { showingRefs = true } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(link != nil ? .isLink : [])
        .accessibilityHint(link != nil ? "Shows cross references" : "")
        .contextMenu {
            Menu("Highlight", systemImage: "highlighter") {
                ForEach(Marks.colors.indices, id: \.self) { i in
                    Button(Marks.colors[i].name) { marks.setHighlight(ref, i) }
                }
                if mark != nil { Button("Remove Highlight", systemImage: "eraser", role: .destructive) { marks.setHighlight(ref, nil) } }
            }
            Button(marks.isBookmarked(ref) ? "Remove Bookmark" : "Bookmark", systemImage: marks.isBookmarked(ref) ? "bookmark.slash" : "bookmark") { marks.toggleBookmark(ref) }
            Button(marks.note(ref) == nil ? "Add Note" : "Edit Note", systemImage: marks.note(ref) == nil ? "note.text.badge.plus" : "square.and.pencil") { draft = marks.note(ref) ?? ""; editing = true }
            Button("Cross References", systemImage: ProStore.shared.isPro ? "arrow.triangle.branch" : "lock") {
                if ProStore.shared.isPro { showingRefs = true } else { showingPlans = true }
            }
            Button("Copy", systemImage: "doc.on.doc") { copy("\(text)\n\(cite)") }
            ShareLink(item: "\(text)\n\(cite)")
            Button("Share as Image", systemImage: "photo") { sharingImage = true }
        }
        .sheet(isPresented: $sharingImage) { ShareImageSheet(text: text, cite: cite) }
        .sheet(isPresented: $showingRefs) { CrossRefSheet(ref: ref, cite: cite) }
        .proPlans($showingPlans)
        .task { if UserDefaults.standard.integer(forKey: "showRefs") == number { showingRefs = true } }
        .sheet(isPresented: $editing) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    Text(text).font(.callout).foregroundStyle(.secondary).lineLimit(4)
                    TextEditor(text: $draft).font(.body).scrollContentBackground(.hidden)
                        .padding(8).background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
                }
                .padding(20)
                .navigationTitle(cite)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editing = false } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") { marks.setNote(ref, draft); editing = false } }
                }
            }
            #if os(macOS)
            .frame(minWidth: 420, minHeight: 320)
            #endif
        }
    }

    private func copy(_ s: String) {
        #if os(iOS)
        UIPasteboard.general.string = s
        #else
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s, forType: .string)
        #endif
    }
}

/// Verses that speak to this one, coloured by how far each reaches. Tap one to jump to it.
struct CrossRefSheet: View {
    let ref: VerseRef
    let cite: String
    @AppStorage("book") private var book = Place.home.book
    @AppStorage("chapter") private var chapter = Place.home.chapter
    @AppStorage("jumpVerse") private var jump = 0
    @AppStorage("trail") private var trail = ""
    @AppStorage("tab") private var tab = "bible"
    @AppStorage("mapChapter") private var mapChapter = -1
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    private let bible = Bible.shared
    @LinkPalette private var linkColour

    var body: some View {
        NavigationStack {
            List {
                let refs = bible.crossRefs(ref)
                if refs.isEmpty { Text("No cross references for this verse.").foregroundStyle(.secondary) }
                Button { mapChapter = ArcMap.shared.index(ref.place); tab = "map"; dismiss() } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        if !refs.isEmpty { VerseArcs(from: ref.place, to: refs.map(\.place)) }
                        Label("See \(bible.title(ref.place)) on the Map", systemImage: "rainbow")
                    }
                }
                .buttonStyle(.plain).foregroundStyle(Theme.accent)
                ForEach(refs, id: \.key) { r in
                    let colour = linkColour(bible.reach(ref, to: r) ?? 0, scheme == .dark)
                    Button {
                        trail = (trail.split(separator: ",").map(String.init) + [ref.key]).suffix(20).joined(separator: ",")
                        book = r.place.book; chapter = r.place.chapter; jump = r.verse; dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Circle().fill(colour).frame(width: 10, height: 10).accessibilityHidden(true)
                                Text("\(bible.title(r.place)):\(r.verse)").font(.subheadline.weight(.semibold))
                                    .foregroundStyle(scheme == .dark ? colour : .primary)
                            }
                            Text(bible.verses(r.place)[r.verse - 1]).foregroundStyle(.primary).lineLimit(3)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
                let w = bible.witnesses(ref)
                if !w.isEmpty {
                    Section("Witnesses outside the Bible") {
                        ForEach(w, id: \.self) { x in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(x.source).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(x.kind).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                                }
                                Text(x.note).foregroundStyle(.primary)
                                Text(x.date).font(.caption).foregroundStyle(Theme.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                Text("Cross references from OpenBible.info, CC BY.").font(.caption).foregroundStyle(.secondary).listRowBackground(Color.clear)
            }
            .navigationTitle(cite.replacingOccurrences(of: " KJV", with: ""))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 480)
        #endif
    }
}
