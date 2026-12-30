// A second little habit for some of the pets, taking turns with the first (Habits.swift). The same three parts:
// how it holds itself, what's drawn on top, and the odd heart or word. Mostly the pet itself, with one small thing at most.

import Cocoa

extension Species {
    /// How long each of its other habits lasts (seconds), in turn; most have one, some none.
    var otherHabits: [Double] {
        switch self {
        case .ginger: return [8.4, 8]    // nods off sitting up, and wakes with a jolt; a feather lands on its nose
        case .tuxedo: return [7.6, 9]    // wiggles its bum, pounces, and there's nothing there; unrolls the toilet paper
        case .dalmatian: return [7.6]    // has the hiccups
        case .goose: return [9.4]        // picks a flower and puts it down for you
        case .redPanda: return [10]      // snoozes flopped over a log
        case .rat: return [9.6]          // plays hide and seek in a teacup
        case .sheep: return [9]          // a robin lives in its wool
        case .siamese: return [9]        // asks for something, asks again, gives up and flops down in a huff
        case .calico: return [9.6]        // spots its own tail and goes round after it
        case .fox: return [7.2]          // bows down for a game, bounces, and bows again
        case .parrot: return [6.4]       // tips its head one way and the other, wondering about you
        case .turtle: return [6.4]       // a happy wiggle of its shell
        case .bat: return [8]            // swings from the ceiling
        case .shark: return [7.4]        // only its fin showing, up and down... and there it is!
        case .giraffe: return []
        }
    }
}

private let paperPats = [1.2, 2.6, 4.0]
private let chaseEnds = 5.6
private let hiccups = [1.0, 2.5, 5.7]

/// How far down in the teacup the rat is: ears, a peek, and up it comes.
private func cupDuck(_ k: Double) -> Int {
    let stops: [(Double, Double)] = [(0.5, 0), (0.8, 14), (1.5, 14), (1.8, 7), (2.6, 7), (2.8, 14), (3.4, 14), (3.8, 2), (5, 2), (5.2, 14), (6, 14),
                                     (6.2, -5), (6.4, -4), (8.4, -4), (9.4, 0)]
    guard let i = stops.firstIndex(where: { k < $0.0 }), i > 0 else { return 0 }
    let (a, from) = stops[i - 1], (b, to) = stops[i]
    return Int((from + (to - from) * ease(k, a, b)).rounded())
}

extension Pet {
    func otherHabitThink(at: (Double) -> Bool) {
        let f = Double(facing), hx = Double(head.x), hy = Double(head.y)
        func heart(_ up: Double) { spawn(.softHeart, hx + f * 8, hy - up, vx: f * 0.3, vy: -2.4, life: 1.6) }
        switch species {
        case .ginger where habitNo == 2: if at(5) { say(["achoo!"], 0.8) }
        case .ginger: if at(2.6) || at(3.9) { spawn(.z, hx + f * 7, hy - 6, vx: f * 1.2, vy: -2.4, life: 1.2) }
        case .tuxedo where habitNo == 2: break
        case .tuxedo: if at(5) { spawn(.question, hx + f * 7, hy - 10, vy: -2, life: 1.2) }
        case .dalmatian: if hiccups.contains(where: at) { say(["hic!"], 0.6) }
        case .siamese:
            if at(0.8) { say(["mew?"], 0.8) }
            if at(2.6) { say(["mew?"], 0.8) }
            if at(4.4) { say(["MRROWW"], 1) }
            if at(6) { spawn(.puff, hx + f * 8, hy + 3, vx: f * 3, vy: -0.5, life: 0.7) }
        case .fox: if at(5) { heart(2) }
        case .parrot: if at(4.4) { heart(2) }
        case .turtle: if at(2) || at(3.6) { heart(8) }
        case .bat: if at(4) { say(["wheee"], 1) }
        case .goose: if at(8.2) { spawn(.softHeart, hx + f * 8, hy - 6, vx: f * 0.3, vy: -2.4, life: 1.2) }
        case .redPanda: if at(3) || at(5.5) || at(8) { spawn(.z, hx + f * 11, hy - 12, vx: f * 1.2, vy: -2.4, life: 1.8) }
        case .rat: if at(7) { spawn(.softHeart, hx + f * 8, hy - 9, vx: f * 0.3, vy: -2.4, life: 1.6) }
        case .sheep: if at(3.4) { spawn(.note, hx - f * 15, hy - 14, vy: -2, life: 1.3) }
        default: break
        }
    }

