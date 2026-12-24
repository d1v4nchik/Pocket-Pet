// The spring look: a cherry branch along the top, a blossoming tree and tulips at the foot (see Look.swift).

import SwiftUI

extension Look {
    static let spring = Look(
        accent: pair(0xd9517f, 0xffa3c0), ink: pair(0x3a3340, 0xf4fff2), softInk: pair(0x7c6b78, 0xa9c9b8),
        tile: pair(0xffffff, 0xbeffd7, 0.66, 0.12), empty: pair(0x6e465a, 0xd2ffe1, 0.15, 0.18), tag: pair(0xfff3f6, 0x24463c),
        onAccent: pair(0xffffff, 0x4a1428),
        sky: { $0 ? [(0x1d2f36, 0), (0x23423d, 0.58), (0x2f5a44, 1)] : [(0xfff1f5, 0), (0xf7f8ea, 0.55), (0xdff2d2, 1)] },
        font: "MarckScript-Regular", fontScale: 1.1,
        top: { .cherryBranch($0, .of($1)) }, foot: { .orchard($0, .of($1)) },
        cardTop: { w, _, _, dark in .cherries(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .cherry(w, .of(dark)) },
        menuTop: 24, menuFoot: 58, paneTop: 34, paneFoot: 78, cardRoom: 4, tileDrop: 0)
}

/// The colors spring is painted with, by day (light mode) and by night (dark mode).
struct SpringPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    let bark, barkLight, barkDark, petal, petalDark, stem: UInt32
    let crown: Shades
    let back, front: (color: UInt32, light: UInt32)
    static let day = SpringPaint(bark: 0x7a5148, barkLight: 0x97695c, barkDark: 0x734a42, petal: 0xff9fb8, petalDark: 0xec6f91, stem: 0x4a9f52,
                                 crown: (0xffc0d1, 0xffdfe8, 0xf598b2), back: (0xc3e6ac, 0xd6f0c4), front: (0x96d480, 0xb4e4a0))
    static let night = SpringPaint(bark: 0x6b4a4a, barkLight: 0x8a6460, barkDark: 0x543838, petal: 0xffc1d1, petalDark: 0xe87a98, stem: 0x3f8a4c,
                                   crown: (0xf5aabe, 0xffc9d7, 0xd98099), back: (0x3d7550, 0x4f8a5c), front: (0x549660, 0x74b878))
    static func of(_ dark: Bool) -> SpringPaint { dark ? night : day }
}

extension PixelArt {
    static func cherryBranch(_ w: Int, _ p: SpringPaint) -> PixelArt {
        var a = PixelArt(w, 14)
        for x in 0..<w {
            let y = round(4 + 2 * sin(Double(x) / 17))
            a.set(x, y, p.bark); a.set(x, y + 1, p.bark)
            if x % 3 != 0 { a.set(x, y - 1, p.barkLight) }
        }
        for (i, x) in stride(from: 4, to: w, by: 26).enumerated() {
            a.flower(x, max(0, round(4 + 2 * sin(Double(x + 3) / 17)) - [3, 2, 4][i % 3]), petal: p.petal, dark: p.petalDark)
        }
        return a
    }

    /// Two green hills with a cherry tree and three tulips on the right.
    static func orchard(_ w: Int, _ p: SpringPaint) -> PixelArt {
        let h = 38, x = w - 23
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.box(x, h - 19, 3, 14) { i, _ in i == 0 ? p.bark : p.barkDark }
        a.treetop([(x + 1, h - 25, 9), (x - 7, h - 21, 6), (x + 9, h - 21, 6)], p.crown)
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for (i, tulip) in [(0xff8fab, 0xffc0d0), (0xffd05a, 0xffe79c), (0xff8fab, 0xffc0d0)].enumerated() {
            a.stamp(["r.r.r", "rrrrr", "rrRrr", ".rrr.", "..g..", "g.g.g", ".ggg.", "..g.."], w - 53 + i * 7, h - (i == 1 ? 14 : 13),
                    ["r": UInt32(tulip.0), "R": UInt32(tulip.1), "g": p.stem])
        }
        return a
    }

    /// Cherry blossoms near the corners of a card.
    static func cherries(_ w: Int, _ p: SpringPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        for (x, y) in [(2, 0), (10, 2), (w - 10, 1)] { a.flower(x, y, petal: p.petal, dark: p.petalDark) }
        a.rise = 4
        return a
    }

    /// One cherry blossom on the corner of a tile.
    static func cherry(_ w: Int, _ p: SpringPaint) -> PixelArt {
        var a = PixelArt(w, 7)
        a.flower(0, 0, petal: p.petal, dark: p.petalDark)
        a.rise = 4
        return a
    }
}
