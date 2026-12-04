import SwiftUI
import RopCore

@main
struct RopApp: App {
    @StateObject private var model = AppModel()
    init() {
        // Serif titles (Apple's New York) give the screens the look of the show's title cards.
        func serif(_ style: UIFont.TextStyle, _ weight: UIFont.Weight) -> UIFont {
            let base = UIFont.preferredFont(forTextStyle: style)
            let d = UIFont.systemFont(ofSize: base.pointSize, weight: weight).fontDescriptor.withDesign(.serif) ?? base.fontDescriptor
            return UIFont(descriptor: d, size: base.pointSize)
        }
        let a = UINavigationBarAppearance()
        a.configureWithDefaultBackground()
        a.largeTitleTextAttributes = [.font: serif(.largeTitle, .bold)]
        a.titleTextAttributes = [.font: serif(.headline, .semibold)]
        UINavigationBar.appearance().standardAppearance = a
        UINavigationBar.appearance().scrollEdgeAppearance = a
    }
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(model).tint(Theme.gold).task(priority: .utility) { await WikiPics.prefetchAll() }
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let version: String = {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(v) (\(b))"
    }()
    /// The name shown on the stop mark; iOS hides the real device name, so it can be set in Settings.
    static var deviceName: String {
        get { UserDefaults.standard.string(forKey: "deviceName") ?? UIDevice.current.model }
        set { UserDefaults.standard.set(newValue, forKey: "deviceName") }
    }
    let lib: Library
    /// Finds character and place names inside texts, to make them links (Links.swift).
    let names: NameIndex
    private let store: NoteStore
    @Published var theories: [Theory] = []
    @Published var retries: [Retry] = []
    /// The name of the last person or place he opened: the "Wait, who?" button starts its search with it.
    @Published var lastViewed = ""
    /// A person whose route the map should draw (set from a person page or a face).
    @Published var journeyRequest: String?
    @Published var pictureRev = 0
    @Published var notes: [Note] = []
    @Published var bookmark: Bookmark?
    @Published var progress = SpoilerSetting()
    @Published var guesses: [Guess] = []
    /// The house whose places the map highlights (set from a house page).
    @Published var houseOnMap: String?
    /// Counts every "Show on map" tap, so the tab switches even when the same house is chosen again.
    @Published var mapRequest = 0
    func showOnMap(_ f: Family) { houseOnMap = f.id; mapRequest += 1 }
    init() {
        lib = Library.load(directory: Bundle.main.resourceURL ?? URL(fileURLWithPath: "/"))
        names = NameIndex(lib)
        Pics.pickEpisodePlaces(lib.episodes)
        let demo = CommandLine.arguments.contains("-demo")
        store = NoteStore(backing: demo ? MemoryBacking() : CloudBacking())
        if demo {
            store.saveBookmark(Bookmark(episodeID: "s2e03", seconds: 1450, device: "iPad"))
            store.save(Note(episodeID: "s2e03", seconds: 610, text: "Who is the woman in the grey cloak? Ask about her later."))
            store.save(Note(episodeID: "s1e01", seconds: 95, text: "Galadriel's brother — Finrod. Remember him."))
        }
        reload()
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.reload() } }
    }
    func reload() {
        notes = store.notes().sorted { ($0.episodeID, $0.seconds ?? Int.max, $0.created) < ($1.episodeID, $1.seconds ?? Int.max, $1.created) }
        bookmark = store.bookmark()
        progress = store.progress()
        guesses = store.guesses()
        theories = store.theories().sorted { $0.created > $1.created }
        retries = store.retries()
    }
    func save(_ g: Guess) { store.save(g); reload() }
    func save(_ t: Theory) { store.save(t); reload() }
    func remove(_ t: Theory) { store.remove(t); reload() }
    func recordQuiz(_ q: Question, correct: Bool) { store.record(q, correct: correct); reload() }
    var retriesDue: [Retry] {
        let hidden: [String] = limit == nil ? [] : (lib.characters.filter { character($0.id) == nil }.map(\.name) + lib.places.filter { place($0.id) == nil }.map(\.name))
        return retries.filter { r in
            guard r.due <= Date() else { return false }
            let text = ([r.question.prompt, r.question.clue, r.question.explanation] + r.question.options).joined(separator: " ")
            return !hidden.contains { text.contains($0) }
        }.sorted { $0.due < $1.due }
    }
    func showJourney(_ id: String) { journeyRequest = id; mapRequest += 1 }
    func reached(upTo i: Int) -> Set<String> { Set(lib.places.filter { p in index(of: p.firstSeen).map { $0 <= i } ?? false }.map(\.id)) }
    /// Where he is in the series (chosen episode, else the stop mark), also when hiding is off. nil = not told yet.
    var nowIndex: Int? { progress.current(episodes: lib.episodes, bookmark: bookmark) }
    func index(of episodeID: String) -> Int? { lib.episodes.firstIndex { $0.id == episodeID } }
    func guess(for id: String) -> Guess? { guesses.first { $0.id == id } }
    private func met(_ firstSeen: String) -> Bool { guard let n = nowIndex, let i = index(of: firstSeen) else { return false }; return i <= n }
    var metCharacters: [Character] { lib.characters.filter { met($0.firstSeen) } }
    var metPlaces: [Place] { lib.places.filter { met($0.firstSeen) } }
    func setProgress(_ p: SpoilerSetting) { store.saveProgress(p); reload() }

    // What he may see: with the spoiler setting on, nothing after the episode he is up to.
    var limit: Int? { progress.limit(episodes: lib.episodes, bookmark: bookmark) }
    var allEpisodes: [Episode] { lib.episodes }
    var episodes: [Episode] { guard let l = limit else { return lib.episodes }; return Array(lib.episodes.prefix(l + 1)) }
    func isVisible(episode id: String) -> Bool { episodes.contains { $0.id == id } }
    private func seen(_ firstSeen: String) -> Bool { firstSeen.isEmpty || limit == nil || isVisible(episode: firstSeen) }
    var characters: [Character] { lib.characters.filter { seen($0.firstSeen) } }
    var places: [Place] { lib.places.filter { seen($0.firstSeen) } }
    func character(_ id: String) -> Character? { lib.character(id).flatMap { seen($0.firstSeen) ? $0 : nil } }
    func place(_ id: String) -> Place? { lib.place(id).flatMap { seen($0.firstSeen) ? $0 : nil } }
    func episode(_ id: String) -> Episode? { episodes.first { $0.id == id } }
    func episodes(of characterID: String) -> [Episode] { lib.episodes(of: characterID).filter { isVisible(episode: $0.id) } }
    func episodes(at placeID: String) -> [Episode] { lib.episodes(at: placeID).filter { isVisible(episode: $0.id) } }
    func characters(at placeID: String) -> [Character] { lib.characters(at: placeID).filter { seen($0.firstSeen) } }
    func events(at placeID: String) -> [PlaceEvent] { lib.events(at: placeID).filter { isVisible(episode: $0.episode) } }
    func save(_ n: Note) { store.save(n); reload() }
    func remove(_ n: Note) { store.remove(n); reload() }
    func setBookmark(episodeID: String, seconds: Int) { store.saveBookmark(Bookmark(episodeID: episodeID, seconds: seconds, device: AppModel.deviceName)); reload() }
    func clearBookmark() { store.clearBookmark(); reload() }
    func notes(for episodeID: String) -> [Note] { notes.filter { $0.episodeID == episodeID } }
}

