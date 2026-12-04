import SwiftUI
import PhotosUI
import RopCore

// MARK: - Episodes: last time on, story per season, names to learn

extension AppModel {
    /// Index of the first episode he has NOT finished: the cutoff for everything "so far".
    var watchedCut: Int? {
        guard let n = nextToWatch, let i = index(of: n.episodeID), nowIndex != nil || bookmark != nil else { return nil }
        return (n.seconds == nil && markForCard?.episodeID == n.episodeID && markForCard?.seconds == 0) ? i + 1 : i
    }
}

/// "Last time on…": the recap of the episode just before the one he watches next.
struct LastTimeCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        if let cut = model.watchedCut, let l = model.lib.lastTimeOn(before: cut), model.isVisible(episode: l.episode.id) {
            DisclosureGroup {
                Text(l.text).font(.subheadline).foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
            } label: {
                Label("Last time on… (S\(l.episode.season) · E\(l.episode.number))", systemImage: "backward.end").font(.system(.headline, design: .serif)).foregroundStyle(Theme.gold)
            }.tint(Theme.gold).padding(12).parchmentCard().accessibilityIdentifier("lastTime")
        }
    }
}

/// "Story so far" by season: each season opens to one sentence per episode he has watched.
struct StorySoFarBySeason: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        let lines = model.storySoFar
        if !lines.isEmpty {
            let seasons = Array(Set(lines.map(\.season))).sorted()
            VStack(alignment: .leading, spacing: 6) {
                SectionTitle("Story so far", Theme.gold)
                ForEach(seasons, id: \.self) { s in
                    let mine = lines.filter { $0.season == s }
                    DisclosureGroup(isExpanded: Binding(get: { open.contains(s) != (s == seasons.last) }, set: { _ in if open.contains(s) { open.remove(s) } else { open.insert(s) } })) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(mine) { l in
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("E\(l.number) · \(l.title)").font(.caption.weight(.semibold)).foregroundStyle(Theme.violet)
                                    Text(l.sentence).font(.subheadline).foregroundStyle(Theme.ink)
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
                    } label: { Text("Season \(s) · \(mine.count) \(mine.count == 1 ? "episode" : "episodes")").font(.system(.headline, design: .serif)).foregroundStyle(Theme.gold) }
                    .tint(Theme.gold).accessibilityIdentifier("storySeason-\(s)")
                }
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
            .accessibilityElement(children: .contain).accessibilityIdentifier("storySoFar")
        }
    }
    @State private var open: Set<Int> = []
}

/// Flash cards for the people he met most recently. Tap a card to see who they are.
struct NamesToLearn: View {
    @EnvironmentObject var model: AppModel
    @State private var flipped: Set<String> = []
    var body: some View {
        if let now = model.nowIndex {
            let people = model.lib.namesToLearn(now: now).filter { model.character($0.id) != nil }
            if !people.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    SectionTitle("Names to learn", Theme.violet)
                    Text("The people you met most recently. Tap a card to check who it is.").font(.footnote).foregroundStyle(Theme.soft)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(people) { c in
                                Button { withAnimation(.snappy) { if flipped.contains(c.id) { flipped.remove(c.id) } else { flipped.insert(c.id) } } } label: {
                                    VStack(spacing: 6) {
                                        if flipped.contains(c.id) {
                                            Text(c.name).font(.system(.subheadline, design: .serif).weight(.bold)).foregroundStyle(Theme.ink)
                                            Text(c.role).font(.caption).foregroundStyle(Theme.soft).multilineTextAlignment(.center).lineLimit(3)
                                        } else {
                                            Portrait(name: "?", people: c.people, size: 72, id: c.id)
                                            Text("Who is this?").font(.caption.weight(.semibold)).foregroundStyle(Theme.violet)
                                        }
                                    }.frame(width: 140, height: 140).padding(8).parchmentCard()
                                }.buttonStyle(.plain).accessibilityIdentifier("flash-\(c.id)")
                                .accessibilityLabel(flipped.contains(c.id) ? "\(c.name), \(c.role)" : "Flash card: who is this? Tap to see.")
                            }
                        }.padding(.vertical, 2)
                    }
                }
            }
        }
    }
}

// MARK: - Person page: lookalikes, web of connections, journey

