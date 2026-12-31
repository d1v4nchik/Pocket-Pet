// The control panel: glassy and minimal, following your Mac's appearance and accent color. Pet, snacks, a few actions, then Pets / Closet / Settings.

import Charts
import SwiftUI
import UniformTypeIdentifiers

/// The closet's slots, one for each kind of thing a pet can have.
enum Slot: CaseIterable, Identifiable {
    case hat, glasses, neck, phones, laptop, nightcap, snack, blanket, float
    var id: Slot { self }
    var name: String {
        switch self {
        case .hat: return "Hat"
        case .glasses: return "Glasses"
        case .neck: return "Neck"
        case .phones: return "Headphones"
        case .laptop: return "Laptop"
        case .nightcap: return "Nightcap"
        case .snack: return "Snack"
        case .blanket: return "Blanket"
        case .float: return "Float down"
        }
    }
    /// The slots a pet has: the ones that just fly have nothing for the way down.
    static func all(_ sp: Species) -> [Slot] { allCases.filter { $0 != .float || !Floater.everyday(sp).isEmpty } }
}

final class UIModel: ObservableObject {
    weak var world: World?
    @Published var tick = 0
    @Published var tab = 0
    @Published var editing = false
    @Published var draft = ""
    @Published var draftFor: String?                   // whose name the half-typed draft is: it only ever counts for that pet
    @Published var names: [String: String] = [:]      // pets being renamed in the Pets tab, by id
    @Published var renaming: String?                   // which one has its name field open
    @Published var choosing = false                    // the Pets tab shows every pet (its + was pressed), not just the ones out
    @Published var lineup: [Species] = []              // their order there: yours first. Fixed while it's open, so no pet jumps when you click it
    @Published var page = 0                            // which five of them are showing
    @Published var minePage: Int?                      // more than five out: which five of yours are showing (nil: the ones with the pet the menu is about)
    @Published var pointed: String?                    // the pet under the cursor in the Pets tab, which shows its x
    @Published var focus: String?
    @Published var mbLink = ""                         // a ManageBac calendar link being pasted in                      // several pets: which one the menu is looking after (nil: your main pet)
    @Published var unfolded: Set<String> = []          // the parts of Advanced Settings you've opened up
    @Published var calWay = 0          // which way to connect Google Calendar is open: 1 link, 2 Mac, 3 sign in
    @Published var link = ""
    @Published var ownGoogle = false   // the steps for a Google Cloud client of your own are open
    @Published var songQuery = ""
    @Published var slot: Slot? = nil {          // the closet's open slot; nil: all of them
        didSet { slotPage = nil }
    }
    @Published var slotPage: Int? = nil         // the page of its choices, where there's more than one; nil: the one with what's on
    @Published var touched: Slot? = nil        // the one you changed last, so the picture shows it in use
    @Published var spotifyID = ""
    @Published var habitText = ""
    @Published var habitEvery = 0              // 0 = daily at habitTime
    @Published var habitTime = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    @Published var waterDays = 7               // the Water chart: a week or a month
    @Published var focusSpan = StudyBook.Span.week     // the Focus chart
    @Published var openPage: String?           // the page Advanced Settings should turn to
    @Published var searching = false           // the Music tab's queue box is searching Spotify
    @Published var spotifySetup = false        // the steps to connect a Spotify account are open

    func refresh() { tick &+= 1 }
}

/// Offscreen debug renders can't draw Liquid Glass, so they use the plain fallback.
var plainGlass = false

extension View {
    /// Liquid Glass on macOS 26, frosted material before that.
    func glass(_ radius: CGFloat = 10, interactive: Bool = true) -> some View { modifier(Glass(radius: radius, interactive: interactive)) }
}

struct Glass: ViewModifier {
    let radius: CGFloat
    let interactive: Bool
    @Environment(\.look) private var look
    @ViewBuilder func body(content: Content) -> some View {
        if let look {          // flat tiles in its color
            content.background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(look.tile))
        } else if #available(macOS 26.0, *), !plainGlass {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: .rect(cornerRadius: radius))
        } else {
            content.background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.primary.opacity(0.06)))
        }
    }
}

/// Tiles in one shared glass layer (a GlassEffectContainer): far cheaper to draw than a separate glass per tile,
/// which made the menu lag.
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 6
    @ViewBuilder let content: () -> Content
    var body: some View {
        if #available(macOS 26.0, *), !plainGlass { GlassEffectContainer(spacing: spacing) { content() } }
        else { content() }
    }
}

/// The part of a long row that shows. Swiped sideways with two fingers, the row follows them and settles on a page. How far
/// it's dragged is kept here, so only the row moves and the menu isn't drawn again for every step.
struct SwipePages: ViewModifier {
    let from: Int, page: Int, pages: Int
    let start: () -> Void
    let turn: (Int) -> Void
    @State private var drag: CGFloat = 0
    @State private var grabbed: CGFloat = 0         // how far off its page the row was when the fingers took it
    @State private var spot = Slide.Spot()
    func body(content: Content) -> some View {
        content
            .modifier(Slide(x: CGFloat(from) * -50 + drag, spot: spot))
            .frame(width: 246, alignment: .leading)
            .padding(.horizontal, 3).padding(.vertical, 8)          // room for the art around a tile
            .clipped()
            .background(SwipeCatcher(begin: {
                start()
                grabbed = spot.x + CGFloat(from) * 50               // it may still be sliding: take it from where it is
                hold(grabbed)
            }, move: { hold(grabbed + $0) }, end: { way, speed in
                let to = max(0, min(pages - 1, page + way))
                // it goes on as fast as the fingers let go of it, and slows down on its page
                let left = CGFloat(page - to) * 250 - drag
                let push = abs(left) < 1 ? 0 : max(0, min(12, speed / left))
                let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                withAnimation(still ? nil : .interpolatingSpring(mass: 1, stiffness: 200, damping: 28.5, initialVelocity: push)) {
                    drag = 0
                    if to != page { turn(to) }
                }
            }))
            .padding(.horizontal, -3).padding(.vertical, -8)
    }
    private func hold(_ x: CGFloat) {
        let edge = x > 0 ? page == 0 : page == pages - 1            // nothing further that way: it gives a little and springs back
        var now = Transaction()
        now.disablesAnimations = true
        withTransaction(now) { drag = edge ? x / 4 : max(-250, min(250, x)) }
    }
}

/// Moves the row, and remembers where it is on the screen right now, also halfway through a slide.
struct Slide: GeometryEffect {
    final class Spot { var x: CGFloat = 0 }
    var x: CGFloat
    let spot: Spot
    var animatableData: CGFloat { get { x } set { x = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform {
        spot.x = x
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}

/// Two-finger swipes to the side that begin over this view. Up and down goes on to whatever scrolls that way.
struct SwipeCatcher: NSViewRepresentable {
    let begin: () -> Void
    let move: (CGFloat) -> Void
    let end: (Int, CGFloat) -> Void         // -1: a page back, 1: a page on, 0: stay; and how fast it was going, in points a second
    func makeNSView(context: Context) -> Catcher { Catcher() }
    func updateNSView(_ v: Catcher, context: Context) { v.begin = begin; v.move = move; v.end = end }

    final class Catcher: NSView {
        var begin: () -> Void = {}, move: (CGFloat) -> Void = { _ in }, end: (Int, CGFloat) -> Void = { _, _ in }
        private enum Stage { case idle, deciding, swiping, gliding }
        private var stage = Stage.idle
        private var monitor: Any?
        private var gone = CGSize.zero
        private var trail: [(t: Double, x: CGFloat)] = []       // the last moments of the swipe, for its speed

        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            stage = .idle
            monitor = window == nil ? nil : NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] e in
                self?.takes(e) == true ? nil : e
            }
        }
        deinit { if let monitor { NSEvent.removeMonitor(monitor) } }

        /// Whether the event is part of a swipe to the side. The Mac has already turned it around for natural scrolling.
        private func takes(_ e: NSEvent) -> Bool {
            if !e.momentumPhase.isEmpty { return stage == .gliding }        // the glide after a swipe: the row has its own
            if e.phase.contains(.mayBegin) || e.phase.contains(.began) {
                if stage == .swiping { end(0, 0) }
                let here = e.window != nil && e.window === window && bounds.contains(convert(e.locationInWindow, from: nil))
                stage = here ? .deciding : .idle
                gone = .zero; trail = []
            }
            guard stage == .deciding || stage == .swiping else { return false }
            let over = e.phase.contains(.ended) || e.phase.contains(.cancelled)
            gone.width += e.scrollingDeltaX; gone.height += e.scrollingDeltaY
            if stage == .deciding {
                let (w, h) = (abs(gone.width), abs(gone.height))
                if w > 3 && w > h { stage = .swiping; gone.width = 0; begin() }     // from here on, so the row doesn't jump
                else if over || h > 12 { stage = .idle }
                if stage != .swiping { return false }
            }
            if !over {
                trail.removeAll { e.timestamp - $0.t >= 0.08 }
                trail.append((t: e.timestamp, x: gone.width))
                move(gone.width)
                return true
            }
            stage = .gliding
            var speed: CGFloat = 0
            if let a = trail.first, let b = trail.last, b.t > a.t, e.timestamp - b.t < 0.08 { speed = (b.x - a.x) / CGFloat(b.t - a.t) }
            // where it was heading decides: a short quick flick counts as much as a long slow drag, and going back cancels it
            let heading = gone.width + speed * 0.15
            let way = abs(heading) < 60 || heading * gone.width < 0 ? 0 : heading < 0 ? 1 : -1
            end(e.phase.contains(.cancelled) ? 0 : way, speed)
            return true
        }
    }
}

/// The x over a row of pets, and where along the row the cursor is (nil: it left).
struct HomeButtons<X: View>: ViewModifier {
    let point: (CGFloat?) -> Void
    let button: X
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topLeading) { button }
            .onContinuousHover { at in
                if case .active(let p) = at { point(p.x) } else { point(nil) }
            }
    }
}

struct Pixel: View {
    let img: NSImage
    var body: some View { Image(nsImage: img).interpolation(.none).resizable().aspectRatio(contentMode: .fit) }
}

/// A pet's face on its tile. Every face stands on the same line, in pixels as big as fit (whole or half points on a big
/// tile, so they're all square), which makes a goose and a sheep look about the same size.
struct FaceOnTile: View {
    let img: NSImage
    let size: CGFloat
    var body: some View {
        let w = img.size.width / World.faceScale, h = img.size.height / World.faceScale
        let maxW = size * 0.76, maxH = size * 0.67
        let steps: [CGFloat] = [2.5, 2, 1.5]
        let pixel: CGFloat = size < 40 ? min(maxW / w, maxH / h) : (steps.first { w * $0 <= maxW && h * $0 <= maxH } ?? 1)
        Pixel(img: img)
            .frame(width: w * pixel, height: h * pixel)
            .padding(.leading, (size - w * pixel).rounded() / 2)
            .padding(.bottom, (size * 0.18).rounded())
            .frame(width: size, height: size, alignment: .bottomLeading)
    }
}

/// Runs a change to the menu with a short, soft movement (none if the Mac is set to reduce motion).
@MainActor func smoothly(_ change: () -> Void) {
    if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { change() } else { withAnimation(.easeInOut(duration: 0.28), change) }
}

/// A small glass button showing a pixel picture or a symbol, with a tooltip.
struct Tile: View {
    var img: NSImage? = nil
    /// A picture that moves, ten steps a second (only while the menu is open).
    var frames: [NSImage]? = nil
    var face: NSImage? = nil
    var symbol: String? = nil
    var glyph: Glyph? = nil
    let help: String
    /// nil for action buttons; true/false for a choice (pet, outfit), which gets a fixed outline and no hover glow,
    /// so the glow under the cursor can't be mistaken for the current choice.
    var selected: Bool? = nil
    var size: CGFloat = 34
    /// In a seasonal look: its art (snow, say) lies on this tile while it's selected. The number varies it a little.
    var snow: Int? = nil
    /// Part of a TileGroup, which has the glass: this one only lights up a little under the cursor.
    var grouped = false
    let action: () -> Void
    @Environment(\.look) private var look
    @State private var hover = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        let on = selected == true
        let accent = look?.accent ?? Color.accentColor
        let dressed = on && snow != nil ? look : nil
        Button(action: action) {
            Group {
                if let face { FaceOnTile(img: face, size: size).offset(y: dressed?.tileDrop ?? 0) }
                else if let frames, !frames.isEmpty {
                    TimelineView(.periodic(from: .now, by: 0.1)) { t in
                        Pixel(img: frames[Int(t.date.timeIntervalSinceReferenceDate * 10) % frames.count]).padding(size * 0.16)
                    }
                }
                else if let img { Pixel(img: img).padding(size * 0.16) }
                else if let glyph { GlyphView(glyph: glyph, pixel: size / 22) }
                else { Image(systemName: symbol ?? "circle").font(.system(size: size * 0.4, weight: .regular)) }
            }
            .frame(width: size, height: size)
            .foregroundStyle(.primary)
            .contentShape(Rectangle())
            // outline and fill go under the glass: drawn over it, glass blurs them away
            .background(shape.fill(accent.opacity(on ? 0.24 : 0)))
            .overlay(shape.strokeBorder(accent.opacity(on ? 1 : 0), lineWidth: 1.5))
            .background(shape.fill(Color.primary.opacity(grouped && hover && !on ? 0.1 : 0)))
            .modifier(TileGlass(radius: size * 0.3, interactive: selected == nil, off: grouped))
            .overlay(alignment: .top) { if let dressed { LookCap(look: dressed, width: size, corner: size * 0.3, place: .tile(snow ?? 0)) } }
        }
        .buttonStyle(.plain)
        .onHover { if grouped { hover = $0 } }
        .help(help)
        .accessibilityLabel(help)
    }
}

/// A tile's own glass, unless the group it's in has it.
struct TileGlass: ViewModifier {
    let radius: CGFloat, interactive: Bool, off: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if off { content } else { content.glass(radius, interactive: interactive) }
    }
}