/// Notes and the stop mark live in iCloud's key-value store, so they follow him between devices.
/// Every write is also kept on this device; when iCloud is off or unavailable the device copy is used, so nothing is lost.
final class CloudBacking: KeyValueBacking {
    private let kv = NSUbiquitousKeyValueStore.default
    private let local = UserDefaults.standard
    private let prefix = "rop."
    private var useCloud: Bool { FileManager.default.ubiquityIdentityToken != nil }
    private var localKeys: [String] { local.dictionaryRepresentation().keys.filter { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) } }
    init() {
        guard useCloud else { return }
        kv.synchronize()
        // keep the device copy equal to iCloud, so it is a true fallback
        let cloud = Set(kv.dictionaryRepresentation.keys)
        for k in cloud { if let d = kv.data(forKey: k) { local.set(d, forKey: prefix + k) } }
        for k in localKeys where !cloud.contains(k) { local.removeObject(forKey: prefix + k) }
    }
    func data(forKey key: String) -> Data? {
        if useCloud { return kv.data(forKey: key) }
        return local.data(forKey: prefix + key) ?? kv.data(forKey: key)   // kv: what 0.2 saved before the device copy existed
    }
    func set(_ data: Data?, forKey key: String) {
        if let data { local.set(data, forKey: prefix + key) } else { local.removeObject(forKey: prefix + key) }
        if let data { kv.set(data, forKey: key) } else { kv.removeObject(forKey: key) }
        if useCloud { kv.synchronize() }
    }
    func allKeys() -> [String] {
        useCloud ? Array(kv.dictionaryRepresentation.keys) : Array(Set(localKeys + kv.dictionaryRepresentation.keys))
    }
}

