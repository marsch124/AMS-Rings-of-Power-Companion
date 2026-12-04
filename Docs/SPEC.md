# AMS Rings of Power Companion — specification (0.1)

Unofficial fan companion for *The Lord of the Rings: The Rings of Power* (seasons 1–3). iPad mini first (sidebar + large detail), also iPhone and split view next to a video. One iOS target, SwiftUI, iOS 17+. Public repository: nothing private in it.

## Data (Data/*.json, bundled, tolerant decoding)
- `characters.json` — 79 cards: id (slug), name as first seen, aka, actor, people (Elf, Dwarf, Harfoot, Human…, Orc, Maia / Istar, Other), group, role (≤10 words), who (spoiler-safe), spoiler (hidden behind a button), firstSeen, seasons, relations, places.
- `places.json` — 40 places with kind, region, who, spoiler, map position x 0–1000, y 0–700.
- `episodes.json` — 24 episodes (S1 8, S2 8, S3 8): title, US air date, recap, key moments, characters, places.
- Spoiler-safe naming: Halbrand and Sauron are two cards; The Stranger and The Dark Wizard keep their screen names, the true identity is in the hidden spoiler text. Episode pages may name the truth from the episode where the show does.
- A data test fails when any id used anywhere has no card.

## Screens
Sidebar: Search · Episodes · Who's who · Map · My notes; gear (Settings) at the bottom.
- **Search** — one field, results as you type, name matches first; finds by name, other names, actor, role, group, place kind, episode title, "s2e3". Accents ignored.
- **Episodes** — "I stopped at" card on top, then seasons. Episode page: recap, My comments, things to notice, who is in it (tiles), where it happens (chips).
- **Who's who** — filter by people; card: badge, role, people + group, actor, also called, who, spoiler, connected to, places, seen in.
- **Map** — drawn Second Age map; pins by kind (colour + symbol); labels for big things, all names from zoom 2; pinch / + / − / Reset; tap pin → card → place page; kind filter; List mode.
- **My notes** — "I stopped at" card, Add comment (starts at the stop mark), all comments in story order per episode.
- Portraits are drawn badges (colour + symbol = people, letters = name), never actor photos.

## Scenes at places (0.2)
- `events_s1.json` (74) and `events_s23.json` (100): place, episode, scene order, optional time (null everywhere: no source states one — never invent), what, who, result. Recaps rarely name places, so some placements are judgement; season 3 is thin.
- Place page "What happened here": episode chip, scene or time, My note (comment for that episode), who chips, result. Map card shows the scene count.
- Data test also checks event place, episode and character ids.

## Spoiler setting (0.3)
- Settings › "Hide what I haven't watched yet" + "I have watched up to" (an episode, or follow the stop mark). Stored like notes (key `progress`).
- When on: later episodes are locked rows; characters and places whose firstSeen is a later episode are hidden (cards with no episode stay); "Seen in", scenes, search, map follow. No choice and no mark = only episode 1.
- Notes storage: iCloud key-value when iCloud is available, else a device copy (UserDefaults, prefix `rop.`); every write also goes to the device copy.

## My notes and the stop mark
- Comment: episode, optional time (24:10, 1:02:03, or minutes), text. Return = new line, ⌘Return saves, Esc cancels. Swipe → Remove.
- Stop mark: one per account; episode + time; shows when and on which device it was saved. Newest save wins. It is manual: the app cannot see what a streaming app is playing.
- Storage: iCloud key-value store (one key per comment, one for the mark), so devices follow each other; works without iCloud on one device. `-demo` launch argument seeds invented notes in memory.

## 0.4 screens
- On screen now: characters of the episode at the stop mark / chosen limit, sorted by appearances so far; arrows step back, never past "now". Who was that?: Search restricted to metCharacters/metPlaces.
- Families (families.json, 12): generations, links (from, to, how), unlockAt, spoiler text behind a Show spoiler box.
- Quiz: QuizMaker (seeded SplitMix) builds questions from episodes up to the limit; names scrubbed from clues; topics people/places/scenes/episodes; 5/10/15; misses listed under To remember.
- Predictions (predictions.json, 31): askAt, revealAfter, setup, question, hints, answer. Guess saved with key `guess.<id>`, rating 0 missed / 1 close / 2 nailed it.
- Titles: serif navigation bar via UINavigationBarAppearance. No stills or photos from the series are used (copyright); characters stay drawn badges.

## 0.5 pictures and map
- Map: `tools/make_map.py` paints Data/Pictures/map.jpg (3000×2100, original artwork, app coordinates 1000×700). In the app it fills the height (cover), drags and zooms 1–5×, and Region/Realm pins show from 1.6× zoom, when a kind filter is on, or when selected.
- Series pictures: `tools/wiki_images.py` stores only links (Data/wiki_images.json, keys chars/<id>, places/<id>) to the infobox pictures of the-rings-of-power.fandom.com. WikiPics downloads each once into Caches/wiki and keeps it; the app prefetches all at start. Priority: series picture → actor photo / painting → drawn badge or symbol. Actor photo also shows small under "Played by".
- Pictures: Data/Pictures is a folder resource (chars/<id>.jpg, places/<id>.jpg). Character photos are free (CC/PD) photos of the actors from Wikimedia Commons; place pictures are public-domain paintings matched to the mood. Credits are in picture_credits_chars.json and picture_credits_places.json, shown in Settings › Picture credits. No stills or promo images from the series.
- Look: HeroHeader (picture, dark fade, serif title, credit), EpisodeCard (place painting with the number and title), PersonCard (photo card with a people badge), season banners (S1 Númenor, S2 Eregion, S3 Mordor).

## 0.6 name links
- `RopCore/NameLinks.swift` — `NameIndex(lib)` finds character and place names in any text. Surfaces: each card's name, its other names (except "Nobody", "The Father", "Dark Lord"), the first and last word of a character's full name when only one card has it (Nori, Poppy, Bombadil; not Durin, not Brandyfoot, no roman numerals or apostrophes), a place name before " the " (Greenwood), and "the X" for every "The X". At least 3 letters; names with brackets skipped.
- Matching: case-sensitive, accents ignored, whole words only (a hyphen counts as a word edge), longest name first, no overlaps. A surface two cards share at the same rank is never linked. If the longest name at a spot is not allowed, nothing shorter is tried there.
- App (`Links.swift`): `AppModel.linked(text, except:)` makes an AttributedString with `rop://character/<id>` / `rop://place/<id>` links; allowed only when `model.character/place(id)` is visible (spoiler setting) and not the page's own card. `LinkedText` shows it with blue links (`.tint(Theme.blue)` + per-run foreground), no underline.
- `RopStack` = NavigationStack with a path; its `openURL` turns a `rop://` link into a `Route` pushed on the path. All area screens use it (not the editor sheets or Settings). `Route.family(id)` added so Families uses value navigation too (`FamilyByID`).
- Linked texts: episode summary + Things to notice; character who + spoiler; place who + spoiler; scene what + result; family intro + the names in How they are connected; prediction setup, question, hints, answer. Not linked: quiz, notes, text inside tappable cards/rows.

## Colours (one meaning each)
Gold episodes · violet characters · green places/map · blue search and tappable names · rose my notes and the stop mark · red-brown spoiler · orange quiz · indigo predictions.

## Build / tests
`xcodegen generate`; `swift test --package-path Core` (data links, search, clock + notes, name links). Bundle id com.schabbauer.AMSRingsOfPowerCompanion.
