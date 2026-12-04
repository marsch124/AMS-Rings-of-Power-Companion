import SwiftUI
import RopCore

// MARK: - Crest and family tree

/// A small heraldic shield.
struct ShieldShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.08))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX + r.width * 0.2, y: r.minY + r.height * 0.08))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.08), control: CGPoint(x: r.maxX - r.width * 0.2, y: r.minY + r.height * 0.08))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY * 0.86))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY), control: CGPoint(x: r.minX, y: r.maxY * 0.86))
        p.closeSubpath()
        return p
    }
}

extension Family {
    /// The people the house is mostly made of, for its crest colour and mark.
    func mainPeople(_ lib: Library) -> String {
        let all = gens.flatMap { $0 }.compactMap { lib.character($0)?.people }
        let counts = Dictionary(all.map { ($0, 1) }, uniquingKeysWith: +)
        return counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? ""
    }
}

/// A house crest: a shield in the colour of its people with their mark on it (an SF Symbol).
struct Crest: View {
    @EnvironmentObject var model: AppModel
    let family: Family
    var size: CGFloat = 44
    var body: some View {
        let people = family.mainPeople(model.lib)
        let tint = Theme.tint(for: people)
        ShieldShape().fill(LinearGradient(colors: [tint, tint.opacity(0.7)], startPoint: .top, endPoint: .bottom))
            .overlay(ShieldShape().strokeBorder(Theme.goldLight, lineWidth: max(1.5, size / 22)))
            .overlay(Image(systemName: Theme.symbol(for: people)).font(.system(size: size * 0.4, weight: .bold)).foregroundStyle(Color(light: 0xFFF6DC, dark: 0xFFF6DC)).offset(y: -size * 0.03))
            .frame(width: size, height: size * 1.12)
            .accessibilityHidden(true)
    }
}

extension ShieldShape: InsettableShape {
    func inset(by amount: CGFloat) -> some InsettableShape { self }
}

private struct NodeFrames: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) { value.merge(nextValue()) { $1 } }
}

