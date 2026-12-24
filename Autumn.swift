// The autumn look: treetops along the top, three little trees and a pumpkin at the foot, and leaves on the cards and on
// the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let autumn = Look(
        accent: pair(0xbf4e18, 0xffa24f), ink: pair(0x43271c, 0xfff0dc), softInk: pair(0x86654f, 0xd3ab8c),
        tile: pair(0xffffff, 0xffc896, 0.66, 0.13), empty: pair(0x783c14, 0xffd7b4, 0.16, 0.18), tag: pair(0xfff3e0, 0x4a2a1c),
        onAccent: pair(0xffffff, 0x40190a),
        sky: { $0 ? [(0x2a1916, 0), (0x44261b, 0.58), (0x6b3a1f, 1)] : [(0xfff5e2, 0), (0xfdebcf, 0.55), (0xf8d3a2, 1)] },
        font: "KaushanScript-Regular", fontScale: 1,
        top: { .treetops($0, .of($1)) }, foot: { .grove($0, .of($1)) },
        cardTop: { w, _, _, dark in .leaves(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .oneLeaf(w, .of(dark)) },
        menuTop: 25, menuFoot: 50, paneTop: 34, paneFoot: 70, cardRoom: 4, tileDrop: 0)
}

/// The colors autumn is painted with, by day (light mode) and by night (dark mode).
struct AutumnPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    /// Orange, yellow and red.
    let leaf: [Shades]
    let trunk: UInt32
    let back, front: (color: UInt32, light: UInt32)
    static let day = AutumnPaint(leaf: [(0xf0935a, 0xffb785, 0xd4703a), (0xf7c163, 0xffdc9c, 0xdd9c3c), (0xdd7360, 0xf09a88, 0xb9523f)],
                                 trunk: 0x8a5a3c, back: (0xf4d3a2, 0xfae2bd), front: (0xe8b678, 0xf3cb96))
    static let night = AutumnPaint(leaf: [(0xd97842, 0xf09a64, 0xad5528), (0xe0a448, 0xf3c67c, 0xb87d2a), (0xb9543f, 0xd67a62, 0x8f3b2c)],
                                   trunk: 0x5c3a2c, back: (0x74422a, 0x8a5030), front: (0x8f5530, 0xa86a3e))
    static func of(_ dark: Bool) -> AutumnPaint { dark ? night : day }
}

extension PixelArt {
    private static let smallLeaf = ["..aa.", ".aaba", "aabaa", "abaa.", "b...."]
    private static let bigLeaf = [".....a.....", "..a.aaa.a..", "..aaaaaaa..", "aaaaabaaaaa", ".aaaabaaaa.", "..aababaa..", "...aabaa...", ".....b.....", "......b...."]

    /// Round treetops hanging in from above, with a few leaves falling from them.
    static func treetops(_ w: Int, _ p: AutumnPaint) -> PixelArt {
        var a = PixelArt(w, 14)
        for (i, x) in stride(from: 0, to: w + 10, by: 17).enumerated() {
            let y = [-2, -4, -3, -5][i % 4], r = [9, 10][i % 2], c = p.leaf[i % 3]
            for dy in -r...r {
                for dx in -r...r where hypot(Double(dx), Double(dy)) <= Double(r) + 0.25 {
                    a.set(x + dx, y + dy, dy > r - 2 ? c.dark : Double(dx + dy) < -Double(r) / 2 && (dx + dy) % 2 != 0 ? c.light : c.color)
                }
            }
        }
        for (i, x) in stride(from: 24, to: w - 5, by: 52).enumerated() {
            let c = p.leaf[i % 2 == 0 ? 1 : 0]
            a.stamp(smallLeaf, x, i % 2 == 0 ? 8 : 7, ["a": c.light, "b": c.dark])
        }
        return a
    }

    /// Two hills with three little trees and a pumpkin on the right.
    static func grove(_ w: Int, _ p: AutumnPaint) -> PixelArt {
        let h = 34, left = w - 159
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        for (at, r, c) in [(114, 6, 1), (131, 8, 0), (148, 6, 2)] {
            let x = left + at, y = h - 14 - r, side = Double(r) * 0.6
            a.box(x, y + r - 1, 2, 9) { _, _ in p.trunk }
            a.treetop([(x, y, Double(r)), (x - round(Double(r) * 0.55), y + 2, side), (x + round(side), y + 2, side)], p.leaf[c])
        }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        a.stamp([".....gg.....", "......g.....", "..odoooodoo.", ".oLoLoodoodo", "oLdoLoodoodd", "oLdoooodoodd", "oodoooodoodd", ".odoooodood.", "..dddddddd.."],
                left + 90, h - 14, ["g": 0x6b8a3a, "o": 0xf28a2a, "L": 0xffb866, "d": 0xd0641a])
        return a
    }

    /// Leaves near the corners of a card.
    static func leaves(_ w: Int, _ p: AutumnPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.stamp(bigLeaf, 3, 0, ["a": p.leaf[0].color, "b": p.leaf[0].dark])
        a.stamp(smallLeaf, 15, 3, ["a": p.leaf[1].color, "b": p.leaf[1].dark])
        a.stamp(smallLeaf, w - 11, 2, ["a": p.leaf[2].color, "b": p.leaf[2].dark])
        a.rise = 4
        return a
    }

    /// One leaf on the corner of a tile.
    static func oneLeaf(_ w: Int, _ p: AutumnPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.stamp(bigLeaf, 0, 0, ["a": p.leaf[0].color, "b": p.leaf[0].dark])
        a.rise = 4
        return a
    }
}