    func otherHabitPose(_ p: inout Pose, blink: Bool) {
        let k = actT * habitPace
        p.habit = k; p.habitNo = habitNo; p.bob = 0; p.mouth = .closed
        p.eyes = blink ? .closed : .open
        switch species {
        case .ginger where habitNo == 2:
            p.stance = .sit; p.tailUp = false
            if k < 3 { p.eyes = .up; p.headDX = Int((sin(k * 3.3) * (1 - k / 3)).rounded()) }          // watching it come down
            else if k < 4.4 { p.eyes = .open }                                                          // (cross-eyed: drawn on)
            else if k < 5 { p.eyes = .closed; p.mouth = .open; p.hop = 0; p.headDX = -1 }              // ah... ah...
            else if k < 5.4 { p.eyes = .closed; p.headDY = 2; p.headDX = 1 }
            else if k < 6.6 { p.eyes = .up; p.headDX = 1 }
        case .ginger:
            p.stance = .sit; p.tailUp = false
            // sinks a little, catches itself, sinks right down... and jolts awake
            if k < 5 {
                p.eyes = k < 0.8 || (k > 2.3 && k < 2.8) ? .half : .closed
                p.headDY = Int((2 * ease(k, 0.9, 2) - 2 * ease(k, 2.2, 2.4) + 5 * ease(k, 2.8, 4.6)).rounded())
            } else if k < 5.8 { p.eyes = .wide; p.hop = k < 5.2 ? 2 : k < 5.3 ? 1 : 0 }
            else if k < 7.2 { p.headDX = k < 6.5 ? -1 : 1 }                             // nobody saw that, did they?
            else { p.eyes = blink ? .closed : .happy }
        case .tuxedo where habitNo == 2:
            p.stance = .sit; p.tailUp = false; p.tail = t * 3
            if k > 0.6 && k < 5.4 { p.eyes = paperPats.contains { k >= $0 && k < $0 + 0.5 } ? .wide : p.eyes; p.headDX = 1 }
            if k > 6.4 { p.eyes = blink ? .closed : .up }                                               // what paper?
        case .tuxedo:
            p.tail = t * 3; p.tailUp = false
            if k < 3.4 { p.stance = .lie; p.eyes = k < 0.6 ? p.eyes : .wide; p.headDY = k > 0.6 ? 1 : 0 }                 // low, staring
            else if k < 4 {                                                             // up and over
                let q = (k - 3.4) / 0.6
                p.stance = .leap; p.eyes = .wide; p.hop = Int((sin(q * .pi) * 8).rounded()); p.tilt = 0.4 * cos(q * .pi); p.slide = Int((q * 5).rounded())
            } else if k < 5 { p.stance = .stand; p.slide = 5; p.headDY = 4; p.headDX = 1; p.eyes = .wide }                 // got it! (what?)
            else if k < 6.2 { p.stance = .stand; p.slide = 5; p.headDX = k < 5.6 ? -1 : 1 }
            else { p.stance = .walk; p.phase = k * 7; p.slide = 5 - Int((5 * ease(k, 6.2, 7.4)).rounded()) }
        case .dalmatian:
            p.stance = .sit; p.tailUp = false; p.tail = t * 1.6
            if let h = hiccups.last(where: { k >= $0 }), k < h + 0.8 {
                let q = k - h
                p.hop = q < 0.1 ? 1 : q < 0.2 ? 2 : q < 0.3 ? 1 : 0
                p.headDY = q < 0.3 ? -1 : q < 0.4 ? 1 : 0; p.eyes = q < 0.6 ? .wide : p.eyes; p.mouth = q < 0.2 ? .open : .closed
            } else if k > 3.4 && k < 4.4 { p.headDX = k < 3.9 ? -1 : 1 }                // all gone?
            else if k > 4.4 && k < 5.7 { p.eyes = .happy; p.mouth = .tongue; p.wag = 0.5; p.wagT = k * 20 }     // phew
        case .siamese:
            p.stance = .sit; p.tailUp = false; p.tail = t * 4
            if k > 0.8 && k < 1.2 || k > 2.6 && k < 3 { p.mouth = .open; p.headDX = 1 }
            else if k > 1.6 && k < 2.2 { p.headDX = -1 }
            else if k > 4.4 && k < 5.2 { p.mouth = .open; p.eyes = .closed }
            else if k > 5.8 { p.stance = .lie; p.eyes = k > 7.4 && k < 8.2 ? .half : .closed }          // (still checking you're looking)
        case .calico:
            p.stance = .sit; p.tailUp = false
            if k < 1.4 { p.tail = t * 8; p.headDX = k > 0.5 ? -1 : 0; p.eyes = k > 0.7 ? .wide : p.eyes }
            else if k < chaseEnds { p.eyes = .wide }                                    // (round and round: drawn below)
            else if k < 7.2 { p.eyes = .dizzy; p.lean = Int((sin((k - chaseEnds) * 6) * 1.6 * (1 - ease(k, 6, 7.2))).rounded()) }
            else { p.headDX = k < 8.2 ? 1 : 0; p.eyes = k > 8.2 && !blink ? .happy : p.eyes }           // what tail?
        case .fox:
            // down in front, rump up, tail going: come and play! A bounce, and down again
            p.stance = .stand; p.tail = k * 5
            let low = ease(k, 0.6, 0.9) - ease(k, 2.6, 2.8) + ease(k, 4, 4.3) - ease(k, 6, 6.3)
            if low > 0.05 { p.tilt = -0.3 * low; p.planted = true; p.wag = 1; p.wagT = k * 11; p.eyes = blink ? .closed : k > 1.6 && k < 2.4 || k > 5 ? .happy : .open; p.mouth = k > 1.2 && k < 2.4 || k > 4.8 && k < 5.8 ? .open : .closed }
            for (from, dx) in [(2.9, 3), (3.4, -3)] where k >= from && k < from + 0.4 { let q = (k - from) / 0.4; p.hop = Int((sin(q * .pi) * 5).rounded()); p.eyes = .happy; p.slide = dx > 0 ? Int((q * 3).rounded()) : 3 - Int((q * 3).rounded()) }
            if k >= 3.3 && k < 3.4 { p.slide = 3 }
        case .parrot:
            // (the tipped heads are drawn below: birds tip their heads in one quick move, then hold still)
            if k > 4.2 { p.eyes = blink ? .closed : .happy; p.blush = k < 5.8; p.hop = k > 4.4 && k < 4.5 || k > 4.8 && k < 4.9 ? 1 : 0 }
        case .turtle:
            p.stance = .stand
            if k > 0.8 && k < 5.4 {
                let busy = k < 2.8 || k > 3.4
                p.eyes = .happy; p.blush = true
                if busy { p.tilt = 0.13 * sin(k * 13); p.slide = Int((sin(k * 13) * 1.2).rounded()) }
            }
        case .bat:
            // rocks itself on its feet, further and further, then wings out for the best bit, and slows down again
            if k > 3.4 && k < 5.8 { p.wings = 3; p.fan = 0.2 + 0.8 * (ease(k, 3.4, 3.9) - ease(k, 5.3, 5.8)); p.eyes = .happy; p.mouth = .open }
            p.blush = k > 3.4
        case .shark:
            p.stance = .stand; p.chomp = true
            if k > 5.3 && k < 6.3 { p.mouth = .open; p.eyes = .wide } else if k > 6.3 { p.eyes = .happy; p.blush = true }
        case .goose:
            // down to pick it, up to show you, and down again to leave it at your feet
            let low = max(ease(k, 0.3, 0.9) - ease(k, 1.3, 2.1), ease(k, 6.2, 7) - ease(k, 7.3, 8.1))
            p.headDY = Int((22 * low).rounded()); p.headDX = Int((4 * low).rounded())
            if k > 2.4 && k < 6 { p.eyes = .happy; p.headDX = Int((sin((k - 2.4) * 2.6) * 1.2).rounded()) }
            if k > 8.2 { p.eyes = blink ? .closed : .happy }
        case .redPanda:
            p.stance = .lie; p.eyes = k < 1.4 ? .half : k < 8.8 ? .closed : .half
            p.headDY = Int((2 * (ease(k, 1.4, 3) - ease(k, 8.6, 9.2))).rounded())        // chin sinking onto its paws
        case .rat:
            p.stance = .sit; p.eyes = k > 6.4 && k < 8.4 ? .happy : blink ? .closed : .open
        case .sheep:
            p.stance = .sit
            if k > 2.4 && k < 6.2 { p.eyes = blink ? .closed : .up }
            if k > 6.2 { p.eyes = .happy; p.blush = true }
        default: break
        }
    }
}

