// The Focus tab's timer and tasks while the app runs: keeps the book (StudyBook), wakes up once when a round or a break
// ends, and holds the two things on screen: the small timer, only while it's on, and the tasks window.

import SwiftUI

final class FocusHub: ObservableObject {
    unowned let world: World
    @Published private(set) var book: StudyBook
    @Published var category: UUID?                      // the one the tasks window shows; nil: all of them
    @Published var folded: Bool { didSet { if live { world.defaults.set(folded, forKey: "focusFolded") } } }
    @Published var petsToo: Bool { didSet { if live { world.defaults.set(petsToo, forKey: "focusPets") }; petsRead() } }
    @Published var pointed = false                      // the cursor is on the tasks window
    private var live = false                            // the app is running, not just drawing a picture of itself
    private var alarm: Timer?
    private lazy var pill = FocusPanel(name: "focusTimer") { [unowned self] in AnyView(FocusPillView(hub: self)) }
    private lazy var tasks = FocusPanel(name: "focusTasks", hover: { [weak self] in self?.pointed = $0 }) { [unowned self] in AnyView(FocusTasksView(hub: self)) }

    var clock: StudyClock { book.clock }

    init(world: World) {
        self.world = world
        let d = world.defaults
        book = d.data(forKey: "focusBook").flatMap { try? JSONDecoder().decode(StudyBook.self, from: $0) } ?? StudyBook()
        folded = d.bool(forKey: "focusFolded")
        petsToo = d.object(forKey: "focusPets") as? Bool ?? true
    }

    /// Called once the app is up: picks up a timer that was running when it closed.
    func start() {
        live = true
        change { $0.clean($1) }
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
        let now = Date()
        var b = book
        let ended = b.advance(now)
        edit(&b, now)
        if b != book { book = b }
        guard live else { return }
        if let data = try? JSONEncoder().encode(b) { world.defaults.set(data, forKey: "focusBook") }
        alarm?.invalidate()
        alarm = clock.ends.map { end in
            let t = Timer(fire: end, interval: 0, repeats: false) { [weak self] _ in self?.change { _, _ in } }
            t.tolerance = 0.2
            RunLoop.main.add(t, forMode: .common)
            return t
        }
        if ended != nil { world.synth.play("chime") }
        petsRead()
        show()
        world.ui.refresh()
    }
    func playPause() { change { b, now in b.clock.running ? b.pause(now) : b.play(now) } }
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

    // MARK: Pets

    /// Pets sit down with a book while you focus and get up for the break. Reading you asked for yourself is left alone.
    private func petsRead() {
        guard live else { return }
        let ours = world.defaults.bool(forKey: "focusReading"), focusing = clock.running && !clock.resting
        if petsToo && focusing && !ours && !world.pets.contains(where: \.studying) {
            world.defaults.set(true, forKey: "focusReading")
            if world.together { world.toggleStudy() } else { world.study(world.pet, true) }
        } else if ours && !(petsToo && focusing) {
            world.defaults.set(false, forKey: "focusReading")
            if world.together { if world.studying { world.toggleStudy() } }
            else { for p in world.pets where p.studying { world.study(p, false) } }
        }
    }

    // MARK: On screen

    /// The timer is there once you start and goes when you stop; neither window shows while you share your screen.
    func show() {
        guard live else { return }
        if clock.active && !world.sharing { pill.show() } else { pill.hide() }
        if world.defaults.bool(forKey: "focusTasksOpen") && !world.sharing { tasks.show() } else { tasks.hide() }
    }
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
    private let hover: ((Bool) -> Void)?
    private let make: () -> AnyView
    private var panel: NSPanel?
    private var moved: NSObjectProtocol?

    init(name: String, hover: ((Bool) -> Void)? = nil, _ make: @escaping () -> AnyView) { self.name = name; self.hover = hover; self.make = make }

    func show() {
        guard panel == nil else { return }
        let p = Window(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.becomesKeyOnlyIfNeeded = true
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        p.isMovableByWindowBackground = true
        p.isReleasedWhenClosed = false
        panel = p
        let host = Host(rootView: AnyView(make()
            .padding(Self.margin)
            .fixedSize()
            .background(GeometryReader { g in Color.clear.onAppear { [weak self] in self?.fit(g.size) }.onChange(of: g.size) { [weak self] s in self?.fit(s) } })))
        host.sizingOptions = []                 // the size is set below, so the top left corner stays where you put it
        host.onHover = hover
        p.contentView = host
        fit(host.fittingSize, first: true)
        p.orderFrontRegardless()
        moved = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: p, queue: .main) { [weak self] _ in
            self?.keepPlace()
        }
    }

