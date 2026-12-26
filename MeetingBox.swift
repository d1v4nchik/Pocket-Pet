// The meeting box: while you're on a call, all the pets sit in one big cardboard box and have a meeting of their own.
//
// The box has a window of its own, just behind the pets' windows. A pet in it is only drawn above its rim (`veilCall`),
// so the box itself never has to be redrawn while they pop up and down in it. Every so often the flaps close over all of
// them, with a wiggle now and then and some eyes peeking out; closed, there's next to nothing to draw. The box goes when
// the call does. What each pet does in it is in Calls.swift.
//
// Click it: open or close it. Drag it: it goes along the floor, pets and all. Hold Shift over it: the wheel.

import Cocoa

/// How high its front is, in cells.
let boxHigh = 15

final class MeetingBox {
    enum Phase { case on, free, going }          // free: the call's over, they're celebrating; going: it's folding up
    unowned let world: World
    private(set) var phase = Phase.on, phaseT = 0.0
    var x: CGFloat
    private(set) var floor: CGFloat, scale: CGFloat
    let wide: Int
    /// How far it's up (0 to 1), and how far its flaps are closed (0 to 1), and are going to be.
    private(set) var up = 0.0, lid = 0.0, closing = false
    private var nextLid = Double.infinity, wiggleUntil = 0.0, nextWiggle = 0.0, peekAt = -10.0
    /// Out of the way of what you're typing: where it's sliding to.
    private var slideTo: CGFloat?
    private var downAt: CGPoint?, dragged = false, grab: CGFloat = 0
    private var shiftTimer: Timer?, shiftAt = -10.0
    private let panel: Panel, view: BoxView
    private var drawn: [Int] = []

    static let flap = 8, above = 12              // cells on either side, and over the top, for the flaps

