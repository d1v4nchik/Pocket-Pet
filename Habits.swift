// Each pet's own little habit: a few seconds it slips in between its everyday moments now and then.
// `habitPose` says how it holds itself, `drawHabit` adds what the usual drawing doesn't have (a box, a cup, a visitor),
// and `habitThink` does the odd heart or sound. Rare on purpose, and drawn with few frames, so it costs next to nothing.

import Cocoa

extension Species {
    /// How long its habit lasts (seconds); nil: it hasn't got one.
    var habitLength: Double? {
        switch self {
        case .goose: return 8.4          // rests on one leg, nods off, nearly topples over
        case .parrot: return 6           // fluffs up and blushes
        case .ginger: return 6.5         // stops halfway through a wash with its tongue still out
        case .siamese: return 5.5        // a long slow blink at you
        case .tuxedo: return 9           // pushes a cup over, looking you in the eye
        case .calico: return 9.6         // hides in a cardboard box
        case .dalmatian: return 5.6      // tips its head one way, then the other
        case .redPanda: return 8         // hugs its own tail
        case .turtle: return 10          // a little bird lands on its shell, and it stands up tall for it
        case .bat: return 8.4            // wraps itself right up and peeks out
        case .shark: return 6            // blows a bubble, until it pops
        case .rat: return 8              // nibbles a crumb of cheese, eyes boggling with joy
        case .sheep: return 7.2            // wiggles its bum
        case .fox, .giraffe: return nil
        }
    }
}

extension Pet {
    /// How fast the habit it's doing plays (1: as written). Slows all of it together, so hearts and words still come at
    /// the right moment: quick little moves need time to be seen at ten frames a second.
    var habitPace: Double {
        switch (species, habitNo) {
        case (.rat, 1): return 0.7                                              // hide and seek in the teacup
        case (.calico, _), (.bat, 0), (.shark, 1), (.fox, _): return 0.75
        case (.ginger, 2), (.tuxedo, _), (.turtle, 1), (.goose, 1), (.rat, 0), (.sheep, 1): return 0.8
        case (.goose, _), (.siamese, _), (.dalmatian, _), (.parrot, _), (.ginger, 1), (.redPanda, 0): return 0.85
        case (.turtle, _), (.shark, _), (.bat, _): return 0.9
        default: return 1
        }
    }

    /// How long each of them lasts (seconds), by number; nil: there isn't one.
    var habitLengths: [Double?] { [species.habitLength] + species.otherHabits.map { Optional($0) } }

    /// How much floor a habit needs before and behind it, in cells from its middle (0: just itself).
    func habitRoom(_ no: Int) -> (ahead: CGFloat, behind: CGFloat) {
        switch (species, no) {
        case (.tuxedo, 0): return (19, 0)
        case (.tuxedo, 1): return (18, 0)
        case (.tuxedo, _): return (32, 0)
        case (.ginger, 2), (.goose, 1): return (20, 0)
        case (.shark, 0): return (28, 0)
        case (.shark, _): return (20, 20)
        case (.calico, _): return (15, 14)
        case (.redPanda, 1): return (17, 17)
        case (.rat, 1): return (12, 9)
        default: return (0, 0)
        }
    }

    /// Room for it on the screen, with nobody standing where the cup or the box goes.
    func habitFits(_ no: Int, facing f: Int) -> Bool {
        let room = habitRoom(no)
        guard room.ahead > 0, edge == 0 else { return true }
        let right = (f > 0 ? room.ahead : room.behind) * s, left = (f > 0 ? room.behind : room.ahead) * s, a = area()
        guard x + right <= a.maxX, x - left >= a.minX else { return false }
        var others = world.pets.filter { $0 !== self && !$0.boxed && abs($0.y - y) < 40 * s }.map { ($0.x, $0.bodyHalf) }
        if let box = world.meetingBox, abs(y - box.floor) < 30 { others.append((box.x, box.half)) }
        return !others.contains { $0.0 >= x ? $0.0 - $0.1 < x + right && right > 0 : $0.0 + $0.1 > x - left && left > 0 }
    }

    /// Nobody does one before this: they're little surprises, not a show with everyone taking turns.
    static var habitsRest = 0.0

