import XCTest
import SwiftUI
import ImageIO
import AVFoundation
@testable import Bible

final class BibleTests: XCTestCase {
    let bible = Bible.shared

    func testEveryVersionCarriesTheWholeCanon() {
        for v in Version.allCases {
            let first = bible.verses(Place(book: 0, chapter: 1), v), goliath = bible.verses(.goliath, v)
            XCTAssertFalse(first.first?.isEmpty ?? true, "\(v.rawValue) Genesis 1")
            XCTAssertEqual(goliath.count, 58, "\(v.rawValue) 1 Samuel 17")
            XCTAssertFalse(bible.verses(Place(book: 65, chapter: 22), v).isEmpty, "\(v.rawValue) Revelation 22")
        }
    }

    func testVersesAreColouredLinks() {
        let r = VerseRef(place: .home, verse: 12)
        XCTAssertFalse(bible.crossRefs(r).isEmpty, "1 Timothy 2:12 links somewhere")
        let t = try! XCTUnwrap(bible.reach(r))
        XCTAssertTrue((0...1).contains(t))
        XCTAssertEqual(bible.reach(r, to: VerseRef(place: .home, verse: 1)), 0, "same chapter is the nearest colour")
    }

    func testWitnessesLinkToRealVerses() {
        XCTAssertEqual(bible.witnesses(VerseRef(place: Place(book: 41, chapter: 3), verse: 1)).count, 2, "Luke 3:1: Tacitus, Pilate Stone")
    }

    func testNoMarginNotesInTheKingJames() {
        for (b, book) in bible.books.enumerated() {
            for (c, chapter) in book.chapters.enumerated() {
                for (v, text) in chapter.enumerated() where text.contains("\u{2026}") || text.contains("Heb.") || text.contains(".,") || text.firstMatch(of: #/\. [a-z]/#) != nil {
                    XCTFail("\(bible.title(Place(book: b, chapter: c + 1))):\(v + 1) \(text.suffix(60))")
                }
            }
        }
    }

    func testTypedReferences() {
        func at(_ q: String) -> String? { bible.typed(q).map { bible.title($0.place) + ($0.verse.map { ":\($0)" } ?? "") } }
        XCTAssertEqual(at("John 3:16"), "John 3:16")
        XCTAssertEqual(at("1 cor 13"), "1 Corinthians 13")
        XCTAssertEqual(at("psalm 23:1-3"), "Psalms 23:1")
        XCTAssertEqual(at(" Gen. 1 "), "Genesis 1")
        for q in ["", "smooth stones", "john", "John 99", "John 3:999", "forty 2", "John 99999999999999999999"] { XCTAssertNil(at(q), q) }
    }

    func testHomeIsFirstTimothy2() {
        XCTAssertEqual(bible.title(.home), "1 Timothy 2")
        XCTAssertEqual(bible.ref("1 Timothy 2:12")?.place, .home)
        XCTAssertTrue(bible.verses(.goliath)[48].contains("smote the Philistine in his forehead"))
    }

    func testCrossRefs() {
        let refs = bible.crossRefs(VerseRef(place: Place(book: 0, chapter: 1), verse: 1))
        XCTAssertEqual(refs.first, VerseRef(place: Place(book: 42, chapter: 1), verse: 1), "Genesis 1:1 leads to John 1:1")
        XCTAssertLessThanOrEqual(refs.count, 8)
    }

