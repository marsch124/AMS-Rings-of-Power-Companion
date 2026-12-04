import SwiftUI
import UIKit
import RopCore

extension Color {
    init(light: UInt32, dark: UInt32) {
        func ui(_ v: UInt32) -> UIColor { UIColor(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, alpha: 1) }
        self = Color(UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }
}

// Each part keeps one colour for its headings and marks. No teal.
enum Theme {
    static let gold = Color(light: 0xA9761A, dark: 0xE2B957)      // Episodes, main buttons
    static let goldFill = Color(light: 0xB48524, dark: 0x9A6E1C)
    static let violet = Color(light: 0x7459A3, dark: 0xB9A2E0)    // Who's who
    static let forest = Color(light: 0x4C7C55, dark: 0x93C79B)    // Map
    static let blue = Color(light: 0x3E6EA8, dark: 0x8DB6E8)      // Search
    static let amber = Color(light: 0xC2571A, dark: 0xF0A06A)     // Quiz
    static let indigo = Color(light: 0x4F5BB3, dark: 0xA3ABEB)    // Predictions
    static let rose = Color(light: 0xA2466F, dark: 0xE59AB9)      // My notes
    static let rust = Color(light: 0xA8523A, dark: 0xE09479)      // spoiler reveal
    static let paper = Color(light: 0xF6EEDC, dark: 0x0F0D13)
    static let card = Color(light: 0xEDE2C8, dark: 0x1D1A22)
    static let night = Color(light: 0x2A2230, dark: 0x0B0A0F)
    static let goldLight = Color(light: 0xD9B25C, dark: 0xE8C878)
    static let ink = Color(light: 0x2F2A22, dark: 0xF1ECE0)
    static let soft = Color(light: 0x7A6F5C, dark: 0xB1A994)

    static func tint(for people: String) -> Color {
        switch people {
        case "Elf": return Color(light: 0x4E7FB0, dark: 0x8FB8E6)
        case "Dwarf": return Color(light: 0xB0602F, dark: 0xE79A68)
        case "Harfoot": return Color(light: 0x5E8C3E, dark: 0xA3CF7F)
        case "Orc": return Color(light: 0x6B6B3A, dark: 0xBDBD7E)
        case "Maia / Istar": return Color(light: 0xB8892B, dark: 0xEAC66A)
        case let s where s.hasPrefix("Human"): return Color(light: 0x9A4F6B, dark: 0xDE9DB8)
        default: return Color(light: 0x777777, dark: 0xB5B5B5)
        }
    }
    static func symbol(for people: String) -> String {
        switch people {
        case "Elf": return "leaf.fill"
        case "Dwarf": return "hammer.fill"
        case "Harfoot": return "figure.walk"
        case "Orc": return "flame.fill"
        case "Maia / Istar": return "sparkles"
        case let s where s.hasPrefix("Human"): return "crown.fill"
        default: return "person.fill"
        }
    }
    static func tint(forKind kind: String) -> Color {
        switch kind {
        case "Realm": return Color(light: 0x7459A3, dark: 0xB9A2E0)
        case "City": return Color(light: 0xB0602F, dark: 0xE79A68)
        case "Sea": return Color(light: 0x3E6EA8, dark: 0x8DB6E8)
        case "Mountains": return Color(light: 0x6E6A63, dark: 0xB8B3A8)
        case "Forest": return Color(light: 0x4C7C55, dark: 0x93C79B)
        case "Island": return Color(light: 0x9A4F6B, dark: 0xDE9DB8)
        case "River": return Color(light: 0x3E6EA8, dark: 0x8DB6E8)
        case "Region": return Color(light: 0xA9761A, dark: 0xE2B957)
        default: return Color(light: 0x8A6A3A, dark: 0xD3B27A)
        }
    }
    static func symbol(forKind kind: String) -> String {
        switch kind {
        case "Realm": return "flag.fill"
        case "City": return "building.columns.fill"
        case "Sea": return "water.waves"
        case "Mountains": return "mountain.2.fill"
        case "Forest": return "tree.fill"
        case "Island": return "island.fill"
        case "River": return "drop.fill"
        case "Region": return "square.dashed"
        default: return "mappin"
        }
    }
}

struct MainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white)
            .padding(.vertical, 10).padding(.horizontal, 16).frame(maxWidth: .infinity)
            .background(Theme.goldFill.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// A drawn badge instead of a photo: the colour and mark say which people the character belongs to; the letters are the name.
struct Portrait: View {
    let name: String; let people: String; var size: CGFloat = 46; var id: String = ""
    var initials: String {
        let w = name.split(separator: " ").filter { $0.first?.isLetter == true }
        return String((w.first?.first.map(String.init) ?? "") + (w.count > 1 ? String(w.last!.first!) : ""))
    }
    var body: some View {
        let t = Theme.tint(for: people)
        if !id.isEmpty, Pics.hasCharacter(id) {
            PicView(key: "chars/\(id)", fallback: Pics.character(id), alignment: .top).frame(width: size, height: size).clipShape(Circle())
                .overlay(Circle().strokeBorder(Theme.goldLight, lineWidth: max(1.5, size / 30)))
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: Theme.symbol(for: people)).font(.system(size: size * 0.16, weight: .bold)).foregroundStyle(.white)
                        .frame(width: size * 0.3, height: size * 0.3).background(t, in: Circle()).overlay(Circle().stroke(.white, lineWidth: 1))
                }
        } else {
        ZStack {
            Circle().fill(t.opacity(0.18))
            Circle().strokeBorder(t, lineWidth: 2)
            VStack(spacing: 0) {
                Image(systemName: Theme.symbol(for: people)).font(.system(size: size * 0.2)).foregroundStyle(t)
                Text(initials).font(.system(size: size * 0.34, weight: .semibold, design: .serif)).foregroundStyle(Theme.ink)
            }
        }.frame(width: size, height: size)
        }
    }
}

struct Chip: View {
    let text: String; var symbol: String? = nil; var tint: Color = Theme.gold
    var body: some View {
        Group { if let symbol { Label(text, systemImage: symbol) } else { Text(text) } }
            .font(.footnote).foregroundStyle(tint)
            .padding(.vertical, 3).padding(.horizontal, 8).background(tint.opacity(0.14), in: Capsule())
    }
}

/// The Reveal button: later twists stay hidden until tapped.
struct SpoilerBox: View {
    let text: String
    /// The page's own card, which stays a plain word inside the spoiler text.
    var except: Route? = nil
    @State private var shown = false
    var body: some View {
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                if shown { LinkedText(text, except: except).foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading) }
                Button { withAnimation { shown.toggle() } } label: {
                    Label(shown ? "Hide spoiler" : "Show spoiler", systemImage: shown ? "eye.slash" : "eye")
                }.font(.subheadline.weight(.semibold)).foregroundStyle(Theme.rust).accessibilityIdentifier("spoilerButton")
            }.padding(10).background(Theme.rust.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
