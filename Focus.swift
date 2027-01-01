// The Focus tab's timer and tasks while the app runs: keeps the book (StudyBook), wakes up once when a round or a break
// ends, and holds the two things on screen: the small timer on your pet, only while it's on, and the tasks window.

import Combine
import SwiftUI
import WidgetKit

/// What you press in one of the tasks window's fields that means something in a list: Tab or Command ], and back again; a
/// paste, with what puts plain text in the field; and Command Z, with what that does in the field. And the mouse button
/// anywhere in the window: down, and up once whatever was clicked knows.
enum FocusKey { case over, twice(CGPoint), deeper, out, front, paste(String, (String) -> Void), undo(() -> Void), down(CGPoint), up }

final class FocusHub: ObservableObject {
    unowned let world: World
    @Published private(set) var book: StudyBook
    @Published var category: UUID?                      // the one the tasks window shows; nil: all of them
    @Published var newIn: UUID?                         // the category a new task goes in while all of them show: the last one you picked
    /// Whether the tasks window is folded: not something the whole list is drawn again for.
    final class Folding: ObservableObject { @Published fileprivate(set) var on = false; fileprivate var turned = Date.distantPast }
    let folding = Folding()
    var folded: Bool {
        get { folding.on }
        set { folding.on = newValue; if live { world.defaults.set(newValue, forKey: "focusFolded") } }
    }
    /// Whether you see what's behind the tasks window while you aren't using it.
    @Published var seeThrough: Bool { didSet { if live { world.defaults.set(seeThrough, forKey: "focusSeeThrough") }; world.ui.refresh() } }
    /// The button for that: you see what it does at once, and only after the cursor left it's solid under it again.
    func switchSeeThrough() { seeThrough.toggle(); peeking = seeThrough }
    @Published private(set) var peeking = false
    @Published var petsToo: Bool { didSet { if live { world.defaults.set(petsToo, forKey: "focusPets") }; reading = false; petsRead() } }
    @Published var paint: FocusPaint { didSet { if live { world.defaults.set(paint.rawValue, forKey: "focusWidgetColor") }; tellWidget(Date()) } }
    /// Whether the season widget goes with the time of year; if not, it's plain.
    @Published var follows: Bool { didSet { if live { world.defaults.set(follows, forKey: "focusWidgetFollows") }; tellWidget(Date()) } }
    @Published private(set) var worn = Look.season      // whose look the timer and the tasks have on; nil: the plain one
    var scenery: Season?                                // a season to try, for a picture
    @Published var pointed = false                      // the cursor is on the tasks window
    @Published private(set) var pointedDot: UUID?       // and on this category's dot
    var dotAreas: [UUID: CGRect] = [:]                  // where those are in the window
    static let addDot = UUID()                          // the + after them
    static let seeDot = UUID()                          // and the see-through button, which has a name like them
    @Published private(set) var left = 0                // goes up when you click into another app: typing in the tasks ends
    var listArea = CGRect.null                          // where the tasks are in their window: dragging there moves a task, not the window
    var buttonAreas: [String: CGRect] = [:]             // its arrow and cross: a press there is always a click
    let keys = PassthroughSubject<FocusKey, Never>()
    private(set) var pasted: [UUID] = []                // the list you just pasted, for Command Z; anything else you do ends that
    private var live = false                            // the app is running, not just drawing a picture of itself
    private var alarm: Timer?
    private static let patience = 15 * 60.0             // how long the timer stays when the next round isn't started
    private var reading = false                         // the pets were sat down for the round that's on
    private let pill = FloatingCard()
    private var pillWide: Bool?                         // the width it's up in; nil: it's not up
    private var pillAt = CGPoint.zero, pillMoved = 0.0, pillMoving = false
    private(set) lazy var tasks = FocusPanel(name: "focusTasks", hover: { [weak self] in self?.point(at: $0) },
                                        left: { [weak self] in self?.left += 1 },
                                        grip: { [weak self] at in
                                            self.map { h in !h.buttonAreas.values.contains { $0.contains(at) } && h.dot(at: at) == nil && (h.folded || !h.listArea.contains(at)) } ?? true
                                        },
                                        key: { [weak self] in self?.pressed($0) }) { [unowned self] in AnyView(FocusTasksView(hub: self)) }

    var clock: StudyClock { book.clock }

    init(world: World) {
        self.world = world
        let d = world.defaults
        book = d.data(forKey: "focusBook").flatMap { try? JSONDecoder().decode(StudyBook.self, from: $0) } ?? StudyBook()
        folding.on = d.bool(forKey: "focusFolded")
        seeThrough = d.object(forKey: "focusSeeThrough") as? Bool ?? true
        follows = d.object(forKey: "focusWidgetFollows") as? Bool ?? true
        paint = d.string(forKey: "focusWidgetColor").flatMap(FocusPaint.init) ?? .app
        petsToo = d.object(forKey: "focusPets") as? Bool ?? true
    }

