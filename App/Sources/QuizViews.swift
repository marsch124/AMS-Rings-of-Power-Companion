import SwiftUI
import RopCore

struct QuizHome: View {
    @EnvironmentObject var model: AppModel
    @State private var scope: String?
    @State private var topics: Set<QuizTopic> = Set(QuizTopic.allCases)
    @State private var count = 10
    @State private var questions: [Question] = []
    @State private var playing = false

    var limit: Int? {
        let i = scope.flatMap { model.index(of: $0) } ?? model.nowIndex
        guard let i else { return nil }
        if let cap = model.limit { return min(i, cap) }
        return i
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtBanner(kind: .quiz, title: "Test your memory", subtitle: "Questions made only from what you have seen")
                    Text("Questions are made from what you have seen, so nothing is spoiled.").font(.subheadline).foregroundStyle(Theme.soft)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Questions from the episodes up to").font(.headline).foregroundStyle(Theme.amber)
                        Picker("Up to", selection: Binding(get: { scope ?? model.nowIndex.map { model.lib.episodes[$0].id } }, set: { scope = $0 })) {
                            Text("Choose…").tag(String?.none)
                            ForEach(model.episodes) { e in Text("S\(e.season) · E\(e.number) · \(e.title)").tag(String?.some(e.id)) }
                        }.pickerStyle(.menu).accessibilityIdentifier("quizScope")
                        if scope == nil && model.nowIndex != nil { Text("Following your “I stopped at” mark.").font(.footnote).foregroundStyle(Theme.soft) }
                    }
                    Text("Topics").font(.headline).foregroundStyle(Theme.amber)
                    FlowChips {
                        ForEach(QuizTopic.allCases) { t in
                            Button { if topics.contains(t) { if topics.count > 1 { topics.remove(t) } } else { topics.insert(t) } } label: {
                                Chip(text: t.rawValue, symbol: topics.contains(t) ? "checkmark" : nil, tint: topics.contains(t) ? Theme.amber : Theme.soft)
                            }.buttonStyle(.plain)
                        }
                    }
                    Text("Length").font(.headline).foregroundStyle(Theme.amber)
                    Picker("Questions", selection: $count) { ForEach([5, 10, 15], id: \.self) { Text("\($0) questions").tag($0) } }.pickerStyle(.segmented)
                    RetryCard { qs in questions = qs; playing = true }
                    Button { start() } label: { Label("Start quiz", systemImage: "play.fill") }
                        .buttonStyle(AmberButtonStyle()).disabled(limit == nil).accessibilityIdentifier("quizStart")
                    if limit == nil { Text("Choose an episode above, or mark where you stopped.").font(.footnote).foregroundStyle(Theme.rust) }
                    Text("Kinds of question: who is it, which people, which actor, which place, where it happened, who was there, which came first, which episode, true or false.").font(.footnote).foregroundStyle(Theme.soft)
                }.padding().frame(maxWidth: 700, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Paper()).navigationTitle("Quiz")
            .navigationDestination(isPresented: $playing) { QuizPlay(questions: questions, onClose: { playing = false }) }
        }
    }
    func start() {
        guard let l = limit else { return }
        questions = QuizMaker(lib: model.lib, limit: l).make(topics: topics, count: count, seed: UInt64.random(in: 0...UInt64.max))
        playing = !questions.isEmpty
    }
}

struct AmberButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).padding(.vertical, 12).frame(maxWidth: .infinity)
            .background(Color(light: 0xC2571A, dark: 0xB0501A).opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.4), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct QuizPlay: View {
    @EnvironmentObject var model: AppModel
    let questions: [Question]
    var onClose: () -> Void
    @State private var index = 0
    @State private var picked: Int?
    @State private var results: [(Question, Int)] = []
    var done: Bool { index >= questions.count }
    var score: Int { results.filter { $0.0.answer == $0.1 }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if done { result } else { question(questions[index]) }
            }.padding().frame(maxWidth: 700, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Paper()).navigationTitle(done ? "Result" : "Question \(index + 1) of \(questions.count)").navigationBarTitleDisplayMode(.inline)
    }

    func question(_ q: Question) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ProgressView(value: Double(index), total: Double(questions.count)).tint(Theme.amber)
                .sensoryFeedback(trigger: picked) { _, new in guard let n = new else { return nil }; return n == q.answer ? .success : .error }
            Chip(text: q.format, tint: Theme.amber)
            Text(q.prompt).font(.title2.weight(.semibold)).foregroundStyle(Theme.ink)
            if !q.clue.isEmpty { Text(q.clue).font(.body).foregroundStyle(Theme.ink).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 12)) }
            ForEach(Array(q.options.enumerated()), id: \.offset) { i, o in
                Button { if picked == nil { picked = i } } label: {
                    HStack(spacing: 10) { RuneBadge(letter: i < 4 ? ["A", "B", "C", "D"][i] : "\(i + 1)", tint: color(i, q)); Text(o).multilineTextAlignment(.leading); Spacer()
                        if let p = picked { if i == q.answer { Image(systemName: "checkmark.circle.fill") } else if i == p { Image(systemName: "xmark.circle.fill") } } }
                        .font(.body.weight(.medium)).foregroundStyle(color(i, q)).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(fill(i, q), in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain).accessibilityIdentifier("option-\(i)")
            }
            if let p = picked {
                Label(p == q.answer ? "Right!" : "Not quite", systemImage: p == q.answer ? "hand.thumbsup" : "arrow.uturn.right").font(.headline).foregroundStyle(p == q.answer ? Theme.forest : Theme.rust)
                Text(q.explanation).font(.subheadline).foregroundStyle(Theme.ink)
                Button { results.append((q, p)); model.recordQuiz(q, correct: p == q.answer); picked = nil; index += 1 } label: { Label(index + 1 == questions.count ? "See result" : "Next", systemImage: "arrow.right") }.buttonStyle(AmberButtonStyle()).accessibilityIdentifier("quizNext")
            }
        }
    }
    func color(_ i: Int, _ q: Question) -> Color { guard let p = picked else { return Theme.ink }; return i == q.answer ? Theme.forest : (i == p ? Theme.rust : Theme.soft) }
    func fill(_ i: Int, _ q: Question) -> Color { guard let p = picked else { return Theme.card }; return i == q.answer ? Theme.forest.opacity(0.15) : (i == p ? Theme.rust.opacity(0.15) : Theme.card) }

    var result: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(score) of \(results.count) right").font(.largeTitle.weight(.bold)).foregroundStyle(Theme.amber)
            Text(score == results.count ? "Perfect — you know your Middle-earth." : score * 2 >= results.count ? "Well done. A few more to learn." : "Good try. Check the answers below and try again.").foregroundStyle(Theme.ink)
            let misses = results.filter { $0.0.answer != $0.1 }
            if !misses.isEmpty {
                SectionTitle("To remember", Theme.amber)
                ForEach(misses, id: \.0.id) { q, p in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(q.prompt).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                        if !q.clue.isEmpty { Text(q.clue).font(.footnote).foregroundStyle(Theme.soft) }
                        Text("You said: \(q.options[p])").font(.footnote).foregroundStyle(Theme.rust)
                        Text("Right: \(q.options[q.answer])").font(.footnote.weight(.semibold)).foregroundStyle(Theme.forest)
                        Text(q.explanation).font(.footnote).foregroundStyle(Theme.soft)
                    }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            Button { onClose() } label: { Label("Done", systemImage: "checkmark") }.buttonStyle(AmberButtonStyle()).accessibilityIdentifier("quizDone")
        }
    }
}
