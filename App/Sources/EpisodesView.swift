import SwiftUI
import RopCore

struct EpisodesView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        NavigationStack {
            List {
                Section { BookmarkCard() }
                ForEach(Array(Set(model.allEpisodes.map(\.season))).sorted(), id: \.self) { s in
                    Section {
                        ForEach(model.allEpisodes.filter { $0.season == s }) { e in
                            if !model.isVisible(episode: e.id) {
                                HStack(spacing: 12) {
                                    Text("\(e.number)").font(.title2.weight(.bold).monospacedDigit()).foregroundStyle(Theme.soft).frame(width: 34)
                                    Text("Hidden until you get here").foregroundStyle(Theme.soft)
                                    Spacer(); Image(systemName: "lock.fill").foregroundStyle(Theme.soft)
                                }.padding(.vertical, 4).accessibilityIdentifier("locked-\(e.id)")
                            } else {
                            NavigationLink(value: Route.episode(e.id)) {
                                HStack(spacing: 12) {
                                    Text("\(e.number)").font(.title2.weight(.bold).monospacedDigit()).foregroundStyle(Theme.gold).frame(width: 34)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(e.title).font(.headline).foregroundStyle(Theme.ink)
                                        Text(e.airDate).font(.footnote).foregroundStyle(Theme.soft)
                                    }
                                    Spacer()
                                    Label("\(e.characters.filter { model.character($0) != nil }.count)", systemImage: "person.2").font(.footnote).foregroundStyle(Theme.violet)
                                }.padding(.vertical, 4)
                            }.accessibilityIdentifier("episode-\(e.id)")
                            }
                        }
                    } header: { Text("Season \(s)").font(.title3.weight(.bold)).foregroundStyle(Theme.gold).textCase(nil) }
                }
            }
            .navigationTitle("Episodes").ropDestinations()
        }
    }
}

struct EpisodeDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let e = model.episode(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Season \(e.season) · Episode \(e.number) · \(e.airDate)").font(.subheadline).foregroundStyle(Theme.soft)
                    Text(e.summary).font(.body).foregroundStyle(Theme.ink)
                    EpisodeNotes(episodeID: e.id)
                    if !e.keyMoments.isEmpty {
                        Text("Things to notice").font(.title3.weight(.bold)).foregroundStyle(Theme.gold)
                        ForEach(e.keyMoments, id: \.self) { Label($0, systemImage: "circle.fill").labelStyle(Bullet()) }
                    }
                    Text("Who is in it (\(e.characters.filter { model.character($0) != nil }.count))").font(.title3.weight(.bold)).foregroundStyle(Theme.violet)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(e.characters, id: \.self) { cid in
                            if let c = model.character(cid) { NavigationLink(value: Route.character(cid)) { CharacterTile(c: c) }.buttonStyle(.plain) }
                        }
                    }
                    Text("Where it happens").font(.title3.weight(.bold)).foregroundStyle(Theme.forest)
                    FlowChips { ForEach(e.places, id: \.self) { pid in
                        if let p = model.place(pid) { NavigationLink(value: Route.place(pid)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) }
                    } }
                }.padding().frame(maxWidth: 820, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Theme.paper).navigationTitle(e.title).navigationBarTitleDisplayMode(.large)
        }
    }
}

struct Bullet: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) { Text("•").foregroundStyle(Theme.gold); configuration.title.foregroundStyle(Theme.ink) }
    }
}

struct CharacterTile: View {
    let c: Character
    var body: some View {
        HStack(spacing: 8) {
            Portrait(name: c.name, people: c.people, size: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(c.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(c.role).font(.caption).foregroundStyle(Theme.soft).lineLimit(2)
            }
            Spacer(minLength: 0)
        }.padding(8).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Wrapping row of small buttons.
struct FlowChips<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { WrapLayout(spacing: 8) { content } }
}

struct WrapLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 600; var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews { let sz = s.sizeThatFits(.unspecified); if x + sz.width > w { x = 0; y += rowH + spacing; rowH = 0 }; x += sz.width + spacing; rowH = max(rowH, sz.height) }
        return CGSize(width: w, height: y + rowH)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, rowH: CGFloat = 0
        for s in subviews { let sz = s.sizeThatFits(.unspecified); if x + sz.width > b.maxX { x = b.minX; y += rowH + spacing; rowH = 0 }; s.place(at: CGPoint(x: x, y: y), proposal: .unspecified); x += sz.width + spacing; rowH = max(rowH, sz.height) }
    }
}