    /// Called once the app is up: picks up a timer that was running when it closed.
    func start() {
        live = true
        // a round that was left paused or waiting a while ago isn't something you started now, so nothing shows up for it
        let last = world.defaults.object(forKey: "focusChanged") as? Date ?? .distantPast
        change { b, now in
            b.clean(now)
            if b.clock.active && !b.clock.running && now.timeIntervalSince(last) > Self.patience { b.stop(now) }
        }
        if !clock.active { world.defaults.set(false, forKey: "focusTasksOpen") }        // they come and go with the timer
        if world.defaults.bool(forKey: "focusTasksOpen") { tasks.show() }
        let nc = NSWorkspace.shared.notificationCenter
        // a flow has no end, so it doesn't count the night your Mac slept through
        nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            if let self, self.clock.kind == .flow, self.clock.running, !self.clock.resting { self.change { $0.pause($1) } }
        }
        nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.change { _, _ in }
        }
    }

    // MARK: Changes

    /// Every change goes through here: it's saved, the next wake-up is set, and the pets and the windows follow.
    func change(_ edit: (inout StudyBook, Date) -> Void) {
        let now = Date(), was = clock.active
        pasted = []
        var b = book
        let ended = b.advance(now)
        edit(&b, now)
        if b != book { book = b }
        guard live else { return }
        if let data = try? JSONEncoder().encode(b) { world.defaults.set(data, forKey: "focusBook") }
        world.defaults.set(now, forKey: "focusChanged")
        tellWidget(now)
        alarm?.invalidate()
        // the end of this round or break; or, with the next round waiting for you, the moment to stop waiting
        alarm = (clock.waiting ? now.addingTimeInterval(Self.patience) : clock.ends).map { end in
            let t = Timer(fire: end, interval: 0, repeats: false) { [weak self] _ in self?.change { b, now in if b.clock.waiting && now >= end { b.stop(now) } } }
            t.tolerance = 0.2
            RunLoop.main.add(t, forMode: .common)
            return t
        }
        if ended != nil { world.synth.play("chime") }
        petsRead()
        // the tasks window comes with the timer when you start, and both go when you stop
        if clock.active != was { world.defaults.set(clock.active, forKey: "focusTasksOpen") }
        show()
        world.ui.refresh()
    }
    func playPause() { change { b, now in b.clock.running ? b.pause(now) : b.play(now) } }
    func paste(_ list: [StudyBook.Pasted.Item], category: UUID?, at place: StudyBook.Place) {
        var ids: [UUID] = []
        change { b, now in ids = b.add(list, category: category, at: place, now) }
        pasted = ids
    }
    func unpaste() { let ids = pasted; change { $0.takeBack(ids, $1) } }
    func stop() { change { $0.stop($1) } }
    func skip() { change { $0.skip($1) } }
    /// Work on this task; the timer starts too if it isn't on. Pressed on the task it's already on: pause.
    func work(on t: StudyTask) {
        change { b, now in
            if b.current == t.id && b.clock.running && !b.clock.resting { b.pause(now); return }
            b.work(on: t.id, now)
            if !b.clock.resting { b.play(now) }
        }
    }

    /// Tasks and hours to look at in a picture. Only for a hub that isn't live, so nothing is saved.
    func showExample(_ resting: Bool = false) {
        guard !live else { return }
        var b = StudyBook()
        let now = Date(), bio = b.addCategory("Biology"), eng = b.addCategory("English"), math = b.addCategory("Math")
        for (i, m) in [130, 45, 185, 90, 190, 140, 75].enumerated() {
            let from = now.addingTimeInterval(Double(i - 6) * 86400 - Double(m + 30) * 60)
            let t = b.add("x", category: [bio, eng, math][i % 3])!
            b.choose(.flow, from); b.work(on: t, from); b.play(from); b.stop(from.addingTimeInterval(Double(m) * 60)); b.remove(t, now)
        }
        b.choose(.pomodoro, now)
        let w = b.add("Biology worksheet", category: bio)!
        b.addStep(w, "Read the chapter"); b.addStep(w, "Questions 1 to 6"); b.toggleStep(w, b.tasks[0].steps[0].id)
        b.add("Essay outline", category: eng)
        b.add("Practice test", category: math, due: StudyBook.calendar.date(byAdding: .day, value: 2, to: StudyBook.calendar.startOfDay(for: now)))
        b.toggle(b.add("Learn new words", category: eng)!, now)
        b.addGoal(.hours, 8, category: bio, now)
        b.work(on: w, now); b.play(now.addingTimeInterval(-378))
        if resting { b.skip(now) }
        book = b
    }

    // MARK: The Mac widget

    /// What the widget shows, in today's look.
    func glance(_ now: Date) -> FocusGlance {
        let c = clock, ends = c.ends, today = book.seconds(on: now, nil, now), list = book.list(nil, now)
        func minutes(_ s: Double) -> Int { Int(s / 60) * 60 }       // whole ones, so the file only changes when the widget does
        var g = FocusGlance()
        g.kind = c.kind.rawValue; g.phase = c.phase.rawValue
        g.running = c.running; g.active = c.active
        g.ends = ends; g.beat = c.beat
        g.shown = c.running ? 0 : c.shown(now); g.length = c.length
        g.task = book.tasks.first { $0.id == book.current }?.text
        g.tasks = list.prefix(4).map { t in
            .init(text: t.text, done: t.done, color: book.categories.first { $0.id == t.category }?.color)
        }
        g.count = list.count; g.done = list.filter(\.done).count
        g.day = StudyBook.calendar.startOfDay(for: now)
        g.today = minutes(today)
        g.todayAtEnd = minutes(today + (c.resting ? 0 : ends.map { max(0, $0.timeIntervalSince(now)) } ?? 0))
        g.goal = book.dayGoal
        g.light = paint.colors ?? FocusTheme(dark: false).colors; g.dark = paint.colors ?? FocusTheme(dark: true).colors
        if let p = posing ?? world.pet.map({ ($0.species, $0.outfit.today) }) {
            g.pet = picture("\(p.species) \(p.outfit)") { readingPicture(p.species, p.outfit, makePalette(p.species.colors)) }
        }
        if let s = scenery ?? (follows ? Look.season : nil), let look = Look.all[s] {
            g.season = .init(light: side(s, look, false), dark: side(s, look, true))
        }
        shown = Looks(world)
        return g
    }

    /// A season's look for its widget. The art is a little wider than a widget and held to the right, as those differ by Mac.
    private func side(_ s: Season, _ look: Look, _ dark: Bool) -> FocusGlance.Scene.Side {
        let year = Look.newYearsYear(Date())
        func art(_ wide: Bool) -> FocusGlance.Scene.Art {
            var room = 0
            func part(_ foot: Bool) -> String? {
                let what = "\(s) \(s == .newYear ? year : 0) \(dark) \(wide) \(foot)"
                let name = picture(what, room: { room = $0 }) {
                    var a = (foot ? look.foot : look.top)(wide ? 182 : 159, dark)
                    if wide && foot {
                        // out from behind your pet
                        if s == .summer { a = .beach(182, .of(dark), boat: 62) }
                        if s == .hanukkah { a = .menorah(182, .of(dark), plate: 58) }
                    }
                    if !wide {
                        // how the art falls in the little square: these three have something cut in half otherwise
                        let end = foot ? [.lunarNewYear: 151, .hanukkah: 156][s] ?? 159 : 159
                        a = a.part(end - 90, 90, less: foot && s == .hanukkah ? 4 : 0)
                        if foot && s == .newYear { for y in 0..<min(24, a.h) { for x in 0..<15 { a.clear(x, y) } } }
                    }
                    return (a.image.cgImage(forProposedRect: nil, context: nil, hints: nil), foot ? a.room(wide) : 0)
                }
                return name
            }
            let top = part(false), foot = part(true)
            return .init(top: top, foot: foot, room: room)
        }
        return .init(sky: look.sky(dark).map { .init(color: $0.0 << 8 | 255, at: Double($0.1)) }, ink: FocusTheme.rgba(look.ink, dark), small: art(false), wide: art(true))
    }

    /// Another pet than yours, for a picture.
    var posing: (species: Species, outfit: Outfit)?

    /// What else the widget shows besides the book, to notice when it changes.
    private struct Looks: Equatable {
        let pet: Species?, outfit: Outfit?, menu: Season?, year = Look.newYearsYear(Date())
        init(_ w: World) { pet = w.pet?.species; outfit = w.pet?.outfit.today; menu = Look.season }
    }
    private var shown: Looks?
    /// Called when anything is saved, which is also every half a minute: another pet, outfit or season goes to the widget,
    /// and the windows that are open change with the season, or when seasonal looks go on or off.
    func looked() {
        if worn != Look.season { worn = Look.season }
        if live && shown != Looks(world) { tellWidget(Date()) }
    }

    /// The pictures drawn so far, by what's on them.
    private var pictures: [String: (name: String, image: CGImage, room: Int)] = [:]
    func picture(named n: String) -> CGImage? { pictures.values.first { $0.name == n }?.image }
    /// The name of a picture, drawn the first time it's asked for. It's made from the picture itself, so a new one never
    /// goes by the name of one the widget already has.
    private func picture(_ what: String, _ draw: () -> CGImage?) -> String? { picture(what, room: { _ in }) { (draw(), 0) } }
    private func picture(_ what: String, room: (Int) -> Void, _ draw: () -> (CGImage?, Int)) -> String? {
        if let p = pictures[what] { room(p.room); return p.name }
        let (image, free) = draw()
        room(free)
        guard let i = image, let bytes = i.dataProvider?.data as Data? else { return nil }
        let sum = bytes.reduce(14695981039346656037 as UInt64) { ($0 ^ UInt64($1)) &* 1099511628211 } ^ UInt64(i.width)
        let name = Self.prefix + String(sum, radix: 36) + ".png"
        pictures[what] = (name, i, free)
        return name
    }
    private static let prefix = "focus-widget-"

    /// Writes that down and has the widget look again, if anything it shows changed. Copies of the app under another
    /// name (tests) leave the real one's widget alone.
    private func tellWidget(_ now: Date) {
        guard live, Bundle.main.bundleIdentifier == "local.honk.desktopgoose" else { return }
        writeWidget(now, FocusGlance.home) { WidgetCenter.shared.reloadAllTimelines() }
    }
    func writeWidget(_ now: Date, _ home: URL, _ changed: () -> Void) {
        let coder = JSONEncoder(), files = FileManager.default
        coder.outputFormatting = .sortedKeys
        let folder = home.appendingPathComponent(FocusGlance.folder), file = home.appendingPathComponent(FocusGlance.file)
        let g = glance(now), old = try? Data(contentsOf: file)
        guard let data = try? coder.encode(g), data != old else { return }
        try? files.createDirectory(at: folder, withIntermediateDirectories: true)
        // the pictures first: whatever the file names is there
        for n in g.pictures where !files.fileExists(atPath: folder.appendingPathComponent(n).path) {
            guard let i = picture(named: n), let png = NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:]) else { continue }
            try? png.write(to: folder.appendingPathComponent(n), options: .atomic)
        }
        guard (try? data.write(to: file, options: .atomic)) != nil else { return }
        changed()
        // and the ones before the last are gone; the last may still be on its way to the widget
        let last = old.flatMap { try? JSONDecoder().decode(FocusGlance.self, from: $0) }?.pictures ?? [], keep = Set(g.pictures + last)
        pictures = pictures.filter { keep.contains($0.value.name) }
        for n in (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] where n.hasPrefix(Self.prefix) && n.hasSuffix(".png") && !keep.contains(n) {
            try? files.removeItem(at: folder.appendingPathComponent(n))
        }
    }

    // MARK: Pets

    /// Pets sit down with a book when a round starts and get up for the break; a pause doesn't get them up. Reading you
    /// asked for yourself is left alone, and so is a pet you got up yourself, until the next round.
    private func petsRead() {
        guard live else { return }
        let focusing = petsToo && clock.active && !clock.resting && !clock.waiting
        guard focusing != reading || (!focusing && world.defaults.bool(forKey: "focusReading")) else { return }
        reading = focusing
        if focusing {
            guard !world.pet.studying else { return }
            world.defaults.set(true, forKey: "focusReading")
            if world.together { world.toggleStudy() } else { world.study(world.pet, true) }
        } else if world.defaults.bool(forKey: "focusReading") {
            world.defaults.set(false, forKey: "focusReading")
            if world.together { if world.studying { world.toggleStudy() } }
            else { for p in world.pets where p.studying { world.study(p, false) } }
        }
    }

    // MARK: On screen

    /// The timer sits on your pet once you start and goes when you stop; neither window shows while you share your screen.
    func show() {
        guard live else { return }
        if clock.active && !world.sharing && !world.hidden {
            if pillWide != wide {
                pillWide = wide
                let (tip, below) = world.pet.headTip()
                pillAt = tip
                pill.show(FocusPillView(hub: self), tip: tip, below: below, until: .infinity)
            }
        } else { pillWide = nil; pill.hide(fade: false) }        // at once, and also when it shouldn't have been up
        if world.defaults.bool(forKey: "focusTasksOpen") && !world.sharing { tasks.show() } else { tasks.hide() }
    }
    /// The timer needs room for hours.
    var wide: Bool { (clock.length ?? .infinity) >= 3600 }

    /// Every frame: the timer goes along when the pet walks, flies or is dragged. A nod over its book or a turned page
    /// doesn't move it, or the timer would tremble while you work.
    func follow() {
        guard pillWide != nil else { return }
        let (tip, below) = world.pet.headTip()
        if !pillMoving && hypot(tip.x - pillAt.x, tip.y - pillAt.y) > 8 { pillMoving = true }
        guard pillMoving else { return }
        if hypot(tip.x - pillAt.x, tip.y - pillAt.y) >= 1 { pillAt = tip; pillMoved = world.t; pill.follow(tip: tip, below: below) }
        else if world.t - pillMoved > 0.4 { pillMoving = false }
    }
    /// How much higher speech and cards go so they don't cover the timer.
    var lift: CGFloat { pillWide == nil ? 0 : 48 }

    /// The cursor is there in the tasks window (counted from the top left), or not on it at all.
    func point(at p: CGPoint?) {
        if pointed != (p != nil) { pointed = p != nil }
        if p == nil && peeking { peeking = false }
        let d = p.flatMap { dot(at: $0) }
        if pointedDot != d { pointedDot = d }
    }
    private func dot(at p: CGPoint) -> UUID? { folded ? nil : dotAreas.first { $0.value.contains(p) }?.key }

    private func pressed(_ k: FocusKey) {
        keys.send(k)
        // a double-click folds too: on the strip, or next to the title
        if case .twice(let at) = k, folded || at.y < listArea.minY - 28 { fold(!folded) }
    }
    /// By hand. What's being typed is kept.
    func fold(_ on: Bool) {
        // the second half of a double-click lands on what has just come there
        if NSApp.currentEvent.map({ $0.type == .leftMouseUp && $0.clickCount > 1 }) == true, Date().timeIntervalSince(folding.turned) < 0.25 { return }
        folding.turned = Date()
        keys.send(.over)
        folded = on
    }
    var title: String { short(category(category)?.name ?? "Today") }
    var count: String {
        let l = book.list(category, Date())
        return l.isEmpty ? "" : "\(l.filter(\.done).count) of \(l.count)"
    }
    func short(_ s: String) -> String { s.count > 15 ? s.prefix(14).trimmingCharacters(in: .whitespaces) + "…" : s }
    func category(_ id: UUID?) -> StudyCategory? { id.flatMap { i in book.categories.first { $0.id == i } } }

    /// The tasks window takes the keyboard, for a field you didn't click yourself.
    func typeInTasks() { tasks.takeKeys() }

    var tasksOpen: Bool { world.defaults.bool(forKey: "focusTasksOpen") }
    func openTasks(_ on: Bool = true) {
        world.defaults.set(on, forKey: "focusTasksOpen")
        if on { folded = false }
        show()
    }

    /// The timer's little picture: tomato, mug or leaf.
    var badge: FocusBadge { clock.resting ? .mug : clock.kind == .flow ? .leaf : .tomato }
}