enum Route: Hashable { case character(String), place(String), episode(String), family(String) }

enum Area: String, CaseIterable, Identifiable {
    case search = "Search", whoWas = "Who was that?", now = "On screen now"
    case episodes = "Episodes", who = "Who's who", families = "Families", map = "Map"
    case lore = "Rings and the fallen"
    case quiz = "Quiz", predictions = "Predictions", mine = "My notes", theories = "My theories"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .search: return "magnifyingglass"; case .whoWas: return "questionmark.bubble"; case .now: return "rectangle.stack.person.crop"
        case .episodes: return "tv"; case .who: return "person.2"; case .families: return "figure.2.and.child.holdinghands"; case .map: return "map"
        case .quiz: return "graduationcap"; case .predictions: return "lightbulb"; case .mine: return "pencil.and.list.clipboard"
        case .lore: return "seal"; case .theories: return "questionmark.bubble.fill"
        }
    }
    var tint: Color {
        switch self {
        case .search, .whoWas: return Theme.blue; case .now, .who, .families: return Theme.violet; case .episodes: return Theme.gold
        case .map: return Theme.forest; case .quiz: return Theme.amber; case .predictions: return Theme.indigo; case .mine, .theories: return Theme.rose; case .lore: return Theme.gold
        }
    }
    static let groups: [(String, [Area])] = [("While watching", [.search, .whoWas, .now]), ("The story", [.episodes, .who, .families, .map, .lore]), ("Play", [.quiz, .predictions]), ("Mine", [.mine, .theories])]
}

private struct SofaKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var sofa: Bool { get { self[SofaKey.self] } set { self[SofaKey.self] = newValue } } }

private struct RopNamespaceKey: EnvironmentKey { static let defaultValue: Namespace.ID? = nil }
extension EnvironmentValues {
    /// Lets a card zoom open into its page.
    var ropNamespace: Namespace.ID { get { self[RopNamespaceKey.self] ?? Namespace().wrappedValue } set { self[RopNamespaceKey.self] = newValue } }
}

