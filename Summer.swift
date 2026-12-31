// The summer look: a striped beach awning on top, and the sea with a palm tree and a sailboat at the foot (see Look.swift).

import SwiftUI

extension Look {
    static let summer = Look(
        accent: pair(0x0c8ca3, 0xffc261), ink: pair(0x173a4a, 0xfff3e4), softInk: pair(0x4f7482, 0xd5b5c9),
        tile: pair(0xffffff, 0xffd7c8, 0.66, 0.14), empty: pair(0x145a6e, 0xffe1d7, 0.16, 0.2), tag: pair(0xe9f8fc, 0x3a2f5e),
        onAccent: pair(0xffffff, 0x4a2408),
        sky: { $0 ? [(0x1b2550, 0), (0x4a3470, 0.52), (0xa4536f, 1)] : [(0xbfe9fb, 0), (0xe2f6fb, 0.5), (0xfff2cd, 1)] },
        font: "Shrikhand-Regular", fontScale: 0.87,
        top: { .awning($0, stripe: 12, drop: 6, corner: 0, .of($1)) }, foot: { .beach($0, .of($1)) },
        cardTop: { w, r, _, dark in .awning(w, stripe: 11, drop: 2, corner: r, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, r, _, dark in .awning(w, stripe: 6, drop: 2, corner: r, .of(dark)) },
        menuTop: 24, menuFoot: 58, paneTop: 30, paneFoot: 78, cardRoom: 4)
}

/// The colors summer is painted with, by day (light mode) and at sunset (dark mode).
struct BeachPaint {
    /// The awning's two stripes, each with its shaded edge.
    let coral, cream: (color: UInt32, dark: UInt32)
    let sea, crest, foam: UInt32
    let sand: (color: UInt32, light: UInt32)
    let trunk, leaf: (color: UInt32, dark: UInt32)
    static let day = BeachPaint(coral: (0xff8d80, 0xee6f68), cream: (0xffffff, 0xe8edf0), sea: 0x7fd3e6, crest: 0xa5e3f0, foam: 0xffffff,
                                sand: (0xffeabf, 0xfff6e0), trunk: (0xb98455, 0x97663f), leaf: (0x5cc07c, 0x3f9f66))
    static let night = BeachPaint(coral: (0xe8746c, 0xc9585a), cream: (0xffeedd, 0xdcc6b8), sea: 0x4a68a8, crest: 0x6484bf, foam: 0xd9e2f2,
                                  sand: (0xe8c294, 0xf3d6ae), trunk: (0x8f6152, 0x6f4a40), leaf: (0x4c9a78, 0x35755e))
    static func of(_ dark: Bool) -> BeachPaint { dark ? night : day }
}

extension PixelArt {
    /// Striped cloth with a scalloped edge. On a card or a tile (`corner` above 0) it follows the rounded corners.
    static func awning(_ w: Int, stripe n: Int, drop: Int, corner r: Int, _ p: BeachPaint) -> PixelArt {
        var a = PixelArt(w, drop + n / 2 + 2)
        let half = Double(n) / 2
        for x in 0..<w {
            let s = (x / n) % 2 == 0 ? p.coral : p.cream, u = Double(x % n) - (half - 0.5)
            let low = drop + round(max(0, half * half - u * u).squareRoot() * 0.7), top = r > 0 ? curve(x, w, corner: r) : 0
            guard top <= low else { continue }
            for y in top...low { a.set(x, y, y == low || x % n == n - 1 ? s.dark : s.color) }
        }
        a.rise = r > 0 ? 1 : 0
        return a
    }

    /// The sea with a little sailboat, and sand with a palm tree on the right.
    static func beach(_ w: Int, _ p: BeachPaint, boat: Int = 34) -> PixelArt {
        let h = 38, left = w - 159
        var a = PixelArt(w, h)
        for x in 0..<w {
            for y in (h - 19)..<h {
                let wave = y % 5 == 0 && sin(Double(x - left) / 6 + Double(y)) > 0.75
                a.set(x, y, y == h - 19 ? p.crest : wave ? p.foam : p.sea)
            }
        }
        a.stamp(["....w....", "...ww....", "..www....", ".wwwwr...", ".wwwwrr..", "wwwwwrrr.", "bbbbbbbbb", ".bBBBBBb."], left + boat, h - 25,
                ["w": 0xfffaf0, "r": 0xff8d80, "b": 0xa8623a, "B": 0xd08a52])
        a.hill(p.sand, base: 6, [(142, 34, 7), (20, 30, 1)])
        let x = w - 21
        for i in 0..<18 {
            let lean = round(4 * sin(Double(i) / 18 * 1.5))
            for k in 0..<3 { a.set(x - lean + k, h - 11 - i, i % 4 == 0 || k == 2 ? p.trunk.dark : p.trunk.color) }
        }
        for (dx, dy) in [(-14.0, 1.0), (-10, -6), (6, -7), (13, 0)] {
            for i in 0...33 {
                let t = Double(i) / 33, thick = 3 * (1 - t) + 1
                for k in 0..<4 where Double(k) < thick {
                    a.set(round(Double(x - 3) + dx * t), round(Double(h - 29) + dy * t + 7 * t * t) + k, k == 0 ? p.leaf.color : p.leaf.dark)
                }
            }
        }
        return a
    }
}
