// Snow that stays. When Noodle has come down on its snow cloud in winter, the snow doesn't go with the cloud: it lies on the
// floor for a while. The pets come over and play in it, each the way its animal does: a dog ploughs through it with its nose
// and wriggles in it on its belly, a fox springs and dives in head first, a rat tunnels, a parrot pushes a snowball about like a kea.
// Then they build a snowman: some roll the balls, Noodle dresses it. It keeps standing there after they're done, and melts.
//
// The snow is in two small see-through windows that let clicks through: one behind the pets, and a low one in front of them,
// so their feet sink in. While it only lies there nothing in them is drawn again, so it costs nothing.
//
// To see it any time: `PocketPet --snow`.

import Cocoa

/// A small picture, one dot per cell, that the graphics card scales up with hard edges.
struct SnowPicture {
    let w: Int, h: Int
    private(set) var px: [UInt32]                   // premultiplied 0xAARRGGBB

    init(_ w: Int, _ h: Int) { self.w = w; self.h = h; px = [UInt32](repeating: 0, count: w * h) }

    mutating func clear() { px.withUnsafeMutableBufferPointer { $0.update(repeating: 0) } }

    /// `up`: rows above the bottom of the picture.
    mutating func set(_ x: Int, _ up: Int, _ c: UInt32) {
        guard x >= 0, x < w, up >= 0, up < h else { return }
        px[(h - 1 - up) * w + x] = 0xff000000 | c
    }

    /// Rows of letters with the bottom one at `up`, the left one at `x`.
    mutating func sprite(_ x: Int, _ up: Int, _ rows: [String], _ ink: [Character: UInt32]) {
        for (r, row) in rows.enumerated() { for (i, ch) in row.enumerated() { if let c = ink[ch] { set(x + i, up + rows.count - 1 - r, c) } } }
    }

