// How focusing looks: the menu's Focus tab, the small timer on screen, the tasks window and the stats in More settings.
// It's meant for while you work, so it stays calm: one flat color, and buttons that only come out under the cursor.

import SwiftUI
import Charts

/// The colors of today's look for the timer and the tasks window: its sky as one calm color, no gradient.
struct FocusTheme {
    let paper, ink, accent, onAccent, faint: Color
    let art: ((_ width: Int) -> PixelArt)?
    let artName: String
    let dark: Bool
    /// Round letters go with the seasons; without one it has the menu's.
    static var face: Font.Design { Look.today == nil ? .default : .rounded }

    init(dark: Bool) {
        self.dark = dark
        let season = Look.season
        if let look = Look.today {
            let sky = look.sky(dark)
            // Valentine's day sky is nearly white in the middle, which looks gray next to the lace
            paper = season == .valentines && !dark ? Self.calm(0xffd3e1) : Self.calm(sky[sky.count / 2].0)
            ink = look.ink; accent = season == .valentines ? Look.pair(0xc22a62, 0xff8fb4) : look.accent; onAccent = look.onAccent; faint = look.empty
        } else {
            paper = dark ? Self.calm(0x2a2a2e) : Self.calm(0xf6f6f8)
            ink = .primary; accent = .accentColor; onAccent = .white; faint = Color.primary.opacity(0.12)
        }
        // only what lies along the whole top, like snow; looks without such art stay plain
        switch season {
        case .winter: art = { .drape($0, corner: 8, pile: 3, .of(dark), seed: 23) }
        case .lunarNewYear: art = { .plumBranch($0) }
        case .valentines: art = { .heartLace($0, dark) }
        case .halloween: art = { .cobweb($0, dark) }
        default: art = nil
        }
        artName = "focus-\(season?.rawValue ?? "")"
    }

    private static func calm(_ c: UInt32) -> Color {
        let r = Double(c >> 16 & 255), g = Double(c >> 8 & 255), b = Double(c & 255), gray = 0.3 * r + 0.59 * g + 0.11 * b
        func soft(_ v: Double) -> Double { (v + (gray - v) * 0.15) / 255 }
        return Color(.sRGB, red: soft(r), green: soft(g), blue: soft(b))
    }

    /// A category's color. No category: quiet.
    func color(_ c: StudyCategory?) -> Color {
        guard let c else { return ink.opacity(0.45) }
        return Self.colors[abs(c.color % Self.colors.count)]
    }
    static let colors = FocusGlance.categories.map { Look.pair($0.0, $0.1) }
    static let colorNames = ["Green", "Pink", "Blue", "Yellow", "Purple", "Orange", "Red", "Lime", "Teal", "Brown"]
    static let colorRow = [6, 5, 3, 7, 0, 8, 2, 4, 1, 9]        // as a rainbow
    static let emoji = "📚 📖 ✏️ 📐 🔢 🧪 🌱 🌍 💬 🎨 🎵 💻 ⚽ 🏠 💼 ❤️".split(separator: " ").map(String.init)

    /// The same colors as plain numbers, for the widget.
    var colors: FocusGlance.Colors {
        .init(paper: Self.rgba(paper, dark), ink: Self.rgba(ink, dark), accent: Self.rgba(accent, dark), faint: Self.rgba(faint, dark))
    }
    static func rgba(_ c: Color, _ dark: Bool) -> UInt32 {
        var n: UInt32 = 0
        NSAppearance(named: dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
            guard let c = NSColor(c).usingColorSpace(.sRGB) else { return }
            for v in [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent] { n = n << 8 | UInt32((min(max(v, 0), 1) * 255).rounded()) }
        }
        return n
    }
}

/// The paper behind the timer and the tasks, with the season along the top.
private struct FocusPaper: ViewModifier {
    let theme: FocusTheme
    /// The tasks' paper: nothing comes through it, as the whole window is what fades. The timer's has glass under it.
    var solid = false
    let width: CGFloat
    var corner: CGFloat = 16
    /// On its way between two sizes: that wide at the other end, and how far along it is. Each has its own art on top.
    var other: (width: CGFloat, part: CGFloat)?
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        content
            .foregroundStyle(theme.ink, theme.ink.opacity(0.6))
            .tint(theme.accent)
            .background(shape.fill(theme.paper).opacity(solid ? 1 : 0.97))
            .background { if !plainGlass && !solid { PopoverMaterial(cornerRadius: corner) } }
            .overlay(alignment: .topLeading) { arts(risen: false).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).clipShape(shape) }
            .overlay(shape.strokeBorder(theme.ink.opacity(0.1), lineWidth: 0.75))
            .overlay(alignment: .topLeading) { arts(risen: true) }
            .background { if !plainGlass { shadow(shape) } }
    }
    /// Only around the paper: it's see-through, so a shadow of everything on it would show as a smudge behind each word.
    private func shadow(_ shape: RoundedRectangle) -> some View {
        shape.fill(.black).shadow(color: .black.opacity(0.2), radius: 9, y: 4)
            .mask { Rectangle().padding(-FocusPanel.margin).overlay(shape.blendMode(.destinationOut)).compositingGroup() }
            .allowsHitTesting(false)
    }
    private func arts(risen: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            if let p = picture(width), (p.rise > 0) == risen { art(p.image).offset(y: -2 * CGFloat(p.rise)).opacity(1 - (other?.part ?? 0)) }
            if let other, let p = picture(other.width), (p.rise > 0) == risen { art(p.image).offset(y: -2 * CGFloat(p.rise)).opacity(other.part) }
        }
        
    }
    private func picture(_ width: CGFloat) -> (image: NSImage, rise: Int)? {
        guard let art = theme.art, let look = Look.today else { return nil }
        let w = Int(width / 2)
        return look.picture("\(theme.artName)-\(w)", theme.dark) { art(w) }
    }
    private func art(_ i: NSImage) -> some View {
        Image(nsImage: i).interpolation(.none).fixedSize().allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The whole tasks window and its strip on top of each other, and a size between the two.
private struct Fold: Layout {
    var part: CGFloat
    var animatableData: CGFloat { get { part } set { part = newValue } }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let a = subviews[0].sizeThatFits(.unspecified), b = subviews[1].sizeThatFits(.unspecified)
        return CGSize(width: a.width + (b.width - a.width) * part, height: a.height + (b.height - a.height) * part)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for s in subviews { s.place(at: bounds.origin, proposal: .unspecified) }
    }
}
/// One is gone before the other comes, so their words don't run into each other.
private struct Turning: ViewModifier, Animatable {
    var part: CGFloat
    let strip: Bool
    var animatableData: CGFloat { get { part } set { part = newValue } }
    func body(content: Content) -> some View { content.opacity(min(1, max(0, strip ? (part - 0.45) / 0.4 : 1 - part / 0.75))) }
}
private struct Edge: Shape {
    var corner: CGFloat, out: CGFloat
    var animatableData: CGFloat { get { corner } set { corner = newValue } }
    func path(in r: CGRect) -> Path { Path(roundedRect: r.insetBy(dx: -out, dy: -out), cornerRadius: corner, style: .continuous) }
}

/// The time, redrawn once a second and only while it runs.
struct FocusTime: View {
    let clock: StudyClock
    @Environment(\.tucked) private var tucked
    var body: some View {
        if clock.running && !tucked {
            TimelineView(.periodic(from: clock.beat, by: 1)) { c in Text(clock.text(max(c.date, Date()))) }
        } else {
            Text(clock.text(Date()))
        }
    }
}

/// Down the moment it's pressed, and a small spring back. What it does never waits for that.
private struct FocusPress: ButtonStyle {
    var wide = false, round = false
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration c: Configuration) -> some View {
        c.label
            .background { if round { Circle().fill(.primary.opacity(c.isPressed ? 0.1 : 0)).frame(width: 22, height: 22) } }
            .scaleEffect(c.isPressed && !still ? wide ? 0.97 : 0.92 : 1).opacity(c.isPressed ? 0.75 : 1)
            .animation(c.isPressed ? nil : .spring(response: 0.22, dampingFraction: 0.65), value: c.isPressed)
    }
}

private struct FocusIcon: View {
    let symbol: String, help: String
    var size: CGFloat = 11
    var fill: Color? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size, weight: .semibold)).frame(width: 22, height: 22)
                .background(Circle().fill(fill ?? .clear)).contentShape(Rectangle())
        }
        .buttonStyle(FocusPress(round: true)).help(help).accessibilityLabel(help)
    }
}

