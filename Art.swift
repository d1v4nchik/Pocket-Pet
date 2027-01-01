// Pixel art basics: palette, canvas (with soft auto-shading), pixel font and speech bubbles.

import Cocoa

// MARK: - Palette

enum Col: UInt8, CaseIterable {
    case clear = 0, outline, white,
         // pet coat (overridden per species)
         body, bodyShade, bodyLight, belly, bellyShade, mark, markShade, mark2, accent,
         nose, eye, eyeHi, inner, blush, mouth, tongue,
         wing, wingDark, beak, beakDark, feet, ring, speculum,
         propLine,               // the usual dark line, for clothes and props (a pet's own line matches its coat: Canvas.finishLines)
         dotCap, dotCapSpot,     // the tortoise's nightcap: blue with yellow dots
         // effects & props
         heart, lapDark, lapLight, screen, popRed, popCream, popYellow,
         star, zzz, sweat, note, ink2,
         umbA, umbB, handle, phones, phonesPad, page, pageRed,
         // outfits
         gold, ruby, hatBlack, hatBand, partyPink, partyBlue, bowPink, bowDark, petal,
         witch, witchBand, cowboy, cowboyDark, lens, lensPink, frame,
         scarf, scarfStripe, collar, bandana, cap,
         // snacks & toys
         fish, fishDark, fishLight, crust, crustDark, bread, cheese, cheeseDark, cheeseLight,
         berry, berryDark, berryLight, leaf, leafDark, seed, sausage, sausageDark, sausageLight,
         cookie, cookieDark, choc, milk, milkShade, milkBlue, ballRed, ballRedDark,
         yarn, yarnDark, yarnLight, bfA, bfB, bfC, bfD, bfE, bfBody,
         bone, boneShade, boneLight, moon, moonShade, pin, pinDark, sun, sunDark,
         hatShine, glass, glassEdge, water, waterLight,
         whisker,                // drawn like the outline, but gets no outline of its own (thin whiskers)
         bamboo, bambooLight, bambooDark,
         bookCover, spin1, spin2, spin3,         // study mode: the book's cover; the thinking spinner (no outline)
         smear, smearFaint,                      // motion blur while spinning: the coat colour, see-through (no outline)
         blanket, blanketDark, blanketLight, hem, hemShade, mug, mugDark,      // movie nights in winter
         plume, plumeShade, plumeStem, plumeLine, quill,   // ginger's feather, with a soft line of its own
         steam,                                  // off the cocoa: no outline
         snowCloth, snowClothDark, snowClothLight, pineCloth, pineClothDark, pineClothLight,       // the other blankets
         roseCloth, roseClothDark, roseClothLight, nightCloth, nightClothDark, nightClothLight, knitCloth, knitClothDark, knitClothLight,
         mugPink, mugPinkDark, mugBlue, mugBlueDark, mugHeart,                                       // ... and cups
         lanRed, lanRib, lanDark, lanWarm, lanGlow, lanGold,        // Lunar New Year lanterns
         balloonRed, balloonYellow, balloonBlue,                    // the tortoise's balloons
         confGold, confPink, confBlue, confGreen,        // New Year's confetti: no outline either
         sparkHot, sparkCool, sparkWire,         // the cupcake's sparkler (drawn after the outline)
         steamSoft,                              // where steam fades: see-through, no outline
         heartSoft,                              // the goose's little drawn heart: soft pink, no outline
         santaDark, santaLight, santaCuff,       // Puff's little Santa hat: its shading and the cuff's shadow
         witchDark, witchLight,                  // ... and its big floppy witch hat
         pomDark, pomPith,                       // the pomegranate's deep red and its pale walls
         grass, grassLight, grassDark, grassLine, // the grass Puff grazes on: a dark green line of its own, no outline
         capTrim, capShade, catBand, fluff, fluffLight, fluffDark, mint, mintDeep,     // a nightcap's trim and stripes; the closet's other headphones, snacks and nightcaps (Gear.swift)
         lapLid, lapEdge, lapKeys, lapGlow, lapLogo,    // a laptop, in its usual look
         chipBag,                                 // the bag of chips: purple for the bat too, whose witch hat is dark
         // places for the colours of whatever it comes down with (FloatDown.swift); the soft ones get no outline
         floatA, floatB, floatC, floatD, floatE, floatF, floatG, floatH, floatI,
         floatJ, floatK, floatL, floatM, floatN, floatO, floatP, floatQ, floatR,
         floatS, floatT, floatU, floatV, floatW, floatX, floatY, floatZ,
         floatSoftA, floatSoftB, floatSoftC, floatSoftD, floatSoftE, floatSoftF, floatSoftG, floatSoftH, floatSoftI,
         floatSoftJ, floatSoftK, floatSoftL, floatSoftM, floatSoftN,
         seam                                    // where a sleeping pet's head lies on its body: its line, softened with its coat
}

