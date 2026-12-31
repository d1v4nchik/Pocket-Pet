// The Hanukkah look: a string of lights with stars along the top, a table with the menorah, doughnuts and a dreidel at the
// foot, and stars on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let hanukkah = Look(
        accent: pair(0x2557bd, 0xffd46b), ink: pair(0x1a2b57, 0xf4f8ff), softInk: pair(0x5b6d99, 0xa6b9e4),
        tile: pair(0xffffff, 0xafcdff, 0.66, 0.14), empty: pair(0x1e46a0, 0xc3d7ff, 0.16, 0.19), tag: pair(0xeef4ff, 0x1c346e),
        onAccent: pair(0xffffff, 0x3a2905),
        sky: { $0 ? [(0x0a1538, 0), (0x152a63, 0.56), (0x26488c, 1)] : [(0xe6eefc, 0), (0xf5f8ff, 0.55), (0xd5e2f8, 1)] },
        font: "Almendra-Bold", fontScale: 1.02,
        top: { .starString($0, .of($1)) }, foot: { .menorah($0, .of($1)) },
        cardTop: { w, _, _, dark in .stars(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },
        tileTop: { w, _, _, dark in .goldStar(w, .of(dark)) },
        menuTop: 28, menuFoot: 60, paneTop: 46, paneFoot: 80, cardRoom: 4, tileDrop: 0)
}

/// The colors Hanukkah is painted with, by day (light mode) and by night (dark mode).
struct LampPaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    let blue, gold: Shades
    let string, bulb: UInt32
    /// The tablecloth, its folds and its trim.
    let cloth: Shades, trim, wood: UInt32
    /// The candles, white and blue by turns.
    let white, tall: Shades
    static let day = LampPaint(blue: (0x3f73d8, 0x6f9af0, 0xb3c8f2), gold: (0xe6ae3c, 0xffdf8c, 0xa8741a), string: 0x8fa8dc, bulb: 0xefb93e,
                               cloth: (0xe3ecfc, 0xffffff, 0xc4d4f3), trim: 0x5f8ae0, wood: 0xa87652,
                               white: (0xe6ecfa, 0xffffff, 0xc3d0ee), tall: (0x6a97ea, 0x8fb4f7, 0x4a78cf))
    static let night = LampPaint(blue: (0x86acff, 0xa9c3ff, 0x3f63b8), gold: (0xffd46b, 0xfff0b4, 0xa8762a), string: 0x7f9ad8, bulb: 0xffd46b,
                                 cloth: (0x365aa8, 0x4d76c8, 0x2a4688), trim: 0xffd46b, wood: 0x5c3d38,
                                 white: (0xe6ecfa, 0xffffff, 0xc3d0ee), tall: (0xbcd0fb, 0xdfe9ff, 0x93aee6))
    static func of(_ dark: Bool) -> LampPaint { dark ? night : day }
}

extension PixelArt {
    /// A string of small lights, with a gold and a blue star hanging from it (right of the title).
    static func starString(_ w: Int, _ p: LampPaint) -> PixelArt {
        var a = PixelArt(w, 21)
        func string(_ x: Int) -> Int { round(1 + 6 * sin(.pi * Double(x % 53) / 53)) }
        for x in 0..<w {
            let y = string(x)
            a.set(x, y, p.string)
            if (5..<50).contains(x % 53) && x % 6 == 1 {
                a.set(x, y + 1, 0xffe9a0)
                for i in -1...1 { a.set(x + i, y + 2, p.bulb) }
                a.set(x, y + 3, 0xd99a30)
            }
        }
        for x in 100..<max(w - 5, 100) where x % 106 == 0 || x % 106 == 26 {     // in pairs, one pair in the menu
            let gold = x % 106 == 0, mid = gold ? 14 : 15, c = gold ? p.gold : p.blue
            for y in string(x)..<(mid - 5) { a.set(x, y, p.string) }
            for (dx, color) in [(1, c.dark), (0, c.color)] {                      // its shade first, one pixel to the right
                for t in 0...7 {
                    let half = round(Double(t) * 4 / 7)
                    for s in [-1, 1] { a.set(x + s * half + dx, mid - 5 + t, color); a.set(x + s * half + dx, mid + 5 - t, color) }
                }
                for i in -4...4 { a.set(x + i + dx, mid + 2, color); a.set(x + i + dx, mid - 2, color) }
            }
        }
        return a
    }