// MARK: - Windows

/// A small window of its own that you can drag anywhere, stays on top, and never takes the focus from your app (only
/// typing in it does). It's as big as what's in it and grows downwards.
final class FocusPanel {
    static let margin: CGFloat = 20             // room for the shadow and the snow
    private let name: String
    private let hover: (CGPoint?) -> Void, left: () -> Void
    private let grip: (CGPoint) -> Bool         // whether dragging from there (counted from the top left) moves the window
    private let key: (FocusKey) -> Void
    private let make: () -> AnyView
    private(set) var panel: NSPanel?
    private var watching: [NSObjectProtocol] = []
    private var home: CGPoint?                  // the top left corner, where you left it
    private var fitting = false                 // it's moved by us, not by you

    init(name: String, hover: @escaping (CGPoint?) -> Void, left: @escaping () -> Void, grip: @escaping (CGPoint) -> Bool, key: @escaping (FocusKey) -> Void, _ make: @escaping () -> AnyView) {
        self.name = name; self.hover = hover; self.left = left; self.grip = grip; self.key = key; self.make = make
    }

    func show() {
        guard panel == nil else { return }
        let p = Window(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.becomesKeyOnlyIfNeeded = true
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        p.grip = grip
        p.key = key
        p.isReleasedWhenClosed = false
        p.hidesOnDeactivate = false
        panel = p
        home = (UserDefaults.standard.array(forKey: name + "At") as? [Double]).map { CGPoint(x: $0[0], y: $0[1]) }
        // held by its top left corner, so nothing jumps in the moment before the window has its new size
        let host = Host(rootView: AnyView(make()
            .padding(Self.margin)
            .fixedSize()
            .background(GeometryReader { g in
                Color.clear.onAppear { [weak self] in self?.resize(g.size) }.onChange(of: g.size) { [weak self] s in self?.resize(s) }
            })
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)))
        host.sizingOptions = []                 // the size is set below, so the top left corner stays where you put it
        host.onHover = hover
        p.contentView = host
        fit(host.fittingSize)
        p.orderFrontRegardless()
        let nc = NotificationCenter.default
        watching = [nc.addObserver(forName: NSWindow.didMoveNotification, object: p, queue: nil) { [weak self] _ in self?.keepPlace() },
                    nc.addObserver(forName: NSWindow.didResignKeyNotification, object: p, queue: nil) { [weak self] _ in self?.left() }]
    }

