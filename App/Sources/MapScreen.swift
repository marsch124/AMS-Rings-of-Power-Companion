import SwiftUI
import RopCore

struct MapScreen: View {
    @EnvironmentObject var model: AppModel
    @State private var mode = "Map"
    @State private var selected: String?
    @State private var zoom: CGFloat = 1
    @State private var base: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var dragBase: CGSize = .zero
    @State private var kinds: Set<String> = []
    @State private var fog = true
    @State private var pendingEpisode: String?
    @State private var routes: [String] = []
    @State private var sliderIdx: Double?
    @State private var measure = false
    @State private var measureA: String?
    @State private var measureB: String?
    static let routeColors: [Color] = [Color(light: 0xE8B923, dark: 0xF0C63C), Color(light: 0x2F7DB5, dark: 0x5AA6DB), Color(light: 0xB5473D, dark: 0xE0675B), Color(light: 0x3F8F57, dark: 0x5DBB78), Color(light: 0x8A55B5, dark: 0xB07DDB)]
    @State private var routeDraw: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    static let officialMapPage = URL(string: "https://the-rings-of-power.fandom.com/wiki/File:Amazon_Prime_Middle-earth.png")!

    var allKinds: [String] { Array(Set(model.places.map(\.kind))).sorted() }
    /// With the fog on, places he has not reached yet stay dark: no pin, no name.
    var fogOn: Bool { fog && model.nowIndex != nil }
    /// Where the map "is" in the story: the slider, else where he is.
    var mapNow: Int? { guard let n = model.nowIndex else { return nil }; return sliderIdx.map { min(Int($0), n) } ?? n }
    var reached: Set<String> { mapNow.map { model.reached(upTo: $0) } ?? [] }
    var visible: [Place] { model.places.filter { $0.id != "middle-earth" && (kinds.isEmpty || kinds.contains($0.kind)) && (!fogOn || reached.contains($0.id) || housePins.contains($0.id)) } }
    var house: Family? { model.houseOnMap.flatMap { id in model.lib.families.first { $0.id == id } } }
    var housePins: Set<String> { house.map { model.housePlaceIDs($0) } ?? [] }
    var journeyChars: [Character] { model.lib.journeys.compactMap { j in model.character(j.character) }.sorted { $0.name < $1.name } }
    func routeStops(_ c: String) -> [Place] {
        model.lib.journey(of: c, upTo: mapNow ?? model.limit).compactMap { model.place($0.place) }
    }

    var body: some View {
        RopStack {
            VStack(spacing: 0) {
                if mode == "Map" { mapView; tray } else { list }
            }
            .onAppear { if let j = model.journeyRequest { followRouteOnce(j) } }
            .onChange(of: model.journeyRequest) { _, j in if let j { followRouteOnce(j) } }
            .background(Paper()).navigationTitle("Map").navigationBarTitleDisplayMode(.inline).ropDestinations()
            .toolbar { ToolbarItem(placement: .principal) {
                Picker("View", selection: $mode) { Text("Map").tag("Map"); Text("List").tag("List") }.pickerStyle(.segmented).frame(width: 200)
            } }
        }
    }

