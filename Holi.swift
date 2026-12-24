// The Holi look: soft heaps of colored powder along the top, on the cards and on the pet you picked, and three piles of
// it at the foot (see Look.swift).

import SwiftUI

extension Look {
    static let holi = Look(
        accent: pair(0xd92c80, 0xff7ab5), ink: pair(0x3a2247, 0xfff2fb), softInk: pair(0x7d6a88, 0xc6aed6),
        tile: pair(0xf4ecf8, 0xebc8ff, 0.92, 0.13), empty: pair(0x6e3282, 0xf0d7ff, 0.15, 0.18), tag: pair(0xfff4fa, 0x3b2354),
        onAccent: pair(0xffffff, 0x3f0c26),
        sky: { $0 ? [(0x241638, 0), (0x321c4a, 0.58), (0x43245a, 1)] : [(0xffffff, 0), (0xfffafc, 0.6), (0xfff6ec, 1)] },
        font: "Modak", fontScale: 1.1,
        top: { .powder($0, .of($1)) }, foot: { .piles($0, .of($1)) },
        cardTop: { w, r, big, dark in .drape(w, corner: r, pile: big ? 3 : 2, PowderPaint.of(dark).pinkSnow, seed: 23) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, r, kind, dark in .drape(w, corner: r, pile: 2, PowderPaint.of(dark).pinkSnow, seed: 31 + kind * 17) },
        menuTop: 24, menuFoot: 42, paneTop: 30, paneFoot: 58, cardRoom: 4)
}

/// The colors Holi is painted with, by day (light mode) and by night (dark mode).
struct PowderPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32, edge: UInt32)
    let pink, yellow, blue: Shades
    let back: (color: UInt32, light: UInt32)
    static let day = PowderPaint(pink: (0xff9cc3, 0xffc4db, 0xf17dab, 0xdc5f94), yellow: (0xffd483, 0xffe9bb, 0xf3b957, 0xdc9b35),
                                 blue: (0x93d5f2, 0xc4eafa, 0x6bbbe0, 0x489fc9), back: (0xfbdcea, 0xffeef5))
    static let night = PowderPaint(pink: (0xf58ab4, 0xffb9d3, 0xd9679a, 0xb64c80), yellow: (0xf5c46e, 0xffe0a4, 0xdba045, 0xb67f2c),
                                   blue: (0x7cc3e6, 0xb0e0f6, 0x559fca, 0x3c80aa), back: (0x8a5a92, 0xa06ea6))
    static func of(_ dark: Bool) -> PowderPaint { dark ? night : day }

    /// Pink powder lies on things the way snow does, so it's drawn by the winter look's brush.
    var pinkSnow: SnowPaint {
        SnowPaint(top: pink.light, rim: pink.light, snow: pink.color, shade: pink.dark, dither: pink.color, edge: pink.edge, hill: pink.dark,
                  ice: pink.light, iceTip: pink.color, pine: 0, pineDark: 0, trunk: 0, pineSnow: 0, pineShade: 0)
    }
}

extension PixelArt {
    /// Powder heaped along the top: pink, then yellow, then blue, blending where they meet.
    static func powder(_ w: Int, _ p: PowderPaint) -> PixelArt {
        var a = PixelArt(w, 12)
        let colors = [p.pink, p.yellow, p.blue], low = bumps(w, base: 4, by: 6, seed: 14, every: 10)
        for x in 0..<w {
            for y in 0...low[x] {
                let place = (Double(x) + Double(y) * 0.8) / 53, part = place - place.rounded(.down), even = (x + y) % 2 == 0
                let c = colors[(Int(place) + (part > 0.95 || (part > 0.86 && !even) ? 1 : 0)) % 3], up = low[x] - y
                a.set(x, y, up == 0 ? c.edge : up == 1 ? c.dark : up <= 3 && !even && y > 1 ? c.light : c.color)
            }
        }
        return a
    }

    /// Two quiet hills with three piles of powder on the right.
    static func piles(_ w: Int, _ p: PowderPaint) -> PixelArt {
        let h = 28, left = w - 159
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        for (x, tall, c) in [(118, 13, p.yellow), (132, 17, p.pink), (147, 12, p.blue)] {
            for j in 0..<tall {
                let half = Double(tall) * 0.78 * pow(1 - Double(j) / Double(tall), 0.8), m = round(half)
                for i in -m...m {
                    let u = Double(i), dark = u > half * 0.6 || (u > half * 0.35 && (x + i + j) % 2 != 0)
                    a.set(left + x + i, h - 7 - j, dark ? c.dark : u < -half * 0.55 ? c.light : c.color)
                }
            }
        }
        a.hill((p.pink.color, p.pink.light), base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        return a
    }
}