/// What its second habit adds on top of the pet as drawn (facing right, before the outline goes round everything).
func drawOtherHabit(_ c: inout Canvas, _ sp: Species, _ p: Pose, _ a: Anchors, cx: Int) -> (x: Int, y: Int)? {
    let k = p.habit, g = c.h - 2
    func front(_ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col]) { inFront(&c, x, y, rows, map) }
    /// Moves everything drawn so far up (or down, below zero) by some rows.
    func raise(_ n: Int) {
        let was = c.px
        for y in 0..<c.h { for x in 0..<c.w { let from = y + n; c.px[y * c.w + x] = from >= 0 && from < c.h ? was[from * c.w + x] : 0 } }
    }
    let ex = a.eyes.isEmpty ? a.headX : (a.eyes[0].0 + a.eyes[a.eyes.count - 1].0) / 2, ey = a.eyes.first?.1 ?? a.headTop + 4
    switch sp {
    case .ginger where p.habitNo == 2:
        // rocks down, tipped up at the end of each swing, and comes to rest lying off the tip of its nose; a sneeze sends it off
        let restX = ex + 6, restY = ey + 2
        var at = (x: restX, y: restY)
        func feather(_ x: Int, _ y: Int, _ lean: Double) { at = (x, y); drawFeather(&c, x, y, lean) }
        if k < 3 {
            let q = k / 3, swing = cos(q * 3 * .pi), left = 1 - ease(q, 0.4, 0.9)
            feather(restX + 1 - Int(((1 - swing) * 6 * left).rounded()) + Int((6 * left).rounded()), restY - Int(((1 - q) * 26 + (1 - abs(swing)) * -2 * left).rounded()), q > 0.9 ? 1 : swing * 1.2)
        } else if k < 5 {
            feather(restX, restY - (k < 4.4 && k.truncatingRemainder(dividingBy: 0.8) > 0.6 ? 1 : 0), 1)           // stirring as it breathes
            if k < 4.4 && p.eyes != .closed && p.outfit.glasses == .none, a.eyes.count == 2 {
                for (i, e) in a.eyes.enumerated() { c.rect(e.0, e.1, 2, 2, .eyeHi); c.rect(i == 0 ? e.0 + 1 : e.0, e.1, 1, 2, .eye) }     // cross-eyed
            }
        } else if k < 6.8 {
            let q = (k - 5) / 1.8
            feather(restX + 1 + Int(ease(q, 0, 1.2) * 22), restY - Int(sin(q * 2.2) * 14), cos(q * 9))
        } else { return nil }
        return at
    case .tuxedo where p.habitNo == 2:
        drawPaper(&c, cx, g, k, rolled: ease(k, 6.9, 8), shown: there(k, 0...0.8, 8.1...8.8))
        if let pat = paperPats.first(where: { k >= $0 && k < $0 + 0.5 }) { reachOut(&c, from: cx + 5, to: cx + 13, g: g, k - pat) }      // the paw that does it
    case .tuxedo:
        // the wiggle: its back end up a little and going from side to side, faster and faster, then dead still
        guard k > 1 && k < 3.4 else { return nil }
        let still = k > 1.9 && k < 2.1 || k > 3.1, side = still ? 0 : Int((k - 1) / (k < 2 ? 0.2 : 0.1)) % 2 == 0 ? 1 : -1
        let was = c, from = a.headX - a.headW / 2 - 3
        for x in 0..<from {
            let up = x < from - 5 ? 2 : x < from - 2 ? 1 : 0, sx = x - side
            for y in 0...g { c.px[y * c.w + x] = 0 }
            for y in 0...g where sx >= 0 && y + up <= g { c.px[y * c.w + x] = was.px[(y + up) * c.w + sx] }
            for y in (g - up)...g where up > 0 && was.get(x, g - 5) != 0 { c.set(x, y, .body) }
        }
    case .calico:
        // round and round after its own tail: its body bent into a ring, seen from the front, the side and behind in turn
        guard k >= 1.4 && k < chaseEnds else { return nil }
        let was = c
        c = Canvas(c.w, c.h)
        let at = .pi / 4 - 6 * .pi * ease(k, 1.4, chaseEnds), run = k * 16
        var owner = [Double](repeating: -999, count: c.w * c.h)
        // `s` is how far behind its nose (radians); a line goes wherever a nearer part crosses one much further along
        func put(_ s: Double, _ cells: [(Int, Int, Col)]) {
            let mine = Set(cells.map { $0.1 * c.w + $0.0 })
            for (x, y, col) in cells where x >= 1 && x < c.w - 1 && y >= 1 && y < c.h - 1 {
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let i = (y + dy) * c.w + x + dx
                    if !mine.contains(i) && c.px[i] != 0 && abs(owner[i] - s) > 0.75 { c.px[i] = Col.outline.rawValue; owner[i] = s }
                }
                c.set(x, y, col); owner[y * c.w + x] = s
            }
        }
        func spot(_ s: Double, _ r: Double) -> (Double, Double, Double) { (Double(cx) + r * cos(at + s), Double(g) - 3 + 3 * r / 8 * sin(at + s), sin(at + s)) }
        func ball(_ s: Double, _ up: Double, _ r: Double, _ col: @escaping (Int) -> Col) -> [(Int, Int, Col)] {
            let (x, y, _) = spot(s, 8), n = Int(r.rounded(.up))
            var out: [(Int, Int, Col)] = []
            for dy in -n...n { for dx in -n...n where Double(dx * dx + dy * dy) <= r * r + 0.6 { out.append((Int(x.rounded()) + dx, Int((y - up).rounded()) + dy, col(dy))) } }
            return out
        }
        var parts: [(z: Double, s: Double, cells: [(Int, Int, Col)])] = []
        for (s, swing) in [(0.62, 0.0), (0.72, .pi), (2.35, .pi), (2.45, 0.0)] {
            for (r, off) in [(5.8, 0.0), (9.6, 1.6)] where (s < 0.7 || s > 2.4) == (r < 8) {
                let step = sin(run + swing + off), (x, y, z) = spot(s + step * 0.22, r), lift = max(0, cos(run + swing + off)) * 1.6
                let fx = Int(x.rounded()), fy = Int((y - lift).rounded())
                parts.append((z - 0.25, s, (max(0, fy - 6)...fy).flatMap { [(fx, $0, Col.body), (fx + 1, $0, Col.body)] }))
            }
        }
        for i in 0...12 {
            let s = 0.55 + Double(i) * 0.16
            parts.append((spot(s, 8).2, s, ball(s, 7.5, 3.6) { dy in
                dy >= 3 ? .bodyShade : i >= 2 && i <= 5 && dy <= 0 ? .mark2 : i >= 8 && i <= 11 && dy <= 0 ? .mark : .body }))
        }
        for i in 0...10 {                                                           // its tail, streaming round just out of reach
            let s = 2.55 + Double(i) * 0.2, wave = sin(run * 0.5 + Double(i) * 0.5)
            parts.append((spot(s, 8).2, s, ball(s, 8.5 + wave, i > 8 ? 0.8 : 1.2) { _ in .body }))
        }
        // its head, as it is, looking the way it's going (and from behind when it's going away)
        let (hx, hy, hz) = spot(0.1, 8), right = sin(at + 0.1) > 0, away = cos(at + 0.1) > 0.4
        let face = Set([Col.eye, .eyeHi, .nose, .mouth, .tongue, .blush, .inner, .belly, .bodyShade, .bellyShade, .whisker, .lens, .lensPink, .glass, .frame].map { $0.rawValue }), half = a.headW / 2 + 5
        var cells: [(Int, Int, Col)] = []
        for y in 0...(a.headTop + 9) { for x in (a.headX - half)...(a.headX + half) {
            guard let col = Col(rawValue: was.get(x, y)), col != .clear else { continue }
            let dx = right ? x - a.headX : a.headX - x
            // (its ears are plain fur from behind)
            let fur = col == .inner ? [was.get(x - 1, y), was.get(x + 1, y)].first { $0 == Col.mark.rawValue || $0 == Col.mark2.rawValue }.flatMap { Col(rawValue: $0) } : nil
            cells.append((Int(hx.rounded()) + dx, Int(hy.rounded()) - 18 + y - a.headTop, away && face.contains(col.rawValue) ? fur ?? .body : col))
        } }
        parts.append((hz + 0.35, 0.1, cells))
        for q in parts.sorted(by: { $0.z < $1.z }) { put(q.s, q.cells) }
    case .parrot:
        // curious: beak up, a look, beak down, a look, and once more. Each tipped head is its own drawing, on the same shoulders
        let up = k > 0.7 && k < 1.9 || k > 3.4 && k < 4.2, down = k > 2 && k < 3.3
        guard up || down else { return nil }
        let ox = a.headX - 8, oy = a.headTop
        for y in max(0, oy - 1)...(oy + 9) { for x in 2...15 { c.set(ox + x, y, .clear) } }
        for (x, y) in [(10, 10), (11, 10)] where c.get(ox + x, oy + y) == Col.beakDark.rawValue { c.set(ox + x, oy + y, .clear) }
        let ink: [Character: Col] = ["O": .body, "D": .bodyShade, "R": .mark, "M": .markShade, "F": .belly, "G": .beakDark, "W": .beak, "c": .nose, "T": .inner]
        c.sprite(ox, oy, up
            ? [".....OO.........", "....OOOOD.......", "...ROOOOOTT.....", "..DROOFOOcWW....", "..RROFFFcWWWW...", "..RROFFFFOWWc...", "...ROFFFFGGG....", "...DOFFFDDGG....", "...DRDDDDG......", "...DOOODD......."]
            : ["................", "........RR......", ".......RROOOO...", "......RROOOOOO..", "......ROFFFOOO..", ".....MOFFFFOOD..", ".....DRFFFFOOD..", "...DDORFFFFcWT..", "...DOODDDDGcWW..", "....DODDDDGGWW..", ".........GG.WW.."], ink)
        let (x, y) = up ? (ox + 6, oy + 4) : (ox + 8, oy + 5)
        if p.eyes == .closed { c.hline(x, x + 1, y + 1, .eye) } else { c.rect(x, y, 2, 2, .eye); c.set(x, y, .eyeHi) }          // wide and curious
    case .bat:
        // swinging from its feet: the further down, the further over, and its head all in one piece
        let far = (p.wings == 0 ? 9 : 7) * (ease(k, 0.4, 3.4) - ease(k, 5.6, 7.8)) * sin(k * 4.2), was = c.px, chin = a.headTop + 7
        for y in 0..<c.h {
            let dx = Int((far * Double(max(0, g - max(y, chin))) / Double(g - chin)).rounded())
            for x in 0..<c.w { let from = x - dx; c.px[y * c.w + x] = from >= 0 && from < c.w ? was[y * c.w + from] : 0 }
        }
    case .shark:
        // down out of sight, its fin cruising one way and back again, and up it bursts
        let deep = finDeep(k)
        if deep != 0 { raise(-deep); for x in 0..<c.w { for y in (g + 1)..<c.h where deep > 0 { c.set(x, y, .clear) } } }
        drawFin(&c, cx, g, k, 1)
        finSplash(&c, cx, g, k)
    case .goose:
        // growing there, in its beak, and left on the ground for you
        if k < 1.1 { c.grounded(ease(k, 0, 0.8), tall: 9) { drawFlower(&$0, cx + 14, g) } }
        else if k < 7.1 { let at = (x: a.headX + 7, y: min(g, ey + 5)); drawFlower(&c, at.x, at.y); return at }
        else { c.grounded(1 - ease(k, 8.4, 9.3), tall: 4) { drawPicked(&$0, cx + 11, g) } }
    case .redPanda:
        // a fallen log comes up under it, and it hangs over the top with its legs dangling
        let up = logUp(k)
        guard up > 0 else { return nil }
        raise(up)
        let log = drawLog(c.w, c.h, cx, up), top = g - up + 1
        for i in log.px.indices where log.px[i] != 0 && (c.px[i] == 0 || i / c.w >= top) { c.px[i] = log.px[i] == Col.outline.rawValue ? Col.whisker.rawValue : log.px[i] }
        guard up > 2 else { return nil }
        // (one leg gives a sleepy kick now and then)
        let kick = [3.2, 6.6].contains { k > $0 && k < $0 + 0.3 } ? 1 : 0
        for x in [cx - 9, cx + 5 + kick] { front(x, top - 2, Array(["mmmm", "mmmm", "mmmm", ".mmm", ".mmm"].prefix(up + 1)), ["m": .mark]) }
    case .rat:
        // the cup comes up round it: down in it, ears, down, a peek, down, there it is!
        raise(-cupDuck(k))
        let shown = there(k, 0...0.5, 8.5...9.5), tall = Int((8 * shown).rounded())
        guard tall > 0 else { return nil }
        let top = g - tall, L = cx - 7, R = cx + 6
        for y in top...(g + 1) where y < c.h { for x in 0..<c.w where y > top || (x >= L && x <= R) { c.set(x, y, .clear) } }
        drawTeacup(&c, cx, g, shown: shown)
        c.hline(L, R, top, .outline)
    case .sheep:
        // a robin, right down in the wool: a peep, up for a look round, a beakful of wool for its nest, and home again
        let up = robinUp(k)
        guard up > 0 else { return nil }
        drawRobin(&c, cx, up, back: k > 3.4 && k < 4.4, pull: k > 4.8 && k < 5.4 && Int(k / 0.2) % 2 == 0 ? 1 : 0, wool: k > 5.2)
    default: break
    }
    return nil
}

