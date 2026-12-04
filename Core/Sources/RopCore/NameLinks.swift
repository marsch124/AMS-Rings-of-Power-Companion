import Foundation

/// Finds the names of characters and places inside any text, so the app can make each one a link to its card.
/// Matching is case-sensitive (names are capitalised, so "nobody" or "the father" stay plain words) and ignores accents
/// ("Numenor" finds Númenor). The longest name wins ("Durin IV" before "Durin"); a name two cards share is never linked.
public struct NameIndex: Sendable {
    public enum Kind: String, Sendable { case character, place }
    public struct Match: Hashable, Sendable {
        public let range: Range<String.Index>
        public let kind: Kind
        public let id: String
    }
    struct Entry: Sendable { let surface: [Swift.Character]; let kind: Kind; let id: String }

    /// Other names that are ordinary words or that name more than one person in the show; never turned into links.
    static let notLinked: Set<String> = ["Nobody", "The Father", "Dark Lord"]
    static let numerals: Set<String> = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

    let byFirst: [Swift.Character: [Entry]]

    public init(_ lib: Library) {
        // surface → (priority, kind, id); 0 = the card's name, 1 = another name, 2 = a short form of the name
        var cands: [String: [(Int, Kind, String)]] = [:]
        func add(_ s: String, _ p: Int, _ k: Kind, _ id: String) {
            let s = s.trimmingCharacters(in: .whitespaces)
            guard s.count >= 3, !s.contains("("), !NameIndex.notLinked.contains(s) else { return }
            cands[s, default: []].append((p, k, id))
            if s.hasPrefix("The ") { cands["the " + s.dropFirst(4), default: []].append((p, k, id)) }
        }
        // first and last words of a character's full name ("Nori" for Nori Brandyfoot, "Bombadil" for Tom Bombadil)
        var words: [String: Set<String>] = [:]
        for c in lib.characters {
            let parts = c.name.split(separator: " ").map(String.init)
            guard parts.count >= 2, parts[0] != "The", !c.name.contains("(") else { continue }
            for w in [parts.first!, parts.last!] where w.count >= 3 && !w.contains("'") && !w.contains("\u{2019}") && !NameIndex.numerals.contains(w) {
                words[w, default: []].insert(c.id)
            }
        }
        for c in lib.characters {
            add(c.name, 0, .character, c.id)
            for a in c.aka { add(a, 1, .character, c.id) }
        }
        for (w, ids) in words where ids.count == 1 { add(w, 2, .character, ids.first!) }
        for p in lib.places {
            add(p.name, 0, .place, p.id)
            if let r = p.name.range(of: " the ") { add(String(p.name[..<r.lowerBound]), 2, .place, p.id) }   // "Greenwood" for Greenwood the Great
        }
        var entries: [Entry] = []
        for (s, list) in cands {
            let best = list.map { $0.0 }.min()!
            let top = list.filter { $0.0 == best }
            guard Set(top.map { "\($0.1.rawValue):\($0.2)" }).count == 1 else { continue }   // two cards share it: leave it plain
            entries.append(Entry(surface: NameIndex.fold(s), kind: top[0].1, id: top[0].2))
        }
        entries.sort { $0.surface.count > $1.surface.count }
        byFirst = Dictionary(grouping: entries) { $0.surface[0] }
    }

    static func fold(_ c: Swift.Character) -> Swift.Character {
        let f = String(c).folding(options: .diacriticInsensitive, locale: nil)
        return f.count == 1 ? Swift.Character(f) : c
    }
    static func fold(_ s: String) -> [Swift.Character] { s.map(fold) }
    static func isWord(_ c: Swift.Character) -> Bool { c.isLetter || c.isNumber }

    /// Every name in `text`, in order, without overlaps. `allow` says whether a card may be linked
    /// (hidden by the spoiler setting, or the page's own card, are not).
    public func matches(in text: String, allow: (Kind, String) -> Bool = { _, _ in true }) -> [Match] {
        let idx = Array(text.indices)
        let f = NameIndex.fold(text)
        var out: [Match] = []
        var i = 0
        while i < f.count {
            if i > 0 && NameIndex.isWord(f[i - 1]) { i += 1; continue }
            var hit: Entry?
            for e in byFirst[f[i]] ?? [] {
                let end = i + e.surface.count
                guard end <= f.count, Array(f[i..<end]) == e.surface else { continue }
                if end < f.count && NameIndex.isWord(f[end]) { continue }
                if allow(e.kind, e.id) { hit = e }
                break
            }
            if let e = hit {
                let end = i + e.surface.count
                out.append(Match(range: idx[i]..<(end < idx.count ? idx[end] : text.endIndex), kind: e.kind, id: e.id))
                i = end
            } else { i += 1 }
        }
        return out
    }
}