/// The arrow or the cross of the tasks window: always there, a bit dimmed until you point at the window. It's a click even
/// when the hand moves, so a bit of room around the picture counts too.
private struct FocusCorner: View {
    @ObservedObject var hub: FocusHub
    let symbol: String
    var turn: Double = 0
    var place = "arrow"
    let help: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).rotationEffect(.degrees(turn)).opacity(hub.pointed ? 1 : 0.5).frame(width: 24, height: 32).contentShape(Rectangle().inset(by: -3))
        }
        .buttonStyle(FocusPress(round: true)).help(help).accessibilityLabel(help)        // dimmed on the inside: a dimmed button misses clicks
        .background(GeometryReader { g in
            Color.clear.onAppear { hub.buttonAreas[place] = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.buttonAreas[place] = $0 }
                .onDisappear { hub.buttonAreas[place] = nil }
        })
    }
}

// MARK: - The small timer

struct FocusPillView: View {
    @ObservedObject var hub: FocusHub
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark), clock = hub.clock, width: CGFloat = hub.wide ? 166 : 146
        HStack(spacing: 7) {
            Image(nsImage: hub.badge.image).interpolation(.none)
            FocusTime(clock: clock).font(.system(size: 14, weight: .semibold, design: FocusTheme.face).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            FocusIcon(symbol: clock.running ? "pause.fill" : "play.fill", help: clock.running ? "Pause" : clock.waiting ? "Start the next round" : "Carry on") { hub.playPause() }
                .padding(.trailing, -5)
            FocusIcon(symbol: "stop.fill", help: "Stop: puts the timer and the tasks away") { hub.stop() }
        }
        .padding(.leading, 11).padding(.trailing, 6)
        .frame(width: width, height: 38)
        .padding(.top, theme.art == nil ? 0 : 4)
        .modifier(FocusPaper(theme: theme, width: width, corner: 13))
        .contentShape(Rectangle())
        .contextMenu {
            Button(clock.resting ? "Skip the break" : clock.kind == .flow ? "Take a break" : "Skip to the break") { hub.skip() }
            Button(hub.tasksOpen ? "Hide tasks" : "Show tasks") { hub.openTasks(!hub.tasksOpen) }
            Divider()
            Button("Stop") { hub.stop() }
        }
        .help(hub.book.tasks.first { $0.id == hub.book.current }?.text ?? "Right-click for more")
    }
}

// MARK: - The tasks window

/// The tasks, in a window of their own. It folds up to a strip, and both are always there, one of them unseen: so the
/// click only has to start the motion, however long the list is.
struct FocusTasksView: View {
    static let width: CGFloat = 286, strip: CGFloat = 260       // so the arrow is in the same place on both
    let hub: FocusHub
    @ObservedObject private var folding: FocusHub.Folding
    @State private var part: CGFloat                // how folded it is: 0 the whole window, 1 the strip
    @State private var moving = false
    @State private var turns = 0
    @State private var aside = CGSize.zero          // near the edge of the screen the strip isn't where the window's corner is
    @State private var shown: Double = 1
    @State private var worn: Season?                // another season, another look
    @State private var sizes = Sizes()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var still
    private final class Sizes { var sheet = CGSize.zero }
    init(hub: FocusHub) {
        self.hub = hub; folding = hub.folding
        _part = State(initialValue: hub.folded ? 1 : 0); _worn = State(initialValue: hub.worn)
    }

    var body: some View {
        let _ = worn, on = folding.on
        let theme = FocusTheme(dark: scheme == .dark), flat = theme.art == nil
        Fold(part: part) {
            FocusSheet(hub: hub).equatable().environment(\.tucked, on).modifier(Turning(part: part, strip: false)).allowsHitTesting(!on).accessibilityHidden(on)
                .background(GeometryReader { g in Color.clear.onAppear { sizes.sheet = g.size }.onChange(of: g.size) { sizes.sheet = $0 } })
            FocusStrip(hub: hub).environment(\.tucked, !on).modifier(Turning(part: part, strip: true)).allowsHitTesting(on).accessibilityHidden(!on)
        }
        .clipShape(Edge(corner: 16 - 3 * part, out: moving || on ? 0 : 40))         // a task you hold may stick out
        .overlay(alignment: .topLeading) {
            FocusCorner(hub: hub, symbol: "chevron.up", turn: 180 * part, help: on ? "Unfold" : "Fold (or double-click up here)") { hub.fold(!hub.folded) }
                .offset(x: Self.width - 55, y: flat ? 9 - 8 * part : 21 - 15 * part)
        }
        .modifier(FocusPaper(theme: theme, solid: true, width: Self.width, corner: 16 - 3 * part, other: (Self.strip, part)))
        .offset(aside).opacity(shown)
        .font(.system(size: 13, weight: .medium, design: FocusTheme.face))
        .onChange(of: on) { turn($0, CGSize(width: Self.strip, height: flat ? 34 : 39)) }
        .onReceive(hub.$worn) { worn = $0 }
    }

    /// The paper closes up to the strip from its top left corner, or opens again, from wherever it is. The window itself
    /// is big enough for both while that goes on, and gets its size when it's over.
    private func turn(_ on: Bool, _ strip: CGSize) {
        turns += 1
        let n = turns
        if still {
            // with Reduce Motion it only fades
            part = on ? 1 : 0; shown = 0
            return DispatchQueue.main.async { withAnimation(.easeOut(duration: 0.15)) { shown = 1 } }
        }
        moving = true
        let at = hub.tasks.spread(open: on ? nil : sizes.sheet, strip: strip)
        func glide() { withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { part = on ? 1 : 0; aside = on ? at.strip : at.open } }
        if at.open == at.strip || at.again { glide() } else { aside = on ? at.open : at.strip; DispatchQueue.main.async { glide() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            guard n == turns else { return }
            moving = false; aside = .zero
            hub.tasks.settle(folded: on)
        }
    }
}

private struct Tucked: EnvironmentKey { static let defaultValue = false }
private extension EnvironmentValues {
    /// Unseen for now, so no clock has to run in it.
    var tucked: Bool { get { self[Tucked.self] } set { self[Tucked.self] = newValue } }
}

/// Folded: the task you're on and the time, or how far today's list is.
private struct FocusStrip: View {
    @ObservedObject var hub: FocusHub
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark)
        let now = hub.book.tasks.first { $0.id == hub.book.current }, w = FocusTasksView.strip
        return HStack(spacing: 8) {
            Circle().fill(theme.color(hub.category(now?.category ?? hub.category))).frame(width: 8, height: 8)
            Text(now?.text ?? hub.title).fontWeight(.bold).lineLimit(1)
            Spacer(minLength: 4)
            if hub.clock.active { FocusTime(clock: hub.clock).monospacedDigit().foregroundStyle(theme.accent) }
            else { Text(hub.count).foregroundStyle(.secondary) }
        }
        .padding(.leading, 13).padding(.trailing, 37)
        .frame(width: w, height: 34).padding(.top, theme.art == nil ? 0 : 5)
        .contentShape(Rectangle())
        .contextMenu { Toggle("See-through", isOn: $hub.seeThrough) }
    }
}

