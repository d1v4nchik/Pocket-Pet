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
    /// How much the tasks' paper covers at rest.
    var rest: Double { 0.84 }

    init(dark: Bool) {
        self.dark = dark
        let season = Look.wanted ? Season.menuLook : nil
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
        return Self.colors[c.color % Self.colors.count]
    }
    static let colors = FocusGlance.categories.map { Look.pair($0.0, $0.1) }
    static let colorNames = ["Green", "Pink", "Blue", "Yellow", "Purple", "Orange"]
    /// A category's color in a menu, which would paint a symbol in its own. Nil: a ring.
    static func dot(_ color: Int?) -> Image {
        let i = NSImage(size: NSSize(width: 12, height: 12), flipped: false) { r in
            let path = NSBezierPath(ovalIn: r.insetBy(dx: 1.5, dy: 1.5))
            if let color { NSColor(colors[color % colors.count]).setFill(); path.fill() }
            else { NSColor.secondaryLabelColor.setStroke(); path.lineWidth = 1.2; path.stroke() }
            return true
        }
        i.isTemplate = false
        return Image(nsImage: i)
    }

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
    /// How much of what's behind it the paper covers, or nil for the timer's own, which is always the same. There's no
    /// blur under it: that would leave nothing to recognize.
    var cover: Double?
    let width: CGFloat
    var corner: CGFloat = 16
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        content
            .foregroundStyle(theme.ink, theme.ink.opacity((cover ?? 1) < 1 ? 0.8 : 0.6))
            .tint(theme.accent)
            .shadow(color: theme.paper.opacity((cover ?? 1) < 1 ? 1 : 0), radius: 1.5)      // keeps words apart from the ones behind
            .shadow(color: theme.paper.opacity((cover ?? 1) < 1 ? 1 : 0), radius: 3)
            .background(shape.fill(theme.paper).opacity(cover ?? 0.97).animation(.easeOut(duration: 0.18), value: cover))
            .background { if !plainGlass && cover == nil { PopoverMaterial(cornerRadius: corner) } }
            .overlay(alignment: .top) { if let p = picture, p.rise == 0 { art(p.image).frame(maxHeight: .infinity, alignment: .top).clipShape(shape) } }
            .overlay(shape.strokeBorder(theme.ink.opacity(0.1), lineWidth: 0.75))
            .overlay(alignment: .top) { if let p = picture, p.rise > 0 { art(p.image).offset(y: -2 * CGFloat(p.rise)) } }
            .background { if !plainGlass { shadow(shape) } }
    }
    /// Only around the paper: it's see-through, so a shadow of everything on it would show as a smudge behind each word.
    private func shadow(_ shape: RoundedRectangle) -> some View {
        shape.fill(.black).shadow(color: .black.opacity(0.2), radius: 9, y: 4)
            .mask { Rectangle().padding(-FocusPanel.margin).overlay(shape.blendMode(.destinationOut)).compositingGroup() }
            .allowsHitTesting(false)
    }
    private var picture: (image: NSImage, rise: Int)? {
        guard let art = theme.art, let look = Look.today else { return nil }
        let w = Int(width / 2)
        return look.picture("\(theme.artName)-\(w)", theme.dark) { art(w) }
    }
    private func art(_ i: NSImage) -> some View {
        Image(nsImage: i).interpolation(.none).fixedSize().allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The time, redrawn once a second and only while it runs.
struct FocusTime: View {
    let clock: StudyClock
    var body: some View {
        if clock.running {
            TimelineView(.periodic(from: clock.beat, by: 1)) { c in Text(clock.text(max(c.date, Date()))) }
        } else {
            Text(clock.text(Date()))
        }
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
        .buttonStyle(.plain).help(help).accessibilityLabel(help)
    }
}

/// The arrow or the cross of the tasks window: always there, a bit dimmed until you point at the window. It's a click even
/// when the hand moves, so a bit of room around the picture counts too.
private struct FocusCorner: View {
    let hub: FocusHub, symbol: String, help: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).frame(width: 24, height: 32).contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(help).accessibilityLabel(help).opacity(hub.pointed ? 1 : 0.5)
        .background(GeometryReader { g in
            Color.clear.onAppear { hub.buttonAreas[help] = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.buttonAreas[help] = $0 }
                .onDisappear { hub.buttonAreas[help] = nil }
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
            FocusTime(clock: clock).font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.8)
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

struct FocusTasksView: View {
    @ObservedObject var hub: FocusHub
    @Environment(\.colorScheme) private var scheme
    @State private var new = ""
    @State private var newCategory: String?
    @State private var renaming: UUID?              // the category that field is for; nil: a new one
    @State private var newFor: UUID?                // the task that gets the new category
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
    @State private var covered: Covered?            // the end of a long text that its category shows over
    @State private var places = Places()
    @State private var turned = Date.distantPast    // when it was last folded or unfolded
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @FocusState private var typing: Field?
    private struct Covered: Equatable { let task: UUID, width: CGFloat }
    /// Fields in the list go by their turn: one that's gone because the next one opened isn't one you clicked away from.
    private enum Field: Hashable { case task, category, line(Int), edit(Int) }
    /// Under a task or a subtask, for one more like it; or right under a task (`after` is the same) for its first subtask.
    private struct Line: Equatable { let parent: UUID?, after: UUID }
    /// Where each task and subtask is in the list, and the one that was picked up. Not something to redraw for.
    private final class Places { var at: [UUID: CGRect] = [:], picked: (id: UUID, y: CGFloat)?, lead: CGFloat = 0 }
    private struct PlaceKey: PreferenceKey {
        static let defaultValue: [UUID: CGRect] = [:]
        static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) { value.merge(nextValue()) { $1 } }
    }
    private let width: CGFloat = 286
    private var book: StudyBook { hub.book }
    /// See-through at rest; not while you point at it, type or drag.
    private func cover(_ theme: FocusTheme) -> Double {
        !hub.seeThrough || opaque || hub.pointed || typing != nil || drag != nil ? 1 : theme.rest
    }
    private var seeThrough: some View { Toggle("See-through", isOn: $hub.seeThrough) }

    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark)
        Group {
            if hub.folded { strip(theme) } else { sheet(theme) }
        }
        .font(.system(size: 13, weight: .medium, design: .rounded))
        .onChange(of: hub.left) { _ in done() }
        .onChange(of: typing) { [typing] now in
            // clicking elsewhere keeps what you typed
            if now != typing && (typing == .edit(turn) || typing == .line(turn)) { keep() }
        }
        .onReceive(hub.keys) { key($0) }
    }

    private func fold(_ on: Bool) {
        // the second half of a double-click lands on what has just come there
        if NSApp.currentEvent.map({ $0.type == .leftMouseUp && $0.clickCount > 1 }) == true, Date().timeIntervalSince(turned) < NSEvent.doubleClickInterval { return }
        turned = Date()
        done(); hub.folded = on
    }
    /// Typing is over: a new name is kept, an empty field goes away.
    private func done() {
        keep(); typing = nil
        if renaming != nil { saveCategory() } else if (newCategory ?? "").isEmpty { closeCategory() }
        if new.isEmpty { under = nil }
    }
    /// The cursor into a field that has just appeared; the window needs the keyboard for that first.
    private func type(in f: Field) {
        hub.typeInTasks()
        let more = !draft.isEmpty && f == .line(turn) || moved
        let start = atStart
        moved = false; atStart = false
        DispatchQueue.main.async { typing = f; if more { DispatchQueue.main.async { hub.tasks.caret(atStart: start) } } }
    }

    /// Folded: the task you're on and the time, or how far today's list is.
    private func strip(_ theme: FocusTheme) -> some View {
        let now = book.tasks.first { $0.id == book.current }, w: CGFloat = 244
        return HStack(spacing: 8) {
            Circle().fill(theme.color(category(now?.category ?? hub.category))).frame(width: 8, height: 8)
            Text(now?.text ?? title).fontWeight(.bold).lineLimit(1)
            Spacer(minLength: 4)
            if hub.clock.active { FocusTime(clock: hub.clock).monospacedDigit().foregroundStyle(theme.accent) }
            else { Text(count).foregroundStyle(.secondary) }
            FocusCorner(hub: hub, symbol: "chevron.down", help: "Unfold") { fold(false) }
        }
        .padding(.leading, 13).padding(.trailing, 5)
        .frame(width: w, height: 34).padding(.top, theme.art == nil ? 0 : 5)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { fold(false) }
        .contextMenu { seeThrough }
        .modifier(FocusPaper(theme: theme, cover: cover(theme), width: w, corner: 13))
    }

    private var title: String { short(category(hub.category)?.name ?? "Today") }
    private func short(_ s: String) -> String { s.count > 15 ? s.prefix(14).trimmingCharacters(in: .whitespaces) + "…" : s }
    private func category(_ id: UUID?) -> StudyCategory? { id.flatMap { i in book.categories.first { $0.id == i } } }
    private var count: String {
        let l = book.list(hub.category, Date())
        return l.isEmpty ? "" : "\(l.filter(\.done).count) of \(l.count)"
    }

    private func sheet(_ theme: FocusTheme) -> some View {
        let list = book.list(hub.category, Date())
        return VStack(alignment: .leading, spacing: 0) {
            header(theme)
            VStack(alignment: .leading, spacing: 0) {
                if newCategory != nil { categoryField(theme) }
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
                    Text(note).font(.system(size: 11.5, weight: .medium, design: .rounded)).foregroundStyle(.secondary).padding(.leading, 40).padding(.bottom, 4)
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
        .contentShape(Rectangle())
        .onTapGesture { done() }
        .modifier(FocusPaper(theme: theme, cover: cover(theme), width: width))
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
            Menu {
                Button("Today") { hub.category = nil }
                ForEach(book.categories) { c in Button(c.name) { hub.category = c.id } }
                Divider()
                Menu("New goal") {
                    Section("Focus every week") { ForEach([2, 5, 8, 10, 15, 20], id: \.self) { n in Button("\(n) hours") { addGoal(.hours, n) } } }
                    Section("Finish") { ForEach([3, 5, 10, 20], id: \.self) { n in Button("\(n) tasks") { addGoal(.tasks, n) } } }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(title).font(.system(size: 18, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: 118, alignment: .leading)
                    Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).opacity(0.5)
                }
                .contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
            .help("Lists and goals")
            tags
            Spacer()
            // always there, so nothing moves when the cursor comes over
            Text(count).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.secondary).monospacedDigit().fixedSize().padding(.trailing, 4)
            HStack(spacing: 0) {
                FocusCorner(hub: hub, symbol: "chevron.up", help: "Fold (or double-click up here)") { fold(true) }
                FocusCorner(hub: hub, symbol: "xmark", help: "Close. Open it again from the Focus tab") { hub.openTasks(false) }
            }
        }
        .frame(height: 34).padding(.leading, 14).padding(.trailing, 7)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { fold(true) }
        .contextMenu { seeThrough }
    }
    private func addGoal(_ k: StudyGoal.Kind, _ n: Int) { hub.change { b, now in b.addGoal(k, n, category: hub.category, now) } }

    /// Where categories are set up. Always there, so it's easy to find.
    private var tags: some View {
        Menu {
            ForEach(book.categories) { c in
                Menu {
                    Button("Rename") { nameCategory(c.name, renaming: c.id) }
                    Menu("Color") {
                        ForEach(FocusTheme.colors.indices, id: \.self) { i in
                            choice(FocusTheme.colorNames[i], i, c.color == i) { hub.change { b, _ in b.editCategory(c.id, color: i) } }
                        }
                    }
                    Divider()
                    Button("Delete", role: .destructive) {
                        if hub.category == c.id { hub.category = nil }
                        hub.change { $0.removeCategory(c.id, $1) }
                    }
                } label: { Label { Text(c.name) } icon: { FocusTheme.dot(c.color) }.labelStyle(.titleAndIcon) }
            }
            if !book.categories.isEmpty { Divider() }
            Button("New category") { nameCategory("") }
        } label: {
            Image(systemName: "tag").font(.system(size: 10, weight: .semibold)).frame(width: 22, height: 22).opacity(0.6).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
        .help("Categories").accessibilityLabel("Categories")
    }
    /// A color to pick in a menu, with a tick when it's the one.
    private func choice(_ name: String, _ color: Int?, _ on: Bool, _ pick: @escaping () -> Void) -> some View {
        Toggle(isOn: Binding(get: { on }, set: { _ in pick() })) { Label { Text(name) } icon: { FocusTheme.dot(color) }.labelStyle(.titleAndIcon) }
    }

    /// Opens the field for a category's name.
    private func nameCategory(_ name: String, renaming id: UUID? = nil, for task: UUID? = nil) {
        done()
        renaming = id; newFor = task; newCategory = name
        type(in: .category)
    }
    private func closeCategory() { newCategory = nil; renaming = nil; newFor = nil }
    private func saveCategory() {
        guard let name = newCategory else { return }
        let old = renaming, task = newFor
        closeCategory()
        hub.change { b, now in
            if let old { b.editCategory(old, name: name) }
            else if let id = b.addCategory(name) { if let task { b.move(task, to: id, now) } else { hub.category = id } }
        }
    }
    private func categoryField(_ theme: FocusTheme) -> some View {
        HStack(spacing: 9) {
            Circle().fill(FocusTheme.colors[(category(renaming)?.color ?? book.categories.count) % FocusTheme.colors.count]).frame(width: 9, height: 9).frame(width: 17)
            TextField("Category name", text: Binding(get: { newCategory ?? "" }, set: { if newCategory != nil { newCategory = $0 } }))
                .textFieldStyle(.plain).focused($typing, equals: .category)
                .onSubmit { saveCategory(); typing = nil }
                .onExitCommand { closeCategory(); typing = nil }
                .onAppear { type(in: .category) }
        }
        .frame(height: 30).padding(.horizontal, 14)
    }

    /// While you type a new task: the category it goes in. Always takes its place, so the field keeps its width.
    private func newTaskDot(_ theme: FocusTheme) -> some View {
        let c = category(hub.newIn)
        return Menu {
            ForEach(book.categories) { c in choice(c.name, c.color, hub.newIn == c.id) { hub.newIn = c.id } }
            Divider()
            choice("None", nil, category(hub.newIn) == nil) { hub.newIn = nil }
        } label: {
            Circle().strokeBorder(theme.ink.opacity(c == nil ? 0.35 : 0), lineWidth: 1.2).background(Circle().fill(c == nil ? .clear : theme.color(c)))
                .frame(width: 11, height: 11).frame(width: 22, height: 22).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
        .help(c.map { "Goes in \($0.name)" } ?? "Pick a category").accessibilityLabel("Category for the new task")
        .opacity(typing == .task ? 1 : 0).allowsHitTesting(typing == .task).padding(.trailing, -6)
    }

    /// With the cursor on a task: its category, to change it. It sits in the empty space after the text, so nothing moves;
    /// a long text fades out before it, but not on the task you're on, which has the time there.
    private func categoryChip(_ t: StudyTask, _ theme: FocusTheme, _ room: CGFloat) -> some View {
        let c = category(t.category), name = short(c?.name ?? "Category")
        let needs = (name as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .semibold)]).width.rounded(.up) + 12
        let fits = needs <= room, over = max(0, needs - room - 9)       // 9: the gap after the text
        return Group {
            if fits || !(book.current == t.id && hub.clock.active) {
                Menu {
                    ForEach(book.categories) { c in choice(c.name, c.color, t.category == c.id) { hub.change { $0.move(t.id, to: c.id, $1) } } }
                    choice("None", nil, c == nil) { hub.change { $0.move(t.id, to: nil, $1) } }
                    Divider()
                    Button("New category") { nameCategory("", for: t.id) }
                } label: {
                    Text(name).font(.system(size: 11.5, weight: .semibold, design: .rounded)).lineLimit(1)
                        .foregroundStyle(theme.ink.opacity(c == nil ? 0.4 : 0.65)).fixedSize().padding(.horizontal, 4).frame(height: 22).contentShape(Rectangle())
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                .help("Change its category")
                .onAppear { covered = Covered(task: t.id, width: over) }
                .onChange(of: over) { covered = Covered(task: t.id, width: $0) }
                .onDisappear { if covered?.task == t.id { covered = nil } }
            }
        }
        .frame(width: room, height: 22, alignment: .trailing)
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
        dragBy = g.translation.height + places.lead
        d.move(g.translation.width, g.translation.height)
        if d != drag { withAnimation(still ? nil : .easeOut(duration: 0.15)) { drag = d } }
    }

    /// The new order puts everything where it has already slid to, so only what you held still moves. What went into a task
    /// goes to its end, and the others close up.
    private func letGo() {
        places.picked = nil
        guard let d = drag else { return }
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
            tick(t.done, theme.color(category(t.category)), 17, t.text) { hub.change { $0.toggle(t.id, $1) } }
            if editing == t.id { editor(t.id).layoutPriority(1) }
            else {
                Text(t.text).fontWeight(now ? .heavy : .medium).lineLimit(2)
                    .strikethrough(t.done).opacity(t.done ? 0.5 : 1)
                    .mask {                     // fades out before the category, when that needs some of its room
                        let w = covered?.task == t.id ? covered?.width ?? 0 : 0
                        HStack(spacing: 0) {
                            Rectangle()
                            if w > 0 {
                                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 22)
                                Color.clear.frame(width: w)
                            }
                        }
                        .padding(.vertical, -4).padding(.leading, -4)
                    }
                    .layoutPriority(1)          // all the room there is, before the empty space gets any
                    .onTapGesture { if !t.done { edit(t.id, t.text) } }
            }
            Spacer(minLength: 4).frame(height: 22).overlay {
                if hub.pointedTask == t.id && hub.category == nil && !t.done && drag == nil && editing != t.id {
                    GeometryReader { g in categoryChip(t, theme, g.size.width) }
                }
            }
            // always there, so the text keeps its lines when the cursor comes over; held and moved in, the text needs its room
            if !t.done && !(held.contains(t.id) && shift.width > 0) {
                let on = now && hub.clock.running && !hub.clock.resting
                FocusIcon(symbol: on ? "pause.fill" : "play.fill", help: on ? "Pause" : "Focus on this", size: 9) { hub.work(on: t) }
                    .opacity(hub.pointed ? 1 : 0).allowsHitTesting(hub.pointed)
            }
            if now && hub.clock.active && !hub.clock.resting {
                FocusTime(clock: hub.clock).fontWeight(.heavy).monospacedDigit().foregroundStyle(theme.accent).fixedSize()
            } else if let d = t.due, !t.done {
                Text(due(d)).font(.system(size: 11.5, weight: .bold, design: .rounded)).fixedSize()
                    .foregroundStyle(late(d) ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.secondary))
            }
        }
        .frame(minHeight: 29).padding(.leading, 14).padding(.trailing, 14)
        .background(GeometryReader { g in
            Color.clear.onAppear { hub.rowAreas[t.id] = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.rowAreas[t.id] = $0 }
                .onDisappear { hub.rowAreas[t.id] = nil }
        })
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
            tick(s.done, theme.color(category(t.category)), 15, s.text) { hub.change { b, _ in b.toggleStep(t.id, s.id) } }
            if editing == s.id { editor(s.id) }
            else {
                Text(s.text).font(.system(size: 12.5, weight: .medium, design: .rounded)).lineLimit(2)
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
        .font(.system(size: sub ? 12.5 : 13, weight: .medium, design: .rounded))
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
                if on {
                    Circle().fill(color)
                    Image(systemName: "checkmark").font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(.white)
                } else { Circle().strokeBorder(color, lineWidth: 1.7) }
            }
            .frame(width: size, height: size).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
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
    private func name(_ g: StudyGoal) -> String { g.name.isEmpty ? category(g.category).map { $0.name + " goal" } ?? "Goal" : g.name }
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
                FocusTime(clock: clock).font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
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
        .buttonStyle(.plain).help(help)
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
        .buttonStyle(.plain)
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
                        FocusBar(part: c.seconds / most, color: c.category.map { FocusTheme.colors[$0.color % FocusTheme.colors.count] } ?? .secondary, back: .clear, height: 8)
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
                    .buttonStyle(.plain).help(p.title).accessibilityLabel(p.title).accessibilityAddTraits(on ? .isSelected : [])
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