/// Buttons that belong together, side by side on one piece of glass.
struct TileGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { HStack(spacing: 0, content: content).padding(1).glass(31 * 0.3 + 1, interactive: false) }
}

/// Small pixel pictures in one color, for buttons.
enum Glyph {
    case snowflake, sound, gravity, pets, drop, paw, gear, phones, hat
    var rows: [String] {
        switch self {
        case .snowflake: return [".....#.#.....",
                           "......#......",
                           "..#...#...#..",
                           "...#..#..#...",
                           "....#.#.#....",
                           "#....###....#",
                           ".###########.",
                           "#....###....#",
                           "....#.#.#....",
                           "...#..#..#...",
                           "..#...#...#..",
                           "......#......",
                           ".....#.#....."]
        case .sound: return [".....##.....",
                             "....###..#..",
                             "...####...#.",
                             "#######.#..#",
                             "#######..#.#",
                             "#######..#.#",
                             "#######..#.#",
                             "#######.#..#",
                             "...####...#.",
                             "....###..#..",
                             ".....##....."]
        case .gravity: return ["....###....",
                               "....###....",
                               "....###....",
                               "....###....",
                               ".#########.",
                               "..#######..",
                               "...#####...",
                               "....###....",
                               ".....#.....",
                               "...........",
                               "###########"]
        case .pets: return ["#....#.#....#",
                            "##..##.##..##",
                            "######.######",
                            "#.##.#.#.##.#",
                            "######.######",
                            ".####...####."]
        case .drop: return ["...#...",
                            "...#...",
                            "..###..",
                            "..###..",
                            ".#####.",
                            "#######",
                            "#.#####",
                            ".#.###.",
                            "..###.."]
        case .paw: return ["...##..##...",
                           "...##..##...",
                           "##........##",
                           "##..####..##",
                           "...######...",
                           "..########..",
                           "..########..",
                           "...##..##..."]
        case .phones: return ["...#####...",
                        "..#.....#..",
                        ".#.......#.",
                        ".#.......#.",
                        "##.......##",
                        "###.....###",
                        "###.....###",
                        "###.....###",
                        "##.......##"]
        case .hat: return ["...#####...",
                        "...#####...",
                        "...#####...",
                        "...#####...",
                        "...........",
                        "...#####...",
                        "###########"]
        case .gear: return ["....###....",
                            ".#..###..#.",
                            "..#######..",
                            "..#######..",
                            "####...####",
                            "####...####",
                            "####...####",
                            "..#######..",
                            "..#######..",
                            ".#..###..#.",
                            "....###...."]
        }
    }
}

/// A glyph in whatever color it's given, each of its pixels `pixel` points big.
struct GlyphView: View {
    let glyph: Glyph
    var pixel: CGFloat = 1.5
    var body: some View {
        let rows = glyph.rows
        GlyphShape(rows: rows)
            .fill(style: FillStyle(antialiased: false))
            .frame(width: CGFloat(rows[0].count) * pixel, height: CGFloat(rows.count) * pixel)
            .accessibilityHidden(true)
    }
}

struct GlyphShape: Shape {
    let rows: [String]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let s = rect.height / CGFloat(rows.count)
        for (y, row) in rows.enumerated() {
            for (x, c) in row.enumerated() where c == "#" {
                p.addRect(CGRect(x: rect.minX + CGFloat(x) * s, y: rect.minY + CGFloat(y) * s, width: s, height: s))
            }
        }
        return p
    }
}

/// A need as a pixel icon and six blocks, like a health bar in a game. Hover for the exact value.
struct Meter: View {
    let icon: NSImage
    let value: Double
    let name: String
    var about = ""
    @Environment(\.look) private var look
    var body: some View {
        let accent = look?.accent ?? Color.accentColor, off = look?.empty ?? Color.primary.opacity(0.14)
        let lit = Int((value / 100 * 6).rounded(.up))
        HStack(spacing: 5) {
            Pixel(img: icon).frame(width: 17, height: 17)
            HStack(spacing: 2) {
                ForEach(0..<6, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(i < lit ? AnyShapeStyle(accent.opacity(lit <= 1 ? 0.55 : 1)) : AnyShapeStyle(off))
                        .frame(width: 8, height: 8)
                }
            }
        }
        .help("\(name): \(Int(value.rounded()))%" + (about.isEmpty ? "" : ". " + about))
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// A whole list row as one button (songs in Up next and search): easy to hit, softly lit under the cursor.
struct RowButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { RowBody(configuration: configuration) }
    struct RowBody: View {
        let configuration: ButtonStyleConfiguration
        @State private var hover = false
        var body: some View {
            configuration.label
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.14 : hover ? 0.07 : 0)))
                .contentShape(Rectangle())
                .onHover { hover = $0 }
        }
    }
}

struct Pill: ButtonStyle {
    var strong = false
    func makeBody(configuration: Configuration) -> some View { PillBody(configuration: configuration, strong: strong) }
    struct PillBody: View {
        let configuration: ButtonStyleConfiguration
        let strong: Bool
        @Environment(\.look) private var look
        var body: some View {
            let text = strong ? look?.onAccent ?? Color.white : look?.ink ?? Color.primary
            let fill = strong ? look?.accent ?? Color.accentColor : look?.tile ?? Color.primary.opacity(0.08)
            configuration.label
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(text)
                .padding(.horizontal, 11).padding(.vertical, 5)
                .background(Capsule().fill(fill))
                .opacity(configuration.isPressed ? 0.6 : 1)
        }
    }
}

/// The Advanced Settings window: a standard Mac settings window, with a sidebar of panes and grouped forms.
struct AdvancedSettingsView: View {
    @ObservedObject var m: UIModel
    @State private var pane: String?
    init(m: UIModel, start: String = "Your pet") { self.m = m; _pane = State(initialValue: start) }
    static let panes = [("Pets", [("Your pet", "pawprint"), ("Behaviour", "figure.walk"), ("Sounds", "speaker.wave.2"), ("Looks", "paintpalette")]),
                        ("Helping you", [("Focus", "timer"), ("Water", "drop"), ("Reminders", "checklist"), ("Connections", "link")]),
                        ("Pocket Pet", [("App", "gearshape")])]

    var body: some View {
        if let world = m.world {
            NavigationSplitView {
                List(selection: $pane) {
                    ForEach(Self.panes, id: \.0) { group in
                        Section(group.0) { ForEach(group.1, id: \.0) { p in Label(p.0, systemImage: p.1).tag(p.0) } }
                    }
                }
                    .navigationSplitViewColumnWidth(min: 170, ideal: 180, max: 220)
                    .modifier(PaneLook(look: Look.today, art: false))
            } detail: {
                Form { RootView(m: m).pane(pane ?? "Your pet", world) }
                    .id(pane)            // every page starts at its top
                    .formStyle(.grouped)
                    .modifier(PaneLook(look: Look.today, art: true))
                    .navigationTitle(pane ?? "Your pet")
            }
            .frame(minWidth: 640, minHeight: 460)
            .onChange(of: m.openPage) { p in if let p { pane = p; m.openPage = nil } }
        }
    }
}

struct RootView: View {
    @ObservedObject var m: UIModel
    @FocusState var naming: Bool          // the pet name being edited in the Pets tab
    @Namespace var underline              // the line under the open tab
    /// What the menu wears for the season (see Look.swift); nil is the normal menu.
    var look: Look? { Look.today }
    var accent: Color { look?.accent ?? Color.accentColor }

    var body: some View {
        if let world = m.world, let main = world.pet {
            // several pets: the menu looks after the one you clicked or picked; your main pet otherwise
            let pet = world.pets.first { $0.id == m.focus } ?? main
            VStack(alignment: .leading, spacing: 14) {
                // the same order on every tab; the Music and Focus tabs just leave out the snacks and toys
                header(world, pet)
                nowPlaying(world)
                if m.tab != 2 && m.tab != 3 { actions(world, pet) }
                tabs
                Group {
                    switch m.tab {
                    case 0: petsTab(world, main, pet)
                    case 1: closetTab(world, pet)
                    case 2: musicTab(world)
                    case 3: focusTab(world)
                    default: settingsTab(world)
                    }
                }
                footer(world)
            }
            .padding(16)
            .frame(width: 318)
            .font(.system(size: 12))
            .modifier(MenuLook(look: look))
        }
    }

    // MARK: Header

