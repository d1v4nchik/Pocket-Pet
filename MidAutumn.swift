// The Mid-Autumn Festival look: a branch of osmanthus along the top with two lanterns, the full moon and a plate of
// mooncakes at the foot, and osmanthus on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let midAutumn = Look(
        accent: pair(0xa9690f, 0xffd779), ink: pair(0x2f3350, 0xfff8e4), softInk: pair(0x6f7086, 0xaebbd4),
        tile: pair(0xffffff, 0xc8dcff, 0.66, 0.13), empty: pair(0x6e501e, 0xd7e6ff, 0.17, 0.19), tag: pair(0xf6f3e8, 0x25395f),
        onAccent: pair(0xffffff, 0x3d2806),
        sky: { $0 ? [(0x0f1c3a, 0), (0x20335a, 0.56), (0x455a7c, 1)] : [(0xe4ebf4, 0), (0xf8f0dc, 0.55), (0xffe2a6, 1)] },
        font: "Lobster-Regular", fontScale: 0.95,
        top: { .osmanthus($0, .of($1)) }, foot: { .fullMoon($0, .of($1)) },
        cardTop: { w, _, _, dark in .sprigs(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .sprig(w, .of(dark)) },
        menuTop: 28, menuFoot: 62, paneTop: 46, paneFoot: 80, cardRoom: 4)
}

/// The colors the Mid-Autumn Festival is painted with, by day (light mode) and by night (dark mode).
struct MoonPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    let branch, leaf, leafDark, blossom, moon, moonDark: UInt32
    let lanterns: [Shades] = [(0xffc043, 0xfff0b0, 0xe8952a), (0xffa35c, 0xffd0a0, 0xe07a38)]
    let cake: Shades = (0xd9934a, 0xf0b871, 0xb06f30)
    let plate, plateDark: UInt32
    let front: (color: UInt32, light: UInt32)
    static let day = MoonPaint(branch: 0x93765f, leaf: 0x74b494, leafDark: 0x549a78, blossom: 0xf5b03c, moon: 0xfffae4, moonDark: 0xffdd98,
                               plate: 0x7fa6c8, plateDark: 0x5f88ae, front: (0xf7ecd6, 0xffffff))
    static let night = MoonPaint(branch: 0x6a5a52, leaf: 0x5a9f86, leafDark: 0x38705f, blossom: 0xffc85a, moon: 0xffefb8, moonDark: 0xf7dc98,
                                 plate: 0xc9dcf0, plateDark: 0x93aecb, front: (0x52688f, 0x7088ae))
    static func of(_ dark: Bool) -> MoonPaint { dark ? night : day }
}

extension PixelArt {
    /// A branch with small orange blossoms, and two lanterns hanging from it (right of the title).
    static func osmanthus(_ w: Int, _ p: MoonPaint) -> PixelArt {
        var a = PixelArt(w, 21)
        func branch(_ x: Int) -> Int { round(3 + 1.5 * sin(Double(x) / 17)) }
        for x in 0..<w { a.set(x, branch(x), p.branch); a.set(x, branch(x) + 1, p.branch) }
        for (i, x) in stride(from: 6, to: w, by: 17).enumerated() {
            let y = branch(x)
            a.stamp(["..aa.", ".aaab", "aaabb", "abb.."], x - 3, i % 2 == 0 ? y - 3 : y + 1, ["a": p.leaf, "b": p.leafDark])
            a.stamp(["oo", "o."], x + 4, y + 2, ["o": p.blossom])
        }
        for x in 100..<max(w - 5, 100) where x % 106 == 6 || x % 106 == 32 {      // in pairs, one pair in the menu
            let c = p.lanterns[x % 106 == 6 ? 0 : 1], y0 = x % 106 == 6 ? 7 : 9
            for y in (branch(x) + 2)..<y0 { a.set(x, y, p.branch) }
            a.disc(x, y0 + 5, 5) { i, j in abs(i) == 3 ? c.dark : i < -1 && j < 0 ? c.light : c.color }
            a.box(x - 2, y0, 5, 1) { _, _ in 0x8a5a2a }
            a.box(x - 2, y0 + 10, 5, 1) { _, _ in 0x8a5a2a }
        }
        return a
    }

    /// A quiet hill, with the full moon and a plate of mooncakes on the right.
    static func fullMoon(_ w: Int, _ p: MoonPaint) -> PixelArt {
        let h = 38, x0 = w - 27
        var a = PixelArt(w, h)
        a.disc(x0, 18, 17) { x, y in
            let u = Double(x), v = Double(y)
            let mark = hypot(u + 7, v + 7) < 3.4 || hypot(u - 8, v + 8) < 2.6 || hypot(u + 11, v - 2) < 2.2 || hypot(u, v) > 15.8
            return mark ? p.moonDark : p.moon
        }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for (x, y) in [(-7, 9), (7, 9), (0, 15)] {
            a.stamp(["..lllllllll..", ".llalalalall.", "allllalalllla", "aaadaadaadaad", "aaadaadaadaad", ".ddddddddddd."],
                    x0 + x - 6, h - y - 4, ["l": p.cake.light, "a": p.cake.color, "d": p.cake.dark])
        }
        a.box(x0 - 15, h - 7, 31, 1) { _, _ in p.plate }
        a.box(x0 - 11, h - 6, 23, 1) { _, _ in p.plateDark }
        return a
    }

    private mutating func sprig(_ x: Int, _ y: Int, _ p: MoonPaint) {
        stamp(["..aa...", ".aaab..", "aaabboo", "abb.ooo", "...oo.."], x, y, ["a": p.leaf, "b": p.leafDark, "o": p.blossom])
    }

    /// Osmanthus near the corners of a card.
    static func sprigs(_ w: Int, _ p: MoonPaint) -> PixelArt {
        var a = PixelArt(w, 7)
        a.sprig(4, 0, p); a.sprig(w - 12, 1, p)
        a.rise = 3
        return a
    }

    /// One sprig on the corner of a tile.
    static func sprig(_ w: Int, _ p: MoonPaint) -> PixelArt {
        var a = PixelArt(w, 5)
        a.sprig(0, 0, p)
        a.rise = 2
        return a
    }
}