// MARK: - The things in them, drawn alike while the habit's on and when it's cut off

private let petals: [Character: Col] = ["P": .bowPink, "g": .gold, "G": .sunDark, "l": .leafDark, "L": .leaf]

private func inFront(_ c: inout Canvas, _ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col]) {
    var s = Canvas(c.w, c.h)
    s.sprite(x, y, rows, map); s.outline()
    for i in s.px.indices where s.px[i] != 0 { c.px[i] = s.px[i] == Col.outline.rawValue ? Col.whisker.rawValue : s.px[i] }     // (one line round it, not two)
}
private func flipped(_ r: [String]) -> [String] { let w = r.map { $0.count }.max() ?? 0; return r.map { String(($0 + String(repeating: ".", count: w - $0.count)).reversed()) } }

/// How high the log has come up under it, how deep down the shark is, and how far the robin is out of the wool (rows).
private func logUp(_ k: Double) -> Int { Int((7 * there(k, 0...1, 8.5...9.9)).rounded()) }
private func finDeep(_ k: Double) -> Int {
    let leap = k > 5.4 && k < 6.1 ? 5 * sin((k - 5.4) / 0.7 * .pi) : 0            // out it leaps, and lands
    return Int((42 * (ease(k, 0.5, 1.2) - ease(k, 5.2, 5.5)) - leap).rounded())
}
private func robinUp(_ k: Double) -> Int {
    let up = Int((4 * ease(k, 0.8, 1.2) - 3 * ease(k, 1.8, 2) + 8 * ease(k, 2.4, 2.9) - 9 * ease(k, 7.2, 7.8)).rounded())
    return up == 1 ? 0 : up
}