    func image() -> CGImage? {
        guard let data = px.withUnsafeBytes({ CGDataProvider(data: Data($0) as CFData) }) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

private enum Ice { static let line: UInt32 = 0x7f9bc6, white: UInt32 = 0xffffff, soft: UInt32 = 0xe9f2fb, shade: UInt32 = 0xcbdcef, deep: UInt32 = 0xb0c6e0 }

private func smooth(_ v: Double) -> Double { let q = min(1, max(0, v)); return q * q * (3 - 2 * q) }

/// One of the snowman's balls, or a little one the parrot plays with. In cells: along the picture, and above the floor.
struct Snowball {
    var x: Double, up: Double, r: Double
    var turn = 0.0                                   // how far round it has rolled
    var squash = 0.0                                 // just landed: pressed down this many rows

    func draw(_ p: inout SnowPicture) {
        let ry = max(1, r - squash), rx = r + squash * 0.5, n = Int(r.rounded(.up)) + 2
        let mx = Int(x.rounded()), my = Int(up.rounded())
        for dy in -n...n { for dx in -n...n {
            let d = hypot(Double(dx) / (rx + 0.3), Double(dy) / (ry + 0.3))
            if d <= 1 {
                let light = (Double(dy) - Double(dx) * 0.6) / r
                p.set(mx + dx, my + dy, light < -0.85 ? Ice.deep : light < -0.4 ? Ice.shade : light < 0 ? Ice.soft : Ice.white)
            } else if hypot(Double(dx) / (rx + 1.3), Double(dy) / (ry + 1.3)) <= 1 { p.set(mx + dx, my + dy, Ice.line) }
        } }
        // lumps that go round with it, so you can see it roll
        if r > 1.8 { for k in 0..<4 {
            let a = -turn + Double(k) * 1.7, q = r * (k % 2 == 0 ? 0.62 : 0.4)
            let lx = mx + Int((cos(a) * q).rounded()), ly = my + Int((sin(a) * q).rounded())
            p.set(lx, ly, Ice.deep); if r > 4 { p.set(lx + 1, ly, Ice.shade) }
        } }
    }
}

/// What goes on the snowman, in this order.
enum SnowmanBit: Int, CaseIterable {
    case face, carrot, scarf, twigs, hat

    var picture: (rows: [String], ink: [Character: UInt32]) {
        switch self {
        case .face: return (["K.K", "...", "K.K"], ["K": 0x2b2738])
        case .carrot: return (["OOo", ".Oo"], ["O": 0xff8c2e, "o": 0xd96a14])
        case .scarf: return (["RRrRR", "...Rr"], ["R": 0xe5504f, "r": 0xb93a3f])
        case .twigs: return (["B..B", "BBB.", "...B"], ["B": 0x7a5236])
        case .hat: return Self.hatPicture
        }
    }
    static let hatPicture: (rows: [String], ink: [Character: UInt32]) = (["..KKKKK..", "..KkkkK..", "..KkkkK..", "..KRRRK..", "KKKKKKKKK"],
                                                                 ["K": 0x2b2738, "k": 0x4a4257, "R": 0xe5504f])
}

/// The snow on the floor, and what's being built out of it.
final class SnowDay {
    enum Stage: Equatable { case play, roll(Int), dress, admire, rest, melt }

    private struct Fleck { var x: Double, up: Double, vx: Double, vy: Double, life: Double, big: Bool }
    static let high = 58, sizes = [8.0, 6, 5]
    /// How long it's there from the moment it falls, and how long it then takes to melt.
    static let stays = trial ?? 600, melting = 50.0
    /// `--snow 30`: only stays 30 seconds, for watching it leave.
    private static let trial = CommandLine.arguments.firstIndex(of: "--snow").flatMap { i in CommandLine.arguments.dropFirst(i + 1).first.flatMap(Double.init) }
    private var leaves = 0.0                                         // by the real clock: the app's own nearly stops while the pets are hidden or the Mac sleeps
    private static var clock: Double { Date().timeIntervalSinceReferenceDate }
    private var melts = SnowDay.melting                              // quicker when it's cleared away by hand
    static let playFor = 15.0                                        // before the first ball

    private(set) var stage: Stage?
    private(set) var t = 0.0, stageT = 0.0
    private(set) var left: CGFloat = 0, floor: CGFloat = 0, s: CGFloat = 4
    private(set) var wide = 0, start = 0.0, man = 0.0, dir = 1.0      // cells: where Noodle landed, the snowman, which side the balls come from
    private var full: [Double] = [], worn: [Double] = []
    private(set) var ball: Snowball?, balls: [Snowball] = []
    private(set) var bits = 0                                        // how much of it is dressed
    private var flying: (bit: SnowmanBit, x: Double, up: Double, t: Double)?
    private var tossed: (x: Double, up: Double, t: Double)?
    private var flecks: [Fleck] = []
    private(set) weak var worker: Pet?
    private var lastWorker: ObjectIdentifier?
    private var seats: [ObjectIdentifier: Double] = [:]
    private var back: SnowPicture, front: SnowPicture
    private var windows: [(panel: Panel, view: SnowView)] = []
    private struct Hollow { var from: Double, to: Double, k = 0.0, used = true }
    private var hollows: [ObjectIdentifier: Hollow] = [:]              // where a pet sits with its laptop, book or snack
    private var still = false                        // nobody's in it and nothing falls: nothing to draw
    private var shown = false, sinceDrawn = 1.0, nextLook = 0.0
    private var dirty = true

    init() { back = SnowPicture(1, 1); front = SnowPicture(1, 1) }

    var on: Bool { stage != nil }
    /// They're still at it: the ones who are free come over.
    var busy: Bool { stage != nil && stage != .rest && stage != .melt }
    var fps: Double {
        guard on, shown, !still else { return 0 }
        switch stage {
        case .rest: return flecks.isEmpty ? 0 : 15
        case .melt: return melts < Self.melting ? 15 : 3
        default: return 15
        }
    }

    func cell(_ x: CGFloat) -> Double { Double((x - left) / s) }
    func point(_ cell: Double) -> CGFloat { left + CGFloat(cell) * s }

    // MARK: Starting and ending

    /// Snow is for winter, with Seasonal looks on.
    static func possible(_ w: World) -> Bool { w.seasonalLooks && (Season.winter.isOn || rehearsing) }
    var lying: Bool { on && stage != .melt }

    /// The menu's snowflake, pressed again: it all melts away in a few seconds.
    func clear() {
        guard lying else { return }
        next(.melt); melts = 5
        tossed = nil; flying = nil
        if let r = ball?.r { ball?.up = r }
    }

    /// Noodle's feet have touched down at `x`. Already snowy: a fresh layer, and it all stays longer.
    func fall(at x: CGFloat, _ w: World) {
        guard Self.possible(w) else { return }
        if on, stage != .melt, cell(x) > 0, cell(x) < Double(wide) {
            worn = worn.map { _ in 0 }; dirty = true
            leaves = Self.clock + Self.stays
            return
        }
        stop()
        s = w.scale
        let main = w.pet!, a = w.area(near: CGPoint(x: x, y: main.y)), room = Int(a.width / s)
        floor = w.floorY(x, a.minY)
        let guests = w.pets.filter { $0.canGather }.count
        wide = min(room, 190 + 32 * max(0, guests - 3))
        dir = x < a.midX ? 1 : -1                                      // the balls are rolled in from the roomy side
        let ahead = Double(wide) * 0.4, at = Double((x - a.minX) / s)
        let from = clamp(dir > 0 ? at - ahead : at - Double(wide) + ahead, 0, Double(room - wide))
        left = (a.minX + CGFloat(from) * s).rounded()
        start = cell(x)
        man = clamp(start + dir * 27, 30, Double(wide) - 30)
        full = (0..<wide).map { i in
            let d = Double(i), edge = min(d, Double(wide - 1 - i))
            let lumps = 0.9 * sin(d * 0.11 + 1) + 0.6 * sin(d * 0.23 + 2.2) + 0.35 * sin(d * 0.61)
            return max(0, (6.2 + lumps) * smooth(edge / 30))
        }
        worn = [Double](repeating: 0, count: wide)
        back = SnowPicture(wide, Self.high); front = SnowPicture(wide, 22)
        melts = Self.melting; leaves = Self.clock + Self.stays; nextLook = 0
        stage = .play; t = 0; stageT = 0; bits = 0; balls = []; ball = nil; seats = [:]; dirty = true; flecks = []
        flying = nil; tossed = nil; worker = nil; lastWorker = nil
        for p in w.pets where p.species == .turtle { _ = seat(p) }        // slow: it gets the patch nearest to it
        for (p, level) in [(back, -1), (front, 2)] {
            let size = CGSize(width: CGFloat(p.w) * s, height: CGFloat(p.h) * s)
            let panel = Panel(size: size), view = SnowView(frame: NSRect(origin: .zero, size: size))
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + level)       // behind the pets, and in front of their feet
            panel.ignoresMouseEvents = true
            panel.contentView = view
            panel.setFrame(NSRect(x: left, y: floor.rounded(), width: size.width, height: size.height), display: false)
            windows.append((panel, view))
        }
    }

    func stop() {
        stage = nil; worker = nil; seats = [:]; hollows = [:]; shown = false; flecks = []
        windows.forEach { $0.panel.orderOut(nil) }
        windows = []
    }

    static let rehearsing = CommandLine.arguments.contains("--snow")
    private var rehearsed = false

    // MARK: Every moment

    func update(_ dt: Double, _ w: World) {
        if Self.rehearsing && !rehearsed && w.t > 3 {
            rehearsed = true
            let noodle = w.pets.first { $0.species == .giraffe }
            if let noodle { noodle.outfit.float = Floater.snowCloud.rawValue; noodle.neckArrive() } else { fall(at: w.pet.x, w) }
        }
        guard let now = stage else { return }
        let clear = !w.hidden && !w.fullscreen && !w.sharing
        if clear != shown {
            shown = clear; dirty = true
            windows.forEach { if clear { $0.panel.orderFrontRegardless() } else { $0.panel.orderOut(nil) } }
        }
        t += dt; stageT += dt
        if t > nextLook {                                              // the Dock came or went, the switch was turned off
            nextLook = t + 1
            guard w.seasonalLooks else { stop(); return }
            if stage != .melt && Self.clock > leaves {                 // time's up, whatever they had got to; gone at once if nobody's looking or the screen was off (nothing runs then) till long after
                if shown && Self.clock < leaves + Self.melting { tossed = nil; flying = nil; if let r = ball?.r { ball?.up = r }; next(.melt); return } else { stop(); return }
            }
            let fl = w.floorY(point(start), floor)
            if abs(fl - floor) > 1 {
                floor = fl
                windows.forEach { $0.panel.setFrameOrigin(NSPoint(x: left, y: fl.rounded())) }
            }
        }
        let here = w.pets.filter { $0.mode == .snow }
        switch now {
        case .play:
            if stageT > Self.playFor && !here.isEmpty { next(.roll(0)) }
        case .roll(let n): roll(n, here, dt)
        case .dress: dress(here, dt)
        case .admire: if stageT > 7 { next(.rest) }
        case .rest: break
        case .melt:
            dirty = true
            windows.forEach { $0.panel.alphaValue = CGFloat(clamp((melts - stageT) / min(5, melts * 0.4), 0, 1)) }
            if stageT > melts || !shown { stop(); return }
        }
        // everyone's off doing something else: it waits a while, then lies there as it is
        if busy && here.isEmpty && t > 20 { if stageT > 120 { ball = nil; next(.rest) } }
        tread(here, dt)
        for i in flecks.indices {
            flecks[i].life -= dt; flecks[i].vy -= 90 * dt
            flecks[i].x += flecks[i].vx * dt; flecks[i].up += flecks[i].vy * dt
        }
        flecks.removeAll { $0.life <= 0 || $0.up < 1 }
        let patting = hollow(dt, w)
        still = here.isEmpty && t > 27 && flecks.isEmpty && stage != .melt && !patting
        sinceDrawn += dt
        if shown && (dirty || !still) && sinceDrawn > (stage == .melt && melts == Self.melting ? 0.3 : 0.06) { sinceDrawn = 0; draw(here) }
    }

    /// Things put down (laptops, books, bowls, a treat) aren't buried: the snow in front of them is patted flat, and
    /// fills in again afterwards. True while it's changing; nothing is redrawn otherwise.
    private func hollow(_ dt: Double, _ w: World) -> Bool {
        for id in hollows.keys { hollows[id]!.used = false }
        func flat(_ id: ObjectIdentifier, _ a: Double, _ b: Double) {
            guard b > 0, a < Double(wide) else { return }
            var h = hollows[id] ?? Hollow(from: a, to: b)
            if a < h.from - 0.5 || b > h.to + 0.5 {                    // it moves its arms: room for the widest of it
                if b < h.from || a > h.to { h = Hollow(from: a, to: b) } else { h.from = min(a, h.from); h.to = max(b, h.to) }
                dirty = true
            }
            h.used = true; hollows[id] = h
        }
        for p in w.pets where p.snowing.props && p.mode != .snow && abs(p.y - floor) < 3 * s {
            guard let c = p.hitCells else { continue }
            flat(ObjectIdentifier(p), cell(p.x + CGFloat(c.0 - p.cx) * p.s), cell(p.x + CGFloat(c.2 + 1 - p.cx) * p.s))
        }
        for it in w.items where it.isFood && it.onGround && !it.held && abs(it.y - floor) < 3 * s {
            flat(ObjectIdentifier(it), cell(it.x - 6 * it.scale), cell(it.x + 6 * it.scale))
        }
        var changing = false
        for (id, h) in hollows {
            let k = clamp(h.k + (h.used ? dt : -dt) * 3, 0, 1)
            if k != h.k { hollows[id]!.k = k; changing = true; dirty = true }
            if k == 0 && !h.used { hollows[id] = nil }
        }
        return changing
    }

    /// How much of the snow in front is left at a column: none over what's been put down, sloping up beside it.
    private func uncovered(_ i: Int) -> Double {
        var most = 1.0
        for h in hollows.values { most = min(most, 1 - smooth(h.k) * (1 - smooth(max(h.from - Double(i) - 1, Double(i) - h.to) / 5))) }
        return most
    }

    private func next(_ s: Stage) { stage = s; stageT = 0; dirty = true; if let worker { lastWorker = ObjectIdentifier(worker) }; worker = nil }

    /// Where they walk (and where a ball has been) the snow is trodden down.
    private func tread(_ here: [Pet], _ dt: Double) {
        func press(_ x: Double, _ half: Int, _ most: Double, _ by: Double) {
            for i in Int(x) - half...Int(x) + half where i >= 0 && i < wide && worn[i] < most { worn[i] = min(most, worn[i] + by); dirty = true }
        }
        for p in here where p.moving && p.hopY == 0 { press(cell(p.x), 3, 1.6 + (Int(cell(p.x)) / 3 % 2 == 0 ? 0.8 : 0), dt * 3) }
        if let ball, ball.up <= ball.r + 2 { press(ball.x, 2, 3, dt * 14) }
    }

    /// Snow kicked up: `to` is which way it mostly flies.
    func spray(_ x: CGFloat, _ n: Int, to: Double = 0, hard: Double = 1) {
        guard shown else { return }
        for _ in 0..<n where flecks.count < 70 {
            flecks.append(Fleck(x: cell(x) + rnd(-3, 3), up: rnd(3, 6), vx: to * rnd(8, 26) * hard + rnd(-7, 7), vy: rnd(14, 34) * hard, life: rnd(0.4, 0.8), big: chance(0.35)))
        }
    }

    // MARK: The snowman

    /// Who's next to do a bit of the work: someone who hasn't just been, in the order of who's best at pushing.
    private func choose(_ here: [Pet], _ order: [Species]) -> Pet? {
        let ready = here.filter { $0.onFloor && !$0.inPlace && $0.snowing.here }
        func rank(_ p: Pet) -> Int { (order.firstIndex(of: p.species) ?? 90) + (ObjectIdentifier(p) == lastWorker ? 50 : 0) + ((cell(p.x) - man) * dir > 0 || order.first == .giraffe ? 0 : 20) }
        return ready.min { rank($0) < rank($1) }
    }

    private func roll(_ n: Int, _ here: [Pet], _ dt: Double) {
        if let from = tossed {                                         // up onto the others
            let k = min(1, (t - from.t) / 0.55), goal = place(n)
            ball?.x = from.x + (goal.x - from.x) * k
            ball?.up = from.up + (goal.up - from.up) * k + 26 * k * (1 - k)
            ball?.turn += dt * 5 * -dir
            if k >= 1 { settle(n) }
            return
        }
        if worker == nil || worker?.mode != .snow {
            worker = choose(here, [.dalmatian, .redPanda, .sheep, .fox, .goose, .ginger, .calico, .tuxedo, .siamese, .rat, .parrot, .turtle, .shark, .giraffe])
            worker?.snowing.begin(.push)
        }
        guard let p = worker, let b = ball, p.snowing.move == .push else { return }
        let goal = n == 0 ? man : man + dir * (Self.sizes[0] + b.r + 1)
        if (b.x - goal) * dir <= 0.5 {
            if n == 0 { settle(0) }
            else if p.snowing.t2 == 0 { p.snowing.t2 = t }             // a push from below with its nose, and up it goes
            else if t - p.snowing.t2 > 0.35 { tossed = (b.x, b.up, t); spray(point(b.x), 5) }
        }
    }

    /// The middle of ball `n` on the snowman.
    private func place(_ n: Int, melted k: Double = 1) -> (x: Double, up: Double) {
        let r = Self.sizes.map { $0 * k }
        let low = r[0], mid = r[0] * 2 + r[1] - 3 * k
        return (man, n == 0 ? low : n == 1 ? mid : mid + r[1] + r[2] - 2.5 * k)
    }

    private func settle(_ n: Int) {
        let at = place(n)
        balls.append(Snowball(x: at.x, up: at.up, r: Self.sizes[n], turn: ball?.turn ?? 0, squash: 1.6))
        ball = nil; tossed = nil
        worker?.snowing.begin(.hop)
        next(n == 2 ? .dress : .roll(n + 1))
    }

    /// The pet pushing has got the ball going at `x`; it grows as it rolls.
    func push(_ p: Pet, _ dt: Double) {
        guard case .roll(let n) = stage, tossed == nil else { return }
        let nose = cell(p.x) - dir * Double((p.noseReach - 1 * p.s) / s)
        if ball == nil { ball = Snowball(x: nose - dir * 2, up: 2, r: 1.6) }
        guard var b = ball else { return }
        let grown = Self.sizes[n], x = nose - dir * (b.r - 0.5)
        if (b.x - x) * dir > 0 {
            let moved = abs(b.x - x)
            b.turn += moved / max(1.5, b.r) * -dir; b.x = x
            b.r = min(grown, b.r + moved * (grown - 1.6) / 30)
        }
        b.up = b.r + 0.5
        ball = b
    }
    /// Where a ball is first rolled from.
    var rollFrom: Double { ball?.x ?? clamp(man + dir * 58, 26, Double(wide) - 26) }

    private func dress(_ here: [Pet], _ dt: Double) {
        if let f = flying {
            if t - f.t > 0.4 { flying = nil; bits += 1; balls[balls.count - 1].squash = f.bit == .hat ? 1.2 : 0; spray(point(man), 1) }
            return
        }
        guard bits < SnowmanBit.allCases.count else { next(.admire); here.forEach { $0.snowing.here = true; $0.snowing.begin(.cheer) }; return }
        if worker == nil || worker?.mode != .snow {
            worker = choose(here, [.giraffe, .parrot, .goose])
            worker?.snowing.begin(.dress)
        }
    }
    /// The next bit goes from its mouth onto the snowman.
    func hand(from m: CGPoint) {
        guard stage == .dress, flying == nil, let bit = SnowmanBit(rawValue: bits) else { return }
        flying = (bit, cell(m.x), Double((m.y - floor) / s), t)
    }
    var handing: SnowmanBit? { stage == .dress && flying == nil ? SnowmanBit(rawValue: bits) : nil }

    // MARK: Places

    /// Everyone gets a patch to play in, clear of the others.
    func seat(_ p: Pet) -> Double {
        if let c = seats[ObjectIdentifier(p)] { return c }
        // Noodle stays by the snowman; the rest spread out, those past the end of the balls' way first
        if p.species == .giraffe { seats[ObjectIdentifier(p)] = start; return start }
        var spots: [Double] = []
        for k in 0..<8 { spots.append(man + dir * (76 + 40 * Double(k))); spots.append(start - dir * (36 + 40 * Double(k))) }
        let inside = spots.filter { $0 > 14 && $0 < Double(wide) - 14 }, taken = Array(seats.values)
        let mine = cell(p.x)
        let best = inside.filter { c in taken.allSatisfy { abs($0 - c) > 30 } }.min { abs($0 - mine) < abs($1 - mine) }
        // it's packed: wherever there's most room
        var c = best ?? Double(wide) / 2
        if best == nil {
            var most = -1.0
            for spot in stride(from: 18.0, to: Double(wide) - 18, by: 4) {
                let room = taken.map { abs($0 - spot) }.min() ?? 0
                if room > most { most = room; c = spot }
            }
        }
        seats[ObjectIdentifier(p)] = c
        return c
    }

    /// Round the snowman, to look at it: in the order they already stand in, so nobody has to walk through anybody.
    func view(_ p: Pet, _ here: [Pet]) -> Double {
        let gone = here.filter { $0 !== p && $0.species != .giraffe }
        let mine = seat(p), side = p.species == .giraffe ? -dir : (mine - man) * dir > 0 ? dir : -dir
        if p.species == .giraffe { return man - dir * 27 }
        let nearer = gone.filter { (seat($0) - man) * side > 0 && abs(seat($0) - man) < abs(mine - man) }.count
        let noodle = side == -dir && here.contains { $0.species == .giraffe }
        return clamp(man + side * (Double(nearer) * 35 + (noodle ? 62 : 32)), 14, Double(wide) - 14)
    }

    // MARK: Drawing

    /// How deep it is at a column, right now.
    private func depth(_ i: Int) -> Double {
        let come = smooth((t - abs(Double(i) - start) / 26) / 4)
        let stay = stage == .melt ? 1 - smooth(stageT / melts * 1.1) : 1
        return max(0, full[i] * come - worn[i] * min(1, full[i] / 4)) * stay
    }

    private func draw(_ here: [Pet]) {
        dirty = false
        back.clear(); front.clear()
        let deep = (0..<wide).map { depth($0) }
        // flakes still coming down, fewer and fewer
        let left = 1 - smooth((t - 12) / 14)
        if left > 0 {
            for i in 0..<Int(Double(wide) * 0.22 * left) {
                let u = (t * (0.15 + 0.03 * Double(i % 4)) + Double(i) * 0.381).truncatingRemainder(dividingBy: 1)
                let x = Int((Double(i * 47 % wide) + 2 * sin(t * 1.3 + Double(i))).rounded()), up = Int(Double(Self.high) * (1 - u))
                guard u > 0.06 || i % 3 == 0, u < min(1, t / 2) else { continue }
                back.set(x, up, i % 2 == 0 ? Ice.white : Ice.shade)
                if i % 4 == 0 { back.set(x + 1, up, Ice.shade); back.set(x, up - 1, Ice.shade); back.set(x + 1, up - 1, Ice.deep) }
            }
        }
        heap(&back, deep, Ice.line)
        for p in here { if let b = p.snowing.toy(p, self) { b.draw(&back) } }
        if var b = ball {
            if stage == .melt { let k = 1 - smooth(stageT / melts * 1.1); b.up *= k; b.r *= k }
            b.draw(&back)
        }
        snowman()
        if let b = tossed == nil ? nil : ball { b.draw(&back) }
        // in front of their feet, less than half as deep; and over whoever has its nose in it or is under it
        var low = deep.map { $0 * 0.45 }
        if !hollows.isEmpty { for i in 0..<wide { low[i] *= uncovered(i) } }
        for p in here { if let m = p.snowing.mound(p, self) {
            for i in max(0, Int(m.x - m.half))...max(0, min(wide - 1, Int(m.x + m.half))) where i < wide {
                let q = (Double(i) - m.x) / m.half
                low[i] = max(low[i], m.high * (1 - q * q).squareRoot().clean)
            }
        } }
        heap(&front, low, nil)
        for f in flecks {
            let x = Int(f.x.rounded()), up = Int(f.up.rounded())
            front.set(x, up, Ice.white); if f.big { front.set(x + 1, up, Ice.shade); front.set(x, up - 1, Ice.shade); front.set(x + 1, up - 1, Ice.deep) }
        }
        windows[0].view.show(back); windows[1].view.show(front)
    }

    /// Snow lying: a line along the top, white under it, a little blue lower down.
    private func heap(_ p: inout SnowPicture, _ deep: [Double], _ line: UInt32?) {
        let h = deep.map { Int($0.rounded()) }
        for i in 0..<wide where h[i] > 0 {
            for up in 0..<h[i] {
                let dots = (i * 7 + up * 13) % 23
                p.set(i, up, up == h[i] - 1 ? Ice.white : dots == 0 ? Ice.shade : up == 0 && line != nil ? Ice.shade : dots < 4 ? Ice.soft : Ice.white)
            }
            let beside = max(i > 0 ? h[i - 1] : 0, i < wide - 1 ? h[i + 1] : 0)
            let raised = line == nil && deep[i] > full[i] * 0.45 + 1.2       // a mound in front gets the line as well
            let ink = line ?? (raised ? Ice.line : Ice.shade)
            for up in h[i]..<max(h[i] + 1, beside) { p.set(i, up, ink) }
        }
    }

    private func snowman() {
        guard !balls.isEmpty else { return }
        let k = stage == .melt ? 1 - 0.75 * smooth(stageT / melts) : 1
        for (n, var b) in balls.enumerated() {
            let at = place(n, melted: k)
            b.up = at.up; b.r = Self.sizes[n] * k
            b.draw(&back)
            if balls[n].squash > 0 { balls[n].squash = max(0, balls[n].squash - 0.3); dirty = true }
        }
        let mx = Int(man.rounded()), side = Int(dir)
        if balls.count == 3 {
            let head = Int(place(2, melted: k).up.rounded()), chest = Int(place(1, melted: k).up.rounded())
            let small = k < 0.6
            func ink(_ x: Int, _ up: Int, _ c: UInt32) { back.set(mx + x * side, up, c) }
            if bits > 0 {
                for x in [-1, 3] { ink(x, head + 1, 0x2b2738); ink(x, head + 2, 0x2b2738) }
                if !small { for (x, y) in [(-1, -2), (0, -3), (1, -3), (2, -3), (3, -2)] { ink(x, head + y, 0x2b2738) } }
                if !small { for y in [2, -1] { ink(1, chest + y, 0x2b2738) } }
            }
            if bits > 1 { for (x, y, c) in [(1, 0, 0xff8c2e), (2, 0, 0xff8c2e), (3, 0, 0xff8c2e), (4, 0, 0xff8c2e), (5, 0, 0xd96a14), (1, -1, 0xd96a14), (2, -1, 0xd96a14)] as [(Int, Int, UInt32)] { ink(x, head + y, c) } }
            if bits > 3 {                                              // two twigs, held out low
                for (n, s) in [(0, -1), (1, 1)] {
                    for (i, y) in [0, 0, -1, -1, -2, -2].enumerated() { back.set(mx + s * (Int(6 * k) + i), chest + y + n, 0x7a5236) }
                    back.set(mx + s * (Int(6 * k) + 4), chest + n, 0x7a5236); back.set(mx + s * (Int(6 * k) + 5), chest + 1 + n, 0x7a5236)
                }
            }
            if bits > 2 {
                let y = head - Int((5 * k).rounded())
                for x in -4...4 { ink(x, y, 0xe5504f); if abs(x) < 4 { ink(x, y - 1, x % 3 == 0 ? 0xffe9d8 : 0xb93a3f) } }
                for d in 2...5 { ink(-3, y - d, d == 4 ? 0xffe9d8 : 0xe5504f); ink(-2, y - d, d == 4 ? 0xffe9d8 : 0xb93a3f) }
            }
            if bits > 4 { back.sprite(mx - 4, head + Int((4 * k).rounded()), SnowmanBit.hatPicture.rows, SnowmanBit.hatPicture.ink) }
        }
        // the next thing, on its way over from someone's mouth
        if let f = flying {
            let q = min(1, (t - f.t) / 0.4), goal = place(f.bit == .twigs ? 1 : 2), pic = f.bit.picture
            let up = goal.up + (f.bit == .hat ? 6 : f.bit == .scarf ? -4 : 0)
            back.sprite(Int((f.x + (goal.x - f.x) * q).rounded()) - pic.rows[0].count / 2, Int((f.up + (up - f.up) * q + 24 * q * (1 - q)).rounded()), pic.rows, pic.ink)
        } else if let bit = handing, let p = worker, p.snowing.move == .dress, p.snowing.t > 0.55 {
            let m = p.mouthPoint(), pic = bit.picture
            back.sprite(Int(cell(m.x).rounded()) + (dir > 0 ? 0 : -pic.rows[0].count), Int(Double((m.y - floor) / s).rounded()) - 1, pic.rows, pic.ink)
        }
    }
}

private extension Double { var clean: Double { isNaN ? 0 : self } }

final class SnowView: NSView {
    private var picture: CGImage?
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.magnificationFilter = .nearest
    }
    required init?(coder: NSCoder) { fatalError() }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.contents = picture }
    func show(_ p: SnowPicture) { picture = p.image(); needsDisplay = true }
}

