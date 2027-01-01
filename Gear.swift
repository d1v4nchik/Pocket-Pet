// What a pet uses every day, in its own style: its headphones, its laptop, what it snacks on during videos, and its nightcap. Every
// pet still draws the usual ones where they fit it; this restyles them afterwards, so each style fits every pet in every
// pose. Nothing picked is the usual look, and costs nothing.

import Cocoa

struct Gear: Codable, Equatable {
    var phones = Phones.classic
    var snack: Snack? = nil            // nil: the usual, cocoa
    var cap = Nightcap.classic
    var laptop = Laptop.classic
}

extension Gear {
    /// (Gear saved before there were laptops to pick has none.)
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(phones: try c.decodeIfPresent(Phones.self, forKey: .phones) ?? .classic, snack: try c.decodeIfPresent(Snack.self, forKey: .snack),
                  cap: try c.decodeIfPresent(Nightcap.self, forKey: .cap) ?? .classic, laptop: try c.decodeIfPresent(Laptop.self, forKey: .laptop) ?? .classic)
    }
}

enum Phones: String, Codable, CaseIterable {
    case classic, cat, bear, frog, fluffy, sprout, bunny, gold, lilac, sky
    init(from decoder: Decoder) throws { self = Phones(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .classic }
    var band: Col {
        switch self {
        case .classic: return .phones
        case .cat: return .catBand
        case .bear: return .cookieDark
        case .frog: return .leaf
        case .fluffy: return .bowPink
        case .sprout, .bunny, .sky: return .page
        case .gold: return .nightCloth
        case .lilac: return .note
        }
    }
    var pad: Col {
        switch self {
        case .classic: return .phonesPad
        case .cat: return .bowPink
        case .bear: return .bread
        case .frog: return .leafDark
        case .fluffy: return .heart
        case .sprout: return .leaf
        case .bunny: return .bowPink
        case .gold: return .gold
        case .lilac: return .zzz
        case .sky: return .partyBlue
        }
    }
    /// What stands on the band: a pair (each `w` wide, set in from its ends) or one in the middle.
    var topper: (rows: [String], map: [Character: Col], pair: Bool)? {
        switch self {
        case .classic, .fluffy, .gold, .lilac, .sky: return nil
        case .bunny: return (["WW.", "WPW", "WPW", "WPW"], ["W": .page, "P": .bowPink], true)
        case .cat: return (["B..", "BB.", "BPB"], ["B": .catBand, "P": .bowPink], true)
        case .bear: return (["BBB", "BTB"], ["B": .cookieDark, "T": .bread], true)
        case .frog: return (["WWW", "WKW"], ["W": .page, "K": .lens], true)
        case .sprout: return (["LL...LL", "LLL.LLL", ".LLDLL.", "...D..."], ["L": .leaf, "D": .leafDark], false)
        }
    }
}

enum Snack: String, Codable, CaseIterable {
    case popcorn, candy, fries, iceCream, chips, cocoa, donut, cupcake, watermelon, onigiri, cottonCandy
    init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        self = Snack(rawValue: s) ?? (s == "cookies" ? .chips : .popcorn)       // the chips took the cookie's place
    }
    /// Seven wide (the bowl and the bag nine) and eleven tall, where the tub of popcorn stands.
    var picture: (rows: [String], map: [Character: Col])? {
        switch self {
        case .popcorn, .cocoa: return nil                  // the usual tub; the cups are in Cozy.swift
        case .candy:                                       // a bowl heaped with sweets, a little wider than the tub
            return ([".........", "....PP...", "..YYPPGG.", ".RYYVVGGY", ".RRPVVRRY", "BBBBBBBBB", "BWBBBBBBD", "BWBBBBBBD", ".BBBBBBD.", "..BBBDD..", "..DDDDD.."],
                    ["P": .bowPink, "Y": .popYellow, "G": .leaf, "R": .heart, "V": .note, "B": .partyBlue, "W": .page, "D": .snowCloth])
        case .fries:
            return (["...Y...", ".Y.Y.Y.", "YYdYYdY", "YYdYdYY", "RYdYdYR", "RRYYYRR", "RRRRRRR", "RRRYRRR", ".RRRRR.", ".RRRRR.", ".DDDDD."],
                    ["Y": .popYellow, "d": .cheeseDark, "R": .popRed, "D": .berryDark])
        case .iceCream:                                    // a sundae in a glass on a foot: two scoops, chocolate sauce, cream, a cherry and a wafer
            return (["....R..k.", "...WWWkK.", "..WWWWkK.", ".CCCCMMM.", "PCPCPMMMM", "pPPPPMMMm", "GGGGGGGGG", ".gPPMMMe.", "..gPMMe..", "....g....", "..GggGe.."],
                    ["R": .berry, "W": .white, "C": .choc, "P": .bowPink, "p": .petal, "M": .cheeseLight, "m": .cheese, "k": .bread, "K": .crust, "G": .fishLight, "g": .glass, "e": .glassEdge])
        case .chips:                                       // an open bag, crimped along the edges, chips poking out of the top
            return (["..CC.CC..", ".CCcCCcC.", "bBbBbBbBb", "BBBBBBBBB", ".BWBBBBB.", ".BWCCCBB.", ".BCCcCCB.", ".BBCCCBB.", ".BBBBBBB.", "BBBBBBBBB", "bBbBbBbBb"],
                    ["B": .chipBag, "b": .note, "W": .zzz, "C": .popYellow, "c": .cheeseDark])
        case .donut:
            return (["..bPPPb..", ".PPYPPPP.", "bPPPPWPPb", "PPPhhhPBP", "PWPhKhPPP", "PPPPhPPPY", "bPYPPPPPb", "bbPPWPbbb", ".bbbPbbb.", "..ddddd.."],
                    ["P": .bowPink, "W": .page, "Y": .popYellow, "B": .partyBlue, "K": .outline, "b": .cookie, "h": .cookieDark, "d": .cookieDark])
        case .cupcake:
            return (["....R....", "...PPP...", "..PPpPP..", "..PPPPP..", ".PpPPPPP.", ".PPPPpPP.", "PPPPPPPPP", ".BCBCBCB.", ".BCBCBCB.", ".BCBCBCB.", "..CBCBC.."],
                    ["R": .berry, "P": .bowPink, "p": .petal, "B": .partyBlue, "C": .fishLight])
        case .watermelon:
            return (["....R....", "....R....", "...RRR...", "...KRR...", "..RRRRR..", "..RRRKR..", ".RRKRRRR.", ".RRRRRRR.", "RRKRRRKRR", "WWWWWWWWW", "GGGGGGGGG"],
                    ["R": .heart, "K": .outline, "W": .page, "G": .leafDark])
        case .onigiri:                                     // a rice ball in a strip of seaweed
            return (["...WWW...", "..WWWWW..", "..WWWWW..", ".WWWWWWW.", ".WWWWWWW.", "WWWKKKWWW", "WWWKKKWWW", "WWWKKKWWW", ".SSKKKSS."],
                    ["W": .page, "S": .hemShade, "K": .pineClothDark])
        case .cottonCandy:
            return (["...PPP...", ".PPPpPPP.", "PPpPPPPPP", "PPPPPPpPP", ".PPpPPPB.", "PPPPPBBBB", "PPBBBBbBB", ".BBbBBBB.", "...WWW...", "....W....", "....W...."],
                    ["P": .bowPink, "p": .petal, "B": .partyBlue, "b": .fishLight, "W": .page])
        }
    }
    /// Eaten bit by bit out of its tub or bag: a paw takes one and brings it to its mouth.
    var byPaw: Bool { [.popcorn, .candy, .fries, .chips].contains(self) }
    /// The bit it's holding or munching, and its other colour.
    var bit: (Col, Col) {
        switch self {
        case .popcorn: return (.popCream, .popYellow)
        case .cocoa: return (.white, .hemShade)            // a marshmallow
        case .candy: return (.heart, .page)
        case .fries: return (.popYellow, .cheeseDark)
        case .iceCream: return (.bowPink, .cheeseLight)
        case .chips: return (.popYellow, .cheeseDark)
        case .cupcake: return (.bowPink, .fishLight)
        case .donut: return (.bowPink, .cookie)
        case .watermelon: return (.heart, .leafDark)
        case .onigiri: return (.page, .pineClothDark)
        case .cottonCandy: return (.bowPink, .partyBlue)
        }
    }
}