    /// A table with the menorah on the right, and a dreidel and a plate of doughnuts on the left.
    static func menorah(_ w: Int, _ p: LampPaint, plate: Int = 30) -> PixelArt {
        let h = 39, table = h - 10, left = w - 159, x0 = w - 34
        var a = PixelArt(w, h)
        for x in 0..<w {
            let hem = round(7 + 1.6 * sin(Double(x - left) / 4.2))
            for k in 0..<10 {
                a.set(x, table + k, k < 2 ? p.cloth.light : k > hem ? p.wood : k == hem || k == hem - 2 ? p.trim : (x - left + 1590) % 13 < 3 ? p.cloth.dark : p.cloth.color)
            }
        }
        let g = p.gold, top = table - 16                      // `top`: where the eight arms end
        for (half, y) in [(8, 0), (6, 1), (3, 2)] { a.box(x0 - half, table - y, half * 2 + 1, 1) { i, _ in y == 0 ? g.dark : i < half ? g.light : g.color } }
        a.box(x0 - 1, top - 3, 3, 17) { i, _ in i == 0 ? g.light : i == 1 ? g.color : g.dark }
        for k in 1...4 {
            for step in 0...180 {
                let angle = Double(step) * .pi / 180, R = Double(k * 6)
                let x = x0 + round(cos(angle) * R), y = top + round(sin(angle) * R * 0.42)
                a.set(x, y, x < x0 ? g.light : g.color); a.set(x, y + 1, g.dark)
            }
        }
        for k in -4...4 {
            let x = x0 + k * 6, y = k == 0 ? top - 4 : top, c = k % 2 == 0 ? p.white : p.tall
            a.box(x - 2, y, 5, 1) { _, _ in g.light }
            a.box(x - 1, y - 5, 3, 5) { i, _ in i == 0 ? c.light : i == 1 ? c.color : c.dark }
            a.stamp(["..o..", ".oyo.", ".oyo."], x - 2, y - 8, ["o": 0xff9a2e, "y": 0xffe27a])
        }
        for (x, y) in [(plate + 3, 7), (plate + 15, 7), (plate + 9, 14)] {
            a.stamp(["...ppppp...", ".ppppppppp.", "ppsprrppspp", "ppppprppppp", "bppbpppbppb", "bbbbbbbbbbb", ".BBBBBBBBB.", "..bbbbbbb.."], left + x, table - y - 1,
                    ["p": 0xfffaf6, "s": 0xffd9cb, "r": 0xe0425e, "b": 0xc9833f, "B": 0xe8ab62])
        }
        a.box(left + plate, table, 29, 1) { _, _ in p.tall.dark }
        a.stamp(["....k....", "....k....", ".bbbbbbb.", ".bBBBBBb.", ".bBwwwBb.", ".bBwBwBb.", ".bBwBwBb.", ".bBBBBBb.", "..bbbbb..", "...bbb...", "....b...."], left + 13, table - 10,
                ["k": g.dark, "b": 0x3f73d8, "B": 0x6f9af0, "w": 0xffffff])
        return a
    }

    /// Small stars near the corners of a card.
    static func stars(_ w: Int, _ p: LampPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        for (x, y, c) in [(4, 0, p.blue.color), (13, 2, p.gold.color), (w - 11, 1, p.blue.color)] {
            a.stamp(["...a...", "aaaaaaa", ".aaaaa.", ".aaaaa.", "aaaaaaa", "...a..."], x, y, ["a": c])
        }
        a.rise = 4
        return a
    }

    /// One gold star on the corner of a tile.
    static func goldStar(_ w: Int, _ p: LampPaint) -> PixelArt {
        var a = PixelArt(w, 11)
        a.stamp([".....o.....", "....oyo....", "oooooyooooo", "oyyyyyyyyyo", ".oyywwwyyo.", "..oywwwyo..", ".oyywwwyyo.", "oyyyyyyyyyo", "oooooyooooo", "....oyo....", ".....o....."],
                0, 0, ["o": p.gold.dark, "y": p.gold.color, "w": p.gold.light])
        a.rise = 5
        return a
    }
}
