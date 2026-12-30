import SwiftUI

private struct Book: Decodable {
    let name: String
    let chapters: [[String]]
}

/// The day's verse and the chapter around it, from the bundled King James text.
struct Passage {
    let reference: String
    let title: String
    let verse: Int
    let verses: [String]

    var text: String { verses.indices.contains(verse - 1) ? verses[verse - 1] : "" }

    static func today() -> Passage? { load(DailyVerse.ofTheDay()) }

    /// "1 Samuel 17:45": the last space splits the book from chapter and verse.
    static func load(_ reference: String) -> Passage? {
        guard let space = reference.lastIndex(of: " "),
              let url = Bundle.main.url(forResource: "kjv", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let books = try? JSONDecoder().decode([Book].self, from: data) else { return nil }
        let name = String(reference[..<space])
        let numbers = reference[reference.index(after: space)...].split(separator: ":").compactMap { Int($0) }
        guard numbers.count == 2, let book = books.first(where: { $0.name == name }),
              book.chapters.indices.contains(numbers[0] - 1) else { return nil }
        return Passage(reference: reference, title: "\(name) \(numbers[0])", verse: numbers[1], verses: book.chapters[numbers[0] - 1])
    }
}

private let gold = Color(red: 0.85, green: 0.68, blue: 0.32)

struct TodayVerse: View {
    @State private var passage: Passage?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            ScrollView {
                if let passage {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(passage.reference).font(.headline).foregroundStyle(gold)
                        Text(passage.text).font(.body)
                        NavigationLink("Read chapter") { Chapter(passage: passage) }
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("Today")
        }
        .onAppear { passage = Passage.today() }
        .onChange(of: phase) { _, new in
            if new == .active, passage?.reference != DailyVerse.ofTheDay() { passage = Passage.today() }
        }
    }
}

struct Chapter: View {
    let passage: Passage

    var body: some View {
        ScrollViewReader { proxy in
            List(Array(passage.verses.enumerated()), id: \.offset) { index, text in
                (Text("\(index + 1) ").font(.caption2).foregroundStyle(gold) + Text(text))
                    .id(index + 1)
                    .listRowBackground(Color.clear)
            }
            .onAppear { proxy.scrollTo(passage.verse, anchor: .top) }
        }
        .navigationTitle(passage.title)
    }
}