    /// Closed windows are let go, so nothing is drawn for them.
    func hide() {
        guard let p = panel else { return }
        watching.forEach { NotificationCenter.default.removeObserver($0) }
        watching = []
        panel = nil; ends = nil
        hover(nil)
        p.orderOut(nil)
        DispatchQueue.main.async { p.contentView = nil }        // its own close button may still be in the middle of its click
    }

    /// All of it at once, words too, as much as a note in Peel: one piece, so nothing shows twice where things overlap.
    func fade(_ on: Bool, slowly: Bool = true) {
        guard let p = panel else { return }
        NSAnimationContext.runAnimationGroup { c in
            c.duration = slowly ? 0.2 : 0
            p.animator().alphaValue = on ? 0.35 : 1
        }
    }

    func takeKeys() { panel?.makeKey() }
    /// Other text in the field you're in.
    func retype(_ s: String) { (panel?.firstResponder as? NSTextView).map { $0.insertText(s, replacementRange: NSRange(location: 0, length: ($0.string as NSString).length)) } }
    /// A field that takes the keyboard selects all of its text; in the middle of typing the cursor goes on at the end.
    func caret(atStart: Bool) {
        let f = panel?.firstResponder as? NSTextView
        if atStart { f?.moveToBeginningOfDocument(nil) } else { f?.moveToEndOfDocument(nil) }
    }

