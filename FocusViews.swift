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
    static let colors = [Look.pair(0x148f5b, 0x2ba56c), Look.pair(0xf0609a, 0xe8709f), Look.pair(0x2f80d8, 0x4a8fe0),
                         Look.pair(0xb98300, 0xc79224), Look.pair(0x8a5cd6, 0xa07be5), Look.pair(0xc2552d, 0xd9713f)]
}

/// The paper behind the timer and the tasks: see-through until you point at it, with the season along the top.
private struct FocusPaper: ViewModifier {
    let theme: FocusTheme
    let solid: Bool
    let width: CGFloat
    var corner: CGFloat = 16
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        content
            .foregroundStyle(theme.ink, theme.ink.opacity(0.6))
            .tint(theme.accent)
            .background(shape.fill(theme.paper).opacity(solid || plainGlass ? 0.97 : 0.62).animation(.easeOut(duration: 0.18), value: solid))
            .background { if !plainGlass { PopoverMaterial(cornerRadius: corner) } }
            .overlay(alignment: .top) { if let p = picture, p.rise == 0 { art(p.image).frame(maxHeight: .infinity, alignment: .top).clipShape(shape) } }
            .overlay(shape.strokeBorder(theme.ink.opacity(0.1), lineWidth: 0.75))
            .overlay(alignment: .top) { if let p = picture, p.rise > 0 { art(p.image).offset(y: -2 * CGFloat(p.rise)) } }
            .shadow(color: .black.opacity(plainGlass ? 0 : 0.2), radius: 9, y: 4)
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

// MARK: - The small timer

struct FocusPillView: View {
    @ObservedObject var hub: FocusHub
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark), clock = hub.clock, width: CGFloat = hub.wide ? 144 : 124
        HStack(spacing: 7) {
            Image(nsImage: hub.badge.image).interpolation(.none)
            FocusTime(clock: clock).font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            FocusIcon(symbol: clock.running ? "pause.fill" : "play.fill", help: clock.running ? "Pause" : clock.waiting ? "Start the next round" : "Carry on") { hub.playPause() }
        }
        .padding(.leading, 11).padding(.trailing, 6)
        .frame(width: width, height: 38)
        .padding(.top, theme.art == nil ? 0 : 4)
        .modifier(FocusPaper(theme: theme, solid: true, width: width, corner: 13))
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
    @State private var editing: UUID?               // a task or a step
    @State private var draft = ""
    @State private var stepFor: UUID?
    @State private var dragged: UUID?               // the task on its way to another place in the list
    @State private var dragBy: CGFloat = 0
    @State private var drop: Drop?
    @State private var places = Places()
    @FocusState private var typing: Field?
    private enum Field: Hashable { case task, category, step, edit(UUID) }
    private struct Drop: Equatable { let above: UUID?, y: CGFloat }
    /// Where each task is in the list. Not something to redraw for.
    private final class Places { var at: [UUID: CGRect] = [:] }
    private struct PlaceKey: PreferenceKey {
        static let defaultValue: [UUID: CGRect] = [:]
        static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) { value.merge(nextValue()) { $1 } }
    }
    private let width: CGFloat = 286
    private var book: StudyBook { hub.book }
    private var solid: Bool { hub.pointed || typing != nil }

    var body: some View {
        let theme = FocusTheme(dark: scheme == .dark)
        Group {
            if hub.folded { strip(theme) } else { sheet(theme) }
        }
        .font(.system(size: 13, weight: .medium, design: .rounded))
        .onChange(of: hub.left) { _ in done() }
        .onChange(of: typing) { [typing] now in
            // clicking elsewhere keeps what you typed
            if case .edit = typing, now != typing { keep() }
        }
    }

    private func fold(_ on: Bool) { done(); hub.folded = on }
    /// Typing is over: a new name is kept, an empty field goes away.
    private func done() {
        keep(); typing = nil
        if (newCategory ?? "").isEmpty { newCategory = nil }
        if draft.isEmpty { stepFor = nil }
    }
    /// The cursor into a field that has just appeared; the window needs the keyboard for that first.
    private func type(in f: Field) { hub.typeInTasks(); DispatchQueue.main.async { typing = f } }

    /// Folded: the task you're on and the time, or how far today's list is.
    private func strip(_ theme: FocusTheme) -> some View {
        let now = book.tasks.first { $0.id == book.current }, w: CGFloat = 244
        return HStack(spacing: 8) {
            Circle().fill(theme.color(category(now?.category ?? hub.category))).frame(width: 8, height: 8)
            Text(now?.text ?? title).fontWeight(.bold).lineLimit(1)
            Spacer(minLength: 4)
            if hub.clock.active { FocusTime(clock: hub.clock).monospacedDigit().foregroundStyle(theme.accent) }
            else { Text(count).foregroundStyle(.secondary) }
            FocusIcon(symbol: "chevron.down", help: "Unfold", size: 9) { fold(false) }
        }
        .padding(.leading, 13).padding(.trailing, 6)
        .frame(width: w, height: 34).padding(.top, theme.art == nil ? 0 : 5)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { fold(false) }
        .modifier(FocusPaper(theme: theme, solid: solid, width: w, corner: 13))
    }

    private var title: String { category(hub.category)?.name ?? "Today" }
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
                    ScrollView { rows(list, theme) }.frame(height: 330).scrollIndicators(.never)
                } else { rows(list, theme) }
                HStack(spacing: 9) {
                    Image(systemName: "plus").font(.system(size: 12, weight: .medium)).frame(width: 17).opacity(0.45)
                    TextField("New task", text: $new).textFieldStyle(.plain).focused($typing, equals: .task)
                        .onSubmit { let t = new; new = ""; hub.change { b, _ in b.add(t, category: hub.category) }; typing = .task }
                }
                .frame(minHeight: 30).padding(.horizontal, 14)
            }
            .background(GeometryReader { g in
                Color.clear.onAppear { hub.listArea = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { hub.listArea = $0 }
            })
            foot(theme)
        }
        .padding(.top, theme.art == nil ? 8 : 20).padding(.bottom, 13)
        .frame(width: width)
        .contentShape(Rectangle())
        .onTapGesture { done() }
        .modifier(FocusPaper(theme: theme, solid: solid, width: width))
    }

    private func header(_ theme: FocusTheme) -> some View {
        HStack(spacing: 2) {
            Menu {
                Button("Today") { hub.category = nil }
                ForEach(book.categories) { c in Button(c.name) { hub.category = c.id } }
                Divider()
                Button("New category") { newCategory = "" }
                Menu("New goal") {
                    Section("Focus every week") { ForEach([2, 5, 8, 10, 15, 20], id: \.self) { n in Button("\(n) hours") { addGoal(.hours, n) } } }
                    Section("Finish") { ForEach([3, 5, 10, 20], id: \.self) { n in Button("\(n) tasks") { addGoal(.tasks, n) } } }
                }
                if let c = category(hub.category) {
                    Divider()
                    Button("Delete \(c.name)", role: .destructive) { hub.category = nil; hub.change { $0.removeCategory(c.id, $1) } }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(title).font(.system(size: 18, weight: .heavy, design: .rounded)).lineLimit(1)
                    Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).opacity(0.5)
                }
                .contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
            .help("Categories and goals")
            Spacer()
            // both always there, so nothing moves when the cursor comes over
            ZStack(alignment: .trailing) {
                Text(count).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.secondary).monospacedDigit()
                    .padding(.trailing, 6).opacity(hub.pointed ? 0 : 1)
                HStack(spacing: 2) {
                    FocusIcon(symbol: "chevron.up", help: "Fold (or double-click up here)", size: 10) { fold(true) }
                    FocusIcon(symbol: "xmark", help: "Close. Open it again from the Focus tab", size: 10) { hub.openTasks(false) }
                }
                .opacity(hub.pointed ? 1 : 0).allowsHitTesting(hub.pointed)
            }
        }
        .frame(height: 34).padding(.leading, 14).padding(.trailing, 8)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { fold(true) }
    }
    private func addGoal(_ k: StudyGoal.Kind, _ n: Int) { hub.change { b, now in b.addGoal(k, n, category: hub.category, now) } }

    private func categoryField(_ theme: FocusTheme) -> some View {
        HStack(spacing: 9) {
            Circle().fill(FocusTheme.colors[book.categories.count % FocusTheme.colors.count]).frame(width: 9, height: 9).frame(width: 17)
            TextField("Category name", text: Binding(get: { newCategory ?? "" }, set: { newCategory = $0 }))
                .textFieldStyle(.plain).focused($typing, equals: .category)
                .onSubmit {
                    let name = newCategory ?? ""
                    newCategory = nil; typing = nil
                    hub.change { b, _ in if let id = b.addCategory(name) { hub.category = id } }
                }
                .onExitCommand { newCategory = nil; typing = nil }
                .onAppear { type(in: .category) }
        }
        .frame(height: 30).padding(.horizontal, 14)
    }

    private func rows(_ list: [StudyTask], _ theme: FocusTheme) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(list) { t in
                VStack(alignment: .leading, spacing: 0) {
                    row(t, theme)
                    if !t.done {
                        ForEach(t.steps) { s in step(t, s, theme) }
                        if stepFor == t.id { stepField(t) }
                    }
                }
                .background(GeometryReader { g in Color.clear.preference(key: PlaceKey.self, value: [t.id: g.frame(in: .named("tasks"))]) })
                .contentShape(Rectangle())
                // solid while it's dragged, or its text runs into the task under it
                .background { if dragged == t.id { RoundedRectangle(cornerRadius: 8).fill(theme.paper).shadow(color: .black.opacity(0.25), radius: 4, y: 1).padding(.horizontal, 6) } }
                .offset(y: dragged == t.id ? dragBy : 0).zIndex(dragged == t.id ? 1 : 0)
                .gesture(editing == nil ? DragGesture(minimumDistance: 4, coordinateSpace: .named("tasks"))
                    .onChanged { g in dragged = t.id; dragBy = g.translation.height; drop = spot(for: t, in: list, at: g.location.y) }
                    .onEnded { _ in
                        let to = drop
                        dragged = nil; dragBy = 0; drop = nil
                        if let to { hub.change { b, _ in b.reorder(t.id, before: to.above) } }
                    } : nil)
            }
        }
        .coordinateSpace(name: "tasks")
        .onPreferenceChange(PlaceKey.self) { [places] in places.at = $0 }
        .overlay(alignment: .top) {
            if let drop { Capsule().fill(theme.accent).frame(height: 2).padding(.horizontal, 14).offset(y: drop.y - 1).allowsHitTesting(false) }
        }
    }

    /// Where a task you're dragging would go: above the first one whose middle is under the cursor. Nil when it's there already.
    private func spot(for t: StudyTask, in list: [StudyTask], at y: CGFloat) -> Drop? {
        let others = list.filter { $0.id != t.id }, from = list.firstIndex { $0.id == t.id } ?? 0
        let to = others.firstIndex { (places.at[$0.id]?.midY ?? 0) > y } ?? others.count
        guard to != from else { return nil }
        return Drop(above: to < others.count ? others[to].id : nil,
                    y: to < others.count ? places.at[others[to].id]?.minY ?? 0 : others.last.flatMap { places.at[$0.id]?.maxY } ?? 0)
    }

    private func row(_ t: StudyTask, _ theme: FocusTheme) -> some View {
        let now = book.current == t.id
        return HStack(spacing: 9) {
            tick(t.done, theme.color(category(t.category)), 17, t.text) { hub.change { $0.toggle(t.id, $1) } }
            if editing == t.id { editor(t.id) }
            else {
                Text(t.text).fontWeight(now ? .heavy : .medium).lineLimit(2)
                    .strikethrough(t.done).opacity(t.done ? 0.5 : 1)
                    .onTapGesture { if !t.done { edit(t.id, t.text) } }
            }
            Spacer(minLength: 4)
            if !t.done {        // always there, so the text keeps its lines when the cursor comes over
                let on = now && hub.clock.running && !hub.clock.resting
                FocusIcon(symbol: on ? "pause.fill" : "play.fill", help: on ? "Pause" : "Focus on this", size: 9) { hub.work(on: t) }
                    .opacity(hub.pointed ? 1 : 0).allowsHitTesting(hub.pointed)
            }
            if now && hub.clock.active && !hub.clock.resting {
                FocusTime(clock: hub.clock).fontWeight(.heavy).monospacedDigit().foregroundStyle(theme.accent)
            } else if let d = t.due, !t.done {
                Text(due(d)).font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(late(d) ? AnyShapeStyle(theme.accent) : AnyShapeStyle(.secondary))
            }
        }
        .frame(minHeight: 29).padding(.leading, 14).padding(.trailing, 14)
        .contentShape(Rectangle())
        .contextMenu {
            if !t.done {
                Button("Add a subtask") { keep(); draft = ""; stepFor = t.id }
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
        .contextMenu { Button("Delete", role: .destructive) { hub.change { b, _ in b.renameStep(t.id, s.id, "") } } }
    }

    private func stepField(_ t: StudyTask) -> some View {
        HStack(spacing: 9) {
            Image(systemName: "plus").font(.system(size: 10, weight: .medium)).frame(width: 15).opacity(0.45)
            TextField("Subtask", text: $draft).textFieldStyle(.plain).focused($typing, equals: .step)
                .onSubmit {
                    let text = draft
                    draft = ""
                    if text.isEmpty { stepFor = nil; typing = nil } else { hub.change { b, _ in b.addStep(t.id, text) }; typing = .step }
                }
                .onExitCommand { stepFor = nil; draft = ""; typing = nil }
                .onAppear { type(in: .step) }
        }
        .font(.system(size: 12.5, weight: .medium, design: .rounded))
        .frame(height: 26).padding(.leading, 38).padding(.trailing, 14)
    }

    private func edit(_ id: UUID, _ text: String) { keep(); stepFor = nil; draft = text; editing = id }
    /// Saves the name being typed, whichever task or subtask it's for.
    private func keep() {
        guard let id = editing else { return }
        editing = nil
        let text = draft
        draft = ""
        if book.tasks.contains(where: { $0.id == id }) { hub.change { b, _ in b.rename(id, text) } }
        else if let t = book.tasks.first(where: { $0.steps.contains { $0.id == id } }) { hub.change { b, _ in b.renameStep(t.id, id, text) } }
    }
    /// The text itself as a field; Return or a click elsewhere keeps what you typed, Escape doesn't.
    private func editor(_ id: UUID) -> some View {
        TextField("", text: $draft).textFieldStyle(.plain).focused($typing, equals: .edit(id))
            .onAppear { type(in: .edit(id)) }
            .onSubmit { done() }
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

    /// Your goals here, and today's focus as one thin line.
    @ViewBuilder
    private func foot(_ theme: FocusTheme) -> some View {
        let now = Date(), goals = book.goals.filter { hub.category == nil || $0.category == hub.category }
        VStack(spacing: 9) {
            ForEach(goals) { g in
                let p = book.progress(g, now)
                VStack(spacing: 4) {
                    HStack {
                        Text(name(g)).lineLimit(1)
                        Spacer()
                        Text(g.kind == .hours ? StudyBook.text(p.done) : "\(g.finished)").foregroundStyle(.secondary).monospacedDigit()
                    }
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    FocusBar(part: p.done / p.of, color: theme.color(category(g.category)), back: theme.faint)
                }
                .contentShape(Rectangle())
                .contextMenu { Button("Delete goal", role: .destructive) { hub.change { b, _ in b.removeGoal(g.id) } } }
            }
            if hub.category == nil {
                let s = book.seconds(on: now, nil, now)
                FocusBar(part: s / Double(book.dayGoal * 60), color: theme.accent, back: theme.faint)
                    .help("\(StudyBook.text(s)) of \(StudyBook.text(Double(book.dayGoal * 60))) today")
            }
        }
        .padding(.horizontal, 14).padding(.top, goals.isEmpty && hub.category != nil ? 0 : 10)
    }
    private func name(_ g: StudyGoal) -> String {
        if !g.name.isEmpty { return g.name }
        let what = hub.category == nil ? category(g.category).map { $0.name + ": " } ?? "" : ""
        return what + (g.kind == .hours ? "\(g.target)h a week" : "\(g.target) tasks")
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
                HStack(spacing: 7) {
                    if clock.active && !clock.resting { Button("Take a break") { hub.skip() }.buttonStyle(Pill()) }
                    Spacer()
                    Text("Break: 1/\(clock.share) of your focus").foregroundStyle(.secondary)
                    control("minus", 10) { hub.change { b, now in b.set(now) { $0.setShare(clock.share + 1) } } }.help("Shorter breaks")
                    control("plus", 10) { hub.change { b, now in b.set(now) { $0.setShare(clock.share - 1) } } }.help("Longer breaks")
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
        }
    }
}