struct LookalikeWarning: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        let others = model.lib.lookalikes(of: id, now: model.nowIndex, met: { model.character($0) != nil && (model.index(of: model.lib.character($0)?.firstSeen ?? "") ?? Int.max) <= (model.nowIndex ?? -1) })
        if !others.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Not to be confused with", systemImage: "exclamationmark.triangle").font(.system(.headline, design: .serif)).foregroundStyle(Theme.amber)
                ForEach(others, id: \.other.id) { o in
                    NavigationLink(value: Route.character(o.other.id)) {
                        HStack(spacing: 8) { Portrait(name: o.other.name, people: o.other.people, size: 36, id: o.other.id)
                            VStack(alignment: .leading, spacing: 0) { Text(o.other.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink); Text(o.note).font(.caption).foregroundStyle(Theme.soft) }
                            Spacer(minLength: 0) }
                    }.buttonStyle(.plain)
                }
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(Theme.amber.opacity(0.12), in: RoundedRectangle(cornerRadius: 12)).accessibilityIdentifier("lookalikes")
        }
    }
}

/// A small web: the person in the middle, the people he has met who are connected to them around.
struct ConnectionWeb: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        let list = Array(model.lib.connections(of: id, met: { model.character($0) != nil }).prefix(8))
        if list.count >= 2, let me = model.character(id) {
            GeometryReader { g in
                let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2), rx = g.size.width / 2 - 52, ry = g.size.height / 2 - 40
                ZStack {
                    ForEach(Array(list.enumerated()), id: \.offset) { i, p in
                        let a = Double(i) / Double(list.count) * 2 * .pi - .pi / 2
                        let pt = CGPoint(x: c.x + cos(a) * rx, y: c.y + sin(a) * ry)
                        Path { $0.move(to: c); $0.addLine(to: pt) }.stroke(Theme.goldLight.opacity(0.8), lineWidth: 1.5)
                        Text(p.1).font(.system(size: 10, design: .serif)).foregroundStyle(Theme.soft).padding(.horizontal, 4).background(Theme.paper.opacity(0.9), in: Capsule())
                            .position(x: (c.x + pt.x) / 2, y: (c.y + pt.y) / 2)
                        NavigationLink(value: Route.character(p.0.id)) {
                            VStack(spacing: 1) { Portrait(name: p.0.name, people: p.0.people, size: 44, id: p.0.id); Text(p.0.name.split(separator: " ").first.map(String.init) ?? "").font(.caption2).foregroundStyle(Theme.ink) }
                        }.buttonStyle(.plain).position(pt)
                    }
                    Portrait(name: me.name, people: me.people, size: 58, id: me.id).position(c)
                }
            }.frame(height: 300).padding(8).parchmentCard().accessibilityElement(children: .contain).accessibilityIdentifier("connectionWeb")
        }
    }
}

struct JourneyButton: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if !model.lib.journey(of: id, upTo: model.nowIndex ?? model.limit).isEmpty {
            Button { model.showJourney(id) } label: { Label("Journey on the map", systemImage: "point.topleft.down.to.point.bottomright.curvepath") }
                .buttonStyle(.bordered).tint(Theme.forest).accessibilityIdentifier("journeyOnMap")
        }
    }
}

// MARK: - Place page: who is here now, distances

struct WhoIsHere: View {
    @EnvironmentObject var model: AppModel
    let placeID: String
    var body: some View {
        if let now = model.nowIndex {
            let here = model.lib.whoIsHere(placeID, now: now).filter { model.character($0.id) != nil }
            if !here.isEmpty {
                SectionTitle("Last seen here", Theme.violet)
                Text("Their latest listed scene, up to where you are, was here.").font(.footnote).foregroundStyle(Theme.soft)
                FlowChips { ForEach(here) { c in NavigationLink(value: Route.character(c.id)) { Chip(text: c.name, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people)) }.buttonStyle(.plain) } }
            }
        }
    }
}

struct TravelFrom: View {
    @EnvironmentObject var model: AppModel
    let place: Place
    @State private var other: String?
    var body: some View {
        let options = model.places.filter { $0.id != place.id && $0.id != "middle-earth" && !["Region", "Realm", "Sea"].contains($0.kind) }
        if !options.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                SectionTitle("How far is it?", Theme.forest)
                Picker("To", selection: $other) {
                    Text("Choose a place…").tag(String?.none)
                    ForEach(options) { Text($0.name).tag(String?.some($0.id)) }
                }.pickerStyle(.menu).accessibilityIdentifier("travelPick")
                if let o = other.flatMap({ model.place($0) }) { TravelLine(a: place, b: o) }
            }
        }
    }
}

