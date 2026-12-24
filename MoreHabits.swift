// A second little habit for some of the pets, taking turns with the first (Habits.swift). The same three parts:
// how it holds itself, what's drawn on top, and the odd heart or word. Mostly the pet itself, with one small thing at most.

import Cocoa

extension Species {
    /// How long each of its other habits lasts (seconds), in turn; most have one, some none.
    var otherHabits: [Double] {
        switch self {
        case .ginger: return [8.4]       // nods off sitting up, and wakes with a jolt (a feather on its nose is drawn too, not switched on yet)
        case .tuxedo: return [7.6, 9]    // wiggles its bum, pounces, and there's nothing there; unrolls the toilet paper
        case .dalmatian: return [7.6]    // has the hiccups
        case .goose: return [9.4]        // picks a flower and puts it down for you
        case .redPanda: return [10]      // snoozes flopped over a log
        case .rat: return [9.6]          // plays hide and seek in a teacup
        case .sheep: return [9]          // a robin lives in its wool
        case .siamese, .calico, .fox, .parrot, .turtle, .bat, .shark, .giraffe: return []
        }
    }
}

/// 0 before `a`, 1 after `b`, easing in and out in between.
private func ease(_ k: Double, _ a: Double, _ b: Double) -> Double {
    let q = min(1, max(0, (k - a) / (b - a)))
    return q * q * (3 - 2 * q)
}

private let paperPats = [1.2, 2.6, 4.0]
private let hiccups = [1.0, 2.5, 5.7]

/// How far down in the teacup the rat is: ears, a peek, and up it comes.
private func cupDuck(_ k: Double) -> Int {
    let stops: [(Double, Double)] = [(0.5, 0), (0.8, 14), (1.5, 14), (1.8, 7), (2.6, 7), (2.8, 14), (3.4, 14), (3.8, 2), (5, 2), (5.2, 14), (6, 14),
                                     (6.2, -5), (6.4, -4), (8.4, -4), (8.8, 14), (9, 14), (9.4, 0)]
    guard let i = stops.firstIndex(where: { k < $0.0 }), i > 0 else { return 0 }
    let (a, from) = stops[i - 1], (b, to) = stops[i]
    return Int((from + (to - from) * ease(k, a, b)).rounded())
}

extension Pet {
    func otherHabitThink(at: (Double) -> Bool) {
        let f = Double(facing), hx = Double(head.x), hy = Double(head.y)
        switch species {
        case .ginger where habitNo == 2: if at(5) { say(["achoo!"], 0.8) }
        case .ginger: if at(2.6) || at(3.9) { spawn(.z, hx + f * 7, hy - 6, vx: f * 1.2, vy: -2.4, life: 1.2) }
        case .tuxedo where habitNo == 2: break
        case .tuxedo: if at(5) { spawn(.question, hx + f * 7, hy - 10, vy: -2, life: 1.2) }
        case .dalmatian: if hiccups.contains(where: at) { say(["hic!"], 0.6) }
        case .goose: if at(8.2) { spawn(.softHeart, hx + f * 8, hy - 6, vx: f * 0.3, vy: -2.4, life: 1.2) }
        case .redPanda: if at(3) || at(5.5) || at(8) { spawn(.z, hx + f * 11, hy - 12, vx: f * 1.2, vy: -2.4, life: 1.8) }
        case .rat: if at(7) { spawn(.softHeart, hx + f * 8, hy - 9, vx: f * 0.3, vy: -2.4, life: 1.6) }
        case .sheep: if at(3.4) { spawn(.note, hx - f * 15, hy - 14, vy: -2, life: 1.3) }
        default: break
        }
    }