    /// The parchment tray under the map: filters by kind of place.
    var slider: some View {
        Group {
            if let now = model.nowIndex, now > 0 {
                let cur = min(Int(sliderIdx ?? Double(now)), now), e = model.lib.episodes[cur]
                HStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath").foregroundStyle(Theme.forest)
                    Slider(value: Binding(get: { Double(cur) }, set: { sliderIdx = Int($0) == now ? nil : $0 }), in: 0...Double(now), step: 1).tint(Theme.forest).accessibilityIdentifier("mapSlider")
                        .accessibilityLabel("Map in the story").accessibilityValue("Season \(e.season), episode \(e.number)")
                    Text("S\(e.season) · E\(e.number)").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(Theme.forest).frame(minWidth: 54)
                }.padding(.horizontal).padding(.vertical, 4).background(Theme.card)
            }
        }
    }
    var tray: some View {
        VStack(spacing: 0) { slider; trayChips }
    }
    var trayChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                if model.nowIndex != nil {
                    Button { withAnimation(.easeInOut(duration: 0.4)) { fog.toggle() } } label: { Chip(text: "Fog of the unseen", symbol: fog ? "cloud.fog.fill" : "cloud.fog", tint: fog ? Theme.indigo : Theme.soft) }
                        .buttonStyle(.plain).accessibilityIdentifier("fogToggle").accessibilityValue(fog ? "On" : "Off")
                }
                if let h = house {
                    Button { withAnimation(.easeInOut(duration: 0.3)) { model.houseOnMap = nil } } label: { Chip(text: "\(h.name) ✕", symbol: "shield.fill", tint: Theme.gold) }
                        .buttonStyle(.plain).accessibilityIdentifier("houseChip").accessibilityLabel("Showing \(h.name). Tap to clear.")
                }
                Button { withAnimation { measure.toggle(); measureA = nil; measureB = nil } } label: { Chip(text: "Measure", symbol: "ruler", tint: measure ? Theme.forest : Theme.soft) }
                    .buttonStyle(.plain).accessibilityIdentifier("measureChip").accessibilityValue(measure ? "On" : "Off")
                if house != nil && housePins.isEmpty {
                    Chip(text: model.nowIndex == nil ? "Tell me where you are to see its places" : "No places reached yet", symbol: "info.circle", tint: Theme.soft)
                }
                if !journeyChars.isEmpty {
                    Menu {
                        Button("Clear all routes") { routes = [] }
                        ForEach(journeyChars) { c in Button { followRoute(c.id) } label: { Label(c.name, systemImage: routes.contains(c.id) ? "checkmark" : "circle") } }
                    } label: { Chip(text: routes.isEmpty ? "Journeys" : "Journeys: \(routes.count)", symbol: "point.topleft.down.to.point.bottomright.curvepath", tint: routes.isEmpty ? Theme.soft : Theme.gold) }
                        .accessibilityIdentifier("journeyMenu")
                }
                Menu {
                    ForEach(model.episodes.enumerated().filter { !fogOn || $0.offset <= (model.nowIndex ?? 0) }.map(\.element)) { e in Button("S\(e.season) · E\(e.number) · \(e.title)") { pendingEpisode = e.id } }
                } label: { Chip(text: "Fly to episode", symbol: "paperplane", tint: Theme.forest) }.accessibilityIdentifier("flyMenu")
                Link(destination: MapScreen.officialMapPage) { Chip(text: "Official map", symbol: "arrow.up.right.square", tint: Theme.blue) }
                    .accessibilityIdentifier("officialMap")
                ForEach(allKinds, id: \.self) { k in
                    Button { if kinds.contains(k) { kinds.remove(k) } else { kinds.insert(k) } } label: {
                        Chip(text: k, symbol: Theme.symbol(forKind: k), tint: Theme.tint(forKind: k)).overlay(Capsule().stroke(kinds.contains(k) ? Theme.tint(forKind: k) : .clear, lineWidth: 1.5))
                    }.buttonStyle(.plain).sensoryFeedback(.selection, trigger: kinds)
                }
            }.padding(.horizontal).padding(.vertical, 8)
        }.background(Theme.card).overlay(alignment: .top) { Rectangle().fill(Theme.goldLight.opacity(0.5)).frame(height: 1) }
    }

    @State private var view = CGSize(width: 1, height: 1)
    func clamp(_ o: CGSize, _ w: CGFloat, _ h: CGFloat, zoom z: CGFloat? = nil) -> CGSize {
        let zz = z ?? zoom
        let mx = max(0, (w * zz - view.width) / 2), my = max(0, (h * zz - view.height) / 2)
        return CGSize(width: min(mx, max(-mx, o.width)), height: min(my, max(-my, o.height)))
    }

    var list: some View {
        List(visible) { p in
            NavigationLink(value: Route.place(p.id)) {
                HStack(spacing: 12) { Thumb(key: "places/\(p.id)", image: Pics.place(p.id), symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind))
                    VStack(alignment: .leading) { Text(p.name).font(.headline); Text(p.kind).font(.footnote).foregroundStyle(Theme.soft) } }
            }.listRowBackground(Theme.card)
        }.listStyle(.plain).scrollContentBackground(.hidden)
    }

    /// The fly-through: the map sweeps to a place, like the show's map transitions.
    func fly(to p: Place, _ w: CGFloat, _ h: CGFloat) {
        if fogOn && !reached.contains(p.id) { return }
        selected = p.id
        let z: CGFloat = 2.6
        let px = (p.x / 1000 - 0.5) * w, py = (p.y / 700 - 0.5) * h
        let anim: Animation = reduceMotion ? .snappy : .easeInOut(duration: 1.1)
        withAnimation(anim) { zoom = z; base = z; offset = clamp(CGSize(width: -px * z, height: -py * z), w, h, zoom: z); dragBase = offset }
    }
    func followRoute(_ id: String) {
        if let i = routes.firstIndex(of: id) { routes.remove(at: i); return }
        routes.append(id)
        routeDraw = reduceMotion ? 1 : 0
        if !reduceMotion { DispatchQueue.main.async { withAnimation(.easeInOut(duration: 2.2)) { routeDraw = 1 } } }
    }
    func measureTap(_ p: Place) {
        if measureA == nil || measureB != nil { measureA = p.id; measureB = nil } else { measureB = p.id }
    }
    func followRouteOnce(_ id: String) {
        if !routes.contains(id) { followRoute(id) }
        model.journeyRequest = nil
    }
    func flyToEpisode(_ id: String, _ w: CGFloat, _ h: CGFloat) {
        guard let e = model.episode(id) else { return }
        let pid = Pics.episodePlace(e)
        if let p = model.place(pid) ?? e.places.compactMap({ model.place($0) }).first(where: { $0.id != "middle-earth" }) { fly(to: p, w, h) }
    }

    func zoomBy(_ f: CGFloat, _ w: CGFloat, _ h: CGFloat) { withAnimation(.snappy) { zoom = min(5, max(1, zoom * f)); base = zoom; offset = clamp(offset, w, h); dragBase = offset } }

    var mapView: some View {
        GeometryReader { geo in
            // The whole map is visible first (fit, not fill); zoom in from there.
            let w = min(geo.size.width, geo.size.height / 0.7), h = w * 0.7
            ZStack(alignment: .bottom) {
                ZStack {
                    MapArt().frame(width: w, height: h)
                        .onTapGesture(count: 2) { if zoom > 1.01 { withAnimation(.snappy) { zoom = 1; base = 1; offset = .zero; dragBase = .zero } } else { zoomBy(2.2, w, h) } }
                    if fogOn { FogLayer(places: model.lib.places.filter { reached.contains($0.id) && $0.id != "middle-earth" }, w: w, h: h).allowsHitTesting(false).transition(.opacity) }
                    ForEach(Array(routes.enumerated()), id: \.element) { i, c in RouteLayer(stops: routeStops(c), w: w, h: h, zoom: zoom, draw: routeDraw, tint: Self.routeColors[i % Self.routeColors.count]).allowsHitTesting(false) }
                    if let a = measureA.flatMap({ model.place($0) }), let b = measureB.flatMap({ model.place($0) }) {
                        Path { $0.move(to: CGPoint(x: a.x / 1000 * w, y: a.y / 700 * h)); $0.addLine(to: CGPoint(x: b.x / 1000 * w, y: b.y / 700 * h)) }
                            .stroke(Color(light: 0x2B2014, dark: 0x2B2014), style: StrokeStyle(lineWidth: 2.5 / zoom, lineCap: .round, dash: [7 / zoom, 5 / zoom])).allowsHitTesting(false)
                    }
                    ForEach(visible.filter { selected == $0.id || zoom >= 1.6 || !kinds.isEmpty || housePins.contains($0.id) || !["Region", "Realm"].contains($0.kind) }) { p in
                        let big = selected == p.id
                        let inHouse = housePins.contains(p.id), dim = house != nil && !housePins.isEmpty && !inHouse
                        VStack(spacing: 1) {
                            Image(systemName: Theme.symbol(forKind: p.kind)).font(.system(size: big ? 15 : 10, weight: .bold)).foregroundStyle(Color(light: 0xFFF6DC, dark: 0xFFF6DC))
                                .frame(width: big ? 32 : 22, height: big ? 32 : 22)
                                .background(RadialGradient(colors: [Theme.tint(forKind: p.kind), Theme.tint(forKind: p.kind).opacity(0.75)], center: .topLeading, startRadius: 1, endRadius: 30), in: Circle())
                                .overlay(Circle().stroke(Color(light: 0xD9B25C, dark: 0xD9B25C), lineWidth: big || inHouse ? 3 : 1.5))
                                .overlay(Circle().stroke(Color.white.opacity(inHouse ? 0.9 : 0), lineWidth: 1).padding(-3))
                                .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                            if big || zoom >= 1.5 {
                                Text(p.name).font(.system(.caption2, design: .serif).weight(.semibold)).foregroundStyle(Color(light: 0x2B2014, dark: 0x2B2014))
                                    .padding(.horizontal, 4).padding(.vertical, 1).background(Color(light: 0xF3E6C4, dark: 0xF3E6C4).opacity(0.9), in: RoundedRectangle(cornerRadius: 3)).fixedSize()
                            }
                        }
                        .frame(minWidth: zoom >= 2 ? 44 : 30, minHeight: zoom >= 2 ? 44 : 30)
                        .opacity(dim ? 0.3 : 1).scaleEffect(1 / zoom).contentShape(Rectangle())
                        .position(x: p.x / 1000 * w, y: p.y / 700 * h)
                        .onTapGesture { if measure { measureTap(p) } else { fly(to: p, w, h) } }
                        .accessibilityElement(children: .ignore).accessibilityLabel("\(p.name), \(p.kind)").accessibilityValue(inHouse ? "Place of \(house?.name ?? "the house")" : "").accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("pin-\(p.id)")
                    }
                }
                .frame(width: w, height: h)
                .overlay(MapFrame(scale: zoom).allowsHitTesting(false))
                .scaleEffect(zoom).offset(offset)
                .gesture(DragGesture().onChanged { offset = clamp(CGSize(width: dragBase.width + $0.translation.width, height: dragBase.height + $0.translation.height), w, h) }.onEnded { _ in dragBase = offset })
                .gesture(MagnifyGesture().onChanged { zoom = min(5, max(1, base * $0.magnification)); offset = clamp(offset, w, h) }.onEnded { _ in base = zoom; offset = clamp(offset, w, h); dragBase = offset })
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center).clipped()
                .onAppear { view = geo.size }.onChange(of: geo.size) { _, n in view = n; offset = clamp(offset, w, h); dragBase = offset }
                .sensoryFeedback(.impact(weight: .medium), trigger: selected)
                .onChange(of: pendingEpisode) { _, id in if let id { flyToEpisode(id, w, h); pendingEpisode = nil } }
                .accessibilityZoomAction { action in zoomBy(action.direction == .zoomIn ? 1.5 : 1 / 1.5, w, h) }
                VStack(spacing: 8) {
                    zoomButton("plus", "Zoom in") { zoomBy(1.5, w, h) }
                    zoomButton("minus", "Zoom out") { zoomBy(1 / 1.5, w, h) }
                    zoomButton("arrow.counterclockwise", "Show the whole map") { withAnimation(.snappy) { zoom = 1; base = 1; offset = .zero; dragBase = .zero } }
                }.padding(10).frame(width: w, height: h, alignment: .topTrailing).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                if measure {
                    VStack(alignment: .leading, spacing: 3) {
                        if let a = measureA.flatMap({ model.place($0) }), let b = measureB.flatMap({ model.place($0) }) { TravelLine(a: a, b: b) }
                        else { Text(measureA == nil ? "Measure: tap the first place." : "Measure: now tap the second place.").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink) }
                    }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).padding(8)
                } else if let id = selected, let p = model.place(id) {
                    NavigationLink(value: Route.place(id)) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text(p.name).font(.headline); Chip(text: p.kind, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)); Spacer(); Image(systemName: "chevron.right") }
                            Text(p.who).font(.subheadline).foregroundStyle(Theme.soft).lineLimit(2)
                            let evs = model.events(at: p.id)
                            if !evs.isEmpty { Label("\(evs.count) \(evs.count == 1 ? "scene" : "scenes") here — open for what happened, who and what it led to", systemImage: "list.bullet.rectangle").font(.footnote.weight(.semibold)).foregroundStyle(Theme.gold) }
                        }.padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).padding(8)
                    }.buttonStyle(.plain).foregroundStyle(Theme.ink)
                }
            }
        }
    }

    func zoomButton(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.headline).frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().strokeBorder(Theme.goldLight.opacity(0.7), lineWidth: 1)) }
            .buttonStyle(.plain).foregroundStyle(Theme.ink).accessibilityLabel(label)
    }
}