    /// A quiet moment with you there to see it: not hungry or tired, not talking, nobody on their way over, and you're
    /// not busy with it or the menu.
    var habitMoment: Bool {
        let w = world
        return t > nextHabit && t > Pet.habitsRest && modeT > (flyMode ? 1.4 : 4) && !inAir && grounded && stillness < 2 && !following
            && (family == .bat ? edge == 2 : edge == 0 && !wallMode && !ceilingMode) && energy > 30 && fullness > 25
            && !mouseInside && !w.menuOpen && !w.cardOpen && !w.typingNow && !w.sharing && w.idleSecs < 90
            && !w.pets.contains { $0 !== self && ($0.visiting === self || $0.mode == .idle && $0.act == .habit) }
    }

    /// Starts one of its habits if it's time for one and there's nothing in the way: never the same one twice in a row
    /// (unless it's the only one), and turned the way there's room.
    func startHabit() -> Bool {
        guard habitMoment else { return false }
        // the robin on top doesn't go with a hat on, and the parrot's tipped heads are drawn bare
        let dressed = species == .sheep && outfit.hat != .none || species == .parrot && (outfit.hat != .none || outfit.neck != .none || outfit.glasses != .none)
        let all = habitLengths
        var able = all.indices.filter { all[$0] != nil && ($0 == 0 || !dressed) }
        if able.count > 1 { able.removeAll { $0 == habitNo } }
        guard let next = able.filter({ habitFits($0, facing: facing) || habitFits($0, facing: -facing) }).randomElement(), let len = all[next] else {
            nextHabit = t + rnd(10, 20)                 // too crowded, or right at the edge: it looks again in a while
            return false
        }
        if !habitFits(next, facing: facing) { facing = -facing; turnAt = t }
        habitNo = next
        act = .habit; actT = 0; actDur = len / habitPace
        // every two to four minutes, a bit less often when you haven't played for a while
        nextHabit = t + actDur + rnd(120, 240) * (t - world.lastPlay > 180 ? 1.5 : 1)
        Pet.habitsRest = t + actDur + rnd(30, 60)
        return true
    }

    /// Done: it stays as it is for a moment before it moves on.
    func restAfterHabit() {
        act = lastStance == .lie ? .lie : lastStance == .sit ? .sit : .stand
        actT = 0; actDur = rnd(2, 4)
    }

    func habitThink(_ dt: Double) {
        func at(_ s: Double) -> Bool { actT * habitPace >= s && (actT - dt) * habitPace < s }
        if habitNo > 0 { otherHabitThink(at: at); return }
        let f = Double(facing), hx = Double(head.x), hy = Double(head.y)
        func heart() { spawn(.softHeart, hx + f * 6, hy - 1, vx: f * 0.3, vy: -2.4, life: 1.8) }
        switch species {
        case .siamese: if at(2.8) { heart() }
        case .parrot: if at(2.2) { heart() }
        case .rat: if at(5) || at(6.2) { heart() }
        case .redPanda: if at(3.4) { heart() }
        case .dalmatian: if at(0.7) { spawn(.question, hx + 1, hy - 4, vy: -2, life: 1.3) }
        case .turtle: if at(4) { heart() }
        default: break
        }
    }

