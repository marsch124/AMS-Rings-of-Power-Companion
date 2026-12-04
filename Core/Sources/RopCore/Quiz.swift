import Foundation

public enum QuizTopic: String, CaseIterable, Sendable, Identifiable, Codable {
    case people = "People", places = "Places", scenes = "Scenes", episodes = "Episodes"
    public var id: String { rawValue }
}

public struct Question: Identifiable, Hashable, Sendable, Codable {
    public let id: String
    public let topic: QuizTopic
    public let format: String        // "Who is it?", "True or false", "Which came first?" …
    public let prompt: String
    public let clue: String
    public let options: [String]
    public let answer: Int
    public let explanation: String
}

struct SplitMix: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Makes quiz questions from what the viewer has seen: only episodes up to `limit` (index, inclusive) are used.
public struct QuizMaker {
    let lib: Library
    let limit: Int
    let epIDs: [String]
    public init(lib: Library, limit: Int) {
        self.lib = lib; self.limit = max(0, min(limit, lib.episodes.count - 1))
        epIDs = lib.episodes.prefix(self.limit + 1).map(\.id)
    }
    var episodes: [Episode] { Array(lib.episodes.prefix(limit + 1)) }
    func seen(_ id: String) -> Bool { epIDs.contains(id) }
    var characters: [Character] { lib.characters.filter { seen($0.firstSeen) } }
    var places: [Place] { lib.places.filter { seen($0.firstSeen) } }
    var events: [PlaceEvent] { lib.events.filter { seen($0.episode) } }

    static let stop: Set<String> = ["the", "of", "and", "von", "son"]
    /// Hides a name in a clue so the clue does not give the answer away.
    static func scrub(_ text: String, names: [String]) -> String {
        var t = text
        let tokens = names.flatMap { $0.split(whereSeparator: { " -’'".contains($0) }).map(String.init) }.filter { $0.count >= 3 && !stop.contains($0.lowercased()) }
        for tok in Set(tokens).sorted(by: { $0.count > $1.count }) { t = t.replacingOccurrences(of: tok, with: "…", options: [.caseInsensitive, .diacriticInsensitive]) }
        return t
    }
    static func leaks(_ text: String, names: [String]) -> Bool { scrub(text, names: names) != text }
    static func short(_ s: String, _ n: Int = 110) -> String { s.count <= n ? s : String(s.prefix(n - 1)) + "…" }
    static func peopleGroup(_ p: String) -> String { p.hasPrefix("Human") ? "Human" : p }
    func epTitle(_ id: String) -> String { lib.episodes.first { $0.id == id }.map { "S\($0.season)·E\($0.number) \($0.title)" } ?? id }

    public func make(topics: Set<QuizTopic>, count: Int, seed: UInt64) -> [Question] {
        var rng = SplitMix(seed: seed)
        let ts = QuizTopic.allCases.filter { topics.contains($0) }
        guard !ts.isEmpty else { return [] }
        var out: [Question] = []; var used = Set<String>(); var tries = 0
        while out.count < count && tries < count * 25 {
            tries += 1
            let t = ts[tries % ts.count]
            if let q = question(topic: t, rng: &rng), used.insert(q.id).inserted { out.append(q) }
        }
        return out.shuffled(using: &rng)
    }

    func question(topic: QuizTopic, rng: inout SplitMix) -> Question? {
        switch topic {
        case .people:
            switch Int.random(in: 0..<4, using: &rng) {
            case 0: return whoIsIt(&rng)
            case 1: return whichPeople(&rng)
            case 2: return personPlaceTF(&rng)
            default: return whichActor(&rng)
            }
        case .places:
            return Bool.random(using: &rng) ? whichPlace(&rng) : placeKindTF(&rng)
        case .scenes:
            switch Int.random(in: 0..<4, using: &rng) {
            case 0: return whereHappened(&rng)
            case 1: return whoWasThere(&rng)
            case 2: return whichFirst(&rng)
            default: return whichEpisodeScene(&rng)
            }
        case .episodes:
            return Bool.random(using: &rng) ? keyMomentEpisode(&rng) : whichEpisodeSummary(&rng)
        }
    }

    func options(correct: String, from pool: [String], need: Int = 3, _ rng: inout SplitMix) -> (opts: [String], answer: Int)? {
        let others = Array(Set(pool.filter { $0 != correct })).sorted().shuffled(using: &rng)
        guard others.count >= 1 else { return nil }
        var opts = Array(others.prefix(need)) + [correct]; opts.shuffle(using: &rng)
        return (opts, opts.firstIndex(of: correct)!)
    }