/// The leather edge of the map: a dark band, a stitched thread and a gold rule (original drawing).
struct MapFrame: View {
    var scale: CGFloat = 1
    var body: some View {
        ZStack {
            Rectangle().strokeBorder(Color(light: 0x3A2412, dark: 0x3A2412), lineWidth: 9 / scale)
            Rectangle().strokeBorder(Color(light: 0xE3C27A, dark: 0xE3C27A), style: StrokeStyle(lineWidth: 1.6 / scale, dash: [5 / scale, 4 / scale])).padding(11 / scale)
            Rectangle().strokeBorder(Color(light: 0xD9B25C, dark: 0xD9B25C), lineWidth: 1 / scale).padding(6.5 / scale)
        }
    }
}

/// Fog over the places he has not reached: dark ink with soft holes around the places he has.
struct FogLayer: View {
    let places: [Place]
    let w: CGFloat, h: CGFloat
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(light: 0x1A1510, dark: 0x0B0907).opacity(0.84)))
            ctx.blendMode = .destinationOut
            for p in places {
                let big = ["Region", "Realm"].contains(p.kind)
                let r = (big ? 150.0 : 85.0) / 1000 * Double(size.width)
                let c = CGPoint(x: p.x / 1000 * size.width, y: p.y / 700 * size.height)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                         with: .radialGradient(Gradient(colors: [.black, .black, .black.opacity(0)]), center: c, startRadius: 0, endRadius: r))
            }
        }
        .frame(width: w, height: h).compositingGroup()
        .accessibilityHidden(true)
    }
}