// MARK: - Playing in it

enum SnowMove {
    case look, sniff, dash, bow, plow, tumble, dive, hop, tread, shake, dig, bathe, slide, tunnel, tuck, taste, nuzzle, snowball,
         push, dress, watch, cheer
}

/// What a pet is up to in the snow.
struct SnowPlay {
    var move = SnowMove.look, t = 0.0, t2 = 0.0, long = 1.0, step = 0
    var here = false                         // has got to its patch
    var from: CGFloat = 0, to: CGFloat = 0
    var cap = 0.0                            // snow on its head and back (0 to 1)
    var solo = 0                             // playing by itself afterwards: moves left
    var nextJoin = 0.0
    var props = false                        // it has something on the floor in front of it: a laptop, a book, a snack

    mutating func begin(_ m: SnowMove, _ long: Double = 1) {
        move = m; t = 0; t2 = 0; self.long = long
        if m == .push || m == .dress { step = 0 }                      // (not in place for it yet)
    }

    /// The little ball a parrot pushes about.
    func toy(_ p: Pet, _ day: SnowDay) -> Snowball? {
        guard move == .snowball, here else { return nil }
        let r = min(2.6, 1.4 + t * 0.4)
        return Snowball(x: day.cell(p.x) + Double(p.facing) * (Double(p.noseReach / day.s) + r - 1), up: r + 2, r: r, turn: Double(p.facing) * -day.cell(p.x) / r)
    }

