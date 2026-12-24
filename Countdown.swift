// New Year's Eve: from ten to midnight the pets are up with party hats on. They count down the last ten seconds, taking
// turns, and at midnight they cheer, hop, blow party blowers and throw confetti. Once a year, for half a minute; the
// rest of the time it costs a glance at the clock.
//
// To see it any time: `PocketPet --countdown` puts midnight half a minute after the app opens.
// What comes before and after it is in NewYearMoments.swift.

import Cocoa

/// Midnight on New Year's Eve, and how far off it is.
struct PartyClock {
    /// Seconds to go; below zero, seconds since. Infinite when it isn't New Year's.
    private(set) var left = Double.infinity
    private var midnight = Date.distantPast, nextLook = 0.0
    /// Trying it out: how far off midnight is when the app opens.
    private static let rehearsal: Double? = {
        let args = CommandLine.arguments
        return args.contains("--countdown") ? 30 : args.contains("--stay-up") ? 7200 : args.contains("--sunrise") ? -8 * 3600 : nil
    }()
    static var rehearsing: Bool { rehearsal != nil }

    /// `t`: the pets' own clock.
    mutating func look(_ t: Double, on: Bool) {
        if let start = Self.rehearsal { left = start - t; return }
        guard on else { left = .infinity; return }
        if t > nextLook {                // which midnight that is, looked up once a minute (you may have changed time zones)
            nextLook = t + 60
            let c = Calendar(identifier: .gregorian)
            midnight = c.date(from: DateComponents(year: c.component(.year, from: Date().addingTimeInterval(43200)), month: 1, day: 1)) ?? .distantPast
        }
        left = midnight.timeIntervalSinceNow
    }

    /// For checking it without waiting.
    mutating func pretend(_ secs: Double) { left = secs }

    static let cheerLength = 14.0
    /// Hats on, and nobody nods off: ten minutes before to twenty minutes after.
    var hats: Bool { left <= 600 && left > -1200 }
    /// From ten past nine until the hats go on: they try to stay up.
    var lateNight: Bool { left > 600 && left < 10200 }
    /// New Year's morning, from five until two in the afternoon (for late sleepers).
    var morning: Bool { left < -5 * 3600 && left > -14 * 3600 }
    /// The number to call out now.
    var count: Int? { left > 0 && left <= 10 ? Int(left.rounded(.up)) : nil }
    var cheering: Bool { left <= 0 && left > -Self.cheerLength }
    var on: Bool { count != nil || cheering }
}

extension Pet {
    /// Everyone drops what they're doing for the countdown, unless you asked them to nap, study or hold still, or it's a
    /// bad moment (in your hand, falling, mid-bite). True: it's busy with the party.
    func party(_ dt: Double) -> Bool {
        let clock = world.partyClock
        if world.sky.on && !clock.on {
            if mode == .party { skyThink(dt); return true }
            return joinSky()
        }
        if mode == .party {
            guard clock.on else {
                setMode(.idle); act = isBird ? .stand : .sit; actT = 0; actDur = rnd(3, 6)
                return true
            }
            moving = false
            partyThink(clock)
            return true
        }
        guard clock.left <= 14, clock.left > 4 - PartyClock.cheerLength, stillness < 2, !forcedNap, !studying,
              ![.held, .glide, .drift, .landing, .dizzy, .eating, .study, .waking, .agenda].contains(mode) else { return false }
        if isAsleep {                    // up a little early, to be wide awake for the ten
            setMode(.waking)
            return true
        }
        guard clock.on else { return false }
        partyBursts = 0
        begin(.party)
        return mode == .party            // a bird in the air comes down first
    }

    private func partyThink(_ clock: PartyClock) {
        let here = world.pets.filter { $0.mode == .party }
        let turn = here.firstIndex { $0 === self } ?? 0
        if let n = clock.count {
            if (10 - n) % here.count == turn { if bubbleLines != ["\(n)"] { say(["\(n)"], 0.95) } }
            else if bubbleLines.first.flatMap({ Int($0) }) != nil { bubbleUntil = 0 }
            return
        }
        let since = -clock.left
        if partyBursts < 2 && since > Double(partyBursts) * 1.6 {
            if partyBursts == 0 && turn == 0 {
                say(["HAPPY NEW YEAR!"], 6)
                world.synth.play("pop")
            }
            partyBursts += 1
            for _ in 0..<14 {
                spawn(.confetti, Double(head.x) + rnd(-3, 3), Double(head.y) - 1, vx: rnd(-9, 9), vy: -rnd(9, 20), life: rnd(2.4, 3.6), g: 14, size: Int(rnd(0, 3.99)))
            }
        }
    }

