import SwiftUI
import RopCore

/// A screen's navigation stack that also follows the name links inside texts: a tap on a name opens its card on top.
struct RopStack<Content: View>: View {
    @State private var path = NavigationPath()
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        NavigationStack(path: $path) { content }
            .environment(\.openURL, OpenURLAction { url in
                guard let r = Route(url: url) else { return .systemAction }
                path.append(r)
                return .handled
            })
    }
}

extension Route {
    /// rop://character/galadriel, rop://place/eregion — the address a name link carries inside a text.
    var url: URL? {
        switch self {
        case .character(let id): return URL(string: "rop://character/\(id)")
        case .place(let id): return URL(string: "rop://place/\(id)")
        case .episode(let id): return URL(string: "rop://episode/\(id)")
        case .family(let id): return URL(string: "rop://family/\(id)")
        }
    }
    init?(url: URL) {
        guard url.scheme == "rop", let host = url.host else { return nil }
        let id = url.lastPathComponent
        guard !id.isEmpty, id != "/" else { return nil }
        switch host {
        case "character": self = .character(id)
        case "place": self = .place(id)
        case "episode": self = .episode(id)
        case "family": self = .family(id)
        default: return nil
        }
    }
}

extension AppModel {
    /// The text with every character and place name as a link to its card. Names hidden by the spoiler setting,
    /// and the card the page itself shows (`except`), stay plain words.
    func linked(_ text: String, except: Route? = nil) -> AttributedString {
        let found = names.matches(in: text) { kind, id in
            switch kind {
            case .character: return except != Route.character(id) && self.character(id) != nil
            case .place: return except != Route.place(id) && self.place(id) != nil
            }
        }
        guard !found.isEmpty else { return AttributedString(text) }
        var out = AttributedString()
        var at = text.startIndex
        for m in found {
            out += AttributedString(String(text[at..<m.range.lowerBound]))
            var name = AttributedString(String(text[m.range]))
            name.link = (m.kind == .character ? Route.character(m.id) : Route.place(m.id)).url
            name.foregroundColor = Theme.blue
            out += name
            at = m.range.upperBound
        }
        out += AttributedString(String(text[at...]))
        return out
    }
}

/// A text whose names can be tapped. Links are blue (the colour for finding things), never underlined.
struct LinkedText: View {
    @EnvironmentObject var model: AppModel
    let text: String
    var except: Route? = nil
    init(_ text: String, except: Route? = nil) { self.text = text; self.except = except }
    var body: some View { Text(model.linked(text, except: except)).tint(Theme.blue) }
}