/// The chosen sidebar row: a soft gold wash and a gold bar on its left edge.
struct SelectedRowBackground: View {
    let selected: Bool
    var body: some View {
        if selected {
            RoundedRectangle(cornerRadius: 10).fill(Theme.gold.opacity(0.16))
                .overlay(alignment: .leading) { Capsule().fill(Theme.gold).frame(width: 4).padding(.vertical, 6) }
        } else { Color.clear }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Namespace private var zoomNS
    @State private var area: Area? = .episodes
    @State private var showSettings = false
    @State private var columns: NavigationSplitViewVisibility = .automatic
    @AppStorage("theatre") private var theatre = false
    @AppStorage("sofa") private var sofa = false
    @State private var whoSheet = false

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(selection: $area) {
                Section {
                    ZStack(alignment: .bottomLeading) {
                        Color.clear.overlay(Group { if let m = Pics.map { Image(uiImage: m).resizable().scaledToFill() } }).clipped()
                        LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("THE RINGS OF POWER").font(.system(.headline, design: .serif).weight(.bold)).kerning(2).foregroundStyle(Theme.goldLight)
                            Text("A companion for the Second Age").font(.system(.caption, design: .serif)).italic().foregroundStyle(.white.opacity(0.9))
                        }.padding(12)
                    }
                    .frame(height: 110).clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.goldLight.opacity(0.45), lineWidth: 0.8))
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)).listRowBackground(Color.clear)
                    .accessibilityHidden(true)
                }
                ForEach(Area.groups, id: \.0) { g in
                    Section(g.0) {
                        ForEach(g.1) { a in
                            Label(a.rawValue, systemImage: a.symbol).foregroundStyle(a.tint)
                                .tag(a).accessibilityIdentifier("area-\(a.rawValue)")
                                .listRowBackground(SelectedRowBackground(selected: area == a))
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden).background(Paper())
            .navigationTitle("Rings of Power")
            .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 340)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }.accessibilityIdentifier("settings") } }
            .sensoryFeedback(.selection, trigger: area)
        } detail: {
            switch area ?? .episodes {
            case .search: SearchView()
            case .whoWas: SearchView(metOnly: true)
            case .now: OnScreenView()
            case .families: FamiliesView()
            case .quiz: QuizHome()
            case .predictions: PredictionsView()
            case .episodes: EpisodesView()
            case .who: CharactersView()
            case .map: MapScreen()
            case .mine: MyNotesView()
            case .lore: LoreView()
            case .theories: TheoriesView()
            }
        }
        .navigationSplitViewStyle(.balanced)
        .environment(\.ropNamespace, zoomNS)
        .background { ShortcutKeys(area: $area) }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $whoSheet) { SearchView(metOnly: true, initial: (model.lib.characters.first { $0.name == model.lastViewed }.flatMap { model.character($0.id) } != nil || model.lib.places.first { $0.name == model.lastViewed }.flatMap { model.place($0.id) } != nil) ? model.lastViewed : "").environmentObject(model).presentationDetents([.large]) }
        .overlay(alignment: .bottomTrailing) {
            Button { whoSheet = true } label: { Label("Wait, who?", systemImage: "questionmark.bubble").font(.footnote.weight(.semibold)).padding(.horizontal, 12).frame(minHeight: 44).background(.regularMaterial, in: Capsule()).overlay(Capsule().strokeBorder(Theme.goldLight, lineWidth: 1)) }
                .buttonStyle(.plain).foregroundStyle(Theme.blue).padding(.trailing, 12).padding(.bottom, 74).accessibilityIdentifier("waitWho")
        }
        .overlay { if theatre { Color.black.opacity(0.28).ignoresSafeArea().allowsHitTesting(false) } }
        .preferredColorScheme(theatre ? .dark : nil)
        .dynamicTypeSize(sofa ? (DynamicTypeSize.xxxLarge ... DynamicTypeSize.accessibility5) : (DynamicTypeSize.xSmall ... DynamicTypeSize.accessibility5))
        .environment(\.sofa, sofa)
        .onChange(of: model.mapRequest) { _, _ in area = .map }
    }
}

extension View {
    /// Every screen can open a character, a place, an episode or a family.
    func ropDestinations() -> some View { modifier(RopDestinations()) }
}

struct RopDestinations: ViewModifier {
    @Environment(\.ropNamespace) private var ns
    func body(content: Content) -> some View {
        content.navigationDestination(for: Route.self) { r in
            Group {
                switch r {
                case .character(let id): CharacterDetail(id: id)
                case .place(let id): PlaceDetail(id: id)
                case .episode(let id): EpisodeDetail(id: id)
                case .family(let id): FamilyByID(id: id)
                }
            }.zoomDestination(r, ns)
        }
    }
}

extension View {
    /// A card that zooms open into its page (iOS 18 and later; older systems use the normal slide).
    @ViewBuilder func zoomSource(_ id: Route, _ ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { matchedTransitionSource(id: id, in: ns) } else { self }
    }
    @ViewBuilder func zoomDestination(_ id: Route, _ ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { navigationTransition(.zoom(sourceID: id, in: ns)) } else { self }
    }
}

/// Keyboard shortcuts: ⌘F opens Search, ⌘1…⌘9 open the areas in sidebar order.
struct ShortcutKeys: View {
    @Binding var area: Area?
    private let digits: [KeyEquivalent] = ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
    var body: some View {
        ZStack {
            Button("Search") { area = .search }.keyboardShortcut("f", modifiers: .command)
            ForEach(0..<9, id: \.self) { i in
                Button(Area.allCases[i].rawValue) { area = Area.allCases[i] }.keyboardShortcut(digits[i], modifiers: .command)
            }
        }.opacity(0).accessibilityHidden(true).allowsHitTesting(false)
    }
}
