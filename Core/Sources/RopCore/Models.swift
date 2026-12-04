import Foundation

public struct Relation: Codable, Hashable, Sendable {
    public var id: String
    public var how: String
    public init(id: String, how: String) { self.id = id; self.how = how }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? ""
        how = (try? c.decode(String.self, forKey: .how)) ?? ""
    }
    enum K: String, CodingKey { case id, how }
}

public struct Character: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var aka: [String]
    public var actor: String
    public var people: String
    public var group: String
    public var role: String
    public var who: String
    public var spoiler: String
    public var firstSeen: String
    public var seasons: [Int]
    public var relations: [Relation]
    public var places: [String]
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = (try? c.decode(String.self, forKey: .name)) ?? id
        aka = (try? c.decode([String].self, forKey: .aka)) ?? []
        actor = (try? c.decode(String.self, forKey: .actor)) ?? ""
        people = (try? c.decode(String.self, forKey: .people)) ?? "Other"
        group = (try? c.decode(String.self, forKey: .group)) ?? ""
        role = (try? c.decode(String.self, forKey: .role)) ?? ""
        who = (try? c.decode(String.self, forKey: .who)) ?? ""
        spoiler = (try? c.decode(String.self, forKey: .spoiler)) ?? ""
        firstSeen = (try? c.decode(String.self, forKey: .firstSeen)) ?? ""
        seasons = (try? c.decode([Int].self, forKey: .seasons)) ?? []
        relations = (try? c.decode([Relation].self, forKey: .relations)) ?? []
        places = (try? c.decode([String].self, forKey: .places)) ?? []
    }
    enum K: String, CodingKey { case id, name, aka, actor, people, group, role, who, spoiler, firstSeen, seasons, relations, places }
}

public struct Place: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var kind: String
    public var region: String
    public var who: String
    public var spoiler: String
    public var firstSeen: String
    public var x: Double
    public var y: Double
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = (try? c.decode(String.self, forKey: .name)) ?? id
        kind = (try? c.decode(String.self, forKey: .kind)) ?? "Landmark"
        region = (try? c.decode(String.self, forKey: .region)) ?? ""
        who = (try? c.decode(String.self, forKey: .who)) ?? ""
        spoiler = (try? c.decode(String.self, forKey: .spoiler)) ?? ""
        firstSeen = (try? c.decode(String.self, forKey: .firstSeen)) ?? ""
        x = (try? c.decode(Double.self, forKey: .x)) ?? 500
        y = (try? c.decode(Double.self, forKey: .y)) ?? 350
    }
    enum K: String, CodingKey { case id, name, kind, region, who, spoiler, firstSeen, x, y }
}

public struct Episode: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var season: Int
    public var number: Int
    public var title: String
    public var airDate: String
    public var summary: String
    public var keyMoments: [String]
    public var characters: [String]
    public var places: [String]
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        season = (try? c.decode(Int.self, forKey: .season)) ?? 1
        number = (try? c.decode(Int.self, forKey: .number)) ?? 1
        title = (try? c.decode(String.self, forKey: .title)) ?? id
        airDate = (try? c.decode(String.self, forKey: .airDate)) ?? ""
        summary = (try? c.decode(String.self, forKey: .summary)) ?? ""
        keyMoments = (try? c.decode([String].self, forKey: .keyMoments)) ?? []
        characters = (try? c.decode([String].self, forKey: .characters)) ?? []
        places = (try? c.decode([String].self, forKey: .places)) ?? []
    }
    enum K: String, CodingKey { case id, season, number, title, airDate, summary, keyMoments, characters, places }
}

/// Something that happens at a place in an episode: what, who, and what it led to. `time` is only filled when a source states it.
public struct PlaceEvent: Codable, Identifiable, Hashable, Sendable {
    public var place: String
    public var episode: String
    public var scene: Int
    public var time: String?
    public var what: String
    public var who: [String]
    public var result: String
    public var id: String { "\(place)-\(episode)-\(scene)-\(what.prefix(20))" }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        place = (try? c.decode(String.self, forKey: .place)) ?? ""
        episode = (try? c.decode(String.self, forKey: .episode)) ?? ""
        scene = (try? c.decode(Int.self, forKey: .scene)) ?? 0
        time = try? c.decode(String.self, forKey: .time)
        what = (try? c.decode(String.self, forKey: .what)) ?? ""
        who = (try? c.decode([String].self, forKey: .who)) ?? []
        result = (try? c.decode(String.self, forKey: .result)) ?? ""
    }
    enum K: String, CodingKey { case place, episode, scene, time, what, who, result }
}