    /// Counting: whoever's turn it is calls it out. Then half of them hop and cheer while the others blow their blowers,
    /// and they swap, each at its own pace.
    func partyPose(_ p: inout Pose, blink: Bool) {
        let clock = world.partyClock
        if world.sky.on && !clock.on { skyPose(&p, blink: blink); return }
        p.stance = .sit; p.prop = .none; p.bob = 0; p.tailUp = false; p.arm = .rest
        p.mouth = .closed
        if let n = clock.count {
            let mine = t < bubbleUntil && bubbleLines == ["\(n)"]
            p.eyes = blink ? .closed : mine ? .open : .up
            p.mouth = mine && Double(n) - clock.left < 0.4 ? .open : .closed
            return
        }
        let since = -clock.left, me = Double(petIndex)
        p.eyes = .happy
        if (petIndex + Int(since / 3.6)) % 2 == 0 {
            let c = (since + me * 0.45).truncatingRemainder(dividingBy: 1.5)
            p.blower = c < 0.6 ? 1 : c < 0.75 || c > 1.35 ? 5 : 10
        } else {
            let pace = 0.5 + 0.07 * (me * 2).truncatingRemainder(dividingBy: 5), u = (since / pace + me * 0.37).truncatingRemainder(dividingBy: 1)
            p.hop = family == .bat ? 0 : Int((16 * u * (1 - u)).rounded())           // (a bat hangs on)
            p.mouth = Int(since * 4 + me) % 3 == 0 ? .closed : .open
        }
    }
}

/// The party blower, from its mouth: rolled up (1), or out this many cells.
func drawBlower(_ c: inout Canvas, _ sp: Species, _ a: Anchors, length n: Int) {
    guard n > 0, let eye = a.eyes.first else { return }
    let (mx, my): (Int, Int)
    switch sp {                          // its mouth, from its (left) eye
    case .goose: (mx, my) = (6, 1)
    case .parrot, .bat: (mx, my) = (5, 3)
    case .turtle: (mx, my) = (4, 2)
    case .redPanda, .giraffe: (mx, my) = (4, 4)
    case .shark: (mx, my) = (12, 4)
    case .rat: (mx, my) = (7, 2)
    case .sheep: (mx, my) = (6, 5)
    default: (mx, my) = (4, 3)
    }
    let x = eye.0 + mx, y = eye.1 + my
    var b = Canvas(c.w, c.h)
    b.hline(x + 1, x + 2, y, .gold)
    if n < 3 {
        b.sprite(x + 3, y - 2, ["BPB", "PGP", "PPB"], ["P": .partyPink, "B": .partyBlue, "G": .gold])
    } else {
        for i in 0..<n { for yy in [y - 1, y] { b.set(x + 3 + i, yy, i / 2 % 2 == 0 ? .partyPink : .partyBlue) } }
        b.set(x + 2 + n, y - 2, .gold); b.set(x + 3 + n, y - 2, .gold); b.set(x + 3 + n, y - 1, .partyPink); b.set(x + 3 + n, y, .gold)
    }
    for yy in max(1, y - 3)...min(c.h - 2, y + 1) {
        for xx in max(1, x + 1)..<(c.w - 1) where b.get(xx, yy) == 0 {
            if b.get(xx - 1, yy) != 0 || b.get(xx + 1, yy) != 0 || b.get(xx, yy - 1) != 0 || b.get(xx, yy + 1) != 0,
               c.get(xx, yy) != 0 { c.set(xx, yy, .outline) }        // over its own face (the rest gets its line with everything else)
        }
    }
    for i in b.px.indices where b.px[i] != 0 { c.px[i] = b.px[i] }
}
