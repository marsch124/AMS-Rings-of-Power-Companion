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
