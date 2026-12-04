# AMS Rings of Power Companion — specification (0.6)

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

## 0.6 look and feel
- Map: shown whole first (aspect-fit, `w = min(width, height/0.7)`), zoom 1…5, double-tap toggles 2.2×/whole, pinch, drag (clamped). Pins have a 44-pt hit area (counter-scaled with zoom), VoiceOver label "name, kind", `accessibilityZoomAction`. Names show when zoomed ≥1.5 or selected; realms/regions only when zoomed ≥1.6 or a kind filter is on. Round 44-pt zoom buttons (+, −, whole map) on the map's top-right corner. Kind filters live in a parchment tray under the map; Map/List picker in the top bar. Painted map has a double-rule frame (`MapFrame`); the compass rose is part of the painting. 45 places (5 added: meneltarma, grey-havens, mirrormere, durnost, the-grove; lindon and umbar moved).
- Faces: `PicView(faces:)` centres the crop on the face found once by Vision (`Faces`, fallback x .5 / y .28, kept in memory). Used for character heroes, person cards, avatars, actor avatar. On a regular-width screen a portrait hero is split: 3:4 picture beside the name; on compact it is at least 420 pt tall.
- Paper: `Paper()` = warm paper + fixed procedural grain (Canvas, seeded; no image). Night paper 0x15110E, card 0x221C17, night 0x0E0B09. `parchmentCard()` = card + gold hairline. Gold text by day 0x8A5A0C (contrast). `SectionTitle` = serif small caps, kerning 1.2, gold diamond, thin rule; trait header.
- Sidebar: `.sidebar` list style, balanced split view, column 260–340; standard row text; chosen row = gold wash + 4-pt gold bar (`SelectedRowBackground`); Settings gear in the top bar; banner 110 pt (hidden from VoiceOver).
- Episodes: locked episodes = sealed scroll (dark gradient, red `seal.fill` + lock, italic serif text); season banner carries a large roman numeral (I, II, III) at bottom right.
- Place page: "What happened here" on a gold timeline (rail + dot per scene).
- Motion (not with Reduce Motion): slow 14-s drift (scale 1→1.06) on hero pictures; cards zoom open into their page (`matchedTransitionSource` + `.zoom`, iOS 18+; slide on iOS 17); spoiler appears with `.blurReplace`.
- Touch feedback (`sensoryFeedback`): selection on filters, sidebar rows and map filters; light impact on episode/person cards; medium impact when a pin is chosen; success/error on a quiz answer.
- Keyboard and pointer: ⌘F = Search, ⌘1…⌘9 = the nine areas in sidebar order (My notes has none); `hoverEffect(.highlight)` on cards. Chips have a 6-pt larger hit area. Reading width capped at 720 pt.
- Text: hero credit is a `caption2` white text on a dark capsule; episode number and map names use text styles; season numeral and hero heights scale (`ScaledMetric`).
- Data checks (4 Dec): season 3 predictions and families checked against Wikipedia and the fan wiki; 4 new series pictures (gundabale, blue-mountains, greenwood, mount-doom). Pictures for 27 characters/places remain drawn badges/paintings because the wiki has no usable page or picture (or it spoils a twist).

## Colours (one meaning each)
Gold episodes · violet characters · green places/map · blue search · rose my notes and the stop mark · red-brown spoiler · orange quiz · indigo predictions.

## Build / tests
`xcodegen generate`; `swift test --package-path Core` (data links, search, clock + notes). Bundle id com.schabbauer.AMSRingsOfPowerCompanion.