    /// Snow heaped over it, in front of the picture.
    func mound(_ p: Pet, _ day: SnowDay) -> (x: Double, half: Double, high: Double)? {
        let x = day.cell(p.x), f = Double(p.facing), k = min(1, t / 0.25, max(0, long - t) / 0.25)
        switch move {
        case .tunnel where here: return (x, 13, 9 * k)
        case .tumble where here && p.species != .shark: return (x, 17, 3.4 * k)            // sunk into it
        case .plow where here: return (x + f * Double(p.noseReach / day.s), 8, 5.5 * k)
        case .dive where here && t > 2.5 && p.hopY == 0: return (x + f * Double(p.noseReach / day.s - 3), 9, 9 * min(1, (long - t) / 0.2))
        default: return nil
        }
    }
}

extension Species {
    /// How it plays in the snow, over and over: what, and for how long.
    fileprivate var snowMoves: [(SnowMove, Double)] {
        switch self {
        case .dalmatian: return [(.bow, 1), (.dash, 4), (.plow, 1.8), (.tumble, 2.6), (.shake, 1), (.dash, 4)]
        case .fox: return [(.dive, 4.4), (.shake, 0.9), (.sniff, 1.4), (.dash, 4), (.look, 1.2)]
        case .ginger: return [(.look, 1.4), (.hop, 0.9), (.dash, 4), (.dig, 1.6), (.hop, 0.9)]
        case .siamese: return [(.sniff, 1.4), (.shake, 0.9), (.look, 2.2), (.tread, 3)]                       // not so sure about it
        case .calico: return [(.dig, 1.8), (.hop, 0.9), (.look, 1.6), (.tumble, 2)]
        case .tuxedo: return [(.look, 1.6), (.tread, 2.4), (.hop, 0.9), (.sniff, 1.2), (.shake, 0.9)]
        case .redPanda: return [(.tumble, 2.8), (.hop, 0.9), (.look, 1.2), (.tumble, 2.2), (.shake, 0.9)]
        case .rat: return [(.tunnel, 2.6), (.look, 1.4), (.tunnel, 2.6), (.shake, 0.8)]
        case .sheep: return [(.nuzzle, 3.2), (.hop, 1.8), (.look, 1.2)]
        case .goose: return [(.sniff, 1.6), (.bathe, 2.2), (.shake, 0.9), (.slide, 1.8), (.look, 1)]
        case .parrot: return [(.snowball, 3.4), (.hop, 1), (.snowball, 3.4), (.look, 1)]
        case .turtle: return [(.sniff, 2), (.look, 2.4), (.tuck, 4), (.look, 2)]
        case .shark: return [(.slide, 1.8), (.look, 1.2), (.tumble, 2), (.slide, 1.8)]
        case .giraffe: return [(.taste, 3), (.look, 1.4), (.sniff, 2)]
        case .bat: return [(.look, 3)]
        }
    }
}

