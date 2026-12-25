// The St. Patrick's Day look: a string of shamrocks along the top, a rainbow that ends in a pot of gold at the foot, and
// shamrocks on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let stPatricks = Look(
        accent: pair(0x1b8543, 0x7be08c), ink: pair(0x163b26, 0xf0fff0), softInk: pair(0x557a62, 0xa0ccb0),
        tile: pair(0xffffff, 0xb4ffc8, 0.66, 0.12), empty: pair(0x146432, 0xc8ffd7, 0.16, 0.18), tag: pair(0xeffaea, 0x16452f),
        onAccent: pair(0xffffff, 0x06301a),
        sky: { $0 ? [(0x0b2a22, 0), (0x12402f, 0.58), (0x1f5a3a, 1)] : [(0xe9f8e6, 0), (0xf6fbe8, 0.55), (0xd6f0c6, 1)] },
        font: "UncialAntiqua-Regular", fontScale: 0.86,
        top: { .shamrockString($0, .of($1)) }, foot: { .rainbow($0, .of($1)) },
        cardTop: { w, _, _, dark in .shamrocks(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .shamrock(w, .of(dark)) },
        menuTop: 26, menuFoot: 60, paneTop: 36, paneFoot: 78, cardRoom: 4)
}

/// The colors St. Patrick's Day is painted with, by day (light mode) and by night (dark mode).
struct CloverPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    let leaf: Shades, vine: UInt32
    /// Red to violet.
    let bow: [UInt32]
    let back, front: (color: UInt32, light: UInt32)
    let gold: Shades = (0xffcf45, 0xffe48a, 0xe5a52c), pot: Shades = (0x3a3548, 0x5a5468, 0x2a2636)
    static let day = CloverPaint(leaf: (0x4cb866, 0x8bdf9a, 0x2a8a48), vine: 0x6fb37c,
                                 bow: [0xf79a96, 0xfcc48c, 0xfdeb9c, 0x9adf9e, 0x94c8f5, 0xc0abf0],
                                 back: (0xc0e8b0, 0xd6f2ca), front: (0x84cc7a, 0xa6de9c))
    static let night = CloverPaint(leaf: (0x56c070, 0x8ff0a0, 0x3a8a54), vine: 0x3a8a54,
                                   bow: [0xe8807c, 0xeeb072, 0xeedc84, 0x84c988, 0x7fb4e4, 0xa894dc],
                                   back: (0x256a40, 0x2f7a4a), front: (0x3c9654, 0x56b86a))
    static func of(_ dark: Bool) -> CloverPaint { dark ? night : day }
}

extension PixelArt {
    /// Three heart-shaped leaves on a stem.
    private mutating func shamrock(_ x: Int, _ y: Int, _ p: CloverPaint) {
        stamp(["..aa.aa..", "..abaaa..", "..aaaaa..", ".aa.a.aa.", "abaacaaaa", "aaaacaaaa", ".aa.c.aa.", "....c....", "...cc...."],
              x, y, ["a": p.leaf.color, "b": p.leaf.light, "c": p.leaf.dark])
    }

    /// A vine with shamrocks along it.
    static func shamrockString(_ w: Int, _ p: CloverPaint) -> PixelArt {
        var a = PixelArt(w, 15)
        for x in 0..<w { let y = sag(x, every: 53, from: 1, by: 4); a.set(x, y, p.vine); a.set(x, y + 1, p.vine) }
        for x in stride(from: 4, to: w - 4, by: 18) { a.shamrock(x, sag(x + 4, every: 53, from: 1, by: 4), p) }
        return a
    }

    /// Two quiet hills, and a rainbow on the right that ends in a pot of gold.
    static func rainbow(_ w: Int, _ p: CloverPaint) -> PixelArt {
        let h = 38, x0 = w - 9, pot = x0 - 21
        var a = PixelArt(w, h)
        for y in 0..<h {
            for x in (x0 - 30)..<w {
                let band = Int(((27.4 - hypot(Double(x - x0), Double(y - h + 8))) / 2).rounded(.down))
                if p.bow.indices.contains(band) { a.set(x, y, p.bow[band]) }
            }
        }
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for (j, half) in [2, 4, 5].enumerated() {
            for i in -half...half { a.set(pot + i, h - 16 + j, (i + j) % 3 == 0 ? p.gold.light : (i + j) % 3 == 1 ? p.gold.color : p.gold.dark) }
        }
        for (j, half) in [7, 7, 5, 6, 7, 7, 7, 6, 5].enumerated() {
            for i in -half...half { a.set(pot + i, h - 13 + j, j == 0 || i < 2 - half ? p.pot.light : i > half - 2 ? p.pot.dark : p.pot.color) }
        }
        return a
    }

    /// Shamrocks near the corners of a card.
    static func shamrocks(_ w: Int, _ p: CloverPaint) -> PixelArt {
        var a = PixelArt(w, 10)
        a.shamrock(3, 0, p); a.shamrock(w - 13, 1, p)
        a.rise = 4
        return a
    }

    /// One shamrock on the corner of a tile.
    static func shamrock(_ w: Int, _ p: CloverPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.shamrock(0, 0, p)
        a.rise = 4
        return a
    }
}