/// A small downy feather, no longer than its face is wide: a bare quill, a stem right up it, paler on one side.
private func drawFeather(_ c: inout Canvas, _ x: Int, _ y: Int, _ lean: Double) {
    let tipped = [".......W", ".....WWs", "...WWWsW", "..WWssWb", "..Wsb.b.", ".s.b....", "q......."], level = ["...WWWWW.", "..WWWWWWW", "qsssssssW", "...bb.bb."]
    let ink: [Character: Col] = ["W": .plume, "b": .plumeShade, "s": .plumeStem, "q": .quill]
    var f = Canvas(c.w, c.h)
    let art = lean > 0.35 ? tipped : lean < -0.35 ? flipped(tipped) : level
    f.sprite(x - 3, y + 2 - art.count, art, ink)
    for y in 0..<c.h { for x in 0..<c.w {
        if f.get(x, y) != 0 { c.px[y * c.w + x] = f.get(x, y) }
        else if ![Col.eye.rawValue, Col.eyeHi.rawValue].contains(c.get(x, y)), [(1, 0), (-1, 0), (0, 1), (0, -1)].contains(where: { let v = f.get(x + $0.0, y + $0.1); return v != 0 && v != Col.quill.rawValue }) {
            c.set(x, y, .plumeStem)                                                                    // a soft line, not a dark one
        }
    } }
}

