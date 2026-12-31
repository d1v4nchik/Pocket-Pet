// The fox peeking round the side of the screen: it strolls off the edge, its paws come round, it leans out for a look
// at you, blinks, and slips back. Now and then, and only while you're there.

import Cocoa

/// The whole fox leaning out, cut off at the edge on the left (facing left it's mirrored).
/// The outline is part of the picture, in the line colour that gets no second outline.
/// O fur, W white, G grey, K lines, E eyes, H their shine, N nose, P cheeks.
private let foxPeek = [
    ".....KK............",
    "....KGGK...........",
    "...KGGGGK..........",
    "...KGWGGK......KKK.",
    "...KOWWGOKKK..KGGGK",
    "..KOOWWOOOOOKKGGGGK",
    ".KOOOOOOOOOOOGGWWGK",
    ".KOOOOOOOOOOOOWWGK.",
    "KOOOOOOOOOOOOOWOOK.",
    "KOOOHEOOOOOOOOOOOK.",
    "KWOOEEOOOOOOOOOOOK.",
    "KWWOEEOOOOOOHEOOOK.",
    "KWWWOOOOOOOOEEOOOK.",
    ".KPPWOONNOOOEEOWWK.",
    ".KWWWWWWWOOOOWWWWK.",
    "..KWWWWWWWWWWWPPK..",
    "KKKKWWWWWWWWWWWWK..",
    "OOWWKKWWWWWWWWKK...",
    "OOWWWWKKKKKKKK.....",
    "OOOWWWWWOOOK...KK..",
    "OOOWWWWOOOOK..KWWK.",
    "OOOOWWWOOOOK.KWWWWK",
    "OOOOWWOOOOK.KWWWWWK",
    "OOOOOOOOOOKKOOWWWWK",
    "OOOOOOOOOOKOOOOWWK.",
    "OOKKOOKKOOKOOOOOOK.",
    "OKGGKKGGKOKOOOOK...",
    "OKGGGKGGGKKOOK....",
    "KKKKKKKKKKKKKK.....",
]
/// Its two front paws holding on to the edge, drawn over the fox and staying put while it leans in and out.
private let foxPeekPaws = ["KKK..", "GGGK.", "GGGGK", "GGGK.", "KKK..", "GGGK.", "GGGGK", "GGGK.", "KKK.."]

/// Cells from the pet's middle to the edge it's peeking round.
let foxPeekEdge = 10

/// `p.peek`: how far out it is, in cells (0 all the way out, -11 one eye showing, -30 only the paws).
func drawPeekingFox(_ c: inout Canvas, _ p: Pose, cx: Int, out: Int) -> Anchors {
    let wall = cx - foxPeekEdge, ox = wall + out, oy = c.h - foxPeek.count
    let map: [Character: Col] = ["O": .body, "W": .belly, "G": .mark2, "K": .whisker, "E": .eye, "H": .eyeHi, "N": .nose, "P": .blush]
    let eyes = [(ox + 4, oy + 9), (ox + 12, oy + 11)]
    let a = Anchors(headX: ox + 9, headTop: oy + 6, headW: 9, eyes: eyes, profile: false, neck: (ox + 9, oy + 17))
    guard out > -30 else {
        c.sprite(wall, oy + 17, foxPeekPaws, map)
        return a
    }
    c.sprite(ox, oy, foxPeek, map)
    for (ex, ey) in eyes where p.eyes != .open {
        c.rect(ex, ey, 2, 3, .body)
        c.hline(ex, ex + 1, ey + 2, .eye)
    }
    peekGlasses(&c, p.outfit.glasses, eyes)
    return a
}

/// Its glasses, tipped along with its head: a lens over each eye and a bridge that steps down between them.
private func peekGlasses(_ c: inout Canvas, _ g: Glasses, _ eyes: [(Int, Int)]) {
    guard g != .none else { return }
    let (lx, ly) = eyes[0], (rx, ry) = eyes[1]
    for (ex, ey) in eyes {
        switch g {
        case .none, .gold, .violet, .threeD: break
        case .shades: c.rect(ex - 1, ey, 4, 3, .lens); c.set(ex, ey, .hatShine)
        case .hearts:
            c.sprite(ex - 1, ey - 1, ["XX.XX", "XXXXX", ".XXX.", "..X.."], ["X": .lensPink])
        case .round:
            let held = [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)].map { c.get(ex + $0.0, ey + $0.1) }
            c.blob(ex - 2, ey - 1, ex + 3, ey + 3, r: 1, .frame)
            c.rect(ex - 1, ey, 4, 3, .glass)
            let shut = held[0] == Col.body.rawValue
            if shut { c.hline(ex, ex + 1, ey + 2, .eye) } else { c.rect(ex, ey, 2, 3, .eye); c.set(ex, ey, .white) }
        }
    }
    let from = lx + (g == .shades ? 3 : 4), to = rx - (g == .round ? 3 : 2)
    for x in from...to { c.set(x, x * 2 > from + to ? ry : ly + 1, .frame) }
}