private let baseHex: [Col: UInt32] = [
    .outline: 0x2b2738, .propLine: 0x2b2738, .dotCap: 0x4878f0, .dotCapSpot: 0xf0d848, .white: 0xffffff,
    .body: 0xffffff, .bodyShade: 0xe3dfe6, .bodyLight: 0xffffff, .belly: 0xfff8ee, .bellyShade: 0xefe4d6,
    .mark: 0x8a6a5a, .markShade: 0x6e5246, .mark2: 0x4a3f45, .accent: 0xd9a066,
    .nose: 0xf29aa6, .eye: 0x3b2d2f, .eyeHi: 0xffffff, .inner: 0xffb8c4, .blush: 0xffb3b8,
    .mouth: 0x8a3b45, .tongue: 0xff8a9b,
    .wing: 0xeef1f5, .wingDark: 0xa9b3c1, .beak: 0xff9a2e, .beakDark: 0xd36f12, .feet: 0xff9a2e,
    .ring: 0xffffff, .speculum: 0x4f7be0,
    .heart: 0xff5f80, .lapDark: 0x4b5161, .lapLight: 0x9aa3b5, .lapLid: 0x4b5161, .lapEdge: 0x9aa3b5, .lapKeys: 0x9aa3b5, .lapGlow: 0x8fe3ff, .lapLogo: 0x9aa3b5, .screen: 0x8fe3ff,
    .popRed: 0xe5504f, .popCream: 0xfff4d6, .popYellow: 0xffcf4a,
    .star: 0xffe066, .zzz: 0x9fb0ff, .sweat: 0x7cc8ff, .note: 0xa57cff, .ink2: 0x7a6f7e,
    .umbA: 0xff7f9b, .umbB: 0xfff0f5, .handle: 0x7a5236, .phones: 0x4a4458, .phonesPad: 0xff7fb2,
    .page: 0xfffaf2, .pageRed: 0xe5504f,
    .gold: 0xffd23f, .ruby: 0xff4566, .hatBlack: 0x3a3340, .hatBand: 0xe5504f, .partyPink: 0xff8fbf,
    .partyBlue: 0x7ccbff, .bowPink: 0xff9cc6, .bowDark: 0xe0609e, .petal: 0xffd9ea,
    .witch: 0x7b52c7, .chipBag: 0x7b52c7, .witchBand: 0xffaa47, .cowboy: 0xb9824e, .cowboyDark: 0x8a5c35,
    .lens: 0x2c2632, .lensPink: 0xff6aa8, .frame: 0x3b3346, .scarf: 0xe8565a, .scarfStripe: 0xfff4e0,
    .collar: 0xe8565a, .bandana: 0x6a95ef, .cap: 0x6a84e0, .capTrim: 0xffffff, .capShade: 0x9fb0ff, .catBand: 0x6d5a94, .fluff: 0xffb3cf, .fluffLight: 0xffe3ee, .fluffDark: 0xe07ba3, .mint: 0xa8e6cf, .mintDeep: 0x5fbf9f,
    .fish: 0x8fb9d9, .fishDark: 0x5f88b0, .fishLight: 0xd3e8f5, .crust: 0xc98a45, .crustDark: 0x9c6532,
    .bread: 0xf5d7a1, .cheese: 0xffd25e, .cheeseDark: 0xe0a93a, .cheeseLight: 0xffe9a6,
    .berry: 0xf2545b, .berryDark: 0xc23a45, .berryLight: 0xff8a8a, .leaf: 0x6cbf5a, .leafDark: 0x3f9447,
    .seed: 0xffefa8, .sausage: 0xc9634a, .sausageDark: 0x9c4433, .sausageLight: 0xe8917a,
    .cookie: 0xdca162, .cookieDark: 0xb87b42, .choc: 0x5e3b28, .milk: 0xfbfbf7, .milkShade: 0xdcdcd6,
    .milkBlue: 0x6f9be0, .ballRed: 0xff6b6b, .ballRedDark: 0xd64c55,
    .yarn: 0xff9fca, .yarnDark: 0xd9689f, .yarnLight: 0xffcde3,
    .bfA: 0xff9a3d, .bfB: 0x3d5ea8, .bfC: 0xfff3e0, .bfD: 0xff9a3d, .bfE: 0xfff3e0, .bfBody: 0x6a5560,
    .bone: 0xf4ecdc, .boneShade: 0xcfc2a8, .boneLight: 0xffffff, .moon: 0xfff0b0, .moonShade: 0xe2c56a,
    .pin: 0xe5534b, .pinDark: 0xb03a3a, .sun: 0xffd04a, .sunDark: 0xf0a030,
    .hatShine: 0x6c6378, .whisker: 0x2b2738, .glass: 0xeef7ff, .glassEdge: 0x9cc6ea, .water: 0x3d9bf0,
    .waterLight: 0x8fd0ff, .bamboo: 0x9cc95a, .bambooLight: 0xcde68f, .bambooDark: 0x6b9a3c,
    .blanket: 0xcf4048, .blanketDark: 0xa52d3a, .blanketLight: 0xe26a68, .hem: 0xfff4e4, .hemShade: 0xe3cdb8,
    .mug: 0x4f9a6e, .mugDark: 0x37744f, .steam: 0xffffff,
    .plume: 0xffffff, .plumeShade: 0xd6e2f2, .plumeStem: 0x96aacd, .plumeLine: 0x58688e, .quill: 0x96704c,
    .snowCloth: 0x4a7cc0, .snowClothDark: 0x355f9c, .snowClothLight: 0x7aa6e0, .pineCloth: 0x3f8a5a, .pineClothDark: 0x2d6843, .pineClothLight: 0x68ad80,
    .roseCloth: 0xee86a8, .roseClothDark: 0xcf6489, .roseClothLight: 0xf8b3c9, .nightCloth: 0x353c72, .nightClothDark: 0x262b56, .nightClothLight: 0x5a639f,
    .knitCloth: 0xc99a6b, .knitClothDark: 0xa97a4e, .knitClothLight: 0xe0ba90,
    .mugPink: 0xf08aac, .mugPinkDark: 0xcc6488, .mugBlue: 0x5b8fd0, .mugBlueDark: 0x406cab, .mugHeart: 0xb83a3e,
    .lanRed: 0xe5342c, .lanRib: 0xb91f25, .lanDark: 0xa3181f, .lanWarm: 0xff7a3d, .lanGlow: 0xffd06a, .lanGold: 0xf2b632,
    .balloonRed: 0xf0504a, .balloonYellow: 0xffcf3f, .balloonBlue: 0x3f9bea,
    .grass: 0x7cc65e, .grassLight: 0xb4e27c, .grassDark: 0x55a552, .grassLine: 0x35734a,
    .confGold: 0xffd84a, .confPink: 0xff7eb0, .confBlue: 0x6fb9ff, .confGreen: 0x8fe0a0,
    .sparkHot: 0xfff6c8, .sparkCool: 0xff9a3c, .sparkWire: 0x8b8794,
    .steamSoft: 0xfffffe, .heartSoft: 0xf28bb0, .santaDark: 0xb83a3e, .santaLight: 0xf27a6e, .santaCuff: 0xc9cbd8, .witchDark: 0x5c36a0, .witchLight: 0x9e76e8,
    .pomDark: 0x5a0512, .pomPith: 0xf9d3b4,
    .bookCover: 0x3b3a6e, .spin1: 0x6e52d0, .spin2: 0xa48fe8, .spin3: 0xd2c8f4,     // pastel lavender spinner
]