    func testDailyVersePlan() {
        let morning = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 2, hour: 7))!
        let plan = DailyVerse.plan(from: morning, minute: 8 * 60)
        XCTAssertEqual(plan.count, DailyVerse.days, "8:00 is still ahead at 7:00, so today counts")
        XCTAssertEqual(Calendar.current.component(.hour, from: plan[0].date), 8)
        XCTAssertEqual(plan[0].cite + " KJV", "\(TodayView.ofTheDay(morning)) KJV")
        XCTAssertEqual(DailyVerse.plan(from: morning, minute: 6 * 60).count, DailyVerse.days - 1, "6:00 has passed, today is skipped")
    }

    func testPlansCoverEveryChapterOnce() {
        for plan in Plan.all {
            let days = (0..<plan.days).flatMap { plan.day($0) }
            XCTAssertEqual(days, plan.chapters(), plan.name)
            XCTAssertFalse(plan.day(0).isEmpty, plan.name)
        }
        XCTAssertEqual(Plan.find("year")?.chapters().count, 1189)
    }

    func testWholeCanon() {
        XCTAssertEqual(bible.books.count, 66)
        XCTAssertEqual(bible.books.reduce(0) { $0 + $1.chapters.count }, 1189)
    }

    func testChapterStepsCrossBooks() {
        XCTAssertEqual(bible.next(Place(book: 0, chapter: 50)), Place(book: 1, chapter: 1))
        XCTAssertEqual(bible.previous(Place(book: 1, chapter: 1)), Place(book: 0, chapter: 50))
        XCTAssertNil(bible.previous(Place(book: 0, chapter: 1)))
        XCTAssertNil(bible.next(Place(book: 65, chapter: 22)))
    }
}

final class MarksTests: XCTestCase {
    func testHighlightAndBookmarkPersist() {
        let d = UserDefaults(suiteName: "marks-test")!
        d.removePersistentDomain(forName: "marks-test")
        let r = VerseRef(place: .goliath, verse: 49)
        let m = Marks(defaults: d)
        m.setHighlight(r, 2); m.toggleBookmark(r)
        let again = Marks(defaults: d)
        XCTAssertEqual(again.highlight(r), 2)
        XCTAssertTrue(again.isBookmarked(r))
        again.setHighlight(r, nil); again.toggleBookmark(r)
        XCTAssertNil(Marks(defaults: d).highlight(r))
        XCTAssertFalse(Marks(defaults: d).isBookmarked(r))
    }
}

final class SearchTests: XCTestCase {
    func testFindsGoliathsForehead() {
        let hits = Bible.shared.search("stone forehead")
        XCTAssertTrue(hits.contains { $0.ref == VerseRef(place: .goliath, verse: 49) })
        XCTAssertTrue(Bible.shared.search("   ").isEmpty)
        XCTAssertEqual(Bible.shared.search("the", limit: 10).count, 10)
    }

    func testSearchMatchesWordsFromTheirStart() {
        let ark = Bible.shared.search("ark")
        XCTAssertTrue(ark.contains { $0.text.contains("ark of") })
        XCTAssertFalse(ark.contains { $0.ref == VerseRef(place: Place(book: 0, chapter: 1), verse: 2) }, "darkness is not ark")
        XCTAssertEqual(Bible.terms("Jesus, wept."), ["jesus", "wept"])
        XCTAssertEqual(Bible.terms("\u{201C}smooth stones\u{201D}"), ["smooth stones"])
        XCTAssertNil(Bible.wordStart(of: "ark", in: "dark mark"))
    }

    func testLinkColoursReadOnADarkPage() {
        for set in LinkColours.allCases {
            for c in set.stops(dark: true, near: 0x000000, far: 0x1745a8) { XCTAssertGreaterThanOrEqual(LinkColours.contrast(c, 0x0f1012), 4.5, "\(set)") }
        }
        XCTAssertEqual(LinkColours.own.stops(dark: false, near: 1, far: 2), [1, 2])
    }
}

final class TodayTests: XCTestCase {
    func testEveryVerseOfTheDayResolves() {
        for s in TodayView.verses { XCTAssertNotNil(Bible.shared.ref(s), s) }
        XCTAssertNil(Bible.shared.ref("1 Samuel 17:99"))
        XCTAssertNil(Bible.shared.ref("Hezekiah 1:1"))
    }
}

