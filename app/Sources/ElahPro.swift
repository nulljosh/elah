import SwiftUI

/// What Elah Pro is. The shared code is AppPro.swift; only the words and the rules live here.
extension ProPlan {
    static let app = ProPlan(
        name: "Elah Pro",
        base: "com.nulljosh.bible.pro",
        firstVersion: "2.7.0",
        firstBuild: "202612300258",
        symbol: "rainbow",
        points: [("Cross references on every verse, with their arcs and witnesses", "link"),
                 ("The Map of the whole Bible", "rainbow"),
                 ("Stories told around the fire", "flame"),
                 ("All nine Bibles", "books.vertical")],
        alwaysFree: "Three Bibles, search, highlights, notes and reading plans are always free.",
        privacy: URL(string: "https://elah.jaybulb.com/privacy")!)
}

extension Version {
    var isFree: Bool { [.kjv, .bsb, .asv].contains(self) }

    /// The version the reader shows: the chosen one, or the King James when the choice needs Pro.
    static func reading(_ chosen: String, pro: Bool) -> Version {
        let v = Version(rawValue: chosen) ?? .kjv
        return pro || v.isFree ? v : .kjv
    }
}

/// Every version, the Pro ones locked until there is Pro: picking a locked one asks for the plans.
struct VersionPicker: View {
    let locked: () -> Void
    @AppStorage("version") private var version = Version.kjv.rawValue
    @ObservedObject private var pro = ProStore.shared

    var body: some View {
        Picker("Version", selection: Binding(
            get: { Version.reading(version, pro: pro.isPro).rawValue },
            set: { if pro.isPro || Version(rawValue: $0)?.isFree == true { version = $0 } else { locked() } })) {
            ForEach(Version.allCases) { v in
                if pro.isPro || v.isFree { Text(v.title).tag(v.rawValue) } else { Label(v.title, systemImage: "lock.fill").tag(v.rawValue) }
            }
        }
    }
}
