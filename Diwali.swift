// The Diwali look: marigold garlands along the top, three oil lamps at the foot, and marigolds on the cards and on the pet
// you picked (see Look.swift).

import SwiftUI

extension Look {
    static let diwali = Look(
        accent: pair(0xb92a78, 0xffbe47), ink: pair(0x4a1a3c, 0xfff2dc), softInk: pair(0x8a5a70, 0xdba7c4),
        tile: pair(0xffffff, 0xffc3dc, 0.66, 0.13), empty: pair(0x962864, 0xffd2e6, 0.16, 0.19), tag: pair(0xfff3e6, 0x4c1a54),
        onAccent: pair(0xffffff, 0x4a1c06),
        sky: { $0 ? [(0x240c36, 0), (0x45154e, 0.56), (0x7a2450, 1)] : [(0xfff3dd, 0), (0xffe9d8, 0.55), (0xffd0b0, 1)] },
        font: "YatraOne-Regular", fontScale: 0.95,
        top: { w, _ in .garlands(w) }, foot: { .lamps($0, .of($1)) },
        cardTop: { w, _, _, _ in .marigolds(w) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, _ in .oneMarigold(w) },
        menuTop: 26, menuFoot: 42, paneTop: 44, paneFoot: 62, cardRoom: 4)
}

/// The colors Diwali is painted with, by day (light mode) and by night (dark mode).
struct DiyaPaint {
    let clay: (color: UInt32, light: UInt32, dark: UInt32) = (0xc9623a, 0xe88a52, 0x9c4426)
    let rim: UInt32 = 0xf7b65a, dots: UInt32 = 0xffe08a
    let back, front: (color: UInt32, light: UInt32)
    static let day = DiyaPaint(back: (0xffd9c2, 0xffe8d8), front: (0xf7a98c, 0xffc9b0))
    static let night = DiyaPaint(back: (0x6d2352, 0x863062), front: (0xa8406a, 0xcf6288))
    static func of(_ dark: Bool) -> DiyaPaint { dark ? night : day }
}

extension PixelArt {
    /// A marigold: orange, or yellow when `pale`.
    mutating func marigold(_ x: Int, _ y: Int, _ r: Int, pale: Bool) {
        let c: (UInt32, UInt32, UInt32) = pale ? (0xffd13d, 0xffe47a, 0xf0a81c) : (0xff9a1f, 0xffb83d, 0xe87410)
        disc(x, y, Double(r)) { i, j in i == 0 && j == 0 ? c.2 : (abs(i) + abs(j)) % 2 == 1 ? c.0 : c.1 }
    }

    /// Garlands of marigolds, with a short string of them where two meet.
    static func garlands(_ w: Int) -> PixelArt {
        var a = PixelArt(w, 19)
        for (i, x) in stride(from: 2, to: w + 2, by: 5).enumerated() { a.marigold(x, sag(x, every: 53, from: 1, by: 6), 2, pale: i % 2 == 0) }
        for x in stride(from: 53, to: w, by: 53) { for k in 0..<3 { a.marigold(x, 6 + k * 5, 2, pale: k % 2 == 0) } }
        return a
    }

    /// Two quiet hills, with three oil lamps on the right.
    static func lamps(_ w: Int, _ p: DiyaPaint) -> PixelArt {
        let h = 30
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for (at, y, bowl) in [(46, 10, [7, 7, 6, 5, 3]), (9, 10, [7, 7, 6, 5, 3]), (27, 13, [10, 10, 9, 8, 7, 5, 3])] {
            let x = w - at, y0 = h - y
            for (j, half) in bowl.enumerated() {
                a.box(x - half, y0 + j, half * 2 + 1, 1) { i, _ in j == 0 ? p.rim : i < half / 2 ? p.clay.light : i > half * 3 / 2 ? p.clay.dark : p.clay.color }
            }
            for i in stride(from: 4 - bowl[0], through: bowl[0] - 4, by: 3) { a.set(x + i, y0 + 2, p.dots) }
            a.stamp(["...o...", "...o...", "..oyo..", "..oyo..", ".oyyyo.", ".oywyo.", "..oyo..", "...k..."], x - 3, y0 - 8,
                    ["o": 0xff9a2e, "y": 0xffdc5a, "w": 0xfffbe0, "k": 0x5a2a1a])
        }
        return a
    }

    /// Marigolds near the corners of a card.
    static func marigolds(_ w: Int) -> PixelArt {
        var a = PixelArt(w, 9)
        a.marigold(7, 4, 3, pale: false); a.marigold(14, 5, 2, pale: true); a.marigold(w - 9, 4, 3, pale: false)
        a.rise = 4
        return a
    }

    /// One marigold on the corner of a tile.
    static func oneMarigold(_ w: Int) -> PixelArt {
        var a = PixelArt(w, 7)
        a.marigold(3, 3, 3, pale: false)
        a.rise = 3
        return a
    }
}