func cgColor(_ h: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((h >> 16) & 0xff) / 255, green: CGFloat((h >> 8) & 0xff) / 255,
            blue: CGFloat(h & 0xff) / 255, alpha: 1)
}

func makePalette(_ overrides: [Col: UInt32] = [:]) -> [CGColor] {
    Col.allCases.map { col in
        switch col {
        case .smear, .smearFaint:
            let coat = cgColor(overrides[.body] ?? baseHex[.body] ?? 0xffffff)
            return coat.copy(alpha: col == .smear ? 0.5 : 0.22) ?? coat
        case .steam, .steamSoft:
            let white = cgColor(baseHex[col] ?? 0xffffff)
            return white.copy(alpha: col == .steam ? 0.85 : 0.4) ?? white
        case .seam:
            let line = overrides[.outline] ?? baseHex[.outline] ?? 0, coat = overrides[.body] ?? baseHex[.body] ?? 0xffffff
            func mix(_ s: UInt32) -> UInt32 { (((line >> s & 255) * 3 + (coat >> s & 255) * 2) / 5) << s }
            return cgColor(mix(16) | mix(8) | mix(0))
        default:
            return cgColor(overrides[col] ?? baseHex[col] ?? 0xff00ff)
        }
    }
}

let basePalette = makePalette()

/// The same colors in shades of gray, for the black-and-white panel.
func grayPalette(_ pal: [CGColor]) -> [CGColor] {
    pal.map { c in
        let k = c.components ?? [0, 0, 0, 1]
        let l = k.count >= 3 ? 0.299 * k[0] + 0.587 * k[1] + 0.114 * k[2] : k[0]
        return CGColor(srgbRed: l, green: l, blue: l, alpha: 1)
    }
}

/// Which colors get a darker bottom edge and a lighter top edge.
let petShading: [UInt8: (UInt8, UInt8)] = [
    Col.body.rawValue: (Col.bodyShade.rawValue, Col.bodyLight.rawValue),
    Col.belly.rawValue: (Col.bellyShade.rawValue, Col.belly.rawValue),
    Col.mark.rawValue: (Col.markShade.rawValue, Col.mark.rawValue),
    Col.wing.rawValue: (Col.wingDark.rawValue, Col.wing.rawValue),
]

// MARK: - Pixel canvas

struct Canvas {
    let w: Int, h: Int
    var px: [UInt8]
    var hold: (x: Int, y: Int)?                  // where a paw holds something that's drawn apart (FloatHeld.swift), before any mirroring

    init(_ w: Int, _ h: Int) {
        self.w = w; self.h = h
        px = .init(repeating: 0, count: w * h)
    }

    @inline(__always) func get(_ x: Int, _ y: Int) -> UInt8 {
        (x < 0 || y < 0 || x >= w || y >= h) ? 0 : px[y * w + x]
    }

    @inline(__always) mutating func set(_ x: Int, _ y: Int, _ c: Col) {
        guard x >= 0, y >= 0, x < w, y < h else { return }
        px[y * w + x] = c.rawValue
    }

    mutating func hline(_ x0: Int, _ x1: Int, _ y: Int, _ c: Col) {
        let lo = max(0, min(x0, x1)), hi = min(w - 1, max(x0, x1))
        guard y >= 0, y < h, lo <= hi else { return }
        for x in lo...hi { px[y * w + x] = c.rawValue }
    }

