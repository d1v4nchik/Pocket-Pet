// The New Year's look: gold fringe along the top, fireworks over the city and the new year on its roofs, and fairy
// lights around the pet you picked and along the cards (see Look.swift).

import SwiftUI

extension Look {
    static let newYear = Look(
        accent: pair(0x9c680c, 0xffcf5c), ink: pair(0x3a2a4d, 0xfff6e0), softInk: pair(0x75637a, 0xb9b1dd),
        tile: pair(0xffffff, 0xbeafff, 0.68, 0.13), empty: pair(0x78501e, 0xd2c8ff, 0.17, 0.18), tag: pair(0xfff3d9, 0x2a2459),
        onAccent: pair(0xffffff, 0x2a1d05),
        sky: { $0 ? [(0x17153a, 0), (0x241f55, 0.58), (0x3a2d6b, 1)] : [(0xfff8e6, 0), (0xfdf1d8, 0.58), (0xf7e2c6, 1)] },
        font: "Limelight-Regular", fontScale: 0.92,
        top: { .fringe($0, .of($1)) }, foot: { .city($0, .of($1), year: newYearsYear(Date())) },
        cardTop: { w, r, _, dark in .lights(w, corner: r, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },               // nothing: the lights are enough
        tileTop: { w, r, kind, dark in .lightsAround(w, corner: r, .of(dark), first: kind) },
        menuTop: 25, menuFoot: 60, paneTop: 44, paneFoot: 78, cardRoom: 4, tileDrop: 0)

    /// The year that's starting: next year's number on New Year's Eve, this year's on the day itself.
    static func newYearsYear(_ date: Date) -> Int {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: date)
        return (c.year ?? 2027) + ((c.month ?? 1) > 6 ? 1 : 0)
    }
}

/// The colors New Year's is painted with, by day (light mode) and by night (dark mode).
struct PartyPaint {
    let gold, goldLight, goldDark, thread: UInt32
    /// Gold, pink, blue and purple, each with its light tint.
    let party: [(color: UInt32, light: UInt32)]
    let wire, far, near, nearer: UInt32
    let windows: [UInt32]
    static let day = PartyPaint(gold: 0xe6b443, goldLight: 0xfbe3a0, goldDark: 0xc98f2a, thread: 0xb98a35,
                                party: [(0xe9a92a, 0xf0bf55), (0xe0588f, 0xf093b4), (0x3fa0d2, 0x7cc6e6), (0x8c6cdc, 0xb49cec)],
                                wire: 0x7a6248, far: 0xecd3b6, near: 0xc7a69c, nearer: 0xb8948e, windows: [0xfff6d8, 0xffe7a3, 0xfff6d8])
    static let night = PartyPaint(gold: 0xffcf5c, goldLight: 0xfff0b8, goldDark: 0xd99a35, thread: 0xe9c46a,
                                  party: [(0xffd35c, 0xfff3bf), (0xff7aa8, 0xffd0e0), (0x7fd8ff, 0xdcf6ff), (0xb79bff, 0xe8deff)],
                                  wire: 0x8d7bb8, far: 0x34306f, near: 0x141131, nearer: 0x1f1a45, windows: [0xffd874, 0xffb95c, 0xfff1b8])
    static func of(_ dark: Bool) -> PartyPaint { dark ? night : day }
}

extension PixelArt {
    /// A gold foil fringe, with a few stars and baubles on threads (right of the title).
    static func fringe(_ w: Int, _ p: PartyPaint) -> PixelArt {
        var a = PixelArt(w, 24)
        let low = bumps(w, base: 4, by: 4, seed: 17, every: 8)
        for x in 0..<w {
            let strand = (x * 7 + 3) % 5
            for y in 0...low[x] where y < 2 || x % 3 != 2 {
                a.set(x, y, y == 0 || strand == 0 ? p.goldLight : strand < 3 ? p.gold : p.goldDark)
            }
        }
        for (i, x) in stride(from: 82, to: w - 6, by: 21).enumerated() {
            let y0 = low[x], y1 = y0 + [4, 8, 5, 7][i % 4]
            for y in y0..<y1 { a.set(x, y, p.thread) }
            if i % 2 == 0 {
                for (y, row) in ["...#...", "...#...", ".##o##.", "..###..", "..#.#.."].enumerated() {
                    for (k, c) in row.enumerated() where c != "." { a.set(x - 3 + k, y1 + y, c == "o" ? p.goldLight : p.gold) }
                }
            } else {
                let c = p.party[1 + (i / 2) % 3]
                for dy in -2...2 { for dx in -2...2 where dx * dx + dy * dy < 6 { a.set(x + dx, y1 + 2 + dy, dx < 0 && dy < 0 ? c.light : c.color) } }
            }
        }
        return a
    }

