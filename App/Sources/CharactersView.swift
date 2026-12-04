import SwiftUI
import RopCore

struct CharactersView: View {
    @EnvironmentObject var model: AppModel
    @State private var filter = "All"
    @State private var tapped = 0
    @Environment(\.ropNamespace) private var ns
    var peoples: [String] { ["All"] + Array(Set(model.characters.map(\.people))).sorted() }
    var shown: [Character] { model.characters.filter { filter == "All" || $0.people == filter } }
    var body: some View {
        RopStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(peoples, id: \.self) { p in
                            Button { filter = p } label: { Chip(text: p, tint: filter == p ? Theme.violet : Theme.soft).overlay(Capsule().stroke(filter == p ? Theme.violet : .clear, lineWidth: 1.5)) }.buttonStyle(.plain).sensoryFeedback(.selection, trigger: filter)
                        } }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                        ForEach(shown) { c in NavigationLink(value: Route.character(c.id)) { PersonCard(c: c) }.buttonStyle(.plain).accessibilityIdentifier("char-\(c.id)")
                            .zoomSource(Route.character(c.id), ns).hoverEffect(.highlight).sensoryFeedback(.impact(weight: .light), trigger: tapped) .simultaneousGesture(TapGesture().onEnded { tapped += 1 }) }
                    }
                }.padding()
            }
            .background(Paper()).navigationTitle("Who's who (\(shown.count))").ropDestinations()
        }
    }
}

struct CharacterDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let c = model.character(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HeroHeader(key: "chars/\(c.id)", image: Pics.character(c.id), title: c.name, subtitle: c.role, credit: Credits.forFile("chars/\(c.id).jpg"), height: 360, portrait: true)
                    FlowChips {
                        Chip(text: c.people, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people))
                        if !c.group.isEmpty { Chip(text: c.group, tint: Theme.violet) }
                    }
                    if !c.actor.isEmpty {
                        HStack(spacing: 10) {
                            if let a = Pics.character(c.id) {
                                PicView(key: "actor/\(c.id)", fallback: a, faces: true).frame(width: 44, height: 44).clipShape(Circle())
                                    .overlay(Circle().strokeBorder(Theme.goldLight, lineWidth: 1))
                            } else { Image(systemName: "theatermasks").foregroundStyle(Theme.gold).frame(width: 44) }
                            VStack(alignment: .leading, spacing: 0) {
                                Text("Played by").font(.caption).foregroundStyle(Theme.soft)
                                Text(c.actor).font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink)
                            }
                        }.accessibilityElement(children: .combine)
                    }
                    if !c.aka.isEmpty { Text("Also called: " + c.aka.joined(separator: ", ")).font(.subheadline).foregroundStyle(Theme.soft) }
                    LinkedText(c.who, except: .character(c.id)).font(.body).foregroundStyle(Theme.ink)
                    SpoilerBox(text: c.spoiler, except: .character(c.id))
                    HStack { JourneyButton(id: c.id); MyPictureButton(key: "chars/\(c.id)") }
                    LookalikeWarning(id: c.id)
                    ConnectionWeb(id: c.id)
                    if !c.relations.isEmpty {
                        SectionTitle("Connected to", Theme.violet)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                            ForEach(c.relations, id: \.self) { r in
                                if let o = model.character(r.id) {
                                    NavigationLink(value: Route.character(o.id)) {
                                        HStack(spacing: 8) { Portrait(name: o.name, people: o.people, size: 44, id: o.id)
                                            VStack(alignment: .leading) { Text(o.name).font(.subheadline.weight(.semibold)); Text(r.how).font(.caption).foregroundStyle(Theme.soft) }
                                            Spacer(minLength: 0) }
                                            .padding(8).parchmentCard()
                                    }.buttonStyle(.plain).foregroundStyle(Theme.ink)
                                }
                            }
                        }
                    }
                    let places = c.places.compactMap { model.place($0) }
                    if !places.isEmpty {
                        SectionTitle("Places", Theme.forest)
                        FlowChips { ForEach(places) { p in NavigationLink(value: Route.place(p.id)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) } }
                    }
                    let eps = model.episodes(of: c.id)
                    if !eps.isEmpty {
                        SectionTitle("Seen in (\(eps.count))", Theme.gold)
                        FlowChips { ForEach(eps) { e in NavigationLink(value: Route.episode(e.id)) { Chip(text: "S\(e.season)·E\(e.number) \(e.title)", tint: Theme.gold) }.buttonStyle(.plain) } }
                    }
                }.padding().frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Paper()).navigationTitle(c.name).navigationBarTitleDisplayMode(.inline)
            .onAppear { model.lastViewed = c.name }
        }
    }
}

/// A character as a tall picture card: the actor's photo (or the drawn badge), name and role over a dark fade.
struct PersonCard: View {
    let c: Character
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if Pics.hasCharacter(c.id) {
                PicView(key: "chars/\(c.id)", fallback: Pics.character(c.id), alignment: .top, faces: true)
            } else {
                ZStack { LinearGradient(colors: [Theme.tint(for: c.people).opacity(0.55), Theme.night], startPoint: .top, endPoint: .bottom)
                    Portrait(name: c.name, people: c.people, size: 84).offset(y: -24) }
            }
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .init(x: 0.5, y: 0.45), endPoint: .bottom)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.name).font(.system(.headline, design: .serif)).foregroundStyle(.white).lineLimit(2)
                Text(c.role).font(.caption).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
            }.padding(10)
        }
        .frame(height: 210).frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.tint(for: c.people).opacity(0.8), lineWidth: 1.2))
        .overlay(alignment: .topTrailing) {
            Image(systemName: Theme.symbol(for: c.people)).font(.caption.weight(.bold)).foregroundStyle(.white)
                .frame(width: 26, height: 26).background(Theme.tint(for: c.people), in: Circle()).padding(8)
        }
        .shadow(color: .black.opacity(0.25), radius: 5, y: 3)
    }
}