    private func keepPlace() {
        guard !fitting, let f = panel?.frame else { return }
        home = CGPoint(x: f.minX, y: f.maxY)
        UserDefaults.standard.set([Double(f.minX), Double(f.maxY)], forKey: name + "At")
    }

    /// Not in the middle of laying the content out, which is when its size is known.
    private func resize(_ size: CGSize) {
        wanted = size
        if ends == nil { DispatchQueue.main.async { [weak self] in if let self, self.ends == nil { self.fit(size) } } }
    }
    private var wanted: CGSize?

    private var ends: (open: NSRect, strip: NSRect)?            // while it folds: the frames it's between

    /// Before it folds or unfolds: big enough for both, so nothing has to be resized on the way (clicks go through where
    /// there's nothing). Says where in it each one goes; `again` if it was on its way already. Folding, the whole window is
    /// as big as it is now.
    func spread(open: CGSize?, strip: CGSize) -> (open: CGSize, strip: CGSize, again: Bool) {
        guard let p = panel else { return (.zero, .zero, true) }
        let again = ends != nil, m = 2 * Self.margin
        func grown(_ s: CGSize) -> NSRect? { frame(CGSize(width: s.width + m, height: s.height + m)) }
        let e = ends ?? (open.flatMap(grown) ?? p.frame, grown(strip) ?? p.frame)
        ends = e
        let both = e.open.union(e.strip)
        move(p, both)
        func at(_ f: NSRect) -> CGSize { CGSize(width: f.minX - both.minX, height: both.maxY - f.maxY) }
        return (at(e.open), at(e.strip), again)
    }
    /// It's there: as big as what's in it again.
    func settle(folded: Bool) {
        guard let p = panel, let e = ends else { return }
        ends = nil
        let f = folded ? e.strip : e.open
        // something may have come or gone in the list on the way
        if let s = wanted, abs(s.height - f.height) > 2 || abs(s.width - f.width) > 2 { fit(s) } else { move(p, f) }
    }

