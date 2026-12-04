import SwiftUI
import RopCore

/// "Guess what happens": a question appears when he has watched up to its point, and the answer unlocks when he is past the answer's episode.
struct PredictionsView: View {
    @EnvironmentObject var model: AppModel
    func idx(_ id: String) -> Int { model.index(of: id) ?? Int.max }
    var body: some View {
        RopStack {
            Group {
                if let now = model.nowIndex {
                    let asked = model.lib.predictions.filter { idx($0.askAt) <= now }.sorted { (idx($0.askAt), $0.id) < (idx($1.askAt), $1.id) }
                    let open = asked.filter { idx($0.revealAfter) > now }
                    let ready = asked.filter { idx($0.revealAfter) <= now }
                    let later = model.lib.predictions.count - asked.count
                    let rated = ready.compactMap { model.guess(for: $0.id)?.rating }
                    List {
                        Section { ArtBanner(kind: .predictions, title: "What happens next?", subtitle: "Guess now, check when you have watched on") }.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                        if !rated.isEmpty { Section { Label("You nailed \(rated.filter { $0 == 2 }.count), came close on \(rated.filter { $0 == 1 }.count), missed \(rated.filter { $0 == 0 }.count).", systemImage: "chart.bar").foregroundStyle(Theme.indigo) } }
                        if !open.isEmpty { Section("Make your guess") { ForEach(open) { PredictionCard(p: $0, now: now) } } }
                        if !ready.isEmpty { Section("Answers ready") { ForEach(ready.reversed()) { PredictionCard(p: $0, now: now) } } }
                        if open.isEmpty && ready.isEmpty { Section { EmptyArt(kind: .predictions, headline: "Nothing to guess yet", text: "Watch a little further and a question appears here.") }.listRowBackground(Color.clear) }
                        if later > 0 { Section { Label("\(later) more moments are waiting further on in the series.", systemImage: "lock").foregroundStyle(Theme.soft).font(.footnote) } }
                    }
                } else { NeedProgress() }
            }
            .scrollContentBackground(.hidden).background(Paper())
            .navigationTitle("Predictions").ropDestinations()
        }
    }
}

struct PredictionCard: View {
    @EnvironmentObject var model: AppModel
    let p: Prediction
    let now: Int
    @State private var text = ""
    @State private var hintsShown = 0
    var revealed: Bool { (model.index(of: p.revealAfter) ?? Int.max) <= now }
    var g: Guess? { model.guess(for: p.id) }
    func epName(_ id: String) -> String { model.lib.episodes.first { $0.id == id }.map { "Season \($0.season) · Episode \($0.number)" } ?? id }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Chip(text: "After \(epName(p.askAt))", symbol: "clock", tint: Theme.indigo); Spacer() }
            Text(p.title).font(.headline).foregroundStyle(Theme.indigo)
            LinkedText(p.setup).font(.subheadline).foregroundStyle(Theme.ink)
            LinkedText(p.question).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
            if !revealed {
                ForEach(Array(p.hints.prefix(hintsShown).enumerated()), id: \.offset) { _, h in Label { LinkedText(h) } icon: { Image(systemName: "lightbulb") }.font(.footnote).foregroundStyle(Theme.soft) }
                if hintsShown < p.hints.count { Button { hintsShown += 1 } label: { Label("Give me a hint", systemImage: "lightbulb") }.font(.footnote).buttonStyle(.bordered).tint(Theme.indigo) }
                TextField("My guess…", text: $text, axis: .vertical).lineLimit(2...5).padding(10).background(Theme.card, in: RoundedRectangle(cornerRadius: 10)).accessibilityIdentifier("guess-\(p.id)")
                HStack {
                    Button { model.save(Guess(id: p.id, text: text.trimmingCharacters(in: .whitespacesAndNewlines), rating: g?.rating)) } label: { Label("Save my guess", systemImage: "square.and.arrow.down") }
                        .buttonStyle(.borderedProminent).tint(Theme.indigo).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if g != nil && g?.text == text.trimmingCharacters(in: .whitespacesAndNewlines) { Label("Saved", systemImage: "checkmark").font(.footnote).foregroundStyle(Theme.forest) }
                }
                Label("The answer unlocks when you have watched \(epName(p.revealAfter)).", systemImage: "lock").font(.footnote).foregroundStyle(Theme.soft)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("My guess").font(.caption.weight(.semibold)).foregroundStyle(Theme.soft)
                    Text(g?.text.isEmpty == false ? g!.text : "I did not write a guess.").foregroundStyle(Theme.ink)
                    Text("What happened — \(epName(p.answerEpisode))").font(.caption.weight(.semibold)).foregroundStyle(Theme.indigo)
                    LinkedText(p.answer).foregroundStyle(Theme.ink)
                    let people = p.who.compactMap { model.lib.character($0) }
                    if !people.isEmpty { FlowChips { ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { Chip(text: c.name, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people)) }.buttonStyle(.plain) } } }
                    HStack {
                        ForEach([(2, "Nailed it", "star.fill"), (1, "Close", "circle.lefthalf.filled"), (0, "Missed", "xmark")], id: \.0) { r in
                            Button { model.save(Guess(id: p.id, text: g?.text ?? "", rating: r.0)) } label: { Label(r.1, systemImage: r.2).font(.footnote) }
                                .buttonStyle(.bordered).tint(g?.rating == r.0 ? Theme.indigo : Theme.soft)
                        }
                    }
                }.padding(10).background(Theme.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
            }
        }.padding(.vertical, 4)
        .onAppear { text = g?.text ?? "" }
    }
}