    /// What the pet is up to, and its three needs as little game-style meters.
    func header(_ world: World, _ pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            // an update waiting: one click installs it
            if let r = world.updater.available {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(accent)
                    Text("Pocket Pet \(r.version) is ready").font(.system(size: 12, weight: .medium))
                    Spacer()
                    Button(world.updater.busy ? "Updating…" : "Update") { world.updater.install() }
                        .buttonStyle(Pill(strong: true)).disabled(world.updater.busy)
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .glass(12)
            }
            HStack(spacing: 6) {
                let several = !world.companions.isEmpty
                Text(world.hidden ? "Hidden" : several ? "\(pet.name) is \(mood(world, pet))" : mood(world, pet).capitalizedFirst)
                    .font(look?.title(20) ?? .system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(look != nil ? 0.8 : 1)
                Spacer()
                if several && !world.hidden {
                    // pick which pet to feed, play with and dress up
                    let all = world.pets
                    if all.count > World.usualCompanions + 1 {           // too many for the line: one at a time, with arrows
                        let at = all.firstIndex { $0 === pet } ?? 0
                        HStack(spacing: 2) {
                            arrow("chevron.left", "Look after another pet", height: 26) { lookAfter(world, all[(at + all.count - 1) % all.count], insteadOf: pet); m.minePage = nil }
                            Tile(face: world.faceImage(pet.species), help: "Looking after \(pet.name)", selected: true, size: 26) {}
                            arrow("chevron.right", "Look after another pet", height: 26) { lookAfter(world, all[(at + 1) % all.count], insteadOf: pet); m.minePage = nil }
                        }
                    } else {
                        ForEach(all, id: \.id) { p in
                            Tile(face: world.faceImage(p.species), help: "Look after \(p.name)", selected: p === pet, size: 26) {
                                smoothly { lookAfter(world, p, insteadOf: pet) }
                            }
                        }
                    }
                }
                if world.hidden { Button("Show pet") { world.toggleHidden(); m.refresh() }.buttonStyle(Pill(strong: true)) }
            }
            if m.tab != 3 {             // focusing: no needs to look at
                HStack(spacing: 12) {
                    Meter(icon: world.itemImage(.fish), value: pet.fullness, name: "Food", about: "Feed it when it's low")
                    Meter(icon: world.iconImage(.heart), value: pet.happiness, name: "Happiness",
                          about: "Goes up when you pet, feed and play with it, and when it keeps you company")
                    Meter(icon: world.iconImage(.bolt), value: pet.energy, name: "Energy", about: "Naps fill it up")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func mood(_ world: World, _ pet: Pet) -> String {
        switch pet.mode {
        case .sleeping, .yawning, .catnap: return "sleeping"
        case .typing: return "typing with you"
        case .watching: return pet.snacking ? "snacking through your call" : "watching with you"
        case .listening: return "listening to \(world.musicApp.isEmpty ? "music" : world.musicApp)"
        case .eating: return "munching"
        case .ball, .butterfly, .zoomies, .hunt: return "playing"
        case .held: return "being held"
        case .glide: return "floating down"
        case .party: return world.sky.kind == .sunrise ? "watching the sunrise" : "celebrating"
        case .cheer: return "celebrating"
        case .fly: return "flying"
        case .snow: return "playing in the snow"
        default:
            if pet.fullness < 25 { return "hungry" }
            if pet.energy < 25 { return "sleepy" }
            if pet.happiness > 70 { return "happy" }
            return "chilling"
        }
    }

    // MARK: Actions

    func actions(_ world: World, _ pet: Pet) -> some View {
        // Petting, the calendar and gravity live on the pet itself (click, double-click) and in Settings.
        // These buttons close the menu so you see the pet act on them right away.
        // three foods of its own, its favourite first; on a holiday the last one is that holiday's
        let foods = pet.species.menu(world.seasonalLooks ? Season.foodToday : nil), fav = foods[0]
        let whose = world.companions.isEmpty ? "" : " for \(pet.name)"
        let still = world.together ? world.stillness : pet.ownStillness, reading = pet.studying
        // eight buttons in three groups (food, play, what it does), sized to fit the menu's width
        return GlassGroup { HStack(spacing: 0) {
            TileGroup {
                ForEach(foods, id: \.1) { f in
                    Tile(img: world.itemImage(f.0), frames: world.itemFrames(f.0), help: f.0 == fav.0 ? "Feed: \(f.1), \(pet.name)'s favourite" : "Feed: \(f.1)\(whose)", size: 31, grouped: true) {
                        world.fromMenu { world.feed(f.0, for: pet) }
                    }
                }
            }
            Spacer(minLength: 7)
            TileGroup {
                Tile(img: world.itemImage(pet.family == .cat ? .yarn : .ball), help: "Throw a toy\(whose)", size: 31, grouped: true) { world.fromMenu { world.throwBall(for: pet) } }
                if SnowDay.possible(world) {                               // winter: snow in the butterfly's place, which comes back by itself
                    Tile(img: world.iconImage(.still), help: world.snow.lying ? "Clear the snow away" : "Let it snow",
                         selected: world.snow.lying ? true : nil, size: 31, grouped: true) { world.fromMenu { world.letItSnow(for: pet) } }
                } else {
                    Tile(img: world.itemImage(.butterfly), help: "Let a butterfly out", size: 31, grouped: true) { world.fromMenu { world.releaseButterfly() } }
                }
            }
            Spacer(minLength: 7)
            TileGroup {
                Tile(img: world.iconImage(pet.napping ? .sun : .moon), help: (pet.napping ? "Wake up" : "Nap") + (world.together && !world.companions.isEmpty ? " (all of them)" : ""),
                     size: 31, grouped: true) { world.fromMenu { world.toggleNap(for: pet) } }
                Tile(img: world.iconImage(.pin), help: pet.following ? "Stop following" : "Come here: follows your cursor (press again to stop)",
                     selected: pet.following ? true : nil, size: 31, grouped: true) { world.fromMenu { pet.comeHere() } }
                // stay in place, in three steps: roams, stays put (still grooms), reading (study mode)
                Tile(img: world.iconImage(reading ? .book : still > 0 ? .anchor : .roam),
                     help: reading ? "Reading with you (focus mode). Click: roam again"
                        : still > 0 ? "Stays put but still grooms. Click: read with you (focus mode)" : "Roams around. Click: stay put",
                     selected: still > 0 || reading ? true : nil, size: 31, grouped: true) { world.cycleStillness(for: pet); m.refresh() }
            }
        } }
    }

    // MARK: Music

    /// What's playing (Spotify, Apple Music, or any other player). In the same spot on every tab; on the Music tab it
    /// opens up in place with the timeline, shuffle and repeat.
    @ViewBuilder
    func nowPlaying(_ world: World) -> some View {
        let sp = world.player
        let expanded = m.tab == 2
        if sp.running && sp.full && sp.permission == AE.notAllowed && !(sp.app == .spotify && sp.connected) {
            HStack {
                hint("Let Pocket Pet control \(sp.appName) to show what's playing")
                Spacer()
                Button("Allow") { openAutomation() }.buttonStyle(Pill(strong: true))
            }
        } else if sp.running && (sp.song != nil || sp.app == .other) {
            VStack(spacing: expanded ? 8 : 0) {
                HStack(spacing: 10) {
                    Art(url: sp.song?.art, size: expanded ? 48 : 40, key: sp.song?.id)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(sp.song?.name ?? "Playing in \(sp.appName)").font(.system(size: 12.5, weight: .semibold)).lineLimit(1)
                        Text(sp.song?.artist ?? (world.trusted ? "Controlled with your media keys" : "Allow Accessibility to control it"))
                            .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                        if !expanded, let s = sp.song { progress(sp, s, times: false) }
                    }
                    Spacer(minLength: 4)
                    if !expanded { transport(sp, size: 12) }
                }
                if expanded {
                    if let s = sp.song { progress(sp, s, times: true) }
                    HStack(spacing: 0) {
                        if sp.full { toggleIcon("shuffle", on: sp.shuffle) { sp.setShuffle(!sp.shuffle); m.refresh() }.help("Shuffle") }
                        Spacer()
                        transport(sp, size: 14)
                        Spacer()
                        if sp.full { toggleIcon("repeat", on: sp.repeating) { sp.setRepeat(!sp.repeating); m.refresh() }.help("Repeat") }
                    }
                }
            }
            .padding(expanded ? 12 : 8)
            .padding(.top, look != nil ? 5 : 0)
            .glass(14)
            .overlay(alignment: .top) { if let look { LookCap(look: look, width: 286, corner: 14, place: .bigCard) } }
            .padding(.top, look != nil ? 3 : 0)
        }
    }

    func transport(_ sp: MusicPlayer, size: CGFloat) -> some View {
        HStack(spacing: 0) {
            control("backward.fill", size) { sp.previous() }
            control(sp.playing ? "pause.fill" : "play.fill", size + 4) { sp.playPause(); m.refresh() }
            control("forward.fill", size) { sp.next() }
        }
    }

    func toggleIcon(_ symbol: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold))
                .foregroundStyle(on ? AnyShapeStyle(accent) : AnyShapeStyle(.secondary))
                .frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The song's timeline; ticks by itself, so the rest of the menu isn't redrawn every second.
    func progress(_ sp: MusicPlayer, _ s: Song, times: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: sp.playing ? 1 : 3600)) { _ in
            VStack(spacing: 3) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(look?.empty ?? Color.primary.opacity(0.12))
                        Capsule().fill(accent).frame(width: s.duration > 0 ? g.size.width * min(1, sp.elapsed / s.duration) : 0)
                    }
                }
                .frame(height: 3)
                if times {
                    HStack {
                        Text(clock(sp.elapsed)); Spacer(); Text(clock(s.duration))
                    }
                    .font(.system(size: 9.5).monospacedDigit()).foregroundStyle(.secondary)
                }
            }
        }
        .frame(height: times ? 18 : 3)
    }

    func clock(_ s: Double) -> String { let n = Int(max(0, s)); return "\(n / 60):" + String(format: "%02d", n % 60) }

    func control(_ symbol: String, _ size: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size)).frame(width: 28, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    func openAutomation() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
    }

    @ViewBuilder
    func musicTab(_ world: World) -> some View {
        let sp = world.player
        VStack(alignment: .leading, spacing: 10) {
            if !sp.running {
                // nothing playing: open a player
                VStack(alignment: .leading, spacing: 8) {
                    Text("Nothing's playing").font(.system(size: 12.5, weight: .semibold))
                    HStack(spacing: 6) {
                        ForEach([("Spotify", MusicPlayer.spotifyID), ("Music", MusicPlayer.musicID)], id: \.1) { name, id in
                            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
                                Button("Open \(name)") { NSWorkspace.shared.openApplication(at: url, configuration: .init()) }.buttonStyle(Pill())
                            }
                        }
                    }
                    hint("Works with Spotify, Apple Music and any other player (through your media keys).")
                }
            } else if !sp.full && !world.trusted {
                HStack(alignment: .firstTextBaseline) {
                    hint("To control \(sp.appName), allow Accessibility (it presses your media keys for you).")
                    Spacer()
                    Button("Allow") { world.requestAccessibility() }.buttonStyle(Pill())
                }
            }
            if sp.spotifyInstalled {
                if sp.connected { queue(world) }
                else if m.spotifySetup { spotifySteps(world) }
                else {
                    HStack {
                        hint("See what's up next and search Spotify")
                        Spacer()
                        Button("Connect") { m.spotifySetup = true }.buttonStyle(Pill())
                    }
                }
            }
        }
    }

    /// Up next, or search results while you're searching: one box, one kind of row.
    @ViewBuilder
    func queue(_ world: World) -> some View {
        let sp = world.player
        let searching = m.searching
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if searching {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search Spotify", text: $m.songQuery, onCommit: { sp.search(m.songQuery) }).textFieldStyle(.plain)
                    Button { m.searching = false; m.songQuery = ""; sp.search("") } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain).help("Back to Up next")
                } else {
                    Text("Up next").font(.system(size: 12, weight: .semibold))
                    if !sp.upNext.isEmpty { Text("\(sp.upNext.count)").font(.system(size: 11)).foregroundStyle(.secondary) }
                    Spacer()
                    Button { m.searching = true } label: { Image(systemName: "magnifyingglass") }
                        .buttonStyle(.plain).help("Search Spotify to play or queue a song")
                }
            }
            .frame(height: 20)
            if !sp.status.isEmpty { Text(sp.status).font(.system(size: 10.5)).foregroundStyle(.secondary) }
            let rows: [Song] = searching ? sp.results : sp.upNext
            if rows.isEmpty {
                Text(searching ? (m.songQuery.isEmpty ? "Type a song or artist, then press Return" : "Nothing found yet")
                     : (sp.running ? "Nothing queued" : "Play something in Spotify to see what's next"))
                    .font(.system(size: 11)).foregroundStyle(.secondary).padding(.vertical, 6)
            } else {
                // a box that scrolls, so the menu keeps its size however long the list is. Each whole row is the button
                // and there's no scroll bar on top of the rows (scroll with the trackpad or wheel)
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { i, s in
                            HStack(spacing: 0) {
                                Button {
                                    if searching { sp.play(s); m.searching = false; m.songQuery = ""; sp.clearResults() }
                                    else { sp.skip(to: i); m.refresh() }
                                } label: {
                                    songRow(s) { Image(systemName: "play.fill").font(.system(size: 10)).foregroundStyle(.secondary).frame(width: 16) }
                                }
                                .buttonStyle(RowButton())
                                .help(searching ? "Play this song next, now" : "Skip ahead to this song")
                                if searching { control("plus", 13) { sp.addToQueue(s) }.help("Add to the end of your queue") }
                            }
                        }
                    }
                }
                .scrollIndicators(.never)
                .padding(.horizontal, -6)
                .frame(maxHeight: 200)
            }
        }
        .padding(10)
        .glass(14)
    }

    func songRow<B: View>(_ s: Song, @ViewBuilder buttons: () -> B) -> some View {
        HStack(spacing: 8) {
            Art(url: s.art, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(s.name).font(.system(size: 12)).lineLimit(1)
                Text(s.artist).font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            buttons()
        }
    }

    /// Connecting a Spotify account: a free developer app and its client ID (no secret).
    func spotifySteps(_ world: World) -> some View {
        let sp = world.player
        return VStack(alignment: .leading, spacing: 6) {
            Text("See what's up next and add songs to your queue. Connect your Spotify account once, about 2 minutes:")
            HStack(alignment: .firstTextBaseline) {
                Text("1. Create an app (any name and description)")
                Spacer()
                Button("Open") { NSWorkspace.shared.open(URL(string: "https://developer.spotify.com/dashboard/create")!) }.buttonStyle(Pill())
            }
            Text("2. Add this Redirect URI, tick Web API, save:")
            HStack {
                Text(MusicPlayer.redirect).font(.system(size: 10.5).monospaced()).foregroundStyle(.primary).textSelection(.enabled)
                Spacer()
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(MusicPlayer.redirect, forType: .string)
                }
                .buttonStyle(Pill())
            }
            Text("3. Copy the Client ID from the app's page:")
            HStack(spacing: 6) {
                TextField("Client ID", text: $m.spotifyID).textFieldStyle(.roundedBorder).foregroundStyle(.primary)
                Button(m.spotifyID.isEmpty ? "Paste" : "Connect") {
                    let id = m.spotifyID.isEmpty ? (NSPasteboard.general.string(forType: .string) ?? "") : m.spotifyID
                    sp.connect(clientID: id) { ok in if ok { m.spotifyID = "" }; m.refresh() }
                    m.refresh()
                }
                .buttonStyle(Pill(strong: true))
            }
            if !sp.status.isEmpty { Text(sp.status) }
            Text("Adding songs to the queue needs Spotify Premium.")
        }
        .font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    var tabs: some View {
        HStack(spacing: 16) {
            ForEach(Array(["Pets", "Closet", "Music", "Focus", "Settings"].enumerated()), id: \.offset) { i, title in
                Button { m.tab = i } label: {
                    VStack(spacing: 3) {
                        Text(title).font(.system(size: 12, weight: m.tab == i ? .semibold : .regular))
                            .foregroundStyle(m.tab == i ? .primary : .secondary)
                        if m.tab == i { Capsule().fill(accent).frame(height: 2).matchedGeometryEffect(id: "line", in: underline) }
                        else { Color.clear.frame(height: 2) }
                    }
                    .fixedSize()
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .animation(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .easeInOut(duration: 0.28), value: m.tab)   // the line slides over
    }

    // MARK: Tabs

    /// The menu turns to another of your pets.
    func lookAfter(_ world: World, _ p: Pet, insteadOf last: Pet) {
        if m.editing && m.draftFor == last.id { world.rename(last, m.draft) }
        m.editing = false   // a name half-typed for the last pet still counts
        m.focus = p === world.pet ? nil : p.id
    }

    /// Only the pets that are out, so the menu stays small however many there are to pick from; the + shows them all.
    @ViewBuilder
    func petsTab(_ world: World, _ main: Pet, _ pet: Pet) -> some View {
        if m.choosing { allPets(world, main) } else { myPets(world, main, pet) }
    }

    /// Click a pet to look after it, its name to rename it, right-click for the rest. In a seasonal look the art (snow, say)
    /// lies only on the pet you're looking after: they're all yours here, so it would mark nothing on every one.
    func myPets(_ world: World, _ main: Pet, _ pet: Pet) -> some View {
        // up to four pets and the + stand in the columns of five; with five pets they all move up a little,
        // and with more (Go crazy) it's still one row, with arrows
        let count = world.pets.count, crowd = count > World.usualCompanions + 1
        let size: CGFloat = count == 5 ? 42 : 46, gap: CGFloat = crowd ? 4 : count == 5 ? 6 : 14
        let pages = (count + 5) / 5, at = world.pets.firstIndex { $0 === pet } ?? 0
        let page = min(m.minePage ?? at / 5, pages - 1), from = max(0, min(page * 5, count - 4))      // the + is the last one
        return VStack(alignment: .leading, spacing: 8) {
            if crowd {
                HStack(alignment: .top, spacing: 4) {
                    arrow("chevron.left", "More of your pets", height: size) { smoothly { m.minePage = (page + pages - 1) % pages } }
                    windowOfFive(from, page: page, of: pages, turn: { m.minePage = $0 }) {
                        HStack(alignment: .top, spacing: gap) {
                            ForEach(Array(world.pets.enumerated()), id: \.element.id) { i, p in
                                let showing = i >= from && i < from + 5
                                myPet(world, main, pet, p, size).allowsHitTesting(showing).accessibilityHidden(!showing)
                            }
                            addPet(world, size).allowsHitTesting(from + 5 > count).accessibilityHidden(from + 5 <= count)
                        }
                    }
                    .modifier(homeButtons(world, from, size, gap))
                    arrow("chevron.right", "More of your pets", height: size) { smoothly { m.minePage = (page + 1) % pages } }
                }
            } else {
                GlassGroup {
                    HStack(alignment: .top, spacing: gap) {
                        ForEach(world.pets, id: \.id) { p in myPet(world, main, pet, p, size) }
                        addPet(world, size)
                    }
                }
                .modifier(homeButtons(world, 0, size, gap))
            }
            if let p = world.pets.first(where: { $0.id == m.renaming }) {
                TextField(p.species.title, text: Binding(get: { m.names[p.id] ?? p.name }, set: { m.names[p.id] = $0 }))
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12))
                    .focused($naming)
                    .id(p.id)
                    .onAppear { DispatchQueue.main.async { naming = true } }
                    .onSubmit { finishRenaming(world, p) }
                    .onChange(of: naming) { focused in if !focused && m.renaming == p.id { finishRenaming(world, p) } }
            }
        }
    }

    /// One of your pets, with its name under it.
    func myPet(_ world: World, _ main: Pet, _ pet: Pet, _ p: Pet, _ size: CGFloat) -> some View {
        let several = world.pets.count > 1
        return VStack(spacing: 4) {
            Tile(face: world.faceImage(p.species),
                 help: several && p === main ? "\(p.name) the \(p.species.title): your main pet" : "\(p.name) the \(p.species.title)",
                 selected: p === pet, size: size,
                 snow: p === pet ? Species.allCases.firstIndex(of: p.species) : nil) {
                smoothly { lookAfter(world, p, insteadOf: pet) }
            }
            Button { startRenaming(world, p) } label: {
                Text(p.name).font(.system(size: 11, weight: p === pet ? .semibold : .regular))
                    .foregroundStyle(p === pet ? .primary : .secondary)
                    .lineLimit(1).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                    .frame(width: size).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Rename \(p.name)")
        }
        .contextMenu {
            Button("Rename \(p.name)") { startRenaming(world, p) }
            if p !== main { Button("Make \(p.name) my main pet") { world.makeMain(p); m.refresh() } }
            else if several { Button("\(p.name) is your main pet") {}.disabled(true) }
            if several { Button("Send \(p.name) home") { smoothly { sendHome(world, p) } } }
        }
    }

    /// The + after your pets.
    func addPet(_ world: World, _ size: CGFloat) -> some View {
        VStack(spacing: 4) {
            Tile(symbol: "plus", help: world.multiPets ? "Bring out more pets, or send some home" : "Pick another pet", size: size) {
                m.lineup = lineup(world); m.page = 0; m.choosing = true
            }
            Text(world.multiPets ? "Add" : "Change").font(.system(size: 11)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true).frame(width: size)
        }
    }

    /// One long row behind a window five pets wide; the arrows beside it slide it along.
    /// A two-finger swipe does too, a page at a time.
    func windowOfFive<C: View>(_ from: Int, page: Int, of pages: Int, turn: @escaping (Int) -> Void, @ViewBuilder _ row: @escaping () -> C) -> some View {
        GlassGroup(content: row)
            .modifier(SwipePages(from: from, page: page, pages: pages, start: { if m.pointed != nil { m.pointed = nil } }, turn: turn))
    }

    /// Finds the pet under the cursor in a row of them and puts its x on top of the whole row: in the shared glass layer
    /// (GlassGroup) the tile's own glass would cover it. The row follows the cursor itself, so the x can't take it away.
    func homeButtons(_ world: World, _ from: Int, _ size: CGFloat, _ gap: CGFloat) -> HomeButtons<some View> {
        let step = size + gap
        return HomeButtons(point: { x in
            let i = x.map { from + Int(max(0, $0) / step) }
            let id = i.flatMap { world.pets.count > 1 && world.pets.indices.contains($0) ? world.pets[$0].id : nil }
            if m.pointed != id { m.pointed = id }
        }, button: Group {
            if world.pets.count > 1, let i = world.pets.firstIndex(where: { $0.id == m.pointed }), (from..<from + 5).contains(i) {
                homeButton(world, world.pets[i]).offset(x: CGFloat(i - from) * step + size - 15, y: size - 15)
            }
        })
    }

    /// The small x on the pet under the cursor: one click and it goes home.
    func homeButton(_ world: World, _ p: Pet) -> some View {
        Button { smoothly { sendHome(world, p) } } label: {
            Image(systemName: "xmark")
                .font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
                .frame(width: 15, height: 15)
                .background(Circle().fill(Color.black.opacity(0.7)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help("Send \(p.name) home")
        .accessibilityLabel("Send \(p.name) home")
    }

    /// Any pet can go home while another one stays out. If it's the main pet, the next one takes over first.
    func sendHome(_ world: World, _ p: Pet) {
        guard world.pets.count > 1 else { return }
        if m.editing && m.draftFor == p.id { world.rename(p, m.draft); m.editing = false }      // half-typed names still count
        if m.renaming == p.id { finishRenaming(world, p) }
        if p === world.pet, let next = world.companions.first { world.makeMain(next) }
        if m.focus == p.id || m.focus == world.pet.id { m.focus = nil }
        m.pointed = nil
        world.toggleCompanion(p.species)
        m.refresh()
    }

    /// Yours first, then the rest.
    func lineup(_ world: World) -> [Species] {
        let out = world.pets.map(\.species)
        return out + Species.lineup.filter { !out.contains($0) }
    }

    /// Every pet there is, five at a time with arrows; in a seasonal look its art (snow, say) lies on the ones that are out.
    func allPets(_ world: World, _ main: Pet) -> some View {
        let all = m.lineup.isEmpty ? lineup(world) : m.lineup
        let pages = (all.count + 4) / 5, page = min(m.page, pages - 1)
        let from = max(0, min(page * 5, all.count - 5))          // the last page is full too: it repeats a few
        let full = world.multiPets && !world.goCrazy && world.companions.count >= world.maxCompanions
        return VStack(spacing: 9) {
            HStack(spacing: 4) {
                arrow("chevron.left", "More pets", height: 46) { smoothly { m.page = (page + pages - 1) % pages } }
                windowOfFive(from, page: page, of: pages, turn: { m.page = $0 }) {
                    HStack(spacing: 4) {
                        ForEach(Array(all.enumerated()), id: \.element) { i, sp in
                            let showing = i >= from && i < from + 5
                            petChoice(world, main, sp).allowsHitTesting(showing).accessibilityHidden(!showing)
                        }
                    }
                }
                arrow("chevron.right", "More pets", height: 46) { smoothly { m.page = (page + 1) % pages } }
            }
            HStack(spacing: 5) {
                ForEach(0..<pages, id: \.self) { i in
                    Circle().fill(i == page ? accent : look?.empty ?? Color.primary.opacity(0.14)).frame(width: 5, height: 5)
                        .accessibilityHidden(true)
                }
                if full { hint("5 is the most").padding(.leading, 6).help("Want more? Look for Go crazy in More settings") }
                Spacer(minLength: 0)
                Button("Done") { m.choosing = false }.buttonStyle(Pill()).fixedSize()
            }
            .padding(.horizontal, 20)           // in line with the pets, not the arrows
        }
    }

    /// One pet: click to switch. Several: click to bring a pet along or send it home.
    func petChoice(_ world: World, _ main: Pet, _ sp: Species) -> some View {
        let out = world.pets.first { $0.species == sp }, multi = world.multiPets
        let tip: String
        if let out { tip = world.pets.count > 1 ? "Send \(out.name) home" : "\(out.name) the \(sp.title)" }
        else { tip = multi ? "Bring a \(sp.title) along" : sp.title }
        return Tile(face: world.faceImage(sp), help: tip, selected: out != nil, size: 46, snow: Species.allCases.firstIndex(of: sp)) {
            if !multi { world.changeSpecies(to: sp); m.choosing = false; m.refresh() }
            else {
                smoothly {
                    if let out { sendHome(world, out) } else { world.toggleCompanion(sp) }
                    m.refresh()
                }
            }
        }
        .opacity(out == nil ? 0.75 : 1)
        .contextMenu {
            if let out, out !== main { Button("Make \(out.name) my main pet") { world.makeMain(out); m.refresh() } }
        }
    }

    /// A slim arrow at the end of a row.
    func arrow(_ symbol: String, _ help: String, height: CGFloat, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                .frame(width: 16, height: height).contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(help).accessibilityLabel(help)
    }

    func startRenaming(_ world: World, _ p: Pet) {
        if let id = m.renaming, let q = world.pets.first(where: { $0.id == id }) { finishRenaming(world, q) }
        m.names[p.id] = p.name; m.renaming = p.id
    }

    func finishRenaming(_ world: World, _ p: Pet) {
        world.rename(p, m.names[p.id] ?? p.name)
        m.names[p.id] = nil
        if m.renaming == p.id { m.renaming = nil }
        m.refresh()
    }

    /// Dress-up: your pet on the left, and a slot for each kind of thing with what it has on. Tap a slot for all there is of
    /// that kind, pick one, and you're back at the slots. Both take the same space, so the menu never changes size.
    func closetTab(_ world: World, _ pet: Pet) -> some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 7) {
                Pixel(img: petImage(world, pet))
                    .padding(8)
                    .frame(width: 88, height: 109)
                    .glass(16)
                HStack(spacing: 6) {
                    wide("dice", m.slot.map { "Surprise me: \($0.name.lowercased())" } ?? "Surprise me") {
                        dress(world, pet) { o in for k in m.slot.map({ [$0] }) ?? Slot.all(pet.species) { shuffle(&o, k, pet.species) } }
                    }
                    wide("xmark", "Back to the usual") {
                        dress(world, pet) { o in for k in m.slot.map({ [$0] }) ?? Slot.all(pet.species) { clear(&o, k) } }
                    }
                }
                .frame(width: 88)
            }
            Group {
                if let open = m.slot { choices(world, pet, open) } else { slots(world, pet) }
            }
            .frame(maxWidth: .infinity).frame(height: 142, alignment: .top)
        }
    }

    /// Your pet with what you touched last in use: asleep for its nightcap, at the movies for its snack.
    func petImage(_ world: World, _ pet: Pet) -> NSImage {
        let on = pet.outfit.today
        switch m.slot ?? m.touched {
        case .phones: return world.gearImage(pet.species, on, 0, cozy: false)
        case .laptop: return world.gearImage(pet.species, on, 3, cozy: false)
        case .nightcap: return world.gearImage(pet.species, on, 2, cozy: false)
        case .snack, .blanket: return world.gearImage(pet.species, on, 1, cozy: pet.cozyMovie)
        default: return world.bodyImage(pet.species, on)
        }
    }

    func slots(_ world: World, _ pet: Pet) -> some View {
        let all = Slot.all(pet.species)
        return VStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(Array(all.dropFirst(row * 3).prefix(3))) { k in
                        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous), on = m.touched == k
                        let name = "\(k.name): \(wornName(pet.outfit, k, pet.species))"
                        Button { smoothly { m.slot = k } } label: {
                            Group {
                                if let on = worn(world, pet.outfit, k, pet.species) { picture(on, 50, 30) }
                                else { picture(example(world, k), 50, 30).grayscale(1).opacity(0.35) }
                            }
                                .padding(.vertical, 3).padding(.horizontal, 2)
                                .frame(maxWidth: .infinity).frame(height: 44)
                                .background(shape.fill(on ? accent.opacity(0.24) : quiet))
                                .overlay(shape.strokeBorder(accent.opacity(on ? 1 : 0), lineWidth: 1.5))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).help(name).accessibilityLabel(name)
                    }
                    // (a pet without all nine keeps the same size for the ones it has)
                    ForEach(0..<max(0, row * 3 + 3 - all.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity).frame(height: 44) }
                }
            }
        }
    }

    func choices(_ world: World, _ pet: Pet, _ k: Slot) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Button { smoothly { m.slot = nil } } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    Text(k.name).font(.system(size: 12, weight: .semibold))
                    Spacer(minLength: 0)
                }
                .frame(height: 20).contentShape(Rectangle())
            }
            .buttonStyle(.plain).help("Back to the closet").accessibilityLabel("\(k.name), back to the closet")
            let own = pet.outfit, gear = own.gear ?? Gear(), cozy = own.cozy ?? Cozy()
            switch k {
            case .hat: grid(Hat.allCases, own.hat, title, { world.accessoryImage(Outfit(hat: $0)) }) { h in pick(world, pet, k) { $0.hat = h } }
            case .glasses: grid(Glasses.allCases, own.glasses, title, { world.accessoryImage(Outfit(glasses: $0)) }) { g in pick(world, pet, k) { $0.glasses = g } }
            case .neck: grid(pet.species.neckwear, own.neck, title, { world.accessoryImage(Outfit(neck: $0)) }) { n in pick(world, pet, k) { $0.neck = n } }
            case .phones: grid(Phones.allCases, gear.phones, title, { world.phonesImage($0) }) { h in pick(world, pet, k) { $0.wear { $0.phones = h } } }
            case .laptop: grid(Laptop.allCases, gear.laptop, title, { world.laptopImage($0) }) { l in pick(world, pet, k) { $0.wear { $0.laptop = l } } }
            case .nightcap: grid(Nightcap.allCases, gear.cap, title, { world.capImage($0) }) { n in pick(world, pet, k) { $0.wear { $0.cap = n } } }
            case .snack: grid(Treat.allCases, own.treat, title, { world.treatImage($0, cozy) }) { t in pick(world, pet, k) { $0.eat(t) } }
            case .blanket: grid([nil] + Blanket.everyday + Blanket.festive, own.cover, title, { $0.map(world.clothImage) }) { b in pick(world, pet, k) { $0.wrap(b) } }
            case .float: grid(Outfit.floaters(pet.species), own.floater(pet.species), { $0?.name ?? "The usual" }, { world.floatImage($0, pet.species) }) { f in pick(world, pet, k) { $0.float(on: f, pet.species) } }
            }
        }
    }

    /// Puts it on and goes back to the slots.
    func pick(_ world: World, _ pet: Pet, _ k: Slot, _ change: (inout Outfit) -> Void) {
        dress(world, pet, change)
        smoothly { m.touched = k; m.slot = nil }
    }

    /// Every choice at once: in lines of three, or of four where that fills them better.
    /// More than twelve go on pages of eight, turned by the arrows beside the title or a two-finger swipe.
    func grid<T: Equatable>(_ all: [T], _ now: T, _ name: @escaping (T) -> String, _ image: @escaping (T) -> NSImage?,
                            _ pick: @escaping (T) -> Void) -> some View {
        let size = all.count > 12 ? 8 : max(1, all.count), pages = (all.count + size - 1) / size
        let page = min(pages - 1, max(0, m.slotPage ?? (all.firstIndex(of: now) ?? 0) / size))
        func turn(_ way: Int) {
            let next = max(0, min(pages - 1, page + way))
            if next != page { smoothly { m.slotPage = next } }
        }
        return tiles(Array(all.dropFirst(page * size).prefix(size)), size, now, name, image, pick)
            .background(Group { if pages > 1 { SwipeCatcher(begin: {}, move: { _ in }, end: { way, _ in turn(way) }) } })
            .overlay(alignment: .topTrailing) {
                if pages > 1 {
                    HStack(spacing: 2) {
                        pageArrow("chevron.left", "Page before", page > 0) { turn(-1) }
                        Text("\(page + 1) of \(pages)").font(.system(size: 10, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
                        pageArrow("chevron.right", "Next page", page < pages - 1) { turn(1) }
                    }
                    .frame(height: 20).offset(y: -25)              // on the title's line
                }
            }
    }

    func pageArrow(_ symbol: String, _ help: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                .frame(width: 20, height: 20).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!on).opacity(on ? 1 : 0.3).help(help).accessibilityLabel(help)
    }

    /// One page of them; `size` is how many a full page has, so the last one keeps its tiles the same size.
    func tiles<T: Equatable>(_ all: [T], _ size: Int, _ now: T, _ name: @escaping (T) -> String, _ image: @escaping (T) -> NSImage?,
                             _ pick: @escaping (T) -> Void) -> some View {
        let across = [7, 8].contains(size) || size > 9 ? 4 : 3, lines = (size + across - 1) / across
        let height = min(55.5, (117 - 6 * CGFloat(lines - 1)) / CGFloat(lines))
        return VStack(spacing: 6) {
            ForEach(0..<lines, id: \.self) { line in
                HStack(spacing: 6) {
                    ForEach(0..<across, id: \.self) { i in
                        let n = line * across + i
                        if n < all.count {
                            let on = all[n] == now, shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
                            Button { pick(all[n]) } label: {
                                picture(image(all[n]), across == 4 ? 38 : 45, min(36, height - 8))
                                    .frame(maxWidth: .infinity).frame(height: height)
                                    .background(shape.fill(on ? accent.opacity(0.24) : quiet))
                                    .overlay(shape.strokeBorder(accent.opacity(on ? 1 : 0), lineWidth: 1.5))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).help(name(all[n])).accessibilityLabel(name(all[n])).accessibilityAddTraits(on ? .isSelected : [])
                        } else { Color.clear.frame(maxWidth: .infinity).frame(height: height) }
                    }
                }
            }
        }
    }

    /// A thing's picture, 2 points a pixel and smaller only where it wouldn't fit; a crossed circle for nothing.
    func picture(_ img: NSImage?, _ width: CGFloat, _ height: CGFloat) -> some View {
        let cells = img.map { CGSize(width: $0.size.width / 8, height: $0.size.height / 8) } ?? CGSize(width: 1, height: 1)
        let pixel = min(2, width / cells.width, height / cells.height)
        return Group {
            if let img { Pixel(img: img).frame(width: cells.width * pixel, height: cells.height * pixel) }
            else { Image(systemName: "circle.slash").font(.system(size: 14)).foregroundStyle(.secondary) }
        }
    }

    func worn(_ world: World, _ o: Outfit, _ k: Slot, _ sp: Species) -> NSImage? {
        let gear = o.gear ?? Gear()
        switch k {
        case .hat: return world.accessoryImage(Outfit(hat: o.hat))
        case .glasses: return world.accessoryImage(Outfit(glasses: o.glasses))
        case .neck: return world.accessoryImage(Outfit(neck: o.neck))
        case .phones: return world.phonesImage(gear.phones)
        case .laptop: return world.laptopImage(gear.laptop)
        case .nightcap: return world.capImage(gear.cap)
        case .snack: return world.treatImage(o.treat, o.cozy ?? Cozy())
        case .blanket: return o.cover.map(world.clothImage)
        case .float: return world.floatImage(o.floater(sp), sp)
        }
    }

    /// What a slot with nothing on shows, faded: one of the things that go there.
    func example(_ world: World, _ k: Slot) -> NSImage? {
        switch k {
        case .hat: return world.accessoryImage(Outfit(hat: .crown))
        case .glasses: return world.accessoryImage(Outfit(glasses: .round))
        case .neck: return world.accessoryImage(Outfit(neck: .bowtie))
        case .blanket: return world.clothImage(.plaid)
        default: return nil
        }
    }

    func wornName(_ o: Outfit, _ k: Slot, _ sp: Species) -> String {
        let gear = o.gear ?? Gear()
        switch k {
        case .hat: return title(o.hat)
        case .glasses: return title(o.glasses)
        case .neck: return title(o.neck)
        case .phones: return title(gear.phones)
        case .laptop: return title(gear.laptop)
        case .nightcap: return title(gear.cap)
        case .snack: return title(o.treat)
        case .blanket: return title(o.cover)
        case .float: return o.floater(sp)?.name ?? "The usual"
        }
    }

    func shuffle(_ o: inout Outfit, _ k: Slot, _ sp: Species) {
        switch k {
        case .hat: o.hat = Hat.allCases.randomElement()!
        case .glasses: o.glasses = Glasses.allCases.randomElement()!
        case .neck: o.neck = sp.neckwear.randomElement()!
        case .phones: o.wear { $0.phones = Phones.allCases.randomElement()! }
        case .laptop: o.wear { $0.laptop = Laptop.allCases.randomElement()! }
        case .nightcap: o.wear { $0.cap = Nightcap.allCases.randomElement()! }
        case .snack: o.eat(Treat.allCases.randomElement()!)
        case .blanket: o.wrap(([nil] + Blanket.everyday).randomElement()!)
        case .float: o.float(on: ([nil] + Floater.everyday(sp)).randomElement()!, sp)
        }
    }

    func clear(_ o: inout Outfit, _ k: Slot) {
        switch k {
        case .hat: o.hat = .none
        case .glasses: o.glasses = .none
        case .neck: o.neck = .none
        case .phones: o.wear { $0.phones = .classic }
        case .laptop: o.wear { $0.laptop = .classic }
        case .nightcap: o.wear { $0.cap = .classic }
        case .snack: o.eat(.cocoa(.cinnamon))
        case .blanket: o.cozy?.blanket = .plaid; o.cozy?.on = nil; o.festive = nil
        case .float: o.float = nil; o.festive?.picks[FestiveKind.float.rawValue] = nil
        }
    }

    /// The two buttons under the pet.
    func wide(_ symbol: String, _ help: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 11, weight: .regular))
                .frame(maxWidth: .infinity).frame(height: 26)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(quiet))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(help).accessibilityLabel(help)
    }

    func dress(_ world: World, _ pet: Pet, _ change: (inout Outfit) -> Void) {
        var o = pet.outfit
        change(&o)
        world.setOutfit(o, for: pet)
        m.refresh()
    }

    /// The fill of a quiet button or row.
    var quiet: Color { look?.tile ?? Color.primary.opacity(0.08) }

    func title(_ b: Blanket?) -> String { b.map { title($0) } ?? "No blanket" }
    func title(_ b: Blanket) -> String {
        if let holiday = Season(rawValue: b.rawValue) { return "\(holiday.title) blanket" }
        return ["plaid": "Red plaid", "snow": "Snowfall", "stripes": "Green stripes", "hearts": "Pink hearts", "night": "Night sky", "knit": "Knitted",
                "gingham": "Yellow gingham", "rainbow": "Rainbow", "patchwork": "Patchwork", "daisies": "Daisies", "clouds": "Clouds", "lavender": "Lavender"][b.rawValue] ?? b.rawValue
    }
    func title(_ c: Cup) -> String {
        ["cinnamon": "Cocoa with cinnamon", "marshmallows": "Cocoa with marshmallows",
         "boba": "Bubble tea", "coconut": "Coconut", "teacup": "Cup of tea", "carton": "Strawberry milk", "lemonade": "Lemonade"][c.rawValue] ?? c.rawValue
    }

    func title(_ p: Phones) -> String {
        ["classic": "Usual headphones", "cat": "Cat ears", "bear": "Bear ears", "frog": "Frog", "fluffy": "Fluffy", "sprout": "Sprout",
         "bunny": "Bunny ears", "gold": "Night and gold", "lilac": "Lilac", "sky": "Sky blue"][p.rawValue] ?? p.rawValue
    }
    func title(_ t: Treat) -> String {
        switch t {
        case .cocoa(let c): return title(c)
        case .other(let s): return title(s)
        }
    }
    func title(_ l: Laptop) -> String {
        ["classic": "Usual laptop", "heart": "Pink heart", "star": "Night star", "leaf": "Mint sprout", "cloud": "Sky cloud", "paw": "Paw print",
         "music": "Music", "moon": "Moon", "fish": "Little fish", "butterfly": "Butterfly", "bolt": "Lightning", "smile": "Smiley"][l.rawValue] ?? l.rawValue
    }
    func title(_ s: Snack) -> String {
        ["popcorn": "Popcorn", "candy": "Candy", "fries": "Fries", "iceCream": "Ice cream", "chips": "Chips", "cocoa": "Cocoa and a blanket",
         "donut": "Donut", "cupcake": "Cupcake", "watermelon": "Watermelon", "onigiri": "Rice ball", "cottonCandy": "Cotton candy"][s.rawValue] ?? s.rawValue
    }
    func title(_ n: Nightcap) -> String {
        ["classic": "Usual nightcap", "night": "Night sky", "cloud": "Clouds", "stripes": "Stripes", "moon": "Moon and stars", "knit": "Cozy knit", "plaid": "Plaid"][n.rawValue] ?? n.rawValue
    }

    func title(_ h: Hat) -> String {
        ["none": "No hat", "bow": "Bow", "flower": "Flower", "crown": "Crown", "topHat": "Top hat", "party": "Party hat",
         "witch": "Witch hat", "cowboy": "Cowboy hat", "santa": "Santa hat",
         "beret": "Beret", "ballcap": "Cap", "chef": "Chef hat", "garland": "Flower crown", "straw": "Straw hat", "sunflower": "Sunflower", "pinkCowboy": "Pink cowboy hat"][h.rawValue] ?? h.rawValue
    }
    func title(_ g: Glasses) -> String {
        ["none": "No glasses", "shades": "Shades", "hearts": "Heart glasses", "round": "Round glasses", "gold": "Gold glasses", "violet": "Purple hearts", "threeD": "3D glasses"][g.rawValue] ?? g.rawValue
    }
    func title(_ n: Neckwear) -> String {
        ["none": "Nothing", "scarf": "Scarf", "bowtie": "Bow tie", "bell": "Bell collar", "bandana": "Bandana", "ribbon": "Big bow",
         "locket": "Heart locket", "tie": "Tie", "medal": "Medal", "sailor": "Sailor collar", "blueScarf": "Blue scarf", "yellowScarf": "Yellow scarf"][n.rawValue] ?? n.rawValue
    }

    /// The menu's Settings: one tidy list of what you change most. Everything else is in the Advanced Settings window.
    func settingsTab(_ world: World) -> some View {
        VStack(spacing: 9) {
            card {
                switchRow(.sound, "Sounds", "Your pets' voices and other sounds", world.soundOn) { world.setSound(!world.soundOn) }
                line
                switchRow(.gravity, "Gravity", "Off: your pet walks on every edge of the screen, and birds fly about", world.gravity) { world.setGravity(!world.gravity) }
                line
                switchRow(.snowflake, "Seasonal looks", "The menus and cards dress up for the season by themselves, like snow in winter. Off: the normal look all year. Pick which ones in More settings › Looks",
                          world.seasonalLooks) { world.seasonalLooks.toggle(); world.save() }
                line
                switchRow(.pets, "Several pets", world.goCrazy ? "As many as you like on your desktop together. Pick them in the Pets tab" : "Up to five on your desktop together. Pick them in the Pets tab", world.multiPets) { world.setMultiPets(!world.multiPets) }
            }
            card {
                settingRow(.drop, "Water") {
                    HStack(spacing: 2) {
                        Text("\(world.waterText(world.waterToday, unit: false)) of \(world.waterText(world.waterGoalML, unit: world.waterUnit != .glasses))")
                            .monospacedDigit().foregroundStyle(.secondary)
                        control("minus", 11) { world.undoWater(); m.refresh() }.disabled(world.waterToday == 0).help("Take one off")
                        control("plus", 11) { world.drankWater(); m.refresh() }.help("Add \(world.waterText(world.servingML))")
                    }
                }
                .help("Goal, units and reminders are in More settings › Water")
                line
                settingRow(.paw, "Pet size") { sizePicker(world) }
            }
            card {
                Button { world.openAdvanced() } label: {
                    settingRow(.gear, "More settings") {
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .help("Water, reminders, sleep, staying in place, following, sounds, calendar, music and the bell")
            }
            HStack(spacing: 9) {
                wideButton((world.hidden ? "Show pet" : "Hide pet") + (world.pets.count > 1 ? "s" : "")) { world.toggleHidden(); m.refresh() }
                    .help("⌃⌥P brings your pets back (or opens this menu)")
                wideButton("Quit") { world.quit() }.help("Quit Pocket Pet")
            }
        }
    }

    /// One of two buttons that share a line.
    func wideButton(_ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(name).fontWeight(.medium).frame(maxWidth: .infinity).frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(quiet))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Rows that belong together, on one quiet card.
    func card<C: View>(@ViewBuilder _ rows: () -> C) -> some View {
        VStack(spacing: 0) { rows() }
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(quiet))
    }

    var line: some View { Rectangle().fill(look?.empty ?? Color.primary.opacity(0.1)).frame(height: 1) }

    func settingRow<C: View>(_ glyph: Glyph, _ name: String, @ViewBuilder _ end: () -> C) -> some View {
        HStack(spacing: 9) {
            GlyphView(glyph: glyph, pixel: 1.25).frame(width: 19)
            Text(name).fontWeight(.medium).lineLimit(1).fixedSize()
            Spacer(minLength: 4)
            end()
        }
        .frame(height: 30)
        .contentShape(Rectangle())
    }

    /// Click anywhere on the row to flip it.
    func switchRow(_ glyph: Glyph, _ name: String, _ help: String, _ on: Bool, _ flip: @escaping () -> Void) -> some View {
        Button { smoothly { flip(); m.refresh() } } label: {
            settingRow(glyph, name) {
                Capsule().fill(on ? accent : look?.empty ?? Color.primary.opacity(0.16))
                    .frame(width: 32, height: 19)
                    .overlay(alignment: on ? .trailing : .leading) { Circle().fill(Color.white).padding(2) }
            }
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(name).accessibilityValue(on ? "On" : "Off")
    }

    func sizePicker(_ world: World) -> some View {
        HStack(spacing: 0) {
            ForEach([(3, "Small"), (4, "Medium"), (5, "Big")], id: \.0) { size, name in
                let on = world.sizeSetting == size
                Button { smoothly { world.setSize(size); m.refresh() } } label: {
                    Text(name).font(.system(size: 11.5, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? look?.onAccent ?? Color.white : look?.ink ?? Color.primary)
                        .frame(width: 52, height: 19)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(on ? accent : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(quiet))
    }

    // MARK: Advanced Settings panes (a standard settings window: a sidebar, and grouped forms)

    @ViewBuilder
    func pane(_ name: String, _ world: World) -> some View {
        switch name {
        case "Focus": focusPane(world)
        case "Water": waterPane(world)
        case "Reminders": remindersPane(world)
        case "Sounds": soundsPane(world)
        case "Looks": looksPane(world)
        case "App": appPane(world)
        case "Connections": connectionsPane(world)
        case "Behaviour": behaviourPane(world)
        default: petPane(world)
        }
    }

    func caption(_ s: String) -> some View { Text(s).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }

    func save(_ world: World) { world.save(); m.refresh() }

    /// Things you rarely change, folded into one line that says what's in it. Click anywhere on the line to open it.
    @ViewBuilder
    func fold<C: View>(_ name: String, _ about: String, @ViewBuilder _ inside: () -> C) -> some View {
        let open = m.unfolded.contains(name)
        Button { smoothly { if open { m.unfolded.remove(name) } else { m.unfolded.insert(name) } } } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) { Text(name); caption(about) }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    .rotationEffect(.degrees(open ? 90 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(open ? "Open" : "Closed")
        if open { inside() }
    }

    @ViewBuilder
    func behaviourPane(_ world: World) -> some View {
        Section("Sleep") {
            Picker("Falls asleep after", selection: Binding(get: { Int(world.sleepAfter) }, set: { world.sleepAfter = Double($0); save(world) })) {
                Text("1 minute").tag(60); Text("2 minutes").tag(120); Text("5 minutes").tag(300); Text("10 minutes").tag(600); Text("Never").tag(0)
            }
            Picker("The nap button lasts", selection: Binding(get: { Int(world.napLength) }, set: { world.napLength = Double($0); save(world) })) {
                Text("Until I wake it").tag(0); Text("5 minutes").tag(300); Text("15 minutes").tag(900); Text("30 minutes").tag(1800); Text("1 hour").tag(3600)
            }
            Toggle("Music wakes it up", isOn: Binding(get: { world.startleOnMusic }, set: { world.startleOnMusic = $0; save(world) }))
        }
        Section("Moving around") {
            Toggle(isOn: Binding(get: { world.gravity }, set: { world.setGravity($0); m.refresh() })) {
                Text("Gravity")
                Text("Off: it walks on every edge of the screen, and birds fly about")
            }
            Toggle(isOn: Binding(get: { world.stillness > 0 }, set: { world.stillness = $0 ? 1 : 0; save(world) })) {
                Text("Stay in place")
                Text("It still grooms and looks around")
            }
            if world.stillness > 0 {
                Toggle("Still types along with you", isOn: Binding(get: { world.stillTyping }, set: { world.stillTyping = $0; save(world) }))
                Toggle("Still watches videos with you", isOn: Binding(get: { world.stillWatching }, set: { world.stillWatching = $0; save(world) }))
                Toggle("Still listens to music", isOn: Binding(get: { world.stillMusic }, set: { world.stillMusic = $0; save(world) }))
            }
        }
        Section("More") {
            fold("Following your cursor", "What the map pin in the menu does") {
                Picker("Speed", selection: Binding(get: { world.followSpeed }, set: { world.followSpeed = $0; save(world) })) {
                    Text("Slow").tag(0); Text("Normal").tag(1); Text("Fast").tag(2)
                }
                .pickerStyle(.segmented)
                Picker("Follows for", selection: Binding(get: { Int(world.followFor) }, set: { world.followFor = Double($0); save(world) })) {
                    Text("30 seconds").tag(30); Text("1 minute").tag(60); Text("5 minutes").tag(300); Text("Until I stop it").tag(0)
                }
            }
            fold("Fullscreen apps, snacks and toys", "Where it goes, and putting things away") {
                Picker("In fullscreen apps", selection: Binding(get: { world.fullscreenClimb }, set: { world.fullscreenClimb = $0; save(world) })) {
                    Text("Goes up to the top edge").tag(true); Text("Stays at the bottom").tag(false)
                }
                .help("Fullscreen videos always keep it in the black bar at the bottom")
                Toggle("Double-click a snack or toy to put it away", isOn: Binding(get: { Item.doubleClickRemoves }, set: { Item.doubleClickRemoves = $0; save(world) }))
            }
        }
    }

    /// Today's glass, how much, how you're doing against your day, and − / +.
    func waterToday(_ world: World) -> some View {
        let today = world.waterToday, goal = world.waterGoalML
        return HStack(spacing: 10) {
            Image(nsImage: waterGlassImage(Double(today) / Double(max(1, goal)))).interpolation(.none).resizable()
                .aspectRatio(contentMode: .fit).frame(height: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(world.waterLine).font(.system(size: 12, weight: .medium)).lineLimit(1).fixedSize()
                Text(world.paceText).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            // + adds a glass (or a sip); − takes one back if you pressed + by mistake
            control("minus", 12) { world.undoWater(); m.refresh() }.disabled(today == 0).help("Take one off")
            control("plus", 12) { world.drankWater(); m.refresh() }.help("Add \(world.waterText(world.servingML))")
        }
    }

    func minutesBinding(_ get: @escaping () -> Int, _ set: @escaping (Int) -> Void) -> Binding<Date> {
        Binding(get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(get()) * 60) },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); set((c.hour ?? 0) * 60 + (c.minute ?? 0)) })
    }

    @ViewBuilder
    func waterPane(_ world: World) -> some View {
        Section("Today") { waterToday(world) }
        Section("Reminders") {
            Picker("Remind me", selection: Binding(get: { Int(world.waterEvery) }, set: { world.setWater(Double($0)); m.refresh() })) {
                Text("Off").tag(0)
                Text("When I fall behind").tag(-1)
                Divider()
                Text("Every 15 minutes").tag(900); Text("Every 20 minutes").tag(1200); Text("Every 30 minutes").tag(1800)
                Text("Every 45 minutes").tag(2700); Text("Every hour").tag(3600); Text("Every 1½ hours").tag(5400)
                Text("Every 2 hours").tag(7200); Text("Every 3 hours").tag(10800)
            }
            if world.waterEvery != 0 {
                Toggle("Not while I sleep", isOn: Binding(get: { world.quietAtNight }, set: { world.quietAtNight = $0; save(world) }))
                if world.quietAtNight || world.waterEvery < 0 {
                    DatePicker("I wake up at", selection: minutesBinding({ world.wakeMinutes }, { world.wakeMinutes = $0; save(world) }), displayedComponents: .hourAndMinute)
                    DatePicker("I go to bed at", selection: minutesBinding({ world.bedMinutes }, { world.bedMinutes = $0; save(world) }), displayedComponents: .hourAndMinute)
                }
                caption("Only while you're at your computer, and never after you've reached your goal.")
            }
        }
        Section("Goal") {
            Picker("Daily goal", selection: Binding(get: { world.waterGoalMode }, set: { world.waterGoalMode = $0; save(world) })) {
                Text("I pick it").tag(0); Text("Work it out for me").tag(1)
            }
            .pickerStyle(.segmented)
            if world.waterGoalMode == 0 {
                let step = world.waterUnit == .ml ? 100 : world.waterUnit == .oz ? 118 : world.servingML
                Stepper("\(world.waterText(world.fixedGoalML)) a day",
                        value: Binding(get: { world.fixedGoalML }, set: { world.fixedGoalML = max(500, min(6000, $0)); save(world) }), step: step)
            } else {
                let lb = world.weightInLB
                Stepper("Weight: \(lb ? Int((world.weightKG * 2.2046).rounded()) : Int(world.weightKG.rounded())) \(lb ? "lb" : "kg")",
                        value: Binding(get: { world.weightKG }, set: { world.weightKG = max(25, min(250, $0)); save(world) }), step: lb ? 0.4536 : 1)
                Picker("Weight in", selection: Binding(get: { world.weightInLB }, set: { world.weightInLB = $0; save(world) })) {
                    Text("kg").tag(false); Text("lb").tag(true)
                }
                .pickerStyle(.segmented)
                Picker("How active you are", selection: Binding(get: { world.activity }, set: { world.activity = $0; save(world) })) {
                    Text("Light").tag(0); Text("Moderate").tag(1); Text("Very active").tag(2)
                }
                Toggle("Hot weather", isOn: Binding(get: { world.hotWeather }, set: { world.hotWeather = $0; save(world) }))
                LabeledContent("That makes") {
                    Text(world.waterUnit == .ml ? world.waterText(world.tailoredGoalML)
                         : "\(world.waterText(world.tailoredGoalML)) (\(NumberFormatter.localizedString(from: NSNumber(value: world.tailoredGoalML), number: .decimal)) ml)")
                        .fontWeight(.semibold)
                }
                caption("About 33 ml per kg of body weight, plus more when you're active or it's hot. A rough guide, not medical advice.")
            }
        }
        Section("More") {
            fold("History", "Your week or month in a chart") { waterHistory(world) }
            fold("Glasses, sips and units", "How your water is counted") {
                Picker("Count in", selection: Binding(get: { world.waterUnit }, set: { world.waterUnit = $0; save(world) })) {
                    Text("Glasses").tag(WaterUnit.glasses); Text("Sips").tag(WaterUnit.sips)
                    Text("Millilitres").tag(WaterUnit.ml); Text("Ounces").tag(WaterUnit.oz)
                }
                Picker(world.waterUnit == .glasses ? "A glass is" : "Each + adds", selection: Binding(get: { world.glassML }, set: { world.glassML = $0; save(world) })) {
                    ForEach([150, 200, 250, 300, 350, 400, 500], id: \.self) { ml in Text("\(ml) ml").tag(ml) }
                }
                .disabled(world.waterUnit == .sips)
                if world.waterUnit == .sips {
                    Picker("A sip is", selection: Binding(get: { world.sipML }, set: { world.sipML = $0; save(world) })) {
                        ForEach([15, 20, 25, 30, 40], id: \.self) { ml in Text("\(ml) ml").tag(ml) }
                    }
                }
            }
        }
    }

    /// Water per day over the last week or month, the goal as a line, and a few numbers (in your unit).
    @ViewBuilder
    func waterHistory(_ world: World) -> some View {
        let goalML = world.waterGoalML, h = world.waterHistory, cal = Calendar.current
        let days = (0..<m.waterDays).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: cal.startOfDay(for: World.waterNow)) }
        let mls = days.map { h[World.isoDay($0)] ?? 0 }
        let values = mls.map { world.waterValue($0) }, goal = world.waterValue(goalML)
        let blue = Color(red: 0.24, green: 0.61, blue: 0.94)
        // days in a row at the goal, up to today (today doesn't break it while it's still going)
        let streak: Int = {
            var n = 0
            for (i, v) in mls.enumerated().reversed() {
                if v >= goalML { n += 1 } else if i == mls.count - 1 { continue } else { break }
            }
            return n
        }()
        let logged = mls.filter { $0 > 0 }
        Picker("", selection: $m.waterDays) { Text("Week").tag(7); Text("Month").tag(30) }
            .pickerStyle(.segmented).labelsHidden()
        Chart {
            ForEach(Array(zip(days, values)), id: \.0) { d, v in
                BarMark(x: .value("Day", d, unit: .day), y: .value("Water", v))
                    .foregroundStyle(v >= goal ? blue : blue.opacity(0.45))
                    .cornerRadius(3)
            }
            RuleMark(y: .value("Goal", goal))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .foregroundStyle(.secondary)
                .annotation(position: .top, alignment: .leading) { Text("Goal").font(.system(size: 10)).foregroundStyle(.secondary) }
        }
        .chartXAxis {
            if m.waterDays == 7 {
                AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.abbreviated)) }
            } else {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in AxisGridLine(); AxisValueLabel(format: .dateTime.day().month(.abbreviated)) }
            }
        }
        .chartYScale(domain: 0...max(goal * 1.15, (values.max() ?? 0) * 1.1, 1))
        .frame(height: 150)
        HStack {
            stat(logged.isEmpty ? "–" : world.waterText(logged.reduce(0, +) / logged.count), "a day on average")
            Spacer()
            stat("\(mls.filter { $0 >= goalML }.count) of \(m.waterDays)", "days at your goal")
            Spacer()
            stat("\(streak)", "day streak")
        }
        caption("A day runs from 4 AM to 4 AM, so a drink after midnight still counts for the day before.")
    }

    func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.system(size: 17, weight: .semibold)).monospacedDigit()
            Text(label).font(.system(size: 10.5)).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    func remindersPane(_ world: World) -> some View {
        Section("Your reminders") {
            if world.habits.isEmpty { caption("Add your own, like stretching, vitamins or a walk. Your pet tells you when it's time.") }
            ForEach(world.habits) { h in
                HStack(spacing: 8) {
                    Image(systemName: "checklist").foregroundStyle(accent).frame(width: 18)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(h.text).lineLimit(1)
                        Text(h.label).font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { world.removeHabit(h.id); m.refresh() } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless).help("Delete this reminder")
                }
            }
        }
        Section("New reminder") {
            TextField("What", text: $m.habitText, prompt: Text("Stretch, drink tea, take vitamins..."))
            Picker("When", selection: $m.habitEvery) {
                Text("Every day at a time").tag(0); Text("Every 30 minutes").tag(1800); Text("Every hour").tag(3600); Text("Every 2 hours").tag(7200)
            }
            if m.habitEvery == 0 { DatePicker("Time", selection: $m.habitTime, displayedComponents: .hourAndMinute) }
            HStack {
                Spacer()
                Button("Add") {
                    let text = m.habitText.trimmingCharacters(in: .whitespaces)
                    guard !text.isEmpty else { return }
                    let c = Calendar.current.dateComponents([.hour, .minute], from: m.habitTime)
                    world.addHabit(Habit(text: text, every: Double(m.habitEvery), hour: c.hour ?? 9, minute: c.minute ?? 0))
                    m.habitText = ""
                    m.refresh()
                }
                .disabled(m.habitText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    @ViewBuilder
    func soundsPane(_ world: World) -> some View {
        Section {
            Toggle("Play sounds", isOn: Binding(get: { world.soundOn }, set: { world.setSound($0); m.refresh() }))
        }
        Section("Volume") {
            volumeRow(world, "all", "All sounds", sample: "pop")
            ForEach(Synth.categories, id: \.key) { c in
                volumeRow(world, c.key, c.name, sample: ["voice": world.pet.species.vocal.sound, "purr": "purr", "chime": "chime",
                                                          "eating": "chomp", "toys": "boing"][c.key] ?? "pop")
            }
        }
        .disabled(!world.soundOn)
    }

    /// A volume slider that plays its sound when you let go, so you hear the new level.
    func volumeRow(_ world: World, _ key: String, _ name: String, sample: String) -> some View {
        LabeledContent(name) {
            Slider(value: Binding(get: { world.volumes[key] ?? 1 }, set: { world.setVolume($0, for: key) }), in: 0...1,
                   onEditingChanged: { editing in if !editing { world.synth.play(sample) } })
                .frame(width: 180)
        }
    }

    /// Due soon: ManageBac's calendar link, plus any calendars you pick (Google Classroom puts each class's due dates in a
    /// Google calendar of its own). Your pet reminds you the evening before and the morning a task is due.
    @ViewBuilder
    func manageBac(_ world: World) -> some View {
        let t = world.tasks
        let cals = world.pickableCalendars
        let picked = cals.filter { world.dueCalendars.contains($0.id) }
        connection("checklist", "Due soon", world.dueConnected ? dueText(world) : "Reminders the evening before and the morning a task is due") {
            EmptyView()
        }
        // calendars: Google Classroom, a homework calendar, Canvas or Schoology added to your calendar...
        source("calendar.badge.checkmark", picked.isEmpty ? "From your calendars" : picked.map(\.title).joined(separator: ", ")) {
            if cals.isEmpty {
                status("Connect a calendar first")
            } else {
                Menu(picked.isEmpty ? "Pick" : "\(picked.count) picked") {
                    ForEach(Array(Set(cals.map(\.account))).sorted(), id: \.self) { account in
                        Section(account) {
                            ForEach(cals.filter { $0.account == account }) { c in
                                Toggle(c.title, isOn: Binding(get: { world.dueCalendars.contains(c.id) },
                                                              set: { world.setDue(c.id, $0); m.refresh() }))
                            }
                        }
                    }
                }
                .menuStyle(.borderlessButton).fixedSize()
                .help("Events in these calendars are listed under Due soon instead of in the day's agenda")
            }
        }
        if t.connected {
            source("graduationcap", "ManageBac") { Button("Disconnect") { t.disconnect(); m.refresh() }.buttonStyle(Pill()) }
        } else {
            source("graduationcap", "ManageBac") {
                Button(m.unfolded.contains("ManageBac") ? "Close" : "Add") { if m.unfolded.remove("ManageBac") == nil { m.unfolded.insert("ManageBac") } }.buttonStyle(Pill())
            }
        }
        if !t.connected && m.unfolded.contains("ManageBac") {
            HStack {
                TextField("webcal:// link from ManageBac", text: $m.mbLink).textFieldStyle(.roundedBorder)
                Button("Add") { t.setLink(m.mbLink) { ok in if ok { m.mbLink = "" }; m.refresh() } }.buttonStyle(Pill(strong: true)).disabled(m.mbLink.isEmpty)
            }
            .padding(.leading, 22)
        }
        if !t.status.isEmpty { hint(t.status) }
        else if !t.connected && m.unfolded.contains("ManageBac") { hint("In ManageBac: Calendar, then Subscribe / iCal, and paste the link here.") }
        else if picked.isEmpty { hint("Google Classroom: connect Google above, then pick your class calendars.") }
    }

    func dueText(_ world: World) -> String {
        let soon = Agenda.dueSoon(world.dueEvents).count
        return soon == 0 ? "Connected: nothing due this week" : "Connected: \(soon) due this week"
    }

    @ViewBuilder
    func connectionsPane(_ world: World) -> some View {
        Section("Calendar") { calendar(world) }
        Section("Homework") { manageBac(world) }
        Section("Music") {
            connection("music.note", "Play and skip songs",
                       world.player.running ? "Playing in \(world.player.appName)" : "Works with every player, nothing to sign in to") {
                EmptyView()
            }
            // what each kind of player needs (only Spotify's queue and search need an account)
            if world.player.spotifyInstalled {
                source("dot.radiowaves.left.and.right", "Spotify") {
                    if world.player.connected {
                        status("Queue and search on")
                        Button("Disconnect") { world.player.disconnect(); m.refresh() }.buttonStyle(Pill())
                    }
                    else { Button("Add queue") { m.tab = 2; m.spotifySetup = true; world.closeAdvanced() }.buttonStyle(Pill()).help("Optional: connect your Spotify account to see and add to your queue") }
                }
            }
            source("music.note.list", "Apple Music") { status("Ready") }
            source("speaker.wave.2", "Any other player") {
                if world.trusted { status("Media keys") }
                else { Button("Allow") { world.requestAccessibility() }.buttonStyle(Pill()).help("Play and skip in any player need Accessibility") }
            }
            .help("YouTube Music, Tidal, VLC, a music site in your browser...")
        }
        Section("Notifications") {
            connection("bell", "Notification bell",
                       !world.bellOn ? "Off" : world.trusted ? "Every app" + (world.bellTabs ? " and browser tabs" : "") : (world.bellTabs ? "Browser tabs only for now" : "Waiting for Accessibility")) {
                toggle(Binding(get: { world.bellOn }, set: { world.setBell($0); m.refresh() }))
            }
            if world.bellOn {
                row("   Browser tabs") { toggle(Binding(get: { world.bellTabs }, set: { world.setBellTabs($0); m.refresh() })) }
                    .help("Rings when a tab's title shows new messages, like \"(2) Discord\"")
            }
            if !world.trusted {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    hint("To ring for every app, and to control any music player, Pocket Pet needs one permission: press Open, then switch it on under Accessibility.")
                    Button("Open") { world.requestAccessibility() }.buttonStyle(Pill(strong: true)).fixedSize()
                }
                fold("Already on, but not working?", "Or it asks for a password") {
                    hint("The switch may belong to an older copy: select Pocket Pet in that list, click −, then add it again with +. On a Mac you're not an admin of, it asks for an admin's password.")
                }
            }
        }
    }

    /// One button that takes the limit off, then every pet there is to pick from.
    @ViewBuilder
    func goCrazySection(_ world: World) -> some View {
        Section("Go crazy") {
            if world.goCrazy && world.multiPets {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 46, maximum: 46), spacing: 8, alignment: .leading)], alignment: .leading, spacing: 8) {
                    ForEach(Species.lineup) { petChoice(world, world.pet, $0) }
                }
                .padding(.vertical, 4)
                HStack {
                    Button("Everyone") { world.bringEveryone() }.disabled(world.pets.count == Species.lineup.count)
                    Button("Just \(world.pet.name)") { smoothly { world.sendOthersHome(); m.refresh() } }.disabled(world.pets.count == 1)
                    Spacer()
                    Button("Back to normal") { smoothly { world.setGoCrazy(false); m.refresh() } }
                        .help("Five pets at most. The others go home and keep their names and outfits")
                }
                caption("\(world.pets.count) of \(Species.lineup.count) out. Click a pet to bring it out or send it home. The more there are, the more battery they use.")
            } else {
                Button("Remove the limit") { smoothly { world.setGoCrazy(true); m.refresh() } }
                caption("Normally up to five pets can be out. Without the limit, pick any of them, or all \(Species.lineup.count) at once.")
            }
        }
    }

    @ViewBuilder
    func petPane(_ world: World) -> some View {
        Section {
            HStack(spacing: 12) {
                Pixel(img: world.faceImage(world.pet.species, world.pet.outfit, roomForHat: true)).frame(width: 44, height: 44)
                TextField("Name", text: Binding(get: { m.editing && m.draftFor == world.pet.id ? m.draft : world.pet.name },
                                        set: { guard $0 != world.pet.name || m.editing else { return }; m.draft = $0; m.editing = true; m.draftFor = world.pet.id }))
                    .textFieldStyle(.roundedBorder).labelsHidden()
                    .onSubmit { if m.draftFor == world.pet.id { world.rename(m.draft) }; m.editing = false; m.refresh() }       // saved on Return, so it doesn't announce every letter
            }
            .help("Type a new name and press Return")
            Picker("Size", selection: Binding(get: { world.sizeSetting }, set: { world.setSize($0); m.refresh() })) {
                Text("Small").tag(3); Text("Medium").tag(4); Text("Big").tag(5)
            }
            .pickerStyle(.segmented)
            Toggle("Show its name above it", isOn: Binding(get: { world.showName }, set: { world.showName = $0; save(world) }))
        }
        Section("More pets") {
            Toggle(isOn: Binding(get: { world.multiPets }, set: { world.setMultiPets($0); m.refresh() })) {
                Text("Several pets")
                Text("Pick them in the menu's Pets tab")
            }
            if world.multiPets {
                Toggle("They play together", isOn: Binding(get: { world.playTogether }, set: { world.playTogether = $0; save(world) }))
                Toggle(isOn: Binding(get: { world.modesTogether }, set: { world.modesTogether = $0; m.refresh() })) {
                    Text("Naps and modes for all of them")
                    Text("Off: only for the pet you're looking after")
                }
            }
        }
        goCrazySection(world)
    }

    @ViewBuilder
    func appPane(_ world: World) -> some View {
        Section {
            Toggle("Open when I turn on my Mac", isOn: Binding(get: { world.openAtLogin }, set: { world.openAtLogin = $0; m.refresh() }))
            if world.updater.enabled { updatesRow(world) }
        }
        Section {
            HStack {
                Button((world.hidden ? "Show pet" : "Hide pet") + (world.pets.count > 1 ? "s" : "")) { world.toggleHidden(); m.refresh() }
                Spacer()
                Button("Quit Pocket Pet") { world.quit() }
            }
        } footer: {
            caption("⌃⌥P brings your pets back, or opens the menu.")
        }
    }

    /// How the menu looks, and which seasons and holidays are on: every one that has a look or a food, the next one first.
    @ViewBuilder
    func looksPane(_ world: World) -> some View {
        let now = Date()
        let looks = Season.allCases.filter { Season.menuLooks.contains($0) || $0.hasFood }.compactMap { s in s.dates(from: now).map { (season: s, days: $0) } }
            .sorted { $0.days.first < $1.days.first }
        Section("Menu") {
            Toggle(isOn: Binding(get: { world.colorIcons }, set: { world.colorIcons = $0; save(world) })) {
                Text("Colourful icons")
                Text("Foods, toys and buttons in colour instead of gray")
            }
        }
        Section("Seasons and holidays") {
            Toggle(isOn: Binding(get: { world.seasonalLooks }, set: { world.seasonalLooks = $0; save(world) })) {
                Text("Seasonal looks")
                Text("The menu dresses up and holiday food shows up on the right days")
            }
            if world.seasonalLooks {
                Toggle(isOn: Binding(get: { world.holidayOutfits }, set: { world.holidayOutfits = $0; save(world) })) {
                    Text("Holiday outfits")
                    Text("Your pets wear holiday things, then go back to what you picked")
                }
                fold("Choose which ones", "\(looks.filter { !Season.off.contains($0.season) }.count) of \(looks.count) are on") {
                    ForEach(looks, id: \.season) { l in
                        Toggle(isOn: Binding(get: { !Season.off.contains(l.season) }, set: { world.setSeason(l.season, $0); m.refresh() })) {
                            Text(l.season.title)
                            Text("\(l.days.first.formatted(.dateTime.month().day())) to \(l.days.last.formatted(.dateTime.month().day()))")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    func updatesRow(_ world: World) -> some View {
        let u = world.updater
        row("Version \(Updater.current)") {
            if let r = u.available {
                Button(u.busy ? "Updating…" : "Update to \(r.version)") { u.install(); m.refresh() }
                    .buttonStyle(Pill(strong: true)).disabled(u.busy)
            } else {
                Button("Check for updates") { u.check { m.refresh() }; m.refresh() }.buttonStyle(Pill())
            }
        }
        if !u.status.isEmpty { hint(u.status) }
    }

    /// One connection: an icon, its name, where it stands, and one control.
    func connection<C: View>(_ symbol: String, _ title: String, _ status: String, @ViewBuilder _ control: () -> C) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol).font(.system(size: 13)).frame(width: 18).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12, weight: .semibold))
                Text(status).font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 6)
            control()
        }
    }

    func hint(_ s: String) -> some View {
        Text(s).font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    func toggle(_ b: Binding<Bool>) -> some View {
        Toggle("", isOn: b).toggleStyle(.switch).controlSize(.small)        // the system's own accent color
    }

    @ViewBuilder
    func calendar(_ world: World) -> some View {
        let mac = world.macCal, g = world.google, ics = world.ics
        let hasMac = mac.authorized && !mac.accounts.isEmpty
        let allIn = g.signedIn && ics.connected && hasMac
        VStack(alignment: .leading, spacing: 6) {
            connection("calendar", "Your events", calendarStatus(world)) {
                if !allIn {
                    let label = m.calWay != 0 ? "Close" : world.calendarConnected ? "Add" : "Set up"
                    Button(label) { m.calWay = m.calWay != 0 ? 0 : !ics.connected ? 1 : !hasMac ? 2 : 3 }
                        .buttonStyle(Pill(strong: m.calWay == 0 && !world.calendarConnected))
                }
            }
            // every connected source, shown together and removable one by one
            if ics.connected { source("link", "Private calendar link") { Button("Remove") { ics.disconnect(); m.refresh() }.buttonStyle(Pill()) } }
            if g.signedIn { source("person.crop.circle", g.email.isEmpty ? "Google" : g.email) { Button("Sign out") { g.signOut(); m.refresh() }.buttonStyle(Pill()) } }
            if hasMac {
                source("desktopcomputer", "This Mac: " + mac.accounts.joined(separator: ", ")) {
                    toggle(Binding(get: { world.useMacCalendar }, set: { world.useMacCalendar = $0; world.save(); m.refresh() }))
                }
            }
            if m.calWay != 0 && !allIn {
                // the ways not used yet, easiest first
                HStack(spacing: 6) {
                    if !ics.connected { way("Paste a link", 1) }
                    if !hasMac { way("This Mac", 2) }
                    if !g.signedIn { way("Google sign-in", 3) }
                }
                switch m.calWay {
                case 1: linkSteps(world)
                case 2: macSteps(world)
                case 3: advancedGoogle(world)
                default: EmptyView()
                }
            }
            if !g.status.isEmpty { Text(g.status).font(.system(size: 10.5)).foregroundStyle(.secondary) }
        }
    }

    func way(_ title: String, _ n: Int) -> some View {
        Button(title) { m.calWay = m.calWay == n ? 0 : n }.buttonStyle(Pill(strong: m.calWay == n))
    }

    func calendarStatus(_ world: World) -> String {
        let n = [world.ics.connected, world.google.signedIn, world.macCalendarOn].filter { $0 }.count
        return n == 0 ? "Google, Outlook, iCloud or Mac" : n == 1 ? "1 calendar source" : "\(n) sources, shown together"
    }

    func status(_ s: String) -> some View { Text(s).foregroundStyle(.secondary).font(.system(size: 10.5)) }

    /// One connected source (a calendar, a kind of music player), indented under its row.
    func source<C: View>(_ icon: String, _ title: String, @ViewBuilder _ trailing: () -> C) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 10)).foregroundStyle(.secondary).frame(width: 14)
            Text(title).font(.system(size: 11)).lineLimit(1).truncationMode(.middle)
            Spacer(minLength: 6)
            trailing()
        }
        .padding(.leading, 22)
    }

    /// No sign-in: any calendar's private iCal link (Google, Outlook, iCloud...).
    func linkSteps(_ world: World) -> some View {
        let ics = world.ics
        return VStack(alignment: .leading, spacing: 5) {
            Text("No sign-in needed: paste your calendar's private iCal link. Google: Settings › your calendar › Secret address in iCal format. Outlook: Settings › Shared calendars › Publish › ICS. iCloud: Calendar app › Share Calendar › Public Calendar.")
            HStack(spacing: 6) {
                Menu("Where?") {
                    Button("Google Calendar settings") { NSWorkspace.shared.open(URL(string: "https://calendar.google.com/calendar/r/settings")!) }
                    Button("Outlook calendar settings") { NSWorkspace.shared.open(URL(string: "https://outlook.live.com/calendar/0/options/calendar/SharedCalendars")!) }
                }
                .menuStyle(.borderlessButton).fixedSize()
                TextField("Paste the link", text: $m.link).textFieldStyle(.roundedBorder).foregroundStyle(.primary)
                Button(m.link.isEmpty ? "Paste" : "Connect") {
                    let link = m.link.isEmpty ? (NSPasteboard.general.string(forType: .string) ?? "") : m.link
                    ics.setLink(link) { ok in
                        if ok { m.link = ""; m.calWay = 0; world.showAgenda() }
                        m.refresh()
                    }
                    m.refresh()
                }
                .buttonStyle(Pill(strong: true))
            }
            if !ics.status.isEmpty { Text(ics.status) }
        }
        .font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    /// Through macOS: every calendar the Mac already has, read with EventKit.
    func macSteps(_ world: World) -> some View {
        let mac = world.macCal
        return VStack(alignment: .leading, spacing: 5) {
            Text("Uses the calendars already on this Mac: iCloud, Outlook, Google and any account in System Settings › Internet Accounts.")
            Button(mac.authorized ? "Add an account" : "Allow") {
                if mac.authorized { MacCalendar.openInternetAccounts() }
                else { mac.connect { ok in if ok && mac.accounts.isEmpty { MacCalendar.openInternetAccounts() } else if ok { m.calWay = 0 }; m.refresh() } }
            }
            .buttonStyle(Pill(strong: true))
        }
        .font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    /// Sign in with Google: Pocket Pet's own sign-in when this build has one, or a Google Cloud client of your own.
    @ViewBuilder
    func advancedGoogle(_ world: World) -> some View {
        let g = world.google
        if g.hasBuiltIn && !g.hasOwnClient && !m.ownGoogle {
            VStack(alignment: .leading, spacing: 5) {
                Text("Sign in with your Google account. Your pet only reads your calendars, and nothing leaves this Mac.")
                HStack(spacing: 6) {
                    Button("Sign in with Google") { g.signIn { ok in if ok { m.calWay = 0 }; m.refresh() }; m.refresh() }
                        .buttonStyle(Pill(strong: true))
                    Button("Use my own Google Cloud app") { m.ownGoogle = true }.buttonStyle(Pill())
                }
            }
            .font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        } else {
            ownGoogle(world)
        }
    }

    func ownGoogle(_ world: World) -> some View {
        let g = world.google
        return VStack(alignment: .leading, spacing: 4) {
            Text("Your own Google Cloud app. Takes a few minutes.")
            Text("1. In Google Cloud, create a project and enable the Calendar API")
            Text("2. OAuth consent screen → External → add yourself as a test user")
            Text("3. Credentials → OAuth client ID → Desktop app → download the JSON")
            HStack {
                Button("Open Google Cloud") { NSWorkspace.shared.open(URL(string: "https://console.cloud.google.com/apis/credentials")!) }
                    .buttonStyle(Pill())
                Button(g.hasOwnClient ? "Change file…" : "Choose file…") {
                    let panel = NSOpenPanel()
                    panel.allowedContentTypes = [.json]
                    panel.message = "Choose the client JSON you downloaded from Google Cloud"
                    if panel.runModal() == .OK, let url = panel.url { _ = g.importClientFile(url); m.refresh() }
                }
                .buttonStyle(Pill())
                if g.hasOwnClient { Button("Sign in") { g.signIn { ok in if ok { m.calWay = 0 }; m.refresh() }; m.refresh() }.buttonStyle(Pill(strong: true)) }
            }
            .padding(.top, 2)
        }
        .font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    func row<C: View>(_ label: String, @ViewBuilder _ c: () -> C) -> some View {
        HStack {
            Text(label)
            Spacer()
            c().labelsHidden()
        }
    }

    // MARK: Footer

    func footer(_ world: World) -> some View {
        HStack(spacing: 10) {
            if let next = world.calendarEvents.first(where: { $0.end > Date() && !$0.allDay }) {
                Label("\(next.start.formatted(date: .omitted, time: .shortened))  \(next.title)", systemImage: "calendar").lineLimit(1)
            }
            Spacer()
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.secondary)
    }
}

/// Album art, kept in memory once loaded (and fetched ahead of time) so it's there instantly; it fades in otherwise.
final class ArtCache {
    private static let cache = NSCache<NSString, NSImage>()
    /// Covers also stay on disk, so a song you've heard before shows its cover straight away, even after a restart
    /// (a cover's address never changes, so a saved copy is always right).
    private static let session: URLSession = {
        let c = URLSessionConfiguration.default
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("Pocket Pet Covers")
        c.urlCache = URLCache(memoryCapacity: 4 << 20, diskCapacity: 60 << 20, directory: dir)
        c.requestCachePolicy = .returnCacheDataElseLoad
        c.timeoutIntervalForRequest = 10
        return URLSession(configuration: c)
    }()
    static func cached(_ url: String) -> NSImage? { cache.object(forKey: url as NSString) }

    static func load(_ url: String, _ done: @escaping (NSImage?) -> Void) {
        if let img = cached(url) { done(img); return }
        guard let u = URL(string: url) else { done(nil); return }
        session.dataTask(with: u) { data, _, _ in
            let img = data.flatMap(NSImage.init(data:))
            if let img { cache.setObject(img, forKey: url as NSString) }
            DispatchQueue.main.async { done(img) }
        }.resume()
    }

    /// A picture under a made-up address (the README's sample cover).
    static func put(_ url: String, _ img: NSImage) { cache.setObject(img, forKey: url as NSString) }

    static func prefetch(_ urls: [String?]) { for u in urls.compactMap({ $0 }) where cached(u) == nil { load(u) { _ in } } }
}

struct Art: View {
    let url: String?
    let size: CGFloat
    var key: String? = nil                        // the song: a new one restarts the wait for its cover
    var record = false, turning = false          // pressed into a record (Record.swift), going round
    @State private var shown: (url: String, image: NSImage)?     // the cover on screen
    @State private var target: String?           // the cover that should be on screen
    @State private var holding = false           // a new song's cover is on its way: the last one stays a moment
    @State private var retried: String?          // a cover that failed to download gets one more go
    @State private var failed: String?           // and after that, the plain note
    @State private var waitOver = false          // no address for a cover yet: wait a little, then settle on the note
    @State private var waitToken = 0

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: record ? size / 2 : size * 0.18, style: .continuous)
        let current = shown.flatMap { $0.url == url ? $0 : nil }
        // the last cover stays while the new one is on its way, and for the one frame before the change is handled
        let onScreen = current ?? (holding || target != url ? shown : nil)
        let loading = onScreen == nil && (url.map { $0 != failed } ?? !waitOver)
        ZStack {
            shape.fill(record ? Color(red: 0.106, green: 0.094, blue: 0.133) : Color.primary.opacity(0.08))
            if loading {
                // still on its way: the note breathes and a soft shine sweeps across, like other players do
                TimelineView(.animation) { t in
                    let s = t.date.timeIntervalSinceReferenceDate
                    let sweep = s.truncatingRemainder(dividingBy: 1.4) / 1.4
                    ZStack {
                        Image(systemName: "music.note").foregroundStyle(note)
                            .opacity(0.45 + 0.35 * (0.5 + 0.5 * sin(s * 3)))
                            .scaleEffect(0.94 + 0.06 * (0.5 + 0.5 * sin(s * 3)))
                        LinearGradient(colors: [.white.opacity(0), .white.opacity(0.16), .white.opacity(0)],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: size * 0.6, height: size * 1.8)
                            .rotationEffect(.degrees(20))
                            .offset(x: (sweep * 2 - 1) * size * 1.1)
                    }
                }
                .transition(.opacity)
            } else if onScreen == nil {
                Image(systemName: "music.note").foregroundStyle(note).transition(.opacity)
            }
            // each cover is its own view, so a new one fades in over the last as that fades out
            if let s = onScreen {
                picture(s.image)
                    .frame(width: size, height: size)
                    .id(s.url)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 1.08)), removal: .opacity))
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .onAppear {
            target = url
            if let url, let img = ArtCache.cached(url) { shown = (url, img) } else { load(url) }
            startWait()
        }
        .onChange(of: url) { new in change(to: new) }   // the new address: this closure still sees the old `url`
        .onChange(of: key) { _ in startWait() }
    }

    /// The note's color: the record is dark in light mode too.
    private var note: AnyShapeStyle { record ? AnyShapeStyle(Color.white.opacity(0.6)) : AnyShapeStyle(.secondary) }

    @ViewBuilder private func picture(_ image: NSImage) -> some View {
        if !record { Image(nsImage: image).resizable().aspectRatio(contentMode: .fill) }
        else if plainGlass { Image(nsImage: Disc.pressed(image, size)) }     // pictures for the README: only plain images are drawn offscreen
        else { Disc(cover: image, size: size, turning: turning) }
    }

    private func change(to new: String?) {
        // all in one go, so there's never a frame with neither cover
        if let new, let img = ArtCache.cached(new) {
            withAnimation(.easeOut(duration: 0.35)) { target = new; shown = (new, img); holding = false }
            return
        }
        // not here yet: keep the last cover a moment (most covers arrive within it), then the loading shine
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { target = new; holding = shown != nil }
        if holding {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if target == new && shown?.url != new { withAnimation(.easeOut(duration: 0.3)) { holding = false } }
            }
        }
        load(new)
    }

    private func startWait() {
        waitOver = false
        waitToken += 1
        let token = waitToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { if waitToken == token { waitOver = true } }
    }

    /// Downloads a cover and shows it, as long as it's still the one this view wants.
    private func load(_ url: String?) {
        guard let url else { return }
        ArtCache.load(url) { img in
            guard let img else {
                if retried != url { retried = url; DispatchQueue.main.asyncAfter(deadline: .now() + 2) { load(url) } }
                else if target == url { withAnimation(.easeOut(duration: 0.3)) { failed = url; holding = false } }
                return
            }
            guard target == url, shown?.url != url else { return }
            withAnimation(.easeOut(duration: 0.35)) { shown = (url, img); holding = false }
        }
    }
}