    private func fit(_ size: CGSize) { if let p = panel, let f = frame(size) { move(p, f) } }
    private func move(_ p: NSPanel, _ f: NSRect) {
        guard f != p.frame else { return }
        fitting = true
        p.setFrame(f, display: true)
        fitting = false
    }

    private func frame(_ size: CGSize) -> NSRect? {
        guard size.width > 1, size.height > 1 else { return nil }
        let w = size.width.rounded(.up), h = size.height.rounded(.up), m = Self.margin
        let main = NSScreen.main?.visibleFrame ?? .zero
        let top = home ?? CGPoint(x: main.maxX - w, y: main.maxY - 60)         // the first time: top right
        home = top                              // and it stays there when it folds, or when another screen becomes the main one
        // a screen that's gone, or a list that grew past the edge: back into view, and back home when it fits again
        let mid = CGPoint(x: top.x + w / 2, y: top.y - m - 5)
        let area = (NSScreen.screens.first { $0.frame.contains(mid) })?.visibleFrame ?? main
        let x = min(max(top.x, area.minX - m), max(area.minX - m, area.maxX - w + m))
        let y = max(min(top.y - h, area.maxY - h + m), min(area.minY - m, area.maxY - h + m))
        return NSRect(x: x.rounded(), y: y.rounded(), width: w, height: h)
    }

    private final class Window: NSPanel {
        var grip: ((CGPoint) -> Bool)?
        var key: ((FocusKey) -> Void)?
        override var canBecomeKey: Bool { true }
        /// The field being typed in; not while it's still putting a letter together from several keys.
        private var field: NSTextView? { (firstResponder as? NSTextView).flatMap { $0.hasMarkedText() ? nil : $0 } }