    func habitPose(_ p: inout Pose, blink: Bool) {
        if habitNo > 0 { otherHabitPose(&p, blink: blink); return }
        let k = actT * habitPace
        p.habit = k; p.bob = 0; p.mouth = .closed
        switch species {
        case .goose:
            guard k < 7.2 else { p.eyes = blink ? .closed : .open; return }
            if k < 1.4 { p.eyes = blink ? .closed : .open }
            else if k < 4.6 {                                   // nodding off: its head sinks a little at a time
                p.eyes = k < 2 ? .half : .closed; p.headDY = min(5, Int((k - 1.4) * 1.8))
                p.lean = k > 3.8 ? 1 : 0
            } else if k < 6.6 {                                 // whoa: tipping, wings out, the other way, steady
                p.eyes = .wide; p.lean = k < 5 ? 2 : k < 5.5 ? -2 : k < 6 ? 1 : 0
                p.arm = Int(k / 0.12) % 2 == 0 ? .raised : .rest
                p.mouth = k < 5.2 ? .open : .closed
            } else { p.eyes = .open }
        case .parrot:
            p.eyes = k < 0.6 ? .open : k < 5.2 ? .happy : .open
            p.headDY = k > 0.6 && k < 5.2 ? 1 : 0; p.headDX = [0, 0, -1, -1, 0, 0][min(5, Int(k))]
        case .ginger:
            p.stance = .sit; p.tailUp = false
            if k < 1.6 { p.eyes = .closed; p.arm = .lick; p.mouth = Int(k / 0.2) % 2 == 0 ? .tongue : .closed; p.headDY = p.mouth == .tongue ? 1 : 0 }
            else { p.eyes = blink || (k > 3.6 && k < 3.75) ? .closed : .open }
        case .siamese:
            p.stance = .sit; p.tailUp = false
            p.eyes = k < 0.9 ? .open : k < 1.6 ? .half : k < 3 ? .closed : k < 3.8 ? .half : .open
            p.blush = k > 1.6 && k < 5
        case .tuxedo:
            p.stance = .sit; p.tailUp = false; p.tail = t * 3
            let push = [1.4, 3.2, 5].contains { k >= $0 && k < $0 + 0.5 }
            p.eyes = push || k > 6.4 ? .open : blink ? .closed : .open
            p.headDX = k < 0.8 || (k > 2.1 && k < 2.9) || (k > 3.9 && k < 5.6) ? 0 : k < 6.4 ? 1 : -1       // (at you, then at the cup)
            if k > 6.4 { p.eyes = blink ? .closed : .up }                                                       // who, me?
        case .calico:
            p.stance = .sit; p.tailUp = false
            p.eyes = blink ? .closed : k > 6 && k < 8.4 ? .happy : .open
            p.headDX = k > 2.6 && k < 3.3 ? -1 : k > 3.3 && k < 4 ? 1 : 0
        case .dalmatian:
            p.stance = .sit; p.tailUp = false; p.tail = t * 1.6
            p.eyes = blink ? .closed : .open
        case .redPanda:
            p.stance = .sit; p.tailUp = false; p.blush = k > 0.8
            p.eyes = k < 0.8 ? .open : k < 6.8 ? .happy : .open
            p.headDY = k > 0.8 && k < 6.8 ? 1 : 0
            p.headDX = k > 1.6 && k < 5.6 ? Int(k / 0.8) % 2 : 0                                              // rubbing its cheek on it
        case .turtle:
            let up = k > 2.2 && k < 8.2
            p.rise = !up ? 0 : k < 2.6 || k > 7.8 ? 1 : 2
            p.stance = p.rise == 2 ? .stretch : .stand
            p.eyes = blink ? .closed : k < 2.2 ? .up : up ? .happy : .open
        case .bat:
            p.eyes = blink || (k > 5.4 && k < 5.55) ? .closed : .open
        case .shark:
            p.stance = .stand; p.chomp = true
            p.eyes = k < 4 ? .open : k < 4.8 ? .wide : .open
            if k >= 4 && k < 4.8 { p.tilt = 0.1; p.mouth = .open } else if k >= 4.8 { p.mouth = .open }
        case .rat:
            p.stance = .sit
            if k < 4.6 { p.arm = .toMouth; p.headDY = Int(k / 0.14) % 2; p.eyes = blink ? .closed : .open }
            else { p.eyes = .open }
        case .sheep:
            p.stance = .stand; p.eyes = k > 0.5 && k < 6.8 ? .happy : .open
            p.blush = true
        case .fox, .giraffe: break
        }
    }
}

/// 0 before `a`, 1 after `b`, easing in and out in between.
func ease(_ k: Double, _ a: Double, _ b: Double) -> Double {
    let q = min(1, max(0, (k - a) / (b - a)))
    return q * q * (3 - 2 * q)
}

/// How much of something is there, 0 to 1: it comes up between the first two times and goes down again between the last two.
func there(_ k: Double, _ up: ClosedRange<Double>, _ down: ClosedRange<Double>) -> Double {
    ease(k, up.lowerBound, up.upperBound) - ease(k, down.lowerBound, down.upperBound)
}

extension Canvas {
    /// Draws something `tall` rows high that comes up out of the ground and goes back down into it, all in one piece:
    /// `amount` 1 stands on the ground row, 0 is out of sight below it.
    mutating func grounded(_ amount: Double, tall: Int, _ draw: (inout Canvas) -> Void) {
        let down = tall - Int((Double(tall) * amount).rounded()), g = h - 2
        guard down < tall else { return }
        var s = Canvas(w, h)
        draw(&s)
        for y in down...g { for x in 0..<w { let v = s.px[(y - down) * w + x]; if v != 0 { px[y * w + x] = v } } }
    }
}