    mutating func rect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: Col) {
        guard rw > 0, rh > 0 else { return }
        for yy in y..<(y + rh) { hline(x, x + rw - 1, yy, c) }
    }

    mutating func spans(_ ox: Int, _ oy: Int, _ s: [(Int, Int)], _ c: Col) {
        for (r, sp) in s.enumerated() { hline(ox + sp.0, ox + sp.1, oy + r, c) }
    }

    /// Fills rows of spans (relative to ox, starting at row oy); boundary cells get `edge`.
    mutating func region(_ ox: Int, _ oy: Int, _ s: [(Int, Int)], fill: Col, edge: Col) {
        func inside(_ x: Int, _ y: Int) -> Bool {
            let r = y - oy
            guard r >= 0, r < s.count else { return false }
            return x >= ox + s[r].0 && x <= ox + s[r].1
        }
        for (r, sp) in s.enumerated() {
            let y = oy + r
            for x in (ox + sp.0)...(ox + sp.1) {
                let e = !inside(x - 1, y) || !inside(x + 1, y) || !inside(x, y - 1) || !inside(x, y + 1)
                set(x, y, e ? edge : fill)
            }
        }
    }

    mutating func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ c: Col) {
        let y0 = Int((cy - ry).rounded(.up)), y1 = Int((cy + ry).rounded(.down))
        guard y0 <= y1 else { return }
        for y in y0...y1 {
            let dy = (Double(y) - cy) / ry
            let hw = rx * max(0, 1 - dy * dy).squareRoot()
            let a = Int((cx - hw).rounded()), b = Int((cx + hw).rounded())
            if a <= b { hline(a, b, y, c) }
        }
    }

    /// Rounded rectangle with pixel-art corners.
    mutating func blob(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, r: Int, _ c: Col) {
        guard y0 <= y1 else { return }
        for y in y0...y1 {
            let d = min(y - y0, y1 - y)
            var inset = 0
            if d < r {
                let k = Double(r - d)
                inset = r - Int((Double(r * r) - k * k).squareRoot().rounded())
            }
            hline(x0 + inset, x1 - inset, y, c)
        }
    }

    mutating func sprite(_ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col]) {
        for (r, row) in rows.enumerated() {
            for (i, ch) in row.enumerated() {
                if let c = map[ch] { set(x + i, y + r, c) }
            }
        }
    }

    /// Recolors cells of one color inside a rule.
    mutating func paint(_ from: Col, _ to: Col, where rule: (Int, Int) -> Bool) {
        for y in 0..<h {
            for x in 0..<w where px[y * w + x] == from.rawValue && rule(x, y) { px[y * w + x] = to.rawValue }
        }
    }

    /// Paints `to` over any drawn coat cell (body/belly/mark) inside the rule.
    mutating func patch(_ to: Col, where rule: (Int, Int) -> Bool) {
        let coat: Set<UInt8> = [Col.body.rawValue, Col.belly.rawValue, Col.mark.rawValue, Col.mark2.rawValue]
        for y in 0..<h {
            for x in 0..<w where coat.contains(px[y * w + x]) && rule(x, y) { px[y * w + x] = to.rawValue }
        }
    }

    /// A pixel line `t` cells thick, filled as connected runs.
    mutating func thick(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ t: Int, _ c: Col) {
        let dx = x1 - x0, dy = y1 - y0
        if abs(dy) >= abs(dx) {
            let n = abs(dy)
            if n == 0 { rect(x0, y0, t, t, c); return }
            for i in 0...n {
                let y = y0 + (dy > 0 ? i : -i)
                let xa = x0 + Int((Double(dx) * Double(i) / Double(n)).rounded())
                let xb = x0 + Int((Double(dx) * Double(min(i + 1, n)) / Double(n)).rounded())
                hline(min(xa, xb), max(xa, xb) + t - 1, y, c)
            }
        } else {
            let n = abs(dx)
            for i in 0...n {
                let x = x0 + (dx > 0 ? i : -i)
                let ya = y0 + Int((Double(dy) * Double(i) / Double(n)).rounded())
                let yb = y0 + Int((Double(dy) * Double(min(i + 1, n)) / Double(n)).rounded())
                for y in min(ya, yb)...(max(ya, yb) + t - 1) { set(x, y, c) }
            }
        }
    }

    mutating func polyline(_ pts: [(Int, Int)], _ t: Int, _ c: Col) {
        for i in 0..<(pts.count - 1) { thick(pts[i].0, pts[i].1, pts[i + 1].0, pts[i + 1].1, t, c) }
    }

    mutating func mirror(around m: Int) {
        var out = [UInt8](repeating: 0, count: w * h)
        for y in 0..<h {
            for x in 0..<w {
                let v = px[y * w + x]
                let nx = 2 * m - x
                if v != 0, nx >= 0, nx < w { out[y * w + nx] = v }
            }
        }
        px = out
    }

    /// Squeezed sideways around column `m` to `k` of its width (nearest cell, so it stays crisp pixel art);
    /// a negative `k` also flips it: the frames of a pet spinning round on the spot.
    mutating func squashX(around m: Int, _ k: Double) {
        guard abs(k) < 0.999 || k < 0 else { return }
        let f = k < 0 ? min(-0.15, k) : max(0.15, k)             // never thinner than a sliver
        var out = [UInt8](repeating: 0, count: w * h)
        for y in 0..<h {
            for x in 0..<w {
                let sx = m + Int((Double(x - m) / f).rounded())
                if sx >= 0, sx < w { out[y * w + x] = px[y * w + sx] }
            }
        }
        px = out
    }

    /// Upside down, resting on the same bottom row (for a dog rolling over).
    mutating func flipV() {
        guard let b = bounds() else { return }
        var out = [UInt8](repeating: 0, count: w * h)
        for y in b.1...b.3 {
            let ny = b.1 + b.3 - y
            for x in 0..<w { out[ny * w + x] = px[y * w + x] }
        }
        px = out
    }

    /// Soft volume: darker bottom edges, lighter top edges.
    mutating func shade(_ map: [UInt8: (UInt8, UInt8)] = petShading) {
        var out = px
        for y in 0..<h {
            for x in 0..<w {
                let v = px[y * w + x]
                guard v != 0, let (dark, light) = map[v] else { continue }
                if get(x, y + 1) == 0 || (get(x, y + 2) == 0 && get(x, y + 1) == v && get(x - 1, y + 1) != 0 && get(x + 1, y + 1) != 0 && y % 2 == 0 && x % 2 == 0) {
                    out[y * w + x] = dark
                } else if get(x, y - 1) == 0 {
                    out[y * w + x] = light
                }
            }
        }
        px = out
    }

    /// The colours that get an outline round them: all but the thin lines, smears, steam, feathers, pompoms and confetti. (Looked
    /// up for every cell of every drawing, so it's made once.)
    private static let solidCells: [Bool] = {
        let thin: Set<Col> = [.propLine, .fluff, .fluffLight, .fluffDark, .whisker, .spin1, .spin2, .spin3, .smear, .smearFaint, .heartSoft, .steam, .steamSoft,
                              .plume, .plumeShade, .plumeStem, .plumeLine, .quill, .confGold, .confPink, .confBlue,
                              .confGreen, .grass, .grassLight, .grassDark, .grassLine]
        let thinCells = Set(thin.map(\.rawValue)).union(Col.floatSoftA.rawValue...Col.floatSoftN.rawValue)
        return (0...255).map { $0 != 0 && !thinCells.contains(UInt8($0)) }
    }()

    /// Adds a 1-cell outline around everything drawn (whiskers excepted, so they stay one cell thin).
    mutating func outline(_ c: Col = .outline) {
        var out = px
        let table = Canvas.solidCells
        func solid(_ x: Int, _ y: Int) -> Bool { table[Int(get(x, y))] }
        let blur = Col.smear.rawValue, faint = Col.smearFaint.rawValue           // motion blur gives way to the outline
        guard let b = bounds() else { return }               // only next to something drawn
        for y in max(0, b.1 - 1)...min(h - 1, b.3 + 1) {
            for x in max(0, b.0 - 1)...min(w - 1, b.2 + 1) where px[y * w + x] == 0 || px[y * w + x] == blur || px[y * w + x] == faint {
                if solid(x - 1, y) || solid(x + 1, y) || solid(x, y - 1) || solid(x, y + 1) {
                    out[y * w + x] = c.rawValue
                }
            }
        }
        px = out
    }

    /// Clothes and things: every colour that isn't the pet's own, and plain white (a pet's white fur is `body` or `belly`).
    static let propCells: [Bool] = (0...255).map { i in
        i == Int(Col.white.rawValue) || (i > Int(Col.propLine.rawValue) && ![Col.whisker, .smear, .smearFaint, .seam].contains { Int($0.rawValue) == i })
    }

    /// The very last step for a drawing of a pet: lines that touch clothes or a prop go back to the usual dark one, so only
    /// the pet itself has the line that matches its coat.
    mutating func finishLines() {
        let line = Col.outline.rawValue, thin = Col.whisker.rawValue, table = Canvas.propCells
        guard let b = bounds() else { return }
        for y in b.1...b.3 {
            for x in b.0...b.2 {
                let v = px[y * w + x]
                guard v == line || v == thin else { continue }
                if table[Int(get(x - 1, y))] || table[Int(get(x + 1, y))] || table[Int(get(x, y - 1))] || table[Int(get(x, y + 1))] {
                    px[y * w + x] = Col.propLine.rawValue
                }
            }
        }
    }

    /// (minX, minY, maxX, maxY) of drawn cells.
    func bounds() -> (Int, Int, Int, Int)? {
        px.withUnsafeBufferPointer { px in
            var a = w, b = h, c = -1, d = -1
            for y in 0..<h {
                let row = y * w
                guard let first = (0..<w).first(where: { px[row + $0] != 0 }) else { continue }
                var last = w - 1
                while px[row + last] == 0 { last -= 1 }
                a = min(a, first); c = max(c, last); b = min(b, y); d = y
            }
            return c < 0 ? nil : (a, b, c, d)
        }
    }

    /// Straight into a picture's pixels, 2 by 2 for each cell, turned onto a wall (1, 3) or the ceiling (2) like `Pet.draw`.
    /// `at`: where the middle of `column` meets the top of its bottom row. `inks`: each colour's pixel.
    func write(to out: UnsafeMutablePointer<UInt32>, row: Int, width: Int, height: Int, inks: [UInt32], column: Int,
               at: (Int, Int), turned: Int) {
        let (co, si) = [(1, 0), (0, -1), (-1, 0), (0, 1)][turned]
        for y in 0..<height { (out + y * row).initialize(repeating: 0, count: width) }
        for y in 0..<h {
            let dy = 2 * (y - h + 1)
            for x in 0..<w where px[y * w + x] != 0 {
                let dx = 2 * (x - column) - 1, ink = inks[Int(px[y * w + x])]
                let left = at.0 + min(co * dx - si * dy, co * (dx + 2) - si * (dy + 2))
                let top = at.1 + min(si * dx + co * dy, si * (dx + 2) + co * (dy + 2))
                for v in top..<(top + 2) where v >= 0 && v < height {
                    for u in left..<(left + 2) where u >= 0 && u < width { out[v * row + u] = ink }
                }
            }
        }
    }

    /// A number that stands for the whole drawing, made 8 cells at a time.
    var fingerprint: UInt64 {
        px.withUnsafeBytes { cells in
            var sum = UInt64(cells.count), i = 0
            while i + 8 <= cells.count {
                sum = (sum ^ cells.loadUnaligned(fromByteOffset: i, as: UInt64.self)) &* 0x9E37_79B9_7F4A_7C15
                sum ^= sum >> 32
                i += 8
            }
            while i < cells.count { sum = (sum ^ UInt64(cells[i])) &* 0x9E37_79B9_7F4A_7C15; i += 1 }
            return sum
        }
    }

    /// Whether `write`'s cells fall half a cell off the picture's grid, across and down (1) or right on it (0).
    static func offGrid(at: (Int, Int), turned: Int) -> (Int, Int) {
        turned % 2 == 0 ? ((at.0 + 1) & 1, at.1 & 1) : (at.0 & 1, (at.1 + 1) & 1)
    }

    /// The same picture as `write` with one pixel for each cell, moved half a cell right or down where it's off the grid.
    func writeSmall(to out: UnsafeMutablePointer<UInt32>, row: Int, width: Int, height: Int, inks: [UInt32], column: Int,
                    at: (Int, Int), turned: Int) {
        let (co, si) = [(1, 0), (0, -1), (-1, 0), (0, 1)][turned], off = Canvas.offGrid(at: at, turned: turned)
        for y in 0..<height { (out + y * row).initialize(repeating: 0, count: width) }
        for y in 0..<h {
            let dy = 2 * (y - h + 1)
            for x in 0..<w where px[y * w + x] != 0 {
                let dx = 2 * (x - column) - 1
                let u = (at.0 + off.0 + min(co * dx - si * dy, co * (dx + 2) - si * (dy + 2))) >> 1
                let v = (at.1 + off.1 + min(si * dx + co * dy, si * (dx + 2) + co * (dy + 2))) >> 1
                if u >= 0, u < width, v >= 0, v < height { out[v * row + u] = inks[Int(px[y * w + x])] }
            }
        }
    }

    func cropped(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int) -> Canvas {
        var out = Canvas(max(1, x1 - x0 + 1), max(1, y1 - y0 + 1))
        for y in 0..<out.h { for x in 0..<out.w { out.px[y * out.w + x] = get(x0 + x, y0 + y) } }
        return out
    }

    func trimmed(_ pad: Int = 1) -> Canvas {
        guard let b = bounds() else { return self }
        return cropped(b.0 - pad, b.1 - pad, b.2 + pad, b.3 + pad)
    }

    /// Draws into a y-down context.
    func draw(_ ctx: CGContext, _ ox: CGFloat, _ oy: CGFloat, _ s: CGFloat, _ pal: [CGColor] = basePalette) {
        var buckets = [[CGRect]](repeating: [], count: pal.count)
        for y in 0..<h {
            var x = 0
            while x < w {
                let v = px[y * w + x]
                if v == 0 { x += 1; continue }
                var run = 1
                while x + run < w && px[y * w + x + run] == v { run += 1 }
                buckets[Int(v)].append(CGRect(x: ox + CGFloat(x) * s, y: oy + CGFloat(y) * s,
                                              width: CGFloat(run) * s, height: s))
                x += run
            }
        }
        for (i, rects) in buckets.enumerated() where !rects.isEmpty {
            ctx.setFillColor(pal[i])
            ctx.fill(rects)
        }
    }

    func image(_ pal: [CGColor] = basePalette, scale: Int = 1) -> NSImage {
        let W = w * scale, H = h * scale
        guard let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return NSImage() }
        ctx.translateBy(x: 0, y: CGFloat(H))
        ctx.scaleBy(x: 1, y: -1)
        draw(ctx, 0, 0, CGFloat(scale), pal)
        guard let cg = ctx.makeImage() else { return NSImage() }
        return NSImage(cgImage: cg, size: NSSize(width: W, height: H))
    }
}