        /// Command and a key. The keys' places count where the letters on them are others.
        override func performKeyEquivalent(with e: NSEvent) -> Bool {
            guard e.type == .keyDown, field != nil, e.modifierFlags.intersection([.command, .option, .control, .shift]) == .command else { return super.performKeyEquivalent(with: e) }
            switch e.keyCode {
            case 30: key?(.deeper)      // ]
            case 33: key?(.out)         // [
            case 9: pasteList(nil)      // V
            case 6: key?(.undo { [weak self] in self?.field?.undoManager?.undo() })     // Z
            // there's no Edit menu to do these
            case 8: field?.copy(nil)    // C
            case 7: field?.cut(nil)     // X
            case 0: field?.selectAll(nil)       // A
            default: return super.performKeyEquivalent(with: e)
            }
            return true
        }
        var board = NSPasteboard.general
        @objc func pasteList(_ sender: Any?) {
            guard let field, let s = board.string(forType: .string) else { return }
            key?(.paste(s) { [weak field] t in field.map { $0.insertText(t, replacementRange: $0.selectedRange()) } })
        }
        /// Paste in a field's own menu comes here too.
        func adopt(_ menu: NSMenu) {
            guard let field, let paste = menu.items.first(where: { $0.action == #selector(NSText.paste(_:)) }), paste.target == nil || paste.target === field else { return }
            paste.target = self
            paste.action = #selector(pasteList(_:))
        }

        /// Pressed where the window can be dragged, a click waits to see if the mouse moves: then the window goes along,
        /// even from its title or a button. If it doesn't, it's a click like any other.
        override func sendEvent(_ e: NSEvent) {
            // nothing says that the cursor left while the button was down
            defer { if e.type == .leftMouseUp { (contentView as? Host)?.look(); key?(.up) } }
            if e.type == .leftMouseDown { key?(.down(CGPoint(x: e.locationInWindow.x, y: frame.height - e.locationInWindow.y))) }
            if e.type == .keyDown, e.keyCode == 48, field != nil, e.modifierFlags.isDisjoint(with: [.command, .option, .control]) {
                key?(e.modifierFlags.contains(.shift) ? .out : .deeper)
                return
            }
            // Backspace with nothing before the cursor to delete; not while it's held down to delete a name
            if e.type == .keyDown, e.keyCode == 51, !e.isARepeat, field?.selectedRange() == NSRange(location: 0, length: 0),
               e.modifierFlags.isDisjoint(with: [.command, .option, .control, .shift]) {
                key?(.front)
                return
            }
            let at = e.locationInWindow
            guard e.type == .leftMouseDown, !e.modifierFlags.contains(.control), grip?(CGPoint(x: at.x, y: frame.height - at.y)) == true else { return super.sendEvent(e) }
            while let next = NSApp.nextEvent(matching: [.leftMouseDragged, .leftMouseUp], until: .distantFuture, inMode: .eventTracking, dequeue: true) {
                if next.type == .leftMouseUp {
                    NSApp.postEvent(next, atStart: true)
                    if e.clickCount == 2 { key?(.twice(CGPoint(x: at.x, y: frame.height - at.y))) }
                    return super.sendEvent(e)
                }
                if hypot(next.locationInWindow.x - at.x, next.locationInWindow.y - at.y) > 3 { return performDrag(with: e) }
            }
        }
    }
    private final class Host: NSHostingView<AnyView> {
        var onHover: ((CGPoint?) -> Void)?
        private var area: NSTrackingArea?
        private var menuOpen = false, menus: [NSObjectProtocol] = []
        deinit { menus.forEach { NotificationCenter.default.removeObserver($0) } }
        /// While a menu is open the cursor counts as staying where it was, or the button the menu belongs to would go away.
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil, menus.isEmpty else { return }
            let nc = NotificationCenter.default
            menus = [nc.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: nil) { [weak self] n in
                         self?.menuOpen = true
                         if let m = n.object as? NSMenu { (self?.window as? Window)?.adopt(m) }
                     },
                     nc.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: nil) { [weak self] _ in
                         DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self?.menuOpen = false; self?.look() }
                     }]
        }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let area { removeTrackingArea(area) }
            guard onHover != nil else { return }
            // the window changes size under the cursor, so it's told whether the cursor is on it already; otherwise
            // macOS never says when it leaves
            var options: NSTrackingArea.Options = [.mouseEnteredAndExited, .mouseMoved, .activeAlways]
            if isPointed { options.insert(.assumeInside) }
            let a = NSTrackingArea(rect: paper, options: options, owner: self)
            addTrackingArea(a)
            area = a
            look()
        }
        private var paper: NSRect { bounds.insetBy(dx: FocusPanel.margin, dy: FocusPanel.margin) }
        private var cursor: CGPoint? { window.map { convert($0.mouseLocationOutsideOfEventStream, from: nil) }.flatMap { paper.contains($0) ? $0 : nil } }
        private var isPointed: Bool { cursor != nil }
        func look() { DispatchQueue.main.async { [weak self] in if let self, self.window != nil, !self.menuOpen { self.onHover?(self.cursor) } } }
        override func mouseMoved(with event: NSEvent) { super.mouseMoved(with: event); look() }
        override func mouseEntered(with event: NSEvent) { if event.trackingArea === area { look() } else { super.mouseEntered(with: event) } }
        override func mouseExited(with event: NSEvent) { if event.trackingArea === area { look() } else { super.mouseExited(with: event) } }
    }
}

// MARK: - Art

extension FocusBadge {
    private static var kept: [FocusBadge: NSImage] = [:]
    var image: NSImage {
        if let i = Self.kept[self] { return i }
        var a = PixelArt(9, 9)
        a.print(art.rows, 0, 0, art.colors)
        let i = a.image
        Self.kept[self] = i
        return i
    }
}

extension PixelArt {
    mutating func print(_ rows: [String], _ x: Int, _ y: Int, _ colors: [Character: UInt32]) {
        for (j, r) in rows.enumerated() { for (i, c) in r.enumerated() { if let v = colors[c] { set(x + i, y + j, v) } } }
    }

    /// The timer and the folded strip have their text right under the edge, so there the art stays within 6 rows.
    private static func low(_ w: Int) -> Bool { w < 135 }