struct TravelLine: View {
    let a: Place, b: Place
    var body: some View {
        let d = Travel.days(a, b), m = Travel.miles(a, b)
        VStack(alignment: .leading, spacing: 2) {
            Text("\(a.name) to \(b.name): about \(m) miles").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
            Text("About \(d.foot) days on foot, or \(d.ship) by ship.").font(.subheadline).foregroundStyle(Theme.forest)
            Text("A rough guess from the drawn map, not from the series.").font(.caption).foregroundStyle(Theme.soft)
        }.accessibilityElement(children: .combine).accessibilityIdentifier("travelLine")
    }
}

// MARK: - Rings and the fallen

struct LoreView: View {
    @EnvironmentObject var model: AppModel
    @State private var tab = "Rings"
    var body: some View {
        NavigationStack {
            Group {
                if let now = model.nowIndex {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Picker("Show", selection: $tab) { Text("Rings and swords").tag("Rings"); Text("The fallen").tag("Fallen") }.pickerStyle(.segmented).accessibilityIdentifier("loreTab")
                            let end = (model.watchedCut ?? now + 1) - 1  // only episodes he has finished
                            if tab == "Rings" { rings(end) } else { fallen(end) }
                        }.padding().frame(maxWidth: 760, alignment: .leading).frame(maxWidth: .infinity)
                    }
                } else { NeedProgress() }
            }
            .background(Paper()).navigationTitle("Rings and the fallen").ropDestinations()
        }
    }
    @ViewBuilder func rings(_ now: Int) -> some View {
        let list = model.lib.visibleRings(now: now)
        Text("Where each ring and sword is at the end of the episode you are up to.").font(.footnote).foregroundStyle(Theme.soft)
        if list.isEmpty { Text("Nothing to track yet.").foregroundStyle(Theme.soft) }
        ForEach(list) { r in
            let st = model.lib.ringState(r, now: now)
            VStack(alignment: .leading, spacing: 5) {
                HStack { Image(systemName: "circle.circle").foregroundStyle(Theme.gold); Text(r.name).font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink); Spacer(); Chip(text: r.kind, tint: Theme.gold) }
                Text(r.blurb).font(.subheadline).foregroundStyle(Theme.soft)
                if let st {
                    Label(st.note, systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(Theme.ink)
                    FlowChips {
                        if let h = model.character(st.holder) { NavigationLink(value: Route.character(h.id)) { Chip(text: "Held by \(h.name)", symbol: Theme.symbol(for: h.people), tint: Theme.tint(for: h.people)) }.buttonStyle(.plain) }
                        if let p = model.place(st.place) { NavigationLink(value: Route.place(p.id)) { Chip(text: p.name, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)) }.buttonStyle(.plain) }
                    }
                } else { Text("Where it is has not been shown yet.").font(.footnote).foregroundStyle(Theme.soft) }
            }.padding(12).frame(maxWidth: .infinity, alignment: .leading).parchmentCard().accessibilityIdentifier("ring-\(r.id)")
        }
    }
    @ViewBuilder func fallen(_ now: Int) -> some View {
        let list = model.lib.fallen(now: now).filter { model.character($0.character) != nil }
        Text("Those who have died on screen so far. Nothing later is shown.").font(.footnote).foregroundStyle(Theme.soft)
        if list.isEmpty { Text("No one yet.").foregroundStyle(Theme.soft) }
        ForEach(list) { d in
            if let c = model.character(d.character), let e = model.episode(d.episode) {
                NavigationLink(value: Route.character(c.id)) {
                    HStack(spacing: 10) {
                        Portrait(name: c.name, people: c.people, size: 46, id: c.id).saturation(0.4)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                            Text(d.how).font(.caption).foregroundStyle(Theme.soft)
                            Text("S\(e.season) · E\(e.number) · \(e.title)").font(.caption2).foregroundStyle(Theme.gold)
                        }
                        Spacer(minLength: 0)
                    }.padding(8).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
                }.buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Pairs (in Families)

struct PairsList: View {
    @EnvironmentObject var model: AppModel
    @State private var kind = "All"
    static let kinds = ["All", "friends", "allies", "couple", "family", "enemies"]
    static func symbol(_ k: String) -> String { ["friends": "person.2", "allies": "hands.sparkles", "couple": "heart.circle", "family": "figure.2.and.child.holdinghands", "enemies": "bolt"][k] ?? "link" }
    var body: some View {
        if let now = model.nowIndex {
            let all = model.lib.visiblePairs(now: now, met: { model.character($0) != nil })
            let list = kind == "All" ? all : all.filter { $0.kind == kind }
            VStack(alignment: .leading, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) { HStack {
                    ForEach(Self.kinds, id: \.self) { k in Button { kind = k } label: { Chip(text: k.capitalized, symbol: k == "All" ? nil : Self.symbol(k), tint: kind == k ? Theme.violet : Theme.soft) }.buttonStyle(.plain) }
                } }
                if list.isEmpty { Text("No pairs of this kind yet.").foregroundStyle(Theme.soft) }
                ForEach(list) { p in
                    if let a = model.character(p.a), let b = model.character(p.b) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                NavigationLink(value: Route.character(a.id)) { Portrait(name: a.name, people: a.people, size: 44, id: a.id) }.buttonStyle(.plain)
                                Image(systemName: Self.symbol(p.kind)).foregroundStyle(Theme.violet)
                                NavigationLink(value: Route.character(b.id)) { Portrait(name: b.name, people: b.people, size: 44, id: b.id) }.buttonStyle(.plain)
                                VStack(alignment: .leading, spacing: 0) { Text("\(a.name) and \(b.name)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink); Text(p.kind.capitalized).font(.caption).foregroundStyle(Theme.violet) }
                                Spacer(minLength: 0)
                            }
                            Text(p.how).font(.footnote).foregroundStyle(Theme.soft)
                        }.padding(10).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
                    }
                }
            }
        } else { NeedProgress() }
    }
}

