import SwiftUI
import RopCore

/// Shown by the screens that need to know where he is in the series.
struct NeedProgress: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "bookmark").font(.system(size: 40)).foregroundStyle(Theme.rose)
            Text("Tell me where you are in the series.").font(.title3).foregroundStyle(Theme.ink)
            Text("Mark where you stopped, and this page shows only what you have seen.").font(.subheadline).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
            BookmarkCard().padding().background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        }.padding(24).frame(maxWidth: 560).frame(maxHeight: .infinity, alignment: .top)
    }
}

/// Who is on screen in the episode he is up to, the most-seen people first.
struct OnScreenView: View {
    @EnvironmentObject var model: AppModel
    @State private var shown: Int?
    var body: some View {
        NavigationStack {
            Group {
                if let now = model.nowIndex {
                    let cur = min(shown ?? now, now)
                    content(cur: cur, now: now)
                } else { NeedProgress() }
            }
            .background(Paper()).navigationTitle("On screen now").ropDestinations()
        }
    }
    func content(cur: Int, now: Int) -> some View {
        let e = model.lib.episodes[cur]
        let counts: [String: Int] = Dictionary(model.lib.episodes.prefix(cur + 1).flatMap { $0.characters }.map { ($0, 1) }, uniquingKeysWith: +)
        let people = e.characters.compactMap { model.lib.character($0) }.sorted { (counts[$0.id] ?? 0, $1.name) > (counts[$1.id] ?? 0, $0.name) }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button { shown = cur - 1 } label: { Image(systemName: "chevron.left") }.disabled(cur == 0).buttonStyle(.bordered)
                    Spacer()
                    VStack(spacing: 2) {
                        Text("Season \(e.season) · Episode \(e.number)").font(.headline).foregroundStyle(Theme.violet)
                        Text(e.title).font(.subheadline).foregroundStyle(Theme.soft)
                    }
                    Spacer()
                    Button { shown = cur + 1 } label: { Image(systemName: "chevron.right") }.disabled(cur >= now).buttonStyle(.bordered)
                }
                OnScreenStrip(index: cur, heading: "Faces, most seen first")
                Text("\(people.count) people. The ones you have seen most come first.").font(.footnote).foregroundStyle(Theme.soft)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 10)], spacing: 10) {
                    ForEach(people) { c in
                        NavigationLink(value: Route.character(c.id)) {
                            HStack(spacing: 8) {
                                CharacterTile(c: c)
                                Text("×\(counts[c.id] ?? 1)").font(.caption.weight(.semibold)).foregroundStyle(Theme.violet)
                            }
                        }.buttonStyle(.plain)
                    }
                }
                SectionTitle("Where it happens", Theme.forest)
                FlowChips { ForEach(e.places, id: \.self) { pid in
                    if let p = model.lib.place(pid) { NavigationLink(value: Route.place(pid)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) }
                } }
            }.padding()
        }
    }
}
