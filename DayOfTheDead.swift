// The Day of the Dead look: cut paper banners along the top, a sugar skull between two candles and marigolds at the foot,
// and marigolds on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let dayOfTheDead = Look(
        accent: pair(0xcf2a74, 0xff9a3d), ink: pair(0x43203f, 0xfff3e6), softInk: pair(0x87607a, 0xc9a8d0),
        tile: pair(0xffffff, 0xebc3ff, 0.66, 0.13), empty: pair(0x8c2864, 0xf0d2ff, 0.16, 0.18), tag: pair(0xfff4e8, 0x38195a),
        onAccent: pair(0xffffff, 0x431a04),
        sky: { $0 ? [(0x170f33, 0), (0x331850, 0.56), (0x5e2358, 1)] : [(0xfff4e3, 0), (0xffecdc, 0.55), (0xffd3b4, 1)] },
        font: "Gorditas-Bold", fontScale: 0.86,
        top: { .paperBanners($0, .of($1)) }, foot: { .ofrenda($0, .of($1)) },
        cardTop: { w, _, _, _ in .marigolds(w) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, _ in .oneMarigold(w) },
        menuTop: 24, menuFoot: 48, paneTop: 34, paneFoot: 68, cardRoom: 4)
}

/// The colors the Day of the Dead is painted with, by day (light mode) and by night (dark mode).
struct OfrendaPaint {
    let papers: [UInt32] = [0xff6fa2, 0xffb052, 0x5cc4d0, 0xb484e8]
    let string, bone, boneDark: UInt32
    let candles: [(color: UInt32, dark: UInt32)] = [(0xffe3ee, 0xe8a8c4), (0xfff0d0, 0xe0bf88)]
    let back, front: (color: UInt32, light: UInt32)
    static let day = OfrendaPaint(string: 0xb08a9a, bone: 0xfffdf8, boneDark: 0xe6d3cf, back: (0xfbcdb0, 0xfddcc8), front: (0xf3a587, 0xfac4ac))
    static let night = OfrendaPaint(string: 0xe8d8f0, bone: 0xfff4e8, boneDark: 0xd8bccb, back: (0x5a2350, 0x702e62), front: (0x8a3565, 0xb0507e))
    static func of(_ dark: Bool) -> OfrendaPaint { dark ? night : day }
}

extension PixelArt {
    /// Banners of cut paper on a string.
    static func paperBanners(_ w: Int, _ p: OfrendaPaint) -> PixelArt {
        var a = PixelArt(w, 13)
        for x in 0..<w { a.set(x, 0, p.string) }
        let paper = ["#########################", "#########################", "############.############", "#####.#####...#####.#####", "####...###..#..###...####",
                     "#####.#####...#####.#####", "############.############", "#########################", ".####.####.####.####.####", "..##...##...##...##...##."]
        for (i, x) in stride(from: 2, to: w, by: 26).enumerated() { a.stamp(paper, x, 1, ["#": p.papers[i % 4]]) }
        return a
    }

    /// Two quiet hills, with a sugar skull, two candles and marigolds on the right.
    static func ofrenda(_ w: Int, _ p: OfrendaPaint) -> PixelArt {
        let h = 33
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        for (k, (x, tall)) in [(w - 43, 13), (w - 12, 11)].enumerated() {
            let c = p.candles[k], y = h - 6 - tall
            a.box(x, y, 4, tall) { i, _ in i == 0 ? 0xffffff : i == 3 ? c.dark : c.color }
            a.stamp(["..o...", "..oo..", ".oyyo.", ".oywo.", "..yy..", "..k..."], x - 1, y - 6, ["o": 0xff9a2e, "y": 0xffdc5a, "w": 0xfffbe0, "k": 0x5a3a2a])
        }
        a.stamp(["...wwwwwww...", "..wwwwpwwwww.", ".wwwwpypwwwwd", ".wwwwwpwwwwwd", ".wwbbwwwbbwwd", ".wbkkbwbkkbwd", ".wbkkbwbkkbwd", ".wwbbwkwbbwwd", "..wwwwkwwwwd.",
                 ".prwwwwwwwrp.", "..wwkwkwkwd..", "...wkwkwkw...", "...wwwwwww..."], w - 33, h - 21,
                ["w": p.bone, "d": p.boneDark, "p": 0xff6fa2, "r": 0xff6fa2, "y": 0xffd13d, "b": 0x5cc4d0, "k": 0x3a2038])
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for (i, x) in stride(from: w - 42, to: w - 5, by: 6).enumerated() { a.marigold(x, h - 6, 3, pale: i % 2 == 1) }
        return a
    }
}
