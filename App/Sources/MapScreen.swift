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

    var allKinds: [String] { Array(Set(model.lib.places.map(\.kind))).sorted() }
    var visible: [Place] { model.lib.places.filter { $0.id != "middle-earth" && (kinds.isEmpty || kinds.contains($0.kind)) } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Picker("View", selection: $mode) { Text("Map").tag("Map"); Text("List").tag("List") }.pickerStyle(.segmented).padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(allKinds, id: \.self) { k in
                            Button { if kinds.contains(k) { kinds.remove(k) } else { kinds.insert(k) } } label: {
                                Chip(text: k, symbol: Theme.symbol(forKind: k), tint: Theme.tint(forKind: k)).overlay(Capsule().stroke(kinds.contains(k) ? Theme.tint(forKind: k) : .clear, lineWidth: 1.5))
                            }.buttonStyle(.plain)
                        }
                    }.padding(.horizontal)
                }
                if mode == "Map" { mapView } else { list }
            }
            .background(Theme.paper).navigationTitle("Map").ropDestinations()
        }
    }

    func clamp(_ o: CGSize, _ w: CGFloat, _ h: CGFloat) -> CGSize {
        let mx = w * (zoom - 1) / 2, my = h * (zoom - 1) / 2
        return CGSize(width: min(mx, max(-mx, o.width)), height: min(my, max(-my, o.height)))
    }

    var list: some View {
        List(visible) { p in
            NavigationLink(value: Route.place(p.id)) {
                HStack { Image(systemName: Theme.symbol(forKind: p.kind)).foregroundStyle(Theme.tint(forKind: p.kind)).frame(width: 28)
                    VStack(alignment: .leading) { Text(p.name).font(.headline); Text(p.kind).font(.footnote).foregroundStyle(Theme.soft) } }
            }
        }.listStyle(.plain)
    }

    var mapView: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = min(geo.size.height, geo.size.width * 0.85)
            ZStack(alignment: .bottom) {
                ZStack {
                    MapArt().frame(width: w, height: h)
                    ForEach(visible) { p in
                        let big = selected == p.id
                        VStack(spacing: 1) {
                            Image(systemName: Theme.symbol(forKind: p.kind)).font(.system(size: big ? 16 : 11, weight: .bold)).foregroundStyle(.white)
                                .frame(width: big ? 30 : 22, height: big ? 30 : 22)
                                .background(Theme.tint(forKind: p.kind).opacity(0.95), in: Circle()).overlay(Circle().stroke(.white, lineWidth: big ? 3 : 1.5))
                            if big || zoom >= 2 || ["Realm", "Sea", "Island", "Mountains", "Forest"].contains(p.kind) {
                                Text(p.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(light: 0x2F2A22, dark: 0x2F2A22))
                                    .padding(.horizontal, 3).background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 3)).fixedSize()
                            }
                        }
                        .scaleEffect(1 / zoom).contentShape(Rectangle().inset(by: -8))
                        .position(x: p.x / 1000 * w, y: p.y / 700 * h)
                        .onTapGesture { selected = p.id }
                        .accessibilityIdentifier("pin-\(p.id)")
                    }
                }
                .frame(width: w, height: h)
                .scaleEffect(zoom).offset(offset)
                .gesture(DragGesture().onChanged { offset = clamp(CGSize(width: dragBase.width + $0.translation.width, height: dragBase.height + $0.translation.height), w, h) }.onEnded { _ in dragBase = offset })
                .gesture(MagnifyGesture().onChanged { zoom = min(5, max(1, base * $0.magnification)) }.onEnded { _ in base = zoom })
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top).clipped()
                HStack {
                    Button { zoom = min(5, zoom * 1.5); base = zoom } label: { Image(systemName: "plus") }.accessibilityLabel("Zoom in")
                    Button { zoom = max(1, zoom / 1.5); base = zoom; offset = clamp(offset, w, h); dragBase = offset } label: { Image(systemName: "minus") }.accessibilityLabel("Zoom out")
                    Button { zoom = 1; base = 1; offset = .zero; dragBase = .zero } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                }.buttonStyle(.bordered).padding(8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                if let id = selected, let p = model.lib.place(id) {
                    NavigationLink(value: Route.place(id)) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack { Text(p.name).font(.headline); Chip(text: p.kind, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)); Spacer(); Image(systemName: "chevron.right") }
                            Text(p.who).font(.subheadline).foregroundStyle(Theme.soft).lineLimit(2)
                            let evs = model.lib.events(at: p.id)
                            if !evs.isEmpty { Label("\(evs.count) scenes here — open for what happened, who and what it led to", systemImage: "list.bullet.rectangle").font(.footnote.weight(.semibold)).foregroundStyle(Theme.gold) }
                        }.padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).padding(8)
                    }.buttonStyle(.plain).foregroundStyle(Theme.ink)
                }
            }
        }
    }
}