/// The toilet paper: three pats, and each one sends the roll further off, smaller, with a neat strip of paper behind it.
/// `rolled`: how much of the strip is back on the roll, which is how it leaves.
private func drawPaper(_ c: inout Canvas, _ cx: Int, _ g: Int, _ k: Double, rolled: Double, shown: Double) {
    let gone = paperPats.reduce(0) { $0 + ease(k, $1 + 0.2, $1 + 0.9) } / 3
    let roll = gone < 0.3 ? ["..PPPPP..", ".PPPPPPP.", "PPPPPPPPP", "PPPcccPPP", "PPPckcPPs", "PPPcccPPs", "PPPPPPPPs", ".PPPPPss.", "..Psss..."]
        : gone < 0.8 ? ["..PPP..", ".PPPPP.", "PPcccPP", "PPckcPs", "PPcccPs", ".PPPss.", "..sss.."] : [".PPP.", "PcccP", "Pckcs", "Pcccs", ".sss."]
    let half = roll.count / 2, rx = cx + 15 + Int((gone * 12).rounded())
    let start = cx + 8 + Int((Double(rx - cx - 8) * rolled).rounded())
    c.grounded(shown, tall: roll.count) { c in
        c.hline(min(start + 1, rx), rx, g, .page); if start < rx - half { c.set(start, g - 1, .page) }                    // the loose end turned up
        for x in stride(from: cx + 13, to: rx - half, by: 4) where x > start + 1 { c.set(x, g, .hemShade) }                       // where it tears
        c.sprite(rx - half, g - 2 * half, roll, ["P": .page, "s": .hemShade, "c": .cookie, "k": .crustDark])
        c.hline(rx - half + 1, rx, g, .page)
    }
}

