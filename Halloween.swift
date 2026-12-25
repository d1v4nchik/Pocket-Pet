// The Halloween look: a dark cloud along the top with a spider web and a bat, a small house under the moon at the foot,
// and pumpkins on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let halloween = Look(
        accent: pair(0xd9620b, 0xff9433), ink: pair(0x35204a, 0xfbeeff), softInk: pair(0x77607f, 0xb99fce),
        tile: pair(0xffffff, 0xc896ff, 0.6, 0.13), empty: pair(0x50286e, 0xd7b4ff, 0.17, 0.18), tag: pair(0xf5ecfa, 0x32194f),
        onAccent: pair(0xffffff, 0x2a1200),
        sky: { $0 ? [(0x190f2b, 0), (0x2c1746, 0.55), (0x4a2154, 1)] : [(0xe9def6, 0), (0xf8e4dd, 0.58), (0xffd3a3, 1)] },
        font: "Creepster-Regular", fontScale: 1.08,
        top: { .webbed($0, .of($1)) }, foot: { .hauntedHouse($0, .of($1)) },
        cardTop: { w, _, _, dark in .pumpkins(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .onePumpkin(w, .of(dark)) },
        menuTop: 26, menuFoot: 60, paneTop: 46, paneFoot: 78, cardRoom: 4)
}

/// The colors Halloween is painted with, by day (light mode) and by night (dark mode).
struct SpookPaint {
    let cloud, web, webLight, bat, house, window, moon, moonDark: UInt32
    let pumpkin: (color: UInt32, light: UInt32, face: UInt32)
    let back, front: (color: UInt32, light: UInt32)
    static let day = SpookPaint(cloud: 0x6a4a86, web: 0xa28db6, webLight: 0xc0aece, bat: 0x6a4a86, house: 0x6b4a80, window: 0xffd884,
                                moon: 0xfff3cf, moonDark: 0xffe6b0, pumpkin: (0xee7d1c, 0xffab4d, 0x5a2408),
                                back: (0xe2bccb, 0xeed0da), front: (0xa884ba, 0xc3a4d0))
    static let night = SpookPaint(cloud: 0x0d0718, web: 0x8f7ab0, webLight: 0x6a5589, bat: 0x8a63b8, house: 0x1c0f30, window: 0xffb13d,
                                  moon: 0xffe9a8, moonDark: 0xf5cf7c, pumpkin: (0xf08020, 0xffab4d, 0xffe27a),
                                  back: (0x3b1c4f, 0x4d2a63), front: (0x1d1030, 0x38205a))
    static func of(_ dark: Bool) -> SpookPaint { dark ? night : day }
}

extension PixelArt {
    /// A dark cloud's edge, a web in the right corner and one bat.
    static func webbed(_ w: Int, _ p: SpookPaint) -> PixelArt {
        var a = PixelArt(w, 21)
        let low = bumps(w, base: 1, by: 3, seed: 7, every: 9), angles = [0.02, 0.42, 0.8, 1.18, 1.55], R = 20.0
        for x in 0..<w { for y in 0...low[x] { a.set(x, y, p.cloud) } }
        for q in stride(from: 6.0, to: R, by: 4.4) {         // the rings, sagging between the threads
            for (from, to) in zip(angles, angles.dropFirst()) {
                for step in 0...25 {
                    let t = Double(step) / 25, m = from + (to - from) * t, r = q * (1 - 0.16 * sin(.pi * t))
                    a.set(w - 1 - round(cos(m) * r), round(sin(m) * r), p.webLight)
                }
            }
        }
        for m in angles {
            for r in stride(from: 0.0, to: R, by: 0.5) { a.set(w - 1 - round(cos(m) * r), round(sin(m) * r), p.web) }
        }
        for x in stride(from: 98, to: w - 40, by: 212) {
            a.stamp(["..a.......a..", ".aa..a.a..aa.", "aaaa.aaa.aaaa", "aaaaaaaaaaaaa", "a.aaaaaaaaa.a", "...a.aaa.a...", "......a......"], x, 9, ["a": p.bat])
        }
        return a
    }

    /// Two quiet hills, with a small house in front of the moon and a pumpkin on the right.
    static func hauntedHouse(_ w: Int, _ p: SpookPaint) -> PixelArt {
        let h = 37, x0 = w - 28
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.disc(x0 + 13, 13, 12) { x, y in
            hypot(Double(x) + 5, Double(y) - 3) < 2.6 || hypot(Double(x) - 4, Double(y) + 6) < 2 ? p.moonDark : p.moon
        }
        a.box(x0, h - 18, 13, 12) { _, _ in p.house }
        for y in 0..<8 { a.box(x0 + 6 - (8 - y), h - 19 - y, 2 * (8 - y) + 1, 1) { _, _ in p.house } }
        a.box(x0 + 10, h - 27, 2, 6) { _, _ in p.house }
        for x in [3, 8] { a.box(x0 + x, h - 15, 2, 3) { _, _ in p.window } }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        a.pumpkin(x0 - 20, h - 13, p)
        return a
    }

    private mutating func pumpkin(_ x: Int, _ y: Int, _ p: SpookPaint) {
        stamp(["....s....", "..oosoo..", ".oOooOoo.", "oOkoookoo", "oOoookooo", "oOkkokkoo", ".oOkkkoo.", "..ooooo.."], x, y,
              ["s": 0x5f8a3a, "o": p.pumpkin.color, "O": p.pumpkin.light, "k": p.pumpkin.face])
    }

    /// A pumpkin and a small bat near the corners of a card.
    static func pumpkins(_ w: Int, _ p: SpookPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.pumpkin(4, 0, p)
        a.stamp(["a..a.a..a", "aa.aaa.aa", "aaaaaaaaa", ".a.aaa.a.", "....a...."], w - 14, 2, ["a": p.bat])
        a.rise = 4
        return a
    }

    /// One pumpkin on the corner of a tile.
    static func onePumpkin(_ w: Int, _ p: SpookPaint) -> PixelArt {
        var a = PixelArt(w, 8)
        a.pumpkin(0, 0, p)
        a.rise = 4
        return a
    }
}
