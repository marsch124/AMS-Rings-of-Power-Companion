# AMS Rings of Power Companion — specification (0.9)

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

## 0.7 trees, banners, Next to watch, leather map
- Families: `FamilyTree` (V07Views.swift) = one row per generation (gold roman numeral), `anchorPreference` collects each person's frame, and a curved line is drawn for every link between two visible people (links deduped by unordered pair; a person hidden by the spoiler setting drops its lines). Kin words (father, brother, cousin, married…) = solid line, others (friend of…) = dashed; the link text sits on the line (same row: an arc under the names, deeper for wider spans). Rows scroll sideways when wide. "All connections as a list" keeps the old list. `Crest` = `ShieldShape` in the colour/symbol of the house's most common people (`Family.mainPeople`).
- Banners: `ArtBanner` (120 pt, serif title + gold subtitle) with `ArtCanvas` art: quiz = crop of map.jpg (scale 2.6 around Lindon/Eriador), notes = scroll + quill, predictions = night sky, moon, rune ring. All drawn in code, no images from the series. `EmptyArt` shows the same art as an empty state in My notes and Predictions. `RuneBadge` = round gold-rimmed serif letter A–D before each quiz answer.
- Next to watch: `NextToWatch.pick` (Core, tested): stop mark with time > 0 → that episode "Continue at m:ss"; mark at 0:00 → next episode if visible, else the same; no mark → episode 1. First card on Episodes (`NextToWatchCard`, id `nextToWatch`).
- Map look: tools/make_map.py repainted as aged leather (parchment land on dark leather, burnt edges, stitched border, inked coasts with hatching, engraved lettering, compass); same 1000×700 coordinates. `MapFrame` adds the leather band, stitched thread and gold rule over it.
- Map fly: tap a pin or choose Fly to episode → `fly(to:)` animates zoom 2.6 and offset so the place is centred (0.4 s snap with Reduce Motion, else 1.1 s ease). Episode → `Pics.episodePlace`.
- Fog of the unseen (`FogLayer`, Canvas, destinationOut): dark layer with soft holes (85 units, 150 for Region/Realm) around reached places (`metPlaces`); unreached pins are hidden. Only when a progress point exists (`nowIndex`); toggle chip `fogToggle`, on by default.
- Journey: `Data/journeys.json` (13 characters; steps = episode + place taken ONLY from the scene files, never invented). `Library.journey(of:upTo:)` cuts at the episode he is at. `RouteLayer` draws a gold dotted line (quad curves), animated trim 2.2 s, a ring on the last stop. Menu chip `journeyMenu`. Data test: ids exist and the cut works.
- Official map: not an overlay. The only full map on the fan wiki (File:Amazon_Prime_Middle-earth.png) sits behind a Cloudflare check that refuses non-browser downloads, so a link-only layer cannot be fetched by the app and pins cannot be aligned. The chip `officialMap` opens the file page in the browser.
- Tests: V07Tests (journeys valid and cut at the stop; NextToWatch rule). Not tried: real iPad/Mac, two-device iCloud sync.

## 0.8 Story so far, house on the map, who is on screen
- Story so far (Episodes, directly under `NextToWatchCard`, card id `storySoFar`): one line per watched episode, "S1 · E3 Title — first sentence of that episode's summary", in story order, newest last. Episodes strictly BEFORE the Next to watch episode only (a part-way stop leaves that episode out, so no spoiler). Words come only from the `summary` in Data/episodes.json; nothing invented. Shows the last 3; button "Show all N episodes" / "Show fewer" toggles. Hidden when nothing is watched. Respects the spoiler setting (never past the chosen episode).
- House on the map: on a house's page (Families) the `Crest` is a button with the caption "Show on map". It opens Map with that house selected: the house's places are drawn full size with a gold ring, all other pins dimmed. Places = the places listed on the house's people. Only reached places are used (met places up to the stop mark / chosen episode), also when the fog switch is off. Without a progress point a note says the app does not know where he is. Chip "<family name> ✕" in the map's bottom bar names the house; tapping it clears the selection.
- Who is on screen now strip: row of round faces, most-seen first, at most 12, small ×N (episodes so far, same meaning as ×N in On screen now) under each; at the top of Episodes and of On screen now. Follows the stop mark / chosen episode. Tap a face to open the person. Hidden until a progress point exists.
- Signs: gold ring on a pin = place of the chosen house; dimmed pin = not part of it; ×N under a face = in N episodes so far; "Show on map" = crest button.
- Guide: What's new 0.8; How it works lines of episodes, map, now, families; three new lines in Signs in this app.

