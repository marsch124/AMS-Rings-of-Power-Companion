import SwiftUI
import UIKit
import ImageIO
import Vision
import RopCore

/// Pictures shipped with the app: free photos of the actors, public-domain paintings for places, and the painted map.
enum Pics {
    private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.totalCostLimit = 60_000_000; return c }()
    private static func load(_ path: String) -> UIImage? {
        if let i = cache.object(forKey: path as NSString) { return i }
        guard let url = Bundle.main.url(forResource: "Pictures/" + path, withExtension: nil), let d = try? Data(contentsOf: url),
              let i = WikiPics.downsample(d, max: path == "map.jpg" ? 3000 : 1200) else { return nil }
        cache.setObject(i, forKey: path as NSString, cost: Int(i.size.width * i.size.height * 4))
        return i
    }
    static func character(_ id: String) -> UIImage? { load("chars/\(id).jpg") }
    static func place(_ id: String) -> UIImage? { load("places/\(id).jpg") }
    static var map: UIImage? { load("map.jpg") }
    /// The picture for an episode: the first of its places that has one.
    static func episodePlace(_ e: Episode) -> String { episodePicks[e.id] ?? e.places.first { hasPlace($0) } ?? "" }
    /// One place per episode, varied within a season: the first place with a picture not already used by an earlier episode.
    static var episodePicks: [String: String] = [:]
    static func pickEpisodePlaces(_ all: [Episode]) {
        guard episodePicks.isEmpty else { return }
        var picks: [String: String] = [:]
        for s in Set(all.map(\.season)) {
            var used: Set<String> = [seasonPlace(s)]
            for e in all.filter({ $0.season == s }) {
                let withPic = e.places.filter { hasPlace($0) && $0 != "middle-earth" }
                let pick = withPic.first { !used.contains($0) } ?? withPic.first ?? ""
                picks[e.id] = pick; used.insert(pick)
            }
        }
        episodePicks = picks
    }
    /// Season banners: the land at the heart of each season.
    static func seasonPlace(_ s: Int) -> String { ["numenor", "eregion", "mordor"][max(0, min(2, s - 1))] }
}

struct Credit: Decodable, Identifiable, Hashable {
    var id: String; var file: String; var subject: String; var author: String; var licence: String; var source: String
}
enum Credits {
    static let all: [Credit] = ["picture_credits_chars.json", "picture_credits_places.json"].flatMap { name -> [Credit] in
        guard let url = Bundle.main.url(forResource: name, withExtension: nil), let d = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Credit].self, from: d)) ?? []
    }
    static func forFile(_ f: String) -> Credit? { all.first { $0.file == f } }
}

/// A cinematic header: picture, dark fade, serif title over it, a small credit line.
/// A portrait picture on a wide screen goes beside the name instead of being cropped to a strip.
struct HeroHeader: View {
    var key: String = ""
    var image: UIImage? = nil
    let title: String
    var subtitle: String = ""
    var credit: Credit? = nil
    var height: CGFloat = 280
    var portrait = false
    var numeral: String? = nil
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var numeralSize: CGFloat = 72
    @State private var drift = false
    var hasPicture: Bool { WikiPics.has(key) || image != nil }
    var creditLine: String? { WikiPics.memory(key) != nil || (WikiPics.has(key) && image == nil) ? "From the series · The Rings of Power fan wiki" : credit?.subject }
    var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(.largeTitle, design: .serif).weight(.bold)).foregroundStyle(.white).shadow(radius: 6)
            if !subtitle.isEmpty { Text(subtitle).font(.system(.headline, design: .serif)).foregroundStyle(Theme.goldLight) }
        }
    }
    var creditPill: some View {
        Group { if let line = creditLine { Text(line).font(.caption2).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 8).padding(.vertical, 3)
            .background(.black.opacity(0.45), in: Capsule()).padding(8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing) } }
    }
    var body: some View {
        Group {
            if portrait && hasPicture && hSize == .regular { split } else { full }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.goldLight.opacity(0.45), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
    var split: some View {
        HStack(spacing: 0) {
            PicView(key: key, fallback: image, faces: true).frame(width: height * 0.75, height: height).clipped()
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [Theme.night, Theme.goldFill.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
                titleBlock.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                creditPill
            }
        }.frame(height: height).frame(maxWidth: .infinity)
    }
    var full: some View {
        ZStack(alignment: .bottomLeading) {
            if hasPicture {
                PicView(key: key, fallback: image, alignment: portrait ? .top : .center, faces: portrait)
                    .scaleEffect(drift && !reduceMotion ? 1.06 : 1.0)
                    .onAppear { if !reduceMotion { withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true } } }
                    .onDisappear { withAnimation(nil) { drift = false } }
            } else {
                LinearGradient(colors: [Theme.night, Theme.goldFill.opacity(0.5)], startPoint: .top, endPoint: .bottom)
            }
            LinearGradient(colors: [.clear, .black.opacity(0.35), .black.opacity(0.88)], startPoint: .center, endPoint: .bottom)
            titleBlock.padding(18)
            if let n = numeral {
                Text(n).font(.system(size: numeralSize, weight: .bold, design: .serif)).foregroundStyle(Theme.goldLight.opacity(0.85)).shadow(radius: 6)
                    .padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).accessibilityHidden(true)
            }
            creditPill
        }
        .frame(height: portrait && hSize != .regular ? max(height, 420) : height).frame(maxWidth: .infinity).clipped()
    }
}

