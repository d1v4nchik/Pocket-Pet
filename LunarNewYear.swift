// The Lunar New Year look: a red beam with lanterns along the top, a festival gate at the foot, and plum blossoms on
// the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let lunarNewYear = Look(
        accent: pair(0xcf2b2b, 0xffc94f), ink: pair(0x4a1519, 0xfff1dc), softInk: pair(0x8f5b55, 0xe2a99b),
        tile: pair(0xffffff, 0xffcd96, 0.66, 0.13), empty: pair(0x96281e, 0xffd7aa, 0.16, 0.2), tag: pair(0xffeedd, 0x5c1019),
        onAccent: pair(0xffffff, 0x4a0c12),
        sky: { $0 ? [(0x4c0b17, 0), (0x6d1220, 0.58), (0x84202a, 1)] : [(0xfff3e2, 0), (0xffeada, 0.58), (0xffd9c4, 1)] },
        font: "BerkshireSwash-Regular",
        top: { .lanterns($0, .of($1)) }, foot: { .gate($0, .of($1)) },
        cardTop: { w, _, _, dark in .blossoms(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },               // nothing: the blossoms are enough
        tileTop: { w, _, _, dark in .blossom(w, .of(dark)) },
        menuTop: 28, menuFoot: 64, paneTop: 48, paneFoot: 86, cardRoom: 4, tileDrop: 0)
}

/// The colors Lunar New Year is painted with, by day (light mode) and by night (dark mode).
struct FestivePaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    let beam, beamDark: UInt32
    let gold: UInt32 = 0xf3c04b
    /// The lanterns on the beam, the smaller ones in the gate, the gate's posts and its roof.
    let lantern, small, post, roof: Shades
    let stone, back, front: (color: UInt32, light: UInt32)
    let petal, petalDark: UInt32
    static let day = FestivePaint(beam: 0xd5403b, beamDark: 0xb22c2c,
                                  lantern: (0xd92f2c, 0xff8068, 0xb01f24), small: (0xe8413a, 0xff8a72, 0xb8282a),
                                  post: (0xdc4a42, 0xf07a6a, 0xb03330), roof: (0x3f8f88, 0x6bb8ac, 0x2b6e6c),
                                  stone: (0xcfc3c2, 0xefe6e2), back: (0xffdcc6, 0xffeadb), front: (0xf7b094, 0xffd0b8),
                                  petal: 0xf58fa5, petalDark: 0xd9566f)
    static let night = FestivePaint(beam: 0xa3252b, beamDark: 0x7d161e,
                                    lantern: (0xee3b34, 0xff8068, 0xc0242a), small: (0xff5a48, 0xff9478, 0xc92f2a),
                                    post: (0xd8413a, 0xf2685a, 0xa32a2a), roof: (0x2d6a68, 0x4b918a, 0x1c4a4c),
                                    stone: (0x8d7f86, 0xb5a6ab), back: (0x7a1a26, 0x93252f), front: (0x4f0d18, 0x7a1a26),
                                    petal: 0xffb3c0, petalDark: 0xe0607c)
    static func of(_ dark: Bool) -> FestivePaint { dark ? night : day }
}

extension PixelArt {
    /// A red beam with a gold edge, and lanterns hanging from it (right of the title).
    static func lanterns(_ w: Int, _ p: FestivePaint) -> PixelArt {
        var a = PixelArt(w, 21)
        for x in 0..<w { for y in 0..<5 { a.set(x, y, y == 4 ? p.gold : y == 3 ? p.beamDark : p.beam) } }
        for x in 0..<w where x % 106 == 2 || x % 106 == 28 {    // in pairs, one pair in the menu
            guard x > 100, x < w - 5 else { continue }
            let y0 = x % 106 == 2 ? 6 : 8                       // short enough to clear the pets beside the title
            for y in 5..<y0 { a.set(x, y, p.gold) }
            a.lantern(["....g....", "...ggg...", "..rlrrr..", ".rlrrdrr.", "rlrrrdrrr", "rlrrrdrrr", "rlrrrdrrr", ".rlrrdrr.", "..rlrrr..",
                       "...ggg...", "....g....", "....g....", "...g.g..."], x - 4, y0, p.lantern, p.gold)
        }
        return a
    }