/// A character's route as a gold dotted line, with a ring on where he is now.
struct RouteLayer: View, Animatable {
    let stops: [Place]
    let w: CGFloat, h: CGFloat, zoom: CGFloat
    var draw: CGFloat
    var tint: Color = Color(light: 0xE8B923, dark: 0xF0C63C)
    var animatableData: CGFloat { get { draw } set { draw = newValue } }
    var body: some View {
        Canvas { ctx, size in
            let pts = stops.map { CGPoint(x: $0.x / 1000 * size.width, y: $0.y / 700 * size.height) }
            guard pts.count > 1 else { return }
            var path = Path(); path.move(to: pts[0])
            for i in 1..<pts.count {
                let a = pts[i - 1], b = pts[i], m = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                let dx = b.x - a.x, dy = b.y - a.y, len = max(1, (dx * dx + dy * dy).squareRoot())
                path.addQuadCurve(to: b, control: CGPoint(x: m.x - dy / len * len * 0.12, y: m.y + dx / len * len * 0.12))
            }
            let line = path.trimmedPath(from: 0, to: draw)
            ctx.stroke(line, with: .color(.black.opacity(0.35)), style: StrokeStyle(lineWidth: 5 / zoom, lineCap: .round, dash: [0.1, 9 / zoom]))
            ctx.stroke(line, with: .color(tint), style: StrokeStyle(lineWidth: 3.4 / zoom, lineCap: .round, dash: [0.1, 9 / zoom]))
            if draw >= 1, let last = pts.last { let r = 9 / zoom
                ctx.stroke(Path(ellipseIn: CGRect(x: last.x - r, y: last.y - r, width: r * 2, height: r * 2)), with: .color(tint), lineWidth: 2.2 / zoom)
                let r0 = pts[0]; ctx.fill(Path(ellipseIn: CGRect(x: r0.x - 4 / zoom, y: r0.y - 4 / zoom, width: 8 / zoom, height: 8 / zoom)), with: .color(Color(light: 0x2B2014, dark: 0x2B2014)))
            }
        }
        .frame(width: w, height: h).accessibilityHidden(true)
    }
}

