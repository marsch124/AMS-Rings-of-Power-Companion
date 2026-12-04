import SwiftUI
import RopCore

struct FamiliesView: View {
    @EnvironmentObject var model: AppModel
    var shown: [Family] { model.lib.families.filter { model.isVisible(episode: $0.unlockAt) || $0.unlockAt.isEmpty } }
    var body: some View {
        NavigationStack {
            List(shown) { f in
                NavigationLink { FamilyDetail(family: f) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(f.name).font(.headline).foregroundStyle(Theme.violet)
                        Text(f.intro).font(.subheadline).foregroundStyle(Theme.soft).lineLimit(2)
                    }.padding(.vertical, 4)
                }.accessibilityIdentifier("family-\(f.id)")
            }
            .overlay { if shown.isEmpty { Text("No families yet.").foregroundStyle(Theme.soft) } }
            .navigationTitle("Families").ropDestinations()
        }
    }
}

struct FamilyDetail: View {
    @EnvironmentObject var model: AppModel
    let family: Family
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(family.intro).foregroundStyle(Theme.ink)
                SpoilerBox(text: family.spoiler)
                ForEach(Array(family.gens.enumerated()), id: \.offset) { i, g in
                    let people = g.compactMap { model.character($0) }
                    if !people.isEmpty {
                        if i > 0 { Image(systemName: "arrow.down").foregroundStyle(Theme.soft).frame(maxWidth: .infinity) }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                            ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { CharacterTile(c: c) }.buttonStyle(.plain) }
                        }
                    }
                }
                let links = family.links.filter { model.character($0.from) != nil && model.character($0.to) != nil }
                if !links.isEmpty {
                    Text("How they are connected").font(.title3.weight(.bold)).foregroundStyle(Theme.violet)
                    ForEach(links, id: \.self) { l in
                        HStack(spacing: 8) {
                            Text(model.character(l.from)?.name ?? "").fontWeight(.semibold)
                            Text(l.how).foregroundStyle(Theme.violet)
                            Text(model.character(l.to)?.name ?? "").fontWeight(.semibold)
                            Spacer()
                        }.font(.subheadline).foregroundStyle(Theme.ink).padding(8).background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }.padding().frame(maxWidth: 820, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Theme.paper).navigationTitle(family.name).navigationBarTitleDisplayMode(.large)
    }
}
