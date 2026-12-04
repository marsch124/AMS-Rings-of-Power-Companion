import SwiftUI
import RopCore

/// The manual "where I stopped" mark, on top of Episodes and My notes.
struct BookmarkCard: View {
    @EnvironmentObject var model: AppModel
    @State private var editing = false
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        (type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 12))) {
            Image(systemName: "bookmark.fill").font(.title2).foregroundStyle(Theme.rose)
            if let b = model.bookmark, let e = model.lib.episodes.first(where: { $0.id == b.episodeID }) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("I stopped at").font(.footnote).foregroundStyle(Theme.soft)
                    Text("Season \(e.season) · Episode \(e.number) · \(Clock.format(b.seconds))").font(.headline).foregroundStyle(Theme.ink)
                    Text("\(e.title) — saved \(b.savedAt.formatted(date: .abbreviated, time: .shortened)) on \(b.device)").font(.footnote).foregroundStyle(Theme.soft)
                }
            } else {
                Text("Mark where you stopped, so you find it on any device.").font(.subheadline).foregroundStyle(Theme.ink)
            }
            if !type.isAccessibilitySize { Spacer() }
            Button { editing = true } label: { Label(model.bookmark == nil ? "Mark" : "Change", systemImage: "pencil") }.buttonStyle(.bordered).tint(Theme.rose).accessibilityIdentifier("bookmarkEdit")
        }
        .sheet(isPresented: $editing) { BookmarkEditor(episodeID: model.bookmark?.episodeID, seconds: model.bookmark?.seconds) }
    }
}

struct BookmarkEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var episodeID: String?
    @State private var time: String
    init(episodeID: String?, seconds: Int?) { _episodeID = State(initialValue: episodeID); _time = State(initialValue: seconds.map(Clock.format) ?? "") }
    var timeBad: Bool { !time.trimmingCharacters(in: .whitespaces).isEmpty && Clock.parse(time) == nil }
    var body: some View {
        NavigationStack {
            Form {
                Picker("Episode", selection: $episodeID) {
                    Text("Choose…").tag(String?.none)
                    ForEach(model.allEpisodes) { e in Text("S\(e.season) · E\(e.number) · \(e.title)").tag(String?.some(e.id)) }
                }.accessibilityIdentifier("bookmarkEpisode")
                TextField("Time, for example 24:10", text: $time).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("bookmarkTime")
                if timeBad { Text("Write the time like 24:10, or leave it empty.").font(.footnote).foregroundStyle(Theme.rust) }
                if model.bookmark != nil { Button("Remove my mark", role: .destructive) { model.clearBookmark(); dismiss() } }
            }
            .navigationTitle("Where I stopped").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { if let id = episodeID { model.setBookmark(episodeID: id, seconds: Clock.parse(time) ?? 0) }; dismiss() }.disabled(episodeID == nil || timeBad).accessibilityIdentifier("bookmarkSave") }
            }
        }.presentationDetents([.medium])
    }
}

struct NoteEditor: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var note: Note
    @State private var time: String
    let isNew: Bool
    init(note: Note, isNew: Bool) { _note = State(initialValue: note); _time = State(initialValue: note.seconds.map(Clock.format) ?? ""); self.isNew = isNew }
    var body: some View {
        NavigationStack {
            Form {
                Picker("Episode", selection: $note.episodeID) {
                    ForEach(model.allEpisodes) { e in Text("S\(e.season) · E\(e.number) · \(e.title)").tag(e.id) }
                }
                TextField("Time in the episode, for example 24:10 (optional)", text: $time).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("noteTime")
                if let b = model.bookmark, b.episodeID != note.episodeID || Clock.parse(time) != b.seconds {
                    Button { note.episodeID = b.episodeID; time = Clock.format(b.seconds) } label: { Label("Use the time I stopped at (\(Clock.format(b.seconds)))", systemImage: "clock.arrow.circlepath") }.accessibilityIdentifier("useStopTime")
                }
                Section("Comment") {
                    TextEditor(text: $note.text).frame(minHeight: 140).accessibilityIdentifier("noteText")
                    Text("Return makes a new line · ⌘ Return saves · Esc cancels").font(.caption).foregroundStyle(Theme.soft)
                }
                if timeBad { Text("Write the time like 24:10, or leave it empty.").font(.footnote).foregroundStyle(Theme.rust) }
                if !isNew { Button("Remove comment", role: .destructive) { model.remove(note); dismiss() }.accessibilityIdentifier("noteRemove") }
            }
            .navigationTitle(isNew ? "New comment" : "Comment").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.keyboardShortcut(.return, modifiers: .command).disabled(note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || timeBad).accessibilityIdentifier("noteSave") }
            }
        }
    }
    var timeBad: Bool { !time.trimmingCharacters(in: .whitespaces).isEmpty && Clock.parse(time) == nil }
    func save() { note.seconds = Clock.parse(time); model.save(note); dismiss() }
}