public struct Library: Sendable {
    public var characters: [Character]
    public var places: [Place]
    public var episodes: [Episode]
    public var events: [PlaceEvent]
    public init(characters: [Character], places: [Place], episodes: [Episode], events: [PlaceEvent] = []) {
        self.events = events.sorted { ($0.episode, $0.scene) < ($1.episode, $1.scene) }
        self.characters = characters.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        self.places = places.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        self.episodes = episodes.sorted { ($0.season, $0.number) < ($1.season, $1.number) }
    }
    public static func load(directory: URL) -> Library {
        func read<T: Decodable>(_ n: String, _ t: T.Type) -> [T] {
            guard let data = try? Data(contentsOf: directory.appendingPathComponent(n)) else { return [] }
            return (try? JSONDecoder().decode([T].self, from: data)) ?? []
        }
        return Library(characters: read("characters.json", Character.self), places: read("places.json", Place.self), episodes: read("episodes.json", Episode.self), events: read("events_s1.json", PlaceEvent.self) + read("events_s23.json", PlaceEvent.self))
    }
    public func character(_ id: String) -> Character? { characters.first { $0.id == id } }
    public func place(_ id: String) -> Place? { places.first { $0.id == id } }
    public func events(at placeID: String) -> [PlaceEvent] { events.filter { $0.place == placeID } }
    public func episodes(of characterID: String) -> [Episode] { episodes.filter { $0.characters.contains(characterID) } }
    public func episodes(at placeID: String) -> [Episode] { episodes.filter { $0.places.contains(placeID) } }
    public func characters(at placeID: String) -> [Character] { characters.filter { $0.places.contains(placeID) } }
    /// Every id used by an episode or a character that has no card — the data check.
    public func missingIDs() -> [String] {
        var m = Set<String>()
        for e in episodes { for c in e.characters where character(c) == nil { m.insert("character:\(c)") }; for p in e.places where place(p) == nil { m.insert("place:\(p)") } }
        for ev in events { if place(ev.place) == nil { m.insert("event-place:\(ev.place)") }; if !episodes.contains(where: { $0.id == ev.episode }) { m.insert("event-episode:\(ev.episode)") }; for w in ev.who where character(w) == nil { m.insert("event-character:\(w)") } }
        for c in characters { for r in c.relations where character(r.id) == nil { m.insert("relation:\(r.id)") }; for p in c.places where place(p) == nil { m.insert("place:\(p)") } }
        return m.sorted()
    }
}

public enum Search {
    public enum Hit: Identifiable, Hashable, Sendable {
        case character(Character), place(Place), episode(Episode)
        public var id: String {
            switch self { case .character(let c): return "c-" + c.id; case .place(let p): return "p-" + p.id; case .episode(let e): return "e-" + e.id }
        }
    }
    static func fold(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current) }
    /// Finds by name, other names, actor, role, group, title. Name matches come first.
    public static func run(_ query: String, in lib: Library) -> [Hit] {
        let q = fold(query.trimmingCharacters(in: .whitespaces))
        guard !q.isEmpty else { return [] }
        func score(_ names: [String], _ other: [String]) -> Int? {
            let n = names.map(fold), o = other.map(fold)
            if n.contains(where: { $0 == q }) { return 0 }
            if n.contains(where: { $0.hasPrefix(q) }) { return 1 }
            if n.contains(where: { $0.contains(q) }) { return 2 }
            if o.contains(where: { $0.contains(q) }) { return 3 }
            return nil
        }
        var out: [(Int, Hit)] = []
        for c in lib.characters { if let s = score([c.name] + c.aka, [c.actor, c.role, c.group, c.people, c.who]) { out.append((s, .character(c))) } }
        for p in lib.places { if let s = score([p.name], [p.kind, p.who, p.region]) { out.append((s, .place(p))) } }
        for e in lib.episodes { if let s = score([e.title], ["season \(e.season)", "s\(e.season)e\(e.number)"]) { out.append((s, .episode(e))) } }
        return out.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
}
