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
    }
    func save(_ n: Note) { store.save(n); reload() }
    func remove(_ n: Note) { store.remove(n); reload() }
    func setBookmark(episodeID: String, seconds: Int) { store.saveBookmark(Bookmark(episodeID: episodeID, seconds: seconds, device: AppModel.deviceName)); reload() }
    func clearBookmark() { store.clearBookmark(); reload() }
    func notes(for episodeID: String) -> [Note] { notes.filter { $0.episodeID == episodeID } }
}

/// Notes and the stop mark live in iCloud's key-value store, so they follow him between devices; the app also works without iCloud.
final class CloudBacking: KeyValueBacking {
    private let kv = NSUbiquitousKeyValueStore.default
    init() { kv.synchronize() }
    func data(forKey key: String) -> Data? { kv.data(forKey: key) }
    func set(_ data: Data?, forKey key: String) { if let data { kv.set(data, forKey: key) } else { kv.removeObject(forKey: key) }; kv.synchronize() }
    func allKeys() -> [String] { Array(kv.dictionaryRepresentation.keys) }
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
