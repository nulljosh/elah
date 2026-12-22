import SwiftUI

/// Search every KJV verse on the device. Results group by book; tap one to open its chapter.
struct SearchView: View {
    var inTab = false
    let open: (Place) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = UserDefaults.standard.string(forKey: "searchQuery") ?? ""
    @State private var hits: [(ref: VerseRef, text: String)] = []
    @AppStorage("searchScope") private var scope = Bible.Scope.all
    private let bible = Bible.shared

    /// Verses with the words side by side, shown first when there are several words.
    private var exact: [(ref: VerseRef, text: String)] {
        let words = Bible.terms(query)
        guard words.count > 1 else { return [] }
        let phrase = words.joined(separator: " ")
        return Array(hits.lazy.filter { Bible.wordStart(of: phrase, in: $0.text) != nil }.prefix(10))
    }

    private var groups: [(book: Int, hits: [(ref: VerseRef, text: String)])] {
        Dictionary(grouping: hits, by: { $0.ref.place.book }).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Scope", selection: $scope) { ForEach(Bible.Scope.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) } }
                    .pickerStyle(.segmented).listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                if query.isEmpty {
                    Text("Type a reference, like John 3:16, or any words. Put words in quotes to find an exact phrase, like \u{201C}smooth stones\u{201D}.").font(.callout).foregroundStyle(.secondary).listRowBackground(Color.clear)
                }
                if let t = bible.typed(query) {
                    Button { show(t.place, t.verse) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Go to \(bible.title(t.place))\(t.verse.map { ":\($0)" } ?? "")").font(.headline).foregroundStyle(Theme.accent)
                            Text(bible.verses(t.place)[(t.verse ?? 1) - 1]).foregroundStyle(.primary).lineLimit(3)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                } else if !query.isEmpty && hits.isEmpty {
                    Text("No verses with \u{201C}\(query)\u{201D}").foregroundStyle(.secondary)
                } else if !hits.isEmpty {
                    Text(hits.count == 2000 ? "First 2,000 verses" : hits.count == 1 ? "1 verse" : "\(hits.count) verses").font(.footnote).foregroundStyle(.secondary)
                }
                let first = exact
                if !first.isEmpty && first.count < hits.count {
                    Section("Those words together") { ForEach(first, id: \.ref.key) { row($0.ref, $0.text) } }
                }
                ForEach(groups, id: \.book) { g in
                    Section("\(bible.books[g.book].name), \(g.hits.count)") { ForEach(g.hits, id: \.ref.key) { row($0.ref, $0.text) } }
                }
            }
            #if os(iOS)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Words in any verse")
            #else
            .searchable(text: $query, prompt: "Words in any verse")
            #endif
            .task(id: "\(query)|\(scope.rawValue)") {
                try? await Task.sleep(for: .milliseconds(200))
                let q = query, sc = scope
                hits = await Task.detached { Bible.shared.search(q, scope: sc) }.value
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .navigationTitle("Search")
            .toolbar { if !inTab { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } } }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }
    private func row(_ ref: VerseRef, _ text: String) -> some View {
        Button { show(ref.place, ref.verse) } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(bible.title(ref.place)):\(ref.verse)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                Text(marked(text)).foregroundStyle(.primary).lineLimit(3)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Opens the chapter and scrolls to the verse, not just to the top of the page.
    private func show(_ place: Place, _ verse: Int?) {
        UserDefaults.standard.set(verse ?? 0, forKey: "jumpVerse")
        open(place); dismiss()
    }

    /// The verse with every searched word in bold.
    private func marked(_ text: String) -> AttributedString {
        var out = AttributedString(text)
        for word in Bible.terms(query) {
            var at = text.startIndex
            while let r = Bible.wordStart(of: word, in: text, from: at) {
                if let a = Range(r, in: out) { out[a].inlinePresentationIntent = .stronglyEmphasized }
                at = r.upperBound
            }
        }
        return out
    }
}
