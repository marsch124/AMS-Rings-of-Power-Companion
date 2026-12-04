import SwiftUI

struct GuideSection: Identifiable { let id: String; let title: String; let symbol: String; let tint: Color; let lines: [String]; var points: [CGPoint] = [] }
struct WhatsNewEntry: Identifiable { let id: String; let date: String; let items: [String] }

enum Guide {
    static let howItWorks: [GuideSection] = [
        GuideSection(id: "search", title: "Search", symbol: "magnifyingglass", tint: Theme.blue, lines: [
            "Type a name you just heard; answers appear as you type.",
            "Other names work too, and so does the actor's name.",
            "Tap an answer to open its card."], points: [CGPoint(x: 0.5, y: 0.11), CGPoint(x: 0.62, y: 0.32), CGPoint(x: 0.95, y: 0.25)]),
        GuideSection(id: "episodes", title: "Episodes", symbol: "tv", tint: Theme.gold, lines: [
            "Every season is a banner, with its episodes below.",
            "Open an episode to see its recap, who is in it and where it happens.",
            "The number with two people is how many characters appear in it.",
            "I stopped at shows your mark; Change moves it."], points: [CGPoint(x: 0.5, y: 0.25), CGPoint(x: 0.38, y: 0.47), CGPoint(x: 0.52, y: 0.48), CGPoint(x: 0.62, y: 0.155)]),
        GuideSection(id: "who", title: "Who's who", symbol: "person.2", tint: Theme.violet, lines: [
            "The round badge colour shows the people: Elf, Dwarf, Harfoot, Human, Orc.",
            "The buttons at the top show one people only.",
            "Tap a card to see who they are, who they are connected to, and where you saw them."], points: [CGPoint(x: 0.52, y: 0.185), CGPoint(x: 0.5, y: 0.12), CGPoint(x: 0.3, y: 0.3)]),
        GuideSection(id: "map", title: "Map", symbol: "map", tint: Theme.forest, lines: [
            "The round buttons zoom the painted map; drag to move.",
            "Realm and region names are on the map; pins appear as you zoom in.",
            "Tap a pin to read about the place and what happened there.",
            "The buttons under the map show one kind of place.",
            "Map and List at the top switch between the picture and a list."], points: [CGPoint(x: 0.82, y: 0.31), CGPoint(x: 0.6, y: 0.37), CGPoint(x: 0.56, y: 0.47), CGPoint(x: 0.5, y: 0.935), CGPoint(x: 0.66, y: 0.047)]),
        GuideSection(id: "mine", title: "My notes", symbol: "pencil.and.list.clipboard", tint: Theme.rose, lines: [
            "I stopped at: mark the episode and time where you paused.",
            "Add comment: write what you think while you watch; the time is optional.",
            "Comments sit in story order under their episode; swipe one to Remove it."], points: [CGPoint(x: 0.7, y: 0.145), CGPoint(x: 0.9, y: 0.25), CGPoint(x: 0.9, y: 0.35)]),
        GuideSection(id: "spoilers", title: "Spoilers", symbol: "eye", tint: Theme.rust, lines: [
            "Turn on Hide what I haven't watched yet: later episodes show as locked.",
            "Choose the episode you are up to, or follow your “I stopped at” mark.",
            "Later people, places, scenes and search results stay hidden, and twists sit behind Show spoiler."], points: [CGPoint(x: 0.72, y: 0.37), CGPoint(x: 0.42, y: 0.416), CGPoint(x: 0.46, y: 0.497)]),
        GuideSection(id: "now", title: "On screen now", symbol: "play.rectangle", tint: Theme.blue, lines: [
            "Shows the episode you are up to; the arrows step to the episode before.",
            "Who is in it, most-seen first; ×8 means they were in eight episodes so far.",
            "Where it happens lists the places of the episode."], points: [CGPoint(x: 0.14, y: 0.153), CGPoint(x: 0.52, y: 0.242), CGPoint(x: 0.34, y: 0.805)]),
        GuideSection(id: "families", title: "Families", symbol: "person.3.sequence", tint: Theme.violet, lines: [
            "One card for each house or group of people.",
            "Tap one to open its family tree, by generation."], points: [CGPoint(x: 0.7, y: 0.15), CGPoint(x: 0.94, y: 0.245)]),
        GuideSection(id: "quiz", title: "Quiz", symbol: "questionmark.circle", tint: Theme.amber, lines: [
            "Choose how far you have watched, so nothing is spoiled.",
            "Tick the topics you want questions on.",
            "Choose 5, 10 or 15 questions.",
            "Start quiz; wrong answers are collected under To remember."], points: [CGPoint(x: 0.5, y: 0.2), CGPoint(x: 0.6, y: 0.296), CGPoint(x: 0.22, y: 0.33), CGPoint(x: 0.9, y: 0.416)]),
        GuideSection(id: "predictions", title: "Predictions", symbol: "lightbulb", tint: Theme.indigo, lines: [
            "Each card is a moment in the story where you guess what comes next.",
            "Write your guess in the box.",
            "Save my guess keeps it.",
            "The answer unlocks once you have watched past it; then mark it Nailed it, Close or Missed."], points: [CGPoint(x: 0.39, y: 0.185), CGPoint(x: 0.93, y: 0.338), CGPoint(x: 0.33, y: 0.39), CGPoint(x: 0.7, y: 0.418)]),
        GuideSection(id: "signs", title: "Signs in this app", symbol: "info.circle", tint: Theme.soft, lines: [
            "Gold = episodes and seasons. Violet = characters. Green = places and the map. Blue = search. Red-brown = spoiler. Orange = quiz. Indigo = predictions.",
            "A round badge with letters = a character; its colour shows the people they belong to.",
            "A round pin with a symbol on the map = a place; the symbol shows the kind (city, sea, mountains, forest, island, realm).",
            "Rose = my notes and the stop mark; a bookmark means \"I stopped at\".",
            "The little number with two people = how many characters are in that episode.",
            "A photo has a small coloured badge: the people the character belongs to (leaf Elf, hammer Dwarf, crown Men, walker Harfoot).",
            "Place pictures are old paintings chosen for the mood; they are not pictures from the series."])
    ]
    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(id: "0.6", date: "4 Dec 2026", items: [
            "Changed: the map now opens showing the whole of Middle-earth; zoom in from there. Pins are bigger and easier to tap, names appear when you zoom in, and the zoom buttons are round and sit on the map. Double-tap zooms in and out. The filters moved to a tray under the map and Map/List to the top bar.",
            "Fixed: a character's picture now keeps the face in view (before, Arondir showed only the top of his head). On a wide screen the picture sits beside the name.",
            "Changed: pages have a paper look with a faint grain, cards have a thin gold edge, and night colours are warmer.",
            "Changed: section headings (Connected to, Places, Seen in…) are in the storybook style: serif small capitals with a small gold diamond and a thin rule.",
            "Changed: the sidebar is calmer — standard row size, a gold bar on the row you are in, and Settings now at the top.",
            "Changed: episodes you have not reached look like sealed scrolls with a red wax seal; each season banner has a large gold numeral.",
            "Changed: a place page shows \u{201C}What happened here\u{201D} on a gold timeline, one dot per scene.",
            "New: a card zooms open into its page, the pictures on a page drift slowly, and a spoiler fades in softly (not with Reduce Motion).",
            "New: soft taps you can feel when you choose a filter or a row, press a pin, and when you answer a quiz question (right and wrong feel different).",
            "New: keyboard — ⌘F opens Search and ⌘1 to ⌘9 open the areas; cards react to a mouse pointer on the Mac.",
            "Changed: text follows your text size setting, picture credits are easier to read, and gold text is darker by day.",
            "New: pictures from the series for Gundabale, the Blue Mountains, Greenwood and Mount Doom.",
            "New: 5 places on the map — Meneltarma, the Grey Havens, Mirrormere, Dúrnost and The Grove. Lindon now sits on land (it was in the sea) and Umbar moved off the coast.",
            "Fixed: season 3 predictions checked against the episodes — Gil-galad goes to Míriel himself, Maitalle is imprisoned, Thrain challenges Durin IV, and the One Ring and Pallando answers are exact. Five earlier predictions were corrected, and hints that gave the answer away were reworded.",
            "Fixed: Families — Pharazôn is Míriel's cousin, and Tar-Palantir is Pharazôn's uncle."]),
        WhatsNewEntry(id: "0.5", date: "4 Dec 2026", items: [
            "New: a painted map of the whole Second Age, from Valinor and Númenor in the west to Rhûn in the east and Harad in the south. It fills the screen, and you can drag and zoom it.",
            "New: every character shows their picture from the series, as they look on screen. The pictures come from the Rings of Power fan wiki and are kept on your iPad after the first time, so they also show without internet.",
            "New: a character's page also shows a small photo of the actor under \u{201C}Played by\u{201D} (free photos from Wikimedia Commons).",
            "New: places show a picture from the series where the wiki has one; otherwise a classic painting chosen to match the mood, such as fiery skies for Mordor or stormy seas for the Great Sea.",
            "New: Episodes is now a wall of picture cards, with a large banner for each season.",
            "New: character, place and episode pages open with a large picture and the name over it.",
            "New: the sidebar starts with a banner taken from the map.",
            "New: Settings › Picture credits lists who made each picture and its licence.",
            "Changed: on the map, realms and regions are written on the map itself; their pins appear when you zoom in.",
            "Changed: night colours are darker and warmer."]),
        WhatsNewEntry(id: "0.4", date: "4 Dec 2026", items: [
            "New: On screen now — who is in the episode you are up to, most-seen first, with arrows to the episode before.",
            "New: Who was that? — a search that only finds people you have already met.",
            "New: Families — 12 family trees by generation, unlocked as you watch.",
            "New: Quiz — fresh questions on people, places, scenes and episodes, only from what you have watched; wrong answers are kept under To remember.",
            "New: Predictions — 31 moments to guess what happens next; the answer opens once you are past it, and you score your own guess.",
            "Changed: titles use a serif type (Apple's New York) for a look closer to the show's title cards.",
            "Changed: the sidebar is grouped: While watching, The story, Play, Mine."]),
        WhatsNewEntry(id: "0.3", date: "4 Dec 2026", items: [
            "New: Settings › Hide what I haven't watched yet. Later episodes show as a locked line; characters, places, scenes and search results from later episodes are hidden too.",
            "Choose the episode you are up to, or let it follow your “I stopped at” mark.",
            "With the setting on and no choice made yet, only the first episode shows.",
            "Fixed: notes and the stop mark are now also kept on the device, so they are not lost when iCloud is off."]),
        WhatsNewEntry(id: "0.2", date: "4 Dec 2026", items: [
            "New: tap a place on the map, then open it, to see what happened there — 174 scenes across 3 seasons, each with the episode, what happens, who is involved and what it led to.",
            "New: each scene has a My note button that opens a comment for that episode.",
            "Scenes have no exact time stamps, because no source states them; they show as scene 1, 2, 3 in story order. Some season 3 scenes are approximate.",
            "Fixed: the Ostirith tower now sits in the Southlands where the series puts it.",
            "Fixed: the map card shows how many scenes a place has."]),
        WhatsNewEntry(id: "0.1", date: "4 Dec 2026", items: [
            "New: a companion for The Lord of the Rings: The Rings of Power, made for the iPad mini (also works on iPhone, and next to your video in split view).",
            "New: Episodes — every season and episode with a recap, who is in it and where it happens.",
            "New: Who's who — every character with a drawn badge, a short plain explanation and who they are connected to.",
            "New: Map — all realms, cities, seas, mountains and forests on a map you can zoom, plus a list.",
            "New: Search — find a character, place or episode by name, other name or actor.",
            "New: My notes — comments while you watch, with an optional time in the episode.",
            "New: I stopped at — a manual mark of episode and time that follows you through iCloud and shows when and where it was saved.",
            "New: spoilers are hidden until you tap Show spoiler."])
    ]
}