    /// Two quiet hills, and a festival gate on the right: four posts, a tall roof in the middle and a lower one on
    /// each side, and two lanterns.
    static func gate(_ w: Int, _ p: FestivePaint) -> PixelArt {
        let h = 42, mid = w - 38, foot = h - 4
        var a = PixelArt(w, h)
        // The bumps are placed for the menu's width; a wider strip repeats them to the left.
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        for side in [-1, 1] {
            a.post(mid + side * 25, from: h - 21, to: foot, p)
            a.beam(mid + side * 18, h - 21, half: 8, p)
            a.tiles(mid + side * 19, h - 26, half: 9, rows: 5, tips: [side], p)
        }
        for side in [-1, 1] { a.post(mid + side * 11, from: h - 28, to: foot, p) }
        a.beam(mid, h - 28, half: 13, p)
        a.beam(mid, h - 21, half: 10, p)
        a.box(mid - 5, h - 28, 11, 7) { i, j in i == 0 || j == 0 || i == 10 || j == 6 || (j == 3 && (3...7).contains(i)) ? p.gold : p.post.dark }
        a.tiles(mid, h - 34, half: 15, rows: 6, p)
        a.tiles(mid, h - 38, half: 8, rows: 4, p)
        for side in [-1, 1] {
            a.lantern(["..g..", ".rlr.", "rlrrd", "rlrrd", ".rlr.", "..g..", "..g.."], mid + side * 5 - 2, h - 18, p.small, p.gold)
        }
        for x in [-25, -11, 11, 25] { a.box(mid + x - 2, h - 7, 5, 3) { _, j in j == 0 ? p.stone.light : p.stone.color } }
        return a
    }

    /// Plum blossoms near the corners of a card.
    static func blossoms(_ w: Int, _ p: FestivePaint) -> PixelArt {
        var a = PixelArt(w, 9)
        a.flower(3, 0, p); a.flower(11, 2, p); a.flower(w - 11, 1, p)
        a.rise = 4
        return a
    }

    /// One plum blossom on the corner of a tile.
    static func blossom(_ w: Int, _ p: FestivePaint) -> PixelArt {
        var a = PixelArt(w, 7)
        a.flower(0, 0, p)
        a.rise = 4
        return a
    }

    // MARK: Pieces

    private mutating func flower(_ x: Int, _ y: Int, _ p: FestivePaint) {
        for (j, row) in ["..ppp..", "..ppp..", "ppdpdpp", "pppyppp", ".dpypd.", "ppp.ppp", ".pp.pp."].enumerated() {
            for (i, c) in row.enumerated() where c != "." { set(x + i, y + j, c == "y" ? 0xffd75e : c == "d" ? p.petalDark : p.petal) }
        }
    }

    private mutating func lantern(_ rows: [String], _ x: Int, _ y: Int, _ s: FestivePaint.Shades, _ gold: UInt32) {
        for (j, row) in rows.enumerated() {
            for (i, c) in row.enumerated() where c != "." { set(x + i, y + j, c == "g" ? gold : c == "l" ? s.light : c == "d" ? s.dark : s.color) }
        }
    }

    private mutating func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: (Int, Int) -> UInt32) {
        for j in 0..<h { for i in 0..<w { set(x + i, y + j, color(i, j)) } }
    }

    private mutating func post(_ x: Int, from top: Int, to foot: Int, _ p: FestivePaint) {
        box(x - 1, top, 3, foot - top) { i, _ in i == 0 ? p.post.light : i == 2 ? p.post.dark : p.post.color }
    }

    private mutating func beam(_ mid: Int, _ y: Int, half: Int, _ p: FestivePaint) {
        box(mid - half, y, half * 2 + 1, 2) { _, j in j == 0 ? p.post.light : p.post.dark }
    }

    /// A roof that gets wider toward its eaves, with upturned corners tipped in gold (on the left -1, on the right 1).
    private mutating func tiles(_ mid: Int, _ y: Int, half: Int, rows: Int, tips: [Int] = [-1, 1], _ p: FestivePaint) {
        for j in 0..<rows {
            let r = Self.round(Double(half) * (0.62 + 0.38 * Double(j) / Double(rows - 1)))
            for i in -r...r { set(mid + i, y + j, j == 0 ? p.roof.light : j == rows - 1 || i % 3 == 0 ? p.roof.dark : p.roof.color) }
        }
        for side in tips {
            for (dx, dy) in [(1, 0), (1, -1), (2, -2), (2, -3)] { set(mid + side * (half + dx), y + rows - 1 + dy, p.roof.light) }
            set(mid + side * (half + 3), y + rows - 5, p.gold)
        }
    }

    /// Ground with a light, slightly dotted edge. Each bump is a place, a width and a height.
    private mutating func hill(_ c: (color: UInt32, light: UInt32), base: Double, _ bumps: [(at: Double, wide: Double, high: Double)]) {
        for x in 0..<w {
            let place = Double(((x - w) % 159 + 159) % 159)
            var rise = base
            for b in bumps {
                for shift in [-159.0, 0, 159] {
                    let away = (place - b.at + shift) / b.wide
                    rise += b.high * exp(-away * away)
                }
            }
            let top = h - Self.round(rise)
            for y in top..<h { set(x, y, y == top || (y == top + 1 && (x + y) % 2 == 0) ? c.light : c.color) }
        }
    }
}
