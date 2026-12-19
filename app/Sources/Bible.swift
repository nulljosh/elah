import Foundation

/// A place in the Bible: book index (0 to 65) and chapter (1 based).
struct Place: Codable, Hashable {
    var book: Int
    var chapter: Int
    /// The home passage: 1 Timothy 2, for 2:12.
    static let home = Place(book: 53, chapter: 2)
    static let goliath = Place(book: 8, chapter: 17)
}

/// Every version Elah carries, all public domain and bundled as text. The KJV is the canon the rest follow:
/// book names, chapter counts, references and search scope.
enum Version: String, CaseIterable, Identifiable {
    case kjv = "KJV", bsb = "BSB", asv = "ASV", nheb = "NHEB", ylt = "YLT", darby = "Darby", webster = "Webster", bbe = "BBE", geneva = "Geneva"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .kjv: "King James Version"
        case .bsb: "Berean Standard Bible"
        case .asv: "American Standard Version"
        case .nheb: "New Heart English Bible"
        case .ylt: "Young's Literal Translation"
        case .darby: "Darby Bible"
        case .webster: "Webster Bible"
        case .bbe: "Bible in Basic English"
        case .geneva: "Geneva Bible (1599)"
        }
    }
}

struct Book: Decodable {
    let name: String
    let chapters: [[String]]
}

/// The King James text, bundled (public domain), loaded once.
final class Bible {
    static let shared = Bible()
    let books: [Book]

    init(data: Data? = nil) {
        let raw = data ?? Bundle.main.url(forResource: "kjv", withExtension: "json").flatMap { try? Data(contentsOf: $0) } ?? Data()
        books = (try? JSONDecoder().decode([Book].self, from: raw)) ?? []
    }

    func verses(_ p: Place) -> [String] {
        guard books.indices.contains(p.book), books[p.book].chapters.indices.contains(p.chapter - 1) else { return [] }
        return books[p.book].chapters[p.chapter - 1]
    }

    private var others: [Version: [Book]] = [:]
    private let lock = NSLock()

    /// A chapter in any version. Other versions load from the bundle on first use; a verse a version leaves out is "".
    func verses(_ p: Place, _ v: Version) -> [String] {
        guard v != .kjv else { return verses(p) }
        lock.lock()
        if others[v] == nil {
            let raw = Bundle.main.url(forResource: v.rawValue.lowercased(), withExtension: "json").flatMap { try? Data(contentsOf: $0) } ?? Data()
            others[v] = (try? JSONDecoder().decode([Book].self, from: raw)) ?? []
        }
        let books = others[v] ?? []
        lock.unlock()
        guard books.indices.contains(p.book), books[p.book].chapters.indices.contains(p.chapter - 1) else { return [] }
        return books[p.book].chapters[p.chapter - 1]
    }

    func title(_ p: Place) -> String { books.indices.contains(p.book) ? "\(books[p.book].name) \(p.chapter)" : "" }

    func next(_ p: Place) -> Place? {
        if p.chapter < books[p.book].chapters.count { return Place(book: p.book, chapter: p.chapter + 1) }
        return p.book + 1 < books.count ? Place(book: p.book + 1, chapter: 1) : nil
    }

    func previous(_ p: Place) -> Place? {
        if p.chapter > 1 { return Place(book: p.book, chapter: p.chapter - 1) }
        return p.book > 0 ? Place(book: p.book - 1, chapter: books[p.book - 1].chapters.count) : nil
    }

    /// Parses "1 Samuel 17:49" into a verse, nil if the book, chapter or verse does not exist.
    func ref(_ s: String) -> VerseRef? {
        guard let space = s.lastIndex(of: " ") else { return nil }
        let name = String(s[..<space]), cv = s[s.index(after: space)...].split(separator: ":")
        guard cv.count == 2, let c = Int(cv[0]), let v = Int(cv[1]),
              let b = books.firstIndex(where: { $0.name == name }) else { return nil }
        let p = Place(book: b, chapter: c)
        return verses(p).indices.contains(v - 1) ? VerseRef(place: p, verse: v) : nil
    }