extension Pet {
    /// Puff in the snow: its nose down in it, pushed slowly along and back. Nothing to eat there, so no biting or chewing.
    func snowNosePose(_ p: inout Pose, _ k: Double, blink: Bool) {
        var z = Graze(0, left: 9)
        z.down = Int((6 * smooth(k / 0.6)).rounded())
        z.along = z.down < 4 ? 0 : Int((1.5 - 1.5 * cos((k - 0.6) * 1.6)).rounded())
        p.stance = .stand; p.graze = z; p.mouth = .closed; p.bob = 0
        p.eyes = blink ? .closed : .happy
    }
}

extension Pet {
    /// Snow on the floor and free to go: over it comes. True: it's busy with that now.
    func snowTime(_ dt: Double) -> Bool {
        let snow = world.snow
        if mode == .snow { snowThink(dt); return true }
        snowing.cap = max(0, snowing.cap - dt * (act == .shakeOff && mode == .idle ? 1 : 0.05))
        guard t > snowing.nextJoin, stillness < 2, canGather, !world.typingNow, !world.videoPlaying, edge == 0, !inAir, pal == nil,
              world.idleSecs < sleepThreshold, !isAsleep, snow.t > 1.6 + Double(petIndex) * 0.7,
              ![.held, .glide, .drift, .landing, .dizzy, .eating, .study, .waking, .agenda, .yawning, .ball, .butterfly, .party, .cheer].contains(mode),
              abs(y - snow.floor) < 30, area().contains(CGPoint(x: snow.point(snow.start), y: y + 1)) else { return false }
        if !snow.busy {                                                // it's only lying there: a little play now and then
            guard snow.stage == .rest, mode == .idle, act != .press, !inPlace, chance(dt / 100) else { return false }
        }
        let cap = snowing.cap
        snowing = SnowPlay(); snowing.cap = cap; snowing.solo = snow.busy ? 0 : 3; snowing.step = -1
        setMode(.snow)
        return mode == .snow
    }