/// The family tree: one row per generation, a line for every link between two people.
struct FamilyTree: View {
    @EnvironmentObject var model: AppModel
    @ScaledMetric(relativeTo: .caption) private var nodeWidth: CGFloat = 92
    let family: Family
    var rows: [[Character]] { family.gens.map { $0.compactMap { model.character($0) } }.filter { !$0.isEmpty } }
    var pairs: [(String, String, String)] {
        var seen = Set<String>(), out: [(String, String, String)] = []
        let shown = Set(rows.flatMap { $0.map(\.id) })
        for l in family.links where shown.contains(l.from) && shown.contains(l.to) && l.from != l.to {
            let k = [l.from, l.to].sorted().joined(separator: "|")
            if seen.insert(k).inserted { out.append((l.from, l.to, l.how)) }
        }
        return out
    }
    func node(_ c: Character) -> some View {
        NavigationLink(value: Route.character(c.id)) {
            VStack(spacing: 4) {
                Portrait(name: c.name, people: c.people, size: 56, id: c.id)
                Text(c.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }.frame(width: nodeWidth)
        }.buttonStyle(.plain)
        .anchorPreference(key: NodeFrames.self, value: .bounds) { [c.id: $0] }
        .accessibilityIdentifier("tree-\(c.id)")
    }
    var body: some View {
        let tint = Theme.tint(for: family.mainPeople(model.lib))
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(spacing: 96) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(row) { node($0) }
                    }
                    .overlay(alignment: .leading) {
                        Text(["I", "II", "III", "IV"][min(i, 3)]).font(.system(.headline, design: .serif).weight(.bold)).foregroundStyle(Theme.goldLight)
                            .offset(x: -22, y: -14).accessibilityLabel("Generation \(i + 1)")
                    }
                }
            }
            .padding(.leading, 34).padding(.trailing, 12).padding(.top, 14).padding(.bottom, 40)
            .frame(minWidth: 0)
            .overlayPreferenceValue(NodeFrames.self) { frames in
                GeometryReader { geo in
                    ZStack {
                        ForEach(Array(pairs.enumerated()), id: \.offset) { _, p in
                            if let a = frames[p.0].map({ geo[$0] }), let b = frames[p.1].map({ geo[$0] }) {
                                link(a, b, p.2, tint)
                            }
                        }
                    }
                }.allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .padding(.vertical, 6).background(Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.goldLight.opacity(0.4), lineWidth: 0.8))
    }
    static let kin = ["father", "mother", "son", "daughter", "brother", "sister", "husband", "wife", "married", "cousin", "uncle", "aunt", "grand", "parent", "child", "spouse", "twin", "nephew", "niece", "heir", "king", "queen"]
    @ViewBuilder func link(_ a: CGRect, _ b: CGRect, _ how: String, _ tint: Color) -> some View {
        let sameRow = abs(a.minY - b.minY) < 10
        let up = a.minY < b.minY ? a : b, low = a.minY < b.minY ? b : a
        let isKin = FamilyTree.kin.contains { how.lowercased().contains($0) }
        let style = StrokeStyle(lineWidth: 2, lineCap: .round, dash: isKin ? [] : [5, 4])
        let lx = min(a.midX, b.midX) + 12, rx = max(a.midX, b.midX) - 12
        let start = CGPoint(x: up.midX, y: up.maxY + 1), end = CGPoint(x: low.midX, y: low.minY - 3)
        let depth = 26 + (rx - lx) * 0.16
        let labelAt: CGPoint = sameRow ? CGPoint(x: (lx + rx) / 2, y: a.maxY + 2 + depth / 2) : CGPoint(x: start.x + (end.x - start.x) * 0.7, y: start.y + (end.y - start.y) * 0.7)
        Path { p in
            if sameRow {
                p.move(to: CGPoint(x: lx, y: a.maxY + 1)); p.addQuadCurve(to: CGPoint(x: rx, y: a.maxY + 1), control: CGPoint(x: (lx + rx) / 2, y: a.maxY + 2 + depth))
            } else {
                p.move(to: start); p.addCurve(to: end, control1: CGPoint(x: start.x, y: start.y + 28), control2: CGPoint(x: end.x, y: end.y - 28))
            }
        }.stroke(tint, style: style)
        Text(how).font(.caption2.weight(.semibold)).fontDesign(.serif).foregroundStyle(Theme.ink).fixedSize().padding(.horizontal, 5).padding(.vertical, 1)
            .background(Theme.paper, in: Capsule()).overlay(Capsule().strokeBorder(tint.opacity(0.7), lineWidth: 0.8))
            .position(labelAt)
    }
}

// MARK: - Banners and empty-state art

enum ArtKind { case quiz, notes, predictions }

