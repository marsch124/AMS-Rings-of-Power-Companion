import SwiftUI
import RopCore

struct CharactersView: View {
    @EnvironmentObject var model: AppModel
    @State private var filter = "All"
    var peoples: [String] { ["All"] + Array(Set(model.lib.characters.map(\.people))).sorted() }
    var shown: [Character] { model.lib.characters.filter { filter == "All" || $0.people == filter } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(peoples, id: \.self) { p in
                            Button { filter = p } label: { Chip(text: p, tint: filter == p ? Theme.violet : Theme.soft).overlay(Capsule().stroke(filter == p ? Theme.violet : .clear, lineWidth: 1.5)) }.buttonStyle(.plain)
                        } }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 10)], spacing: 10) {
                        ForEach(shown) { c in NavigationLink(value: Route.character(c.id)) { CharacterTile(c: c) }.buttonStyle(.plain).accessibilityIdentifier("char-\(c.id)") }
                    }
                }.padding()
            }
            .background(Theme.paper).navigationTitle("Who's who (\(shown.count))").ropDestinations()
        }
    }
}

struct CharacterDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let c = model.lib.character(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 16) {
                        Portrait(name: c.name, people: c.people, size: 96)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(c.role).font(.title3).foregroundStyle(Theme.ink)
                            FlowChips { Chip(text: c.people, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people)); if !c.group.isEmpty { Chip(text: c.group, tint: Theme.violet) } }
                            if !c.actor.isEmpty { Label("Played by \(c.actor)", systemImage: "theatermasks").font(.subheadline).foregroundStyle(Theme.soft) }
                        }
                    }
                    if !c.aka.isEmpty { Text("Also called: " + c.aka.joined(separator: ", ")).font(.subheadline).foregroundStyle(Theme.soft) }
                    Text(c.who).font(.body).foregroundStyle(Theme.ink)
                    SpoilerBox(text: c.spoiler)
                    if !c.relations.isEmpty {
                        Text("Connected to").font(.title3.weight(.bold)).foregroundStyle(Theme.violet)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                            ForEach(c.relations, id: \.self) { r in
                                if let o = model.lib.character(r.id) {
                                    NavigationLink(value: Route.character(o.id)) {
                                        HStack(spacing: 8) { Portrait(name: o.name, people: o.people, size: 40)
                                            VStack(alignment: .leading) { Text(o.name).font(.subheadline.weight(.semibold)); Text(r.how).font(.caption).foregroundStyle(Theme.soft) }
                                            Spacer(minLength: 0) }
                                            .padding(8).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                                    }.buttonStyle(.plain).foregroundStyle(Theme.ink)
                                }
                            }
                        }
                    }
                    let places = c.places.compactMap { model.lib.place($0) }
                    if !places.isEmpty {
                        Text("Places").font(.title3.weight(.bold)).foregroundStyle(Theme.forest)
                        FlowChips { ForEach(places) { p in NavigationLink(value: Route.place(p.id)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) } }
                    }
                    let eps = model.lib.episodes(of: c.id)
                    if !eps.isEmpty {
                        Text("Seen in (\(eps.count))").font(.title3.weight(.bold)).foregroundStyle(Theme.gold)
                        FlowChips { ForEach(eps) { e in NavigationLink(value: Route.episode(e.id)) { Chip(text: "S\(e.season)·E\(e.number) \(e.title)", tint: Theme.gold) }.buttonStyle(.plain) } }
                    }
                }.padding().frame(maxWidth: 820, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Theme.paper).navigationTitle(c.name).navigationBarTitleDisplayMode(.large)
        }
    }
}
