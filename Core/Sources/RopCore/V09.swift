import Foundation

// MARK: - Data for 0.9 (all lenient: a missing key never crashes)

public struct RingStep: Codable, Hashable, Sendable {
    public var episode: String, holder: String, place: String, note: String
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        episode = (try? c.decode(String.self, forKey: .episode)) ?? ""; holder = (try? c.decode(String.self, forKey: .holder)) ?? ""
        place = (try? c.decode(String.self, forKey: .place)) ?? ""; note = (try? c.decode(String.self, forKey: .note)) ?? ""
    }
    enum K: String, CodingKey { case episode, holder, place, note }
}
/// A ring or sword and where it is, episode by episode (Data/rings.json).
public struct Ring: Codable, Identifiable, Hashable, Sendable {
    public var id: String, name: String, kind: String, blurb: String, unlockAt: String
    public var steps: [RingStep]
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString; name = (try? c.decode(String.self, forKey: .name)) ?? id
        kind = (try? c.decode(String.self, forKey: .kind)) ?? "Other"; blurb = (try? c.decode(String.self, forKey: .blurb)) ?? ""
        unlockAt = (try? c.decode(String.self, forKey: .unlockAt)) ?? ""; steps = (try? c.decode([RingStep].self, forKey: .steps)) ?? []
    }
    enum K: String, CodingKey { case id, name, kind, blurb, unlockAt, steps }
}
public struct Pair: Codable, Identifiable, Hashable, Sendable {
    public var a: String, b: String, kind: String, how: String, unlockAt: String
    public var id: String { a + "+" + b }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        a = (try? c.decode(String.self, forKey: .a)) ?? ""; b = (try? c.decode(String.self, forKey: .b)) ?? ""
        kind = (try? c.decode(String.self, forKey: .kind)) ?? "friends"; how = (try? c.decode(String.self, forKey: .how)) ?? ""
        unlockAt = (try? c.decode(String.self, forKey: .unlockAt)) ?? ""
    }
    enum K: String, CodingKey { case a, b, kind, how, unlockAt }
}
public struct Death: Codable, Identifiable, Hashable, Sendable {
    public var character: String, episode: String, how: String
    public var id: String { character }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        character = (try? c.decode(String.self, forKey: .character)) ?? ""; episode = (try? c.decode(String.self, forKey: .episode)) ?? ""; how = (try? c.decode(String.self, forKey: .how)) ?? ""
    }
    enum K: String, CodingKey { case character, episode, how }
}
public struct SimilarGroup: Codable, Hashable, Sendable {
    public var ids: [String], note: String, unlockAt: String
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        ids = (try? c.decode([String].self, forKey: .ids)) ?? []; note = (try? c.decode(String.self, forKey: .note)) ?? ""; unlockAt = (try? c.decode(String.self, forKey: .unlockAt)) ?? ""
    }
    enum K: String, CodingKey { case ids, note, unlockAt }
}

// MARK: - Rules

public enum Travel {
    /// The drawn map is 1000 units wide; one unit is taken as 1.6 miles (a rough, drawn-map guess, not a canon distance).
    public static let milesPerUnit = 1.6
    public static func miles(_ a: Place, _ b: Place) -> Int {
        let dx = a.x - b.x, dy = a.y - b.y
        return Int(((dx * dx + dy * dy).squareRoot() * milesPerUnit / 10).rounded()) * 10
    }
    /// About this many days on foot (20 miles a day) and by ship (90 miles a day); at least 1.
    public static func days(_ a: Place, _ b: Place) -> (foot: Int, ship: Int) {
        let m = Double(miles(a, b))
        return (max(1, Int((m / 20).rounded())), max(1, Int((m / 90).rounded())))
    }
}

public extension Library {
    /// "Last time on": the recap of the episode just before the one he watches next, in full (about 30 seconds to read). Empty at the start.
    func lastTimeOn(before nextIndex: Int) -> (episode: Episode, text: String)? {
        guard nextIndex > 0, nextIndex <= episodes.count else { return nil }
        let e = episodes[nextIndex - 1]
        return (e, e.summary)
    }

    /// People to learn: the ones he met most recently (up to and including `now`), newest first. Never anyone he has not met.
    func namesToLearn(now: Int, count: Int = 5) -> [Character] {
        func idx(_ id: String) -> Int? { episodes.firstIndex { $0.id == id } }
        return characters.compactMap { c -> (Character, Int)? in
            guard let i = idx(c.firstSeen), i <= now else { return nil }
            return (c, i)
        }.sorted { ($0.1, $1.0.name) > ($1.1, $0.0.name) }.prefix(count).map { $0.0 }
    }

    /// Who is mixed up with this person, once both have been met (data) — plus people who share the first name (computed).
    func lookalikes(of id: String, now: Int?, met: (String) -> Bool) -> [(other: Character, note: String)] {
        guard let n = now, let me = character(id) else { return [] }
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        var out: [(Character, String)] = []
        for g in similar where g.ids.contains(id) && (idx(g.unlockAt) ?? Int.max) <= n {
            for o in g.ids where o != id { if let c = character(o), met(o) { out.append((c, g.note)) } }
        }
        let first = me.name.split(separator: " ").first.map(String.init) ?? me.name
        for c in characters where first.count >= 4 && first != "The" && c.id != id && met(c.id) && !out.contains(where: { $0.0.id == c.id }) && (c.name.split(separator: " ").first.map(String.init) ?? c.name) == first {
            out.append((c, "Same first name."))
        }
        return out
    }