private let finch = ["..YYY.", "..YEYb", "SYSSYY", ".YYYY.", "...f.."], finchFly = ["S..SYYY.", ".S.SYYEYb", "..YSYYYY.", "SSYYYYY.."], finchFlap = ["....YYY.", "....YYEYb", "SSYSSYYY.", "..YSYYY..", "...S....."]
private let finchMap: [Character: Col] = ["Y": .popYellow, "S": .cookieDark, "E": .lapDark, "b": .popRed, "f": .handle]

/// What its habit adds on top of the pet as drawn (facing right, before the outline goes round everything).
/// Gives back where a loose thing of its is (a bird, a crumb), for when the habit is cut off.
@discardableResult
func drawHabit(_ c: inout Canvas, _ sp: Species, _ p: Pose, _ a: Anchors, cx: Int) -> (x: Int, y: Int)? {
    let k = p.habit, g = c.h - 2
    guard k >= 0 else { return nil }
    if p.habitNo > 0 { return drawOtherHabit(&c, sp, p, a, cx: cx) }
    let hatted = p.outfit.hat != .none
    /// A sprite with its own line round it, for something in front of the pet.
    func front(_ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col]) {
        var s = Canvas(c.w, c.h)
        s.sprite(x, y, rows, map); s.outline()
        for i in s.px.indices where s.px[i] != 0 { c.px[i] = s.px[i] }
    }
    switch sp {
    case .goose:
        guard k > 0.4 && k < 6.6 else { return nil }
        for y in (g - 2)...g { for x in (cx - 5)...(cx + 5) where c.get(x, y) == Col.feet.rawValue { c.set(x, y, .clear) } }
        c.rect(cx - 1, g - 2, 1, 2, .feet); c.hline(cx - 1, cx + 1, g, .feet)
        c.hline(cx + 3, cx + 5, g - 3, .feet); c.set(cx + 5, g - 4, .feet)                                 // the other foot, tucked up in its feathers
    case .parrot:
        guard k > 0.6 && k < 5.2 else { return nil }
        // the bare skin of its cheek goes pink, and the feathers round it puff out
        for y in a.headTop...(a.headTop + 10) { for x in (a.headX - 7)...(a.headX + 5) where c.get(x, y) == Col.belly.rawValue { c.set(x, y, .blush) } }
        let puffed = k > 0.9
        if puffed {
            func edge(_ y: Int, _ from: Int, _ dir: Int) -> Int? { var x = from; for _ in 0..<14 { if c.get(x, y) != 0 { return x }; x += dir }; return nil }
            for (i, y) in stride(from: a.headTop + 3, through: a.headTop + 9, by: 2).enumerated() {
                if let x = edge(y, a.headX - 12, 1) { c.set(x - 1, y, i % 2 == 0 ? .body : .bodyShade) }
            }
            if !hatted { for (dx, h) in [(-2, 1), (0, 2), (2, 1)] {
                let x = a.headX + dx
                if let y = (0..<c.h).first(where: { c.get(x, $0) != 0 }) { for q in 1...h { c.set(x, y - q, .body) } }
            } }
        }
    case .ginger:
        guard k >= 1.6 && k < 5.9, let l = a.eyes.first, let r = a.eyes.last else { return nil }
        let x = (l.0 + r.0) / 2 + 1, y = l.1 + 3
        c.rect(x - 1, y, 2, 2, .tongue); c.set(x, y + 1, .nose)
    case .tuxedo:
        // the cup: nudged twice, then over it goes
        let slid = k < 1.6 ? 0 : k < 3.4 ? 1 : 3, x = cx + 10 + slid
        let push = [1.4, 3.2, 5].first { k >= $0 && k < $0 + 0.5 }
        // the spill dries up first, then the cup sinks away
        drawCup(&c, x, g, k, shown: there(k, 0...0.9, 7.9...8.8), wet: 1 - ease(k, 7, 7.9))
        if let push { reachOut(&c, from: cx + 5, to: x - 1, g: g, k - push) }
    case .calico:
        let rise = Int((10 * there(k, 0...0.6, 8.7...9.5)).rounded())
        let duck = boxDuck(k)
        if duck > 0 {
            let was = c
            for y in 0..<c.h { for x in 0..<c.w { c.px[y * c.w + x] = y >= duck ? was.px[(y - duck) * c.w + x] : 0 } }
        }
        guard rise > 0 else { return nil }
        let top = g - rise + 1, L = cx - 11, R = cx + 9
        for y in top...(g + 1) where y < c.h { for x in (L - 1)...(R + 1) { c.set(x, y, .clear) } }
        c.hline(L - 1, R + 1, top - 1, .outline)
        drawBox(&c, cx, g, shown: Double(rise) / 10)
    case .dalmatian:
        let to = k < 0.4 || k > 5 ? 0.0 : k < 0.55 ? 0.12 : k < 2.5 ? 0.26 : k < 2.7 ? 0 : k < 4.8 ? -0.26 : -0.12
        // round puzzled eyes and a button nose, put on after the head is tipped so they stay clear little squares
        let face = to != 0 && p.outfit.glasses == .none && p.eyes != .closed && a.eyes.count == 2
        let ey = a.eyes.first?.1 ?? 0
        if face { c.rect(a.eyes[0].0, ey - 2, a.eyes[1].0 + 2 - a.eyes[0].0, 6, .body) }
        tipHead(&c, a, to)
        guard face else { return nil }
        func tipped(_ x: Double, _ y: Double) -> (Int, Int) {
            let u = x - Double(a.headX), v = y - Double(a.headTop + 5)
            return (Int((u - to * v).rounded()) + a.headX, Int((v + to * u).rounded()) + a.headTop + 5)
        }
        for e in a.eyes { let (x, y) = tipped(Double(e.0), Double(ey)); c.rect(x, y, 2, 2, .eye) }
        let (nx, ny) = tipped(Double(a.eyes[0].0 + a.eyes[1].0) / 2, Double(ey + 3)); c.hline(nx, nx + 1, ny, .eye)
    case .redPanda:
        guard k > 0.8 && k < 6.8 else { return nil }
        for y in 0...g { for x in 0..<(cx - 6) { c.set(x, y, .clear) } }        // its tail isn't behind it...
        front(cx - 7, g - 11, [                                                       // ... it's in its arms
            ".......aaaa..", "......aaaaaa.", "......oooooo.", "......oooooo.", "......rrrrrr.", "......oooooo.", ".....oooooo..",
            "....orrrrr...", "...ooorrr....", "oorroooo.....", "oorrooo......", ".orro........"], ["a": .accent, "o": .body, "r": .mark2])
        front(cx - 3, g - 6, ["mmm", ".mm"], ["m": .mark]); front(cx + 4, g - 7, ["mmm", "mm."], ["m": .mark])
    case .turtle:
        let x0 = cx - 5
        guard let top: Int = (0..<c.h).first(where: { c.get(x0, $0) != 0 }) else { return nil }
        let flap = Int(k / 0.1) % 2 == 0
        if k < 1.6 || k > 8.6 {
            // in over its head from the front, and off again behind
            let q = k < 1.6 ? 1 - k / 1.6 : (k - 8.6) / 1.4, s = k < 1.6 ? 1.0 : -1.0
            let x = x0 - 2 + Int(s * q * 40), y = top - 4 - Int(q * 20)       // (all the way from outside, and out of sight again)
            let art = flap ? finchFly : finchFlap
            c.sprite(x, y, art.map { String($0.reversed()) }, finchMap)
            return (x, y)
        } else {
            let hop = [3.4, 3.8, 6.6, 7].contains { k >= $0 && k < $0 + 0.15 } ? 1 : 0
            let dx = k < 3.4 ? 0 : k < 6.6 ? 3 : 1, peck = k > 4.4 && k < 6.2 && Int(k / 0.2) % 2 == 0 ? 1 : 0
            let yy: Int = (0..<c.h).first(where: { c.get(x0 + dx, $0) != 0 }) ?? top
            front(x0 - 2 + dx, yy - 4 - hop + peck, finch, finchMap)
            return (x0 - 2 + dx, yy - 4)
        }
    case .bat:
        // its wings come up over its face from both sides, and open just enough for one eye
        let ht = a.headTop, h = a.headX
        let shut = k < 0.6 || k > 7.8 ? 0 : k < 0.8 || k > 7.6 ? 1 : 2
        guard shut > 0 else { return nil }
        let y0 = shut == 1 ? ht + 4 : ht + 1
        let foot = ht + (p.outfit.neck == .none ? 9 : 13)                         // over whatever it wears round its neck too
        for y in y0...foot {
            let wide = y < ht + 2 ? 4 : y < ht + 7 ? 5 : 6
            c.hline(h - wide - 1, h + wide, y, .wing)
        }
        c.hline(h - 5, h + 4, y0, .wingDark)
        for y in y0...foot { c.set(h - 1 + (y - y0) / 4, y, .wingDark) }     // where one wing folds over the other
        let peek = shut < 2 ? 0 : k > 2.4 && k < 4 ? -1 : k > 4.8 && k < 6.8 ? 1 : 0
        if peek != 0 {
            let x = peek < 0 ? h - 5 : h + 1
            c.rect(x, ht + 1, 4, 4, .body)
            if p.eyes == .closed { c.hline(x + (peek < 0 ? 1 : 0), x + (peek < 0 ? 3 : 2), ht + 3, .eye) }
            else { let ex = x + (peek < 0 ? 1 : 0); c.rect(ex, ht + 2, 3, 2, .eyeHi); c.set(ex + 1, ht + 3, .eye) }
            c.hline(x, x + 3, ht + 5, .wingDark)
        }
    case .shark:
        let x = cx + 15, y = g - 16
        if k > 0.6 && k < 4 {
            let r = min(5.2, 0.8 + (k - 0.6) * 1.5) + (k > 3.4 && Int(k / 0.1) % 2 == 0 ? 0.4 : 0), bx = Double(x) + r - 0.5, by = Double(y) - r * 0.25
            for yy in Int(by - r - 1)...Int(by + r + 1) { for xx in Int(bx - r - 1)...Int(bx + r + 1) {
                let d = hypot(Double(xx) - bx, Double(yy) - by)
                if d <= r { c.set(xx, yy, d > r - 1.1 && r > 1.6 ? .waterLight : .glass) }
            } }
            if r > 2.4 { c.set(Int(bx - r * 0.4), Int(by - r * 0.4), .white); c.set(Int(bx + r * 0.5), Int(by + r * 0.4), .waterLight) }
        } else if k >= 4 && k < 4.35 {
            for (dx, dy) in [(0, -7), (6, -5), (9, 0), (6, 5), (0, 6), (11, -6), (11, 6)] { c.set(x + 4 + dx - 4, y - 1 + dy, .waterLight) }
        }
    case .rat:
        guard let e = a.eyes.first else { return nil }
        if k < 4.6 {
            let n = max(1, 3 - Int(k / 1.5))                                    // smaller with every nibble
            let y = e.1 + 4 - p.headDY + Int((5 * (1 - ease(k, 0, 0.5))).rounded())
            front(e.0 + 3, y, Array(repeating: String(repeating: "C", count: n), count: n), ["C": .cheese])
            return (e.0 + 3, y)
        } else if k < 7.4 && Int(k / 0.13) % 2 == 0 {
            c.rect(e.0 - 1, e.1 - 1, 3, 3, .eye); c.set(e.0 - 1, e.1 - 1, .white)     // boggling: its eyes pop in and out
        }
    case .sheep:
        drawPuffWiggle(&c, cx: cx, g: g, k)
    case .siamese, .fox, .giraffe: break
    }
    return nil
}