    func otherHabitPose(_ p: inout Pose, blink: Bool) {
        let k = actT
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
func drawOtherHabit(_ c: inout Canvas, _ sp: Species, _ p: Pose, _ a: Anchors, cx: Int) {
    let k = p.habit, g = c.h - 2
    func front(_ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col]) {
        var s = Canvas(c.w, c.h)
        s.sprite(x, y, rows, map); s.outline()
        for i in s.px.indices where s.px[i] != 0 { c.px[i] = s.px[i] == Col.outline.rawValue ? Col.whisker.rawValue : s.px[i] }     // (one line round it, not two)
    }
    func flip(_ r: [String]) -> [String] { let w = r.map { $0.count }.max() ?? 0; return r.map { String(($0 + String(repeating: ".", count: w - $0.count)).reversed()) } }
    /// Moves everything drawn so far up (or down, below zero) by some rows.
    func raise(_ n: Int) {
        let was = c.px
        for y in 0..<c.h { for x in 0..<c.w { let from = y + n; c.px[y * c.w + x] = from >= 0 && from < c.h ? was[from * c.w + x] : 0 } }
    }
    let ex = a.eyes.isEmpty ? a.headX : (a.eyes[0].0 + a.eyes[a.eyes.count - 1].0) / 2, ey = a.eyes.first?.1 ?? a.headTop + 4
    let petals: [Character: Col] = ["P": .bowPink, "g": .gold, "G": .sunDark, "l": .leafDark, "L": .leaf]
    switch sp {
    case .ginger where p.habitNo == 2:
        // the feather: rocking down onto its nose, then off with a sneeze
        let level = ["..........WWW", ".....WWWWWWsW", "...WWWWWWssWb", "..WWbWWssWWb.", ".WWWsssWbbb..", "..sssWWb.....", "qs..bb......."]
        let tipped = ["........WW", ".....WWWsW", "....WWWsWb", "..WWWWsWb.", ".WWWWsWb..", ".WbWsWWb..", "..WsWbb...", "..sW.b....", ".s........", "q........."]
        let ink: [Character: Col] = ["W": .white, "b": .fishLight, "s": .fish, "q": .fishDark]
        func feather(_ x: Int, _ y: Int, _ rows: [String]) { front(x - (rows.first?.count ?? 0) / 2, y - rows.count / 2, rows, ink) }
        if k < 3 {
            let q = k / 3, swing = sin(q * 10)
            feather(ex + 8 + Int((swing * 7 * (1 - q)).rounded()), ey + 1 - Int(((1 - q) * 24 - abs(swing) * 2 * (1 - q)).rounded()), swing > 0 ? (swing < 0.5 ? level : tipped) : (swing > -0.5 ? flip(level) : flip(tipped)))
        } else if k < 5 {
            feather(ex + 8, ey + 1 - (k > 4.6 ? 1 : 0), level)                 // its quill on the very tip of its nose
            if k < 4.4 && p.eyes != .closed && p.outfit.glasses == .none, a.eyes.count == 2 {
                for (i, e) in a.eyes.enumerated() { c.rect(e.0, e.1, 2, 2, .eyeHi); c.rect(i == 0 ? e.0 + 1 : e.0, e.1, 1, 2, .eye) }     // cross-eyed
            }
        } else if k < 6.8 {
            let q = (k - 5) / 1.8
            feather(ex + 9 + Int(ease(q, 0, 1.2) * 19), ey + 2 - Int(sin(q * 2.2) * 14), Int(k / 0.3) % 2 == 0 ? tipped : level)
        }
    case .tuxedo where p.habitNo == 2:
        // three pats, and each one sends the roll further off, smaller, with a neat strip of paper behind it
        let gone = paperPats.reduce(0) { $0 + ease(k, $1 + 0.2, $1 + 0.9) } / 3
        let roll = gone < 0.3 ? ["..PPPPP..", ".PPPPPPP.", "PPPPPPPPP", "PPPcccPPP", "PPPckcPPs", "PPPcccPPs", "PPPPPPPPs", ".PPPPPss.", "..Psss..."]
            : gone < 0.8 ? ["..PPP..", ".PPPPP.", "PPcccPP", "PPckcPs", "PPcccPs", ".PPPss.", "..sss.."] : [".PPP.", "PcccP", "Pckcs", "Pcccs", ".sss."]
        let half = roll.count / 2, rx = cx + 15 + Int((gone * 12).rounded())
        guard k < 8.6 else { return }
        c.hline(cx + 9, rx, g, .page); c.set(cx + 8, g - 1, .page)                                              // the loose end turned up
        for x in stride(from: cx + 13, to: rx - half, by: 4) { c.set(x, g, .hemShade) }                       // where it tears
        c.sprite(rx - half, g - 2 * half, roll, ["P": .page, "s": .hemShade, "c": .cookie, "k": .crustDark])
        c.hline(rx - half + 1, rx, g, .page)
        if paperPats.contains(where: { k >= $0 && k < $0 + 0.4 }) {                 // the paw that does it, low and quick
            let reach = cx + 13
            c.rect(cx + 5, g - 3, reach - cx - 6, 2, .body); c.rect(reach - 1, g - 3, 1, 2, .belly)
            c.hline(cx + 5, reach - 1, g - 4, .whisker); c.hline(cx + 5, reach - 1, g - 1, .whisker)
        }
    case .tuxedo:
        // the wiggle: its back end up a little and going from side to side, faster and faster, then dead still
        guard k > 1 && k < 3.4 else { return }
        let still = k > 1.9 && k < 2.1 || k > 3.1, side = still ? 0 : Int((k - 1) / (k < 2 ? 0.2 : 0.1)) % 2 == 0 ? 1 : -1
        let was = c, from = a.headX - a.headW / 2 - 3
        for x in 0..<from {
            let up = x < from - 5 ? 2 : x < from - 2 ? 1 : 0, sx = x - side
            for y in 0...g { c.px[y * c.w + x] = 0 }
            for y in 0...g where sx >= 0 && y + up <= g { c.px[y * c.w + x] = was.px[(y + up) * c.w + sx] }
            for y in (g - up)...g where up > 0 && was.get(x, g - 5) != 0 { c.set(x, y, .body) }
        }
    case .goose:
        // growing there, in its beak, and left on the ground for you
        if k < 1.1 { flower(cx + 14, g) }
        else if k < 7.1 { flower(a.headX + 7, min(g, ey + 5)) }
        else if k < 9.2 { c.sprite(cx + 11, g - 3, ["......PP.", "...L.PgGP", "lllllLgGP", "......PP."].map { String($0.prefix(9)) }, petals) }
        func flower(_ x: Int, _ foot: Int) {
            c.sprite(x - 2, foot - 8, [".PP.P", "PPgPP", ".gGg.", "PPgPP", ".P.PP", "..l..", "..lL.", ".Ll..", "..l.."], petals)
        }
    case .redPanda:
        // a fallen log comes up under it, and it hangs over the top with its legs dangling
        let up = min(7, Int(min(k, 10 - k) * 14))
        guard up > 0 else { return }
        raise(up)
        var log = Canvas(c.w, c.h)
        let top = g - up + 1, L = cx - 15, R = cx + 15
        for (i, col) in [Col.crust, .cowboy, .cowboy, .cowboy, .cowboy, .crustDark, .crustDark].enumerated() where top + i <= g {
            log.hline(L + (i == 0 || i == 6 ? 1 : 0), R - 2, top + i, col)
        }
        for (x0, x1, y) in [(-12, -9, 2), (-2, 1, 3), (8, 10, 2), (-7, -5, 4)] where top + y <= g { log.hline(cx + x0, cx + x1, top + y, .crustDark) }     // bark
        for (i, row) in [".bb.", "bbbb", "bccb", "bccb", "bccb", "bbbb", ".bb."].enumerated() where top + i <= g { log.sprite(R - 3, top + i, [row], ["b": .bread, "c": .crust]) }
        log.outline()
        for i in log.px.indices where log.px[i] != 0 && (c.px[i] == 0 || i / c.w >= top) { c.px[i] = log.px[i] == Col.outline.rawValue ? Col.whisker.rawValue : log.px[i] }
        guard up == 7 else { return }
        // (one leg gives a sleepy kick now and then)
        let kick = [3.2, 6.6].contains { k > $0 && k < $0 + 0.3 } ? 1 : 0
        front(cx - 9, top - 2, ["mmmm", "mmmm", "mmmm", ".mmm", ".mmm"], ["m": .mark])
        front(cx + 5 + kick, top - 2, ["mmmm", "mmmm", "mmmm", ".mmm", ".mmm"], ["m": .mark])
    case .rat:
        // the cup comes up round it: down in it, ears, down, a peek, down, there it is!
        raise(-cupDuck(k))
        let tall = min(8, Int(min(k, 9.6 - k) * 20))
        guard tall > 0 else { return }
        let top = g - tall, L = cx - 7, R = cx + 6
        for y in top...(g + 1) where y < c.h { for x in 0..<c.w where y > top || (x >= L && x <= R) { c.set(x, y, .clear) } }
        for (i, inset) in [0, 0, 0, 0, 0, 1, 1, 2].enumerated() where top + 1 + i <= g { c.hline(L + inset, R - inset, top + 1 + i, i == 0 ? .hem : .mugPink); c.set(R - inset, top + 1 + i, .mugPinkDark) }
        c.hline(L + 3, R - 3, g, .mugPinkDark)
        c.hline(L, R, top, .outline)
        guard tall == 8 else { return }
        c.sprite(cx - 3, top + 3, ["h.h", "hhh", ".h."], ["h": .white])
        for (x, y) in [(1, 2), (2, 2), (3, 3), (3, 4), (2, 5), (1, 5)] { c.set(R + x, top + y, .mugPinkDark) }     // its handle
    case .sheep:
        // a robin, right down in the wool: a peep, up for a look round, a beakful of wool for its nest, and home again
        var up = Int((4 * ease(k, 0.8, 1.2) - 3 * ease(k, 1.8, 2) + 8 * ease(k, 2.4, 2.9) - 9 * ease(k, 7.2, 7.8)).rounded())
        if up == 1 { up = 0 }
        guard up > 0 else { return }
        let x = cx - 8, back = k > 3.4 && k < 4.4, pull = k > 4.8 && k < 5.4 && Int(k / 0.2) % 2 == 0 ? 1 : 0
        guard let wool = (0..<c.h).first(where: { c.get(x + 4, $0) != 0 }) else { return }
        let robin = ["...BBB...", "..BBBBB..", "..BBOEOkk", "..BOOOO..", ".BBOOOOO.", "DDBBOOOO.", "DDDBBWWW.", "TDDBWWW..", "T..WWW..."]
        front(x, wool + 1 - up + pull, Array((back ? flip(robin) : robin).prefix(up - pull)), ["B": .cookieDark, "D": .handle, "T": .handle, "O": .beak, "W": .white, "E": .lapDark, "k": .beakDark])
        if k > 5.2 && up > 3 { c.rect(x + 8, wool + 3 - up + pull, 2, 2, .body) }
        c.hline(x - 1, x + 9, wool + 1, .body); for i in [0, 3, 6, 8] { c.set(x + i, wool, .body) }           // tufts in front of it
    default: break
    }
}
