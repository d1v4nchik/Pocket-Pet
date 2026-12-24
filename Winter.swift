// The winter look: snow and icicles along the top, snowy hills with pines at the foot, icy colors (see Look.swift).

import SwiftUI

extension Look {
    static let winter = Look(
        accent: pair(0x3d8fe0, 0x7db9ff), ink: pair(0x1b2a41, 0xf1f5ff), softInk: pair(0x55677f, 0xa9b6d6),
        tile: pair(0xffffff, 0x96b4f0, 0.62, 0.15), empty: pair(0x285082, 0xb4cdff, 0.17, 0.2), tag: pair(0xe6f1fb, 0x26345c),
        onAccent: pair(0xffffff, 0x1a2440),             // the night blue is pale, so it takes dark letters
        sky: { $0 ? [(0x1a2440, 0), (0x222e50, 0.6), (0x2a3860, 1)] : [(0xdcebf9, 0), (0xeef6fd, 0.55), (0xe3eefa, 1)] },
        font: "MountainsofChristmas-Bold",
        top: { .eave($0, .of($1)) }, foot: { .hills($0, .of($1)) },
        cardTop: { w, r, big, dark in .drape(w, corner: r, pile: big ? 3 : 2, .of(dark), seed: 23) },
        cardFoot: { .bank($0, .of($1)) },
        tileTop: { w, r, kind, dark in .tuft(w, corner: r, .of(dark), seed: 31 + kind * 17) },
        menuTop: 23, menuFoot: 34, paneTop: 40, paneFoot: 52, cardRoom: 4)
}

/// The colors snow is painted with, by day (light mode) and by night (dark mode).
struct SnowPaint {
    let top, rim, snow, shade, dither, edge, hill, ice, iceTip: UInt32
    let pine, pineDark, trunk, pineSnow, pineShade: UInt32
    static let day = SnowPaint(top: 0xffffff, rim: 0xbfd9ef, snow: 0xffffff, shade: 0xdcebf8, dither: 0xf1f8fd, edge: 0xa9c8e6, hill: 0xc9dff2,
                               ice: 0xc4e2f7, iceTip: 0x93bfe4, pine: 0x4d8f80, pineDark: 0x3a7369, trunk: 0x6e5246,
                               pineSnow: 0xffffff, pineShade: 0xd3e5f4)
    static let night = SnowPaint(top: 0xffffff, rim: 0xffffff, snow: 0xe9effc, shade: 0xb9c8ea, dither: 0xd4def5, edge: 0x7f93c6, hill: 0x566a9f,
                                 ice: 0xa8c6ee, iceTip: 0x6f92c9, pine: 0x2f5f66, pineDark: 0x234a54, trunk: 0x1c2338,
                                 pineSnow: 0xdfe8fb, pineShade: 0x9fb1dc)
    static func of(_ dark: Bool) -> SnowPaint { dark ? night : day }
}

extension PixelArt {
    /// Snow hanging over the top edge, with icicles.
    static func eave(_ w: Int, _ p: SnowPaint, seed: Int = 13) -> PixelArt {
        var a = PixelArt(w, 20)
        let low = bumps(w, base: 4, by: 6, seed: seed, every: 10)
        for x in 0..<w {
            for y in 0...low[x] {
                a.set(x, y, y == low[x] ? p.edge : y == low[x] - 1 ? p.shade : y >= low[x] - 3 && (x + y) % 2 == 1 && y > 1 ? p.dither : p.snow)
            }
        }
        var dice = Dice(s: seed + 3), x = 5
        while x < w - 5 {
            let n = 3 + Int(dice.roll() * 6)
            for i in 1...n {
                a.set(x, low[x] + i, i < n ? p.ice : p.iceTip)
                if Double(i) < Double(n) * 0.55 { a.set(x + 1, low[x] + i, p.iceTip) }
            }
            a.set(x, low[x] + 1, p.top)
            x += 5 + Int(dice.roll() * 13)
        }
        return a
    }