private func drawFlower(_ c: inout Canvas, _ x: Int, _ foot: Int) {
    c.sprite(x - 2, foot - 8, [".PP.P", "PPgPP", ".gGg.", "PPgPP", ".P.PP", "..l..", "..lL.", ".Ll..", "..l.."], petals)
}
/// The flower lying on the ground.
private func drawPicked(_ c: inout Canvas, _ x: Int, _ g: Int) { c.sprite(x, g - 3, ["......PP.", "...L.PgGP", "lllllLgGP", "......PP."], petals) }

/// The shark's fin, front to the right: side on, and half turned. A curved front edge, the tip
/// swept back, and a hollow back edge, like the real thing.
private let finSide = [
    ".BBB..........", "..BBBB........", "...BBBBL......", "...SBBBBL.....", "...SBBBBBL....", "...SSBBBBL....",
    "...SSBBBBBL...", "..SSSBBBBBL...", "..SSSBBBBBBL..", ".SSSSBBBBBBL..", ".SSSSBBBBBBBL.", "SSSSSBBBBBBBBL"]
private let finHalf = [
    ".BBB....", "..BBB...", "..SBBL..", "..SBBL..", "..SBBBL.", "..SBBBL.",
    ".SSBBBL.", ".SSBBBL.", ".SSBBBL.", ".SSBBBBL", "SSSBBBBL", "SSSBBBBL"]

/// The shark's fin cruising one way and back again, with foam where it cuts through and the ripples it leaves spreading
/// behind it; `shown`: how much of it's still out.
private func drawFin(_ c: inout Canvas, _ cx: Int, _ g: Int, _ k: Double, _ shown: Double) {
    func across(_ k: Double) -> Double { 32 * (ease(k, 1.2, 2.9) - ease(k, 3.2, 4.8)) - 16 }
    for n in 1...3 {
        let ago = (Double(n) - (k / 0.24).truncatingRemainder(dividingBy: 1) + 0.6) * 0.24 + 0.1
        guard shown > 0.5, k - ago > 1.4, k - ago < 4.8 else { continue }
        let x = across(k - ago), l = cx + Int((x - 7 - ago * 9).rounded()), r = cx + Int((x + 7 + ago * 9).rounded())
        for m in 0..<max(1, Int((6 - 5 * ago).rounded())) { c.set(l + m, g, .confBlue); c.set(r - m, g, .confBlue) }
    }
    let up = Int((Double(finSide.count) * (ease(k, 1.2, 1.7) - ease(k, 4.5, 4.9)) * shown).rounded())
    guard up > 0 else { return }
    let back = k > 3.05, art = k > 2.95 && k < 3.15 ? finHalf : finSide, wide = art[0].count, l = cx + Int(across(k).rounded()) - wide / 2
    c.sprite(l, g + 1 - up, Array((back ? flipped(art) : art).prefix(up)), ["B": .body, "S": .bodyShade, "L": .bodyLight])
    c.hline(back ? l - 1 : l, back ? l + wide - 1 : l + wide, g, .plume)
    if Int(k / 0.2) % 2 == 0 { c.set(back ? l - 1 : l + wide, g - 1, .plume) }
}

/// Drops thrown up as the shark bursts out.
private func finSplash(_ c: inout Canvas, _ cx: Int, _ g: Int, _ k: Double) {
    let s = k - 5.25
    guard s > 0, s < 0.85 else { return }
    for n in 0..<8 {
        let far = Double(n / 2) + 1, x = (n % 2 == 0 ? 1 : -1) * (9 + far * 1.5 + s * (5 + far * 4.5))
        let y = (26 + 4 * Double((n * 7) % 4)) * s - 23 * s * s
        guard y > 0 else { continue }
        let px = cx + Int(x.rounded()), py = g - Int(y.rounded())
        c.set(px, py, n % 3 == 0 ? .plume : .confBlue)
        if n % 3 != 1 { c.set(px, py - 1, .confBlue) }
    }
}

/// The fallen log, `up` rows of it out of the ground, with its line round it.
private func drawLog(_ w: Int, _ h: Int, _ cx: Int, _ up: Int) -> Canvas {
    let g = h - 2
    var log = Canvas(w, h)
    let top = g - up + 1, L = cx - 15, R = cx + 15
    for (i, col) in [Col.crust, .cowboy, .cowboy, .cowboy, .cowboy, .crustDark, .crustDark].enumerated() where top + i <= g {
        log.hline(L + (i == 0 || i == 6 ? 1 : 0), R - 2, top + i, col)
    }
    for (x0, x1, y) in [(-12, -9, 2), (-2, 1, 3), (8, 10, 2), (-7, -5, 4)] where top + y <= g { log.hline(cx + x0, cx + x1, top + y, .crustDark) }     // bark
    for (i, row) in [".bb.", "bbbb", "bccb", "bccb", "bccb", "bbbb", ".bb."].enumerated() where top + i <= g { log.sprite(R - 3, top + i, [row], ["b": .bread, "c": .crust]) }
    log.outline()
    return log
}

