import XCTest
@testable import RopCore

final class CoreTests: XCTestCase {
    var dir: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data") }
    func testDataHasNoBrokenLinks() {
        let lib = Library.load(directory: dir)
        XCTAssertGreaterThan(lib.episodes.count, 15)
        XCTAssertGreaterThan(lib.characters.count, 50)
        XCTAssertEqual(lib.missingIDs(), [])
    }
    func testSearchFindsByOtherNameAndIgnoresAccents() {
        let lib = Library.load(directory: dir)
        XCTAssertFalse(Search.run("khazad-dum", in: lib).isEmpty)
        XCTAssertFalse(Search.run("galadriel", in: lib).isEmpty)
    }
}

final class NotesTests: XCTestCase {
    func testClockParsesAndNotesAndBookmarkRoundTrip() {
        XCTAssertEqual(Clock.parse("24:10"), 1450); XCTAssertEqual(Clock.parse("24"), 1440); XCTAssertEqual(Clock.parse("1:02:03"), 3723); XCTAssertNil(Clock.parse("ab"))
        XCTAssertEqual(Clock.format(1450), "24:10")
        let s = NoteStore(backing: MemoryBacking())
        let n = Note(episodeID: "s1e01", seconds: 90, text: "Who is she?")
        s.save(n); XCTAssertEqual(s.notes().count, 1); s.remove(n); XCTAssertEqual(s.notes().count, 0)
        s.saveBookmark(Bookmark(episodeID: "s2e03", seconds: 1450, device: "iPad")); XCTAssertEqual(s.bookmark()?.seconds, 1450)
    }
}

final class SpoilerTests: XCTestCase {
    func testLimit() throws {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data")
        let eps = Library.load(directory: dir).episodes
        XCTAssertNil(SpoilerSetting().limit(episodes: eps, bookmark: nil))
        XCTAssertEqual(SpoilerSetting(enabled: true, upTo: "s1e03").limit(episodes: eps, bookmark: nil), 2)
        XCTAssertEqual(SpoilerSetting(enabled: true).limit(episodes: eps, bookmark: Bookmark(episodeID: "s1e05", seconds: 1, device: "x")), 4)
        XCTAssertEqual(SpoilerSetting(enabled: true).limit(episodes: eps, bookmark: nil), 0)
    }
}

final class QuizTests: XCTestCase {
    func testQuestionsAreValidAndDoNotLeakOrSpoil() {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data")
        let lib = Library.load(directory: dir)
        for limit in [0, 3, 8, 23] {
            let qs = QuizMaker(lib: lib, limit: limit).make(topics: Set(QuizTopic.allCases), count: 40, seed: 7)
            XCTAssertGreaterThan(qs.count, 5, "limit \(limit)")
            let seenChars = Set(lib.characters.filter { c in lib.episodes.prefix(limit + 1).contains { $0.id == c.firstSeen } }.map(\.name))
            for q in qs {
                XCTAssertTrue(q.options.indices.contains(q.answer)); XCTAssertEqual(Set(q.options).count, q.options.count, q.prompt)
                if q.format == "Who is it?" { XCTAssertTrue(q.options.allSatisfy { seenChars.contains($0) }, "\(q.prompt) \(q.options)") }
            }
        }
    }
}

final class NameLinkTests: XCTestCase {
    func testNamesInTextBecomeLinks() {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data")
        let names = NameIndex(Library.load(directory: dir))
        func ids(_ s: String, allow: (NameIndex.Kind, String) -> Bool = { _, _ in true }) -> [String] { names.matches(in: s, allow: allow).map(\.id) }
        let s = "Finrod dies hunting Sauron; Galadriel takes up the search"
        XCTAssertEqual(ids(s), ["finrod", "sauron", "galadriel"])
        XCTAssertEqual(names.matches(in: s).map { String(s[$0.range]) }, ["Finrod", "Sauron", "Galadriel"])
        XCTAssertEqual(ids("Nori finds the man in the crater (the Stranger)"), ["nori", "the-stranger"])
        XCTAssertEqual(ids("Theo finds a broken sword marked with Sauron's sign"), ["theo", "sauron"])
        XCTAssertEqual(ids("Durin IV and his father King Durin argue; Durin leaves"), ["durin-iv", "durin-iii"])   // bare "Durin" is two people: plain
        XCTAssertEqual(ids("Elendil sails from Numenor to the Southlands"), ["elendil", "numenor", "southlands"])   // accents ignored
        XCTAssertEqual(ids("Nobody knows. Theodore is not Theo."), ["theo"])   // whole words only, ordinary words stay plain
        XCTAssertEqual(ids("Galadriel meets Sauron", allow: { $1 != "sauron" }), ["galadriel"])   // hidden by the spoiler setting
    }
}
