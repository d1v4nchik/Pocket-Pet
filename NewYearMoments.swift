// What the pets do together around New Year's, besides the countdown (Countdown.swift):
//   - late on New Year's Eve they fight to stay awake: they yawn (it's catching), nod off and jolt up again;
//   - once the cheering is over they gather and look up at a few small fireworks. Pip hides behind Puff at the first bang;
//   - on New Year's morning, the first time you're at the computer, they wake up and watch the sun come up together.
//
// The fireworks and the sun share one small see-through window that lets clicks through. It's only there while they are,
// half a minute each, once a year.
//
// To see them any time: `PocketPet --countdown` (the fireworks come after it), `--stay-up` or `--sunrise`.

import Cocoa

/// One firework: when it goes off, where (cells from the middle, and above the floor), how big, its colors.
struct Firework {
    let at: Double, dx: Int, up: Int, size: Double, main: Col, light: Col

    /// Ten on their own, then three close together to finish. The colors are deep enough to show on a white page too.
    static func show() -> [Firework] {
        let colors: [(Col, Col)] = [(.sunDark, .confGold), (.bowDark, .confPink), (.balloonBlue, .confBlue), (.bambooDark, .confGreen)]
        var out: [Firework] = [], at = SkyShow.firstBang
        for i in 0..<13 {
            let c = colors[i % 4], side = i % 2 == 0 ? -1 : 1
            let dx = i == 0 ? 0 : side * Int.random(in: 8...60), last = i >= 10
            out.append(Firework(at: at, dx: dx, up: Int.random(in: 58...74), size: i == 0 || last ? 16 : rnd(10, 15), main: c.0, light: c.1))
            at += last ? 0.45 : rnd(1.1, 2)
        }
        return out
    }
}

/// The fireworks as they are `t` seconds in. No outline: they're light, not things.
func fireworksCanvas(_ shells: [Firework], _ t: Double) -> Canvas {
    var c = Canvas(170, 96)
    let mid = c.w / 2, floor = c.h
    for f in shells {
        let u = t - f.at, x = mid + f.dx, y = floor - f.up
        if u > -0.6 && u < 0 {                   // on its way up from behind the pets
            let yy = y + Int(Double(f.up - 30) * -u / 0.6)
            c.set(x, yy, f.light); c.set(x, yy + 1, f.main); c.set(x, yy + 3, f.main)
        }
        guard u >= 0, u < 1.5 else { continue }
        let r = f.size * pow(min(1, u / 0.45), 0.6), drop = max(0, u - 0.6) * 5
        for k in 0..<16 {
            let a = Double(k) * .pi / 8, reach = r * (k % 2 == 0 ? 1 : 0.68)
            for (n, part) in [1, 0.72, 0.45].enumerated() {
                if u > 1 && (k + Int(u * 12) + n * 5) % 3 != 0 { continue }      // twinkles out
                if u > 0.7 && n == 2 { continue }                               // hollow in the middle first
                c.set(x + Int((cos(a) * reach * part).rounded()), y + Int((sin(a) * reach * part + drop).rounded()), n == 1 ? f.light : f.main)
            }
        }
    }
    return c
}

/// The sun coming up from behind the floor: `up` cells of it so far (40 is all the way), its rays turning a little.
func sunriseCanvas(up: Int, turn: Int) -> Canvas {
    var c = Canvas(48, 50)
    let x = 24, y = c.h + 13 - up
    for dy in -12...12 {
        let half = Int(Double(12 * 12 + 12 - dy * dy).squareRoot())
        c.hline(x - half, x + half, y + dy, .sunDark)
    }
    for dy in -9...9 {
        let half = Int(Double(9 * 9 + 9 - dy * dy).squareRoot())
        c.hline(x - half, x + half, y + dy - 1, .sun)
    }
    c.outline()
    if up > 20 {
        for k in 0..<12 {
            let a = (Double(k) + Double(turn) * 0.25) * .pi / 6
            for r in up > 30 ? 16...19 : 16...17 { c.set(x + Int((cos(a) * Double(r)).rounded()), y + Int((sin(a) * Double(r)).rounded()), .confGold) }
        }
    }
    return c
}

/// The little window in the sky, and who watches it from where.
final class SkyShow {
    enum Kind { case fireworks, sunrise }
    static let firstBang = 5.0, gathering = 9.0, sunUp = 20.0