    /// Snow lying on something with rounded corners, piled a little higher to one side. The thing's own top edge is `rise` rows down.
    static func drape(_ w: Int, corner r: Int, pile: Double, _ p: SnowPaint, seed: Int) -> PixelArt {
        let rise = Int(pile) + 2
        var a = PixelArt(w, rise + 12), dice = Dice(s: seed)
        let peak = 0.3 + dice.roll() * 0.4
        let uneven = bumps(w, base: 0, by: 1.6, seed: seed + 2, every: 6), low = bumps(w, base: 0, by: 3, seed: seed + 5, every: 5)
        let left = 1 + Int(dice.roll() * 2), right = 1 + Int(dice.roll() * 3)
        let R = Double(r)
        for x in left..<(w - right) {
            let fromEdge = Double(min(x, w - 1 - x))
            let curve = fromEdge < R ? R - (R * R - (R - fromEdge - 0.5) * (R - fromEdge - 0.5)).squareRoot() : 0
            let e = Double(min(x - left, w - right - 1 - x)), f = min(1, e / 5), u = Double(x) / Double(w) - peak
            let surface = rise + round(curve)
            let height = round((1.2 + pile * exp(-u * u * 9)) * f.squareRoot() + Double(uneven[x]) * f * 0.6)
            let y0 = surface - height, y1 = surface + round(Double(1 + low[x]) * min(1, e / 3))
            for y in y0...max(y0, y1) { a.set(x, y, y == y1 ? p.edge : y == y1 - 1 ? p.shade : y == y0 ? p.rim : p.snow) }        // a rim, so white snow shows on the pale day sky
        }
        a.rise = rise
        return a
    }

    /// A little snow on a tile: only on the flat part of its top edge, as far from the left corner as from the right.
    static func tuft(_ w: Int, corner r: Int, _ p: SnowPaint, seed: Int) -> PixelArt {
        let rise = 3, inset = round(Double(r) / 2), last = w - 1 - inset
        var a = PixelArt(w, rise + 5), dice = Dice(s: seed)
        let peak = 0.4 + dice.roll() * 0.2
        let low = bumps(w, base: 0, by: 1.7, seed: seed + 5, every: 5)
        for x in inset...last {
            let e = min(x - inset, last - x), u = (Double(x - inset) + 0.5) / Double(w - 2 * inset) - peak
            let y0 = rise - round((1 + 1.7 * exp(-u * u * 10)) * min(1, Double(e + 1) / 3))
            let y1 = rise + (e == 0 ? 0 : e == 1 ? 1 : 1 + low[x])
            for y in y0...max(y0, y1) { a.set(x, y, y == y1 ? p.edge : y == y1 - 1 && y1 > rise ? p.shade : y == y0 ? p.rim : p.snow) }
        }
        a.rise = rise
        return a
    }

    mutating func pine(_ cx: Int, _ by: Int, height h: Int, _ p: SnowPaint) {
        set(cx, by, p.trunk); set(cx, by - 1, p.trunk); set(cx + 1, by, p.trunk)
        for i in 0..<h {
            let k = h - 1 - i, tier = k % 5                       // k counts rows from the tip; five to a layer of branches
            let half = max(0, Self.round(Double(k) * 0.36 + (Double(tier) - 1.5) * 0.55)), H = Double(half)
            for x in -half...half {
                let X = Double(x)
                var c = X > H * 0.25 || tier == 4 ? p.pineDark : p.pine
                if (tier == 0 && k > 0 && i > 0) || (tier == 1 && i > 1 && X < H * 0.3) || k < 2 { c = X > H * 0.45 ? p.pineShade : p.pineSnow }
                set(cx + x, by - 2 - i, c)
            }
        }
    }

    /// A little snow along the bottom of a card.
    static func bank(_ w: Int, _ p: SnowPaint, seed: Int = 41) -> PixelArt {
        var a = PixelArt(w, 5)
        let low = bumps(w, base: 1, by: 2.6, seed: seed, every: 13)
        for x in 0..<w { for y in (5 - low[x])..<5 { a.set(x, y, y == 5 - low[x] ? p.edge : p.snow) } }
        return a
    }

    /// Two snowy hills with three pines between them, for the foot of the menu.
    static func hills(_ w: Int, _ p: SnowPaint, seed: Int = 19) -> PixelArt {
        let h = 26
        var a = PixelArt(w, h)
        let far = bumps(w, base: 7, by: 6, seed: seed, every: 22), near = bumps(w, base: 2, by: 5, seed: seed + 9, every: 16)
        for x in 0..<w { for y in (h - far[x])..<h { a.set(x, y, y == h - far[x] ? p.shade : p.hill) } }
        for (x, tall) in [(w - 41, 13), (w - 28, 17), (w - 13, 12)] { a.pine(x, h - 5, height: tall, p) }
        for x in 0..<w {
            let t = h - near[x]
            for y in t..<h { a.set(x, y, y == t ? p.top : y < t + 3 || (x + y) % 2 == 0 ? p.snow : p.dither) }
        }
        return a
    }
}