// MARK: - My theories

struct TheoriesView: View {
    @EnvironmentObject var model: AppModel
    @State private var adding = false
    @State private var editing: Theory?
    var body: some View {
        NavigationStack {
            List {
                Section { Button { adding = true } label: { Label("Add theory", systemImage: "plus") }.buttonStyle(MainButtonStyleRose()).listRowInsets(EdgeInsets()).listRowBackground(Color.clear).accessibilityIdentifier("addTheory") }
                if model.theories.isEmpty { Section { Text("Write what you think is going on. Come back later and mark it right, close or wrong.").font(.subheadline).foregroundStyle(Theme.soft) }.listRowBackground(Color.clear) }
                ForEach(model.theories) { t in
                    Button { editing = t } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(model.lib.episodes.first { $0.id == t.episodeID }.map { "Written at S\($0.season) · E\($0.number)" } ?? "").font(.caption).foregroundStyle(Theme.soft)
                                Spacer()
                                Chip(text: ["Wrong", "Close", "Right"][safe: t.verdict ?? -1] ?? "Open", symbol: ["xmark", "circle.lefthalf.filled", "star.fill"][safe: t.verdict ?? -1] ?? "hourglass", tint: t.verdict == nil ? Theme.soft : (t.verdict == 2 ? Theme.forest : (t.verdict == 1 ? Theme.amber : Theme.rust)))
                            }
                            Text(t.text).foregroundStyle(Theme.ink)
                        }
                    }.swipeActions { Button(role: .destructive) { model.remove(t) } label: { Label("Remove", systemImage: "minus.circle") } }
                }
            }
            .scrollContentBackground(.hidden).background(Paper()).navigationTitle("My theories").ropDestinations()
            .sheet(isPresented: $adding) { TheoryEditor(theory: Theory(text: "", episodeID: model.nowIndex.map { model.lib.episodes[$0].id } ?? model.allEpisodes.first?.id ?? ""), isNew: true) }
            .sheet(item: $editing) { TheoryEditor(theory: $0, isNew: false) }
        }
    }
}
extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }

