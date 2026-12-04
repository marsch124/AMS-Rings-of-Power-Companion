import SwiftUI
import RopCore

@main
struct RopApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(model).tint(Theme.gold)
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
    private let store: NoteStore
    @Published var notes: [Note] = []
    @Published var bookmark: Bookmark?
    @Published var progress = SpoilerSetting()
    init() {
        lib = Library.load(directory: Bundle.main.resourceURL ?? URL(fileURLWithPath: "/"))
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
    }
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

enum Route: Hashable { case character(String), place(String), episode(String) }

enum Area: String, CaseIterable, Identifiable {
    case search = "Search", episodes = "Episodes", who = "Who's who", map = "Map", mine = "My notes"
    var id: String { rawValue }
    var symbol: String { switch self { case .search: return "magnifyingglass"; case .episodes: return "tv"; case .who: return "person.2"; case .map: return "map"; case .mine: return "pencil.and.list.clipboard" } }
    var tint: Color { switch self { case .search: return Theme.blue; case .episodes: return Theme.gold; case .who: return Theme.violet; case .map: return Theme.forest; case .mine: return Theme.rose } }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @State private var area: Area? = .episodes
    @State private var showSettings = false
    @State private var columns: NavigationSplitViewVisibility = .automatic

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(Area.allCases, selection: $area) { a in
                Label(a.rawValue, systemImage: a.symbol).foregroundStyle(a.tint).font(.title3)
                    .padding(.vertical, 6).tag(a).accessibilityIdentifier("area-\(a.rawValue)")
            }
            .navigationTitle("Rings of Power")
            .toolbar { ToolbarItem(placement: .bottomBar) { Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }.accessibilityIdentifier("settings") } }
        } detail: {
            switch area ?? .episodes {
            case .search: SearchView(jump: { area = $0 })
            case .episodes: EpisodesView()
            case .who: CharactersView()
            case .map: MapScreen()
            case .mine: MyNotesView()
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

extension View {
    /// Every screen can open a character, a place or an episode.
    func ropDestinations() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case .character(let id): CharacterDetail(id: id)
            case .place(let id): PlaceDetail(id: id)
            case .episode(let id): EpisodeDetail(id: id)
            }
        }
    }
}
