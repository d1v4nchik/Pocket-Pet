// The Easter look: little flags along the top, three painted eggs in the grass at the foot, and small eggs on the cards
// and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let easter = Look(
        accent: pair(0x7d5bd6, 0xc9adff), ink: pair(0x3a2f5c, 0xf8f3ff), softInk: pair(0x78709a, 0xb5abda),
        tile: pair(0xffffff, 0xd7c8ff, 0.66, 0.13), empty: pair(0x5a3ca0, 0xe1d7ff, 0.15, 0.18), tag: pair(0xf8f3ff, 0x362f62),
        onAccent: pair(0xffffff, 0x2a1758),
        sky: { $0 ? [(0x262046, 0), (0x332c5e, 0.56), (0x2f5a55, 1)] : [(0xf3edff, 0), (0xfff7fb, 0.52), (0xe7f8dc, 1)] },
        font: "CherryBombOne-Regular", fontScale: 0.95,
        top: { .bunting($0, .of($1)) }, foot: { .eggs($0, .of($1)) },
        cardTop: { w, _, _, dark in .smallEggs(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .oneEgg(w, .of(dark)) },
        menuTop: 26, menuFoot: 46, paneTop: 36, paneFoot: 66, cardRoom: 4)
}

/// The colors Easter is painted with, by day (light mode) and by night (dark mode).
struct EggPaint {
    /// Pink, blue, yellow, green and violet.
    let shells: [(color: UInt32, light: UInt32, dark: UInt32)] = [
        (0xff9fc0, 0xffd3e1, 0xe87fa6), (0x8fd0f5, 0xd0edff, 0x6cb4de), (0xffd86b, 0xfff0b8, 0xe8b944), (0xa8e08a, 0xd9f5c8, 0x86c468), (0xc0a4f5, 0xe4d6ff, 0xa184dc)]
    let string: UInt32
    let back, front: (color: UInt32, light: UInt32)
    static let day = EggPaint(string: 0xb9a6e4, back: (0xcdeebb, 0xdff6d2), front: (0x96d884, 0xb8e8a8))
    static let night = EggPaint(string: 0xd9ccff, back: (0x4a8e6c, 0x5aa07a), front: (0x5cb070, 0x84d08a))
    static func of(_ dark: Bool) -> EggPaint { dark ? night : day }
}

extension PixelArt {
    /// A string of small flags.
    static func bunting(_ w: Int, _ p: EggPaint) -> PixelArt {
        var a = PixelArt(w, 16)
        for x in 0..<w { a.set(x, sag(x, every: 53, from: 1, by: 5), p.string) }
        for (i, x) in stride(from: 6, to: w - 4, by: 13).enumerated() {
            let c = p.shells[i % 5], y = sag(x, every: 53, from: 1, by: 5) + 1
            for (k, half) in [4, 4, 3, 3, 2, 2, 1, 0].enumerated() {
                for q in -half...half { a.set(x + q, y + k, k < 2 ? c.light : c.color) }
            }
        }
        return a
    }

    /// Two quiet hills, with three painted eggs on the right.
    static func eggs(_ w: Int, _ p: EggPaint) -> PixelArt {
        let h = 32
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        for (x, y, i) in [(38, 12, 4), (11, 12, 2), (25, 15, 0)] {
            let c = p.shells[i], band = p.shells[(i + 2) % 5]
            for (j, half) in [2, 3, 4, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6, 5, 5, 4, 3].enumerated() {
                for k in -half...half {
                    let striped = (7...10).contains(j)
                    a.set(w - x + k, h - y - 9 + j, striped ? ((k + j + 40) % 4 < 2 ? 0xffffff : band.color) : k < 3 - half && j < 12 ? c.light : k > half - 2 ? c.dark : c.color)
                }
            }
        }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        return a
    }

    private mutating func egg(_ x: Int, _ y: Int, _ p: EggPaint, _ i: Int) {
        let c = p.shells[i]
        stamp(["..aa..", ".abba.", ".abaa.", "cccccc", "aaaaaa", "wcwcwc", "aaaaaa", ".aaaa."], x, y,
              ["a": c.color, "b": c.light, "c": p.shells[(i + 2) % 5].color, "w": c.light])
    }

    /// Small eggs near the corners of a card.
    static func smallEggs(_ w: Int, _ p: EggPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.egg(4, 0, p, 0); a.egg(12, 1, p, 2); a.egg(w - 11, 0, p, 4)
        a.rise = 4
        return a
    }

    /// One egg on the corner of a tile.
    static func oneEgg(_ w: Int, _ p: EggPaint) -> PixelArt {
        var a = PixelArt(w, 8)
        a.egg(1, 0, p, 0)
        a.rise = 4
        return a
    }
}