final class NotesTests: XCTestCase {
    func testNotesPersistAndBlankDeletes() {
        let d = UserDefaults(suiteName: "notes-test")!
        d.removePersistentDomain(forName: "notes-test")
        let r = VerseRef(place: .goliath, verse: 45)
        Marks(defaults: d).setNote(r, "  In the name of the LORD  ")
        XCTAssertEqual(Marks(defaults: d).note(r), "In the name of the LORD")
        Marks(defaults: d).setNote(r, "   ")
        XCTAssertNil(Marks(defaults: d).note(r))
        XCTAssertEqual(Marks.ref(r.key), r)
    }
}

/// An Intel Mac in a virtual machine, like GitHub's, has no graphics chip, and drawing these pictures there crashes the app.
private func skipWithoutGraphics() throws {
    #if arch(x86_64) && os(macOS)
    var virtual: Int32 = 0, size = MemoryLayout<Int32>.size
    sysctlbyname("kern.hv_vmm_present", &virtual, &size, nil, 0)
    try XCTSkipIf(virtual == 1, "No graphics chip in this virtual Mac")
    #endif
}

final class VerseCardTests: XCTestCase {
    @MainActor func testCardRendersSquare() throws {
        try skipWithoutGraphics()
        let r = ImageRenderer(content: VerseCard(text: Bible.shared.verses(.goliath)[44], cite: "1 Samuel 17:45 KJV"))
        let cg = try XCTUnwrap(r.cgImage)
        XCTAssertEqual(cg.width, 1080); XCTAssertEqual(cg.height, 1080)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("verse-card.png")
        let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, cg, nil); CGImageDestinationFinalize(dest)
        print("CARD", url.path)
    }
}

final class ScopeTests: XCTestCase {
    func testScopeAndPhrase() {
        let b = Bible.shared
        XCTAssertTrue(b.search("Goliath", scope: .new).isEmpty)
        XCTAssertFalse(b.search("Goliath", scope: .old).isEmpty)
        let phrase = b.search("\u{201C}five smooth stones\u{201D}")
        XCTAssertEqual(phrase.count, 1)
        XCTAssertEqual(phrase.first?.ref, VerseRef(place: .goliath, verse: 40))
        XCTAssertGreaterThan(b.search("smooth stones").count, b.search("\"five smooth stones\"").count - 1)
    }

    func testArcMapCoversTheCanon() {
        let map = ArcMap.shared
        XCTAssertEqual(map.count, 1189, "one bar per chapter, Genesis 1 to Revelation 22")
        XCTAssertEqual(map.arcs.count, 7000)
        for p in [Place(book: 0, chapter: 1), .home, Place(book: 65, chapter: 22)] { XCTAssertEqual(map.place(map.index(p)), p) }
        XCTAssertFalse(map.links(map.index(.goliath)).isEmpty, "1 Samuel 17 reaches other chapters")
        XCTAssertTrue(map.arcs.allSatisfy { $0.a < $0.b && $0.b < map.count })
    }

    func testEveryPlateHasItsImageAndVerse() {
        XCTAssertEqual(Plate.at(.goliath).first?.title, "David Slays Goliath", "David and Goliath opens on its engraving")
        XCTAssertGreaterThan(Plate.all.count, 150)
        XCTAssertEqual(Set(Plate.all.map(\.id)).count, Plate.all.count)
        var pictures = Set<Data>()
        for plate in Plate.all {
            let verses = Bible.shared.verses(plate.place)
            XCTAssertTrue(verses.indices.contains(plate.verse - 1) && !verses[plate.verse - 1].isEmpty, plate.cite)
            XCTAssertNotNil(plate.image(64), plate.id)
            if let url = Bundle.main.url(forResource: "plate-\(plate.id)", withExtension: "png"), let d = try? Data(contentsOf: url) { pictures.insert(d) }
        }
        XCTAssertEqual(pictures.count, Plate.all.count, "no two plates share a picture")
    }

