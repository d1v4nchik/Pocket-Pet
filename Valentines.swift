// The Valentine's look: a lace edge with three hearts along the top, a heart-shaped tree and a love letter at the
// foot, and little hearts on the cards and on the pet you picked (see Look.swift).

import SwiftUI

extension Look {
    static let valentines = Look(
        accent: pair(0xe0447a, 0xff8fb4), ink: pair(0x54203a, 0xffeef4), softInk: pair(0x94647a, 0xdca4bd),
        tile: pair(0xffffff, 0xffb4d2, 0.68, 0.14), empty: pair(0xaa3264, 0xffc8dc, 0.16, 0.2), tag: pair(0xffeef4, 0x4a1238),
        onAccent: pair(0xffffff, 0x4a0f2c),
        sky: { $0 ? [(0x3d1030, 0), (0x561741, 0.58), (0x742250, 1)] : [(0xffeaf1, 0), (0xfff3f6, 0.55), (0xffdbe7, 1)] },
        font: "Pacifico-Regular", fontScale: 0.87,
        top: { .lace($0, .of($1)) }, foot: { .heartTree($0, .of($1)) },
        cardTop: { w, _, _, dark in .hearts(w, .of(dark)) },
        cardFoot: { w, _ in PixelArt(w, 5) },               // nothing: the hearts are enough
        tileTop: { w, _, _, dark in .oneHeart(w, .of(dark)) },
        menuTop: 26, menuFoot: 62, paneTop: 44, paneFoot: 82, cardRoom: 4, tileDrop: 0)
}

/// The colors Valentine's is painted with, by day (light mode) and by night (dark mode).
struct LovePaint {
    typealias Shades = (color: UInt32, light: UInt32, dark: UInt32)
    /// The lace, and the edge around it.
    let lace, laceShade, laceEdge: UInt32
    let red: Shades = (0xff5f8f, 0xffc2d4, 0xd93a6d), pink: Shades = (0xff8fb4, 0xffdce7, 0xe0648f)
    let crown: Shades = (0xf56b93, 0xff9dba, 0xdd4a78)
    let paper, paperEdge: UInt32
    let back, front: (color: UInt32, light: UInt32)
    static let day = LovePaint(lace: 0xffffff, laceShade: 0xffe3ec, laceEdge: 0xf5a8c1, paper: 0xffffff, paperEdge: 0xf08fb0,
                               back: (0xffd3e1, 0xffe4ed), front: (0xffabc6, 0xffcfde))
    static let night = LovePaint(lace: 0xffdbe7, laceShade: 0xf2aec6, laceEdge: 0xd97fa2, paper: 0xffe9ef, paperEdge: 0xd98aa6,
                                 back: (0x7d2a55, 0x96386a), front: (0xc9527f, 0xef86aa))
    static func of(_ dark: Bool) -> LovePaint { dark ? night : day }
}

extension PixelArt {
    /// A scalloped lace edge, and three hearts hanging from it (right of the title).
    static func lace(_ w: Int, _ p: LovePaint) -> PixelArt {
        var a = PixelArt(w, 20)
        for x in 0..<w {
            let u = Double(x % 12) - 5.5, low = round(2 + max(0, 36 - u * u).squareRoot() * 0.7)
            for y in 0...low { a.set(x, y, y == low ? p.laceEdge : y == low - 1 ? p.laceShade : p.lace) }
            if x % 12 == 5 || x % 12 == 6 { a.set(x, 3, p.laceEdge) }
        }
        for x in 100..<max(w - 5, 100) {                     // in threes, one set in the menu
            guard let k = [102, 20, 44].firstIndex(of: x % 106) else { continue }
            let y0 = k == 1 ? 13 : 10
            for y in 6..<y0 { a.set(x, y, p.laceEdge) }
            a.heart(x - 3, y0, k == 1 ? p.pink : p.red)
        }
        return a
    }

    /// Two quiet hills, with a heart-shaped tree and a love letter on the right.
    static func heartTree(_ w: Int, _ p: LovePaint) -> PixelArt {
        let h = 40, x0 = w - 22, y0 = h - 24
        var a = PixelArt(w, h)
        a.hill(p.back, base: 11, [(50, 34, 5), (150, 30, 3)])
        a.box(x0 - 1, h - 16, 3, 12) { i, _ in i < 2 ? 0xa0635c : 0x80484a }
        func inside(_ x: Int, _ y: Int) -> Bool {            // the heart curve, about ten pixels to each side
            let u = Double(x) / 10, v = Double(-y) / 10, s = u * u + v * v - 1
            return s * s * s - u * u * v * v * v <= 0
        }
        for y in -14...14 {
            for x in -14...14 where inside(x, y) {
                let low = !inside(x + 2, y + 2) || (!inside(x + 3, y + 3) && (x + y) % 2 == 0)
                a.set(x0 + x, y0 + y, low ? p.crown.dark : inside(x - 2, y - 2) ? p.crown.color : p.crown.light)
            }
        }
        a.hill(p.front, base: 5, [(20, 22, 3), (88, 24, 4), (150, 20, 3)])
        a.box(w - 52, h - 15, 15, 10) { i, j in              // the letter: its edge and its flap
            let flap = j == round(5.8 * (1 - Double(abs(i - 7)) / 7))
            return i == 0 || j == 0 || i == 14 || j == 9 || flap ? p.paperEdge : p.paper
        }
        for (j, row) in [".#.#.", "#####", ".###.", "..#.."].enumerated() {
            for (i, c) in row.enumerated() where c == "#" { a.set(w - 47 + i, h - 10 + j, 0xe23b52) }
        }
        return a
    }

    /// Hearts near the corners of a card.
    static func hearts(_ w: Int, _ p: LovePaint) -> PixelArt {
        var a = PixelArt(w, 7)
        a.heart(4, 0, p.red)
        for (x, y) in [(13, 3), (w - 10, 2)] {
            for (j, row) in [".#.#.", "#####", ".###.", "..#.."].enumerated() {
                for (i, c) in row.enumerated() where c == "#" { a.set(x + i, y + j, p.pink.color) }
            }
        }
        a.rise = 3
        return a
    }

    /// One heart on the corner of a tile.
    static func oneHeart(_ w: Int, _ p: LovePaint) -> PixelArt {
        var a = PixelArt(w, 6)
        a.heart(0, 0, p.red)
        a.rise = 3
        return a
    }

    private mutating func heart(_ x: Int, _ y: Int, _ s: LovePaint.Shades) {
        for (j, row) in [".oo.oo.", "olloood", "olooood", ".ooood.", "..ddd..", "...d..."].enumerated() {
            for (i, c) in row.enumerated() where c != "." { set(x + i, y + j, c == "l" ? s.light : c == "d" ? s.dark : s.color) }
        }
    }
}