    /// People whose most recent scene (up to `now`) is at this place.
    func whoIsHere(_ placeID: String, now: Int) -> [Character] {
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        var last: [String: (PlaceEvent, Int)] = [:]
        for ev in events {
            guard let i = idx(ev.episode), i <= now else { continue }
            for w in ev.who { if let l = last[w], (l.1, l.0.scene) > (i, ev.scene) { continue }; last[w] = (ev, i) }
        }
        return last.compactMap { k, v in v.0.place == placeID ? character(k) : nil }.sorted { $0.name < $1.name }
    }

    /// Where a ring or sword stands at the end of episode `now`; nil when he has not heard of it yet.
    func ringState(_ r: Ring, now: Int) -> RingStep? {
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        guard (idx(r.unlockAt) ?? 0) <= now else { return nil }
        return r.steps.filter { (idx($0.episode) ?? Int.max) <= now }.last
    }
    func visibleRings(now: Int) -> [Ring] {
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        return rings.filter { (idx($0.unlockAt) ?? Int.max) <= now }
    }
    func visiblePairs(now: Int, met: (String) -> Bool) -> [Pair] {
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        return pairs.filter { (idx($0.unlockAt) ?? Int.max) <= now && met($0.a) && met($0.b) }
    }
    /// Those who have died on screen up to the end of episode `now`, in story order.
    func fallen(now: Int) -> [Death] {
        func idx(_ e: String) -> Int? { episodes.firstIndex { $0.id == e } }
        return deaths.filter { (idx($0.episode) ?? Int.max) <= now }.sorted { (idx($0.episode) ?? 0, $0.character) < (idx($1.episode) ?? 0, $1.character) }
    }
    /// A person's connections that he may see: relations where the other person has been met.
    func connections(of id: String, met: (String) -> Bool) -> [(Character, String)] {
        (character(id)?.relations ?? []).compactMap { r in met(r.id) ? character(r.id).map { ($0, r.how) } : nil }
    }
}

// MARK: - Things he writes and keeps

/// A free theory: written at an episode, marked later as right, close or wrong.
public struct Theory: Codable, Identifiable, Hashable, Sendable {
    public var id: String, text: String, episodeID: String
    public var verdict: Int?   // nil open, 0 wrong, 1 close, 2 right
    public var created: Date, updated: Date
    public init(id: String = UUID().uuidString, text: String, episodeID: String, verdict: Int? = nil, created: Date = Date(), updated: Date = Date()) {
        self.id = id; self.text = text; self.episodeID = episodeID; self.verdict = verdict; self.created = created; self.updated = updated
    }
}
/// A quiz question he got wrong, to come back after a few days.
public struct Retry: Codable, Identifiable, Hashable, Sendable {
    public var question: Question
    public var due: Date
    public var misses: Int
    public var id: String { question.id }
    public static func days(afterMisses n: Int) -> Int { n <= 1 ? 3 : (n == 2 ? 7 : 14) }
    public static func make(_ q: Question, misses: Int, now: Date = Date()) -> Retry {
        Retry(question: q, due: Calendar.current.date(byAdding: .day, value: days(afterMisses: misses), to: now) ?? now, misses: misses)
    }
}

public extension NoteStore {
    static let theoryPrefix = "theory.", retryPrefix = "retry."
    func theories() -> [Theory] { all(Self.theoryPrefix) }
    func save(_ t: Theory) { var t = t; t.updated = Date(); put(t, Self.theoryPrefix + t.id) }
    func remove(_ t: Theory) { backing.set(nil, forKey: Self.theoryPrefix + t.id) }
    func retries() -> [Retry] { all(Self.retryPrefix) }
    func save(_ r: Retry) { put(r, Self.retryPrefix + r.id) }
    func remove(_ r: Retry) { backing.set(nil, forKey: Self.retryPrefix + r.id) }
    /// After a quiz answer: right clears a retry; wrong sets or pushes it further out.
    func record(_ q: Question, correct: Bool, now: Date = Date()) {
        let old = retries().first { $0.id == q.id }
        if correct { if let old { remove(old) } } else { save(Retry.make(q, misses: (old?.misses ?? 0) + 1, now: now)) }
    }
    private func all<T: Decodable>(_ prefix: String) -> [T] {
        backing.allKeys().filter { $0.hasPrefix(prefix) }.compactMap { k in backing.data(forKey: k).flatMap { try? JSONDecoder.iso.decode(T.self, from: $0) } }
    }
    private func put<T: Encodable>(_ v: T, _ key: String) { if let d = try? JSONEncoder.iso.encode(v) { backing.set(d, forKey: key) } }
}

public enum NotesExport {
    /// All comments as plain text in story order, ready to send.
    public static func text(notes: [Note], episodes: [Episode], title: String = "My notes on The Rings of Power") -> String {
        var out = title + "\n"
        for e in episodes {
            let mine = notes.filter { $0.episodeID == e.id }.sorted { ($0.seconds ?? Int.max) < ($1.seconds ?? Int.max) }
            guard !mine.isEmpty else { continue }
            out += "\nS\(e.season) E\(e.number) · \(e.title)\n"
            for n in mine { out += "  " + (n.seconds.map { Clock.format($0) + "  " } ?? "—  ") + n.text + "\n" }
        }
        return out
    }
}
