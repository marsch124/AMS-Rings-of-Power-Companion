import SwiftUI
import RopCore

struct FamiliesView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab = "Houses"
    var shown: [Family] { model.lib.families.filter { model.isVisible(episode: $0.unlockAt) || $0.unlockAt.isEmpty } }
    var body: some View {
        RopStack {
            VStack(spacing: 0) {
            Picker("Show", selection: $tab) { Text("Houses").tag("Houses"); Text("Pairs").tag("Pairs") }.pickerStyle(.segmented).padding(.horizontal).padding(.bottom, 6).accessibilityIdentifier("familiesTab")
            if tab == "Pairs" { ScrollView { PairsList().padding().frame(maxWidth: 760).frame(maxWidth: .infinity) } } else {
            List(shown) { f in
                NavigationLink(value: Route.family(f.id)) {
                    HStack(spacing: 12) {
                        Crest(family: f, size: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(f.name).font(.headline).foregroundStyle(Theme.violet)
                            Text(f.intro).font(.subheadline).foregroundStyle(Theme.soft).lineLimit(2)
                        }
                    }.padding(.vertical, 4)
                }.accessibilityIdentifier("family-\(f.id)")
            }
            .scrollContentBackground(.hidden).background(Paper())
            .overlay { if shown.isEmpty { Text("No families yet.").foregroundStyle(Theme.soft) } }
            } }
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
                HStack(spacing: 12) {
                    Button { model.showOnMap(family) } label: {
                        VStack(spacing: 3) { Crest(family: family, size: 54); Text("Show on map").font(.caption2.weight(.semibold)).foregroundStyle(Theme.forest) }.frame(minWidth: 64, minHeight: 44)
                    }.buttonStyle(.plain).accessibilityLabel("Show \(family.name) on the map").accessibilityIdentifier("crest-\(family.id)")
                    LinkedText(family.intro).foregroundStyle(Theme.ink)
                }
                SpoilerBox(text: family.spoiler)
                FamilyTree(family: family)
                let links = family.links.filter { model.character($0.from) != nil && model.character($0.to) != nil }
                if !links.isEmpty {
                    DisclosureGroup { VStack(spacing: 6) {
                    ForEach(links, id: \.self) { l in
                        HStack(spacing: 8) {
                            LinkedText(model.character(l.from)?.name ?? "").fontWeight(.semibold)
                            Text(l.how).foregroundStyle(Theme.violet)
                            LinkedText(model.character(l.to)?.name ?? "").fontWeight(.semibold)
                            Spacer()
                        }.font(.subheadline).foregroundStyle(Theme.ink).padding(8).background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                    } }.padding(.top, 6) } label: { Text("All connections as a list").font(.system(.headline, design: .serif)).foregroundStyle(Theme.violet) }.tint(Theme.violet)
                }
            }.padding().frame(maxWidth: 820, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Paper()).navigationTitle(family.name).navigationBarTitleDisplayMode(.large)
    }
}

/// A family opened by its id (from a link), so the families list can use the same navigation as every other page.
struct FamilyByID: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let f = model.lib.families.first(where: { $0.id == id }) { FamilyDetail(family: f) }
    }
}