// MARK: - Pixel font

let glyphs: [Character: [String]] = [
    "A": [".X.", "X.X", "XXX", "X.X", "X.X"], "B": ["XX.", "X.X", "XX.", "X.X", "XX."],
    "C": [".XX", "X..", "X..", "X..", ".XX"], "D": ["XX.", "X.X", "X.X", "X.X", "XX."],
    "E": ["XXX", "X..", "XX.", "X..", "XXX"], "F": ["XXX", "X..", "XX.", "X..", "X.."],
    "G": [".XX", "X..", "X.X", "X.X", ".XX"], "H": ["X.X", "X.X", "XXX", "X.X", "X.X"],
    "I": ["XXX", ".X.", ".X.", ".X.", "XXX"], "J": ["..X", "..X", "..X", "X.X", ".X."],
    "K": ["X.X", "X.X", "XX.", "X.X", "X.X"], "L": ["X..", "X..", "X..", "X..", "XXX"],
    "M": ["X...X", "XX.XX", "X.X.X", "X...X", "X...X"], "N": ["X..X", "XX.X", "X.XX", "X..X", "X..X"],
    "O": [".X.", "X.X", "X.X", "X.X", ".X."], "P": ["XX.", "X.X", "XX.", "X..", "X.."],
    "Q": [".X.", "X.X", "X.X", "XX.", ".XX"], "R": ["XX.", "X.X", "XX.", "X.X", "X.X"],
    "S": [".XX", "X..", ".X.", "..X", "XX."], "T": ["XXX", ".X.", ".X.", ".X.", ".X."],
    "U": ["X.X", "X.X", "X.X", "X.X", "XXX"], "V": ["X.X", "X.X", "X.X", "X.X", ".X."],
    "W": ["X...X", "X...X", "X.X.X", "XX.XX", "X...X"], "X": ["X.X", "X.X", ".X.", "X.X", "X.X"],
    "Y": ["X.X", "X.X", ".X.", ".X.", ".X."], "Z": ["XXX", "..X", ".X.", "X..", "XXX"],
    "0": ["XXX", "X.X", "X.X", "X.X", "XXX"], "1": [".X.", "XX.", ".X.", ".X.", "XXX"],
    "2": ["XX.", "..X", ".X.", "X..", "XXX"], "3": ["XX.", "..X", ".X.", "..X", "XX."],
    "4": ["X.X", "X.X", "XXX", "..X", "..X"], "5": ["XXX", "X..", "XX.", "..X", "XX."],
    "6": [".XX", "X..", "XXX", "X.X", "XXX"], "7": ["XXX", "..X", ".X.", ".X.", ".X."],
    "8": ["XXX", "X.X", "XXX", "X.X", "XXX"], "9": ["XXX", "X.X", "XXX", "..X", "XX."],
    "!": ["X", "X", "X", ".", "X"], "?": ["XX.", "..X", ".X.", "...", ".X."],
    ".": [".", ".", ".", ".", "X"], ",": ["..", "..", "..", ".X", "X."],
    ":": [".", "X", ".", "X", "."], "-": ["...", "...", "XXX", "...", "..."],
    "+": ["...", ".X.", "XXX", ".X.", "..."], "/": ["..X", "..X", ".X.", "X..", "X.."],
    "'": ["X", "X", ".", ".", "."], "~": ["....", ".X.X", "X.X.", "....", "...."],
    "&": [".X..", "X.X.", ".X..", "X.XX", ".XX."], "(": [".X", "X.", "X.", "X.", ".X"], ")": ["X.", ".X", ".X", ".X", "X."],
    " ": ["..", "..", "..", "..", ".."], "♥": [".X.X.", "XXXXX", "XXXXX", ".XXX.", "..X.."],
    "♪": [".XXX", ".X.X", ".X..", "XX..", "XX.."],
    // Cyrillic (the letters that look Latin borrow those shapes)
    "А": [".X.", "X.X", "XXX", "X.X", "X.X"], "Б": ["XXX", "X..", "XX.", "X.X", "XX."], "В": ["XX.", "X.X", "XX.", "X.X", "XX."],
    "Г": ["XXX", "X..", "X..", "X..", "X.."], "Д": [".XX.", ".X.X", ".X.X", "XXXX", "X..X"], "Е": ["XXX", "X..", "XX.", "X..", "XXX"],
    "Ж": ["X.X.X", "X.X.X", ".XXX.", "X.X.X", "X.X.X"], "З": ["XX.", "..X", ".X.", "..X", "XX."],
    "И": ["X..X", "X.XX", "XX.X", "X..X", "X..X"], "Й": [".XX.", "X..X", "X.XX", "XX.X", "X..X"],
    "К": ["X.X", "X.X", "XX.", "X.X", "X.X"], "Л": [".XX", "X.X", "X.X", "X.X", "X.X"],
    "М": ["X...X", "XX.XX", "X.X.X", "X...X", "X...X"], "Н": ["X.X", "X.X", "XXX", "X.X", "X.X"],
    "О": [".X.", "X.X", "X.X", "X.X", ".X."], "П": ["XXX", "X.X", "X.X", "X.X", "X.X"], "Р": ["XX.", "X.X", "XX.", "X..", "X.."],
    "С": [".XX", "X..", "X..", "X..", ".XX"], "Т": ["XXX", ".X.", ".X.", ".X.", ".X."], "У": ["X.X", "X.X", ".XX", "..X", "XX."],
    "Ф": [".XXX.", "X.X.X", "X.X.X", ".XXX.", "..X.."], "Х": ["X.X", "X.X", ".X.", "X.X", "X.X"],
    "Ц": ["X.X.", "X.X.", "X.X.", "XXXX", "...X"], "Ч": ["X.X", "X.X", "XXX", "..X", "..X"],
    "Ш": ["X.X.X", "X.X.X", "X.X.X", "X.X.X", "XXXXX"], "Щ": ["X.X.X.", "X.X.X.", "X.X.X.", "XXXXXX", ".....X"],
    "Ъ": ["XX..", ".X..", ".XX.", ".X.X", ".XX."], "Ы": ["X...X", "X...X", "XX..X", "X.X.X", "XX..X"],
    "Ь": ["X..", "X..", "XX.", "X.X", "XX."], "Э": ["XX.", "..X", ".XX", "..X", "XX."],
    "Ю": ["X.XX.", "X.X.X", "XXX.X", "X.X.X", "X.XX."], "Я": [".XX", "X.X", ".XX", "X.X", "X.X"],
    "Є": [".XX", "X..", "XX.", "X..", ".XX"], "І": ["XXX", ".X.", ".X.", ".X.", "XXX"], "Ї": ["X.X", ".X.", ".X.", ".X.", ".X."],
]