    /// Lunar New Year: a plum branch lying along the top.
    static func plumBranch(_ w: Int) -> PixelArt {
        let rise = 6, ends = 9
        var a = PixelArt(w, 20)
        a.rise = rise
        func y(_ x: Int) -> Int { rise + round(1 + 1.4 * sin(Double(x) / 13) + 0.8 * sin(Double(x) / 5 + 1)) }
        for x in ends..<max(ends, w - ends) {
            a.set(x, y(x) - 1, 0xd09a7e); a.set(x, y(x), 0xb0705a)
            if x > 24 && x < w - 31 { a.set(x, y(x) + 1, 0x80463a) }
        }
        let flower = [".pp.pp.", "pPPpPPp", "pPPyPPp", ".pyyyp.", "pPPyPPp", "pPP.PPp", ".p...p."]
        let small = [".p.p.", "ppypp", ".yyy.", "ppypp", ".p.p."]
        let c: [Character: UInt32] = ["p": 0xf59ab0, "P": 0xffc9d5, "y": 0xffd66b]
        func fits(_ x: Int, _ n: Int) -> Bool { x + n < w - 5 }
        for (x, n, down) in [(30, 5, true), (62, 6, true), (97, 5, true), (46, 4, false), (84, 4, false), (117, 3, false)] where fits(x, n + 5) && !(down && low(w)) {
            for i in 1...n { let up = (i * 4 + 4) / 5; a.set(x + i, y(x) + (down ? up + 1 : -up), 0xb0705a) }
        }
        for (x, o) in [(20, -4), (56, -3), (90, -4), (108, -2)] where fits(x, 7) { a.print(flower, x, y(x) + o, c) }
        for (x, o) in [(37, 2), (70, 4), (101, 3), (48, -5), (122, -3), (78, -3)] where fits(x, 5) && !(o > 0 && low(w)) { a.print(small, x, y(x) + o, c) }
        for (x, o) in [(31, -3), (65, -3), (86, 3), (116, 2), (13, -2)] where fits(x, 2) && !(o > 0 && low(w)) {
            a.set(x, y(x) + o, 0xff8fa8); a.set(x + 1, y(x) + o, 0xffc9d5); a.set(x, y(x) + o + 1, 0xd9607c)
        }
        return a
    }

    /// Valentine's: a lace edge with a heart in each scallop.
    static func heartLace(_ w: Int, _ dark: Bool) -> PixelArt {
        var a = PixelArt(w, 14)
        let small = low(w), n = max(1, round(Double(w) / (small ? 9 : 13))), each = Double(w) / Double(n)
        let (cloth, soft, rim): (UInt32, UInt32, UInt32) = dark ? (0xffe3ec, 0xf0b3c8, 0xc56a8d) : (0xffffff, 0xffd3e0, 0xef8fb0)
        for x in 0..<w {
            let u = (Double(x).truncatingRemainder(dividingBy: each) / each - 0.5) * 2, low = (small ? 3 : 4) + round((small ? 2 : 5) * max(0, 1 - u * u).squareRoot())
            for y in 0...low { a.set(x, y, y == low ? rim : y == low - 1 ? soft : cloth) }
            if x % 2 == 0 { a.set(x, 0, soft) }
        }
        let heart = small ? ["h.h", "hhh", ".h."] : ["hh.hh", "hhhhh", ".hhh.", "..h.."]
        for i in 0..<n { a.print(heart, round(Double(i) * each + each / 2) - (small ? 2 : 3), small ? 1 : 2, ["h": 0xee6f98]) }
        return a
    }

    /// Halloween: a cobweb hanging along the top.
    static func cobweb(_ w: Int, _ dark: Bool) -> PixelArt {
        var a = PixelArt(w, 14)
        let (thread, faint): (UInt32, UInt32) = dark ? (0xa78cc4, 0x6f5391) : (0x8d72ab, 0xc3aeda)
        let small = low(w), n = max(1, round(Double(w) / (small ? 15 : 24)))
        var dice = Dice(s: 41), at = [0]
        for i in 1..<max(2, n) where i < n { at.append(round(Double(i * w) / Double(n) + dice.roll() * 6 - 3)) }
        at.append(w - 1)
        for (l, r) in zip(at, at.dropFirst()) {
            let wide = Double(r - l), deep = small ? 5 : 3 + wide * 0.24
            func sag(_ x: Int, _ k: Double) -> Int { let u = Double(x) / wide * 2 - 1; return round(k * deep * (1 - u * u)) }
            for x in 0...(r - l) { a.set(l + x, sag(x, 0.5), faint) }
            for f in [0.3, 0.5, 0.7] { let x = round(wide * f); for y in 0..<max(1, sag(x, 0.95)) { a.set(l + x, y, faint) } }
            for x in 0...(r - l) { a.set(l + x, sag(x, 0.95), thread) }
        }
        for x in 0..<w { a.set(x, 0, thread) }
        return a
    }
}

private extension PixelArt {
    /// The points a line under the time has in the season widget before it meets this art, which is along its foot.
    func room(_ wide: Bool) -> Int {
        let width = wide ? 344 : 164, x = wide ? 142 : 16, line = wide ? 84...104 : 79...99, most = width - x - 16
        for p in stride(from: x, to: x + most, by: 2) {
            let column = w - (width - p) / 2
            if (0..<h).contains(where: { line.contains(164 - 2 * (h - $0)) && column >= 0 && px[$0 * w + column] != nil }) { return max(0, p - x - 4) }
        }
        return most
    }
}
