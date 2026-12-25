import Cocoa

/// The little patch of grass Puff grazes on: it springs up under its nose as it starts, gets nibbled down where its
/// mouth is, and sinks away when it's done (or stays behind, sinking, if something calls it off).
struct GrassPatch {
    var x: CGFloat, y: CGFloat      // where Puff was standing
    var right: Bool                 // ... and which way it faced
    var t0: Double                  // when it came up
    var gone: Double? = nil         // when it began to sink
    var eaten = 0                   // rows nibbled off in the middle

    static let up = 0.4, down = 0.5             // seconds to come up and to sink
    static let blades = [2, 3, 5, 4, 6, 5, 7, 5, 6, 7, 5, 6, 4, 6, 3, 4, 2]
    static let mouth = 6                         // the blade under its nose

    func height(_ t: Double) -> Double {
        let k = gone.map { 1 - (t - $0) / Self.down } ?? min(1, (t - t0) / Self.up)
        return max(0, k * (2 - k))
    }

    /// Its blades, each a cell wide, standing on row `g`, the patch starting at column `x`.
    func draw(_ c: inout Canvas, x: Int, g: Int, t: Double) {
        let grown = height(t)
        for (i, full) in Self.blades.enumerated() {
            let near = abs(i - Self.mouth)
            let bitten = near <= 3 ? eaten : near <= 5 ? eaten / 2 : 0
            let h = Int((Double(max(2, full - bitten)) * grown).rounded())
            guard h > 0 else { continue }
            let col = x + (right ? i : -i), dark = i % 3 == 1
            c.rect(col, g - h + 1, 1, h, dark ? .leafDark : .leaf)
            if !dark && h > 3 && bitten == 0 { c.set(col, g - h + 1, .bambooLight) }      // fresh tips, till they're bitten off
            c.set(col, g, .leafDark)
        }
    }
}

extension Pet {
    /// One mouthful: head down tearing at the grass, then up to chew it.
    static let grazeCycle = 3.2, grazeDown = 2.3

    /// Puff is eating grass right now (on its own or in a scene with a friend).
    var grazing: Bool {
        species == .sheep && act == .graze && (mode == .idle || mode == .social && social == .act)
            && grounded && world.gravity && edge == 0 && stillness < 2
    }

    /// Brings the grass up, nibbles it down and lets it go, and draws it (before the picture is outlined).
    func drawGrass(_ c: inout Canvas, _ a: Anchors, mirrored: Bool) {
        let here = grazing, wanted = here && !(mode == .idle && actDur - actT < GrassPatch.down)
        if let i = grass.indices.last, grass[i].gone == nil,
           !wanted || grass[i].right == mirrored || abs(grass[i].x - x) > 2 * s { grass[i].gone = t }
        if wanted && grass.last?.gone != nil || wanted && grass.isEmpty {
            grass.append(GrassPatch(x: x, y: y, right: !mirrored, t0: t))
        }
        grass.removeAll { $0.gone.map { t - $0 >= GrassPatch.down } ?? false }
        guard !grass.isEmpty else { return }
        let k = actT.truncatingRemainder(dividingBy: Pet.grazeCycle)
        if let i = grass.indices.last, grass[i].gone == nil {
            grass[i].eaten = min(3, Int(actT / Pet.grazeCycle) * 2 + (k > 1.1 ? 1 : 0) + (k > 1.9 ? 1 : 0))
        }
        for p in grass {
            let at = cx + Int(((p.x - x) / s).rounded())
            p.draw(&c, x: at + (p.right ? 1 : -1), g: g + Int(((y - p.y) / s).rounded()), t: t)
        }
        // up again with a blade still hanging out of its mouth, getting shorter as it chews
        if here && k >= Pet.grazeDown {
            let left = 3 - Int((k - Pet.grazeDown) / 0.3), out = mirrored ? -1 : 1
            let mx = head.x + (mirrored ? -2 : 2), my = head.y + 14
            for i in 0..<max(0, left) { c.set(mx + out * i, my + (i + 1) / 2, i == left - 1 ? .leaf : .leafDark) }
        }
    }
}