/// Text the pixel font can draw: Latin and Cyrillic as they are (accents dropped), anything else (Greek, Japanese,
/// Arabic...) spelled out in Latin letters, so a song title in any language still shows.
func sanitize(_ s: String) -> String {
    var out = "", run = ""
    func flush() {
        guard !run.isEmpty else { return }
        let latin = run.applyingTransform(.toLatin, reverse: false) ?? run
        out += latin.folding(options: [.diacriticInsensitive], locale: nil).uppercased().filter { glyphs[$0] != nil }
        run = ""
    }
    let alike: [Character: Character] = ["—": "-", "–": "-", "·": "-", "’": "'", "‘": "'", "“": "'", "”": "'", "«": "'", "»": "'", "…": "."]
    for raw in s.uppercased() {
        let ch = alike[raw] ?? raw
        if glyphs[ch] != nil { flush(); out.append(ch); continue }
        if isWide(ch) { flush(); out.append(ch); continue }        // Chinese, Japanese, Korean, Thai, Arabic...: kept as they are
        let plain = String(ch).folding(options: [.diacriticInsensitive], locale: nil)          // É -> E, Ё -> Е
        if plain.count == 1, let c = plain.first, glyphs[c] != nil { flush(); out.append(c) } else { run.append(ch) }
    }
    flush()
    return out
}

