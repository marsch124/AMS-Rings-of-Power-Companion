import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var device = AppModel.deviceName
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
    var body: some View {
        List(Guide.howItWorks) { s in
            Section {
                ForEach(Array(s.lines.enumerated()), id: \.offset) { Text($0.element).foregroundStyle(Theme.ink) }
            } header: { Label(s.title, systemImage: s.symbol).foregroundStyle(s.tint).font(.headline).textCase(nil) }
        }.navigationTitle("How it works")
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