    private(set) var kind: Kind?
    private(set) var t = 0.0, x: CGFloat = 0, floor: CGFloat = 0
    private(set) var shells: [Firework] = []
    private(set) var seats: [ObjectIdentifier: CGFloat] = [:]
    private var length = 0.0, seen = false, popped = 0, drawn = -1
    private var panel: Panel?, view: SkyView?

    var on: Bool { kind != nil }
    var fps: Double { kind == .fireworks ? 15 : kind == .sunrise ? 6 : 0 }
    /// How far up the sun is, 0 to 1.
    var sun: Double { kind == .sunrise ? clamp((t - 4) / (Self.sunUp - 4), 0, 1) : 0 }

    func update(_ dt: Double, _ w: World) {
        let clear = !w.hidden && !w.fullscreen && !w.sharing
        guard let kind else {
            let left = w.partyClock.left
            guard left < 0, clear else { return }        // (every other day of the year it stops here)
            if left <= -PartyClock.cheerLength && left > -PartyClock.cheerLength - 1.5 && w.pets.contains(where: { $0.mode == .party }) {
                start(.fireworks, w)
            } else if w.partyClock.morning && !seen && w.t > 8 && w.idleSecs < 20 && w.t - w.lastKeyT > 4
                        && !w.videoPlaying && !w.studying && !w.menuOpen && w.pet.mode != .held {
                seen = true
                let year = Calendar(identifier: .gregorian).component(.year, from: Date()), key = "sunriseSeen"
                if !PartyClock.rehearsing {
                    if UserDefaults.standard.integer(forKey: key) == year { return }
                    UserDefaults.standard.set(year, forKey: key)
                }
                start(.sunrise, w)
            }
            return
        }
        t += dt
        guard clear, t < length else { stop(); return }
        if kind == .fireworks {
            while popped < shells.count && t >= shells[popped].at { popped += 1; w.synth.play("pop") }
        }
        draw()
    }

    private func start(_ k: Kind, _ w: World) {
        kind = k; t = 0; popped = 0; drawn = -1
        shells = k == .fireworks ? Firework.show() : []
        length = k == .fireworks ? (shells.last?.at ?? 0) + 3 : 38
        // the middle of the pets near your main one, on its screen
        let main = w.pet!, a = main.area(), s = w.scale
        let size = k == .fireworks ? CGSize(width: 170 * s, height: 96 * s) : CGSize(width: 48 * s, height: 50 * s)
        var near = w.pets.filter { $0.canGather && a.contains(CGPoint(x: $0.x, y: $0.y + 1)) && abs($0.x - main.x) < 170 * s }
        near.sort { $0.x < $1.x }
        // Pip next to Puff, to hide behind it
        if k == .fireworks, let i = near.firstIndex(where: { $0.family == .rodent }), near.contains(where: { $0.species == .sheep }) {
            let pip = near.remove(at: i), puff = near.firstIndex { $0.species == .sheep }!
            near.insert(pip, at: i > puff ? puff + 1 : puff)
        }
        let step = 36 * s, hole: CGFloat = k == .sunrise ? 22 * s : 0        // room in the middle for the sun
        let wide = CGFloat(max(0, near.count - 1)) / 2 * step + hole + 24 * s
        let lo = a.minX + max(wide, size.width / 2), hi = a.maxX - max(wide, size.width / 2)
        let middle = near.isEmpty ? main.x : near.map(\.x).reduce(0, +) / CGFloat(near.count)
        x = lo < hi ? clamp(middle, lo, hi) : a.midX
        floor = a.minY
        seats = [:]
        let half = (near.count + 1) / 2
        for (i, p) in near.enumerated() {
            let off = (CGFloat(i) - CGFloat(near.count - 1) / 2) * step
            seats[ObjectIdentifier(p)] = clamp(x + off + (i < half ? -hole : hole), a.minX + p.margin, a.maxX - p.margin)
        }
        let panel = Panel(size: size), view = SkyView(frame: NSRect(origin: .zero, size: size))
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)       // behind the pets
        panel.ignoresMouseEvents = true
        panel.contentView = view
        panel.setFrame(NSRect(x: (x - size.width / 2).rounded(), y: floor.rounded(), width: size.width, height: size.height), display: false)
        self.panel = panel; self.view = view
        draw()
        panel.orderFrontRegardless()
    }

    func stop() {
        kind = nil; seats = [:]; shells = []
        panel?.orderOut(nil)
        panel = nil; view = nil
    }

    /// The picture now, only made again when it's a different one.
    private func draw() {
        switch kind {
        case .fireworks:
            let quiet = !shells.contains { t > $0.at - 0.6 && t < $0.at + 1.6 }
            if quiet && drawn == 0 { return }
            drawn = quiet ? 0 : 1
            view?.show(fireworksCanvas(shells, t))
        case .sunrise:
            let up = Int((40 * sun).rounded()), turn = up > 20 ? Int(t * 1.5) % 4 : 0, key = up * 4 + turn
            if t > length - 2 { panel?.alphaValue = CGFloat(max(0, (length - t) / 2)) }
            if key == drawn { return }
            drawn = key
            view?.show(sunriseCanvas(up: up, turn: turn))
        case nil: break
        }
    }

    /// Something going off right now, for a pet that's a beat behind the others: how long ago. Nil: only dark sky.
    func bang(_ late: Double) -> Double? {
        shells.last { t - late >= $0.at }.map { t - late - $0.at }.flatMap { $0 < 1.2 ? $0 : nil }
    }
}