/// A paw reaching out low along the ground and drawn back in again: half a second, out and back in small steps.
func reachOut(_ c: inout Canvas, from: Int, to: Int, g: Int, _ t: Double) {
    let far = from + 1 + Int((Double(to - from - 1) * min(1, t / 0.16, (0.5 - t) / 0.16)).rounded())
    guard far > from + 1 else { return }
    c.rect(from, g - 3, far - from - 1, 2, .body); c.rect(far - 1, g - 3, 1, 2, .belly)
    c.hline(from, far - 1, g - 4, .outline); c.hline(from, far - 1, g - 1, .outline)
}

/// Tips a head to one side, everything it wears along with it.
func tipHead(_ c: inout Canvas, _ a: Anchors, _ k: Double) {
    guard k != 0 else { return }
    let half = a.headW / 2 + 5, bottom = a.headTop + 8, mid = a.headTop + 5, was = c
    let xs = (a.headX - half)...(a.headX + half)
    for y in 0...bottom { for x in xs { c.set(x, y, .clear) } }
    for y in 0..<c.h { for x in xs {
        // looked up backwards, so there are no holes
        let u = Double(x - a.headX), v = Double(y - mid)
        let sx = Int((u + k * v).rounded()) + a.headX, sy = Int((v - k * u).rounded()) + mid
        guard xs.contains(sx), sy <= bottom, sy >= 0, sy < c.h else { continue }
        let q = was.get(sx, sy)
        if q != 0 { c.px[y * c.w + x] = q }
    } }
    for y in mid...(bottom + 1) { for x in (a.headX - 3)...(a.headX + 2) where c.get(x, y) == 0 { c.set(x, y, .body) } }     // its neck stays joined
}

