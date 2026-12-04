import SwiftUI
import RopCore

extension AppModel {
    /// His stop mark, unless he chose an "up to" episode that differs from it: then that episode counts as the mark.
    var markForCard: Bookmark? {
        if let i = nowIndex, lib.episodes.indices.contains(i), bookmark?.episodeID != lib.episodes[i].id {
            return Bookmark(episodeID: lib.episodes[i].id, seconds: 0, savedAt: Date(), device: "")
        }
        return bookmark
    }
    var nextToWatch: NextToWatch? { NextToWatch.pick(episodes: lib.episodes, bookmark: markForCard, visible: { isVisible(episode: $0) }) }
    /// What he has seen: only episodes before the one he watches next, and never past the spoiler limit.
    var storySoFar: [RecapLine] {
        guard let n = nextToWatch, let i = index(of: n.episodeID), nowIndex != nil || bookmark != nil else { return [] }
        // finished the episode and the next is locked: the card points at the finished one, so it counts as watched
        let cut = (n.seconds == nil && markForCard?.episodeID == n.episodeID && markForCard?.seconds == 0) ? i + 1 : i
        return lib.storySoFar(before: cut).filter { isVisible(episode: $0.id) }
    }
    func housePlaceIDs(_ f: Family) -> Set<String> {
        lib.housePlaces(f, knownPeople: Set(metCharacters.map(\.id)), reachedPlaces: Set(metPlaces.map(\.id)), seenUpTo: nowIndex ?? -1)
    }
}

/// "Story so far": one sentence for each episode he has watched, from the recaps already in the app.
struct StorySoFarCard: View {
    @EnvironmentObject var model: AppModel
    @State private var all = false
    var body: some View {
        let lines = model.storySoFar
        if !lines.isEmpty {
            let shown = all ? lines : Array(lines.suffix(3))
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle("Story so far", Theme.gold)
                ForEach(shown) { l in
                    VStack(alignment: .leading, spacing: 1) {
                        Text("S\(l.season) · E\(l.number) · \(l.title)").font(.caption.weight(.semibold)).foregroundStyle(Theme.violet)
                        Text(l.sentence).font(.subheadline).foregroundStyle(Theme.ink)
                    }
                }
                if lines.count > 3 {
                    Button { withAnimation(.snappy) { all.toggle() } } label: { Text(all ? "Show fewer" : "Show all \(lines.count) episodes").font(.subheadline.weight(.semibold)) }
                        .foregroundStyle(Theme.gold).accessibilityIdentifier("storyToggle")
                }
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
            .accessibilityElement(children: .contain).accessibilityIdentifier("storySoFar")
        }
    }
}

/// A row of faces: who is on screen in the episode he is up to, most-seen first. Tap a face to open the person.
struct OnScreenStrip: View {
    @EnvironmentObject var model: AppModel
    var index: Int?
    var heading = "On screen now"
    /// The first name, or the whole name when two faces in the row share it (Durin, Durin).
    func shortName(_ c: Character, in row: [(character: Character, seen: Int)]) -> String {
        let first = c.name.split(separator: " ").first.map(String.init) ?? c.name
        return row.filter { $0.character.name.hasPrefix(first) }.count > 1 ? c.name : first
    }
    var body: some View {
        if let i = index ?? model.nowIndex {
            let people = Array(model.lib.onScreen(at: i).filter { model.character($0.character.id) != nil }.prefix(12))
            if !people.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(heading).font(.system(.caption, design: .serif).weight(.bold)).kerning(1).textCase(.uppercase).foregroundStyle(Theme.violet)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(people, id: \.character.id) { p in
                                NavigationLink(value: Route.character(p.character.id)) {
                                    VStack(spacing: 2) {
                                        Portrait(name: p.character.name, people: p.character.people, size: 52, id: p.character.id)
                                        Text(shortName(p.character, in: people)).font(.caption2).foregroundStyle(Theme.ink).lineLimit(1).frame(maxWidth: 76)
                                        Text("×\(p.seen)").font(.caption2.weight(.semibold)).foregroundStyle(Theme.violet)
                                    }.frame(minWidth: 56, minHeight: 44)
                                }.buttonStyle(.plain).accessibilityLabel("\(p.character.name), in \(p.seen) episodes so far")
                                .accessibilityIdentifier("strip-\(p.character.id)")
                            }
                        }.padding(.vertical, 2)
                    }
                }.accessibilityIdentifier("onScreenStrip")
            }
        }
    }
}
