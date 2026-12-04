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
            "Round faces at the top show who is on screen now; tap one to open the person.",
            "Next to watch opens where you stopped, or at the next episode.",
            "Story so far recaps, in one sentence each, the episodes you have watched.",
            "I stopped at shows your mark; Change moves it.",
            "Every season is a banner, with its episodes below.",
            "Open an episode for its recap, who is in it and where it happens."], points: [CGPoint(x: 0.3, y: 0.2), CGPoint(x: 0.5, y: 0.33), CGPoint(x: 0.5, y: 0.51), CGPoint(x: 0.5, y: 0.66), CGPoint(x: 0.5, y: 0.8), CGPoint(x: 0.26, y: 0.97)]),
        GuideSection(id: "who", title: "Who's who", symbol: "person.2", tint: Theme.violet, lines: [
            "The round badge colour shows the people: Elf, Dwarf, Harfoot, Human, Orc.",
            "The buttons at the top show one people only.",
            "Tap a card to see who they are, who they are connected to, and where you saw them."], points: [CGPoint(x: 0.52, y: 0.185), CGPoint(x: 0.5, y: 0.12), CGPoint(x: 0.3, y: 0.3)]),
        GuideSection(id: "map", title: "Map", symbol: "map", tint: Theme.forest, lines: [
            "The map is drawn on leather; the round buttons zoom it, drag to move.",
            "Tap a pin and the map flies to it; open it to read what happened there.",
            "Fog of the unseen keeps places you have not reached dark.",
            "A house chip shows which house is on; its places have a gold ring, the others fade. Tap the chip to clear it.",
            "Journey draws a character's route as a gold dotted line, up to where you are.",
            "Fly to episode jumps to an episode's place. Official map opens the series' own map in your browser."], points: [CGPoint(x: 0.95, y: 0.34), CGPoint(x: 0.52, y: 0.41), CGPoint(x: 0.12, y: 0.963), CGPoint(x: 0.34, y: 0.963), CGPoint(x: 0.5, y: 0.963), CGPoint(x: 0.64, y: 0.963)]),
        GuideSection(id: "mine", title: "My notes", symbol: "pencil.and.list.clipboard", tint: Theme.rose, lines: [
            "The banner is a scroll and quill; with no notes yet, a picture invites you to write the first.",
            "I stopped at: mark the episode and time where you paused.",
            "Add comment: write what you think while you watch; the time is optional.",
            "Comments sit in story order under their episode; swipe one to Remove it."], points: [CGPoint(x: 0.5, y: 0.17), CGPoint(x: 0.5, y: 0.3), CGPoint(x: 0.5, y: 0.39), CGPoint(x: 0.5, y: 0.49)]),
        GuideSection(id: "spoilers", title: "Spoilers", symbol: "eye", tint: Theme.rust, lines: [
            "Turn on Hide what I haven't watched yet: later episodes show as locked.",
            "Choose the episode you are up to, or follow your “I stopped at” mark.",
            "Later people, places, scenes and search results stay hidden, and twists sit behind Show spoiler."], points: [CGPoint(x: 0.72, y: 0.37), CGPoint(x: 0.42, y: 0.416), CGPoint(x: 0.46, y: 0.497)]),
        GuideSection(id: "now", title: "On screen now", symbol: "play.rectangle", tint: Theme.blue, lines: [
            "The arrows step to the episode before.",
            "Faces on top show who is on screen now, most-seen first; tap one to open the person.",
            "Below, the same people as cards; ×8 means they were in eight episodes so far.",
            "Where it happens lists the places of the episode."], points: [CGPoint(x: 0.06, y: 0.153), CGPoint(x: 0.5, y: 0.215), CGPoint(x: 0.52, y: 0.45), CGPoint(x: 0.34, y: 0.915)]),
        GuideSection(id: "families", title: "Families", symbol: "person.3.sequence", tint: Theme.violet, lines: [
            "One card for each house; on its page the crest is a Show on map button.",
            "Tap one to open its family tree: a row for each generation, a line for each link.",
            "A solid line is family; a dashed line is a friend or ally. Tap a face to open the person."], points: [CGPoint(x: 0.07, y: 0.19), CGPoint(x: 0.5, y: 0.4), CGPoint(x: 0.13, y: 0.47)]),
        GuideSection(id: "quiz", title: "Quiz", symbol: "questionmark.circle", tint: Theme.amber, lines: [
            "The banner is a piece of the map. Choose how far you have watched, so nothing is spoiled.",
            "Tick the topics you want questions on.",
            "Choose 5, 10 or 15 questions.",
            "Start quiz. Answers are marked A, B, C, D; wrong ones are collected under To remember."], points: [CGPoint(x: 0.5, y: 0.14), CGPoint(x: 0.33, y: 0.37), CGPoint(x: 0.5, y: 0.44), CGPoint(x: 0.5, y: 0.49)]),
        GuideSection(id: "predictions", title: "Predictions", symbol: "lightbulb", tint: Theme.indigo, lines: [
            "The banner is a night sky with a rune ring. Each card is a moment where you guess what comes next.",
            "Write your guess in the box.",
            "Save my guess keeps it.",
            "The answer unlocks once you have watched past it; then mark it Nailed it, Close or Missed."], points: [CGPoint(x: 0.5, y: 0.17), CGPoint(x: 0.5, y: 0.46), CGPoint(x: 0.2, y: 0.51), CGPoint(x: 0.45, y: 0.54)]),
        GuideSection(id: "signs", title: "Signs in this app", symbol: "info.circle", tint: Theme.soft, lines: [
            "Gold = episodes and seasons. Violet = characters. Green = places and the map. Blue = search. Red-brown = spoiler. Orange = quiz. Indigo = predictions.",
            "A round badge with letters = a character; its colour shows the people they belong to.",
            "A round pin with a symbol on the map = a place; the symbol shows the kind (city, sea, mountains, forest, island, realm).",
            "Rose = my notes and the stop mark; a bookmark means \"I stopped at\".",
            "The little number with two people = how many characters are in that episode.",
            "A photo has a small coloured badge: the people the character belongs to (leaf Elf, hammer Dwarf, crown Men, walker Harfoot).",
            "A shield = a house; its colour and mark are those of its people. A gold roman numeral beside a family tree row = the generation.",
            "On the map, a dark fog = a place you have not reached yet. A gold dotted line = a character's route; the ring is where they are now.",
            "A gold ring on a map pin = a place of the house you chose with Show on map; a dimmed pin = not part of that house.",
            "Show on map under a crest = the crest is a button; it opens the map with that house's places lit. The House chip with a cross in the map's bottom bar clears it.",
            "×N under a round face = in N episodes so far; it means the same as ×N in On screen now.",
            "A round letter A, B, C or D in the quiz = the answer choice.",
            "Place pictures are old paintings chosen for the mood; they are not pictures from the series."])
    ]
    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(id: "0.8", date: "4 Dec 2026", items: [
            "New: Story so far, a card on Episodes right under Next to watch. It lists one sentence for each episode you have watched, in story order, newest last, like S1 · E3 Title and then the first sentence of its recap. It shows the last 3; Show all N episodes opens the rest and Show fewer closes them again.",
            "New: Story so far stops before the episode you are about to watch. If you stopped part-way in an episode, that episode is not in the list, so nothing is spoiled. The words are only the recaps already in the app; nothing is made up.",
            "New: Story so far is hidden until you have watched something, and it never goes past the episode chosen in the spoiler setting.",
            "New: House on the map. On a house's page the crest is now a button with the words Show on map under it. It opens the Map with that house's places ringed in gold at full size, and every other pin dimmed.",
            "New: only places you have reached are used (up to your stop mark or chosen episode), even when Fog of the unseen is off. If you have not told the app where you are, a note says so. The places come from the places of the house's people.",
            "New: a chip with the house name and a cross sits in the map's bottom bar and shows which house is on. Tap it to clear it.",
            "New: Who is on screen now, a row of round faces at the top of Episodes and at the top of On screen now. The most-seen come first, up to 12, with a small ×N under each face for the number of episodes so far. It follows your stop mark or chosen episode. Tap a face to open the person.",
            "New: the faces row stays hidden until you have told the app where you are.",
            "Changed: the Families crest is now tappable on a house's page. Everything else about Families is as in 0.7.",
            "Changed: How it works (Episodes, Map, On screen now, Families) and Signs in this app tell about the new parts."]),
        WhatsNewEntry(id: "0.7", date: "4 Dec 2026", items: [
            "New: Families are real family trees. Each person sits in a row for their generation (I, II, III) and a line joins every link: a solid line for family, a dashed line for friends and allies, with the link written on it. Tap a face to open the person. The old list is kept under All connections as a list.",
            "New: every house has a crest, a shield in the colour of its people (blue Elves, copper Dwarves, rose Men, green Harfoots) with their mark on it. It shows in the list and on the family page.",
            "New: Quiz, My notes and Predictions open with a drawn banner: a piece of the map, a scroll with a quill, and a night sky with a rune ring. My notes and Predictions show the same art as an invitation when they are empty.",
            "New: quiz answers are marked with rune-style letters A, B, C, D.",
            "New: Next to watch, the first card of Episodes. It opens at your stop mark (Continue at 24:10), or at the next episode when your mark is at the start, or at episode 1 when you have no mark.",
            "Changed: the map is redrawn as aged leather with a stitched edge, dark inked coastlines and engraved lettering. It is original art, not a copy of the series' map.",
            "New: the map flies. Tap a pin, or choose Fly to episode, and the map sweeps and zooms to the place.",
            "New: Fog of the unseen. Places you have not reached yet stay dark, with no pin and no name. Turn it off with its button.",
            "New: Journey. Pick a character and their route appears as a gold dotted line from place to place, drawn up to the episode you are at; a ring marks where they are now. 13 characters have a route.",
            "New: Official map, a button that opens the series' own map on the fan wiki in your browser. It could not be shown under our pins: the wiki's picture server refuses apps, so it opens as a link only.",
            "Fixed: the Families list now has the paper background; a place with one scene says 1 scene, not 1 scenes.",
            "Not tried yet: a real iPad or Mac, and sync of notes and the stop mark between two devices (the simulators have no iCloud). Please write a note on one device and check that it shows on the other."]),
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