/// A small picture, one pixel per cell, that the graphics card scales up with hard edges.
final class SkyView: NSView {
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

// MARK: - Watching the sky

extension Pet {
    /// Free to walk over and sit with the others.
    var canGather: Bool { !forcedNap && !studying && stillness == 0 && !following && family != .bat && !wallMode && mode != .held }

    /// Comes along to watch, in the first few seconds. True: it's busy with that now.
    func joinSky() -> Bool {
        let sky = world.sky
        guard sky.t < SkyShow.gathering, stillness < 2, !forcedNap, !studying, !world.typingNow, !world.videoPlaying, edge == 0 || family == .bat,
              ![.held, .glide, .drift, .landing, .dizzy, .eating, .study, .waking, .agenda].contains(mode) else { return false }
        if isAsleep {                            // one after the other, not all at once
            if sky.t > 0.5 + Double(petIndex) * 0.8 { setMode(.waking) }
            return true
        }
        begin(.party)
        return mode == .party
    }

    /// To its seat, then only looking. Your typing or a video comes first.
    func skyThink(_ dt: Double) {
        let sky = world.sky
        moving = false; running = false
        if (world.typingNow && allowed(.typing)) || (world.videoPlaying && allowed(.watching)) { setMode(.idle); return }
        let seat = sky.seats[ObjectIdentifier(self)]
        if sky.kind == .fireworks && hides(dt) { return }
        leaveHiding()
        if let seat, abs(seat - x) >= 3 {
            let far = abs(seat - x)
            if skyPace == 0 { skyPace = clamp(far / 3.5, 40, 200) }        // there within a few seconds, however far
            if !go(seat, speed: skyPace, dt, run: skyPace > 130) { return }
            moving = false; running = false
        }
        skyPace = 0
        face(toward: CGPoint(x: sky.x, y: y), dead: 4 * s)
        let first = world.pets.first { $0.mode == .party && $0.family != .rodent } === self
        if first && sky.t > 14 && sky.t - dt <= 14 { say([sky.kind == .fireworks ? "OOH!" : "SO PRETTY"], 2) }
        if first && sky.kind == .sunrise && sky.t > 25 && sky.t - dt <= 25 { say(["GOOD MORNING!"], 2.5) }
    }

    /// Pip and the first firework: behind Puff in a flash, a look round it, and back to its place when nothing happens.
    private func hides(_ dt: Double) -> Bool {
        let since = world.sky.t - SkyShow.firstBang
        guard family == .rodent, since > 0.1, since < 4.5, !inPlace, onFloor,
              let puff = world.pets.first(where: { $0.species == .sheep && $0.mode == .party }), abs(puff.x - x) < 120 * s else { return false }
        if !hiding {
            hiding = true
            hideSide = x < puff.x ? -1 : 1
            spawnBang()
            panel.order(.below, relativeTo: puff.panel.windowNumber)
        }
        let spot = puff.x + hideSide * (since < 2.8 ? 11 : 19) * s
        if go(spot, speed: since < 2.8 ? 230 : 30, dt, run: since < 2.8) { moving = false; running = false; facing = hideSide > 0 ? -1 : 1 }
        return true
    }

    func leaveHiding() {
        guard hiding else { return }
        hiding = false; skyPace = 0
        panel.orderFrontRegardless()
    }

