// The Tanabata look: a bamboo branch along the top with wishes on strips of paper, bamboo at the foot, and stars on the
// cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let tanabata = Look(
        accent: pair(0x4a60c4, 0xa6bcff), ink: pair(0x25305c, 0xf2f5ff), softInk: pair(0x66709a, 0xa9b4e2),
        tile: pair(0xffffff, 0xb4c8ff, 0.66, 0.13), empty: pair(0x3246a0, 0xc8d7ff, 0.16, 0.19), tag: pair(0xeef2fd, 0x1f2b68),
        onAccent: pair(0xffffff, 0x141c4a),
        sky: { $0 ? [(0x0c1436, 0), (0x1b2660, 0.56), (0x3d3f8c, 1)] : [(0xdce8fb, 0), (0xefe9fb, 0.55), (0xfbe6ee, 1)] },
        font: "CaveatBrush-Regular", fontScale: 1.05,
        top: { .wishes($0, .of($1)) }, foot: { .bamboo($0, .of($1)) },
        cardTop: { w, _, _, dark in .wishStars(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .wishStar(w, .of(dark)) },
        menuTop: 28, menuFoot: 58, paneTop: 46, paneFoot: 78, cardRoom: 4)
}

/// The colors Tanabata is painted with, by day (light mode) and by night (dark mode).
struct WishPaint {
    let stalk: (color: UInt32, light: UInt32, dark: UInt32)
    let thread: UInt32
    /// The strips of paper: red, yellow and violet, and the writing on them.
    let papers: [(color: UInt32, ink: UInt32)] = [(0xef6b62, 0xffffff), (0xffd35c, 0xc08a30), (0xa486e8, 0xffffff)]
    let star: (color: UInt32, light: UInt32)
    let back, front: (color: UInt32, light: UInt32)
    static let day = WishPaint(stalk: (0x6cb47c, 0xa0d8a4, 0x4f9862), thread: 0x9aa6d8, star: (0xf0b63a, 0xfff0b0),
                               back: (0xd5ddf6, 0xe4e9fb), front: (0xaab8ea, 0xc5d0f3))
    static let night = WishPaint(stalk: (0x4f9a6a, 0x7cc88e, 0x35724e), thread: 0xdfe6ff, star: (0xffd76a, 0xfff0b0),
                                 back: (0x2f3878, 0x404a94), front: (0x1c2554, 0x36428a))
    static func of(_ dark: Bool) -> WishPaint { dark ? night : day }
}

extension PixelArt {
    /// A bamboo branch with leaves, and three wishes hanging from it (right of the title).
    static func wishes(_ w: Int, _ p: WishPaint) -> PixelArt {
        var a = PixelArt(w, 21)
        for x in 0..<w {
            let y = sag(x, every: 159, from: 1, by: 3)
            a.set(x, y, p.stalk.light); a.set(x, y + 1, p.stalk.color)
            if x % 26 == 1 { a.box(x, y - 1, 1, 4) { _, _ in p.stalk.dark } }
        }
        for x in stride(from: 14, to: w, by: 26) {
            let y = sag(x, every: 159, from: 1, by: 3) + 2
            for side in [-1, 1] {
                for i in 0..<7 {
                    a.set(x + side * i, y + round(Double(i) * 0.6), p.stalk.light)
                    if (2...4).contains(i) { a.set(x + side * i, y + round(Double(i) * 0.6) + 1, p.stalk.color) }
                }
            }
        }
        for x in 90..<max(w - 5, 90) {                       // in threes, one set in the menu
            guard let k = [104, 20, 42].firstIndex(of: x % 106) else { continue }
            let y0 = [8, 11, 8][k], c = p.papers[k]
            for y in 4..<y0 { a.set(x, y, p.thread) }
            a.box(x - 2, y0, 5, 10) { i, j in abs(i - 2) < 2 && [2, 4, 7].contains(j) ? c.ink : c.color }
        }
        return a
    }

    /// Two quiet hills, with three stalks of bamboo on the right.
    static func bamboo(_ w: Int, _ p: WishPaint) -> PixelArt {
        let h = 38
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        for (at, tall) in [(36, 25), (26, 34), (14, 29)] {
            let x = w - at
            for y in 3..<tall {
                let ring = y % 8 == 7
                a.set(x, h - y, ring ? p.stalk.dark : p.stalk.light); a.set(x + 1, h - y, ring ? p.stalk.dark : p.stalk.color); a.set(x + 2, h - y, ring ? p.stalk.dark : p.stalk.color)
            }
            for (side, from) in [(1, 0), (-1, 6)] {          // two leaves on each
                for i in 0..<6 {
                    let lx = side > 0 ? x + 3 + i : x - 1 - i, ly = h - tall + 2 + from + i / 2
                    a.set(lx, ly, p.stalk.light)
                    if (1...4).contains(i) { a.set(lx, ly + 1, p.stalk.color) }
                }
            }
        }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        return a
    }

    private mutating func star(_ x: Int, _ y: Int, _ p: WishPaint) {
        stamp(["...a...", "...a...", "aabbbaa", ".abbba.", ".aabaa.", ".a...a."], x, y, ["a": p.star.color, "b": p.star.light])
    }

    /// Stars near the corners of a card.
    static func wishStars(_ w: Int, _ p: WishPaint) -> PixelArt {
        var a = PixelArt(w, 8)
        a.star(4, 0, p); a.star(w - 12, 1, p)
        a.rise = 4
        return a
    }

    /// One star on the corner of a tile.
    static func wishStar(_ w: Int, _ p: WishPaint) -> PixelArt {
        var a = PixelArt(w, 6)
        a.star(0, 0, p)
        a.rise = 3
        return a
    }
}