private struct FocusSheet: View, Equatable {
    static func == (a: Self, b: Self) -> Bool { a.hub === b.hub }          // it has its own ways to hear of anything else
    @ObservedObject var hub: FocusHub
    @Environment(\.colorScheme) private var scheme
    @State private var new = ""
    @State private var card: Card?                  // the category you're changing, or a new one
    @State private var named: UUID?                 // the dot that shows its name
    @State private var target: UUID?                // the category that gets what you're dragging
    @State private var editing: UUID?               // a task or a step
    @State private var draft = ""
    @State private var line: Line?                  // the empty line under one, for the next
    @State private var moved = false                // the field that opens is the one you were in, somewhere else
    @State private var atStart = false              // and its cursor was at the start
    @State private var turn = 0                     // goes up with every field that opens in the list
    @State private var fresh = false                // something was just added at the bottom
    @State private var under: UUID?                 // the task that gets what's typed at the bottom as subtasks
    @State private var back: (line: Line, ids: [UUID])?     // where the empty line was before a paste
    @State private var note: String?                // what a paste left out
    @State private var drag: StudyDrag?             // a task or a subtask on its way to another place in the list
    @State private var dragBy: CGFloat = 0
    @State private var landing: Set<UUID> = []      // let go, gliding the last bit into its place
    @State private var places = Places()
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @FocusState private var typing: Field?
    /// A category on its way to being saved; `goal` counts tasks if that's what its goal was, or hours a week.
    private struct Card: Equatable {
        let key = UUID(), id: UUID?
        var name = "", color: Int, emoji: String?, goal: Int?, counts = false, asking = false, picking = false
        var was: [Card] = []
    }
    /// Fields in the list go by their turn: one that's gone because the next one opened isn't one you clicked away from.
    private enum Field: Hashable { case task, category, line(Int), edit(Int) }
    /// Under a task or a subtask, for one more like it; or right under a task (`after` is the same) for its first subtask.
    private struct Line: Equatable { let parent: UUID?, after: UUID }
    /// Where each task and subtask is in the list, and the one that was picked up; where the list, the dots and the open
    /// category are in the window. Not something to redraw for.
    private final class Places { var list = CGPoint.zero, dots = CGRect.null, card = CGRect.null; var at: [UUID: CGRect] = [:], picked: (id: UUID, y: CGFloat)?, lead: CGFloat = 0
        var pressed: (card: UUID, at: CGPoint)?         // where the mouse went down while a category was open
    }
    private struct PlaceKey: PreferenceKey {
        static let defaultValue: [UUID: CGRect] = [:]
        static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) { value.merge(nextValue()) { $1 } }
    }
    private let width = FocusTasksView.width
    private var book: StudyBook { hub.book }
    /// See-through at rest; not while you point at it, type or drag.
    private var solid: Bool { !hub.seeThrough || opaque || hub.pointed && !hub.peeking || typing != nil || drag != nil || card != nil }
    private var seeName: String { hub.seeThrough ? "Make solid" : "Make see-through" }
    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark)
        sheet(theme)
        .onAppear { hub.tasks.fade(!solid, slowly: false) }
        .onChange(of: solid) { hub.tasks.fade(!$0) }
        .onChange(of: hub.left) { _ in done() }
        .onChange(of: typing) { [typing] now in
            // clicking elsewhere keeps what you typed
            if now != typing && (typing == .edit(turn) || typing == .line(turn)) { keep() }
        }
        .onReceive(hub.keys) { key($0) }
    }

    /// Typing is over: a new name is kept, an empty field goes away.
    private func done() {
        keep()
        if typing != nil { typing = nil }
        saveCard()
        if new.isEmpty && under != nil { under = nil }
    }
    /// The cursor into a field that has just appeared; the window needs the keyboard for that first.
    private func type(in f: Field) {
        hub.typeInTasks()
        let more = !draft.isEmpty && f == .line(turn) || moved
        let start = atStart
        moved = false; atStart = false
        DispatchQueue.main.async { typing = f; if more { DispatchQueue.main.async { hub.tasks.caret(atStart: start) } } }
    }

    private func sheet(_ theme: FocusTheme) -> some View {
        let list = book.list(hub.category, Date())
        return VStack(alignment: .leading, spacing: 0) {
            header(theme)
            dots(theme)
            VStack(alignment: .leading, spacing: 0) {
                if let c = card { cardView(c, theme) }
                if list.count > 9 {
                    ScrollViewReader { s in
                        ScrollView { VStack(spacing: 0) { rows(list, theme); Color.clear.frame(height: 0).id("end") } }.frame(height: 330).scrollIndicators(.never)
                            .onChange(of: turn) { t in DispatchQueue.main.async { s.scrollTo(t) } }
                            // what you add at the bottom comes into view
                            .onAppear { if fresh { show(s) } }
                            .onChange(of: fresh) { if $0 { show(s) } }
                    }
                } else { rows(list, theme).zIndex(held.isEmpty ? 0 : 1) }
                newField(list, theme)
                if let note {
                    Text(note).font(.system(size: 11.5, weight: .medium, design: FocusTheme.face)).foregroundStyle(.secondary).padding(.leading, 40).padding(.bottom, 4)
                        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 8) { self.note = nil } }
                }
            }
            .zIndex(held.isEmpty ? 0 : 1)           // over what's below the list too
            .background(GeometryReader { g in
                Color.clear.onAppear { hub.listArea = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.listArea = $0 }
            })
            foot(theme)
        }
        .padding(.top, theme.art == nil ? 8 : 20).padding(.bottom, 13)
        .frame(width: width)
        .overlay(alignment: .topLeading) { nameTag(theme) }
        .contentShape(Rectangle())
        .onTapGesture { done() }
    }

    /// Once the new ones have their places.
    private func show(_ s: ScrollViewProxy) {
        DispatchQueue.main.async { s.scrollTo("end", anchor: .bottom); fresh = false }
    }
    /// The task that gets a subtask from the bottom: the last one that isn't done.
    private func host(_ list: [StudyTask]) -> StudyTask? { list.last { !$0.done } }
    private func newField(_ list: [StudyTask], _ theme: FocusTheme) -> some View {
        let parent = list.first { $0.id == under && !$0.done }, on = typing == .task
        let hint = parent.map { "Subtask of " + ($0.text.count > 22 ? $0.text.prefix(21).trimmingCharacters(in: .whitespaces) + "…" : $0.text) }
            ?? (on && host(list) != nil ? "New task, or Tab for a subtask" : "New task")
        return HStack(spacing: 9) {
            Image(systemName: "plus").font(.system(size: parent == nil ? 12 : 10, weight: .medium)).frame(width: parent == nil ? 17 : 15).opacity(0.45)
            TextField(hint, text: $new).textFieldStyle(.plain).focused($typing, equals: .task)
                .onSubmit {
                    let t = new, to = parent?.id
                    new = ""
                    if t.trimmingCharacters(in: .whitespaces).isEmpty { under = nil }
                    else { hub.change { b, _ in b.add(t, category: typed, at: to.map { .step(of: $0, at: .max) } ?? .task(before: nil)) }; if to == nil { fresh = true } }
                    typing = .task
                }
            if hub.category == nil && !book.categories.isEmpty { newTaskDot(theme).opacity(parent == nil ? 1 : 0).allowsHitTesting(parent == nil) }
        }
        .frame(minHeight: 30).padding(.leading, parent == nil ? 14 : 38).padding(.trailing, 14)
    }
    /// The category a task you type goes in.
    private var typed: UUID? { hub.category ?? hub.newIn }

    private func key(_ k: FocusKey) {
        switch k {
        case .over: done()
        case .twice: break
        case .down(let at): places.pressed = card.map { ($0.key, at) }
        case .up:
            // a click anywhere else is the end of that, whatever it did
            if let p = places.pressed, card?.key == p.card, !places.card.contains(p.at) { saveCard() }
            places.pressed = nil
        case .deeper: tab(true)
        case .out: tab(false)
        case .front:
            let was = turn
            tab(false)
            atStart = turn != was
        case .paste(let s, let plain): paste(s, plain)
        case .undo(let typed): 
            if hub.pasted.isEmpty { typed() } else {
                if let (l, ids) = back, ids == hub.pasted, line != nil { moved = true; open(l) }
                hub.unpaste(); note = nil
            }
        }
    }
    /// Tab and back, in whichever field you're in. What you typed stays.
    private func tab(_ deeper: Bool) {
        let list = book.list(hub.category, Date())
        switch typing {
        case .task: under = deeper ? under ?? host(list)?.id : nil
        case .line:
            guard let l = line else { return }
            if !deeper, let p = l.parent { open(.init(parent: nil, after: p)) }
            if deeper, l.parent == nil, let t = list.first(where: { $0.id == l.after }), !t.done { open(.init(parent: t.id, after: t.steps.last?.id ?? t.id)) }
        case .edit:
            guard let id = editing else { return }
            if deeper, let i = list.firstIndex(where: { $0.id == id }), i > 0, !list[i - 1].done { again(); put(id, .step(of: list[i - 1].id, at: .max)) }
            if !deeper, let p = book.tasks.first(where: { $0.steps.contains { $0.id == id } }) { again(); put(id, below(p.id)) }
        default: break
        }
    }
    /// A list becomes tasks where you are; one line, or anything in a name, is just text.
    private func paste(_ s: String, _ plain: (String) -> Void) {
        let lines = s.split(whereSeparator: \.isNewline).filter { !$0.allSatisfy(\.isWhitespace) }, p = StudyBook.parseList(s)
        let new = typing == .task, l = line
        guard lines.count > 1, !p.items.isEmpty, new || (typing == .line(turn) && l != nil) else {
            return plain(lines.count > 1 ? lines.map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ") : lines.first.map(String.init) ?? "")
        }
        let parent = under.flatMap { u in book.tasks.first { $0.id == u && !$0.done } }?.id
        hub.paste(p.items, category: typed, at: new ? parent.map { .step(of: $0, at: .max) } ?? .task(before: nil) : spot(l!))
        if new && parent == nil { fresh = true }
        if let l, !new, let last = hub.pasted.last { moved = true; let ids = hub.pasted; open(.init(parent: l.parent, after: last)); back = (l, ids) }
        note = p.left > 0 ? "Added the first \(StudyBook.Pasted.most) lines, \(p.left) left out" : p.shortened > 0 ? "Long lines were cut at \(StudyBook.Pasted.longest) letters" : nil
    }

    private func again() { moved = true; turn += 1 }
    private func open(_ l: Line) { line = l; turn += 1 }
    /// Right after that task and what's in it.
    private func below(_ id: UUID) -> StudyBook.Place {
        let i = book.tasks.firstIndex { $0.id == id }
        return .task(before: i.flatMap { $0 + 1 < book.tasks.count ? book.tasks[$0 + 1].id : nil })
    }
    private func put(_ id: UUID, _ place: StudyBook.Place) {
        let was = book.tasks.contains { $0.id == id }
        hub.change { b, now in
            b.put(id, place, now)
            // it stays in the list you're looking at
            if case .task = place, !was, let c = hub.category { b.move(id, to: c, now) }
        }
    }

    private func header(_ theme: FocusTheme) -> some View {
        HStack(spacing: 2) {
            Text("Today").font(.system(size: 18, weight: .heavy, design: FocusTheme.face)).lineLimit(1)
            Spacer()
            // always there, so nothing moves when the cursor comes over
            Text(hub.count).font(.system(size: 12, weight: .bold, design: FocusTheme.face)).foregroundStyle(.secondary).monospacedDigit().fixedSize().padding(.trailing, 4)
            HStack(spacing: 0) {
                if !opaque {
                    Button { done(); hub.switchSeeThrough() } label: {
                        Image(systemName: hub.seeThrough ? "circle.lefthalf.filled" : "circle.fill").font(.system(size: 10, weight: .semibold)).opacity(hub.pointed ? 1 : 0.5).frame(width: 24, height: 32).contentShape(Rectangle())
                    }
                    .buttonStyle(FocusPress(round: true)).accessibilityLabel(seeName).modifier(area(FocusHub.seeDot))
                }
                Color.clear.frame(width: 24, height: 32)        // the arrow, which stays when this goes
                FocusCorner(hub: hub, symbol: "xmark", place: "cross", help: "Close. Open it again from the Focus tab") { hub.openTasks(false) }
            }
        }
        .frame(height: 34).padding(.leading, 14).padding(.trailing, 7)
        .contentShape(Rectangle())
    }

    // MARK: Categories

    /// A dot for each one, and + for a new one. A click shows only its tasks, and then it has its name and a pencil.
    private func dots(_ theme: FocusTheme) -> some View {
        let all = book.categories, pill = hub.category(hub.category).map { pillWidth($0) - slot($0) } ?? 0
        return ScrollViewReader { s in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(all) { dot($0, theme) }
                    Button { open(nil) } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus").font(.system(size: 11, weight: .semibold))
                            if all.isEmpty { Text("Category").font(.system(size: 12, weight: .semibold, design: FocusTheme.face)) }
                        }
                        .frame(minWidth: 24).frame(height: 24).contentShape(Rectangle())
                    }
                    .buttonStyle(FocusPress()).opacity(0.5).accessibilityLabel("New category").modifier(area(Self.add))
                }
                .padding(.leading, all.isEmpty ? 15 : 10.5).padding(.trailing, 8)
                .animation(still ? nil : .easeOut(duration: 0.18), value: hub.category)
            }
            .scrollIndicators(.never).scrollDisabled(all.reduce(24) { $0 + slot($1) } + pill + 18.5 <= width)
            .onChange(of: hub.category) { c in 
                // once it has its name; animated, it wouldn't scroll at all
                if let c { DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { s.scrollTo(c, anchor: .center) } }
            }
        }
        .frame(height: 28)
        .background(GeometryReader { g in
            Color.clear.onAppear { places.dots = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { places.dots = $0 }
        })
        .onChange(of: hub.pointedDot) { id in
            // the first name takes a moment, the next ones don't
            guard let id, named == nil else { named = id; return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { if hub.pointedDot == id { named = id } }
        }
    }
    private static let add = FocusHub.addDot
    /// An emoji on its color needs more room than a dot.
    private func slot(_ c: StudyCategory) -> CGFloat { c.emoji == nil ? 24 : 29 }
    private func pillWidth(_ c: StudyCategory) -> CGFloat {
        slot(c) + min(110, (c.name as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 12, weight: .bold)]).width.rounded(.up) + 4) + 22
    }

    private func dot(_ c: StudyCategory, _ theme: FocusTheme) -> some View {
        let on = hub.category == c.id, color = theme.color(c)
        return HStack(spacing: 0) {
            Button { pick(on ? nil : c.id) } label: {
                HStack(spacing: 0) {
                    Circle().fill(color.opacity(c.emoji == nil ? 1 : 0.35)).frame(width: c.emoji == nil ? 12 : 24, height: c.emoji == nil ? 12 : 24)
                        .overlay { if let e = c.emoji { Text(e).font(.system(size: 14)).fixedSize() } }
                        .overlay { if target == c.id { Circle().strokeBorder(theme.ink, lineWidth: 2).frame(width: c.emoji == nil ? 20 : 26, height: c.emoji == nil ? 20 : 26) } }
                        .frame(width: slot(c), height: 24)
                    if on { Text(c.name).font(.system(size: 12, weight: .bold, design: FocusTheme.face)).lineLimit(1).frame(maxWidth: pillWidth(c) - slot(c) - 22, alignment: .leading) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(FocusPress()).accessibilityLabel(c.name).accessibilityAddTraits(on ? .isSelected : [])
            if on {
                Button { if card?.id == c.id { saveCard() } else { open(c) } } label: {
                    Image(systemName: "pencil").font(.system(size: 11, weight: .semibold)).opacity(0.6).frame(width: 22, height: 24).contentShape(Rectangle())
                }
                .buttonStyle(FocusPress()).accessibilityLabel("Edit \(c.name)")
            }
        }
        .frame(width: on ? pillWidth(c) : slot(c), height: 24, alignment: .leading)
        .background(Capsule().fill(color.opacity(on ? 0.2 : 0)))
        .modifier(area(c.id)).id(c.id)
    }
    /// Says where a dot is.
    private func area(_ id: UUID) -> Area { Area(hub: hub, id: id) }
    private struct Area: ViewModifier {
        let hub: FocusHub, id: UUID
        func body(content: Content) -> some View {
            content.background(GeometryReader { g in
                Color.clear.onAppear { hub.dotAreas[id] = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.dotAreas[id] = $0 }
                    .onDisappear { hub.dotAreas[id] = nil }
            })
        }
    }
    private func pick(_ id: UUID?) {
        saveCard()
        if typing != .task { done() }               // what you're typing for a new task goes along
        hub.category = id
    }

    /// The name of the dot you point at, right below it; or of the one you hold a task over, above it, as the task is below.
    private func nameTag(_ theme: FocusTheme) -> some View {
        GeometryReader { g in
            let id = target ?? (drag == nil && card == nil ? named : nil), o = g.frame(in: .global).origin
            let name = id == FocusHub.seeDot ? seeName : id == Self.add ? book.categories.isEmpty ? nil : "New category" : id == hub.category ? nil : hub.category(id)?.name
            if let id, let name, let r = hub.dotAreas[id] {
                let w = min(180, (name as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .semibold)]).width.rounded(.up) + 18)
                Text(name).font(.system(size: 11.5, weight: .semibold, design: FocusTheme.face)).lineLimit(1).foregroundStyle(theme.paper)
                    .padding(.horizontal, 7).frame(width: w, height: 20).background(Capsule().fill(theme.ink))
                    .offset(x: min(max(r.midX - o.x - w / 2, 8), g.size.width - w - 8), y: target == nil ? r.maxY - o.y + 2 : r.minY - o.y - 20)
            }
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    /// Opens a category to change it, or a new one.
    private func open(_ c: StudyCategory?) {
        let new = c == nil && card != nil && card?.id == nil
        done()
        if new { return }                           // + again closes it
        let g = c.flatMap { book.goal(of: $0.id) }
        var k = Card(id: c?.id, name: c?.name ?? "", color: c?.color ?? book.nextColor, emoji: c?.emoji, goal: g?.target, counts: g?.kind == .tasks)
        k.was = [k]
        card = k
    }
    private func saveCard() {
        guard var c = card else { return }
        if let p = StudyCategory.split(c.name) { c.name = p.rest }
        card = nil
        if typing == .category { typing = nil }
        guard let was = c.was.first, c.name != was.name || c.color != was.color || c.emoji != was.emoji || c.goal != was.goal else { return }
        hub.change { b, now in
            let old = Set(b.categories.map(\.id))
            guard let id = c.id ?? b.addCategory(c.name), c.id != nil || !old.contains(id) else { return }      // a name that's there already
            b.editCategory(id, name: c.name, color: c.color, emoji: .some(c.emoji))
            if c.goal != was.goal { b.setGoal(of: id, c.goal, now) }
        }
    }
    private func cardView(_ c: Card, _ theme: FocusTheme) -> some View {
        let steps = StudyBook.goalSteps, goal = c.goal ?? 0
        let less = c.goal == nil ? nil : steps.last { $0 < goal } ?? 0, more = steps.first { $0 > goal }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
            Button { card?.picking.toggle() } label: {
                ZStack {
                    Circle().fill(FocusTheme.colors[abs(c.color % FocusTheme.colors.count)].opacity(c.emoji == nil ? 0.15 : 0.35))
                    if let e = c.emoji { Text(e).font(.system(size: 14)) } else { Image(systemName: "face.smiling").font(.system(size: 13, weight: .medium)).opacity(0.45) }
                }
                .frame(width: 26, height: 26).contentShape(Circle())
            }
            .buttonStyle(FocusPress()).accessibilityLabel("Emoji").accessibilityValue(c.emoji ?? "None")
            TextField("Category name", text: Binding(get: { card?.name ?? "" }, set: { s in
                // an emoji in front becomes the category's own
                card?.name = s
                guard let p = StudyCategory.split(s) else { return }
                card?.emoji = p.emoji
                DispatchQueue.main.async { if card?.name == s { hub.tasks.retype(p.rest) } }
            }))
                .textFieldStyle(.plain).focused($typing, equals: .category).fontWeight(.bold)
                .padding(.horizontal, 8).frame(height: 26).background(RoundedRectangle(cornerRadius: 7).fill(theme.ink.opacity(0.07)))
                .onSubmit { if card?.asking == true { typing = .category } else { saveCard() } }
                .onExitCommand { if card?.picking == true { card?.picking = false } else if card?.asking == true { card?.asking = false } else { card = nil; typing = nil } }
                .onAppear { type(in: .category) }
            }
            if c.picking { emojiGrid(c, theme) }
            HStack(spacing: 0) {
                ForEach(FocusTheme.colorRow, id: \.self) { i in
                    Button { card?.color = i } label: {
                        Circle().fill(FocusTheme.colors[i]).frame(width: 14, height: 14)
                            .overlay { if c.color == i { Circle().strokeBorder(theme.ink, lineWidth: 1.5).frame(width: 21, height: 21) } }
                            .frame(maxWidth: .infinity).frame(height: 26).contentShape(Rectangle())
                    }
                    .buttonStyle(FocusPress()).accessibilityLabel(FocusTheme.colorNames[i]).accessibilityAddTraits(c.color == i ? .isSelected : [])
                }
            }
            HStack(spacing: 0) {
                Text(c.counts ? "Goal" : "Weekly goal")
                Spacer()
                FocusIcon(symbol: "minus", help: "Less", size: 10) { if let less { card?.goal = less == 0 ? nil : less } }
                    .disabled(less == nil).opacity(less == nil ? 0.3 : 1)
                Text(c.goal.map { c.counts ? "\($0) task\($0 == 1 ? "" : "s")" : "\($0)h" } ?? "None").fontWeight(.bold).monospacedDigit().frame(width: 58)
                FocusIcon(symbol: "plus", help: "More", size: 10) { if let more { card?.goal = more } }
                    .disabled(more == nil).opacity(more == nil ? 0.3 : 1)
            }
            .font(.system(size: 12, weight: .medium, design: FocusTheme.face)).padding(.leading, 7)
            if c.asking, let id = c.id { Text("Delete \(hub.short(hub.category(id)?.name ?? ""))? Its tasks stay.").font(.system(size: 12, weight: .bold, design: FocusTheme.face)).padding(.leading, 7) }
            HStack {
                if c.asking, let id = c.id {
                    cardButton("Cancel", theme) { card?.asking = false }
                    Spacer()
                    cardButton("Delete", theme, strong: true) {
                        card = nil; typing = nil
                        if hub.category == id { hub.category = nil }
                        hub.change { $0.removeCategory(id, $1) }
                    }
                } else {
                    if c.id != nil { cardButton("Delete", theme) { card?.asking = true } }
                    Spacer()
                    cardButton("Done", theme, strong: true) { saveCard() }
                }
            }
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 11).fill(theme.ink.opacity(0.06)))
        .contentShape(Rectangle()).onTapGesture {}              // a click in here isn't one elsewhere
        .background(GeometryReader { g in
            Color.clear.onAppear { places.card = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { places.card = $0 }
        })
        .padding(.horizontal, 10).padding(.top, 2).padding(.bottom, 6)
    }
    private func emojiGrid(_ c: Card, _ theme: FocusTheme) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 9), spacing: 2) {
            ForEach(FocusTheme.emoji + [""], id: \.self) { e in
                let on = e == c.emoji ?? ""
                Button { card?.emoji = e.isEmpty ? nil : e; card?.picking = false } label: {
                    Group { if e.isEmpty { Image(systemName: "circle.slash").font(.system(size: 13, weight: .medium)).opacity(0.5) } else { Text(e).font(.system(size: 15)) } }
                        .frame(width: 26, height: 26).background(Circle().fill(theme.ink.opacity(on ? 0.14 : 0))).contentShape(Rectangle())
                }
                .buttonStyle(FocusPress()).accessibilityLabel(e.isEmpty ? "No emoji" : e).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
    private func cardButton(_ name: String, _ theme: FocusTheme, strong: Bool = false, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(name).font(.system(size: 12, weight: .bold, design: FocusTheme.face)).foregroundStyle(strong ? theme.onAccent : theme.ink.opacity(0.7))
                .padding(.horizontal, 10).frame(height: 24).background(Capsule().fill(strong ? theme.accent : .clear)).contentShape(Rectangle())
        }
        .buttonStyle(FocusPress())
    }

    /// While you type a new task: the category it goes in, and a click takes the next one. Always takes its place, so the field keeps its width.
    private func newTaskDot(_ theme: FocusTheme) -> some View {
        let c = hub.category(hub.newIn), at = book.categories.firstIndex { $0.id == c?.id }
        return Button {
            let next = at.map { $0 + 1 } ?? 0
            hub.newIn = next < book.categories.count ? book.categories[next].id : nil
        } label: {
            Circle().strokeBorder(theme.ink.opacity(c == nil ? 0.35 : 0), lineWidth: 1.2).background(Circle().fill(c == nil ? .clear : theme.color(c)))
                .frame(width: 11, height: 11).opacity(c?.emoji == nil ? 1 : 0).overlay { if let e = c?.emoji { Text(e).font(.system(size: 13)).fixedSize() } }
                .frame(width: 22, height: 22).contentShape(Rectangle())
        }
        .buttonStyle(FocusPress())
        .help(c.map { "Goes in \($0.name)" } ?? "No category").accessibilityLabel("Category for the new task").accessibilityValue(c?.name ?? "None")
        .opacity(typing == .task ? 1 : 0).allowsHitTesting(typing == .task).padding(.trailing, -6)
    }

    private func rows(_ list: [StudyTask], _ theme: FocusTheme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(list) { t in
                let whole = held.contains(t.id)     // it moves with all that's in it
                VStack(alignment: .leading, spacing: 0) {
                    place(t.id, whole, theme) { row(t, theme) }
                    if !t.done {
                        if line == Line(parent: t.id, after: t.id) { lineField }
                        ForEach(t.steps) { s in
                            place(s.id, whole, theme) { step(t, s, theme) }
                            if line == Line(parent: t.id, after: s.id) { lineField }
                        }
                    }
                    if line == Line(parent: nil, after: t.id) { lineField }
                }
                .contentShape(Rectangle())
                .modifier(Lift(on: whole, theme: theme, by: shift))
                .zIndex(whole || t.steps.contains { held.contains($0.id) } ? 1 : 0)
                .gesture(editing == nil ? DragGesture(minimumDistance: 4, coordinateSpace: .named("tasks"))
                    .onChanged { g in drag(list, g) }
                    .onEnded { _ in letGo() } : nil)
            }
        }
        .coordinateSpace(name: "tasks")
        .background(GeometryReader { g in
            Color.clear.onAppear { places.list = g.frame(in: .global).origin }.onChange(of: g.frame(in: .global).origin) { places.list = $0 }
        })
        .onPreferenceChange(PlaceKey.self) { [places] in places.at = $0 }
    }

    /// What's in your hand, or on its last bit from there.
    private var held: Set<UUID> { drag?.ids ?? landing }
    /// How far that is from its place: with the cursor, in or out by the width of a subtask's indent; under the task it goes into.
    private var shift: CGSize {
        guard let d = drag else { return CGSize(width: 0, height: dragBy) }
        let x: CGFloat = d.inside == d.wasStep ? 0 : d.inside ? 24 : -24
        if let on = d.on, let r = places.at[on] { return CGSize(width: x, height: r.minY + d.aside(on) + 24 - d.top) }
        return CGSize(width: x, height: dragBy)
    }
    /// Solid, or its text runs into what's under it.
    private struct Lift: ViewModifier {
        let on: Bool, theme: FocusTheme, by: CGSize
        func body(content: Content) -> some View {
            content
                .padding(.leading, on ? by.width : 0)
                .background { if on { RoundedRectangle(cornerRadius: 8).fill(theme.paper).shadow(color: .black.opacity(0.25), radius: 4, y: 1).padding(.horizontal, 6).padding(.leading, max(0, by.width)) } }
                .offset(y: on ? by.height : 0)
        }
    }
    /// A row in its place in the list, or making room; lit when what you hold goes into it.
    private func place<V: View>(_ id: UUID, _ whole: Bool, _ theme: FocusTheme, @ViewBuilder _ row: () -> V) -> some View {
        let mine = !whole && held.contains(id)
        return row()
            .background(GeometryReader { g in Color.clear.preference(key: PlaceKey.self, value: [id: g.frame(in: .named("tasks"))]) })
            .background { if drag?.on == id { RoundedRectangle(cornerRadius: 8).fill(theme.accent.opacity(0.22)).padding(.horizontal, 6) } }
            .modifier(Lift(on: mine, theme: theme, by: shift))
            .offset(y: drag?.aside(id) ?? 0).zIndex(mine ? 1 : 0)
    }

    private func drag(_ list: [StudyTask], _ g: DragGesture.Value) {
        if drag == nil {
            let at = places.picked ?? places.at.first { $0.value.minY <= g.startLocation.y && g.startLocation.y < $0.value.maxY }
                .map { ($0.key, g.startLocation.y - $0.value.minY) }
            guard let (id, y) = at else { return }
            places.picked = (id, y)
            // a line that closes moves the others up first
            if line != nil { return done() }
            let rows = list.flatMap { t in
                [(t.id, nil, !t.done)] + (t.done ? [] : t.steps.map { ($0.id, t.id, false) })
            }.compactMap { (id: UUID, parent: UUID?, open: Bool) in
                places.at[id].map { StudyDrag.Row(id: id, parent: parent, open: open, top: $0.minY, height: $0.height) }
            }
            guard let r = places.at[id] else { return }
            landing = []
            drag = StudyDrag(id, rows, from: g.startLocation.y)
            places.lead = g.startLocation.y - r.minY - y         // it moved up under the cursor when a line closed
        }
        guard var d = drag else { return }
        dragBy = max(g.translation.height + places.lead, -d.top)        // no higher than the list, or it would hide the dots
        // up at the dots the list stays as it is
        let at = CGPoint(x: places.list.x + g.location.x, y: places.list.y + g.location.y), up = at.y < places.dots.maxY
        if up { d.rest() } else { d.move(g.translation.width, g.translation.height) }
        let over = up ? book.categories.first { hub.dotAreas[$0.id]?.insetBy(dx: 0, dy: -4).contains(at) == true }?.id : nil
        if d != drag || over != target { withAnimation(still ? nil : .easeOut(duration: 0.15)) { drag = d; target = over } }
    }

    /// The new order puts everything where it has already slid to, so only what you held still moves. What went into a task
    /// goes to its end, and the others close up.
    private func letGo() {
        places.picked = nil
        guard let d = drag else { return }
        if let c = target {
            // a subtask, or a task that leaves the list you're looking at, has no place to go back to
            let goes = d.wasStep || (hub.category != nil && hub.category != c)
            withAnimation(still || !goes ? nil : .easeOut(duration: 0.15)) {
                target = nil
                if let p = book.tasks.first(where: { $0.steps.contains { $0.id == d.id } })?.id {
                    let place = below(p)
                    hub.change { b, now in b.put(d.id, place, now); b.move(d.id, to: c, now) }
                } else if book.tasks.first(where: { $0.id == d.id })?.category != c { hub.change { $0.move(d.id, to: c, $1) } }
                if goes { drag = nil; dragBy = 0 }
            }
            if goes { return }
        }
        if d.on != nil { return withAnimation(still ? nil : .easeOut(duration: 0.15)) { put(d.id, d.place); drag = nil; dragBy = 0 } }
        var now = Transaction()
        now.disablesAnimations = true
        withTransaction(now) {
            if d.changed { put(d.id, d.place); dragBy += d.top - d.holeTop }
            drag = nil; landing = d.ids
        }
        DispatchQueue.main.async {
            guard landing == d.ids else { return }
            withAnimation(still ? nil : .easeOut(duration: 0.15)) { dragBy = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { if landing == d.ids { landing = [] } }
    }

    private func row(_ t: StudyTask, _ theme: FocusTheme) -> some View {
        let now = book.current == t.id
        return HStack(spacing: 9) {
            tick(t.done, theme.color(hub.category(t.category)), 17, t.text) { hub.change { $0.toggle(t.id, $1) } }
            if editing == t.id { editor(t.id).layoutPriority(1) }
            else {
                Text(t.text).fontWeight(now ? .heavy : .medium).lineLimit(2)
                    .strikethrough(t.done).opacity(t.done ? 0.5 : 1)
                    .layoutPriority(1)          // all the room there is, before the empty space gets any
                    .onTapGesture { if !t.done { edit(t.id, t.text) } }
            }
            Spacer(minLength: 4)
            // always there, so the text keeps its lines when the cursor comes over; held and moved in, the text needs its room
            if !t.done && !(held.contains(t.id) && shift.width > 0) {
                let on = now && hub.clock.running && !hub.clock.resting
                FocusIcon(symbol: on ? "pause.fill" : "play.fill", help: on ? "Pause" : "Focus on this", size: 9) { hub.work(on: t) }
                    .opacity(hub.pointed ? 1 : 0).allowsHitTesting(hub.pointed)
            }
            if now && hub.clock.active && !hub.clock.resting {
                FocusTime(clock: hub.clock).fontWeight(.heavy).monospacedDigit().foregroundStyle(theme.accent).fixedSize()
            } else if let d = t.due, !t.done {
                Text(due(d)).font(.system(size: 11.5, weight: .bold, design: FocusTheme.face)).fixedSize()
                    .foregroundStyle(late(d) ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.secondary))
            }
        }
        .frame(minHeight: 29).padding(.leading, 14).padding(.trailing, 14)
        .contentShape(Rectangle())
        .contextMenu {
            if !t.done {
                Button("Add a subtask") { keep(); open(.init(parent: t.id, after: t.steps.last?.id ?? t.id)) }
                Menu("Due") {
                    ForEach(days, id: \.self) { d in Button(due(d)) { hub.change { b, _ in b.setDue(t.id, d) } } }
                    if t.due != nil { Divider(); Button("No date") { hub.change { b, _ in b.setDue(t.id, nil) } } }
                }
            }
            if !book.categories.isEmpty {
                Menu("Category") {
                    ForEach(book.categories) { c in Button(c.name) { hub.change { $0.move(t.id, to: c.id, $1) } } }
                    Divider()
                    Button("None") { hub.change { $0.move(t.id, to: nil, $1) } }
                }
            }
            if t.seconds >= 60 { Text("\(StudyBook.text(t.seconds)) so far") }
            Divider()
            Button("Delete", role: .destructive) { hub.change { $0.remove(t.id, $1) } }
        }
    }

    private func step(_ t: StudyTask, _ s: StudyTask.Step, _ theme: FocusTheme) -> some View {
        HStack(spacing: 9) {
            tick(s.done, theme.color(hub.category(t.category)), 15, s.text) { hub.change { b, _ in b.toggleStep(t.id, s.id) } }
            if editing == s.id { editor(s.id) }
            else {
                Text(s.text).font(.system(size: 12.5, weight: .medium, design: FocusTheme.face)).lineLimit(2)
                    .strikethrough(s.done).opacity(s.done ? 0.5 : 1)
                    .onTapGesture { edit(s.id, s.text) }
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 26).padding(.leading, 38).padding(.trailing, 14)
        .contentShape(Rectangle())
        .contextMenu {
            Button("Make it a task") { put(s.id, below(t.id)) }
            Divider()
            Button("Delete", role: .destructive) { hub.change { b, _ in b.removeStep(t.id, s.id) } }
        }
    }

    /// The empty line. Return adds what's in it and goes on to the next; on an empty one it goes from a subtask out to a task,
    /// and from there it closes.
    private var lineField: some View {
        let sub = line?.parent != nil
        return HStack(spacing: 9) {
            Image(systemName: "plus").font(.system(size: sub ? 10 : 12, weight: .medium)).frame(width: sub ? 15 : 17).opacity(0.45)
            TextField(sub ? "Subtask" : "New task", text: $draft).textFieldStyle(.plain).focused($typing, equals: .line(turn))
                .onSubmit {
                    guard let l = line else { return }
                    if let id = add(l) { draft = ""; open(.init(parent: l.parent, after: id)) }
                    else if let p = l.parent { draft = ""; open(.init(parent: nil, after: p)) }
                    else { line = nil; draft = ""; typing = nil }
                }
                .onExitCommand { line = nil; draft = ""; typing = nil }
                .onAppear { type(in: .line(turn)) }
        }
        .font(.system(size: sub ? 12.5 : 13, weight: .medium, design: FocusTheme.face))
        .frame(height: sub ? 26 : 29).padding(.leading, sub ? 38 : 14).padding(.trailing, 14)
        .id(turn)
    }
    /// Where that line is.
    private func spot(_ l: Line) -> StudyBook.Place {
        guard let p = l.parent else { return below(l.after) }
        let i = book.tasks.first { $0.id == p }?.steps.firstIndex { $0.id == l.after }
        return .step(of: p, at: i.map { $0 + 1 } ?? 0)
    }
    private func add(_ l: Line) -> UUID? {
        let text = draft, to = spot(l)
        var id: UUID?
        if !text.trimmingCharacters(in: .whitespaces).isEmpty { hub.change { b, _ in id = b.add(text, category: typed, at: to) } }
        return id
    }

    private func edit(_ id: UUID, _ text: String) { keep(); draft = text; editing = id; turn += 1 }
    /// Saves what's being typed in the list: a name, whichever task or subtask it's for, or the line for a new one.
    private func keep() {
        if let l = line { line = nil; _ = add(l); draft = "" }
        guard let id = editing else { return }
        editing = nil
        let text = draft
        draft = ""
        if book.tasks.contains(where: { $0.id == id }) { hub.change { b, _ in b.rename(id, text) } }
        else if let t = book.tasks.first(where: { $0.steps.contains { $0.id == id } }) { hub.change { b, _ in b.renameStep(t.id, id, text) } }
    }
    /// The text itself as a field. Return keeps what you typed and opens a line for the next one, a click elsewhere just
    /// keeps it, Escape doesn't.
    private func editor(_ id: UUID) -> some View {
        TextField("", text: $draft).textFieldStyle(.plain).focused($typing, equals: .edit(turn))
            .onAppear { type(in: .edit(turn)) }
            .onSubmit {
                let more = !draft.trimmingCharacters(in: .whitespaces).isEmpty
                done()
                if more { open(.init(parent: book.tasks.first { $0.steps.contains { $0.id == id } }?.id, after: id)) }
            }
            .onExitCommand { editing = nil; draft = ""; typing = nil }
    }

    private func tick(_ on: Bool, _ color: Color, _ size: CGFloat, _ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle().strokeBorder(color, lineWidth: 1.7)
                ZStack {
                    Circle().fill(color)
                    Image(systemName: "checkmark").font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(.white)
                }
                .scaleEffect(on || still ? 1 : 0.8).opacity(on ? 1 : 0)
                .animation(on && !still ? .spring(response: 0.22, dampingFraction: 0.55) : nil, value: on)
            }
            .frame(width: size, height: size).contentShape(Rectangle())
        }
        .buttonStyle(FocusPress())
        .accessibilityLabel(name).accessibilityValue(on ? "Done" : "Not done")
    }

    /// Your goals in words, and the only bar: how many of these tasks are done.
    private func foot(_ theme: FocusTheme) -> some View {
        let now = Date(), goals = book.goals.filter { hub.category == nil || $0.category == hub.category }
        let list = book.list(hub.category, now), done = list.filter(\.done).count
        let tip = "\(done) of \(list.count) task\(list.count == 1 ? "" : "s") done"
        return VStack(spacing: 9) {
            ForEach(goals) { g in
                HStack {
                    Text(name(g)).lineLimit(1)
                    Spacer()
                    Text(far(g, now)).foregroundStyle(.secondary).monospacedDigit().fixedSize()
                }
                .font(.system(size: 11.5, weight: .semibold, design: FocusTheme.face))
                .contentShape(Rectangle())
                .contextMenu { Button("Delete goal", role: .destructive) { hub.change { b, _ in b.removeGoal(g.id) } } }
            }
            if !list.isEmpty {
                FocusBar(part: Double(done) / Double(list.count), color: theme.accent, back: theme.faint)
                    .animation(still ? nil : .easeOut(duration: 0.25), value: done)
                    .contentShape(Rectangle().inset(by: -5)).help(tip)
                    .accessibilityElement(children: .ignore).accessibilityLabel(tip)
            }
        }
        .padding(.horizontal, 14).padding(.top, goals.isEmpty && list.isEmpty ? 0 : 10)
    }
    private func name(_ g: StudyGoal) -> String { g.name.isEmpty ? hub.category(g.category).map { $0.name + " goal" } ?? "Goal" : g.name }
    private func far(_ g: StudyGoal, _ now: Date) -> String {
        g.kind == .hours ? "\(StudyBook.text(book.progress(g, now).done)) of \(g.target)h this week" : "\(g.finished) of \(g.target) task\(g.target == 1 ? "" : "s")"
    }

    // MARK: Days

    private var days: [Date] {
        let today = StudyBook.calendar.startOfDay(for: Date())
        return (0..<8).compactMap { StudyBook.calendar.date(byAdding: .day, value: $0, to: today) }
    }
    private func late(_ d: Date) -> Bool { d <= StudyBook.calendar.startOfDay(for: Date()) }
    private func due(_ d: Date) -> String {
        let cal = StudyBook.calendar, n = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: d).day ?? 0
        switch n {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case 2...6: return d.formatted(.dateTime.weekday(.abbreviated))
        default: return d.formatted(.dateTime.day().month(.abbreviated))
        }
    }
}

