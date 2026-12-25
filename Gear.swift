// What a pet uses every day, in its own style: its headphones, its laptop, what it snacks on during videos, and its nightcap. Every
// pet still draws the usual ones where they fit it; this restyles them afterwards, so each style fits every pet in every
// pose. Nothing picked is the usual look, and costs nothing.

import Cocoa

struct Gear: Codable, Equatable {
    var phones = Phones.classic
    var snack: Snack? = nil            // nil: the usual, cocoa under a blanket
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
    case classic, cat, bear, frog, fluffy, sprout
    init(from decoder: Decoder) throws { self = Phones(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .classic }
    var band: Col {
        switch self {
        case .classic: return .phones
        case .cat: return .catBand
        case .bear: return .cookieDark
        case .frog: return .leaf
        case .fluffy: return .bowPink
        case .sprout: return .page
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
        }
    }
    /// What stands on the band: a pair (each `w` wide, set in from its ends) or one in the middle.
    var topper: (rows: [String], map: [Character: Col], pair: Bool)? {
        switch self {
        case .classic, .fluffy: return nil
        case .cat: return (["B..", "BB.", "BPB"], ["B": .catBand, "P": .bowPink], true)
        case .bear: return (["BBB", "BTB"], ["B": .cookieDark, "T": .bread], true)
        case .frog: return (["WWW", "WKW"], ["W": .page, "K": .lens], true)
        case .sprout: return (["LL...LL", "LLL.LLL", ".LLDLL.", "...D..."], ["L": .leaf, "D": .leafDark], false)
        }
    }
}

enum Snack: String, Codable, CaseIterable {
    case popcorn, candy, fries, iceCream, chips, cocoa
    init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        self = Snack(rawValue: s) ?? (s == "cookies" ? .chips : .popcorn)       // the chips took the cookie's place
    }
    /// Seven wide (the bowl and the bag nine) and eleven tall, where the tub of popcorn stands.
    var picture: (rows: [String], map: [Character: Col])? {
        switch self {
        case .popcorn, .cocoa: return nil                  // the usual tub; the mug and blanket are in Cozy.swift
        case .candy:                                       // a bowl heaped with sweets, a little wider than the tub
            return ([".........", "....PP...", "..YYPPGG.", ".RYYVVGGY", ".RRPVVRRY", "BBBBBBBBB", "BWBBBBBBD", "BWBBBBBBD", ".BBBBBBD.", "..BBBDD..", "..DDDDD.."],
                    ["P": .bowPink, "Y": .popYellow, "G": .leaf, "R": .heart, "V": .note, "B": .partyBlue, "W": .page, "D": .snowCloth])
        case .fries:
            return (["...Y...", ".Y.Y.Y.", "YYdYYdY", "YYdYdYY", "RYdYdYR", "RRYYYRR", "RRRRRRR", "RRRYRRR", ".RRRRR.", ".RRRRR.", ".DDDDD."],
                    ["Y": .popYellow, "d": .cheeseDark, "R": .popRed, "D": .berryDark])
        case .iceCream:                                    // a tub with two scoops and a cherry
            return (["...R...", "..MMM..", ".PPMMM.", "PPPPMMM", "PPPPMMM", "BBBBBBB", "WWWWWWW", ".BWBWB.", ".BWBWB.", ".BWBWB.", ".BWBWB."],
                    ["R": .berry, "P": .bowPink, "M": .mint, "B": .partyBlue, "W": .page])
        case .chips:                                       // an open bag, crimped along the edges, chips poking out of the top
            return (["..CC.CC..", ".CCcCCcC.", "bBbBbBbBb", "BBBBBBBBB", ".BWBBBBB.", ".BWCCCBB.", ".BCCcCCB.", ".BBCCCBB.", ".BBBBBBB.", "BBBBBBBBB", "bBbBbBbBb"],
                    ["B": .witch, "b": .note, "W": .zzz, "C": .popYellow, "c": .cheeseDark])
        }
    }
    /// The bit it's holding or munching, and its other colour.
    var bit: (Col, Col) {
        switch self {
        case .popcorn, .cocoa: return (.popCream, .popYellow)
        case .candy: return (.heart, .page)
        case .fries: return (.popYellow, .cheeseDark)
        case .iceCream: return (.bowPink, .mint)
        case .chips: return (.popYellow, .cheeseDark)
        }
    }
}

