import SwiftUI
import RopCore

struct SearchView: View {
    @EnvironmentObject var model: AppModel
    var metOnly = false
    @State private var q: String
    init(metOnly: Bool = false, initial: String = "") { self.metOnly = metOnly; _q = State(initialValue: initial) }
    @FocusState private var focus: Bool
    var hits: [Search.Hit] { Search.run(q, in: metOnly ? Library(characters: model.metCharacters, places: model.metPlaces, episodes: []) : Library(characters: model.characters, places: model.places, episodes: model.episodes)) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.blue)
                    TextField(metOnly ? "First letters of the name you just heard" : "A character, a place or an episode", text: $q).font(.title3).focused($focus).autocorrectionDisabled().textInputAutocapitalization(.never).accessibilityIdentifier("searchField")
                    if !q.isEmpty { Button { q = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.soft) } }
                }.padding(12).background(Theme.card, in: RoundedRectangle(cornerRadius: 12)).padding()
                if metOnly && model.nowIndex == nil {
                    NeedProgress()
                } else if q.trimmingCharacters(in: .whitespaces).isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "text.magnifyingglass").font(.system(size: 44)).foregroundStyle(Theme.blue)
                        Text(metOnly ? "Only people and places you have met so far." : "Type a name you just heard.").font(.title3).foregroundStyle(Theme.ink)
                        Text("Other names and the actor's name work too — for example Morfydd, Galadriel or Eregion.").font(.subheadline).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
                    }.padding(30).frame(maxHeight: .infinity, alignment: .top)
                } else if hits.isEmpty {
                    Text("Nothing found for “\(q)”.").foregroundStyle(Theme.soft).padding().frame(maxHeight: .infinity, alignment: .top)
                } else {
                    List(hits) { h in
                        switch h {
                        case .character(let c): NavigationLink(value: Route.character(c.id)) { HStack(spacing: 10) { Portrait(name: c.name, people: c.people, size: 46, id: c.id); VStack(alignment: .leading) { Text(c.name).font(.headline); Text(c.role).font(.footnote).foregroundStyle(Theme.soft) } } }
                        case .place(let p): NavigationLink(value: Route.place(p.id)) { HStack(spacing: 10) { Image(systemName: Theme.symbol(forKind: p.kind)).foregroundStyle(Theme.tint(forKind: p.kind)).frame(width: 42); VStack(alignment: .leading) { Text(p.name).font(.headline); Text(p.kind).font(.footnote).foregroundStyle(Theme.soft) } } }
                        case .episode(let e): NavigationLink(value: Route.episode(e.id)) { HStack(spacing: 10) { Image(systemName: "tv").foregroundStyle(Theme.gold).frame(width: 42); VStack(alignment: .leading) { Text(e.title).font(.headline); Text("Season \(e.season) · Episode \(e.number)").font(.footnote).foregroundStyle(Theme.soft) } } }
                        }
                    }.listStyle(.plain)
                }
            }
            .background(Paper()).navigationTitle(metOnly ? "Who was that?" : "Search").navigationBarTitleDisplayMode(.inline).ropDestinations()
            .onAppear { focus = true }
        }
    }
}