/// Scripts the pixel font can't spell out (Chinese, Japanese, Korean, Thai, Arabic, Hebrew, Indic...). They're drawn
/// from the Mac's own fonts on a half-size pixel grid instead of being turned into Latin letters.
func isWide(_ ch: Character) -> Bool {
    guard let v = ch.unicodeScalars.first?.value else { return false }
    return (0x0590...0x1FFF).contains(v) || (0x2E80...0x9FFF).contains(v) || (0xAC00...0xD7AF).contains(v)
        || (0xF900...0xFAFF).contains(v) || (0xFF00...0xFFEF).contains(v)
}

private let wideSize = 16                       // a wide character is 16 x 16 half-pixels: 8 x 8 pixels of the font
private var wideCache: [Character: [[Bool]]] = [:]

/// The character drawn by the system font at 12 px, then cut to hard pixels.
func wideGlyph(_ ch: Character) -> [[Bool]] {
    if let g = wideCache[ch] { return g }
    let n = wideSize
    var data = [UInt8](repeating: 0, count: n * n)
    if let ctx = CGContext(data: &data, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n, space: CGColorSpaceCreateDeviceGray(),
                           bitmapInfo: CGImageAlphaInfo.none.rawValue) {
        ctx.setFillColor(gray: 0, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: n, height: n))
        let font = CTFontCreateUIFontForLanguage(.system, CGFloat(n) - 0.5, nil) ?? CTFontCreateWithName("Helvetica" as CFString, CGFloat(n), nil)
        let str = NSAttributedString(string: String(ch), attributes: [.font: font, .foregroundColor: CGColor(gray: 1, alpha: 1)])
        let line = CTLineCreateWithAttributedString(str)
        let w = CTLineGetTypographicBounds(line, nil, nil, nil)
        ctx.textPosition = CGPoint(x: max(0, (CGFloat(n) - CGFloat(w)) / 2), y: 2)
        CTLineDraw(line, ctx)
    }
    let g = (0..<n).map { r in (0..<n).map { c in data[r * n + c] > 150 } }     // memory starts at the top row
    wideCache[ch] = g
    return g
}