enum Nightcap: String, Codable, CaseIterable {
    case classic, night, cloud, stripes, moon, knit, plaid
    init(from decoder: Decoder) throws { self = Nightcap(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .classic }
    /// Its cloth, cell by cell from its top left corner. All of them have the usual white fur and white pompom.
    func cloth(_ x: Int, _ y: Int) -> Col {
        switch self {
        case .classic: return .cap
        case .night: return (x * 3 + y * 5) % 11 == 0 ? .gold : .nightCloth
        case .cloud:                                       // little white puffs in a blue sky
            let puff = [0, 2, 4, 0][y % 4], at = x % 8
            return puff > 0 && at >= 4 - puff / 2 && at < 4 + puff / 2 ? .page : .partyBlue
        case .stripes: return (x + y) % 4 < 2 ? .partyBlue : .page                       // like old pajamas
        case .moon:                                        // a crescent and small stars
            let sky = ["....M....G", ".G.MM.....", "...MM..G..", "....MM....", "G.......M."], at = Array(sky[y % 5])[x % 10]
            return at == "M" ? .moon : at == "G" ? .gold : .witchDark
        case .knit: return (x + min(y % 4, 4 - y % 4)) % 4 == 0 ? .knitClothDark : .knitCloth
        case .plaid: return x % 4 == 1 && y % 4 == 1 ? .page : x % 4 == 1 || y % 4 == 1 ? .pineClothLight : .pineCloth
        }
    }
}

enum Laptop: String, Codable, CaseIterable {
    case classic, heart, star, leaf, cloud, paw, music, moon, fish, butterfly, bolt, smile
    init(from decoder: Decoder) throws { self = Laptop(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .classic }
    /// Its lid, the lid's edge, its keyboard and its logo.
    var cols: (lid: Col, edge: Col, keys: Col, logo: Col) {
        switch self {
        case .classic: return (.lapLid, .lapEdge, .lapKeys, .lapLogo)
        case .heart: return (.bowPink, .petal, .petal, .page)
        case .star: return (.catBand, .zzz, .zzz, .gold)
        case .leaf: return (.mintDeep, .mint, .mint, .page)
        case .cloud: return (.partyBlue, .fishLight, .fishLight, .page)
        case .paw: return (.bread, .popCream, .popCream, .cookieDark)
        case .music: return (.berry, .berryLight, .berryLight, .page)
        case .moon: return (.nightCloth, .nightClothLight, .nightClothLight, .gold)
        case .fish: return (.snowCloth, .snowClothLight, .snowClothLight, .page)
        case .butterfly: return (.note, .zzz, .zzz, .petal)
        case .bolt: return (.popYellow, .cheeseLight, .cheeseLight, .crustDark)
        case .smile: return (.witchBand, .bread, .bread, .page)
        }
    }
    /// What's in the middle of its lid.
    var logo: [String] {
        switch self {
        case .classic: return ["X"]
        case .heart: return ["XX.XX", "XXXXX", ".XXX.", "..X.."]
        case .star: return ["..X..", "XXXXX", ".XXX.", ".X.X."]
        case .leaf: return ["X...X", "XX.XX", ".XXX.", "..X.."]
        case .cloud: return ["..XX..", ".XXXX.", "XXXXXX"]
        case .paw: return [".X.X.", "X...X", ".XXX.", ".XXX."]
        case .music: return ["..XXXX", "..X..X", ".XX.XX", ".XX.XX"]
        case .moon: return [".XX.", "XX..", "XX..", ".XX."]
        case .fish: return ["X.XXX.", "XXXXXX", "X.XXX."]
        case .butterfly: return ["XX.XX", "XXXXX", ".XXX.", "XX.XX"]
        case .bolt: return ["..XX", ".XX.", "XXXX", ".XX.", "XX.."]
        case .smile: return [".X.X.", ".....", "X...X", ".XXX."]
        }
    }
}

// MARK: - Pictures for the closet

/// A pair of headphones by itself.
func phonesPicture(_ s: Phones) -> Canvas {
    var c = Canvas(32, 28), p = Pose()
    p.phones = true
    drawExtras(&c, p, Anchors(headX: 16, headTop: 14, headW: 9, eyes: [], profile: false, neck: (16, 24)))
    if s != .classic { stylePhones(&c, s, .ginger, topped: true) }
    c.outline()
    return c.trimmed(0)
}

func snackPicture(_ s: Snack, _ cozy: Cozy) -> Canvas {
    if s == .cocoa { return cupPicture(cozy) }
    var c = Canvas(13, 15)
    drawPopcorn(&c, bx: 2, g: 12)
    if let art = s.picture { swapSnack(&c, s, art, (2, 2)) }
    c.outline()
    return c.trimmed(0)
}

func laptopPicture(_ s: Laptop) -> Canvas {
    var c = Canvas(21, 12)
    drawLaptopFront(&c, cx: 10, bottom: 10)
    styleLaptop(&c, s)
    c.outline()
    return c.trimmed(0)
}

// MARK: - Drawing

/// Where the last tub of popcorn went (its left column, its top row counting the heap).
var popcornAt: (x: Int, y: Int)?

/// The usual tub of popcorn.
let popcornTub: (rows: [String], map: [Character: Col]) =
    (["...c...", ".cY.cc.", "cYccYcc", "RRRRRRR", "RcRcRcR", "RcRcRcR", ".cRcRc.", ".cRcRc.", ".cRcRc.", ".cRcRc.", ".cRcRc."],
     ["c": .popCream, "Y": .popYellow, "R": .popRed])

/// Puts a pet's own styles over the usual ones it's drawn with.
func dressGear(_ c: inout Canvas, _ sp: Species, _ p: Pose, _ g: Gear, popcorn: (x: Int, y: Int)?) {
    if g.phones != .classic && p.phones { stylePhones(&c, g.phones, sp, topped: p.outfit.hat == .none && !p.nightcap, curled: p.stance == .curl, above: sp == .shark && (p.stance == .fly || p.stance == .leap)) }
    if g.cap != .classic { styleCap(&c, g.cap) }
    if g.laptop != .classic && p.prop == .laptop { styleLaptop(&c, g.laptop) }
    if let at = popcorn, let art = p.outfit.snackPicture { swapSnack(&c, g.snack ?? .cocoa, art, at) }
}

private func stylePhones(_ c: inout Canvas, _ s: Phones, _ sp: Species, topped: Bool, curled: Bool = false, above: Bool = false) {
    let bandCol = Col.phones.rawValue, padCol = Col.phonesPad.rawValue
    var band: [(x: Int, y: Int)] = [], pads: [(x: Int, y: Int)] = []
    for y in 0..<c.h { for x in 0..<c.w {
        let v = c.px[y * c.w + x]
        if v == bandCol { band.append((x, y)) } else if v == padCol { pads.append((x, y)) }
    } }
    guard let l = pads.map({ $0.x }).min(), let r = pads.map({ $0.x }).max(), let t = pads.map({ $0.y }).min() else { return }
    // a white band would vanish on white fur, and the bear's cream pads on Noodle's yellow
    let pale = s == .sprout && [.goose, .rat, .sheep, .dalmatian, .siamese].contains(sp)
    let look = pale ? Col.mint : s.band, pad = s == .bear && sp == .giraffe ? Col.cookieDark : s.pad
    for p in pads { c.set(p.x, p.y, pad) }
    if sp == .redPanda && !curled && !band.isEmpty {      // over the front of its big ears, from pad to pad
        for x in (l + 2)..<(r - 1) where c.get(x, t) != 0 && !band.contains(where: { $0.x == x && $0.y == t }) { band.append((x, t)) }
    }
    for p in band { c.set(p.x, p.y, look) }
    if above { phonesFromAbove(&c, s, pads); return }
    if s == .fluffy { pompoms(&c, sp, l, r, t) }
    guard topped, let top = band.map({ $0.y }).min() else { return }
    guard var art = s.topper else { return }
    if sp == .sheep && s == .sprout { art.rows = [".LL.", "LLLL", "LLL.", ".D.."] }        // one leaf: two stood apart on its wool
    if sp == .sheep {                                          // on the headband, so in front of its wool, with a line round it
        let w = art.rows[0].count, xs = band.map { $0.x }, from = xs.min()! + 2, to = xs.max()! - 2
        let spots = art.pair ? [(from, art.rows), (to - w + 1, art.rows.map { String($0.reversed()) })] : [((from + to) / 2 - w / 2, art.rows)]
        for (x, rows) in spots {
            let foot = band.filter { $0.x >= x && $0.x < x + w }.map { $0.y }.min() ?? top
            let y = foot - rows.count + (art.pair ? 0 : 1), cells = rows.map { Array($0) }
            func has(_ i: Int, _ j: Int) -> Bool { cells.indices.contains(j) && cells[j].indices.contains(i) && cells[j][i] != "." }
            for j in -1..<cells.count { for i in -1...w where !has(i, j) && (has(i - 1, j) || has(i + 1, j) || has(i, j + 1) || has(i, j - 1)) {
                if ![0, look.rawValue].contains(c.get(x + i, y + j)) { c.set(x + i, y + j, .outline) }
            } }
            c.sprite(x, y, rows, art.map)
        }
        return
    }
    let grand = [.redPanda, .bat].contains(sp) && !curled      // big ears of its own standing up beside the band
    if grand && [.cat, .bear, .bunny].contains(s) { return }
    let wide = r - l > 14                                       // a high arch: what stands on it goes a little down its sides
    let row = band.filter { $0.y <= top + (wide ? 2 : 1) }.map { $0.x }, w = art.rows[0].count
    let (from, to) = (row.min()!, row.max()!), mid = (from + to + 1) / 2, y = top - art.rows.count
    if !art.pair && tuckedEars.contains(sp) { c.sprite(mid - 1, top - 3, ["L.L", "LLL", ".D."], art.map) }       // small, between its ears
    else if !art.pair { c.sprite(mid - w / 2, y + 1, art.rows, art.map) }      // growing out of the band
    else if grand {                                            // the frog's eyes in front of its ears, with green lids to show up on them
        let eye = ["LLLL", "LWWL", "LWKL"], map = art.map.merging(["L": .leaf]) { a, _ in a }
        c.sprite(l + 2, y - 1, eye, map); c.sprite(r - 5, y - 1, eye.map { String($0.reversed()) }, map)
    }
    else if to - from >= 2 * w {
        // a cat's or fox's own ears are tucked in under the band
        if tuckedEars.contains(sp) {
            let keep: Set<UInt8> = [Col.handle.rawValue, Col.umbA.rawValue, Col.umbB.rawValue]        // its umbrella
            for yy in max(0, top - 4)..<top { for x in from...to where !keep.contains(c.get(x, yy)) { c.set(x, yy, .clear) } }
        }
        for (x, rows) in [(from, art.rows), (to - w + 1, art.rows.map { String($0.reversed()) })] {
            let foot = band.filter { $0.x >= x && $0.x < x + w }.map { $0.y }
            let high = foot.min() ?? top
            c.sprite(x, high - rows.count, rows, art.map)
            for xx in x..<(x + w) { for yy in high..<max(high, foot.max() ?? high) where c.get(xx, yy) == 0 { c.set(xx, yy, look) } }    // no gap under it
        }
    } else if ![.bat, .redPanda, .turtle].contains(sp) {       // one ear on a narrow head looks like a pointy hat: a small pair
        for (x, rows) in [(mid - w, art.rows), (mid + 1, art.rows.map { String($0.reversed()) })] {
            c.sprite(x, y, rows, art.map)
            for xx in max(x, from)..<min(x + w, to + 1) { for yy in top..<(top + 3) { if c.get(xx, yy) != 0 { break }; c.set(xx, yy, look) } }       // no gap under it
        }
    } else { c.sprite(mid - w / 2, y, art.rows, art.map) }     // side on, only the near one
}

private let tuckedEars: [Species] = [.ginger, .siamese, .tuxedo, .calico, .fox]

private let fluff: [Character: Col] = ["d": .fluffDark, "h": .fluffLight, "m": .fluff]
private let littlePuff = [".dhd.", "dhhmd", "hhhmm", "dhmmd", ".dmd."]

/// Fluffy earmuffs: a pompom over each pad, big only on the big round heads seen from the front, so its face stays clear.
/// They have a ragged line of their own in a darker pink instead of the hard dark one, which makes them look soft.
private func pompoms(_ c: inout Canvas, _ sp: Species, _ l: Int, _ r: Int, _ t: Int) {
    let big = ["..dd.d.", ".dhhmdd", "dhhhmm.", "dhhmmmd", ".hmmmmd", "ddmmmd.", "..d.dd."]
    let puff = r - l > 14 && sp != .sheep ? big : littlePuff, w = puff.count, y = t - (w == 7 ? 2 : 1), out = sp == .bat ? 1 : 0
    if r - l > 5 {
        c.sprite(l + 3 - w - out, y, puff.map { String($0.reversed()) }, fluff); c.sprite(r - 2 + out, y, puff, fluff)
    } else { c.sprite((l + r) / 2 - 2, y, puff, fluff) }      // side on: only the near one
}

/// Bubbles swimming, seen from above: the band lies across its head, a pad at each end, and what stands on it is seen from
/// the top.
private func phonesFromAbove(_ c: inout Canvas, _ s: Phones, _ pads: [(x: Int, y: Int)]) {
    func middle(_ p: [(x: Int, y: Int)]) -> (x: Double, y: Double) {
        (Double(p.reduce(0) { $0 + $1.x }) / Double(p.count), Double(p.reduce(0) { $0 + $1.y }) / Double(p.count))
    }
    let m = middle(pads)
    let across = pads.map { abs(Double($0.x) - m.x) }.max()! > pads.map { abs(Double($0.y) - m.y) }.max()!        // swimming up or down
    func first(_ p: (x: Int, y: Int)) -> Bool { across ? Double(p.x) < m.x : Double(p.y) < m.y }
    let ends = [pads.filter(first), pads.filter { !first($0) }].filter { !$0.isEmpty }.map(middle)
    guard ends.count == 2 else { return }
    func at(_ k: Double) -> (Int, Int) { (Int((ends[0].x + (ends[1].x - ends[0].x) * k).rounded()), Int((ends[0].y + (ends[1].y - ends[0].y) * k).rounded())) }
    switch s {
    case .classic, .gold, .lilac, .sky: break
    case .fluffy: for k in [0.0, 1.0] { let (x, y) = at(k); c.sprite(x - 2, y - 2, littlePuff, fluff) }
    case .sprout: let (x, y) = at(0.5); c.sprite(x - 1, y - 2, ["LL.", "LLL", ".DD", "LLL", "LL."], ["L": .leaf, "D": .leafDark])
    case .cat, .bear, .frog, .bunny:
        let (out, inner): (Col, Col) = s == .cat ? (.catBand, .bowPink) : s == .bear ? (.cookieDark, .bread) : s == .bunny ? (.page, .bowPink) : (.page, .lens)
        for k in [0.28, 0.72] { let (x, y) = at(k); c.rect(x - 1, y - 1, 3, 2, out); c.set(x, y - (k < 0.5 ? 1 : 0), inner) }
    }
}

private func styleLaptop(_ c: inout Canvas, _ s: Laptop) {
    let look = s.cols, lid = Col.lapLid.rawValue
    var logo: (x: Int, y: Int)?
    for y in 0..<c.h { for x in 0..<c.w where c.get(x, y) == Col.lapLogo.rawValue { logo = (x, y) } }
    if let at = logo {
        c.set(at.x, at.y, .lapLid)
        for (j, row) in s.logo.enumerated() { for (i, ch) in row.enumerated() where ch == "X" {
            let x = at.x - row.count / 2 + i, y = at.y - s.logo.count / 2 + j
            if c.get(x, y) == lid { c.set(x, y, look.logo) }          // (its paws can be in front)
        } }
    }
    for y in 0..<c.h { for x in 0..<c.w {
        switch c.get(x, y) {
        case lid: c.set(x, y, look.lid)
        case Col.lapEdge.rawValue: c.set(x, y, look.edge)
        case Col.lapKeys.rawValue: c.set(x, y, look.keys)
        default: break
        }
    } }
}

private func styleCap(_ c: inout Canvas, _ s: Nightcap) {
    let cap = Col.cap.rawValue, shade = Col.capShade.rawValue
    var cells: [(x: Int, y: Int)] = [], x0 = c.w, y0 = c.h
    for y in 0..<c.h { for x in 0..<c.w where [cap, shade].contains(c.px[y * c.w + x]) { cells.append((x, y)); x0 = min(x0, x); y0 = min(y0, y) } }
    for p in cells { c.set(p.x, p.y, s.cloth(p.x - x0, p.y - y0)) }
}

private func swapSnack(_ c: inout Canvas, _ s: Snack, _ art: (rows: [String], map: [Character: Col]), _ at: (x: Int, y: Int)) {
    let cream = Col.popCream.rawValue, tub: Set<UInt8> = [Col.popRed.rawValue, cream, Col.popYellow.rawValue]
    for y in 0..<11 { for x in 0..<7 where tub.contains(c.get(at.x + x, at.y + y)) { c.set(at.x + x, at.y + y, .clear) } }
    // the bit in its paws or its mouth
    let was = c
    for y in 0..<c.h { for x in 0..<c.w {
        if was.px[y * c.w + x] == cream { c.set(x, y, s.bit.0) }
        else if was.px[y * c.w + x] == Col.popYellow.rawValue, was.get(x - 1, y) == cream || was.get(x + 1, y) == cream || was.get(x, y - 1) == cream || was.get(x, y + 1) == cream { c.set(x, y, s.bit.1) }
    } }
    let foot = at.y + 11 - art.rows.count                      // the low ones stand on the floor too
    for (y, row) in art.rows.enumerated() { for (x, ch) in row.enumerated() {
        if let col = art.map[ch], c.get(at.x + x, foot + y) == 0 { c.set(at.x + x, foot + y, col) }       // a paw in it stays on top
    } }
}

/// Puff's snack, standing in front of its wool under its mouth, with a line of its own all the way round so it doesn't melt
/// into the wool. With its head `down` it's munching the very top: that goes in its mouth, the tub or packet stays whole.
func drawPuffSnack(_ c: inout Canvas, _ o: Outfit, cx: Int, g: Int, down: Bool) {
    let art = o.snackPicture ?? popcornTub
    let rows = art.rows.map { Array($0) }, w = rows[0].count, left = cx - w / 2, top = g + 1 - rows.count
    func has(_ x: Int, _ y: Int) -> Bool { y >= 0 && y < rows.count && x >= 0 && x < w && rows[y][x] != "." }
    for y in (down ? 1 : -1)..<rows.count { for x in -1...w {
        if has(x, y) { c.set(left + x, top + y, art.map[rows[y][x]]!) }
        else if has(x - 1, y) || has(x + 1, y) || has(x, y - 1) || has(x, y + 1) { c.set(left + x, top + y, .outline) }
    } }
}