    func testRetoldChaptersShowTheSameEngraving() {
        XCTAssertEqual(Plate.at(Place(book: 12, chapter: 10)).map(\.id), ["076", "077"], "1 Chronicles 10 retells the death of Saul")
        let own = Set(Plate.all.map(\.place))
        for (id, places) in Plate.retold {
            XCTAssertTrue(Plate.all.contains { $0.id == id }, id)
            for at in places {
                let place = Place(book: at[0], chapter: at[1])
                XCTAssertFalse(own.contains(place), "\(id): \(at) has its own plate")
                XCTAssertTrue(Bible.shared.verses(place).indices.contains(at[2] - 1), "\(id): \(at)")
                XCTAssertTrue(Plate.at(place).contains { $0.id == id && $0.verse == at[2] }, "\(id): \(at)")
            }
        }
    }

    func testEngravingsShowInEveryColour() {
        for set in PlateColours.allCases {
            for dark in [false, true] {
                let inks = set.inks(dark: dark)
                XCTAssertGreaterThanOrEqual(LinkColours.contrast(inks.art, inks.band), 3, "\(set), dark \(dark)")
            }
        }
    }
}

final class LanguageTests: XCTestCase {
    func testInterfaceSpeaksEnglishAndSpanish() throws {
        XCTAssertTrue(Set(Bundle.main.localizations).isSuperset(of: ["en", "es"]))
        let es = try XCTUnwrap(Bundle.main.path(forResource: "es", ofType: "lproj").flatMap(Bundle.init(path:)))
        XCTAssertEqual(es.localizedString(forKey: "Today", value: nil, table: nil), "Hoy")
        for scope in Bible.Scope.allCases { XCTAssertNotEqual(es.localizedString(forKey: scope.rawValue, value: nil, table: nil), scope.rawValue) }
    }
}

final class LinkedVerseRenderTests: XCTestCase {
    /// Renders 1 Timothy 2 as the reader draws it, light and dark, so the link colours can be checked by eye.
    @MainActor func testLinkedChapterRenders() throws {
        try skipWithoutGraphics()
        let bible = Bible.shared, marks = Marks(defaults: UserDefaults(suiteName: "render-test")!)
        for dark in [false, true] {
            let page = VStack(alignment: .leading, spacing: 12) {
                Text("1 Timothy 2").font(.system(size: 34, weight: .bold))
                ForEach(Array(bible.verses(.home).prefix(15).enumerated()), id: \.offset) { i, v in
                    let ref = VerseRef(place: .home, verse: i + 1)
                    VerseRow(number: i + 1, text: v, size: 19, marks: marks, ref: ref, cite: "",
                             link: bible.reach(ref).map { Theme.arc($0, dark: dark) })
                }
            }
            .padding(32).frame(width: 720).background(dark ? Color.black : Color.white)
            .environment(\.colorScheme, dark ? .dark : .light)
            let r = ImageRenderer(content: page); r.scale = 2
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("linked-\(dark ? "dark" : "light").png")
            #if os(macOS)
            let img = try XCTUnwrap(r.nsImage), rep = NSBitmapImageRep(data: try XCTUnwrap(img.tiffRepresentation))!
            try rep.representation(using: .png, properties: [:])!.write(to: url)
            #else
            try XCTUnwrap(r.uiImage?.pngData()).write(to: url)
            #endif
            print("RENDERED \(url.path)")
        }
    }
}

final class OnboardingRenderTests: XCTestCase {
    /// Welcome and What's New both lay out; with QA_RENDER set, prints each as base64 PNG for a look.
    @MainActor func testWelcomeScreensRender() throws {
        try skipWithoutGraphics()
        for new in [false, true] {
            let screen: AnyView = new ? AnyView(WhatsNew(version: "2.3.0") {}.background(Color.gray.opacity(0.3))) : AnyView(Walkthrough {}.padding(32).background(Color.white))
            let r = ImageRenderer(content: screen.frame(width: 520, height: new ? 520 : 340)); r.scale = 1
            #if os(macOS)
            let img = try XCTUnwrap(r.nsImage), png = NSBitmapImageRep(data: try XCTUnwrap(img.tiffRepresentation))!.representation(using: .png, properties: [:])!
            #else
            let png = try XCTUnwrap(r.uiImage?.pngData())
            #endif
            XCTAssertGreaterThan(png.count, 1000)
            if ProcessInfo.processInfo.environment["QA_RENDER"] != nil { print("PNG\(new ? "new" : "welcome") \(png.base64EncodedString())") }
        }
    }
}