    /// Enough: the last of it is shaken off (the rest melts, see `snowTime`).
    private func leaveSnow() {
        snowing.nextJoin = t + 6; snowing.here = false
        if family == .turtle || family == .bat || inPlace { greetOrIdle(); return }
        setMode(.idle); act = .shakeOff; actT = 0; actDur = 1
    }

    private func nextSnowMove() {
        if snowing.solo > 0 { snowing.solo -= 1; if snowing.solo == 0 { leaveSnow(); return } }
        if !inPlace && abs(x - world.snow.point(world.snow.seat(self))) > 26 * world.scale { snowing.here = false; return }        // back from the work
        let list = species.snowMoves
        snowing.step = snowing.step < 0 ? (snowing.solo > 0 ? Int.random(in: 0..<list.count) : 0) : (snowing.step + 1) % list.count
        let (m, long) = list[snowing.step]
        snowing.begin(m, long * rnd(0.9, 1.15))
        let seat = world.snow.point(world.snow.seat(self)), far = (family == .rodent || species == .dalmatian ? 14 : 10) * world.scale
        snowing.from = x
        snowing.to = clamp(x > seat ? seat - far : seat + far, world.snow.point(12), world.snow.point(Double(world.snow.wide) - 12))
        if species == .giraffe { return }
        if m == .dive || m == .plow { facing = snowing.to > x ? 1 : -1 }                       // back towards the middle of its patch
        else if ![.dash, .slide, .tunnel, .snowball].contains(m), chance(0.4) { facing = -facing; turnAt = t }
    }

