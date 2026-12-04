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

public struct FamilyLink: Codable, Hashable, Sendable {
    public var from: String, to: String, how: String
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        from = (try? c.decode(String.self, forKey: .from)) ?? ""; to = (try? c.decode(String.self, forKey: .to)) ?? ""; how = (try? c.decode(String.self, forKey: .how)) ?? ""
    }
    enum K: String, CodingKey { case from, to, how }
}

public struct Family: Codable, Identifiable, Hashable, Sendable {
    public var id: String, name: String, intro: String, unlockAt: String, spoiler: String
    public var gens: [[String]]
    public var links: [FamilyLink]
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = (try? c.decode(String.self, forKey: .name)) ?? id
        intro = (try? c.decode(String.self, forKey: .intro)) ?? ""
        unlockAt = (try? c.decode(String.self, forKey: .unlockAt)) ?? ""
        spoiler = (try? c.decode(String.self, forKey: .spoiler)) ?? ""
        gens = (try? c.decode([[String]].self, forKey: .gens)) ?? []
        links = (try? c.decode([FamilyLink].self, forKey: .links)) ?? []
    }
    enum K: String, CodingKey { case id, name, intro, unlockAt, spoiler, gens, links }
}

/// A "guess what happens" moment: asked after `askAt`, answered once the viewer is past `revealAfter`.
public struct Prediction: Codable, Identifiable, Hashable, Sendable {
    public var id: String, askAt: String, revealAfter: String, title: String, setup: String, question: String, answer: String, answerEpisode: String
    public var hints: [String], who: [String]
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        askAt = (try? c.decode(String.self, forKey: .askAt)) ?? ""
        revealAfter = (try? c.decode(String.self, forKey: .revealAfter)) ?? ""
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        setup = (try? c.decode(String.self, forKey: .setup)) ?? ""
        question = (try? c.decode(String.self, forKey: .question)) ?? ""
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        answerEpisode = (try? c.decode(String.self, forKey: .answerEpisode)) ?? ""
        hints = (try? c.decode([String].self, forKey: .hints)) ?? []
        who = (try? c.decode([String].self, forKey: .who)) ?? []
    }
    enum K: String, CodingKey { case id, askAt, revealAfter, title, setup, question, answer, answerEpisode, hints, who }
}

public struct JourneyStep: Codable, Hashable, Sendable { public var episode: String, place: String }
/// A character's route through the map, episode by episode (Data/journeys.json).
public struct Journey: Codable, Identifiable, Hashable, Sendable {
    public var character: String
    public var steps: [JourneyStep]
    public var id: String { character }
}

public struct Library: Sendable {
    public var characters: [Character]
    public var places: [Place]
    public var episodes: [Episode]
    public var events: [PlaceEvent]
    public var families: [Family]
    public var predictions: [Prediction]
    public var journeys: [Journey]
    public var rings: [Ring] = []
    public var pairs: [Pair] = []
    public var deaths: [Death] = []
    public var similar: [SimilarGroup] = []
    public init(characters: [Character], places: [Place], episodes: [Episode], events: [PlaceEvent] = [], families: [Family] = [], predictions: [Prediction] = [], journeys: [Journey] = [], rings: [Ring] = [], pairs: [Pair] = [], deaths: [Death] = [], similar: [SimilarGroup] = []) {
        self.families = families; self.predictions = predictions; self.journeys = journeys
        self.rings = rings; self.pairs = pairs; self.deaths = deaths; self.similar = similar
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
        return Library(characters: read("characters.json", Character.self), places: read("places.json", Place.self), episodes: read("episodes.json", Episode.self), events: read("events_s1.json", PlaceEvent.self) + read("events_s23.json", PlaceEvent.self), families: read("families.json", Family.self), predictions: read("predictions.json", Prediction.self), journeys: read("journeys.json", Journey.self), rings: read("rings.json", Ring.self), pairs: read("pairs.json", Pair.self), deaths: read("deaths.json", Death.self), similar: read("similar.json", SimilarGroup.self))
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
        for f in families { for g in f.gens { for i in g where character(i) == nil { m.insert("family-character:\(i)") } }; for l in f.links { for i in [l.from, l.to] where character(i) == nil { m.insert("link-character:\(i)") } }; if !f.unlockAt.isEmpty, !episodes.contains(where: { $0.id == f.unlockAt }) { m.insert("family-episode:\(f.unlockAt)") } }
        for j in journeys { if character(j.character) == nil { m.insert("journey-character:\(j.character)") }; for st in j.steps { if place(st.place) == nil { m.insert("journey-place:\(st.place)") }; if !episodes.contains(where: { $0.id == st.episode }) { m.insert("journey-episode:\(st.episode)") } } }
        for p in predictions { for e in [p.askAt, p.revealAfter, p.answerEpisode] where !episodes.contains(where: { $0.id == e }) { m.insert("prediction-episode:\(e)") }; for i in p.who where character(i) == nil { m.insert("prediction-character:\(i)") } }
        for r in rings { if !r.unlockAt.isEmpty, !episodes.contains(where: { $0.id == r.unlockAt }) { m.insert("ring-episode:\(r.unlockAt)") }
            for st in r.steps { if !episodes.contains(where: { $0.id == st.episode }) { m.insert("ring-episode:\(st.episode)") }; if !st.holder.isEmpty, character(st.holder) == nil { m.insert("ring-character:\(st.holder)") }; if !st.place.isEmpty, place(st.place) == nil { m.insert("ring-place:\(st.place)") } } }
        for p in pairs { for i in [p.a, p.b] where character(i) == nil { m.insert("pair-character:\(i)") }; if !episodes.contains(where: { $0.id == p.unlockAt }) { m.insert("pair-episode:\(p.unlockAt)") } }
        for d in deaths { if character(d.character) == nil { m.insert("death-character:\(d.character)") }; if !episodes.contains(where: { $0.id == d.episode }) { m.insert("death-episode:\(d.episode)") } }
        for g in similar { for i in g.ids where character(i) == nil { m.insert("similar-character:\(i)") }; if !episodes.contains(where: { $0.id == g.unlockAt }) { m.insert("similar-episode:\(g.unlockAt)") } }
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


public extension Library {
    /// The steps of a journey he may see: up to the given episode index, and in order.
    func journey(of characterID: String, upTo limit: Int?) -> [JourneyStep] {
        guard let j = journeys.first(where: { $0.character == characterID }) else { return [] }
        guard let l = limit else { return j.steps }
        return j.steps.filter { s in (episodes.firstIndex { $0.id == s.episode } ?? Int.max) <= l }
    }
}