final class StoryTests: XCTestCase {
    /// The story may dramatize, but what it calls scripture has to be the King James, word for word.
    func testStoryQuotesTheKingJamesWordForWord() throws {
        let story = try XCTUnwrap(Story.aroundTheFire)
        let audio = try XCTUnwrap(Bundle.main.url(forResource: "around-the-fire", withExtension: "m4a"))
        XCTAssertEqual(try AVAudioPlayer(contentsOf: audio).duration, story.duration, accuracy: 1)
        XCTAssertEqual(story.cues.map(\.start), story.cues.map(\.start).sorted())
        var quoted: [String: [String]] = [:]
        for cue in story.cues {
            XCTAssertTrue(Fireside.scenes.contains(cue.scene), cue.scene)
            if let ref = cue.ref { quoted[ref, default: []].append(cue.text) }
        }
        XCTAssertFalse(quoted.isEmpty)
        for (ref, pieces) in quoted {
            let parts = ref.split(separator: "-")
            let first = try XCTUnwrap(Bible.shared.ref(String(parts[0])), ref)
            let last = parts.count > 1 ? try XCTUnwrap(Int(parts[1])) : first.verse
            let text = Bible.shared.verses(first.place)[(first.verse - 1)..<last].joined(separator: " ")
            XCTAssertEqual(pieces.joined(separator: " "), text, ref)
        }
    }

    @MainActor func testEverySceneDraws() throws {
        try skipWithoutGraphics()
        let story = try XCTUnwrap(Story.aroundTheFire)
        XCTAssertFalse(story.mouth.isEmpty)
        XCTAssertEqual(story.mouth.map { $0[0] }, story.mouth.map { $0[0] }.sorted())
        for cue in story.cues {
            let renderer = ImageRenderer(content: Fireside(story: story, time: cue.start + 1, captions: true).frame(width: 320, height: 180))
            XCTAssertNotNil(renderer.cgImage, cue.scene)
        }
    }
}

/// The money rules: who keeps everything, and what is open without paying.
final class ProTests: XCTestCase {
    @MainActor func testEarlierOwnersKeepEverythingAndThreeBiblesAreFree() {
        XCTAssertTrue(ProPlan.app.hadItBefore("202612300208"), "an earlier iPhone build")
        XCTAssertTrue(ProPlan.app.hadItBefore("1.3.0"), "an earlier Mac version")
        XCTAssertFalse(ProPlan.app.hadItBefore(ProPlan.app.firstBuild))
        XCTAssertFalse(ProPlan.app.hadItBefore("2.7.0"))
        XCTAssertEqual(Version.reading("Geneva", pro: false), .kjv)
        XCTAssertEqual(Version.reading("Geneva", pro: true), .geneva)
        XCTAssertEqual(Version.reading("BSB", pro: false), .bsb)
    }
}

final class MapFilterTests: XCTestCase {
    func testEachFilterKeepsOnlyItsArcs() {
        let map = ArcMap.shared, john = map.book(around: map.index(Place(book: 42, chapter: 3)))
        XCTAssertEqual(john.count, 21)
        XCTAssertEqual(map.newTestament, 929)
        XCTAssertTrue(map.arcs.filter { map.shows($0, .old, book: john) }.allSatisfy { $0.b < 929 })
        XCTAssertTrue(map.arcs.filter { map.shows($0, .new, book: john) }.allSatisfy { $0.a >= 929 })
        XCTAssertTrue(map.arcs.filter { map.shows($0, .book, book: john) }.allSatisfy { john.contains($0.a) || john.contains($0.b) })
        let strongest = map.arcs.filter { map.shows($0, .strongest, book: john) }.count
        XCTAssertTrue((700..<1200).contains(strongest), "\(strongest)")   // ties at the cut come along
    }
}