// MARK: - The things in them, drawn alike while the habit's on and when it's cut off

/// The cup that gets pushed over; `wet`: how much of the spill is still there.
private func drawCup(_ c: inout Canvas, _ x: Int, _ g: Int, _ k: Double, shown: Double, wet: Double) {
    let mug: [Character: Col] = ["W": .waterLight, "P": .mugPink, "D": .mugPinkDark, "h": .outline]
    c.grounded(shown, tall: k < 5.4 ? 6 : 5) { c in
        if k < 5.2 { c.sprite(x, g - 5, ["WWWW.", "PPPPP", "PPPPh", "PPPPP", "DDDD."], mug) }
        else if k < 5.4 { c.sprite(x, g - 5, ["...WW.", ".PPPWW", "PPPPPW", "DPPPP.", ".DPP..", "..D..."], mug) }
        else { c.sprite(x, g - 3, ["DPPP", "DPPD", "DPPD", "DPPP"], mug) }
    }
    let spill = Int((5 * max(0, min(1, max(0, (k - 5.4) * 1.6)) + wet - 1)).rounded())
    if spill > 0 { c.hline(x + 4, x + 3 + spill, g, .waterLight); if spill > 2 { c.hline(x + 4, x + 2 + spill / 2, g - 1, .waterLight) } }
}