/// The painted map of the Second Age (tools/make_map.py), drawn for this app.
struct MapArt: View {
    var body: some View {
        if let m = Pics.map { Image(uiImage: m).resizable().interpolation(.high) }
        else { Color(light: 0xE9DAB6, dark: 0xE9DAB6) }
    }
}

struct PlaceDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let p = model.place(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HeroHeader(key: "places/\(p.id)", image: Pics.place(p.id), title: p.name, subtitle: p.kind, credit: Credits.forFile("places/\(p.id).jpg"), height: 300)
                    FlowChips { Chip(text: p.kind, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)); if let r = model.place(p.region) { NavigationLink(value: Route.place(r.id)) { Chip(text: "In \(r.name)", tint: Theme.forest) }.buttonStyle(.plain) } }
                    LinkedText(p.who, except: .place(p.id)).font(.body).foregroundStyle(Theme.ink)
                    SpoilerBox(text: p.spoiler, except: .place(p.id))
                    let inside = model.places.filter { $0.region == p.id }
                    if !inside.isEmpty {
                        SectionTitle("Inside it", Theme.forest)
                        FlowChips { ForEach(inside) { q in NavigationLink(value: Route.place(q.id)) { Chip(text: q.name, symbol: Theme.symbol(forKind: q.kind), tint: Theme.tint(forKind: q.kind)) }.buttonStyle(.plain) } }
                    }
                    HStack { MyPictureButton(key: "places/\(p.id)") }
                    WhoIsHere(placeID: p.id)
                    TravelFrom(place: p)
                    PlaceEvents(placeID: p.id)
                    let people = model.characters(at: p.id)
                    if !people.isEmpty {
                        SectionTitle("Who is connected to it", Theme.violet)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                            ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { CharacterTile(c: c) }.buttonStyle(.plain) }
                        }
                    }
                    let eps = model.episodes(at: p.id)
                    if !eps.isEmpty {
                        SectionTitle("Seen in (\(eps.count))", Theme.gold)
                        FlowChips { ForEach(eps) { e in NavigationLink(value: Route.episode(e.id)) { Chip(text: "S\(e.season)·E\(e.number) \(e.title)", tint: Theme.gold) }.buttonStyle(.plain) } }
                    }
                }.padding().frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Paper()).navigationTitle(p.name).navigationBarTitleDisplayMode(.inline)
            .onAppear { model.lastViewed = p.name }
        }
    }
}