    init(world: World, x: CGFloat, floor: CGFloat, pets: Int) {
        self.world = world; self.x = x; self.floor = floor
        scale = world.scale
        wide = Self.width(pets)
        let size = CGSize(width: CGFloat(wide + 2 * Self.flap) * scale, height: CGFloat(boxHigh + Self.above + 1) * scale)
        panel = Panel(size: size)
        view = BoxView(frame: NSRect(origin: .zero, size: size))
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)       // behind the pets
        panel.contentView = view
        view.box = self
        place()
    }

    static func width(_ pets: Int) -> Int { min(141, 41 + 20 * (max(1, pets) - 1)) }
    var half: CGFloat { CGFloat(wide / 2 + Self.flap) * scale }
    /// The top edge of its front, where the pets look out over.
    var rim: CGFloat { floor + CGFloat(rows) * scale }
    private var rows: Int { max(0, boxHigh - Int((Double(boxHigh + 5) * (1 - up)).rounded())) }
    var ready: Bool { phase == .on && up >= 1 }
    var isOpen: Bool { lid < 0.05 }
    /// The box, with a bit of room above it for the heads.
    var frame: CGRect { CGRect(x: x - CGFloat(wide / 2) * scale, y: floor, width: CGFloat(wide) * scale, height: rim - floor) }
    func holds(_ m: CGPoint) -> Bool { let f = frame; return CGRect(x: f.minX, y: f.minY, width: f.width, height: f.height + 16 * scale).contains(m) }

    /// Each pet's own place in it, side by side.
    func place(of p: Pet) -> CGFloat {
        let all = world.pets, n = all.count, i = all.firstIndex { $0 === p } ?? 0
        guard n > 1 else { return x }
        let step = min(20, CGFloat(wide - 35) / CGFloat(n - 1))
        return x + (CGFloat(i) - CGFloat(n - 1) / 2) * step * scale
    }

    func toggle() { shut(!closing) }

    func shut(_ on: Bool) {
        guard phase == .on, on != closing else { return }
        closing = on
        nextLid = world.t + (on ? rnd(35, 60) : rnd(40, 70))
        nextWiggle = world.t + rnd(5, 9)
        if on { world.pets.first { $0.inMeeting && $0.callAct.over > 0 }?.say(["SHHH!"], 0.9) }
    }

    /// The call's over (`free`: hooray), or you're sharing your screen (it just goes).
    func finish(free: Bool) {
        guard phase == .on else { return }
        closing = false; phaseT = 0
        phase = free && world.pets.contains { $0.inMeeting } ? .free : .going
    }

    func update(_ dt: Double) {
        let t = world.t, fl = world.area(near: CGPoint(x: x, y: floor + 20)).minY
        if fl != floor { floor = fl }
        if phase != .going { up = min(1, up + dt / 0.4) }
        let inside = world.pets.filter(\.inMeeting)
        if phase == .on {
            if up >= 1 && nextLid == .infinity { nextLid = t + rnd(40, 70) }
            // open for anyone on the way in or out, and while you're choosing
            if world.pets.contains(where: \.passingRim) || world.boxCard.visible && !inside.isEmpty {
                closing = false
                nextLid = max(nextLid, t + 12)
            } else if t > nextLid || inside.isEmpty && !closing && t > nextLid - 34 {
                shut(!closing || inside.isEmpty)
            }
            if closing && lid >= 1 && !inside.isEmpty && t > nextWiggle {
                nextWiggle = t + rnd(8, 16)
                if chance(0.5) { wiggleUntil = t + 1.2 } else { peekAt = t }
            }
            keepOffTyping(dt)
        }
        // (they duck before the flaps come down)
        if !closing { lid = max(0, lid - dt / 0.3) }
        else if inside.allSatisfy({ $0.callAct.over <= 0 }) { lid = min(1, lid + dt / 0.35) }
        if phase == .free {
            if isOpen { phaseT += dt }
            if phaseT > 2.8 { phase = .going; phaseT = 0 }
        } else if phase == .going && isOpen {
            up = max(0, up - dt / 0.4)
        }
        place()
        draw()
    }

    var gone: Bool { phase == .going && up <= 0 }
    func close() { shiftTimer?.invalidate(); panel.orderOut(nil) }

    var fps: Double {
        if up < 1 || phase == .going || slideTo != nil || dragged || lid != (closing ? 1 : 0) { return 24 }
        return world.t < wiggleUntil || world.t - peekAt < 2.6 ? 12 : 2
    }

    /// In front of the box you're typing in: it scoots along to the side with more room.
    private func keepOffTyping(_ dt: Double) {
        if let r = world.typingBox, slideTo == nil, !dragged, r.intersects(frame) {
            let a = world.area(near: CGPoint(x: x, y: floor + 20)), l = r.minX - half - 6 * scale, rr = r.maxX + half + 6 * scale
            let fits = [l, rr].filter { $0 - half >= a.minX && $0 + half <= a.maxX }
            slideTo = fits.min { abs($0 - x) < abs($1 - x) }
        }
        guard let to = slideTo else { return }
        let d = to - x, step = 65 * scale * CGFloat(dt)
        x += abs(d) <= step ? d : d > 0 ? step : -step
        if abs(d) <= step { slideTo = nil }
    }

    // MARK: You

    private func shift() -> Bool { NSEvent.modifierFlags.contains(.shift) }

    /// Your cursor moved. Over the box, it's looked at a few times a second whether you're holding Shift.
    func hover() {
        guard shiftTimer == nil, phase == .on, !world.hidden, holds(NSEvent.mouseLocation) else { return }
        let tm = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in self?.checkShift() }
        RunLoop.main.add(tm, forMode: .common)
        shiftTimer = tm
        checkShift()
    }

    private func checkShift() {
        let m = NSEvent.mouseLocation, over = holds(m), wheel = world.boxCard.visible, held = shift()
        if over && held && !wheel && phase == .on && !world.hidden { world.showWheel() }
        if wheel {
            // it stays while you hold Shift, or are on it
            if held || world.boxCard.frame.insetBy(dx: -6, dy: -6).contains(m) { shiftAt = now() }
            else if now() - shiftAt > 0.7 { world.boxCard.hide() }
        } else { shiftAt = now() }
        if !over && !wheel || phase != .on { shiftTimer?.invalidate(); shiftTimer = nil }
    }

    func mouseDown() {
        let m = NSEvent.mouseLocation
        downAt = m; dragged = false; grab = m.x - x
    }
    func mouseDragged() {
        guard let d = downAt, phase == .on else { return }
        let m = NSEvent.mouseLocation
        if abs(m.x - d.x) > 6 { dragged = true; slideTo = nil }
        guard dragged else { return }
        let a = world.area(near: CGPoint(x: m.x, y: m.y))
        x = clamp(m.x - grab, a.minX + half, max(a.minX + half, a.maxX - half))
        place()
    }
    func mouseUp() {
        if downAt != nil && !dragged { clicked() }
        downAt = nil; dragged = false
    }
    /// Clicked (or a pet in it was).
    func clicked() {
        world.lastPlay = world.t
        if shift() { if !world.boxCard.visible { world.showWheel() }; hover() } else { world.boxCard.hide(); toggle() }
    }

    // MARK: How it looks

    private func place() {
        let o = NSPoint(x: (x - (CGFloat(wide / 2 + Self.flap) + 0.5) * scale).rounded(), y: (floor - scale).rounded())
        if panel.frame.origin != o { panel.setFrameOrigin(o) }
        if world.hidden { if panel.isVisible { panel.orderOut(nil) } } else if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func draw() {
        let t = world.t, wiggle = t < wiggleUntil ? [0, 1, 0, -1][Int(t * 12) % 4] : 0, k = t - peekAt
        let peek = lid >= 1 && k < 2.6 ? (k > 1.1 && k < 1.3 ? 2 : k > 0.15 && k < 2.45 ? 1 : 0) : 0
        let stage = lid < 0.05 ? 0 : lid < 0.5 ? 1 : lid < 1 ? 2 : 3
        let eyes = peek == 0 ? [] : world.pets.filter(\.inMeeting).map { Int(((place(of: $0) - x) / scale).rounded()) }
        let key = [rows, stage, wiggle, phase == .on ? 0 : 1, peek] + eyes
        guard key != drawn else { return }
        drawn = key
        view.show(boxCanvas(wide: wide, rows: rows, flaps: stage, wiggle: wiggle, free: phase != .on, eyes: eyes, blink: peek == 2))
    }
}