/// A small rounded picture for rows.
struct Thumb: View {
    var key: String = ""
    let image: UIImage?
    var symbol = "photo"
    var tint: Color = Theme.gold
    var size = CGSize(width: 88, height: 60)
    var body: some View {
        Group {
            if WikiPics.has(key) || image != nil { PicView(key: key, fallback: image) }
            else { ZStack { tint.opacity(0.18); Image(systemName: symbol).foregroundStyle(tint) } }
        }
        .frame(width: size.width, height: size.height).clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.goldLight.opacity(0.4), lineWidth: 0.8))
    }
}

/// Settings › Picture credits: who made each picture and under which licence.
struct CreditsView: View {
    var body: some View {
        List {
            Section { Text("Pictures from the series are shown from the Rings of Power fan wiki (© Amazon MGM Studios) and kept on this device; the app itself contains only links to them. Actor photos are free photos from Wikimedia Commons. Paintings are old public-domain works chosen for the mood. The map is drawn for this app.").font(.footnote).foregroundStyle(Theme.soft) }
            ForEach(Credits.all) { c in
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.subject).font(.subheadline.weight(.semibold))
                    Text("\(c.author) · \(c.licence)").font(.caption).foregroundStyle(Theme.soft)
                    if let u = URL(string: c.source) { Link("Source", destination: u).font(.caption) }
                }
            }
        }.navigationTitle("Picture credits")
    }
}

