import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var device = AppModel.deviceName
    var body: some View {
        NavigationStack {
            Form {
                Section("This device") {
                    TextField("Name shown on my stop mark", text: $device).onChange(of: device) { _, v in AppModel.deviceName = v }.accessibilityIdentifier("deviceName")
                    Text("For example “iPad mini” or “Anna's iPad”, so you can tell which device saved the mark.").font(.footnote).foregroundStyle(Theme.soft)
                }
                Section("About") {
                    NavigationLink { HowItWorksView() } label: { Label("How it works", systemImage: "questionmark.circle") }
                    NavigationLink { WhatsNewView() } label: { Label("What's new", systemImage: "sparkles") }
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