    /// Rooftops with lit windows, the year standing on them, and two fireworks.
    static func city(_ w: Int, _ p: PartyPaint, year: Int) -> PixelArt {
        let h = 38
        var a = PixelArt(w, h), dice = Dice(s: 53)
        a.firework(w - 22, 11, 10, p.party[0]); a.firework(w - 48, 15, 7, p.party[1])
        var x = 0
        while x < w {
            let wide = 6 + Int(dice.roll() * 7), tall = 9 + Int(dice.roll() * 7)
            for i in 0..<wide { for y in (h - tall)..<h { a.set(x + i, y, p.far) } }
            x += wide
        }
        x = -2
        var n = 0
        while x < w {
            let wide = 9 + Int(dice.roll() * 7), tall = 5 + Int(dice.roll() * 7)
            for i in 0..<wide { for y in (h - tall)..<h { a.set(x + i, y, n % 2 == 0 ? p.nearer : p.near) } }
            for y in stride(from: h - tall + 2, to: h - 1, by: 3) {
                for i in stride(from: 2, to: wide - 2, by: 3) where dice.roll() > 0.45 {
                    let c = p.windows[Int(dice.roll() * 3)]
                    a.set(x + i, y, c); a.set(x + i, y + 1, c)
                }
            }
            x += wide; n += 1
        }
        let digits = String(year).compactMap(\.wholeNumberValue), left = w - 107, top = h - 24
        for (k, d) in digits.enumerated() {
            for post in [1, 4] { for y in (top + 10)..<(h - 8) { a.set(left + k * 8 + post, y, p.near) } }
            for (y, row) in numerals[d].enumerated() {
                for (i, c) in row.enumerated() where c == "#" {
                    for dy in 0...1 { for dx in 0...1 { a.set(left + k * 8 + i * 2 + dx, top + y * 2 + dy, y < 2 ? p.party[0].light : p.party[0].color) } }
                }
            }
        }
        return a
    }

    private static let numerals = [["###", "#.#", "#.#", "#.#", "###"], [".#.", "##.", ".#.", ".#.", "###"], ["###", "..#", "###", "#..", "###"],
                                   ["###", "..#", "###", "..#", "###"], ["#.#", "#.#", "###", "..#", "..#"], ["###", "#..", "###", "..#", "###"],
                                   ["###", "#..", "###", "#.#", "###"], ["###", "..#", ".#.", ".#.", ".#."], ["###", "#.#", "###", "#.#", "###"],
                                   ["###", "#.#", "###", "..#", "###"]]

    private mutating func firework(_ cx: Int, _ cy: Int, _ size: Int, _ c: (color: UInt32, light: UInt32)) {
        let R = Double(size)
        for k in 0..<12 {
            let angle = Double(k) * .pi / 6
            for i in 2...size {
                let r = Double(i)
                if k % 2 == 1 && r > R * 0.72 { break }
                if r > R * 0.45 && i % 2 == 1 { continue }
                set(cx + Self.round(cos(angle) * r), cy + Self.round(sin(angle) * r), r > R * 0.6 ? c.color : c.light)
            }
        }
        set(cx, cy, c.light)
    }

    /// A light bulb, three pixels wide.
    private mutating func bulb(_ x: Int, _ y: Int, _ c: (color: UInt32, light: UInt32)) {
        for dy in -1...1 { for dx in -1...1 { set(x + dx, y + dy, c.color) } }
        set(x - 1, y - 1, c.light)
    }

    /// Fairy lights along the top edge of a card, down to where its corners start to round.
    static func lights(_ w: Int, corner r: Int, _ p: PartyPaint) -> PixelArt {
        var a = PixelArt(w, 9)
        let count = max(2, round(Double(w - 2 * r) / 15)), step = Double(w - 2 * r) / Double(count)
        func wire(_ x: Int) -> Int { round(1 + 2.4 * sin(.pi * (Double(x - r) / step).truncatingRemainder(dividingBy: 1))) }
        for x in r...(w - r) { a.set(x, wire(x), p.wire) }
        for i in 0..<count {
            let x = r + round((Double(i) + 0.5) * step)
            a.bulb(x, wire(x) + 2, p.party[i % 4])
        }
        a.rise = 2
        return a
    }

    /// Fairy lights all the way around a tile. The picture is one pixel bigger than the tile on every side.
    static func lightsAround(_ w: Int, corner r: Int, _ p: PartyPaint, first: Int) -> PixelArt {
        var a = PixelArt(w + 2, w + 2)
        let mid = Double(w) / 2, R = Double(r)
        for y in 0..<w {
            for x in 0..<w {                    // the wire follows the tile's own outline
                let dx = abs(Double(x) + 0.5 - mid) - (mid - R), dy = abs(Double(y) + 0.5 - mid) - (mid - R)
                let inside = R - (max(dx, 0) * max(dx, 0) + max(dy, 0) * max(dy, 0)).squareRoot() - min(max(dx, dy), 0)
                if inside > -0.45 && inside < 1.3 { a.set(x + 1, y + 1, p.wire) }
            }
        }
        let e = w - 1, far = round(Double(w) * 0.3), near = round(Double(w) * 0.18), half = e / 2
        let spots = [(far, 0), (e - far, 0), (e - 1, near), (e, half), (e - 1, e - near), (e - far, e), (far, e), (1, e - near), (0, half), (1, near)]
        for (i, s) in spots.enumerated() { a.bulb(s.0 + 1, s.1 + 1, p.party[(i + first) % 4]) }
        a.rise = 1
        return a
    }
}