## 0.9 recaps, journeys, lore, theories, modes
- Episodes: "Last time on…" = collapsed card with the full `summary` of the episode just before the Next to watch episode (nothing when there is none). "Story so far" = one fold-out (DisclosureGroup) per season, the current season open, one sentence per watched episode (same rule as 0.8: strictly before the Next to watch episode, never past the spoiler limit); replaces the 0.8 "last 3 / Show all" toggle. "Names to learn" = 5 flash cards of the people met most recently; face only, a tap shows name and role; never anyone not yet met.
- Tap-face journey: person page button "Journey on the map" opens Map with that person's route; press-and-hold on a face in the faces strip does the same, a tap still opens the person.
- Map: a slider above the bottom bar sets the mark the map uses (places, routes, fog follow it); right end = the real progress point. Chip "Measure": tap two places, a dashed dark line and the text "about N miles, about X days on foot or Y by ship — a rough guess from the drawn map, not from the series". Chip "Journeys" picks several people at once; each route has its own colour (gold, blue, red, green, purple, in the order added); chip shows "Journeys: N". Place page: "How far is it?" and "Last seen here" (people whose latest scene up to the mark was at that place).
- Person page: "Not to be confused with" (same first name, or listed lookalikes; only people met); web of connections (person in the middle, met people connected to them around, tap a face); "Add my own picture" / "Change my picture" / "Remove my picture" (photo from the library, stored on this device only, not in iCloud); same on place pages.
- Rings and the fallen (new sidebar row under The story): "Rings and swords" = where each ring or sword is at the end of the episode you are up to (data hand-built from the episode recaps, not all checked); "The fallen" = people who have died on screen so far, with the episode, face grey-toned. Both stop at the mark and need "I stopped at".
- Families: switch "Houses | Pairs". Pairs = friends, allies, couples, family, enemies, each with a one-line how they met, only for people you have met.
- My theories (new row under Mine): write a theory, mark it later Right, Close or Wrong (Still open until then); syncs like notes. Marks mean the same as Nailed it / Close / Missed in Predictions.
- Notes: when writing a comment, "Use the time I stopped at" fills episode and time from the stop mark. My notes has a share button: all comments as plain text in story order.
- Quiz: wrong answers return as "Try again: N questions you missed" after 3 days, then 7, then 14 if missed again; a right answer clears them.
- Wait, who?: small speech-bubble button at the bottom right of every screen; opens "Who was that?" (people and places met so far) already filled with the last person or place opened.
- Settings › Watching mode: Theatre mode (forced dark and dimmed), Sofa mode (larger text and larger faces).
- Signs: "Journeys: N" chip; route colours; ruler chip "Measure" (green when on); dashed dark line = measured distance; "!" triangle box = not to be confused with; theory marks (hourglass Open, star Right, half circle Close, cross Wrong); grey-toned face = has died; speech-bubble "Wait, who?".
- Guide: What's new 0.9; How it works lines of episodes, map, mine, families, quiz; new sections lore, theories, modes, waitwho (lines only, no pictures); six new lines in Signs in this app.

## 0.10 name links
- `RopCore/NameLinks.swift` — `NameIndex(lib)` finds character and place names in any text. Surfaces: each card's name, its other names (except "Nobody", "The Father", "Dark Lord"), the first and last word of a character's full name when only one card has it (Nori, Poppy, Bombadil; not Durin, not Brandyfoot, no roman numerals or apostrophes), a place name before " the " (Greenwood), and "the X" for every "The X". At least 3 letters; names with brackets skipped.
- Matching: case-sensitive, accents ignored, whole words only (a hyphen counts as a word edge), longest name first, no overlaps. A surface two cards share at the same rank is never linked. If the longest name at a spot is not allowed, nothing shorter is tried there.
- App (`Links.swift`): `AppModel.linked(text, except:)` makes an AttributedString with `rop://character/<id>` / `rop://place/<id>` links; allowed only when `model.character/place(id)` is visible (spoiler setting) and not the page's own card. `LinkedText` shows it with blue links (`.tint(Theme.blue)` + per-run foreground), no underline.
- `RopStack` = NavigationStack with a path; its `openURL` turns a `rop://` link into a `Route` pushed on the path. All area screens use it (not the editor sheets or Settings). `Route.family(id)` added so Families uses value navigation too (`FamilyByID`).
- Linked texts: episode summary + Things to notice; character who + spoiler; place who + spoiler; scene what + result; family intro + the names in How they are connected; prediction setup, question, hints, answer. Not linked: quiz, notes, text inside tappable cards/rows.

## Colours (one meaning each)
Gold episodes · violet characters · green places/map · blue search and tappable names · rose my notes and the stop mark · red-brown spoiler · orange quiz · indigo predictions.

## Build / tests
`xcodegen generate`; `swift test --package-path Core` (data links, search, clock + notes, name links). Bundle id com.schabbauer.AMSRingsOfPowerCompanion.

## 0.10.1 course line
- Settings > How it works: the first line, "Course: learn it with a practice screen" (`guide-course`), opens https://claude.ai/artifact/EX8KJyxmMnaRkJGRYUcYYb in the browser. Guide: What's new 0.10.1.
