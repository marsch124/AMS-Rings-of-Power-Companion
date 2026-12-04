import SwiftUI

struct GuideSection: Identifiable { let id: String; let title: String; let symbol: String; let tint: Color; let lines: [String] }
struct WhatsNewEntry: Identifiable { let id: String; let date: String; let items: [String] }

enum Guide {
    static let howItWorks: [GuideSection] = [
        GuideSection(id: "search", title: "Search", symbol: "magnifyingglass", tint: Theme.blue, lines: [
            "Type a name you just heard; answers appear as you type.",
            "Other names work too, and so does the actor's name.",
            "Tap an answer to open its card."]),
        GuideSection(id: "episodes", title: "Episodes", symbol: "tv", tint: Theme.gold, lines: [
            "Every season and episode, with a short recap.",
            "Open an episode to see who is in it and where it happens.",
            "Tap any character or place to read about them.",
            "Names in blue inside a text can be tapped too: Finrod, Sauron or Eregion open their card."]),
        GuideSection(id: "who", title: "Who's who", symbol: "person.2", tint: Theme.violet, lines: [
            "Every character with a drawn badge: its colour shows the people (Elf, Dwarf, Harfoot, Human, Orc).",
            "The buttons at the top show one people only.",
            "A card shows who they are, who they are connected to, and where you saw them."]),
        GuideSection(id: "map", title: "Map", symbol: "map", tint: Theme.forest, lines: [
            "A painted map of the whole Second Age; drag it and pinch to zoom.",
            "Realm and region pins appear when you zoom in.",
            "A drawn map of Middle-earth in the Second Age; pinch or use + and − to zoom, drag to move.",
            "Tap a pin to read about the place; tap the card to open it.",
            "A place page lists what happened there: the episode, the scene, who was involved and what it led to.",
            "No exact times yet: scenes are in story order. Tap My note on a scene to write your own time.",
            "The buttons at the top show one kind of place; List shows them all in a list."]),
        GuideSection(id: "mine", title: "My notes", symbol: "pencil.and.list.clipboard", tint: Theme.rose, lines: [
            "I stopped at: mark the episode and time where you paused; it shows who saved it, when and on which device.",
            "Add comment: write what you think while you watch; the time is optional.",
            "Comments sit in story order, and also on their episode page. Swipe a comment to Remove it.",
            "Everything is kept in iCloud, so it follows you to your other devices."]),
        GuideSection(id: "spoilers", title: "Spoilers", symbol: "eye", tint: Theme.rust, lines: [
            "Settings › Hide what I haven't watched yet: later episodes show as locked.",
            "Choose the episode you are up to, or follow your “I stopped at” mark.",
            "Characters, places, scenes and search results first seen later are hidden too.",
            "A card tells only what you know by that point.",
            "Later twists sit behind Show spoiler; tap it only if you want to know."]),
        GuideSection(id: "now", title: "On screen now", symbol: "play.rectangle", tint: Theme.blue, lines: [
            "Shows who is in the episode you are up to, most-seen first.",
            "Use the arrows to step to the episode before.",
            "Who was that? searches only people you have already met."]),
        GuideSection(id: "families", title: "Families", symbol: "person.3.sequence", tint: Theme.violet, lines: [
            "A family tree for each house, by generation.",
            "A family unlocks when you reach its episode; later twists sit behind Show spoiler."]),
        GuideSection(id: "quiz", title: "Quiz", symbol: "questionmark.circle", tint: Theme.amber, lines: [
            "Pick topics and how many questions; the questions are made fresh each time.",
            "Questions only use episodes up to where you are, so nothing is spoiled.",
            "Wrong answers are collected under To remember."]),
        GuideSection(id: "predictions", title: "Predictions", symbol: "lightbulb", tint: Theme.indigo, lines: [
            "A moment in the story where you guess what comes next.",
            "Write your guess; the answer unlocks once you have watched past it.",
            "Then mark it Nailed it, Close or Missed."]),
        GuideSection(id: "signs", title: "Signs in this app", symbol: "info.circle", tint: Theme.soft, lines: [
            "Gold = episodes and seasons. Violet = characters. Green = places and the map. Blue = search, and names you can tap. Red-brown = spoiler. Orange = quiz. Indigo = predictions.",
            "A name in blue inside a text = tap it to open that character or place. Names you have not met yet stay plain.",
            "A round badge with letters = a character; its colour shows the people they belong to.",
            "A round pin with a symbol on the map = a place; the symbol shows the kind (city, sea, mountains, forest, island, realm).",
            "Rose = my notes and the stop mark; a bookmark means \"I stopped at\".",
            "The little number with two people = how many characters are in that episode.",
            "A photo has a small coloured badge: the people the character belongs to (leaf Elf, hammer Dwarf, crown Men, walker Harfoot).",
            "Place pictures are old paintings chosen for the mood; they are not pictures from the series."])
    ]
    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(id: "0.6", date: "4 Dec 2026", items: [
            "New: names inside the texts are links. Tap Finrod, Sauron, Galadriel, Eregion or any other character or place to open its card; Back brings you to where you were.",
            "Where: episode recaps and Things to notice, character and place texts, the spoiler texts, What happened here (the scene and what it led to), family introductions and How they are connected, and Predictions (setup, question, hints and answer).",
            "The links are blue and not underlined, so the text stays calm to read.",
            "Short names work too: Nori, Poppy, Bombadil, the Stranger. Accents do not matter (Numenor finds Númenor).",
            "A name that belongs to two people, such as plain Durin, stays plain, so a link never opens the wrong card.",
            "With Hide what I haven't watched yet on, names you have not met yet stay plain words, so a link never spoils.",
            "A page does not link to itself: on Galadriel's page her own name stays plain.",
            "Changed: a family now opens the same way as every other page.",
            "Not linked: the quiz (a link could give the answer away) and your own notes (a tap there opens the note to edit)."]),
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