    private func snowThink(_ dt: Double) {
        let snow = world.snow
        moving = false; running = false
        snowing.t += dt
        if ambientInterrupt(skipMusic: true) { snowing.nextJoin = t + 4; snowing.here = false; return }
        guard snow.lying, snow.busy || snowing.solo > 0 else { leaveSnow(); return }
        if snow.t < 18 { snowing.cap = min(0.7, snowing.cap + dt / 16) }
        if inPlace { snowing.here = true }
        // off to its patch first, a bit quicker than a stroll
        if !snowing.here {
            let target = snow.point(snow.seat(self)), quick: CGFloat = family == .turtle ? 45 : species == .giraffe ? 60 : 120
            if go(target, speed: quick, dt, run: quick > 100) { snowing.here = true; moving = false; running = false; nextSnowMove() } 
            return
        }
        switch snowing.move {
        case .push: pushThink(dt); return
        case .dress: dressThink(dt); return
        case .cheer:
            if grounded && Int(snowing.t / 0.9) != Int((snowing.t - dt) / 0.9), chance(0.6) { hopV = CGFloat(rnd(120, 190)) * s / 4 }
            if snowing.t > 1 && snowing.t - dt <= 1 { if petIndex % 2 == 0 { hearts(2) } }
            if snowing.t < 0.6 && snowing.t - dt <= 0.1 && snow.view(self, []) == snow.man - snow.dir * 27 { say(["TA-DA!"], 3) }
            face(toward: CGPoint(x: snow.point(snow.man), y: y), dead: 0)
            return
        default: break
        }
        // the last touches: everyone stops to watch
        if snow.stage == .dress || snow.stage == .admire {
            if !inPlace && !go(snow.point(snow.view(self, world.pets.filter { $0.mode == .snow })), speed: family == .turtle ? 30 : 70, dt) { snowing.move = .watch; return }
            moving = false
            face(toward: CGPoint(x: snow.point(snow.man), y: y), dead: 0)
            if snowing.move != .watch { snowing.begin(.watch) }
            return
        }
        if snowing.t >= snowing.long && hopY == 0 && hopV == 0 { nextSnowMove(); return }
        let every = { (n: Double) in Int(self.snowing.t / n) != Int((self.snowing.t - dt) / n) }
        let ahead = x + CGFloat(facing) * noseReach
        switch snowing.move {
        case .dash:
            if go(snowing.to, speed: 185, dt, run: true) { moving = false; running = false; snowing.long = min(snowing.long, snowing.t + 0.25) }
            else if every(0.09) { snow.spray(x, 2, to: -Double(facing)) }
        case .plow:
            _ = go(x + CGFloat(facing) * 60, speed: 55, dt); moving = false
            snowing.cap = 1
            if every(0.1) { snow.spray(ahead, 2, to: Double(facing), hard: 0.7) }
        case .slide:
            let k = 1 - snowing.t / snowing.long
            _ = go(snowing.to, speed: 150 * max(0.05, k * k), dt); moving = false; running = false
            if k > 0.3 && every(0.08) { snow.spray(ahead, 2, to: Double(facing), hard: 0.8) }
        case .tunnel:
            if snowing.t > 0.3 && snowing.long - snowing.t > 0.3 { _ = go(snowing.to, speed: 70, dt); moving = false }
            if snowing.t < 0.3 || snowing.long - snowing.t < 0.2 { if every(0.08) { snow.spray(x, 3) } } else if every(0.3) { snow.spray(ahead, 1) }
            snowing.cap = 1
        case .snowball:
            if go(snowing.to, speed: 22, dt) { snowing.long = snowing.t }
        case .dive:                                                    // it listens, springs up, and comes down nose first
            if snowing.t >= 1.7 && snowing.t - dt < 1.7 { hopV = 420 * s / 4; if !inPlace { leapV = CGFloat(facing) * 60 * s / 4 } }
            if snowing.t2 == 0 && snowing.t > 2 && hopY == 0 { snowing.t2 = snowing.t; snowing.t = max(snowing.t, 2.51); snow.spray(ahead, 14, hard: 1.2); snowing.cap = 1 }
        case .hop:
            if hopY == 0 && hopV == 0 && t - landedAt > 0.1 && snowing.long - snowing.t > 0.5 { hopV = CGFloat(rnd(220, 300)) * s / 4 }
            if t - landedAt < dt * 1.5 { snow.spray(x, 6) }
        case .tumble:
            if every(0.12) { snow.spray(x + CGFloat(rnd(-9, 9)) * world.scale, 1) }
            if every(1.1) && species != .shark { facing = -facing; turnAt = t }              // and the other way
            snowing.cap = min(1, snowing.cap + dt / 2)
        case .dig: if every(0.1) { snow.spray(ahead, 2, to: -Double(facing)) }
        case .bathe: if every(0.09) { snow.spray(x, 2) }; snowing.cap = 0.8
        case .shake: if snowing.t > 0.2 && snowing.cap > 0 { snow.spray(x, 10, hard: 1.1); snowing.cap = 0 }
        case .nuzzle: if every(0.5) { snow.spray(ahead, 1, to: Double(facing), hard: 0.6) }
        case .tuck: snowing.cap = 1
        default: break
        }
    }

    /// Rolling one of the snowman's balls: round to the back of it, nose down, and push.
    private func pushThink(_ dt: Double) {
        let snow = world.snow
        guard snow.worker === self else { nextSnowMove(); return }
        let behind = snow.point(snow.rollFrom + snow.dir * (Double(noseReach / world.scale) + (snow.ball?.r ?? 1)))
        if snowing.step != -2 {
            if !go(behind, speed: family == .turtle ? 40 : 95, dt) { return }
            snowing.step = -2; snowing.t = 0
        }
        moving = false
        facing = snow.dir > 0 ? -1 : 1
        if snowing.t2 > 0 { return }                                   // tossing it up
        if snowing.t < 0.9 && snow.ball == nil {                       // scraping a first handful together
            if Int(snowing.t / 0.1) != Int((snowing.t - dt) / 0.1) { snow.spray(x + CGFloat(facing) * noseReach, 1) }
            return
        }
        // the heavier it gets the slower it goes
        _ = go(x + CGFloat(facing) * 60, speed: 52 - 2.2 * CGFloat(snow.ball?.r ?? 0), dt)
        snow.push(self, dt)
    }

    /// Dressing the snowman: something out of the snow, and up onto it.
    private func dressThink(_ dt: Double) {
        let snow = world.snow
        guard snow.worker === self else { snowing.begin(.watch); return }
        let spot = snow.point(snow.man - snow.dir * (species == .giraffe ? 27 : 10 + Double(noseReach / world.scale)))
        if snowing.step != -3 {
            if !go(spot, speed: 80, dt) { snowing.t = 0; return }
            snowing.step = -3; snowing.t = 0
        }
        moving = false
        facing = snow.dir > 0 ? 1 : -1
        if snow.handing == nil { return }
        if snowing.t > 1.6 { snowing.t = 0 }                           // the last one is on: down for the next
        if snowing.t >= 1.15 && snowing.t - dt < 1.15 { snow.hand(from: mouthPoint()) }
    }

    var underSnow: Bool { mode == .snow && snowing.here && snowing.move == .tunnel && snowing.t > 0.22 && snowing.long - snowing.t > 0.2 }