/// The box from the front, with `rows` of it up out of the floor. `flaps`: 0 open, 1 and 2 closing, 3 closed. `eyes`: where
/// somebody's looking out from under the closed flaps, from the middle.
func boxCanvas(wide w: Int, rows: Int, flaps: Int, wiggle: Int = 0, free: Bool = false, eyes: [Int] = [], blink: Bool = false) -> Canvas {
    var c = Canvas(w + 2 * MeetingBox.flap, boxHigh + MeetingBox.above + 1)
    guard rows > 0 else { return c }
    let g = c.h - 2, L = MeetingBox.flap + wiggle, R = L + w - 1, rim = g - rows + 1, mid = (L + R) / 2
    func row(_ l: Int, _ r: Int, _ y: Int, _ k: Col) { if y <= g && y >= 0 { c.hline(l, r, y, k) } }
    // the inside, behind the pets
    if flaps < 3 { for y in (rim - 3)...(rim - 2) { row(L + 1, R - 1, y, .crustDark) } }
    row(L - 1, R + 1, rim - 1, .outline)
    for y in rim..<(rim + boxHigh) { row(L, R, y, y < rim + 2 ? .bread : .cookie); row(L - 1, L - 1, y, .outline); row(R + 1, R + 1, y, .outline) }
    for y in (rim + 12)..<(rim + 15) { row(mid - 2, mid + 2, y, .cheeseLight) }                      // tape
    switch flaps {
    case 0: for y in rim..<(rim + 3) { row(L - 7, L - 2, y, .bread); row(R + 2, R + 7, y, .bread) }
    case 1:                                                                                            // on their way up
        for i in 0..<7 { let y = rim - 1 - i; row(L - 2 - i / 3, L - i / 3, y, .bread); row(R + i / 3, R + 2 + i / 3, y, .bread) }
    case 2:                                                                                            // and over
        for i in 0..<(w / 3) { let y = rim - 5 + i * 4 / (w / 3); row(L + w / 3 - i, L + w / 3 - i, y, .bread); row(L + w / 3 - i, L + w / 3 - i, y + 1, .bread)
            row(R - w / 3 + i, R - w / 3 + i, y, .bread); row(R - w / 3 + i, R - w / 3 + i, y + 1, .bread) }
    default:
        let top = rim - (eyes.isEmpty ? 3 : 7)
        if !eyes.isEmpty {
            for y in (top + 2)...(rim - 2) { row(L, R, y, .crustDark) }
            if !blink { for e in eyes { for y in (rim - 4)...(rim - 3) { row(mid + e - 3, mid + e - 2, y, .white); row(mid + e + 2, mid + e + 3, y, .white) } } }
        }
        for y in top...(top + 1) { row(L - 1, R + 1, y, .bread) }
        row(mid, mid, top, .outline); row(mid, mid, top + 1, .outline)                                    // where they meet
        if eyes.isEmpty { row(mid - 3, mid + 3, top, .cheeseLight); row(mid - 3, mid + 3, top + 1, .cheeseLight) }
    }
    let sign = free ? "FREE" : "MEETING"
    var tx = L + (w - textWidth(sign) + 1) / 2
    for ch in sign {
        guard let rows = glyphs[ch] else { continue }
        for (r, line) in rows.enumerated() { for (i, dot) in line.enumerated() where dot == "X" { row(tx + i, tx + i, rim + 5 + r, .choc) } }
        tx += rows[0].count + 1
    }
    c.outline()
    c.finishLines()
    return c
}