enum Nightcap: String, Codable, CaseIterable {
    case classic, night, cloud, candy, dots, bee
    init(from decoder: Decoder) throws { self = Nightcap(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .classic }
    /// Its cloth, cell by cell from its top left corner.
    func cloth(_ x: Int, _ y: Int) -> Col {
        switch self {
        case .classic: return .cap
        case .night: return (x * 3 + y * 5) % 11 == 0 ? .gold : .nightCloth
        case .cloud:                                       // little white puffs in a blue sky
            let puff = [0, 2, 4, 0][y % 4], at = x % 8
            return puff > 0 && at >= 4 - puff / 2 && at < 4 + puff / 2 ? .page : .partyBlue
        case .candy: return (x + y) % 4 < 2 ? .bowPink : .bowDark
        case .dots: return (x * 3 + y * 5) % 7 == 0 ? .page : .mintDeep
        case .bee: return (x + 1) % 5 < 2 ? .lens : .gold
        }
    }
    var bobble: Col { self == .cloud ? .page : trim }
    var trim: Col {
        switch self {
        case .classic: return .capTrim
        case .night: return .gold
        case .cloud: return .capShade                      // a white cuff would melt into Puff's wool
        case .candy, .dots, .bee: return .page
        }
    }
}

enum Laptop: String, Codable, CaseIterable {
    case classic, heart, star, leaf, cloud, paw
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

func capPicture(_ s: Nightcap) -> Canvas {
    var c = Canvas(19, 10)
    c.sprite(2, 2, sharkSleepingCap, ["C": .cap, "W": .capTrim])
    if s != .classic { styleCap(&c, s) }
    c.outline()
    return c.trimmed(0)
}

// MARK: - Drawing

/// Where the last tub of popcorn went (its left column, its top row counting the heap).
var popcornAt: (x: Int, y: Int)?

/// Puts a pet's own styles over the usual ones it's drawn with.
func dressGear(_ c: inout Canvas, _ sp: Species, _ p: Pose, _ g: Gear, popcorn: (x: Int, y: Int)?) {
    if g.phones != .classic && p.phones { stylePhones(&c, g.phones, sp, topped: p.outfit.hat == .none && !p.nightcap) }
    if g.cap != .classic { styleCap(&c, g.cap) }
    if g.laptop != .classic && p.prop == .laptop { styleLaptop(&c, g.laptop) }
    if let at = popcorn, let snack = g.snack, let art = snack.picture { swapSnack(&c, snack, art, at) }
}

private func stylePhones(_ c: inout Canvas, _ s: Phones, _ sp: Species, topped: Bool) {
    let band = Col.phones.rawValue, pad = Col.phonesPad.rawValue
    var bandCells: [(x: Int, y: Int)] = [], pads: [(x: Int, y: Int)] = []
    for y in 0..<c.h { for x in 0..<c.w {
        let v = c.px[y * c.w + x]
        if v == band { bandCells.append((x, y)) } else if v == pad { pads.append((x, y)) }
    } }
    for p in bandCells { c.set(p.x, p.y, s.band) }
    for p in pads { c.set(p.x, p.y, s.pad) }
    if s == .fluffy { pompoms(&c, pads) }
    let grand = [.redPanda, .bat, .giraffe].contains(sp)       // big ears or horns of its own standing up beside the band
    if grand && (s == .cat || s == .bear) { return }
    guard topped, let top = bandCells.map({ $0.y }).min() else { return }
    if s == .fluffy { earsUp(&c, sp, bandCells.map { $0.x }, top) }
    guard let t = s.topper else { return }
    let row = bandCells.filter { $0.y <= top + 1 }.map { $0.x }, l = row.min()!, r = row.max()!, w = t.rows[0].count
    let y = top - t.rows.count
    if !t.pair { c.sprite((l + r + 1) / 2 - w / 2, y + 1, t.rows, t.map) }           // growing out of the band
    else if r - l >= 2 * w && !grand {
        // its own ears are tucked in under the band
        let keep: Set<UInt8> = [Col.handle.rawValue, Col.umbA.rawValue, Col.umbB.rawValue]        // its umbrella
        for yy in max(0, top - 4)..<top { for x in l...r where !keep.contains(c.get(x, yy)) { c.set(x, yy, .clear) } }
        c.sprite(l, y, t.rows, t.map); c.sprite(r - w + 1, y, t.rows.map { String($0.reversed()) }, t.map)
    } else { c.sprite((l + r + 1) / 2 - w / 2, y, t.rows, t.map) }     // side on, only the near one
}

/// A cat's or fox's own ears standing up over a thin band, not tucked in under it.
private func earsUp(_ c: inout Canvas, _ sp: Species, _ band: [Int], _ top: Int) {
    guard [.ginger, .siamese, .tuxedo, .calico, .fox].contains(sp), let l = band.min(), let r = band.max(), r - l >= 8 else { return }
    let tips = (l...r).filter { c.get($0, top - 1) != 0 }
    for (x, tip, rows) in [(l + 1, tips.first, ["E..", "EE.", "EIE"]), (r - 3, tips.last, ["..E", ".EE", "EIE"])] {
        guard let tip, let fur = Col(rawValue: c.get(tip, top - 1)) else { continue }
        c.set(tip, top - 1, .clear); c.sprite(x, top - 3, rows, ["E": fur, "I": .inner])
    }
}

/// Fluffy earmuffs: a pompom over each pad, out to the side so its face stays clear, smaller on a small head seen from the
/// front. They have a ragged line of their own in a darker pink instead of the hard dark one, which makes them look soft.
private func pompoms(_ c: inout Canvas, _ pads: [(x: Int, y: Int)]) {
    guard let l = pads.map({ $0.x }).min(), let r = pads.map({ $0.x }).max(), let t = pads.map({ $0.y }).min() else { return }
    let small = (6..<15).contains(r - l)
    let puff = small ? [".dhd.", "dhhmd", "hhhmm", "dhmmd", ".dmd."]
                     : ["..dd.d.", ".dhhmdd", "dhhhmm.", "dhhmmmd", ".hmmmmd", "ddmmmd.", "..d.dd."]
    let map: [Character: Col] = ["d": .fluffDark, "h": .fluffLight, "m": .fluff], w = puff.count, y = t - (small ? 1 : 2)
    if r - l > 5 {
        c.sprite(l + 3 - w, y, puff.map { String($0.reversed()) }, map); c.sprite(r - 2, y, puff, map)
    } else { c.sprite(l - w / 2 + 1, y, puff, map) }          // side on: only the near one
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
    let cap = Col.cap.rawValue, shade = Col.capShade.rawValue, trim = Col.capTrim.rawValue
    var cells: [(x: Int, y: Int)] = [], trims: [Int] = [], x0 = c.w, y0 = c.h
    for y in 0..<c.h { for x in 0..<c.w {
        let v = c.px[y * c.w + x]
        if v == cap || v == shade { cells.append((x, y)); x0 = min(x0, x); y0 = min(y0, y) } else if v == trim { trims.append(y * c.w + x) }
    } }
    for p in cells { c.set(p.x, p.y, s.cloth(p.x - x0, p.y - y0)) }
    // the trim is the biggest piece of it; the bobble is the other one
    var left = Set(trims), pieces: [[Int]] = []
    while let first = left.first {
        var piece = [first], i = 0
        left.remove(first)
        while i < piece.count {
            for n in [piece[i] - 1, piece[i] + 1, piece[i] - c.w, piece[i] + c.w] where left.remove(n) != nil { piece.append(n) }
            i += 1
        }
        pieces.append(piece)
    }
    let most = pieces.map { $0.count }.max() ?? 0
    for piece in pieces { for i in piece { c.px[i] = (piece.count == most ? s.trim : s.bobble).rawValue } }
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
    for (y, row) in art.rows.enumerated() { for (x, ch) in row.enumerated() {
        if let col = art.map[ch], c.get(at.x + x, at.y + y) == 0 { c.set(at.x + x, at.y + y, col) }       // a paw in it stays on top
    } }
}

/// Puff's snack, standing in front of its wool under its mouth, with a line of its own all the way round so it doesn't melt
/// into the wool. With its head `down` it's munching the very top: that goes in its mouth, the tub or packet stays whole.
func drawPuffSnack(_ c: inout Canvas, _ s: Snack, cx: Int, g: Int, down: Bool) {
    let art = s.picture ?? (["...c...", ".cY.cc.", "cYccYcc", "RRRRRRR", "RcRcRcR", "RcRcRcR", ".cRcRc.", ".cRcRc.", ".cRcRc.", ".cRcRc.", ".cRcRc."],
                            ["c": .popCream, "Y": .popYellow, "R": .popRed])
    let rows = art.rows.map { Array($0) }, w = rows[0].count, left = cx - w / 2, top = g - 10
    func has(_ x: Int, _ y: Int) -> Bool { y >= 0 && y < rows.count && x >= 0 && x < w && rows[y][x] != "." }
    for y in (down ? 1 : -1)..<rows.count { for x in -1...w {
        if has(x, y) { c.set(left + x, top + y, art.map[rows[y][x]]!) }
        else if has(x - 1, y) || has(x + 1, y) || has(x, y - 1) || has(x, y + 1) { c.set(left + x, top + y, .outline) }
    } }
}