struct FocusBar: View {
    let part: Double
    let color, back: Color
    var height: CGFloat = 3
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(back)
                Capsule().fill(color).frame(width: part > 0 ? max(height, g.size.width * min(1, part)) : 0)
            }
        }
        .frame(height: height)
    }
}

// MARK: - In the menu and the settings

extension RootView {
    func focusTab(_ world: World) -> some View {
        let hub = world.focus, clock = hub.clock, book = hub.book, now = Date()
        return VStack(spacing: 9) {
            HStack(spacing: 0) {
                kind("Pomodoro", .pomodoro, "Set rounds with short breaks, and a long one after four", hub)
                kind("Flowmodoro", .flow, "Focus as long as it flows; your break is a share of that", hub)
            }
            .padding(2)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(quiet))
            HStack(spacing: 7) {
                FocusTime(clock: clock).font(.system(size: 34, weight: .semibold, design: FocusTheme.face).monospacedDigit())
                if clock.active { Image(nsImage: hub.badge.image).interpolation(.none).help(clock.resting ? "Break" : "Focus") }
                Spacer()
                if clock.active { Button("Stop") { hub.stop() }.buttonStyle(Pill()) }
                Button(clock.running ? "Pause" : clock.active && !clock.waiting ? "Carry on" : "Start") { hub.playPause() }.buttonStyle(Pill(strong: true))
            }
            .frame(height: 42)
            if clock.kind == .pomodoro {
                HStack(spacing: 7) {
                    length("Focus", clock.focus, 5) { v in hub.change { b, now in b.set(now) { $0.setFocus(v) } } }
                    length("Break", clock.rest, 1) { v in hub.change { b, now in b.set(now) { $0.setRest(v) } } }
                    length("Long break", clock.longRest, 5) { v in hub.change { b, now in b.set(now) { $0.setLongRest(v) } } }
                }
                .frame(height: 46)          // as high as the other timer's row, so the menu keeps its size
            } else {
                HStack(spacing: 10) {
                    share(clock, hub)
                    if clock.active && !clock.resting { Button("Take a break") { hub.skip() }.buttonStyle(Pill()) }
                }
                .frame(height: 46)
            }
            let today = book.seconds(on: now, nil, now), goal = Double(book.dayGoal * 60)
            card {
                VStack(spacing: 6) {
                    HStack { Text("Today").fontWeight(.medium); Spacer(); Text("\(StudyBook.text(today)) of \(StudyBook.text(goal))").foregroundStyle(.secondary).monospacedDigit() }
                    FocusBar(part: today / goal, color: accent, back: look?.empty ?? Color.primary.opacity(0.12))
                }
                .padding(.vertical, 9)
            }
            let list = book.list(nil, now)
            card {
                more("Tasks", list.isEmpty ? "Add some" : "\(list.filter(\.done).count) of \(list.count) done") { world.closePopover(); hub.openTasks() }
                line
                more("Stats", "This week") { world.openAdvanced("Focus") }
                line
                HStack {
                    Text("Pets focus with you").fontWeight(.medium)
                    Spacer()
                    Toggle("", isOn: Binding(get: { hub.petsToo }, set: { hub.petsToo = $0; m.refresh() })).toggleStyle(.switch).controlSize(.mini).labelsHidden()
                }
                .frame(height: 30)
                .help("They read while you focus and get up for your break")
            }
        }
    }

    private func kind(_ name: String, _ k: StudyClock.Kind, _ help: String, _ hub: FocusHub) -> some View {
        let on = hub.clock.kind == k
        return Button { hub.change { $0.choose(k, $1) } } label: {
            Text(name).font(.system(size: 12, weight: on ? .semibold : .regular))
                .foregroundStyle(on ? AnyShapeStyle(look?.onAccent ?? Color.white) : AnyShapeStyle(.secondary))
                .frame(maxWidth: .infinity).frame(height: 24)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(on ? accent : .clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(FocusPress(wide: true)).help(help)
    }

    /// How long a flow's break is, as the minutes an hour of focus gives you.
    private func share(_ clock: StudyClock, _ hub: FocusHub) -> some View {
        let steps = [10, 6, 5, 4, 3, 2]                     // the shares that come to whole minutes: 6, 10, 12, 15, 20 and 30
        func go(_ n: Int?) { if let n { hub.change { b, now in b.set(now) { $0.setShare(n) } } } }
        return HStack(spacing: 8) {
            if !(clock.active && !clock.resting) { Image(nsImage: FocusBadge.mug.image).interpolation(.none).accessibilityHidden(true) }    // no room beside "Take a break"
            VStack(alignment: .leading, spacing: 1) {
                Text("Break").font(.system(size: 12, weight: .medium))
                Text(clock.active && !clock.resting ? "per hour" : "for each hour of focus").font(.system(size: 10.5)).foregroundStyle(.secondary)
            }
            .lineLimit(1).fixedSize()
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                control("minus", 9) { go(steps.last { $0 > clock.share }) }.disabled(clock.share >= 10).help("Shorter breaks")
                Text("\(Int((60 / Double(clock.share)).rounded())) min").font(.system(size: 13, weight: .semibold)).monospacedDigit().fixedSize().frame(minWidth: 44)
                control("plus", 9) { go(steps.first { $0 < clock.share }) }.disabled(clock.share <= 2).help("Longer breaks")
            }
        }
        .padding(.leading, 11).padding(.trailing, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(quiet))
        .accessibilityElement(children: .contain)
    }

    /// A length in minutes with - and +.
    private func length(_ name: String, _ v: Int, _ by: Int, _ set: @escaping (Int) -> Void) -> some View {
        VStack(spacing: 0) {
            Text(name).font(.system(size: 10.5)).foregroundStyle(.secondary).padding(.top, 5)
            HStack(spacing: 0) {
                control("minus", 9) { set(v - by) }.help("Shorter")
                Text("\(v)").font(.system(size: 13, weight: .semibold)).monospacedDigit().frame(maxWidth: .infinity)
                control("plus", 9) { set(v + by) }.help("Longer")
            }
        }
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(quiet))
        .accessibilityElement(children: .contain).accessibilityLabel("\(name), \(v) minutes")
    }

    private func more(_ name: String, _ end: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(name).fontWeight(.medium)
                Spacer()
                Text(end).foregroundStyle(.secondary).monospacedDigit()
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            }
            .frame(height: 30).contentShape(Rectangle())
        }
        .buttonStyle(FocusPress(wide: true))
    }

    /// The Focus page of More settings: your hours, your goal and what they went to.
    @ViewBuilder
    func focusPane(_ world: World) -> some View {
        let hub = world.focus, book = hub.book, s = book.stats(m.focusSpan, Date()), goal = Double(book.dayGoal) / 60
        let unit: Calendar.Component = m.focusSpan == .year ? .month : .day
        Section {
            Picker("", selection: $m.focusSpan) { Text("Week").tag(StudyBook.Span.week); Text("Month").tag(StudyBook.Span.month); Text("Year").tag(StudyBook.Span.year) }
                .pickerStyle(.segmented).labelsHidden()
            HStack(alignment: .top) {
                stat(StudyBook.text(s.total), "focused"); Spacer()
                stat(StudyBook.text(s.perDay), "a day"); Spacer()
                stat("\(s.atGoal)", "days at your goal"); Spacer()
                stat("\(s.tasks)", "tasks done"); Spacer()
                stat("\(s.streak)", "days in a row")
            }
            Chart {
                ForEach(s.bars, id: \.from) { b in
                    BarMark(x: .value("Day", b.from, unit: unit), y: .value("Hours", b.seconds / 3600))
                        .foregroundStyle(accent.opacity(unit == .month || b.seconds / 3600 >= goal ? 1 : 0.45)).cornerRadius(3)
                }
                if unit == .day {
                    RuleMark(y: .value("Goal", goal)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3])).foregroundStyle(.secondary)
                        .annotation(position: .top, alignment: .leading) { Text("Goal").font(.system(size: 10)).foregroundStyle(.secondary) }
                }
            }
            .chartXAxis {
                switch m.focusSpan {
                case .week: AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true) }
                case .month: AxisMarks(values: .stride(by: .day, count: 7)) { _ in AxisGridLine(); AxisValueLabel(format: .dateTime.day().month(.abbreviated)) }
                case .year: AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.narrow), centered: true) }
                }
            }
            .chartYScale(domain: 0...max(unit == .day ? goal * 1.2 : 0, (s.bars.map(\.seconds).max() ?? 0) / 3600 * 1.1, 1))
            .chartYAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { if let h = v.as(Double.self) { Text("\(h.formatted())h") } } } }
            .frame(height: 150)
        }
        if !s.categories.isEmpty {
            Section("What it went to") {
                let most = s.categories.map(\.seconds).max() ?? 1
                ForEach(Array(s.categories.enumerated()), id: \.offset) { _, c in
                    HStack(spacing: 10) {
                        Text(c.category?.name ?? "Other").lineLimit(1).frame(width: 90, alignment: .leading)
                        FocusBar(part: c.seconds / most, color: c.category.map { FocusTheme.colors[abs($0.color % FocusTheme.colors.count)] } ?? .secondary, back: .clear, height: 8)
                        Text(StudyBook.text(c.seconds)).foregroundStyle(.secondary).monospacedDigit().frame(width: 62, alignment: .trailing)
                    }
                }
            }
        }
        Section {
            Stepper("Goal: \(StudyBook.text(Double(book.dayGoal * 60))) a day",
                    value: Binding(get: { book.dayGoal }, set: { v in hub.change { b, _ in b.setDayGoal(v) } }), step: 15)
            Toggle(isOn: Binding(get: { hub.petsToo }, set: { hub.petsToo = $0; m.refresh() })) {
                Text("Pets focus with you")
                caption("They read while you focus and get up for your break")
            }
            Toggle(isOn: Binding(get: { hub.seeThrough }, set: { hub.seeThrough = $0 })) {
                Text("See-through tasks window")
                caption(NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? "Solid for now: Reduce transparency is on in your Mac's Accessibility settings" : "Solid while you point at it or type")
            }
        }
        if #available(macOS 14, *) { widgetSection(hub) }
    }

    /// The Mac widget: how it looks now, and its color.
    private func widgetSection(_ hub: FocusHub) -> some View {
        Section {
            HStack(spacing: 12) { ForEach([FocusDesign.focus, .ring, .pet, .season], id: \.self) { FocusWidgetTile(hub: hub, design: $0, scale: 0.62) } }
                .frame(maxWidth: .infinity).padding(.vertical, 4)
            HStack(spacing: 9) {
                Text("Color")
                Spacer()
                ForEach(FocusPaint.allCases, id: \.self) { p in
                    let on = hub.paint == p
                    Button { hub.paint = p; m.refresh() } label: {
                        Circle().fill(p.colors.map { FocusGlanceView.color($0.paper) } ?? Look.pair(0xffffff, 0x2a2a2e))
                            .overlay { if p == .app { Image(systemName: "pawprint.fill").font(.system(size: 9)).foregroundStyle(.secondary) } }
                            .overlay(Circle().strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
                            .frame(width: 20, height: 20).padding(3)
                            .overlay(Circle().strokeBorder(accent, lineWidth: 2).opacity(on ? 1 : 0))
                            .contentShape(Circle())
                    }
                    .buttonStyle(FocusPress()).help(p.title).accessibilityLabel(p.title).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            HStack {
                let follow = Binding(get: { hub.follows }, set: { hub.follows = $0; m.refresh() })
                Text("Season widget follows the time of year").onTapGesture { follow.wrappedValue.toggle() }
                Spacer()
                Toggle("Season widget follows the time of year", isOn: follow).toggleStyle(.checkbox).labelsHidden()
            }
        } header: { Text("Mac widget") } footer: {
            caption("To add it, right-click the desktop, choose Edit Widgets and search for Pocket Pet.")
        }
    }
}

/// A widget as it looks on the desktop, for Settings and for pictures.
struct FocusWidgetTile: View {
    @ObservedObject var hub: FocusHub
    let design: FocusDesign
    var glance: FocusGlance?
    var at: Date?
    var wide = false, plain = false
    var scale: CGFloat = 1
    var body: some View {
        let now = at ?? Date(), g = glance ?? hub.glance(now), w: CGFloat = wide ? 344 : 164
        FocusGlanceView(design: design, glance: g, now: now, wide: wide, plain: plain, picture: { hub.picture(named: $0) })
            .padding(design.full ? 0 : FocusGlanceView.margin).frame(width: w, height: 164)
            .background {
                if plain { Color.gray.opacity(0.3) } else { FocusBackground(design: design, glance: g, wide: wide) { hub.picture(named: $0) } }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .scaleEffect(scale).frame(width: w * scale, height: 164 * scale)
    }
}