final class BoxView: NSView {
    weak var box: MeetingBox?
    private var picture: CGImage?
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.magnificationFilter = .nearest
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.contents = picture }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { box?.mouseDown() }
    override func mouseDragged(with event: NSEvent) { box?.mouseDragged() }
    override func mouseUp(with event: NSEvent) { box?.mouseUp() }

    func show(_ c: Canvas) {
        guard let ctx = CGContext(data: nil, width: c.w, height: c.h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return }
        ctx.translateBy(x: 0, y: CGFloat(c.h))
        ctx.scaleBy(x: 1, y: -1)
        c.draw(ctx, 0, 0, 1)
        picture = ctx.makeImage()
        needsDisplay = true
    }
}

extension World {
    /// Every tick: puts the box out once you're on a call, and away when it's over (or while you share your screen).
    func updateBox(_ dt: Double) {
        if let box = meetingBox {
            if !call.on { movieNight = false; boxCard.hide(); box.finish(free: true) } else if sharing { boxCard.hide(); box.finish(free: false) }
            box.update(dt)
            if box.gone { box.close(); meetingBox = nil }
            return
        }
        guard call.on, !sharing, !hidden, t - call.since > 0.5, pets.contains(where: \.wantsBox) else { return }
        // clear of the call's window if there's room, else in the corner of its screen
        let w = call.covered ? nil : call.frame, main = pet!
        let a = area(near: w.map { CGPoint(x: $0.midX, y: $0.midY) } ?? CGPoint(x: main.x, y: main.y + main.upVec().dy * 10))
        let half = (CGFloat(MeetingBox.width(pets.count) / 2 + MeetingBox.flap) + 1) * scale, lo = a.minX + half, hi = max(a.minX + half, a.maxX - half)
        var x = clamp(main.x, lo, hi)
        if let w, w.minY - a.minY < 34 * scale {
            let l = w.minX - half, r = w.maxX + half, near = x < w.midX ? [l, r] : [r, l]
            x = near.first { $0 >= lo && $0 <= hi } ?? (main.x < a.midX ? lo : hi)
        }
        meetingBox = MeetingBox(world: self, x: x, floor: a.minY, pets: pets.count)
    }

    /// Who the wheel is for: everyone, if naps and modes are set to go for all of them; else one at a time, your own pet
    /// first and then whoever's still in the box.
    var wheelPets: [Pet] { together ? pets : [pet.inMeeting ? pet : pets.first(where: \.inMeeting) ?? pet] }

    /// What they're on now, if it's the one thing.
    var wheelMode: BoxMode? {
        let who = wheelPets
        if who.allSatisfy(\.studying) { return .studying }
        if who.allSatisfy({ $0.boxWanted == .leaving || $0.lurking }) { return .leaving }
        if movieNight && who.allSatisfy(\.callOut) { return .movie }
        return who.contains(where: \.inMeeting) ? .meeting : nil
    }

    /// Picked on the wheel: out of the box they jump, and off they go. Meeting: everyone back in.
    func pickMode(_ m: BoxMode) {
        guard call.on, m != wheelMode || m == .meeting else { return }
        let who = wheelPets
        lastPlay = t
        func stop(_ ps: [Pet]) {
            if together { if studying { toggleStudy() } } else { for p in ps where p.studying { study(p, false) } }
            for p in ps {
                if p.boxWanted != nil { p.pickBox(nil, done: false) }
                if p.napping { p.toggleNap() }
            }
        }
        switch m {
        case .meeting:
            movieNight = false
            stop(pets)
            for p in pets { p.callOut = false }
        case .movie:
            stop(who)
            movieNight = true; movieUntil = t + 4 * 3600
            for p in who { p.callOut = true }
            who.first?.say(["MOVIE TIME!"], 1.8)
        case .studying:
            for p in who { p.pickBox(nil, done: false); p.callOut = false }
            if together { movieNight = false; stillness = 0; save(); toggleStudy() } else { let film = movieNight; study(who[0], true); movieNight = film }
        case .leaving:
            if together { movieNight = false }
            stop(who)
            for p in who { p.callOut = false; p.pickBox(.leaving) }
        }
    }
}