/// What happened at a place, episode by episode: the scene, who was there, and what it led to.
struct PlaceEvents: View {
    @EnvironmentObject var model: AppModel
    let placeID: String
    @State private var noteFor: PlaceEvent?
    var body: some View {
        let evs = model.events(at: placeID)
        if !evs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle("What happened here", Theme.gold)
                VStack(alignment: .leading, spacing: 10) {
                ForEach(evs) { ev in
                    let ep = model.episode(ev.episode)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            if let ep { NavigationLink(value: Route.episode(ep.id)) { Chip(text: "S\(ep.season)·E\(ep.number) \(ep.title)", tint: Theme.gold) }.buttonStyle(.plain) }
                            Chip(text: ev.time.map { "at \($0)" } ?? "scene \(ev.scene)", symbol: "clock", tint: Theme.soft)
                            Spacer()
                            Button { noteFor = ev } label: { Label("My note", systemImage: "pencil") }.font(.footnote).buttonStyle(.bordered).tint(Theme.rose)
                        }
                        LinkedText(ev.what, except: .place(placeID)).foregroundStyle(Theme.ink)
                        let people = ev.who.compactMap { model.character($0) }
                        if !people.isEmpty {
                            FlowChips { ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { Chip(text: c.name, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people)) }.buttonStyle(.plain) } }
                        }
                        if !ev.result.isEmpty { Label { LinkedText(ev.result, except: .place(placeID)) } icon: { Image(systemName: "arrow.right") }.font(.subheadline).foregroundStyle(Theme.soft).labelStyle(.titleAndIcon) }
                    }.padding(10).frame(maxWidth: .infinity, alignment: .leading).parchmentCard()
                    .overlay(alignment: .topLeading) { Circle().fill(Theme.gold).frame(width: 12, height: 12).overlay(Circle().stroke(Theme.paper, lineWidth: 2)).offset(x: -23, y: 16).accessibilityHidden(true) }
                }
                }.padding(.leading, 24)
                .overlay(alignment: .topLeading) { Rectangle().fill(Theme.goldLight.opacity(0.6)).frame(width: 2).padding(.vertical, 20).offset(x: 5) }
            }
            .sheet(item: $noteFor) { ev in NoteEditor(note: Note(episodeID: ev.episode, seconds: ev.time.flatMap(Clock.parse), text: ""), isNew: true) }
        }
    }
}