    func skyPose(_ p: inout Pose, blink: Bool) {
        let sky = world.sky, me = Double(petIndex)
        if moving { p.eyes = hiding ? .wide : blink ? .closed : .up; return }
        p.stance = .sit; p.prop = .none; p.bob = 0; p.tailUp = false; p.arm = .rest; p.mouth = .closed
        if sky.kind == .fireworks {
            if hiding && sky.t < SkyShow.firstBang + 2.8 { p.stance = .crouch; p.eyes = .wide; p.earsFlat = true; return }
            if let u = sky.bang(0.05 + 0.11 * (me * 3).truncatingRemainder(dividingBy: 4)) {
                p.eyes = u < 0.35 ? .wide : hiding || family == .rodent ? .up : .happy
                p.mouth = u < 0.3 && petIndex % 2 == 0 ? .open : .closed
            } else { p.eyes = blink ? .closed : .up }
            return
        }
        // the sunrise: heavy-eyed at first, a yawn each, then it's up and so are they
        let at = sky.t - (me * 1.3).truncatingRemainder(dividingBy: 4)
        if at > 6 && at < 7.2 { p.eyes = .closed; p.mouth = at > 6.2 && at < 7.1 ? .open : .closed }
        else if at < 10 {
            p.eyes = blink || at.truncatingRemainder(dividingBy: 3) > 2.3 ? .closed : .half
            if petIndex % 3 == 2 && !isBird && family != .bat && at < 6 { p.stance = .lie }       // some aren't up yet
        }
        else if at < 21 { p.eyes = blink ? .closed : .up }
        else { p.eyes = at.truncatingRemainder(dividingBy: 6) < 4 ? .happy : blink ? .closed : .open }
    }

    // MARK: Trying to stay up

    /// Late on New Year's Eve, between other things: next to a friend if there's one about, it fights to stay awake.
    func staysUp() -> Bool {
        guard world.partyClock.lateNight, onFloor, !inAir, stillness < 2, family != .bat, t > nextDrowsy else { return false }
        let first = nextDrowsy == 0
        nextDrowsy = t + (PartyClock.rehearsing ? rnd(14, 26) : rnd(120, 300))
        if first && !PartyClock.rehearsing { return false }               // not everybody at once
        let friends = world.pets.filter { $0 !== self && $0.freeToPlay && abs($0.y - y) < 40 && abs($0.x - x) < 170 * s }
        if !inPlace, let friend = friends.min(by: { abs($0.x - x) < abs($1.x - x) }), abs(friend.x - x) > 44 * s {
            walkTarget = roomy(floorClamp(friend.x + (x < friend.x ? -1 : 1) * 34 * s))
            running = false; setMode(.walk)
            drowsyNext = true
        } else { getDrowsy() }
        return true
    }

    func getDrowsy() {
        drowsyNext = false
        if mode != .idle { setMode(.idle) }
        act = .drowsy; actT = 0; actDur = rnd(9, 12)
        // a yawn is catching
        for q in world.pets where q !== self && q.freeToPlay && q.mode == .idle && abs(q.x - x) < 90 * s && chance(0.7) { q.yawnAt = q.t + rnd(1.4, 3) }
    }

    /// While it nods: a start halfway through, and in the end sleep wins, or it doesn't.
    func drowsyThink(_ dt: Double) {
        let k = actT / actDur, was = (actT - dt) / actDur
        if k >= 0.55 && was < 0.55 && hopY == 0 { hopV = 110 * s / 4 }
        if actT > actDur && chance(0.4) {
            napEnd = t + (PartyClock.rehearsing ? rnd(8, 14) : rnd(40, 100))
            setMode(.catnap)
        }
    }

    func drowsyPose(_ p: inout Pose, blink: Bool) {
        p.stance = .sit; p.tailUp = false; p.bob = 0; p.mouth = .closed
        switch actT / actDur {
        case ..<0.14: p.eyes = .closed; p.mouth = actT > 0.2 ? .open : .closed
        case ..<0.28: p.eyes = .half
        case ..<0.35: p.eyes = .closed
        case ..<0.42: p.eyes = .closed; p.headDY = 1
        case ..<0.55: p.eyes = .closed; p.headDY = 2
        case ..<0.64: p.eyes = .wide
        case ..<0.74: p.eyes = blink ? .closed : .open
        case ..<0.84: p.eyes = .half
        case ..<0.92: p.eyes = .closed; p.headDY = 1
        default: p.eyes = .closed; p.headDY = 2
        }
    }
}