/// How far down in the box the calico is: right out of sight, ears, eyes, all the way up, down again and a last pop up.
private func boxDuck(_ k: Double) -> Int { k < 0.6 ? 0 : k < 0.8 ? 7 : k < 1.6 ? 13 : k < 2.2 ? 11 : k < 4.2 ? 6 : k < 5.4 ? 13 : k < 5.6 ? 6 : k < 8.6 ? 1 : 0 }

/// The cardboard box, flaps, heart and all, up and down in one piece.
private func drawBox(_ c: inout Canvas, _ cx: Int, _ g: Int, shown: Double) {
    let top = g - 9, L = cx - 11, R = cx + 9
    c.grounded(shown, tall: 10) { c in
        for y in top...g { c.hline(L, R, y, .bread); c.set(R, y, .crust); c.set(R - 1, y, .crust) }
        c.hline(L, R, g, .crust); c.hline(L, R, top, .crust)
        c.rect(cx - 2, top, 3, 4, .cheeseLight)                             // the tape down the middle
        c.sprite(L + 2, g - 5, ["XX.XX", "XXXXX", ".XXX.", "..X.."], ["X": .berry])  // a heart on the front
        for i in 0..<3 { c.hline(L - 2 - i, L - 1 - i, top + i, .crust); c.hline(R + 1 + i, R + 2 + i, top + i, .crust) }   // flaps folded out
    }
}

// MARK: - Cut off halfway

/// A habit as it was last drawn, so that one that's cut off (music starts, you click it, you pick it up) can be cleared
/// up properly: the cup sinks away, the bird flies off, and the pet comes up out of its box.
struct HabitLeft {
    let no: Int, k: Double, facing: Int, x: CGFloat, y: CGFloat
    let slide: Int, sunk: Int                      // how far over it had stepped, and down (below zero: up), in cells
    let loose: (x: Int, y: Int)?
    var since = 0.0
}

extension Pet {
    /// How far down in its cup, box or the water it is at that point.
    private func habitSunk(_ no: Int, _ k: Double) -> Int {
        switch (species, no) {
        case (.calico, 0): return boxDuck(k)
        case (.rat, 1), (.shark, 1), (.redPanda, 1): return otherHabitSunk(k)
        default: return 0
        }
    }