/// A calm drawn backdrop for the Second Age: sea, the great land, mountain ranges, woods, Númenor.
struct MapArt: View {
    var body: some View {
        Canvas { ctx, size in
            func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x / 1000 * size.width, y: y / 700 * size.height) }
            let sea = Color(light: 0xCFE0EC, dark: 0x20303F), land = Color(light: 0xEFE3C4, dark: 0x3A3626)
            let line = Color(light: 0x8C7A53, dark: 0x8F8A70), mount = Color(light: 0x8A8478, dark: 0x9A958A), wood = Color(light: 0xB9D3A6, dark: 0x3F5A3B)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(sea))
            var cont = Path()
            let pts: [(Double, Double)] = [(285,235),(300,160),(380,110),(500,85),(650,80),(800,100),(930,150),(985,260),(990,420),(950,560),(870,650),(760,690),(640,690),(540,650),(470,580),(400,520),(350,450),(315,380),(290,310)]
            cont.move(to: P(pts[0].0, pts[0].1)); for q in pts.dropFirst() { cont.addLine(to: P(q.0, q.1)) }; cont.closeSubpath()
            ctx.fill(cont, with: .color(land)); ctx.stroke(cont, with: .color(line), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            // Valinor, far west edge
            var val = Path(); val.addEllipse(in: CGRect(x: P(-30, 250).x, y: P(0, 250).y, width: size.width * 0.1, height: size.height * 0.28))
            ctx.fill(val, with: .color(land)); ctx.stroke(val, with: .color(line), lineWidth: 2)
            // Númenor, a star-shaped island
            var num = Path(); let c = P(170, 430)
            for i in 0..<10 { let a = Double(i) * .pi / 5 - .pi / 2, r = (i % 2 == 0 ? 50.0 : 30.0); let pt = CGPoint(x: c.x + CGFloat(cos(a) * r) * size.width / 1000 * 1.2, y: c.y + CGFloat(sin(a) * r) * size.height / 700 * 1.2); if i == 0 { num.move(to: pt) } else { num.addLine(to: pt) } }
            num.closeSubpath(); ctx.fill(num, with: .color(land)); ctx.stroke(num, with: .color(line), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            // Greenwood
            var gw = Path(); gw.addEllipse(in: CGRect(x: P(560, 190).x, y: P(560, 190).y, width: size.width * 0.12, height: size.height * 0.18)); ctx.fill(gw, with: .color(wood))
            // Mountain ranges
            func range(_ a: [(Double, Double)]) {
                for (x, y) in a { var t = Path(); let p = P(x, y); let s = size.width * 0.012
                    t.move(to: CGPoint(x: p.x - s, y: p.y + s)); t.addLine(to: CGPoint(x: p.x, y: p.y - s)); t.addLine(to: CGPoint(x: p.x + s, y: p.y + s)); ctx.stroke(t, with: .color(mount), style: StrokeStyle(lineWidth: 2, lineJoin: .round)) }
            }
            range(stride(from: 110.0, through: 480.0, by: 26).map { (520, $0) })
            range(stride(from: 170.0, through: 340.0, by: 26).map { (312, $0) })
            range([(700,470),(722,455),(745,470),(790,470),(812,485),(740,590),(770,600),(800,590)])
            for (t, x, y) in [("Belegaer — the Great Sea", 130.0, 150.0), ("Sundering Seas", 200.0, 560.0), ("Forodwaith", 400.0, 60.0), ("Eriador", 410.0, 410.0), ("Rhovanion", 700.0, 220.0), ("Rhûn", 880.0, 380.0), ("Harad", 700.0, 665.0)] {
                ctx.draw(Text(t).font(.system(size: 12, weight: .regular, design: .serif).italic()).foregroundStyle(Color(light: 0x6E5F3B, dark: 0xBFB48F)), at: P(x, y))
            }
        }
    }
}

