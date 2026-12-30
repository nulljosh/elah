import SwiftUI

/// Which arcs the Map draws.
enum MapFilter: String, CaseIterable, Identifiable {
    case all, old, new, book, strongest
    var id: String { rawValue }
    var title: LocalizedStringKey {
        switch self {
        case .all: "All links"
        case .old: "Old Testament"
        case .new: "New Testament"
        case .book: "This book"
        case .strongest: "Strongest"
        }
    }
}

extension ArcMap {
    /// The chapters of the book that chapter i is in.
    func book(around i: Int) -> Range<Int> {
        let b = max(0, (starts.lastIndex { $0 <= i }) ?? 0)
        return starts[b]..<(b + 1 < starts.count ? starts[b + 1] : count)
    }

    /// Matthew 1, where the New Testament starts.
    var newTestament: Int { starts.indices.contains(39) ? starts[39] : count }
    private static let strongWeight = ArcMap.shared.arcs.map(\.weight).sorted(by: >).dropFirst(699).first ?? 0
    /// The weight an arc needs to be among the 700 strongest.
    var strong: Int { Self.strongWeight }

    func shows(_ a: Arc, _ filter: MapFilter, book: Range<Int>) -> Bool {
        switch filter {
        case .all: true
        case .old: a.b < newTestament
        case .new: a.a >= newTestament
        case .book: book.contains(a.a) || book.contains(a.b)
        case .strongest: a.weight >= strong
        }
    }
}
