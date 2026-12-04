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
    func testEveryPlaceHasAPinOnTheMap() {
        let lib = Library.load(directory: dir)
        XCTAssertGreaterThanOrEqual(lib.places.count, 45)
        XCTAssertEqual(Set(lib.places.map(\.id)).count, lib.places.count)
        for p in lib.places { XCTAssertTrue((0...1000).contains(p.x) && (0...700).contains(p.y), "\(p.id) is off the map") }
    }
    func testSearchFindsByOtherNameAndIgnoresAccents() {
        let lib = Library.load(directory: dir)
        XCTAssertFalse(Search.run("khazad-dum", in: lib).isEmpty)
        XCTAssertFalse(Search.run("galadriel", in: lib).isEmpty)
    }
}

final class V07Tests: XCTestCase {
    var dir: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data") }
    func testJourneysAreRealAndCutAtTheStop() {
        let lib = Library.load(directory: dir)
        XCTAssertGreaterThan(lib.journeys.count, 5)
        XCTAssertEqual(lib.missingIDs(), [])
        let all = lib.journey(of: "galadriel", upTo: nil), cut = lib.journey(of: "galadriel", upTo: 1)
        XCTAssertLessThan(cut.count, all.count)
        XCTAssertTrue(cut.allSatisfy { s in (lib.episodes.firstIndex { $0.id == s.episode } ?? 99) <= 1 })
    }
    func testNextToWatchRule() {
        let lib = Library.load(directory: dir), eps = lib.episodes
        XCTAssertEqual(NextToWatch.pick(episodes: eps, bookmark: nil) { _ in true }?.episodeID, eps[0].id)
        XCTAssertEqual(NextToWatch.pick(episodes: eps, bookmark: Bookmark(episodeID: eps[2].id, seconds: 600, device: "x")) { _ in true }, NextToWatch(episodeID: eps[2].id, seconds: 600, started: true))
        XCTAssertEqual(NextToWatch.pick(episodes: eps, bookmark: Bookmark(episodeID: eps[2].id, seconds: 0, device: "x")) { _ in true }?.episodeID, eps[3].id)
        XCTAssertEqual(NextToWatch.pick(episodes: eps, bookmark: Bookmark(episodeID: eps[2].id, seconds: 0, device: "x")) { _ in false }?.episodeID, eps[2].id)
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

final class V08Tests: XCTestCase {
    var dir: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data") }
    func testStorySoFarUsesOnlyEpisodesBeforeTheNextOne() {
        let lib = Library.load(directory: dir)
        XCTAssertEqual(lib.storySoFar(before: 0), [])
        let r = lib.storySoFar(before: 3)
        XCTAssertEqual(r.map(\.id), lib.episodes.prefix(3).map(\.id))
        XCTAssertTrue(lib.episodes[0].summary.hasPrefix(String(r[0].sentence.dropLast())))
        XCTAssertFalse(r.contains { $0.id == lib.episodes[3].id })
    }
    func testHousePlacesRespectWhatHeHasReached() {
        let lib = Library.load(directory: dir)
        let f = lib.families[0], people = Set(f.gens.flatMap { $0 })
        let all = lib.housePlaces(f, knownPeople: people, reachedPlaces: Set(lib.places.map(\.id)), seenUpTo: 99)
        XCTAssertFalse(all.isEmpty)
        XCTAssertEqual(lib.housePlaces(f, knownPeople: people, reachedPlaces: [], seenUpTo: 99), [])
        let one = Set([all.first!])
        XCTAssertEqual(lib.housePlaces(f, knownPeople: people, reachedPlaces: one, seenUpTo: 99), one)
        XCTAssertEqual(lib.housePlaces(f, knownPeople: [], reachedPlaces: Set(lib.places.map(\.id)), seenUpTo: 99), [])
        XCTAssertEqual(lib.housePlaces(f, knownPeople: people, reachedPlaces: Set(lib.places.map(\.id)), seenUpTo: -1), [])
        XCTAssertEqual(Library.firstSentence("Mt. Doom erupts. Then more."), "Mt. Doom erupts.")
    }
    func testOnScreenIsMostSeenFirst() {
        let lib = Library.load(directory: dir)
        let r = lib.onScreen(at: 3)
        XCTAssertFalse(r.isEmpty)
        XCTAssertEqual(r.map(\.seen), r.map(\.seen).sorted(by: >))
        XCTAssertTrue(r.allSatisfy { lib.episodes[3].characters.contains($0.character.id) })
    }
}

final class V09Tests: XCTestCase {
    var dir: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Data") }
    func testNewDataHasNoBrokenLinks() {
        let lib = Library.load(directory: dir)
        XCTAssertGreaterThan(lib.rings.count, 5); XCTAssertGreaterThan(lib.pairs.count, 20); XCTAssertGreaterThan(lib.deaths.count, 3); XCTAssertGreaterThan(lib.similar.count, 5)
        XCTAssertEqual(lib.missingIDs(), [])
    }
    func testFallenAndRingsAndPairsStopAtTheMark() {
        let lib = Library.load(directory: dir)
        XCTAssertEqual(lib.fallen(now: -1), [])
        XCTAssertTrue(lib.fallen(now: 99).count == lib.deaths.count)
        XCTAssertLessThan(lib.fallen(now: 1).count, lib.fallen(now: 99).count)
        XCTAssertEqual(lib.visibleRings(now: -1).count, 0)
        XCTAssertGreaterThan(lib.visibleRings(now: 99).count, lib.visibleRings(now: 0).count)
        XCTAssertLessThanOrEqual(lib.visiblePairs(now: 0, met: { _ in true }).count, lib.visiblePairs(now: 99, met: { _ in true }).count)
        XCTAssertEqual(lib.visiblePairs(now: 99, met: { _ in false }), [])
        let r = lib.visibleRings(now: 99)[0]
        XCTAssertNil(lib.ringState(r, now: -1))
    }
    func testNamesToLearnAreOnlyMetPeopleNewestFirst() {
        let lib = Library.load(directory: dir)
        let n = lib.namesToLearn(now: 2)
        XCTAssertLessThanOrEqual(n.count, 5)
        XCTAssertTrue(n.allSatisfy { c in (lib.episodes.firstIndex { $0.id == c.firstSeen } ?? 99) <= 2 })
        XCTAssertEqual(lib.namesToLearn(now: -1), [])
        XCTAssertNil(lib.lastTimeOn(before: 0)); XCTAssertEqual(lib.lastTimeOn(before: 3)?.episode.id, lib.episodes[2].id)
    }
    func testTravelIsRoughAndNeverZeroDays() {
        let lib = Library.load(directory: dir)
        let a = lib.places[0], b = lib.places.last!
        let d = Travel.days(a, b)
        XCTAssertGreaterThanOrEqual(d.foot, 1); XCTAssertGreaterThanOrEqual(d.foot, d.ship)
        XCTAssertEqual(Travel.days(a, a).foot, 1)
    }
    func testRetryBackoffAndNotesExport() {
        let s = NoteStore(backing: MemoryBacking())
        let q = Question(id: "q1", topic: .people, format: "x", prompt: "Who?", clue: "", options: ["a", "b"], answer: 0, explanation: "")
        s.record(q, correct: false); XCTAssertEqual(s.retries().first?.misses, 1)
        s.record(q, correct: false); XCTAssertEqual(s.retries().first?.misses, 2); XCTAssertEqual(Retry.days(afterMisses: 1), 3); XCTAssertEqual(Retry.days(afterMisses: 2), 7)
        s.record(q, correct: true); XCTAssertTrue(s.retries().isEmpty)
        let t = Theory(text: "Halbrand is Sauron", episodeID: "s1e03", verdict: 2); s.save(t); XCTAssertEqual(s.theories().first?.verdict, 2)
        let lib = Library.load(directory: dir)
        let out = NotesExport.text(notes: [Note(episodeID: lib.episodes[0].id, seconds: 90, text: "hello")], episodes: lib.episodes)
        XCTAssertTrue(out.contains("1:30") && out.contains("hello"))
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