struct PlaceDetail: View {
    @EnvironmentObject var model: AppModel
    let id: String
    var body: some View {
        if let p = model.lib.place(id) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    FlowChips { Chip(text: p.kind, symbol: Theme.symbol(forKind: p.kind), tint: Theme.tint(forKind: p.kind)); if let r = model.lib.place(p.region) { NavigationLink(value: Route.place(r.id)) { Chip(text: "In \(r.name)", tint: Theme.forest) }.buttonStyle(.plain) } }
                    Text(p.who).font(.body).foregroundStyle(Theme.ink)
                    SpoilerBox(text: p.spoiler)
                    let inside = model.lib.places.filter { $0.region == p.id }
                    if !inside.isEmpty {
                        Text("Inside it").font(.title3.weight(.bold)).foregroundStyle(Theme.forest)
                        FlowChips { ForEach(inside) { q in NavigationLink(value: Route.place(q.id)) { Chip(text: q.name, symbol: Theme.symbol(forKind: q.kind), tint: Theme.tint(forKind: q.kind)) }.buttonStyle(.plain) } }
                    }
                    PlaceEvents(placeID: p.id)
                    let people = model.lib.characters(at: p.id)
                    if !people.isEmpty {
                        Text("Who is connected to it").font(.title3.weight(.bold)).foregroundStyle(Theme.violet)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                            ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { CharacterTile(c: c) }.buttonStyle(.plain) }
                        }
                    }
                    let eps = model.lib.episodes(at: p.id)
                    if !eps.isEmpty {
                        Text("Seen in (\(eps.count))").font(.title3.weight(.bold)).foregroundStyle(Theme.gold)
                        FlowChips { ForEach(eps) { e in NavigationLink(value: Route.episode(e.id)) { Chip(text: "S\(e.season)·E\(e.number) \(e.title)", tint: Theme.gold) }.buttonStyle(.plain) } }
                    }
                }.padding().frame(maxWidth: 820, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Theme.paper).navigationTitle(p.name).navigationBarTitleDisplayMode(.large)
        }
    }
}

/// What happened at a place, episode by episode: the scene, who was there, and what it led to.
struct PlaceEvents: View {
    @EnvironmentObject var model: AppModel
    let placeID: String
    @State private var noteFor: PlaceEvent?
    var body: some View {
        let evs = model.lib.events(at: placeID)
        if !evs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("What happened here").font(.title3.weight(.bold)).foregroundStyle(Theme.gold)
                ForEach(evs) { ev in
                    let ep = model.lib.episodes.first { $0.id == ev.episode }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            if let ep { NavigationLink(value: Route.episode(ep.id)) { Chip(text: "S\(ep.season)·E\(ep.number) \(ep.title)", tint: Theme.gold) }.buttonStyle(.plain) }
                            Chip(text: ev.time.map { "at \($0)" } ?? "scene \(ev.scene)", symbol: "clock", tint: Theme.soft)
                            Spacer()
                            Button { noteFor = ev } label: { Label("My note", systemImage: "pencil") }.font(.footnote).buttonStyle(.bordered).tint(Theme.rose)
                        }
                        Text(ev.what).foregroundStyle(Theme.ink)
                        let people = ev.who.compactMap { model.lib.character($0) }
                        if !people.isEmpty {
                            FlowChips { ForEach(people) { c in NavigationLink(value: Route.character(c.id)) { Chip(text: c.name, symbol: Theme.symbol(for: c.people), tint: Theme.tint(for: c.people)) }.buttonStyle(.plain) } }
                        }
                        if !ev.result.isEmpty { Label(ev.result, systemImage: "arrow.right").font(.subheadline).foregroundStyle(Theme.soft).labelStyle(.titleAndIcon) }
                    }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .sheet(item: $noteFor) { ev in NoteEditor(note: Note(episodeID: ev.episode, seconds: ev.time.flatMap(Clock.parse), text: ""), isNew: true) }
        }
    }
}