struct TheoryEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var theory: Theory
    let isNew: Bool
    var body: some View {
        NavigationStack {
            Form {
                Section("My theory") { TextEditor(text: $theory.text).frame(minHeight: 120).accessibilityIdentifier("theoryText") }
                Picker("Written at", selection: $theory.episodeID) { ForEach(model.allEpisodes.filter { model.isVisible(episode: $0.id) || $0.id == theory.episodeID }) { e in Text("S\(e.season) · E\(e.number) · \(e.title)").tag(e.id) } }
                Section("How did it turn out?") {
                    Picker("Verdict", selection: $theory.verdict) { Text("Still open").tag(Int?.none); Text("Right").tag(Int?.some(2)); Text("Close").tag(Int?.some(1)); Text("Wrong").tag(Int?.some(0)) }.pickerStyle(.segmented)
                }
                if !isNew { Button("Remove theory", role: .destructive) { model.remove(theory); dismiss() } }
            }
            .navigationTitle(isNew ? "New theory" : "Theory").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { model.save(theory); dismiss() }.disabled(theory.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).accessibilityIdentifier("theorySave") }
            }
        }
    }
}

// MARK: - Quiz: questions to try again

struct RetryCard: View {
    @EnvironmentObject var model: AppModel
    var onPlay: ([Question]) -> Void
    var body: some View {
        let due = model.retriesDue
        if !due.isEmpty {
            Button { onPlay(due.map(\.question)) } label: { Label("Try again: \(due.count) \(due.count == 1 ? "question" : "questions") you missed", systemImage: "arrow.counterclockwise") }
                .buttonStyle(AmberButtonStyle()).accessibilityIdentifier("quizRetry")
        } else if !model.retries.isEmpty {
            Text("\(model.retries.count) missed \(model.retries.count == 1 ? "question comes" : "questions come") back in a few days.").font(.footnote).foregroundStyle(Theme.soft)
        }
    }
}

// MARK: - Share notes

extension AppModel {
    var notesText: String { NotesExport.text(notes: notes, episodes: lib.episodes) }
}

// MARK: - My own pictures

enum MyPics {
    static let dir: URL = { let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("MyPictures", isDirectory: true); try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true); return d }()
    static func file(_ key: String) -> URL { dir.appendingPathComponent(key.replacingOccurrences(of: "/", with: "_") + ".jpg") }
    private static let lock = NSLock()
    private static var names: Set<String>?
    private static let cache = NSCache<NSString, UIImage>()
    private static func fileNames() -> Set<String> {
        lock.lock(); defer { lock.unlock() }
        if let n = names { return n }
        let n = Set((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [])
        names = n; return n
    }
    private static func reset() { lock.lock(); names = nil; lock.unlock(); cache.removeAllObjects() }
    static func has(_ key: String) -> Bool { fileNames().contains(file(key).lastPathComponent) }
    static func image(_ key: String) -> UIImage? {
        guard has(key) else { return nil }
        if let c = cache.object(forKey: key as NSString) { return c }
        guard let i = UIImage(contentsOfFile: file(key).path) else { return nil }
        cache.setObject(i, forKey: key as NSString); return i
    }
    static func save(_ data: Data, _ key: String) { if let i = WikiPics.downsample(data, max: 1400), let j = i.jpegData(compressionQuality: 0.85) { try? j.write(to: file(key)) }; reset() }
    static func remove(_ key: String) { try? FileManager.default.removeItem(at: file(key)); reset() }
}

/// "My picture": pick a photo or screenshot from the library to show for this person or place.
struct MyPictureButton: View {
    @EnvironmentObject var model: AppModel
    let key: String
    @State private var item: PhotosPickerItem?
    var body: some View {
        HStack {
            PhotosPicker(selection: $item, matching: .images) { Label(MyPics.has(key) ? "Change my picture" : "Add my own picture", systemImage: "photo.badge.plus") }
                .buttonStyle(.bordered).tint(Theme.rose).accessibilityIdentifier("myPicture")
            if MyPics.has(key) { Button(role: .destructive) { MyPics.remove(key); Faces.forget(key); model.pictureRev += 1; NotificationCenter.default.post(name: .myPicturesChanged, object: nil) } label: { Label("Remove my picture", systemImage: "minus.circle") }.buttonStyle(.bordered) }
        }
        .onChange(of: item) { _, new in
            guard let new else { return }
            Task { if let d = try? await new.loadTransferable(type: Data.self) { MyPics.save(d, key); Faces.forget(key); model.pictureRev += 1; NotificationCenter.default.post(name: .myPicturesChanged, object: nil) }; item = nil }
        }
    }
}