/// Pictures from the series, shown from the Rings of Power fan wiki (only the links are in the app).
/// Each picture is downloaded once and kept on the device, so it also shows without internet.
enum WikiPics {
    struct Entry: Decodable { let url: String; let page: String; let title: String }
    static let entries: [String: Entry] = {
        guard let u = Bundle.main.url(forResource: "wiki_images.json", withExtension: nil), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: Entry].self, from: d)) ?? [:]
    }()
    private static let mem: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.totalCostLimit = 60_000_000; return c }()
    private static func remember(_ i: UIImage, _ key: String) { mem.setObject(i, forKey: key as NSString, cost: Int(i.size.width * i.size.height * i.scale * i.scale * 4)) }
    /// Decodes a picture at most `max` pixels on its long side (keeps memory low).
    static func downsample(_ d: Data, max: Int = 900) -> UIImage? {
        guard let src = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: max, kCGImageSourceCreateThumbnailWithTransform: true]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, o as CFDictionary).map { UIImage(cgImage: $0) }
    }
    private static let dir: URL = {
        let u = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("wiki", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    private static func file(_ key: String) -> URL { dir.appendingPathComponent(key.replacingOccurrences(of: "/", with: "_") + ".img") }
    static func has(_ key: String) -> Bool { entries[key] != nil }
    /// Only the in-memory copy: cheap enough to call while drawing.
    static func memory(_ key: String) -> UIImage? { mem.object(forKey: key as NSString) }
    static func onDisk(_ key: String) -> Bool { FileManager.default.fileExists(atPath: file(key).path) }
    /// Memory, else the device copy (read and decoded off the main thread by callers).
    static func cached(_ key: String) -> UIImage? {
        if let i = memory(key) { return i }
        guard let d = try? Data(contentsOf: file(key)), let i = downsample(d) else { return nil }
        remember(i, key); return i
    }
    static func fetch(_ key: String, session: URLSession = .shared) async -> UIImage? {
        if let i = cached(key) { return i }
        guard let e = entries[key], let u = URL(string: e.url) else { return nil }
        var r = URLRequest(url: u); r.setValue("RoP-Companion/0.5 (personal app)", forHTTPHeaderField: "User-Agent")
        guard let (d, resp) = try? await session.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200, let i = downsample(d) else { return nil }
        if let j = i.jpegData(compressionQuality: 0.8) { try? j.write(to: file(key)) }
        remember(i, key); return i
    }
    /// Fetch every missing picture once, quietly, on Wi-Fi only, so the app works offline while watching.
    static func prefetchAll() async {
        let cfg = URLSessionConfiguration.default; cfg.allowsExpensiveNetworkAccess = false; cfg.allowsConstrainedNetworkAccess = false
        let s = URLSession(configuration: cfg)
        for k in entries.keys.sorted() where !onDisk(k) {
            guard let e = entries[k], let u = URL(string: e.url) else { continue }
            var r = URLRequest(url: u); r.setValue("RoP-Companion/0.5 (personal app)", forHTTPHeaderField: "User-Agent")
            guard let (d, resp) = try? await s.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200, let i = downsample(d), let j = i.jpegData(compressionQuality: 0.8) else { continue }
            try? j.write(to: file(k))
        }
    }
}

extension Notification.Name { static let myPicturesChanged = Notification.Name("myPicturesChanged") }

/// Where the face is in a picture (found once with Apple's Vision, then remembered), so a crop keeps the face in view.
@MainActor enum Faces {
    private static var known: [String: UnitPoint] = [:]
    private static var running: [String: Task<UnitPoint, Never>] = [:]
    static let fallback = UnitPoint(x: 0.5, y: 0.28)
    static func focus(_ key: String) -> UnitPoint { known[key] ?? fallback }
    static func forget(_ key: String) { known[key] = nil; running[key] = nil }
    static func detect(_ key: String, _ image: UIImage) async -> UnitPoint {
        if let k = known[key] { return k }
        if let t = running[key] { return await t.value }
        let job = Task<UnitPoint, Never> { await Task.detached(priority: .utility) {
            guard let cg = image.cgImage else { return fallback }
            let req = VNDetectFaceRectanglesRequest()
            try? VNImageRequestHandler(cgImage: cg).perform([req])
            guard let f = req.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width }) else { return fallback }
            return UnitPoint(x: f.boundingBox.midX, y: 1 - f.boundingBox.midY)   // Vision's origin is bottom-left
        }.value }
        running[key] = job
        let p = await job.value
        running[key] = nil; known[key] = p; return p
    }
}

/// Shows the series picture for `key` ("chars/<id>" or "places/<id>"), else the fallback picture, else nothing.
/// With `faces` on, the crop is centred on the face instead of the middle of the picture.
struct PicView: View {
    let key: String
    var fallback: UIImage? = nil
    var alignment: Alignment = .center
    var faces = false
    @State private var img: UIImage?
    @State private var focus = Faces.fallback
    @State private var rev = 0
    var current: UIImage? { MyPics.image(key) ?? img ?? WikiPics.memory(key) ?? fallback }
    var body: some View {
        GeometryReader { g in
            if let i = current {
                if faces {
                    let sc = max(g.size.width / i.size.width, g.size.height / i.size.height)
                    let w = i.size.width * sc, h = i.size.height * sc
                    let x = min(0, max(g.size.width - w, g.size.width / 2 - focus.x * w))
                    let y = min(0, max(g.size.height - h, g.size.height * 0.4 - focus.y * h))
                    Image(uiImage: i).resizable().frame(width: w, height: h).offset(x: x, y: y)
                } else {
                    Image(uiImage: i).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height, alignment: alignment)
                }
            }
        }
        .clipped()
        .onReceive(NotificationCenter.default.publisher(for: .myPicturesChanged)) { _ in rev += 1; Task { if faces, let i = current { focus = await Faces.detect(key, i) } } }
        .id(rev)
        .task(id: key) {
            if WikiPics.has(key), WikiPics.memory(key) == nil {
                let k = key
                if let i = await Task.detached(priority: .userInitiated, operation: { WikiPics.cached(k) }).value { img = i }
                else if let i = await WikiPics.fetch(k) { img = i }
            }
            if faces, let i = current { focus = await Faces.detect(key, i) }
        }
    }
}

extension Pics {
    static func hasCharacter(_ id: String) -> Bool { MyPics.has("chars/\(id)") || WikiPics.has("chars/\(id)") || character(id) != nil }
    static func hasPlace(_ id: String) -> Bool { MyPics.has("places/\(id)") || WikiPics.has("places/\(id)") || place(id) != nil }
}
