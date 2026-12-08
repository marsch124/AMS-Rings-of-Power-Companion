import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var device = AppModel.deviceName
    @AppStorage("theatre") private var theatre = false
    @AppStorage("sofa") private var sofa = false
    var body: some View {
        NavigationStack {
            Form {
                Section("Spoilers") {
                    Toggle("Hide what I haven't watched yet", isOn: Binding(get: { model.progress.enabled }, set: { var p = model.progress; p.enabled = $0; model.setProgress(p) })).accessibilityIdentifier("hideToggle")
                    if model.progress.enabled {
                        Picker("I have watched up to", selection: Binding(get: { model.progress.upTo }, set: { var p = model.progress; p.upTo = $0; model.setProgress(p) })) {
                            Text("Follow my “I stopped at” mark").tag(String?.none)
                            ForEach(model.allEpisodes) { e in Text("S\(e.season) · E\(e.number) · \(e.title)").tag(String?.some(e.id)) }
                        }.accessibilityIdentifier("upTo")
                    }
                    Text(model.progress.enabled ? "Later episodes, the characters and places first seen in them, and their scenes stay hidden. Search and the map follow." : "Everything is shown. Turn this on to keep later episodes a surprise.").font(.footnote).foregroundStyle(Theme.soft)
                }
                Section("Watching mode") {
                    Toggle("Theatre mode", isOn: $theatre).accessibilityIdentifier("theatreToggle")
                    Text("Very dark and dimmed, for watching with the TV on.").font(.footnote).foregroundStyle(Theme.soft)
                    Toggle("Sofa mode", isOn: $sofa).accessibilityIdentifier("sofaToggle")
                    Text("Bigger text and bigger faces, for the iPad mini on the sofa.").font(.footnote).foregroundStyle(Theme.soft)
                }
                Section("This device") {
                    TextField("Name shown on my stop mark", text: $device).onChange(of: device) { _, v in AppModel.deviceName = v }.accessibilityIdentifier("deviceName")
                    Text("For example “iPad mini” or “Anna's iPad”, so you can tell which device saved the mark.").font(.footnote).foregroundStyle(Theme.soft)
                }
                Section("About") {
                    NavigationLink { HowItWorksView() } label: { Label("How it works", systemImage: "questionmark.circle") }
                    NavigationLink { WhatsNewView() } label: { Label("What's new", systemImage: "sparkles") }
                    NavigationLink { CreditsView() } label: { Label("Picture credits", systemImage: "photo.on.rectangle") }
                    LabeledContent("Version", value: AppModel.version)
                }
                Section { Text("Unofficial fan companion. Based on the public Tolkien lore and the series; it is not made by or connected to Amazon, Prime Video or the Tolkien Estate.").font(.footnote).foregroundStyle(Theme.soft) }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction).accessibilityIdentifier("done") } }
        }
    }
}

struct HowItWorksView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var big: GuideSection?
    private func picture(_ s: GuideSection) -> UIImage? {
        guard let url = Bundle.main.url(forResource: "Guide/\(s.id)-\(scheme == .dark ? "night" : "day").jpg", withExtension: nil) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
    var body: some View {
        List {
            // 0.10.1: the first line opens the course (a practice screen in the browser).
            Link("Course: learn it with a practice screen", destination: URL(string: "https://claude.ai/artifact/EX8KJyxmMnaRkJGRYUcYYb")!)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.gold)
                .accessibilityIdentifier("guide-course")
            ForEach(Guide.howItWorks) { s in
            Section {
                if !s.points.isEmpty, let img = picture(s) {
                    Button { big = s } label: { GuidePicture(image: img, points: s.points) }
                        .buttonStyle(.plain).accessibilityIdentifier("guidePicture-\(s.id)")
                        .accessibilityLabel("\(s.title) picture. Tap to see it bigger.")
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                ForEach(Array(s.lines.enumerated()), id: \.offset) { i, line in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        if !s.points.isEmpty { GuideBadge(number: i + 1) }
                        Text(line).foregroundStyle(Theme.ink)
                    }
                }
            } header: { Label(s.title, systemImage: s.symbol).foregroundStyle(s.tint).font(.headline).textCase(nil) }
            }
        }
        .navigationTitle("How it works")
        .fullScreenCover(item: $big) { s in
            GuideBigView(section: s, image: picture(s)) { big = nil }
        }
    }
}

/// Small gold filled circle with a white number; matches the numbered line of the part.
struct GuideBadge: View {
    let number: Int
    var size: CGFloat = 22
    var body: some View {
        Text("\(number)").font(.system(size: size * 0.6, weight: .bold)).foregroundStyle(.white)
            .frame(width: size, height: size).background(Circle().fill(Theme.goldFill))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

struct GuidePicture: View {
    let image: UIImage
    let points: [CGPoint]
    var size: CGFloat = 22
    var maxW: CGFloat = 360
    var maxH: CGFloat = 420
    var body: some View {
        Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
            .overlay { GeometryReader { g in
                ForEach(Array(points.enumerated()), id: \.offset) { i, p in
                    GuideBadge(number: i + 1, size: size).position(x: p.x * g.size.width, y: p.y * g.size.height)
                }
            } }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.soft.opacity(0.4), lineWidth: 0.5))
            .frame(maxWidth: maxW, maxHeight: maxH)
            .frame(maxWidth: .infinity)
    }
}

struct GuideBigView: View {
    let section: GuideSection
    let image: UIImage?
    let done: () -> Void
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if let image { GuidePicture(image: image, points: section.points, size: 30, maxW: 1000, maxH: 2000).frame(maxHeight: .infinity) }
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(section.lines.enumerated()), id: \.offset) { i, line in
                        HStack(alignment: .firstTextBaseline, spacing: 8) { GuideBadge(number: i + 1); Text(line).font(.footnote).foregroundStyle(Theme.ink) }
                    }
                }.padding(.horizontal)
            }
            .padding(.vertical, 8)
            .navigationTitle(section.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: done).keyboardShortcut(.cancelAction).accessibilityIdentifier("guideBigDone") } }
        }
    }
}

struct WhatsNewView: View {
    var body: some View {
        List(Guide.whatsNew) { e in
            Section {
                ForEach(e.items, id: \.self) { Label($0, systemImage: "circle.fill").labelStyle(Bullet()) }
            } header: { Text("\(e.id) · \(e.date)").font(.headline).foregroundStyle(Theme.gold).textCase(nil) }
        }.navigationTitle("What's new")
    }
}
