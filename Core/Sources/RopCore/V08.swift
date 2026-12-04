import Foundation

/// One line of "Story so far": an episode he has watched and the first sentence of its recap.
public struct RecapLine: Identifiable, Equatable, Sendable {
    public var id: String
    public var season: Int, number: Int
    public var title: String
    public var sentence: String
}

public extension Library {
    /// The recap of what he has seen: every episode BEFORE `nextIndex` (the episode he watches next), oldest first,
    /// each as the first sentence of its own recap from episodes.json. Nothing is invented; nothing at or after `nextIndex` is used.
    func storySoFar(before nextIndex: Int) -> [RecapLine] {
        episodes.prefix(max(0, min(nextIndex, episodes.count))).map { e in
            RecapLine(id: e.id, season: e.season, number: e.number, title: e.title, sentence: Library.firstSentence(e.summary))
        }
    }
    static func firstSentence(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let chars = Array(t)
        for i in 0..<max(0, chars.count - 2) where ".?!".contains(chars[i]) && chars[i + 1] == " " && chars[i + 2].isUppercase {
            // "Mt. Doom" is not a sentence end: a one- or two-letter word before the dot
            if chars[i] == "." { let w = chars[..<i].reversed().prefix { $0.isLetter }; if w.count <= 2 { continue } }
            return String(chars[...i])
        }
        return t
    }

    /// The places of a house: where its people are placed, limited to the people and places he may see.
    /// `knownPeople` and `reachedPlaces` are what he has met / reached; nothing else is returned.
    /// A place only counts when that person was seen there in an episode up to `seenUpTo`.
    func housePlaces(_ family: Family, knownPeople: Set<String>, reachedPlaces: Set<String>, seenUpTo: Int) -> Set<String> {
        var out = Set<String>()
        let seen = episodes.prefix(max(0, seenUpTo + 1))
        for id in family.gens.flatMap({ $0 }) where knownPeople.contains(id) {
            for p in character(id)?.places ?? [] where reachedPlaces.contains(p) && p != "middle-earth" && seen.contains(where: { $0.characters.contains(id) && $0.places.contains(p) }) { out.insert(p) }
        }
        return out
    }

    /// Who is on screen in the episode at `index`, most-seen (in episodes up to and including it) first, ties by name.
    func onScreen(at index: Int) -> [(character: Character, seen: Int)] {
        guard episodes.indices.contains(index) else { return [] }
        var counts: [String: Int] = [:]
        for e in episodes.prefix(index + 1) { for c in e.characters { counts[c, default: 0] += 1 } }
        return episodes[index].characters.compactMap { id in character(id).map { ($0, counts[id] ?? 1) } }
            .sorted { ($0.seen, $1.character.name) > ($1.seen, $0.character.name) }
    }
}