    /// Keeps track of the habit as it's drawn, and notices when it stopped before its end.
    func noteHabit(_ p: Pose, _ loose: (x: Int, y: Int)?, _ a: Anchors) {
        if p.habit >= 0 {
            habitSeen = HabitLeft(no: p.habitNo, k: p.habit, facing: facing, x: x, y: y, slide: p.slide, sunk: habitSunk(p.habitNo, p.habit), loose: loose)
            habitLeft = nil
            return
        }
        guard var h = habitSeen else { return }
        habitSeen = nil
        let all = habitLengths
        guard all.indices.contains(h.no), let len = all[h.no], h.k < len - 0.25 else { return }
        if h.k < len * 0.6 { nextHabit = min(nextHabit, t + rnd(60, 120)) }          // hardly got going: another one before long
        guard edge == 0 else { return }
        if h.slide != 0 && !inPlace && mode != .held { x = floorClamp(x + CGFloat(h.slide * h.facing) * s) }       // it carries on from where it stood
        h.since = t
        habitLeft = h
    }

    /// Up out of the box, the cup or the water (or down off the log), in a moment instead of at once.
    func climbOut(_ c: inout Canvas) {
        guard let h = habitLeft, h.sunk != 0 else { return }
        let n = Int((Double(h.sunk) * (1 - ease(t - h.since, 0, 0.3))).rounded())
        guard n != 0 else { return }
        let was = c.px, g = c.h - 2
        for y in 0..<c.h { for x in 0..<c.w { let from = y - n; c.px[y * c.w + x] = from >= 0 && from < c.h && (n < 0 || y <= g) ? was[from * c.w + x] : 0 } }
    }

    /// What the habit left behind, on its way out where it stood, whatever the pet does meanwhile.
    func clearHabit(_ c: inout Canvas) {
        guard let h = habitLeft else { return }
        let age = t - h.since
        guard age < 1.4, age >= 0, edge == 0 else { habitLeft = nil; return }
        var o = Canvas(c.w, c.h)
        let more = drawHabitLeft(&o, species, h, cx: cx, age: age)
        if !more && age > 0.3 { habitLeft = nil }
        if h.facing < 0 { o.mirror(around: cx) }
        o.outline()
        let dx = Int(((h.x - x) / s).rounded()), dy = Int(((y + hopY - h.y) / s).rounded())
        for yy in 0..<c.h { for xx in 0..<c.w {
            let v = o.get(xx - dx, yy - dy)
            if v != 0 { c.px[yy * c.w + xx] = v == Col.outline.rawValue ? Col.whisker.rawValue : v }
        } }
    }
}

/// The things of a cut-off habit, `age` seconds later: they sink back into the ground, fall, pop or fly away. False once
/// there's nothing left to see.
func drawHabitLeft(_ c: inout Canvas, _ sp: Species, _ h: HabitLeft, cx: Int, age: Double) -> Bool {
    if h.no > 0 { return drawOtherHabitLeft(&c, sp, h, cx: cx, age: age) }
    let g = c.h - 2, k = h.k, out = 1 - ease(age, 0, 0.7)
    switch sp {
    case .tuxedo:
        drawCup(&c, cx + 10 + (k < 1.6 ? 0 : k < 3.4 ? 1 : 3), g, k, shown: min(there(k, 0...0.9, 7.9...8.8), out), wet: min(1 - ease(k, 7, 7.9), out))
        return age < 0.7
    case .calico:
        drawBox(&c, cx, g, shown: min(there(k, 0...0.6, 8.7...9.5), out))
        return age < 0.7
    case .turtle:
        // off it flies, wherever it was
        guard let at = h.loose else { return false }
        let x = at.x - Int(age * 36), y = at.y - Int(age * 18)
        c.sprite(x, y, (Int(age / 0.1) % 2 == 0 ? finchFly : finchFlap).map { String($0.reversed()) }, finchMap)
        return x > -10 && y > -6
    case .shark:
        guard k > 0.6 && k < 4 else { return false }
        for (dx, dy) in [(0, -7), (6, -5), (9, 0), (6, 5), (0, 6), (11, -6), (11, 6)] where age < 0.3 { c.set(cx + 15 + dx, g - 17 + dy, .waterLight) }     // pop
        return age < 0.3
    case .rat:
        // it drops the crumb
        guard let at = h.loose else { return false }
        let n = max(1, 3 - Int(k / 1.5)), fall = min(1, age / 0.25), y = at.y + Int((Double(max(0, g - n + 1 - at.y)) * fall * fall).rounded())
        if fall < 1 { c.rect(at.x, y, n, n, .cheese) } else { c.grounded(1 - ease(age, 0.35, 0.7), tall: n) { $0.rect(at.x, g - n + 1, n, n, .cheese) } }
        return age < 0.7
    default: return false
    }
}