/// Original drawn art (no pictures from the series): a map crop, a scroll with a quill, a night sky with a rune ring.
struct ArtCanvas: View {
    let kind: ArtKind
    var body: some View {
        switch kind {
        case .quiz:
            ZStack {
                Theme.night
                if let m = Pics.map { Image(uiImage: m).resizable().scaledToFill().scaleEffect(2.6, anchor: UnitPoint(x: 0.34, y: 0.42)).clipped().opacity(0.95) }
                LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
            }
        case .notes:
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [Color(light: 0x3B2430, dark: 0x2A1822), Color(light: 0x20141A, dark: 0x120B0F)]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
                let w = size.width, h = size.height
                let sc = CGRect(x: w * 0.56, y: h * 0.2, width: w * 0.34, height: h * 0.6)
                ctx.fill(Path(roundedRect: sc, cornerRadius: 4), with: .color(Color(light: 0xE9D9B0, dark: 0xD9C79C)))
                for e in [sc.minY, sc.maxY] { ctx.fill(Path(ellipseIn: CGRect(x: sc.minX - 6, y: e - 7, width: sc.width + 12, height: 14)), with: .color(Color(light: 0xC9AE74, dark: 0xB89A62))) }
                for i in 0..<5 { var l = Path(); let y = sc.minY + 14 + CGFloat(i) * sc.height * 0.16; l.move(to: CGPoint(x: sc.minX + 10, y: y)); l.addLine(to: CGPoint(x: sc.maxX - 10 - (i == 4 ? sc.width * 0.4 : 0), y: y)); ctx.stroke(l, with: .color(Color(light: 0x5A3A2A, dark: 0x5A3A2A).opacity(0.8)), lineWidth: 2) }
                var q = Path(); q.move(to: CGPoint(x: w * 0.3, y: h * 0.78)); q.addQuadCurve(to: CGPoint(x: w * 0.52, y: h * 0.22), control: CGPoint(x: w * 0.5, y: h * 0.6))
                q.addQuadCurve(to: CGPoint(x: w * 0.44, y: h * 0.34), control: CGPoint(x: w * 0.38, y: h * 0.24)); q.addQuadCurve(to: CGPoint(x: w * 0.3, y: h * 0.78), control: CGPoint(x: w * 0.4, y: h * 0.55))
                ctx.fill(q, with: .color(Color(light: 0xE59AB9, dark: 0xE59AB9).opacity(0.9)))
                var spine = Path(); spine.move(to: CGPoint(x: w * 0.3, y: h * 0.78)); spine.addLine(to: CGPoint(x: w * 0.5, y: h * 0.26)); ctx.stroke(spine, with: .color(Color(light: 0xFFF6DC, dark: 0xFFF6DC)), lineWidth: 1.5)
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.27, y: h * 0.76, width: 8, height: 8)), with: .color(Theme.goldLight))
            }
        case .predictions:
            Canvas { ctx, size in
                let w = size.width, h = size.height
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [Color(light: 0x2B2F6B, dark: 0x1B1E4A), Color(light: 0x12143A, dark: 0x0A0B24)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                var seed: UInt64 = 7
                func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 1000) / 1000 }
                for _ in 0..<46 { let s = 1 + r() * 2.2; ctx.fill(Path(ellipseIn: CGRect(x: r() * w, y: r() * h, width: s, height: s)), with: .color(.white.opacity(0.4 + r() * 0.5))) }
                let c = CGPoint(x: w * 0.78, y: h * 0.5), rad = min(h * 0.4, 52)
                for k in 0..<36 { let a = Double(k) / 36 * .pi * 2; var t = Path(); t.move(to: CGPoint(x: c.x + cos(a) * rad, y: c.y + sin(a) * rad)); t.addLine(to: CGPoint(x: c.x + cos(a) * (rad + (k % 3 == 0 ? 9 : 4)), y: c.y + sin(a) * (rad + (k % 3 == 0 ? 9 : 4)))); ctx.stroke(t, with: .color(Theme.goldLight.opacity(0.85)), lineWidth: 1.4) }
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2)), with: .color(Theme.goldLight), lineWidth: 1.6)
                var star = Path(); for k in 0..<8 { let a = Double(k) / 8 * .pi * 2 - .pi / 2, rr = k % 2 == 0 ? rad * 0.7 : rad * 0.22; let p = CGPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr); if k == 0 { star.move(to: p) } else { star.addLine(to: p) } }; star.closeSubpath()
                ctx.fill(star, with: .color(Color(light: 0xA3ABEB, dark: 0xA3ABEB).opacity(0.9)))
                ctx.drawLayer { l in
                    l.fill(Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.2, width: 34, height: 34)), with: .color(Color(light: 0xF1E6B8, dark: 0xF1E6B8)))
                    l.blendMode = .destinationOut
                    l.fill(Path(ellipseIn: CGRect(x: w * 0.12 + 11, y: h * 0.2 - 4, width: 32, height: 32)), with: .color(.black))
                }
            }
        }
    }
}