    /// Closed windows are let go, so nothing is drawn for them.
    func hide() {
        guard let p = panel else { return }
        if let moved { NotificationCenter.default.removeObserver(moved) }
        moved = nil
        panel = nil
        hover?(false)
        p.orderOut(nil)
        p.contentView = nil
    }

    private func keepPlace() {
        guard let f = panel?.frame else { return }
        UserDefaults.standard.set([Double(f.minX), Double(f.maxY)], forKey: name + "At")
    }

    private func fit(_ size: CGSize, first: Bool = false) {
        guard let p = panel, size.width > 1, size.height > 1 else { return }
        var top = CGPoint(x: p.frame.minX, y: p.frame.maxY)
        let main = NSScreen.main?.visibleFrame ?? .zero
        if first {
            // where you left it; the first time the timer goes top right, and the tasks under it
            let at = UserDefaults.standard.array(forKey: name + "At") as? [Double]
            top = at.map { CGPoint(x: $0[0], y: $0[1]) }
                ?? CGPoint(x: main.maxX - size.width, y: main.maxY - (name == "focusTimer" ? 0 : 60))
        }
        var f = NSRect(x: top.x, y: top.y - size.height, width: size.width, height: size.height)
        // a screen that's gone, or a list that grew past the edge: back into view
        let mid = CGPoint(x: f.midX, y: f.maxY - Self.margin - 5)
        let area = (NSScreen.screens.first { $0.frame.contains(mid) })?.visibleFrame ?? main, m = Self.margin
        f.origin.x = min(max(f.minX, area.minX - m), max(area.minX - m, area.maxX - f.width + m))
        f.origin.y = max(min(f.minY, area.maxY - f.height + m), min(area.minY - m, area.maxY - f.height + m))
        p.setFrame(f, display: true)
    }

    private final class Window: NSPanel { override var canBecomeKey: Bool { true } }
    private final class Host: NSHostingView<AnyView> {
        var onHover: ((Bool) -> Void)?
        private var area: NSTrackingArea?
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let area { removeTrackingArea(area) }
            guard onHover != nil else { return }
            let a = NSTrackingArea(rect: bounds.insetBy(dx: FocusPanel.margin, dy: FocusPanel.margin), options: [.mouseEnteredAndExited, .activeAlways], owner: self)
            addTrackingArea(a)
            area = a
        }
        override func mouseEntered(with event: NSEvent) { if event.trackingArea === area { onHover?(true) } else { super.mouseEntered(with: event) } }
        override func mouseExited(with event: NSEvent) { if event.trackingArea === area { onHover?(false) } else { super.mouseExited(with: event) } }
    }
}

// MARK: - Art

enum FocusBadge {
    case tomato, mug, leaf
    private static var kept: [FocusBadge: NSImage] = [:]
    var image: NSImage {
        if let i = Self.kept[self] { return i }
        let rows: [String], colors: [Character: UInt32]
        switch self {
        case .tomato:
            rows = ["....g....", "..ggmgg..", ".rrgmgrr.", "rrwrrrrrr", "rwrrrrrrd", "rrrrrrrrd", "rrrrrrrdd", ".rrrrrdd.", "..ddddd.."]
            colors = ["g": 0x6fbf6a, "m": 0x3f8f52, "r": 0xff6f61, "w": 0xffc2b4, "d": 0xd8493f]
        case .mug:
            rows = ["..w..w...", "...w..w..", ".........", "ppppppp..", "pcccccpp.", "ppppppp.p", "ppppppp.p", "pppppppp.", ".ddddd..."]
            colors = ["w": 0xb9c6e2, "p": 0xff9cc6, "c": 0x8a5a3c, "d": 0xd9709f]
        case .leaf:
            rows = ["......ll.", "....llgl.", "...lggld.", "..lglggd.", ".lglgggd.", ".lggggd..", ".dgggd...", ".sddd....", "s........"]
            colors = ["l": 0xa8e08f, "g": 0x6fbf6a, "d": 0x3f8f52, "s": 0x8a6a4f]
        }
        var a = PixelArt(9, 9)
        a.print(rows, 0, 0, colors)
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
    private static func low(_ w: Int) -> Bool { w < 120 }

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