    /// A typed reference: "John 3:16", "1 cor 13", "ps 23:1-3". Needs a chapter number, so plain words still search the text.
    /// A full book name wins over a shorter match, so "John 3" is John and "jo 3" is the first book starting with "jo".
    func typed(_ query: String) -> (place: Place, verse: Int?)? {
        guard let m = query.lowercased().trimmingCharacters(in: .whitespaces).wholeMatch(of: #/(.*[a-z])\.?\s*(\d+)(?:\s*:\s*(\d+)(?:\s*-\s*\d+)?)?/#),
              let c = Int(m.2) else { return nil }
        let name = m.1.split(separator: " ").joined(separator: " ")
        guard let b = books.firstIndex(where: { $0.name.lowercased() == name }) ?? books.firstIndex(where: { $0.name.lowercased().hasPrefix(name) }),
              books[b].chapters.indices.contains(c - 1) else { return nil }
        let p = Place(book: b, chapter: c)
        guard let v = m.3.flatMap({ Int($0) }) else { return (p, nil) }
        return verses(p).indices.contains(v - 1) ? (p, v) : nil
    }

    enum Scope: String, CaseIterable { case all = "All", old = "Old Testament", new = "New Testament" }

    /// Every verse containing all the words of the query, in canon order. Words match from their start, so "ark" finds
    /// "ark" and "arks" but not "dark". A query in double quotes matches as one phrase.
    func search(_ query: String, scope: Scope = .all, limit: Int = 2000) -> [(ref: VerseRef, text: String)] {
        let words = Self.terms(query)
        guard !words.isEmpty else { return [] }
        let range = scope == .old ? 0..<39 : scope == .new ? 39..<books.count : 0..<books.count
        var hits: [(VerseRef, String)] = []
        for (b, book) in books.enumerated() where range.contains(b) {
            for (c, chapter) in book.chapters.enumerated() {
                for (v, text) in chapter.enumerated() {
                    let t = text.lowercased()
                    if words.allSatisfy({ t.contains($0) && Self.wordStart(of: $0, in: t) != nil }) {
                        hits.append((VerseRef(place: Place(book: b, chapter: c + 1), verse: v + 1), text))
                        if hits.count == limit { return hits }
                    }
                }
            }
        }
        return hits
    }

    /// The words to look for: one phrase when the query is in double quotes, otherwise each word on its own.
    /// Commas and full stops typed around a word are dropped, and a typed apostrophe becomes the curly one the King James text uses.
    static func terms(_ query: String) -> [String] {
        let q = query.lowercased().replacingOccurrences(of: "'", with: "\u{2019}").trimmingCharacters(in: .whitespaces)
        if q.count > 2, let f = q.first, let l = q.last, "\"\u{201C}".contains(f), "\"\u{201D}".contains(l) { return [String(q.dropFirst().dropLast())] }
        let edge = CharacterSet.punctuationCharacters.union(.whitespaces)
        return q.split(separator: " ").map { $0.trimmingCharacters(in: edge) }.filter { !$0.isEmpty }
    }

    /// Where a word starts in a text, only where no letter comes right before it.
    static func wordStart(of word: String, in text: String, from start: String.Index? = nil) -> Range<String.Index>? {
        var at = start ?? text.startIndex
        while let r = text.range(of: word, options: .caseInsensitive, range: at..<text.endIndex) {
            if r.lowerBound == text.startIndex || !text[text.index(before: r.lowerBound)].isLetter { return r }
            at = text.index(after: r.lowerBound)
        }
        return nil
    }

    /// Cross references from OpenBible.info (CC BY), top 8 per verse by votes. Loaded on first use.
    private lazy var xrefs: [String: [String]] = Bundle.main.url(forResource: "xrefs", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) } ?? [:]

    /// Sources outside the Bible that bear on a verse: Roman and Jewish writers, inscriptions, manuscripts.
    struct Witness: Decodable, Hashable { let source, date, kind, note: String; let refs: [String] }
    private lazy var witnessList: [Witness] = Bundle.main.url(forResource: "witnesses", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([Witness].self, from: $0) } ?? []
    func witnesses(_ r: VerseRef) -> [Witness] { witnessList.filter { $0.refs.contains(r.key) } }

    func crossRefs(_ r: VerseRef) -> [VerseRef] {
        (xrefs[r.key] ?? []).compactMap(Marks.ref).filter { verses($0.place).indices.contains($0.verse - 1) }
    }
}
