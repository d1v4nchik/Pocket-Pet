import Cocoa

/// Puff with its head down in the grass, one moment of it: like a real sheep it takes about a bite a second, lips
/// round a tuft, a little jerk of the head to tear it off, a couple of chews, and its nose hardly leaves the grass
/// till it has had a few.
struct Graze {
    var down = 0            // rows its head is lowered (7: nose in the grass)
    var along = 0           // cells its head has moved along the patch
    var tug = false         // tearing a tuft off, eyes shut
    var bites = 0           // how many it has had
    var blade = 0           // cells of a blade still sticking out of its mouth

    static let settle = 0.5, bite = 1.0, mouthfuls = 4, chew = 2.0
    static let round = settle + Double(mouthfuls) * bite + chew      // down, a few bites, up to finish the mouthful
    static let reach = [0, 1, 3, 2]                                    // where each bite of a round is

    /// `t` seconds into grazing, with `left` seconds of it to go.
    init(_ t: Double, left: Double) {
        let k = t.truncatingRemainder(dividingBy: Self.round), eating = k - Self.settle
        let n = max(0, min(Self.mouthfuls - 1, Int(eating / Self.bite)))
        func ease(_ v: Double) -> Double { let q = min(1, max(0, v)); return q * q * (3 - 2 * q) }
        var low = 6 * ease((k - 0.1) / (Self.settle - 0.1))
        bites = Int(t / Self.round) * Self.mouthfuls
        if eating >= Double(Self.mouthfuls) * Self.bite {
            // up to chew: a blade hangs out of its mouth and gets shorter
            let c = eating - Double(Self.mouthfuls) * Self.bite
            low = 6 * (1 - ease(c / 0.4)); bites += Self.mouthfuls
            blade = c < 0.2 ? 0 : max(0, 4 - Int((c - 0.2) / 0.4))
            along = low > 3 ? Self.reach[Self.mouthfuls - 1] : 0
        } else if eating >= 0 {
            let b = eating - Double(n) * Self.bite
            along = Self.reach[n]; bites += n + (b >= 0.36 ? 1 : 0)
            if b < 0.2 { low = 7 } else if b < 0.36 { low = 5; along -= 1; tug = true }
        }
        down = Int(min(low, 6 * ease(left / 0.4) + (left > 0.4 ? 1 : 0)).rounded())
        if down < 4 { tug = false; along = 0 }
    }
}

/// The little patch of grass Puff grazes on: it springs up under its nose as it starts, gets shorter where it
/// bites, and sinks away when it's done (or stays behind, sinking, if something calls it off).
struct GrassPatch {
    var x: CGFloat, y: CGFloat      // where Puff was standing
    var right: Bool                 // ... and which way it faced
    var t0: Double                  // when it came up
    var gone: Double? = nil         // when it began to sink
    var bites = 0, tug = false      // taken out of it; one being torn off right now

    static let up = 0.45, down = 0.5             // seconds to come up and to sink

    /// How tall it is, cell by cell from just behind Puff's front hoof to a little past its nose.
    private static let tall = [1, 2, 1, 3, 2, 1, 3, 2, 3, 1, 2, 3, 1, 3, 2, 1, 3, 2, 4, 2, 3, 1, 2, 1]
    /// Each bite takes the top off the blades around one of these.
    private static let spots = [9, 10, 12, 11]

    /// A few wild blades standing up out of it: where (as in `tall`), how tall, and how far the tip leans over.
    private static let wild = [(0, 4, -2), (2, 5, -1), (17, 7, -1), (20, 6, 1), (22, 4, 2)]

