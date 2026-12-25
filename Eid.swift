// The Eid look: a gold edge along the top with a crescent, a lantern and a star hanging from it, a mosque at the foot, and
// a crescent on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let eid = Look(
        accent: pair(0x0f7a74, 0xf5cb6b), ink: pair(0x173b43, 0xfff7e2), softInk: pair(0x55767a, 0xa5bfd6),
        tile: pair(0xffffff, 0xaad7ff, 0.66, 0.13), empty: pair(0x0f5a5a, 0xbee1ff, 0.16, 0.19), tag: pair(0xf0f8f3, 0x16345f),
        onAccent: pair(0xffffff, 0x3a2a06),
        sky: { $0 ? [(0x0c1a3a, 0), (0x14305a, 0.58), (0x1f4d6e, 1)] : [(0xe6f3f1, 0), (0xf4f3e4, 0.55), (0xf9e4b9, 1)] },
        font: "ArefRuqaa-Bold", fontScale: 0.95,
        top: { .hangingLamp($0, .of($1)) }, foot: { .mosque($0, .of($1)) },
        cardTop: { w, _, _, dark in .crescents(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .oneCrescent(w, .of(dark)) },
        menuTop: 28, menuFoot: 54, paneTop: 46, paneFoot: 74, cardRoom: 4)
}

/// The colors Eid is painted with, by day (light mode) and by night (dark mode).
struct CrescentPaint {
    let gold, goldLight: UInt32
    /// The mosque, its shaded side and its lit windows.
    let wall, wallDark, window: UInt32
    let back, front: (color: UInt32, light: UInt32)
    static let day = CrescentPaint(gold: 0xd9ab4a, goldLight: 0xecca74, wall: 0x8fbfb2, wallDark: 0x7aaea1, window: 0xfff3c4,
                                   back: (0xdbe9dc, 0xe8f2e6), front: (0xa9cfc3, 0xc4e0d6))
    static let night = CrescentPaint(gold: 0xf0c465, goldLight: 0xffe9ac, wall: 0x0d2140, wallDark: 0x091830, window: 0xffd980,
                                     back: (0x1b3a63, 0x264a78), front: (0x102748, 0x22426e))
    static func of(_ dark: Bool) -> CrescentPaint { dark ? night : day }
}

extension PixelArt {
    private mutating func crescent(_ cx: Int, _ cy: Int, _ r: Int, _ color: UInt32) {
        let R = Double(r)
        for y in -r...r {
            for x in -r...r where hypot(Double(x), Double(y)) <= R + 0.3 && hypot(Double(x) - R * 0.5, Double(y) + R * 0.25) > R * 0.82 {
                set(cx + x, cy + y, color)
            }
        }
    }

    /// A gold scalloped edge, with a crescent, a lantern and a star hanging from it (right of the title).
    static func hangingLamp(_ w: Int, _ p: CrescentPaint) -> PixelArt {
        var a = PixelArt(w, 21)
        for x in 0..<w {
            let low = round(1 + 4 * pow(1 - abs(Double(x % 16) - 7.5) / 7.5, 0.6))
            for y in 0..<low { a.set(x, y, y == low - 1 ? p.gold : p.goldLight) }
        }
        for x in 100..<max(w - 5, 100) {                     // in threes, one set in the menu
            guard let k = [104, 19, 40].firstIndex(of: x % 106) else { continue }
            for y in 4..<[8, 7, 11][k] { a.set(x, y, p.gold) }
            switch k {
            case 0: a.crescent(x, 13, 5, p.goldLight)
            case 1: a.stamp(["....g....", "...ggg...", "..ggggg..", ".gyyYyyg.", ".gyYwYyg.", ".gyYwYyg.", ".gyyYyyg.", "..gyyyg..", "...ggg...", "....g...."],
                            x - 4, 7, ["g": p.gold, "y": 0xffb84a, "Y": 0xffe08a, "w": 0xfffbe0])
            default: a.stamp(["...a...", ".a.a.a.", "..aaa..", "aaabaaa", "..aaa..", ".a.a.a.", "...a..."], x - 3, 11, ["a": p.goldLight, "b": 0xffffff])
            }
        }
        return a
    }

    /// Two quiet hills, with a mosque on the right.
    static func mosque(_ w: Int, _ p: CrescentPaint) -> PixelArt {
        let h = 36, x0 = w - 29, foot = h - 5
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.box(x0 - 10, foot - 9, 21, 9) { i, _ in i > 17 ? p.wallDark : p.wall }
        for (j, half) in [1, 3, 5, 6, 7, 8, 8, 9, 9, 9].enumerated() {
            a.box(x0 - half, foot - 19 + j, half * 2 + 1, 1) { i, _ in i > half * 2 - 3 ? p.wallDark : p.wall }
        }
        a.box(x0, foot - 22, 1, 3) { _, _ in p.gold }
        a.crescent(x0, foot - 25, 2, p.gold)
        for x in [x0 - 16, x0 + 16] {                        // the minarets
            a.box(x - 1, foot - 21, 3, 21) { i, _ in i == 2 ? p.wallDark : p.wall }
            a.box(x - 2, foot - 16, 5, 1) { _, _ in p.wall }
            a.box(x - 2, foot - 22, 5, 1) { _, _ in p.wall }
            for (j, half) in [0, 1, 1].enumerated() { a.box(x - half, foot - 25 + j, half * 2 + 1, 1) { _, _ in p.wall } }
            a.box(x, foot - 27, 1, 2) { _, _ in p.gold }
        }
        for x in [x0 - 6, x0, x0 + 6] { a.stamp([".l.", "lll", "lll", "lll"], x - 1, foot - 6, ["l": p.window]) }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        return a
    }

    /// A crescent and a star near the corners of a card.
    static func crescents(_ w: Int, _ p: CrescentPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.crescent(8, 4, 4, p.gold)
        a.stamp(["..a..", "a.a.a", ".aba.", "a.a.a", "..a.."], w - 12, 2, ["a": p.gold, "b": 0xffffff])
        a.rise = 4
        return a
    }

    /// One crescent on the corner of a tile.
    static func oneCrescent(_ w: Int, _ p: CrescentPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.crescent(4, 4, 4, p.gold)
        a.rise = 4
        return a
    }
}