/// The teacup, heart, handle and all, up and down in one piece.
private func drawTeacup(_ c: inout Canvas, _ cx: Int, _ g: Int, shown: Double) {
    let L = cx - 7, R = cx + 6
    c.grounded(shown, tall: 8) { c in                                       // heart, handle and all, up and down in one piece
        let top = g - 8
        for (i, inset) in [0, 0, 0, 0, 0, 1, 1, 2].enumerated() { c.hline(L + inset, R - inset, top + 1 + i, i == 0 ? .hem : .mugPink); c.set(R - inset, top + 1 + i, .mugPinkDark) }
        c.hline(L + 3, R - 3, g, .mugPinkDark)
        c.sprite(cx - 3, top + 3, ["h.h", "hhh", ".h."], ["h": .white])
        for (x, y) in [(1, 2), (2, 2), (3, 3), (3, 4), (2, 5), (1, 5)] { c.set(R + x, top + y, .mugPinkDark) }     // its handle
    }
}

/// The robin, `up` rows out of the wool; `pull`: tugging at it, `wool`: with a beakful.
private func drawRobin(_ c: inout Canvas, _ cx: Int, _ up: Int, back: Bool, pull: Int, wool: Bool) {
    let x = cx - 8
    guard let top = (0..<c.h).first(where: { c.get(x + 4, $0) != 0 }) else { return }
    let robin = ["...BBB...", "..BBBBB..", "..BBOEOkk", "..BOOOO..", ".BBOOOOO.", "DDBBOOOO.", "DDDBBWWW.", "TDDBWWW..", "T..WWW..."]
    inFront(&c, x, top + 1 - up + pull, Array((back ? flipped(robin) : robin).prefix(up - pull)), ["B": .cookieDark, "D": .handle, "T": .handle, "O": .beak, "W": .white, "E": .lapDark, "k": .beakDark])
    if wool && up > 3 { c.rect(x + 8, top + 3 - up + pull, 2, 2, .body) }
    c.hline(x - 1, x + 9, top + 1, .body); for i in [0, 3, 6, 8] { c.set(x + i, top, .body) }           // tufts in front of it
}

// MARK: - Cut off halfway

extension Pet {
    func otherHabitSunk(_ k: Double) -> Int { species == .rat ? cupDuck(k) : species == .shark ? finDeep(k) : -logUp(k) }

    /// The robin ducks back into the wool, wherever the sheep's off to.
    func hideRobin(_ c: inout Canvas) {
        guard let h = habitLeft, species == .sheep, h.no == 1 else { return }
        let up = Int((Double(robinUp(h.k)) * (1 - ease(t - h.since, 0, 0.35))).rounded())
        if up > 1 { drawRobin(&c, cx, up, back: false, pull: 0, wool: false) }
    }
}

/// The second habits' part of `drawHabitLeft`.
func drawOtherHabitLeft(_ c: inout Canvas, _ sp: Species, _ h: HabitLeft, cx: Int, age: Double) -> Bool {
    let g = c.h - 2, k = h.k, out = 1 - ease(age, 0, 0.7)
    switch sp {
    case .ginger:
        guard h.no == 2, let at = h.loose else { return false }
        let q = age / 1.3                                                     // off on a puff of air
        drawFeather(&c, at.x + Int(q * q * 26 + q * 6), at.y - Int(sin(q * 2.2) * 12), cos(q * 9))
        return age < 1.3
    case .tuxedo:
        guard h.no == 2 else { return false }
        drawPaper(&c, cx, g, k, rolled: max(ease(k, 6.9, 8), ease(age, 0, 0.6)), shown: min(there(k, 0...0.8, 8.1...8.8), 1 - ease(age, 0.5, 1.1)))
        return age < 1.1
    case .shark:
        drawFin(&c, cx, g, k, 1 - ease(age, 0, 0.2))                          // (and up it comes)
        return age < 0.2
    case .redPanda:
        let up = Int((Double(logUp(k)) * out).rounded())
        if up > 0 { c = drawLog(c.w, c.h, cx, up) }
        return up > 0
    case .rat:
        drawTeacup(&c, cx, g, shown: min(there(k, 0...0.5, 8.5...9.5), out))
        return age < 0.7
    case .goose:
        if k < 1.1 { c.grounded(min(ease(k, 0, 0.8), out), tall: 9) { drawFlower(&$0, cx + 14, g) }; return age < 0.7 }
        guard let at = h.loose else { c.grounded(min(1 - ease(k, 8.4, 9.3), out), tall: 4) { drawPicked(&$0, cx + 11, g) }; return age < 0.7 }
        // it drops the flower, which lies there a moment
        let fall = min(1, age / 0.3)
        if fall < 1 { drawFlower(&c, at.x, at.y + Int((Double(g - at.y) * fall * fall).rounded())) }
        else { c.grounded(1 - ease(age, 0.6, 1.2), tall: 4) { drawPicked(&$0, at.x - 4, g) } }
        return age < 1.2
    default: return false
    }
}