    /// Draws it with Puff's middle at column `mid`, standing on row `g`, over its hooves and chin: a short lawn, dark at
    /// the roots and light at the tips, the wild blades behind it (only where they show past Puff). A thin darker green line goes round it instead of the usual ink.
    func draw(_ c: inout Canvas, mid: Int, g: Int, t: Double) {
        let side = right ? 1 : -1, puff = c
        // up from the middle outwards; it all sinks together
        func grown(_ i: Int) -> Double {
            var k = min(1, max(0, (t - t0 - Double(abs(i - 10)) * 0.012) / (Self.up - 0.18)))
            if let gone { k = min(k, max(0, 1 - (t - gone) / Self.down)) }
            return k * (2 - k)
        }
        var blades: [(x: Int, y: Int, col: Col)] = []
        for (n, (i, tall, lean)) in Self.wild.enumerated() {
            let h = Int((Double(tall) * grown(i)).rounded())
            // each stirs in its own time, and they all shiver when a tuft is torn off
            let bend = Double(lean) + (tug && i > 12 ? -1 : sin(t * 1.7 + Double(n) * 1.9) > 0.7 ? 1 : 0)
            for r in 0..<h {
                let q = Double(r) / Double(tall - 1), x = mid + side * (i - 3 + Int((bend * q * q).rounded()))
                if (-1...1).contains(where: { dy in (-1...1).contains { puff.get(x + $0, g - r + dy) != 0 } }) { continue }
                blades.append((x, g - r, r == h - 1 ? .grassLight : .grass))
            }
        }
        for b in blades { for (dx, dy) in [(-1, 0), (1, 0), (0, -1)] where c.get(b.x + dx, b.y + dy) == 0 { c.set(b.x + dx, b.y + dy, .grassLine) } }
        for b in blades { c.set(b.x, b.y, b.col) }
        var rows: [Int: Int] = [:]                              // column: how tall it is there now
        for (i, full) in Self.tall.enumerated() {
            let eaten = (0..<min(bites, 6)).filter { abs(i - Self.spots[$0 % 4]) <= 2 }.count
            let h = Int((Double(max(1, full - eaten)) * grown(i)).rounded())
            if h > 0 { rows[mid + side * (i - 3)] = h }
        }
        for (x, h) in rows {
            for r in 0..<h { c.set(x, g - r, r == 0 ? .grassDark : r == h - 1 ? .grassLight : .grass) }
            c.set(x, g - h, .grassLine); c.set(x, g + 1, .grassLine)
            for d in [-1, 1] { for r in rows[x + d, default: 0]..<max(h, rows[x + d, default: 0]) { c.set(x + d, g - r, .grassLine) } }
        }
    }
}

extension Pet {
    /// Puff is eating grass right now (on its own or in a scene with a friend).
    var grazing: Bool {
        species == .sheep && act == .graze && (mode == .idle || mode == .social && social == .act)
            && grounded && world.gravity && edge == 0 && stillness < 2 && !world.snow.on
    }

    /// Head down in the grass, tearing and chewing, up now and then to finish a mouthful.
    func grazePose(_ p: inout Pose, blink: Bool) {
        if world.snow.on { p.stance = .stand; p.mouth = .closed; p.eyes = blink ? .closed : .happy; return }      // the grass is under the snow: just stands there
        let z = Graze(actT, left: mode == .idle ? actDur - actT : 9)
        p.stance = .stand; p.graze = z; p.mouth = .closed; p.bob = 0
        p.eyes = z.tug || blink ? .closed : z.blade > 0 ? .happy : .open
        if z.bites > 0 && !z.tug { p.chew = [0, 1, 0, -1][Int(actT / 0.2) % 4] }      // round and round
    }

    /// Brings the grass up, lets it be eaten down and lets it go, and draws it (before the picture is outlined).
    func drawGrass(_ c: inout Canvas, _ z: Graze?, mirrored: Bool) {
        let here = grazing, wanted = here && !(mode == .idle && actDur - actT < GrassPatch.down)
        if let i = grass.indices.last, grass[i].gone == nil,
           !wanted || grass[i].right == mirrored || abs(grass[i].x - x) > 2 * s { grass[i].gone = t }
        if wanted && grass.last?.gone != nil || wanted && grass.isEmpty {
            grass.append(GrassPatch(x: x, y: y, right: !mirrored, t0: t))
        }
        grass.removeAll { $0.gone.map { t - $0 >= GrassPatch.down } ?? false }
        guard !grass.isEmpty else { return }
        if let i = grass.indices.last, grass[i].gone == nil, let z { grass[i].bites = z.bites; grass[i].tug = z.tug }
        for p in grass {
            p.draw(&c, mid: cx + Int(((p.x - x) / s).rounded()), g: g + Int(((y - p.y) / s).rounded()), t: t)
        }
        // up again with a blade still hanging out of its mouth, getting shorter as it chews
        if here, let z, z.blade > 0 {
            let out = mirrored ? -1 : 1, sway = Int(actT / 0.2) % 2
            for i in 0..<z.blade { c.set(head.x + out * (2 + i), head.y + 13 + (i > 1 ? 1 : 0) + (i == 3 ? sway : 0), i == z.blade - 1 ? .grassLight : .grass) }
        }
    }
}