/// A picture banner at the top of Quiz, My notes and Predictions.
struct ArtBanner: View {
    let kind: ArtKind
    let title: String
    let subtitle: String
    var height: CGFloat = 120
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.system(.title2, design: .serif).weight(.bold)).foregroundStyle(.white).shadow(radius: 4)
            Text(subtitle).font(.system(.subheadline, design: .serif)).foregroundStyle(Theme.goldLight)
        }
        .padding(14).padding(.top, 40).frame(maxWidth: .infinity, minHeight: height, alignment: .bottomLeading)
        .background {
            ZStack {
                ArtCanvas(kind: kind).clipped()
                LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.9)], startPoint: UnitPoint(x: 0.5, y: 0.2), endPoint: .bottom)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.goldLight.opacity(0.5), lineWidth: 1))
        .accessibilityElement(children: .ignore).accessibilityLabel("\(title). \(subtitle)").accessibilityAddTraits(.isHeader)
    }
}

/// An invitation instead of an empty page: drawn art, a headline and one line.
struct EmptyArt: View {
    let kind: ArtKind
    let headline: String
    let text: String
    var body: some View {
        VStack(spacing: 10) {
            ArtCanvas(kind: kind).frame(height: 110).clipShape(RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.goldLight.opacity(0.4), lineWidth: 0.8)).accessibilityHidden(true)
            Text(headline).font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink)
            Text(text).font(.subheadline).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 6)
    }
}

/// The rune-style letter in front of a quiz answer.
struct RuneBadge: View {
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 30
    let letter: String
    var tint: Color = Theme.amber
    var body: some View {
        Text(letter).font(.system(.subheadline, design: .serif).weight(.bold)).foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(Circle().fill(tint.opacity(0.12)))
            .overlay(Circle().strokeBorder(Theme.goldLight, lineWidth: 1.5))
            .overlay(Circle().strokeBorder(tint.opacity(0.5), lineWidth: 0.6).padding(3.5))
            .accessibilityHidden(true)
    }
}

// MARK: - Next to watch

/// The first card of Episodes: opens at his stop mark, or the next episode.
struct NextToWatchCard: View {
    @EnvironmentObject var model: AppModel
    /// His stop mark, unless he chose an "up to" episode that differs from it: then that episode counts as the mark.
    var markForCard: Bookmark? {
        if let i = model.nowIndex, model.lib.episodes.indices.contains(i), model.bookmark?.episodeID != model.lib.episodes[i].id {
            return Bookmark(episodeID: model.lib.episodes[i].id, seconds: 0, savedAt: Date(), device: "")
        }
        return model.bookmark
    }
    var body: some View {
        if let n = NextToWatch.pick(episodes: model.lib.episodes, bookmark: markForCard, visible: { model.isVisible(episode: $0) }), let e = model.episode(n.episodeID) {
            let line = n.seconds.map { "Continue at \(Clock.format($0))" } ?? (n.started ? "Up next" : "Start the story here")
            NavigationLink(value: Route.episode(e.id)) {
                ZStack(alignment: .bottomLeading) {
                    let pid = Pics.episodePlace(e)
                    Theme.night
                    PicView(key: "places/\(pid)", fallback: Pics.place(pid))
                    LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.85)], startPoint: .top, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Next to watch", systemImage: "play.circle.fill").font(.system(.caption, design: .serif).weight(.bold)).foregroundStyle(Theme.night)
                            .padding(.horizontal, 10).padding(.vertical, 4).background(Theme.goldLight, in: Capsule())
                        Spacer(minLength: 24)
                        Text("Season \(e.season) · Episode \(e.number)").font(.caption.weight(.semibold)).foregroundStyle(Theme.goldLight)
                        Text(e.title).font(.system(.title2, design: .serif).weight(.bold)).foregroundStyle(.white)
                        Label(line, systemImage: n.seconds == nil ? "forward.fill" : "bookmark.fill").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
                    }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 190).frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.goldLight.opacity(0.6), lineWidth: 1.2))
                .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
            }.buttonStyle(.plain).hoverEffect(.highlight).accessibilityIdentifier("nextToWatch")
            .accessibilityLabel("Next to watch: Season \(e.season), Episode \(e.number), \(e.title). \(line)")
        }
    }
}