    func whoIsIt(_ rng: inout SplitMix) -> Question? {
        guard let c = characters.filter({ !$0.role.isEmpty }).randomElement(using: &rng) else { return nil }
        let names = [c.name] + c.aka
        let clue = Self.scrub("\(c.role). \(c.who)", names: names)
        let same = characters.filter { $0.id != c.id && Self.peopleGroup($0.people) == Self.peopleGroup(c.people) }.map(\.name)
        let rest = characters.filter { $0.id != c.id }.map(\.name)
        guard let o = options(correct: c.name, from: same.count >= 3 ? same : rest, &rng) else { return nil }
        return Question(id: "who-\(c.id)", topic: .people, format: "Who is it?", prompt: "Who is this?", clue: clue, options: o.opts, answer: o.answer, explanation: "\(c.name): \(c.role). First seen in \(epTitle(c.firstSeen)).")
    }
    func whichPeople(_ rng: inout SplitMix) -> Question? {
        let kinds = ["Elf", "Dwarf", "Harfoot", "Human", "Orc", "Maia / Istar"]
        guard let c = characters.filter({ kinds.contains(Self.peopleGroup($0.people)) }).randomElement(using: &rng) else { return nil }
        let right = Self.peopleGroup(c.people)
        guard let o = options(correct: right, from: kinds, &rng) else { return nil }
        return Question(id: "people-\(c.id)", topic: .people, format: "Multiple choice", prompt: "Which people does \(c.name) belong to?", clue: c.role, options: o.opts, answer: o.answer, explanation: "\(c.name) is \(right == "Elf" ? "an" : "a") \(right). \(c.role).")
    }
    func personPlaceTF(_ rng: inout SplitMix) -> Question? {
        guard let c = characters.filter({ !$0.places.compactMap { id in places.first { $0.id == id } }.isEmpty }).randomElement(using: &rng) else { return nil }
        let mine = c.places.compactMap { id in places.first { $0.id == id } }
        let truth = Bool.random(using: &rng)
        let p: Place
        if truth { p = mine.randomElement(using: &rng)! } else {
            guard let other = places.filter({ !c.places.contains($0.id) }).randomElement(using: &rng) else { return nil }
            p = other
        }
        return Question(id: "tf-\(c.id)-\(p.id)", topic: .people, format: "True or false", prompt: "\(c.name) is connected with \(p.name).", clue: "", options: ["True", "False"], answer: truth ? 0 : 1,
                        explanation: truth ? "True — \(c.name) is tied to \(p.name)." : "False — \(c.name) is tied to \(mine.map(\.name).joined(separator: ", ")), not \(p.name).")
    }
    func whichActor(_ rng: inout SplitMix) -> Question? {
        guard let c = characters.filter({ !$0.actor.isEmpty }).randomElement(using: &rng) else { return nil }
        guard let o = options(correct: c.actor, from: characters.map(\.actor).filter { !$0.isEmpty }, &rng) else { return nil }
        return Question(id: "actor-\(c.id)", topic: .people, format: "Multiple choice", prompt: "Which actor plays \(c.name)?", clue: c.role, options: o.opts, answer: o.answer, explanation: "\(c.actor) plays \(c.name).")
    }
    func whichPlace(_ rng: inout SplitMix) -> Question? {
        guard let p = places.filter({ !$0.who.isEmpty }).randomElement(using: &rng) else { return nil }
        let clue = Self.scrub(p.who, names: [p.name])
        let same = places.filter { $0.id != p.id && $0.kind == p.kind }.map(\.name)
        guard let o = options(correct: p.name, from: same.count >= 3 ? same : places.map(\.name), &rng) else { return nil }
        return Question(id: "place-\(p.id)", topic: .places, format: "Which place?", prompt: "Which place is this?", clue: clue, options: o.opts, answer: o.answer, explanation: "\(p.name) — \(p.who)")
    }
    func placeKindTF(_ rng: inout SplitMix) -> Question? {
        guard let p = places.randomElement(using: &rng) else { return nil }
        let truth = Bool.random(using: &rng)
        let kinds = Array(Set(places.map(\.kind))).sorted()
        let shown = truth ? p.kind : (kinds.filter { $0 != p.kind }.randomElement(using: &rng) ?? p.kind)
        if !truth && shown == p.kind { return nil }
        let article = "AEIOU".contains(shown.first!) ? "an" : "a"
        return Question(id: "kind-\(p.id)-\(shown)", topic: .places, format: "True or false", prompt: "\(p.name) is \(article) \(shown.lowercased()).", clue: "", options: ["True", "False"], answer: truth ? 0 : 1, explanation: "\(p.name) is \(p.kind == "Island" || p.kind == "Region" || p.kind == "Realm" || p.kind == "Mountains" ? "" : "a ")\(p.kind.lowercased()). \(p.who)")
    }
    func whereHappened(_ rng: inout SplitMix) -> Question? {
        guard let e = events.randomElement(using: &rng), let p = places.first(where: { $0.id == e.place }) else { return nil }
        if Self.leaks(e.what, names: [p.name]) { return nil }
        guard let o = options(correct: p.name, from: places.map(\.name), &rng) else { return nil }
        return Question(id: "where-\(e.id)", topic: .scenes, format: "Where did it happen?", prompt: "Where does this happen?", clue: e.what, options: o.opts, answer: o.answer, explanation: "In \(p.name), \(epTitle(e.episode)). \(e.result)")
    }
    func whoWasThere(_ rng: inout SplitMix) -> Question? {
        guard let e = events.filter({ !$0.who.isEmpty }).randomElement(using: &rng) else { return nil }
        let involved = e.who.compactMap { id in characters.first { $0.id == id } }.filter { !Self.leaks(e.what, names: [$0.name]) }
        guard let c = involved.randomElement(using: &rng) else { return nil }
        let pool = characters.filter { !e.who.contains($0.id) }.map(\.name)
        guard let o = options(correct: c.name, from: pool, &rng) else { return nil }
        return Question(id: "wwt-\(e.id)-\(c.id)", topic: .scenes, format: "Who was there?", prompt: "Who is involved in this scene?", clue: e.what, options: o.opts, answer: o.answer, explanation: "\(c.name) is in it (\(epTitle(e.episode))). \(e.result)")
    }
    func whichFirst(_ rng: inout SplitMix) -> Question? {
        let byEp = Dictionary(grouping: events, by: \.episode)
        let eps = byEp.keys.sorted().shuffled(using: &rng)
        guard eps.count >= 3 else { return nil }
        let pick = Array(eps.prefix(3)).compactMap { byEp[$0]?.randomElement(using: &rng) }
        guard pick.count == 3 else { return nil }
        let order = pick.sorted { ($0.episode, $0.scene) < ($1.episode, $1.scene) }
        let shuffled = pick.shuffled(using: &rng)
        return Question(id: "first-\(pick.map(\.id).sorted().joined())", topic: .scenes, format: "Which came first?", prompt: "Which of these happens first in the story?", clue: "", options: shuffled.map { Self.short($0.what) }, answer: shuffled.firstIndex(of: order[0])!,
                        explanation: "First: \(epTitle(order[0].episode)). Then \(epTitle(order[1].episode)), then \(epTitle(order[2].episode)).")
    }
    func whichEpisodeScene(_ rng: inout SplitMix) -> Question? {
        guard episodes.count >= 2, let e = events.randomElement(using: &rng) else { return nil }
        let right = epTitle(e.episode)
        guard let o = options(correct: right, from: episodes.map { epTitle($0.id) }, &rng) else { return nil }
        return Question(id: "ep-\(e.id)", topic: .scenes, format: "Which episode?", prompt: "In which episode does this happen?", clue: e.what, options: o.opts, answer: o.answer, explanation: "It happens in \(right). \(e.result)")
    }
    func keyMomentEpisode(_ rng: inout SplitMix) -> Question? {
        guard episodes.count >= 2, let ep = episodes.filter({ !$0.keyMoments.isEmpty }).randomElement(using: &rng), let km = ep.keyMoments.randomElement(using: &rng) else { return nil }
        let right = epTitle(ep.id)
        guard let o = options(correct: right, from: episodes.map { epTitle($0.id) }, &rng) else { return nil }
        return Question(id: "km-\(ep.id)-\(km.prefix(12))", topic: .episodes, format: "Which episode?", prompt: "In which episode does this happen?", clue: km, options: o.opts, answer: o.answer, explanation: "\(right). \(ep.summary)")
    }
    func whichEpisodeSummary(_ rng: inout SplitMix) -> Question? {
        guard episodes.count >= 2, let ep = episodes.randomElement(using: &rng) else { return nil }
        let right = ep.title
        let clue = ep.summary
        if Self.leaks(clue, names: [ep.title]) && ep.title.count > 4 { return nil }
        guard let o = options(correct: right, from: episodes.map(\.title), &rng) else { return nil }
        return Question(id: "sum-\(ep.id)", topic: .episodes, format: "Which episode?", prompt: "Which episode is this?", clue: clue, options: o.opts, answer: o.answer, explanation: "It is \(epTitle(ep.id)).")
    }
}