/// Round the edge again: whatever leans past it is out of sight, and the paws hold on in front.
func finishPeekingFox(_ c: inout Canvas, cx: Int) {
    let wall = cx - foxPeekEdge
    for y in 0..<c.h { for x in 0..<wall { c.set(x, y, .clear) } }
    c.sprite(wall, c.h - foxPeek.count + 17, foxPeekPaws, ["G": .mark2, "K": .whisker])
}

extension Pet {
    /// The side of the screen to peek round: the nearer outer edge, never one with another display or the Dock behind it.
    private func peekSide() -> Int? {
        let all = world.xRange(0), f = world.screen(at: x, y).frame
        let sides = [(-1, x - all.lowerBound, abs(f.minX - all.lowerBound)), (1, all.upperBound - x, abs(f.maxX - all.upperBound))]
        return sides.filter { $0.2 < 1 && $0.1 < 900 }.min { $0.1 < $1.1 }?.0
    }

    /// Off to have a peek, if it's time for one.
    func startPeek() -> Bool {
        if nextPeek == 0 { nextPeek = t + rnd(40, 90) }
        guard species == .fox, t > nextPeek, freeToPlay, !wallMode, !inPlace, grounded, world.idleSecs < 60, !world.musicPlaying,
              let side = peekSide() else { return false }
        nextPeek = t + rnd(180, 360)
        peekFrom = side; peekStep = 0; peekT = 0; peekHold = rnd(3.5, 6)
        act = .peek; actT = 0; actDur = 60
        return true
    }

    private func peekWall() -> CGFloat { let r = world.xRange(0); return peekFrom < 0 ? r.lowerBound : r.upperBound }

    func peekThink(_ dt: Double) {
        if inPlace || wallMode { act = .stand; actT = 0; actDur = 2; return }     // told to hold still, or gravity's off
        peekT += dt
        let away = CGFloat(peekFrom)
        func next() { peekStep += 1; peekT = 0 }
        switch peekStep {
        case 0:                                                    // strolling off the side of the screen
            if go(peekWall() + away * 20 * s, speed: 95, dt) { next() }
        case 1:                                                    // out of sight for a moment
            if peekT > 0.9 {
                facing = -peekFrom
                x = peekWall() - away * (CGFloat(foxPeekEdge) + 0.5) * s
                lastStance = .sit; transitionUntil = 0             // (it's already sitting there: no getting-down frame)
                next()
            }
        case 2:                                                    // the peek
            if peekT > 2.5 + peekHold {
                x = peekWall() + away * 20 * s
                lastStance = .stand; transitionUntil = 0
                next()
            }
        case 3:
            if peekT > 0.5 { next() }
        default:                                                   // and back in, as if nothing happened
            if go(peekWall() - away * 34 * s, speed: 95, dt) { act = .stand; actT = 0; actDur = rnd(1.5, 3) }
        }
    }

    /// How far out it's leaning: paws first, then one eye, a pause, all the way out, and back again.
    private var peekOut: Int {
        func ease(_ a: Double, _ b: Double, _ k: Double) -> Int { let q = clamp(k, 0, 1); return Int((a + (b - a) * q * q * (3 - 2 * q)).rounded()) }
        let u = peekT, back = 1.9 + peekHold
        if u < 0.5 { return -30 }
        if u < 0.8 { return ease(-24, -11, (u - 0.5) / 0.3) }
        if u < 1.5 { return -11 }
        if u < back { return ease(-11, 0, (u - 1.5) / 0.4) }
        return u < back + 0.35 ? ease(0, -24, (u - back) / 0.35) : -30
    }
    /// The bits that move need smooth frames, the long look doesn't.
    var peekSliding: Bool { peekStep == 2 && (peekT < 2 || peekT > 1.8 + peekHold) }

    func peekPose(_ p: inout Pose, blink: Bool) {
        guard peekStep == 2 else { return }
        p.stance = .sit; p.peek = peekOut; p.mouth = .closed; p.bob = 0
        p.eyes = blink ? .closed : .open
    }
}
