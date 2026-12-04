import Foundation

/// Somewhere to keep small values; iCloud's key-value store in the app, a dictionary in tests.
public protocol KeyValueBacking: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ data: Data?, forKey key: String)
    func allKeys() -> [String]
}

public final class MemoryBacking: KeyValueBacking {
    var d: [String: Data] = [:]
    public init() {}
    public func data(forKey key: String) -> Data? { d[key] }
    public func set(_ data: Data?, forKey key: String) { d[key] = data }
    public func allKeys() -> [String] { Array(d.keys) }
}

/// A comment written while watching. `seconds` is the spot in the episode (optional).
public struct Note: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var episodeID: String
    public var seconds: Int?
    public var text: String
    public var created: Date
    public var updated: Date
    public init(id: String = UUID().uuidString, episodeID: String, seconds: Int? = nil, text: String, created: Date = Date(), updated: Date = Date()) {
        self.id = id; self.episodeID = episodeID; self.seconds = seconds; self.text = text; self.created = created; self.updated = updated
    }
}

/// The manual "where I stopped" mark. Newest save wins across devices; it says when and on which device.
public struct Bookmark: Codable, Hashable, Sendable {
    public var episodeID: String
    public var seconds: Int
    public var savedAt: Date
    public var device: String
    public init(episodeID: String, seconds: Int, savedAt: Date = Date(), device: String) {
        self.episodeID = episodeID; self.seconds = seconds; self.savedAt = savedAt; self.device = device
    }
}

public enum Clock {
    /// "24:10" or "1:02:03" or "24" (minutes) → seconds; nil if empty or not a time.
    public static func parse(_ s: String) -> Int? {
        let t = s.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { return nil }
        let parts = t.split(separator: ":", omittingEmptySubsequences: false).map { Int($0) }
        if parts.contains(where: { $0 == nil || $0! < 0 }) { return nil }
        let v = parts.map { $0! }
        switch v.count {
        case 1: return v[0] * 60
        case 2: return v[0] * 60 + v[1]
        case 3: return v[0] * 3600 + v[1] * 60 + v[2]
        default: return nil
        }
    }
    public static func format(_ seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60, s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}

public final class NoteStore {
    let backing: KeyValueBacking
    static let notePrefix = "note."
    static let bookmarkKey = "bookmark"
    public init(backing: KeyValueBacking) { self.backing = backing }

    public func notes() -> [Note] {
        backing.allKeys().filter { $0.hasPrefix(Self.notePrefix) }.compactMap { k in
            backing.data(forKey: k).flatMap { try? JSONDecoder.iso.decode(Note.self, from: $0) }
        }
    }
    public func save(_ n: Note) {
        var n = n; n.updated = Date()
        if let d = try? JSONEncoder.iso.encode(n) { backing.set(d, forKey: Self.notePrefix + n.id) }
    }
    public func remove(_ n: Note) { backing.set(nil, forKey: Self.notePrefix + n.id) }
    public func bookmark() -> Bookmark? { backing.data(forKey: Self.bookmarkKey).flatMap { try? JSONDecoder.iso.decode(Bookmark.self, from: $0) } }
    public func saveBookmark(_ b: Bookmark) { if let d = try? JSONEncoder.iso.encode(b) { backing.set(d, forKey: Self.bookmarkKey) } }
    public func clearBookmark() { backing.set(nil, forKey: Self.bookmarkKey) }
}

extension JSONEncoder { static var iso: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e } }
extension JSONDecoder { static var iso: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d } }

/// The spoiler setting: when `enabled`, everything after the episode he is up to stays hidden.
/// `upTo` is an episode id, or nil to follow the "I stopped at" mark.
public struct SpoilerSetting: Codable, Hashable, Sendable {
    public var enabled: Bool
    public var upTo: String?
    public init(enabled: Bool = false, upTo: String? = nil) { self.enabled = enabled; self.upTo = upTo }

    /// Index in `episodes` of the last visible episode; nil = nothing hidden. With no mark and no choice, only the first episode shows.
    public func limit(episodes: [Episode], bookmark: Bookmark?) -> Int? {
        guard enabled else { return nil }
        let id = upTo ?? bookmark?.episodeID
        guard let id, let i = episodes.firstIndex(where: { $0.id == id }) else { return 0 }
        return i
    }
}

/// His own guess for a prediction, and how he scored it once the answer was shown (0 missed, 1 close, 2 nailed it).
public struct Guess: Codable, Hashable, Sendable {
    public var id: String, text: String, rating: Int?, updated: Date
    public init(id: String, text: String, rating: Int? = nil, updated: Date = Date()) { self.id = id; self.text = text; self.rating = rating; self.updated = updated }
}

public extension SpoilerSetting {
    /// Where he is in the series, whether or not hiding is on: the chosen episode, else the "I stopped at" mark. nil = not told yet.
    func current(episodes: [Episode], bookmark: Bookmark?) -> Int? {
        guard let id = upTo ?? bookmark?.episodeID else { return nil }
        return episodes.firstIndex(where: { $0.id == id })
    }
}

public extension NoteStore {
    static let guessPrefix = "guess."
    func guesses() -> [Guess] {
        backing.allKeys().filter { $0.hasPrefix(Self.guessPrefix) }.compactMap { k in backing.data(forKey: k).flatMap { try? JSONDecoder.iso.decode(Guess.self, from: $0) } }
    }
    func save(_ g: Guess) { var g = g; g.updated = Date(); if let d = try? JSONEncoder.iso.encode(g) { backing.set(d, forKey: Self.guessPrefix + g.id) } }
    func remove(_ g: Guess) { backing.set(nil, forKey: Self.guessPrefix + g.id) }
}

public extension NoteStore {
    static let progressKey = "progress"
    func progress() -> SpoilerSetting { backing.data(forKey: Self.progressKey).flatMap { try? JSONDecoder.iso.decode(SpoilerSetting.self, from: $0) } ?? SpoilerSetting() }
    func saveProgress(_ p: SpoilerSetting) { if let d = try? JSONEncoder.iso.encode(p) { backing.set(d, forKey: Self.progressKey) } }
}

/// The "Next to watch" card: where to open Episodes. Stopped part-way → that episode at his time; stopped at the start (0:00) → the next one;
/// no mark → the first episode. `visible` limits it to what he may see.
public struct NextToWatch: Equatable, Sendable {
    public var episodeID: String
    public var seconds: Int?
    public var started: Bool   // true when he has a stop mark
    public static func pick(episodes: [Episode], bookmark: Bookmark?, visible: (String) -> Bool) -> NextToWatch? {
        guard let first = episodes.first else { return nil }
        guard let b = bookmark, let i = episodes.firstIndex(where: { $0.id == b.episodeID }) else { return NextToWatch(episodeID: first.id, seconds: nil, started: false) }
        if b.seconds > 0 { return NextToWatch(episodeID: b.episodeID, seconds: b.seconds, started: true) }
        if i + 1 < episodes.count, visible(episodes[i + 1].id) { return NextToWatch(episodeID: episodes[i + 1].id, seconds: nil, started: true) }
        return NextToWatch(episodeID: b.episodeID, seconds: nil, started: true)
    }
}