    func snowPose(_ p: inout Pose, blink: Bool) {
        let k = snowing.t, me = Double(petIndex)
        p.prop = .none; p.phones = false
        if species == .shark { p.chomp = true; p.mouth = .closed }
        if moving && ![.push, .snowball].contains(snowing.move) { if family == .dog { p.mouth = .tongue }; return }
        p.bob = 0
        if family == .dog { p.mouth = .closed }
        if hopY > 0 {
            p.eyes = .happy
            if isBird { p.arm = Int(t / 0.125) % 2 == 0 ? .raised : .rest; p.stance = .held; p.phase = t * 6 }
            else { p.stance = .leap; p.tilt = snowing.move == .dive ? clamp(Double(hopV / s) / 200, -0.6, 0.5) : clamp(Double(hopV / s) / 340, -0.22, 0.2) }
            return
        }
        /// Nose down to the snow.
        func down(_ more: Int = 0) {
            switch species {
            case .goose: p.headDX = 4; p.headDY = 20 + more
            case .parrot: p.headDX = 3; p.headDY = 7 + more
            case .giraffe: p.headDY = 4 + more; p.stretch = -3
            case .shark: p.tilt = -0.08
            case .sheep: p.headDY = 4 + more
            default: p.stance = .eat
            }
        }
        switch snowing.move {
        case .look, .watch:
            p.eyes = blink ? .closed : .up
            if snowing.move == .watch || species == .siamese { if !isBird && !species.hoofed && family != .turtle { p.stance = .sit; p.tailUp = false } }
            if species == .dalmatian || species == .fox { p.wag(t, species, 0.8) }
        case .dash: p.eyes = .happy; if family == .dog { p.mouth = .open }
        case .sniff: down(Int(k / 0.3) % 2); p.eyes = blink ? .closed : .open
        case .bow: p.stance = .stretch; p.bow = 1; p.eyes = .happy; p.mouth = .open; p.wag(t, species, 1)
        case .plow: p.stance = .stretch; p.bow = 1; p.eyes = .closed; p.wag(t, species, 1)
        case .tumble:
            p.eyes = .happy; p.mouth = species == .shark ? .closed : .open
            if species == .shark { p.tilt = 0.12 * sin(k * 9); p.slide = Int((1.5 * sin(k * 5)).rounded()) }
            else {                                                     // down in it on its belly, rubbing itself along, head and hips going opposite ways
                let way = sin(k * 7)
                p.stance = .lie; p.slide = Int((1.6 * way).rounded()); p.headDX = -Int((1.4 * way).rounded()); p.headDY = cos(k * 7) > 0.3 ? 1 : 0
                p.wag(t, species, 1)
            }
        case .dive:
            p.eyes = .wide; p.tail = 0
            if k < 1.3 { p.headDX = Int(k / 0.45) == 1 ? 1 : 0; p.headDY = Int(k / 0.45) == 2 ? 1 : 0 }
            else if k < 2.5 { p.stance = .crouch }
            else { p.stance = .stretch; p.bow = 1; p.eyes = .closed; p.tail = 0; p.wag(t, species, 1) }       // only its behind sticks out
        case .hop: p.eyes = .happy; if !isBird && t - landedAt > 0.2 { p.stance = .crouch }
        case .tread: p.stance = .sit; p.tailUp = false; p.knead = Int(k / 0.7) % 2 + 1; p.eyes = blink ? .closed : .open
        case .shake:
            let side = Int(k / 0.1) % 2 == 0 ? 1 : -1
            p.eyes = .closed; p.headDX = side; p.slide = -side
            if isBird { p.arm = side > 0 ? .raised : .rest }
        case .dig: down(); p.eyes = .closed; p.headDX = Int(k / 0.12) % 2
        case .bathe: p.stance = .sit; p.eyes = .closed; p.arm = Int(k / 0.11) % 2 == 0 ? .raised : .rest; p.headDY = Int(k / 0.4) % 2 * 3
        case .slide:
            if species == .goose { p.stance = .lie; p.headDX = 4; p.headDY = 7; p.eyes = .happy } else { p.tilt = -0.06; p.eyes = .happy; p.mouth = k < 1 ? .open : .closed }
        case .tunnel: p.stance = .crouch
        case .tuck: p.stance = k < snowing.long * 0.6 ? .squash : .stand; p.eyes = .happy
        case .taste:                                                   // catching flakes on its long tongue
            let c = k.truncatingRemainder(dividingBy: 1.4)
            p.eyes = .up; p.stretch = 3; if c < 0.8 { p.arm = .lick; p.mouth = .tongue } else { p.eyes = .happy }
        case .nuzzle: snowNosePose(&p, snowing.t, blink: blink)
        case .snowball: p.stance = moving ? .walk : .stand; p.headDX = 2; p.headDY = 5 + Int(k / 0.25) % 2
        case .push:
            if snowing.t2 > 0 {                                        // under it with its nose, then up
                let up = world.snow.t - snowing.t2
                if up < 0.35 { p.stance = .crouch } else { p.headDY = -2; p.eyes = .up }
            } else if snowing.step == -2 && !moving { down(Int(k / 0.15) % 2) }
            else if snowing.step == -2 { p.phase = walkT * 7; p.headDX = 2; p.headDY = species == .goose ? 11 : species == .giraffe ? 5 : 4; p.eyes = blink ? .closed : .open }
        case .dress:
            // down for the next thing, and up with it
            if k < 0.55 { down(); p.eyes = .open } else {
                let up = smooth((k - 0.55) / 0.5) * (1 - smooth((k - 1.3) / 0.3))
                if species == .giraffe { p.stretch = Int((12 * up).rounded()); p.headDY = 0 } else { p.headDY = -Int((2 * up).rounded()) }
                p.eyes = k > 1.15 ? .happy : .up
            }
        case .cheer:
            p.eyes = .happy; p.mouth = Int(k * 3 + me) % 3 == 0 ? .open : .closed
            if !isBird && !species.hoofed && family != .turtle && species != .shark { p.stance = .sit; p.tailUp = false }
            if species == .dalmatian || species == .fox { p.wag(t, species, 1) }
        }
    }

    /// A cap of snow on its head, or all along the tortoise's back.
    func snowOver(_ c: inout Canvas) {
        guard snowing.cap > 0.15, species != .shark, species != .sheep, onFloor || mode == .snow else { return }
        let from = c, whole = family == .turtle, wide = species == .giraffe ? 2 : Int((2 + 4 * snowing.cap).rounded())
        func top(_ x: Int) -> Int? { (0..<from.h).first { from.get(x, $0) != 0 } }
        for x in whole ? cx - 9...cx + 9 : head.x - wide...head.x + wide {
            guard let y = top(x), let l = top(x - 1), let r = top(x + 1), abs(l - y) < 3, abs(r - y) < 3 else { continue }
            c.set(x, y - 1, .white)
            if snowing.cap > 0.6 && (x + y) % 5 != 0 && abs(l - y) < 2 && abs(r - y) < 2 { c.set(x, y - 2, .white) }
        }
    }
}
