import SwiftUI
import RopCore

struct EpisodesView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.ropNamespace) private var ns
    @State private var tapped = 0
    var body: some View {
        RopStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    OnScreenStrip()
                    NextToWatchCard()
                    LastTimeCard()
                    StorySoFarBySeason()
                    NamesToLearn()
                    BookmarkCard()
                    ForEach(Array(Set(model.allEpisodes.map(\.season))).sorted(), id: \.self) { s in
                        let reached = model.allEpisodes.contains { $0.season == s && model.isVisible(episode: $0.id) }
                        HeroHeader(key: reached ? "places/\(Pics.seasonPlace(s))" : "", image: reached ? Pics.place(Pics.seasonPlace(s)) : nil, title: "Season \(s)",
                                   subtitle: reached ? "\(model.allEpisodes.filter { $0.season == s }.count) episodes" : "Not reached yet", height: 170, numeral: ["I", "II", "III", "IV", "V"][min(4, s - 1)])
                            .accessibilityIdentifier("season-\(s)")
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                            ForEach(model.allEpisodes.filter { $0.season == s }) { e in
                                if !model.isVisible(episode: e.id) {
                                    HStack(spacing: 12) {
                                        Text("\(e.number)").font(.system(.title, design: .serif).weight(.bold)).foregroundStyle(Theme.goldLight).frame(width: 40)
                                        Text("Hidden until you get here").font(.system(.subheadline, design: .serif)).italic().foregroundStyle(.white.opacity(0.85))
                                        Spacer()
                                        ZStack { Image(systemName: "seal.fill").font(.title).foregroundStyle(Color(light: 0x9C2F27, dark: 0xB5473D)); Image(systemName: "lock.fill").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.9)) }.accessibilityHidden(true)
                                    }.padding(14).frame(maxWidth: .infinity, minHeight: 84)
                                    .background(LinearGradient(colors: [Theme.night, Color(light: 0x4A3A2A, dark: 0x2A2118)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.goldLight.opacity(0.3), lineWidth: 0.8))
                                    .accessibilityIdentifier("locked-\(e.id)")
                                } else {
                                    NavigationLink(value: Route.episode(e.id)) { EpisodeCard(e: e) }.buttonStyle(.plain).accessibilityIdentifier("episode-\(e.id)")
                                        .zoomSource(Route.episode(e.id), ns).hoverEffect(.highlight)
                                        .simultaneousGesture(TapGesture().onEnded { tapped += 1 }).sensoryFeedback(.impact(weight: .light), trigger: tapped)
                                }
                            }
                        }
                    }
                }.padding()
            }
            .background(Paper())
            .navigationTitle("Episodes").ropDestinations()
        }
    }
}

/// An episode as a picture card: the painting of its main place, the number and title over it.
struct EpisodeCard: View {
    @EnvironmentObject var model: AppModel
    let e: Episode
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            let pid = Pics.episodePlace(e)
            Theme.night
            PicView(key: "places/\(pid)", fallback: Pics.place(pid))
            LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .center, endPoint: .bottom)
            HStack(alignment: .bottom, spacing: 10) {
                Text("\(e.number)").font(.system(.largeTitle, design: .serif).weight(.bold)).foregroundStyle(Theme.goldLight)
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.title).font(.system(.headline, design: .serif)).foregroundStyle(.white).lineLimit(2)
                    Text(e.airDate).font(.caption).foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Label("\(e.characters.filter { model.character($0) != nil }.count)", systemImage: "person.2.fill").font(.caption.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(.black.opacity(0.4), in: Capsule())
            }.padding(12)
        }
        .frame(height: 150).frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.goldLight.opacity(0.35), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }
}

struct EpisodeDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let e = model.episode(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HeroHeader(key: "places/\(Pics.episodePlace(e))", image: Pics.place(Pics.episodePlace(e)), title: e.title, subtitle: "Season \(e.season) · Episode \(e.number) · \(e.airDate)", height: 260)
                    LinkedText(e.summary).font(.body).foregroundStyle(Theme.ink)
                    EpisodeNotes(episodeID: e.id)
                    if !e.keyMoments.isEmpty {
                        SectionTitle("Things to notice", Theme.gold)
                        ForEach(e.keyMoments, id: \.self) { m in Label { LinkedText(m) } icon: { Image(systemName: "circle.fill") }.labelStyle(Bullet()) }
                    }
                    SectionTitle("Who is in it (\(e.characters.filter { model.character($0) != nil }.count))", Theme.violet)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(e.characters, id: \.self) { cid in
                            if let c = model.character(cid) { NavigationLink(value: Route.character(cid)) { CharacterTile(c: c) }.buttonStyle(.plain) }
                        }
                    }
                    SectionTitle("Where it happens", Theme.forest)
                    FlowChips { ForEach(e.places, id: \.self) { pid in
                        if let p = model.place(pid) { NavigationLink(value: Route.place(pid)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) }
                    } }
                }.padding().frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Paper()).navigationTitle(e.title).navigationBarTitleDisplayMode(.inline)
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
            Portrait(name: c.name, people: c.people, size: 56, id: c.id)
            VStack(alignment: .leading, spacing: 1) {
                Text(c.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(c.role).font(.caption).foregroundStyle(Theme.soft).lineLimit(2)
            }
            Spacer(minLength: 0)
        }.padding(8).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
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