struct NoteRow: View {
    @EnvironmentObject var model: AppModel
    let n: Note
    @State private var editing = false
    var body: some View {
        Button { editing = true } label: {
            HStack(alignment: .top, spacing: 10) {
                Text(n.seconds.map(Clock.format) ?? "—").font(.subheadline.monospacedDigit().weight(.semibold)).foregroundStyle(Theme.rose).frame(width: 56, alignment: .leading)
                Text(n.text).foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .swipeActions { Button(role: .destructive) { model.remove(n) } label: { Label("Remove", systemImage: "minus.circle") } }
        .sheet(isPresented: $editing) { NoteEditor(note: n, isNew: false) }
    }
}

/// Comments for one episode, inside the episode page.
struct EpisodeNotes: View {
    @EnvironmentObject var model: AppModel
    let episodeID: String
    @State private var adding = false
    var body: some View {
        let mine = model.notes(for: episodeID)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionTitle("My comments", Theme.rose)
                Spacer()
                Button { adding = true } label: { Label("Add comment", systemImage: "plus") }.buttonStyle(.bordered).tint(Theme.rose).accessibilityIdentifier("addComment")
            }
            if mine.isEmpty { Text("Nothing yet. Add a comment while you watch.").font(.subheadline).foregroundStyle(Theme.soft) }
            ForEach(mine) { n in NoteRow(n: n).padding(10).background(Theme.card, in: RoundedRectangle(cornerRadius: 10)) }
        }
        .sheet(isPresented: $adding) { NoteEditor(note: Note(episodeID: episodeID, text: ""), isNew: true) }
    }
}

/// All comments, newest place first in the story order, with the stop mark on top.
struct MyNotesView: View {
    @EnvironmentObject var model: AppModel
    @State private var adding = false
    var body: some View {
        NavigationStack {
            List {
                Section { ArtBanner(kind: .notes, title: "Your margin notes", subtitle: "Comments in story order, kept on every device") }.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                Section { BookmarkCard() }
                Section {
                    Button { adding = true } label: { Label("Add comment", systemImage: "plus") }.buttonStyle(MainButtonStyleRose()).listRowInsets(EdgeInsets()).listRowBackground(Color.clear).accessibilityIdentifier("addCommentMain")
                }
                if model.notes.isEmpty { Section { EmptyArt(kind: .notes, headline: "Write your first note", text: "Add a comment while you watch. It appears here, in story order.") }.listRowBackground(Color.clear) }
                ForEach(model.allEpisodes.filter { e in !model.notes(for: e.id).isEmpty }) { e in
                    Section {
                        ForEach(model.notes(for: e.id)) { NoteRow(n: $0) }
                    } header: {
                        NavigationLink(value: Route.episode(e.id)) { Text("S\(e.season) · E\(e.number) · \(e.title)").font(.headline).foregroundStyle(Theme.rose).textCase(nil) }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Paper())
            .navigationTitle("My notes").ropDestinations()
            .toolbar { if !model.notes.isEmpty { ToolbarItem(placement: .topBarTrailing) { ShareLink(item: model.notesText, subject: Text("My notes on The Rings of Power")) { Label("Share my notes", systemImage: "square.and.arrow.up") }.accessibilityIdentifier("shareNotes") } } }
            .sheet(isPresented: $adding) {
                let b = model.bookmark
                NoteEditor(note: Note(episodeID: b?.episodeID ?? model.allEpisodes.first?.id ?? "", seconds: b?.seconds, text: ""), isNew: true)
            }
        }
    }
}

struct MainButtonStyleRose: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).padding(.vertical, 12).frame(maxWidth: .infinity)
            .background(Color(light: 0xA2466F, dark: 0xA2466F).opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}