func textWidth(_ s: String) -> Int {
    var w = 0
    for ch in s { w += isWide(ch) && glyphs[ch] == nil ? wideSize / 2 + 1 : (glyphs[ch]?.first?.count ?? 3) + 1 }
    return max(0, w - 1)
}

func drawText(_ s: String, _ ctx: CGContext, _ x: CGFloat, _ y: CGFloat, _ px: CGFloat, _ col: CGColor) {
    ctx.setFillColor(col)
    var cx = x
    for ch in s {
        if glyphs[ch] == nil && isWide(ch) {
            // half-size pixels, a little taller than the pixel letters (centred on them)
            let hp = px / 2
            var rects: [CGRect] = []
            for (r, row) in wideGlyph(ch).enumerated() {        // on a taller line: 8 rows, with the pixel letters in the middle
                for (i, on) in row.enumerated() where on { rects.append(CGRect(x: cx + CGFloat(i) * hp, y: y - 2 * px + CGFloat(r) * hp, width: hp, height: hp)) }
            }
            ctx.fill(rects)
            cx += CGFloat(wideSize / 2 + 1) * px
            continue
        }
        let g = glyphs[ch] ?? glyphs["?"]!
        var rects: [CGRect] = []
        for (r, row) in g.enumerated() {
            for (i, c) in row.enumerated() where c == "X" {
                rects.append(CGRect(x: cx + CGFloat(i) * px, y: y + CGFloat(r) * px, width: px, height: px))
            }
        }
        ctx.fill(rects)
        cx += CGFloat((g.first?.count ?? 3) + 1) * px
    }
}

/// A line's height in pixels: 5 for the pixel letters, 8 when it has Chinese, Japanese, Korean... characters.
func lineRows(_ s: String) -> Int { s.contains { glyphs[$0] == nil && isWide($0) } ? 8 : 5 }

/// Size of a bubble (without its tail) in points.
func bubbleSize(_ lines: [String], px: CGFloat) -> CGSize {
    let tw = lines.map { textWidth($0) }.max() ?? 0
    let rows = lines.reduce(0) { $0 + lineRows($1) }
    return CGSize(width: CGFloat(tw + 8) * px, height: CGFloat(rows + (lines.count - 1) * 2 + 6) * px)
}

/// Draws a bubble at (bx, by) with its tail at tipX, pointing down (or up when `tailUp`).
func drawBubble(_ ctx: CGContext, _ lines: [String], bx: CGFloat, by: CGFloat, tipX: CGFloat, px: CGFloat, tailUp: Bool) {
    let sz = bubbleSize(lines, px: px)
    let bw = sz.width, bh = sz.height
    let snap = { (v: CGFloat) -> CGFloat in (v / px).rounded() * px }
    let tx = clamp(snap(tipX), bx + 3 * px, bx + bw - 4 * px)
    let ink = basePalette[Int(Col.outline.rawValue)], paper = basePalette[Int(Col.white.rawValue)]
    let t0 = tailUp ? by : by + bh - px
    let dir: CGFloat = tailUp ? -1 : 1
    ctx.setFillColor(ink)
    ctx.fill([CGRect(x: bx + px, y: by, width: bw - 2 * px, height: bh),
              CGRect(x: bx, y: by + px, width: bw, height: bh - 2 * px),
              CGRect(x: tx - 2 * px, y: t0, width: 5 * px, height: px),
              CGRect(x: tx - px, y: t0 + dir * px, width: 3 * px, height: px),
              CGRect(x: tx, y: t0 + dir * 2 * px, width: px, height: px)])
    ctx.setFillColor(paper)
    ctx.fill([CGRect(x: bx + px, y: by + px, width: bw - 2 * px, height: bh - 2 * px),
              CGRect(x: tx - px, y: t0, width: 3 * px, height: px),
              CGRect(x: tx, y: t0 + dir * px, width: px, height: px)])
    var row = 3
    for (i, l) in lines.enumerated() {
        let w = CGFloat(textWidth(l)) * px, tall = lineRows(l) > 5
        drawText(l, ctx, snap(bx + (bw - w) / 2), by + CGFloat(row + (tall ? 2 : 0)) * px, px,
                 i == 0 ? ink : basePalette[Int(Col.ink2.rawValue)])
        row += lineRows(l) + 2
    }
}
