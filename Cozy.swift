// Movie night under a blanket: over the pet's shoulders, its snack in front of it. How it's drawn for every pet. Each one
// is its own drawing (its head, outfit and all) with the blanket and the snack put on over it. The cups are here too.
//
// Most of them sit facing you, the blanket hanging open at the front and the snack in both paws. Side on (the parrot, the
// giraffe) it hangs from the back of the neck, follows the spine, and leaves the chest free.

import Cocoa

/// One edge of the cloth: its column at a few rows, straight in between.
private struct Hem {
    let keys: [(y: Int, x: Int)]
    init(_ k: (Int, Int)...) { keys = k.map { (y: $0.0, x: $0.1) } }
    func at(_ y: Int) -> Int? {
        guard let first = keys.first, let last = keys.last, y >= first.y, y <= last.y else { return nil }
        for (a, b) in zip(keys, keys.dropFirst()) where y >= a.y && y <= b.y {
            return a.x + Int((Double(b.x - a.x) * Double(y - a.y) / Double(max(1, b.y - a.y))).rounded(.toNearestOrEven))
        }
        return last.x
    }
}

private extension Canvas {
    /// Puts a piece on top, with the dark line round it (the whole drawing only gets its outer line at the very end).
    mutating func layer(_ top: Canvas) {
        for y in 0..<h {
            for x in 0..<w where top.px[y * w + x] == 0 {
                if top.get(x - 1, y) != 0 || top.get(x + 1, y) != 0 || top.get(x, y - 1) != 0 || top.get(x, y + 1) != 0 { set(x, y, .outline) }
            }
        }
        paste(top) { _, _ in true }
    }

    mutating func paste(_ top: Canvas, where rule: (Int, Int) -> Bool) {
        for y in 0..<h { for x in 0..<w where top.px[y * w + x] != 0 && rule(x, y) { px[y * w + x] = top.px[y * w + x] } }
    }

    /// Takes off the line round the outside, which `outline()` puts back once everything else is drawn.
    mutating func dropOuterLine() {
        let line = Col.outline.rawValue, steam = Col.steam.rawValue, old = self
        func open(_ x: Int, _ y: Int) -> Bool { let v = old.get(x, y); return v == 0 || v == steam }
        for y in 0..<h {
            for x in 0..<w where old.px[y * w + x] == line {
                if open(x - 1, y) || open(x + 1, y) || open(x, y - 1) || open(x, y + 1) { px[y * w + x] = 0 }
            }
        }
    }
}

// MARK: - Its own blanket and cup

/// What a pet picked for its movie nights, in the closet.
struct Cozy: Codable, Equatable {
    var blanket = Blanket.plaid
    var cup = Cup.cinnamon
    var on: Bool? = nil             // under a blanket or not; nil: never picked, so only with cocoa
}

enum Blanket: String, Codable, CaseIterable {
    case plaid, snow, stripes, hearts, night, knit
    // one for each holiday, named like it in Seasons.swift: it's only there while the holiday is on
    case newYear, eid, lunarNewYear, valentines, stPatricks, holi, easter, tanabata, midAutumn, diwali, dayOfTheDead, halloween, hanukkah, christmas

    static let everyday: [Blanket] = [.plaid, .snow, .stripes, .hearts, .night, .knit]
    /// Today's holiday one, if there is a holiday.
    static var festive: [Blanket] { Season.holiday.flatMap { Blanket(rawValue: $0.season.rawValue) }.map { [$0] } ?? [] }

    var cloth: (main: Col, dark: Col, light: Col) {
        switch self {
        case .plaid, .christmas: return (.blanket, .blanketDark, .blanketLight)
        case .snow, .tanabata: return (.snowCloth, .snowClothDark, .snowClothLight)
        case .stripes, .eid: return (.pineCloth, .pineClothDark, .pineClothLight)
        case .hearts: return (.roseCloth, .roseClothDark, .roseClothLight)
        case .night, .newYear: return (.nightCloth, .nightClothDark, .nightClothLight)
        case .knit: return (.knitCloth, .knitClothDark, .knitClothLight)
        case .lunarNewYear: return (.lanRed, .lanDark, .lanWarm)
        case .valentines: return (.petal, .roseClothLight, .page)
        case .stPatricks: return (.leafDark, .pineClothDark, .leaf)
        case .holi, .hanukkah: return (.hem, .hemShade, .page)
        case .easter: return (.mint, .mintDeep, .page)
        case .midAutumn: return (.witchDark, .nightCloth, .witch)
        case .diwali: return (.bowDark, .witchDark, .bowPink)
        case .dayOfTheDead: return (.hatBlack, .outline, .hatShine)
        case .halloween: return (.witchBand, .beakDark, .popYellow)
        }
    }
    /// A little picture repeated over the cloth, every other row of them moved half a step along.
    private func motif(_ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col], every w: Int, _ h: Int) -> Col? {
        let row = y / h, u = (x + row % 2 * (w / 2)) % w, v = y % h
        guard v < rows.count, u < rows[v].count else { return nil }
        return map[Array(rows[v])[u]]
    }
    /// Its pattern, cell by cell.
    func weave(_ x: Int, _ y: Int) -> Col {
        let (main, dark, _) = cloth
        switch self {
        case .plaid:
            let u = x % 6 == 0, v = y % 5 == 0
            return u && v ? .hem : u || v ? dark : main
        case .snow: return y % 3 == 1 && (x + (y / 3 % 2) * 2) % 4 == 1 ? .hem : main
        case .stripes: return y % 5 == 0 ? .hem : y % 5 == 1 ? dark : main
        case .hearts:
            let u = (x + (y / 4 % 2) * 2) % 5, v = y % 4
            return v == 1 && (u == 1 || u == 3) || v == 2 && u == 2 ? .hem : main
        case .night: return y % 3 == 1 && (x + (y / 3 % 3) * 2) % 6 == 1 ? .gold : main
        case .knit: return (x + min(y % 4, 4 - y % 4)) % 4 == 0 ? dark : main
        case .newYear: return y % 2 == 1 && (x * 3 + y * 2) % 5 == 0 ? [.confGold, .confPink, .confBlue][(x + y) % 3] : main          // confetti
        case .eid: return motif(x, y, [".GG", "G..", "G..", ".GG"], ["G": .gold], every: 6, 5) ?? main                                // crescents
        case .lunarNewYear: return motif(x, y, [".G.", "G.G", ".G."], ["G": .lanGold], every: 4, 4) ?? main                           // gold coins
        case .valentines: return motif(x, y, ["R.R", "RRR", ".R."], ["R": .heart], every: 5, 4) ?? main
        case .stPatricks: return motif(x, y, [".L.", "LLL", ".L."], ["L": .bambooLight], every: 5, 4) ?? main                         // clovers
        case .holi: return motif(x, y, ["PP.YY", "PP.YY", ".....", "GG.BB", "GG.BB"], ["P": .confPink, "Y": .confGold, "G": .leaf, "B": .confBlue], every: 6, 6) ?? main
        case .easter: return [main, .yarnLight, main, .cheeseLight][(y + x % 4 / 2) / 2 % 4]                                          // an egg's stripes
        case .tanabata: return motif(x, y, ["P..Y", "P..Y", "P..Y"], ["P": .confPink, "Y": .confGold], every: 6, 5) ?? main            // paper wishes
        case .midAutumn: return motif(x, y, [".MM.", "MMMM", "MMMM", ".MM."], ["M": .moon], every: 8, 6) ?? main                                  // full moons
        case .diwali: return motif(x, y, ["..G..", ".GOG.", "..G.."], ["G": .gold, "O": .lanWarm], every: 6, 4) ?? main
        case .dayOfTheDead: return motif(x, y, [".O.", "OPO", ".O."], ["O": .witchBand, "P": .confPink], every: 5, 4) ?? main          // marigolds
        case .halloween: return motif(x, y, ["K...K", "KKKKK", "..K.."], ["K": .lens], every: 7, 4) ?? main                            // bats
        case .hanukkah: return y % 5 == 0 || y % 5 == 1 ? .snowCloth : y % 5 == 3 ? .waterLight : main
        case .christmas: return [.hem, x % 2 == 0 ? .hem : main, main, x % 4 == 1 ? .pineClothLight : main, x % 4 == 3 ? main : .pineClothLight, main, x % 2 == 0 ? .hem : main][y % 7]
        }
    }
}

/// The drinks: two mugs of cocoa, each with its own topping, and some with a shape of their own.
enum Cup: String, Codable, CaseIterable {
    case cinnamon, marshmallows, boba, coconut, teacup, carton, lemonade
    init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        self = Cup(rawValue: s) ?? (s == "pink" ? .marshmallows : .cinnamon)              // the plain mugs there were before
    }

    /// Drunk through a straw, which stands in the middle and is the highest thing on it. The others are drunk from the rim.
    var straw: Bool { [.boba, .coconut, .carton, .lemonade].contains(self) }
    /// Which row of its picture goes to the mouth: the tip of the straw, the edge of the teacup, or the cream.
    fileprivate var lips: Int { straw || self == .teacup ? 0 : 1 }

    /// Nine wide and up to eleven tall, like the other snacks.
    var picture: (rows: [String], map: [Character: Col]) {
        /// Cream with something on it, on a mug with a heart.
        func mug(pink: Bool, _ top: [String], _ colors: [Character: Col]) -> (rows: [String], map: [Character: Col]) {
            let cols: [Character: Col] = pink ? ["g": .mugPink, "d": .mugPinkDark, "h": .hem] : ["g": .hem, "d": .hemShade, "h": .mugHeart]
            return (top + ["hhhhhhhhh", "ggggggddd", "ggghghgdd", "gghhhhhdd", "ggghhhgdd", "gggghggdd", ".ddddddd."],
                    cols.merging(["o": .white, "s": .hemShade]) { $1 }.merging(colors) { $1 })
        }
        switch self {
        case .cinnamon: return mug(pink: false, ["......kK.", "...oo.kK.", "..onookK.", ".onoonoo."], ["k": .cowboy, "K": .handle, "n": .knitClothDark])
        case .marshmallows: return mug(pink: true, ["...mm....", "..smmpp..", ".mmcppmm.", ".mmcppmm."], ["m": .white, "p": .bowPink, "c": .choc])
        case .boba:
            return (["....P....", "....P....", "..WWPWW..", ".WWWWWWW.", ".TTTTTTT.", ".LTTTTTT.", ".LTTTTTT.", ".LTTTTTT.", "..KTKTK..", "..TKTKT..", "..KKTKK.."],
                    ["P": .lensPink, "W": .glass, "T": .bread, "L": .popCream, "K": .choc])
        case .coconut:                                     // with a little parasol and a straw
            return (["....Y....", "....Y.RR.", "....YRWRW", "..WWYWhW.", ".BWWWWWB.", "BBBBBBBBB", "BlBBBBBBb", "BBlBBBBbb", "bBBBBBBbb", ".bBBBBbb.", "..bbbbb.."],
                    ["R": .lensPink, "Y": .popYellow, "h": .handle, "W": .page, "B": .handle, "l": .knitCloth, "b": .choc])
        case .teacup:                                      // gold rim, a blue flower, on its saucer
            return (["..GGGGG..", "..WtttW..", "..WWBWWGG", "..WBYBW.G", "..SWBWSGG", "...SSS...", "BBBBBBBBB", ".GGGGGGG."],
                    ["G": .gold, "W": .page, "S": .hemShade, "t": .choc, "B": .bandana, "Y": .popYellow])
        case .carton:                                      // strawberry milk
            return (["....r....", "....r....", "..PPrPP..", ".PPPPPPP.", "PPPPPPPDD", "WWlllWWSS", "WRRRRRWSS", "WRYRYRWSS", "WWRRRWWSS", "WWWRWWWSS", "PPPPPPPDD"],
                    ["P": .bowPink, "D": .bowDark, "W": .page, "S": .hemShade, "R": .berry, "l": .leaf, "Y": .popYellow, "r": .heart])
        case .lemonade:                                    // in a fancy glass on a stem, with a slice and a straw
            return (["....R....", ".YYYR....", "YeYeR....", "WYYYRiiiW", "WilllllSW", "WillllSSW", ".WlllSSW.", "..EWWWE..", "....W....", "....E....", "..WWWEE.."],
                    ["Y": .popYellow, "e": .page, "R": .heart, "W": .fishLight, "E": .glassEdge, "i": .glass, "l": .star, "S": .cheeseDark])
        }
    }
}

/// A square of the cloth, for the closet.
func clothSwatch(_ b: Blanket) -> Canvas {
    var c = Canvas(9, 9)
    for y in 0..<9 { for x in 0..<9 where !([0, 8].contains(x) && [0, 8].contains(y)) { c.set(x, y, b.weave(x + (b == .plaid ? 2 : 0), y + (b == .plaid ? 1 : 0))) } }
    return c
}

/// The snacks in the closet: something in each cup, then the others.
enum Treat: Equatable {
    case cocoa(Cup), other(Snack)
    static var allCases: [Treat] { Cup.allCases.map { .cocoa($0) } + Snack.allCases.filter { $0 != .cocoa }.map { .other($0) } }
}

extension Outfit {
    /// Changes one of its own things; back to nothing saved once they're all the usual ones.
    mutating func wear(_ change: (inout Gear) -> Void) {
        var g = gear ?? Gear()
        change(&g)
        gear = g == Gear() ? nil : g
    }

    var treat: Treat {
        let snack = gear?.snack ?? .cocoa
        return snack == .cocoa ? .cocoa(cozy?.cup ?? .cinnamon) : .other(snack)
    }

    mutating func eat(_ t: Treat) {
        switch t {
        case .cocoa(let cup):
            cozy = with { $0.cup = cup; $0.on = wrapped }                // the blanket stays the way it was
            wear { $0.snack = nil }
        case .other(let s):
            cozy = with { $0.on = wrapped }
            wear { $0.snack = s }
        }
    }

    /// What it eats at the movies, as a picture; nil for the usual tub of popcorn.
    var snackPicture: (rows: [String], map: [Character: Col])? {
        let snack = gear?.snack ?? .cocoa
        return snack == .cocoa ? (cozy?.cup ?? .cinnamon).picture : snack.picture
    }

    /// The cup it drinks from at the movies; nil when it's something to eat.
    var drink: Cup? { (gear?.snack ?? .cocoa) == .cocoa ? cozy?.cup ?? .cinnamon : nil }

    /// Watches its movies under a blanket.
    var wrapped: Bool { cozy?.on ?? ((gear?.snack ?? .cocoa) == .cocoa) }

    /// Something hot in a cup.
    var steams: Bool { (gear?.snack ?? .cocoa) == .cocoa && [.cinnamon, .marshmallows, .teacup].contains(cozy?.cup ?? .cinnamon) }

    private func with(_ change: (inout Cozy) -> Void) -> Cozy {
        var c = cozy ?? Cozy()
        change(&c)
        return c
    }

    /// The blanket it watches its movies under today, if any.
    var cover: Blanket? { wrapped ? today.cozy?.blanket ?? .plaid : nil }

    /// Puts a blanket on it, or none.
    mutating func wrap(_ b: Blanket?) {
        cozy = with { $0.on = b != nil }
        guard let b = b else { return }
        let own = Blanket.everyday.contains(b)
        if own { cozy = with { $0.blanket = b } }
        pickFestive(.blanket, own ? nil : b.rawValue)
    }
}

/// The cup by itself, for the closet.
func cupPicture(_ own: Cozy) -> Canvas {
    var c = Canvas(13, 13)
    let art = own.cup.picture
    c.sprite(2, 1, art.rows, art.map)
    c.outline()
    return c.trimmed(0)
}

// MARK: - Blanket

/// Facing you: over both shoulders and open down the front, from `open`'s first row.
private func shawl(_ c: inout Canvas, _ cloth: Blanket, left: Hem, right: Hem, open: (Hem, Hem)) {
    var b = Canvas(c.w, c.h)
    let top = left.keys[0].y
    func covered(_ x: Int, _ y: Int) -> Bool {
        guard let l = left.at(y), let r = right.at(y), x >= l, x <= r else { return false }
        if let a = open.0.at(y), let z = open.1.at(y), x >= a, x <= z { return false }
        return true
    }
    for y in top...50 {
        guard let l = left.at(y), let r = right.at(y) else { continue }
        for x in l...r where covered(x, y) {
            var col = cloth.weave(x, y)
            if y < 44 && !covered(x, y - 1) { col = cloth.cloth.light }
            if y >= 41 && y <= 48 {                                                                   // a fold down each side
                let k = (y - 41) * 2 / 7
                if let a = left.at(46), let z = right.at(46), x == a + 4 - k || x == z - 4 + k { col = cloth.cloth.dark }
            }
            if y == 49 { col = .hem } else if y == 50 { col = x % 2 == 0 ? .hemShade : .hem }          // the fringe
            if let a = open.0.at(y), let z = open.1.at(y), x == a - 1 || x == z + 1 { col = .hem }
            b.set(x, y, col)
        }
    }
    c.layer(b)
}

/// Side on: from the back of its neck down its spine to the floor, the front edge turned back in cream. `threads`: how
/// many of the plaid's stripes fan out down it.
private func drape(_ c: inout Canvas, _ cloth: Blanket, back: Hem, front: Hem, threads: Int) {
    var b = Canvas(c.w, c.h)
    for y in back.keys[0].y...50 {
        guard let l = back.at(y), let r = front.at(y), l <= r else { continue }
        let stripes = (1..<threads).map { l + Int((Double((r - l) * $0) / Double(threads)).rounded()) }
        for x in l...r {
            let u = r - l > 5 && stripes.contains(x), v = (y + Int((Double(r - x) * 0.22).rounded())) % 5 == 0
            var col = cloth == .plaid ? (u && v ? .hem : u || v ? .blanketDark : .blanket) : cloth.weave(x, y)
            if let a = back.at(y - 1), let z = front.at(y - 1), x >= a, x <= z {} else { col = cloth.cloth.light }
            if y == 49 { col = .hem } else if y == 50 { col = x % 2 == 0 ? .hemShade : .hem }
            if x == r && y < 50 { col = .hem }
            b.set(x, y, col)
        }
    }
    c.layer(b)
}

// MARK: - Its snack

/// Its snack in its lap or on the floor, with a line of its own. `y`: seven rows above where it stands; `x`: one in from its left.
private func drawSnack(_ c: inout Canvas, _ x: Int, _ y: Int, _ o: Outfit) {
    let art = o.snackPicture ?? popcornTub
    var m = Canvas(c.w, c.h)
    let left = x - 1 + (9 - art.rows[0].count) / 2, top = y + 7 - art.rows.count
    m.sprite(left, top, art.rows, art.map)
    let mouth = (left + 3...left + 5).map { c.get($0, top - 1) }
    c.layer(m)
    if o.drink?.straw == true, mouth[1] != 0 { c.px[(top - 1) * c.w + left + 4] = mouth[1] }       // no line between the straw and its mouth
}

/// How far a cup standing at `y` goes up (rows) for `sip`, so that its straw or its rim ends at the mouth.
private func lift(_ o: Outfit, _ y: Int, mouth: Int, sip: Int) -> Int {
    guard let cup = o.drink else { return sip }
    let way = y + 7 - cup.picture.rows.count + cup.lips - mouth
    return Int((Double(max(0, way) * sip) / 4).rounded())
}

/// A sip without the blanket, side on or not: where the middle of its cup stands and where its mouth is by then (in
/// columns from its own middle, and a row), and the paws that hold it.
private func sipping(_ sp: Species) -> (from: Int, to: Int, mouth: Int, paw: Col?) {
    switch sp {
    case .goose: return (13, 14, 41, nil)                 // it bends down to it
    case .giraffe: return (13, 13, 41, nil)
    case .parrot: return (13, 8, 41, .feet)
    case .shark: return (20, 11, 38, .body)
    case .rat: return (16, 11, 41, .feet)
    case .turtle: return (0, 0, 37, .body)
    case .sheep: return (0, 0, 37, .mark)
    case .bat: return (-1, -1, 36, .wing)
    case .redPanda: return (13, 1, 36, .mark)
    case .siamese: return (10, 1, 35, .mark)
    default: return (10, 1, 35, .body)
    }
}

/// Without a blanket: the cup goes from the floor to its mouth (`p.sip`, 0 to 4), or its head goes down to the cup.
func drawSip(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int, _ pet: (inout Canvas, Pose) -> Anchors) -> Anchors {
    let way = sipping(sp), k = Double(p.sip) / 4
    var q = p
    q.arm = sp == .parrot || sp == .goose ? .forward : .rest
    let straw = p.outfit.drink?.straw == true
    if sp == .goose { q.prop = .none; q.headDX = Int((k * 2).rounded()); q.headDY = Int((k * 12).rounded()) }
    if sp == .giraffe { q.prop = .none; q.headDX = Int((k * 3).rounded()); q.headDY = Int((k * (straw ? 6 : 9)).rounded()) }
    if ![.turtle, .sheep, .bat].contains(sp) { q.prop = .none }
    let a = pet(&c, q)
    let alone = c
    let x = cx + way.from + Int((Double(way.to - way.from) * k).rounded()) - 3, y = c.h - 8
    let up = way.paw == nil ? 0 : lift(p.outfit, y, mouth: way.mouth, sip: p.sip)
    drawSnack(&c, x, y - up, p.outfit)
    if let paw = way.paw { drawPaw(&c, x - 3, y + 3 - up, paw); drawPaw(&c, x + 8, y + 3 - up, paw) }
    // its line only over the pet: the whole drawing gets its outer one at the very end
    for i in c.px.indices where alone.px[i] == 0 && c.px[i] == Col.outline.rawValue { c.px[i] = 0 }
    return a
}

/// Two little curls of steam that wander as they rise.
private func drawSteam(_ c: inout Canvas, _ x: Int, _ y: Int, frame: Int) {
    let curls: [[(Int, Int)]] = [[(1, 2), (2, 3), (1, 4), (5, 2), (4, 3)], [(2, 2), (1, 3), (2, 4), (4, 2), (5, 3), (4, 4)],
                                 [(2, 2), (3, 3), (2, 4), (5, 2), (5, 3), (6, 4)], [(1, 2), (2, 3), (3, 4), (4, 2), (4, 3), (5, 4)]]
    for (dx, dy) in curls[((frame % 4) + 4) % 4] { c.set(x + dx, y - dy, .steam) }
}

private func drawPaw(_ c: inout Canvas, _ x: Int, _ y: Int, _ col: Col) {
    var m = Canvas(c.w, c.h)
    m.rect(x, y, 2, 2, col)
    c.layer(m)
}

/// A piece on its own, from rows of cells.
private func piece(_ c: Canvas, _ col: Col, _ rows: [(y: Int, l: Int, r: Int)]) -> Canvas {
    var m = Canvas(c.w, c.h)
    for r in rows { m.hline(r.l, r.r, r.y, col) }
    return m
}

// MARK: - The pets

/// The goose's face from the front: the rest of the app only ever shows it side on.
private let gooseFace = [
    "..WWWWW..",
    ".WWWWWWW.",
    "WWWWWWWWW",
    "WKWWWWWKW",
    "WKWBBBWKW",
    "WWBBBBBWW",
    ".WBBBBBW.",
    "..WDDDW..",
]

/// Sitting with its blanket and its snack. `p.sip`: how many rows that is lifted on its way to its mouth.
func drawCozy(_ out: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    // everything here is on a 64 x 52 sheet with the pet in the middle, moved to its place at the end
    var c = Canvas(64, 52), a: Anchors
    var q = p
    q.prop = .none; q.arm = .rest; q.stance = .sit; q.outfit.neck = .none; q.headDX = 0; q.headDY = 0; q.bob = 0   // its neck is under the blanket
    q.tailUp = false; q.mouth = .closed; q.tuck = 0; q.stretch = 0
    let own = p.outfit.cozy ?? Cozy()
    /// Its snack at `y`, on its way to its mouth.
    func raised(_ y: Int, _ mouth: Int) -> Int { lift(p.outfit, y, mouth: mouth, sip: p.sip) }
    var steamy: (x: Int, y: Int)? = nil          // a mug on the floor: its steam shows (in a lap it'd be lost against the chest)

    /// The pet as it's drawn everywhere else, line and all.
    func pet(_ q: Pose) -> (Canvas, Anchors) {
        var c = Canvas(64, 52)
        let a = drawPet(&c, sp, q, cx: 32)
        c.outline()
        return (c, a)
    }

    switch sp {
    case .goose:
        // facing you, on its long neck; the tips of its wings hold the mug
        c.layer(piece(c, .body, (31...38).map { ($0, 30, 34) } + (39...50).map { ($0, 27, 37) }))
        for x in [28, 29, 30, 34, 35, 36] { c.set(x, 50, .feet) }
        shawl(&c, own.blanket, left: Hem((37, 28), (39, 26), (43, 23), (47, 21), (50, 19)), right: Hem((37, 36), (39, 38), (43, 41), (47, 43), (50, 45)),
              open: (Hem((39, 31), (43, 29), (50, 27)), Hem((39, 33), (43, 35), (50, 37))))
        let dip = min(3, p.sip), up = p.outfit.drink == nil ? max(0, p.sip - 2) : raised(43, 34)
                                                        // it bows its long neck to the mug
        var h = Canvas(64, 52)
        h.sprite(28, 23 + dip, gooseFace, ["W": .body, "K": .eye, "B": .beak, "D": .beakDark])
        for y in (31 + dip)...36 { h.hline(30, 34, y, .body) }
        if [.closed, .happy, .half].contains(p.eyes) {
            for x in [29, 35] { h.set(x, 26 + dip, .body); h.hline(x == 29 ? 28 : 35, x == 29 ? 29 : 36, 27 + dip, .eye) }
        }
        a = Anchors(headX: 32, headTop: 23 + dip, headW: 9, eyes: [(29, 26 + dip), (34, 26 + dip)], profile: false, neck: (32, 35))
        c.layer(h)
        drawExtras(&c, q, a)
        drawSnack(&c, 29, 43 - up, p.outfit)
        for (x, tip) in [(24, 28), (37, 36)] {
            var w = piece(c, .wing, [(45, x, x + 3), (46, x, x + 3), (47, x + (tip == 28 ? 1 : 0), x + (tip == 28 ? 3 : 2))])
            w.set(tip == 28 ? x : x + 3, 46, .wingDark)
            var moved = Canvas(64, 52)
            for y in 0..<52 { for xx in 0..<64 where w.get(xx, y + up) != 0 { moved.px[y * 64 + xx] = w.get(xx, y + up) } }
            c.layer(moved)
        }

    case .turtle:
        let up = raised(43, 37)
        // sitting up the way it does with its laptop, the blanket over its shell
        q.stance = .upright; q.prop = .laptop; q.headDY = 99
        let (t, ta) = pet(q)
        a = ta; c = t
        shawl(&c, own.blanket, left: Hem((38, 25), (40, 23), (43, 21), (47, 20), (50, 18)), right: Hem((38, 39), (40, 41), (43, 43), (47, 44), (50, 46)),
              open: (Hem((40, 31), (43, 29), (50, 26)), Hem((40, 33), (43, 35), (50, 38))))
        c.paste(t) { x, y in y <= 37 || (y <= 39 && x >= 25 && x <= 39) }
        drawSnack(&c, 29, 43 - up, p.outfit)
        drawPaw(&c, 26, 46 - up, .body); drawPaw(&c, 37, 46 - up, .body)

    case .shark:
        let up = raised(43, 38)
        // its front face from study mode, higher up, its tail on the floor beside it
        q.stance = .lie; q.prop = .book
        let (t, ta) = pet(q)
        a = ta; a.headTop -= 5; a.eyes = ta.eyes.map { ($0.0, $0.1 - 5) }
        var tail = piece(c, .body, [(41, 51, 51), (42, 50, 51), (43, 50, 51), (44, 49, 51), (45, 49, 51), (46, 48, 50), (47, 48, 50),
                                    (48, 47, 49), (49, 44, 50), (50, 44, 52)])
        let whole = tail
        for y in 41...50 { for x in 44...52 where whole.get(x, y) != 0 && (whole.get(x + 1, y) == 0 || y == 50) { tail.set(x, y, .bodyShade) } }
        c.layer(tail)
        c.layer(piece(c, .belly, (40...50).map { ($0, 27, 37) }))
        shawl(&c, own.blanket, left: Hem((39, 24), (41, 22), (45, 21), (50, 19)), right: Hem((39, 40), (41, 42), (45, 43), (50, 45)),
              open: (Hem((41, 31), (45, 28), (50, 26)), Hem((41, 33), (45, 36), (50, 38))))
        var h = Canvas(64, 52)
        for (y, l, r) in [(37, 25, 39), (38, 25, 39), (39, 26, 38), (40, 27, 37)] { h.hline(l, r, y, .belly) }
        let book: Set<UInt8> = [Col.page.rawValue, Col.lapLight.rawValue, Col.bookCover.rawValue], line = Col.outline.rawValue
        for y in 5..<46 {
            for x in 0..<64 {
                let v = t.get(x, y)
                guard v != 0, y < 38 || !book.contains(v), y < 42 || (x >= 25 && x <= 39) else { continue }
                if v == line && ((y >= 43 && !(29...35).contains(x)) || (y == 45 && !(31...33).contains(x))) { continue }
                h.px[(y - 5) * 64 + x] = v
            }
        }
        for y in 34...38 { for x in [23, 24, 40, 41] where h.get(x, y) == 0 && c.get(x, y) == 0 && (h.get(x + 1, y) > 1 || h.get(x - 1, y) > 1) { h.set(x, y, .outline) } }
        c.paste(h) { _, _ in true }
        drawSnack(&c, 29, 43 - up, p.outfit)
        c.layer(piece(c, .body, [(46 - up, 25, 26), (47 - up, 25, 27), (48 - up, 26, 26)]))
        c.layer(piece(c, .body, [(46 - up, 38, 39), (47 - up, 37, 39), (48 - up, 38, 38)]))

    case .rat:
        let up = raised(44, 41)
        // the face it has when you pick it up, sat on the floor with a little mug of its own
        q.stance = .held; if q.eyes == .up { q.eyes = .open }
        let (t, ta) = pet(q)
        let drop = 14
        a = ta; a.headTop += drop; a.eyes = ta.eyes.map { ($0.0, $0.1 + drop) }
        var tail = piece(c, .feet, [(50, 42, 48)])
        tail.set(49, 49, .feet); tail.set(50, 48, .feet); tail.set(50, 47, .feet)
        c.layer(tail)
        c.layer(piece(c, .body, (42...50).map { ($0, 28, 37) }))
        for x in [29, 30, 31, 34, 35, 36] { c.set(x, 50, .feet) }
        shawl(&c, own.blanket, left: Hem((42, 27), (44, 25), (47, 24), (50, 22)), right: Hem((42, 38), (44, 40), (47, 41), (50, 43)),
              open: (Hem((43, 31), (46, 29), (50, 27)), Hem((43, 34), (46, 36), (50, 38))))
        var h = Canvas(64, 52)
        for y in 0...28 { for x in 0..<64 where t.get(x, y) != 0 { h.px[(y + drop) * 64 + x] = t.get(x, y) } }
        if p.outfit.hat == .none && !p.nightcap {                             // the tip of its tail, held up behind its head
            // (headphones: only what's above them and the bits of tail, the band runs on across its head)
            let tail: Set<UInt8> = [Col.feet.rawValue, Col.accent.rawValue]
            for y in 0..<(19 + drop) { for x in 30...33 where !p.phones || tail.contains(h.px[y * 64 + x]) { h.px[y * 64 + x] = 0 } }
            if !p.phones { h.hline(30, 33, 19 + drop, .outline) }
        }
        c.paste(h) { _, _ in true }
        drawSnack(&c, 30, 44 - up, p.outfit)
        drawPaw(&c, 27, 47 - up, .feet); drawPaw(&c, 38, 47 - up, .feet)

    case .redPanda, .sheep, .bat:
        // they already sit facing you
        let (t, ta) = pet(q)
        a = ta; c = t
        let mug: (Int, Int), col: Col, mouth: Int
        switch sp {
        case .redPanda:
            shawl(&c, own.blanket, left: Hem((37, 28), (38, 26), (42, 25), (47, 24), (50, 22)), right: Hem((37, 38), (38, 40), (42, 41), (47, 42), (50, 44)),
                  open: (Hem((39, 33), (43, 30), (50, 28)), Hem((39, 33), (43, 36), (50, 38))))
            mug = (30, 42); col = .mark; mouth = 35
        case .sheep:
            shawl(&c, own.blanket, left: Hem((36, 23), (38, 20), (40, 19), (43, 19), (46, 20), (48, 20), (50, 18)),
                  right: Hem((36, 41), (38, 44), (40, 45), (43, 45), (46, 44), (48, 44), (50, 46)),
                  open: (Hem((42, 32), (45, 29), (50, 27)), Hem((42, 32), (45, 35), (50, 37))))
            mug = (29, 43); col = .mark; mouth = 37
        default:
            shawl(&c, own.blanket, left: Hem((37, 25), (39, 24), (44, 23), (48, 22), (50, 20)), right: Hem((37, 36), (39, 37), (44, 38), (48, 39), (50, 41)),
                  open: (Hem((40, 30), (43, 28), (50, 26)), Hem((40, 31), (43, 33), (50, 35))))
            mug = (27, 42); col = .wing; mouth = 36
        }
        let up = raised(mug.1, mouth)
        if sp == .sheep {
            // its woolly head, round, comes out over the blanket (and its headphones with it)
            let cups: Set<UInt8> = [Col.phones.rawValue, Col.phonesPad.rawValue]
            c.paste(t) { x, y in
                let dx = Double(x - 32) / 9.5, dy = Double(y - 34) / 9
                return y < 38 || (y <= 41 && dx * dx + dy * dy <= 1) || cups.contains(t.get(x, y))
            }
        } else { c.paste(t) { _, y in y <= 36 } }
        drawSnack(&c, mug.0, mug.1 - up, p.outfit)
        drawPaw(&c, mug.0 - 3, mug.1 + 3 - up, col); drawPaw(&c, mug.0 + 8, mug.1 + 3 - up, col)

    case .parrot:
        let (t, ta) = pet(q)
        a = ta; c = t
        drape(&c, own.blanket, back: Hem((42, 26), (43, 25), (44, 24), (46, 23), (48, 21), (50, 19)), front: Hem((42, 28), (44, 30), (47, 30), (50, 28)), threads: 2)
        c.paste(t) { _, y in y <= 41 }
        let up = p.outfit.drink == nil ? 0 : raised(44, 41), x = 38 - Int((Double(p.sip) / 2).rounded())
        drawSnack(&c, x, 44 - up, p.outfit); steamy = (38, 44)
        if p.sip > 0 { drawPaw(&c, x + 8, 47 - up, .feet) }

    case .giraffe:
        if let cup = p.outfit.drink {                                         // it bends down to its cup
            q.headDX = Int((Double(p.sip) * 0.75).rounded()); q.headDY = Int((Double(p.sip) * (cup.straw ? 1.5 : 2.25)).rounded())
        }
        let (t, ta) = pet(q)
        a = ta; c = t
        drape(&c, own.blanket, back: Hem((42, 27), (43, 26), (45, 25), (47, 24), (50, 22)), front: Hem((42, 32), (44, 32), (47, 31), (50, 30)), threads: 2)
        c.paste(t) { _, y in y <= 40 }
        drawSnack(&c, 42, 44, p.outfit); steamy = (42, 44)

    default:
        let up = raised(42, 34)
        // the cats, the dog and the fox: turned to face you like their heads are, tail curled out on the floor
        let (t, ta) = pet(q)
        a = ta
        let dog = sp == .dalmatian
        let tip: Col = sp == .fox ? .belly : sp == .siamese || sp == .calico ? .mark : .body
        let paw: Col = sp == .siamese ? .mark : .body
        var tail = piece(c, sp == .siamese ? .mark : .body, [(49, 41, 48), (50, 41, 47)])
        for (x, y) in [(47, 47), (48, 47), (47, 48), (48, 48), (46, 49), (47, 49), (48, 49), (46, 50), (47, 50)] { tail.set(x, y, tip) }
        c.layer(tail)
        var body = piece(c, .body, [(37, 29, 37)] + (38...50).map { ($0, 28, 38) })
        for y in 37...45 { let w = y > 42 ? 1 : 2; body.hline(33 - w, 33 + w, y, dog ? .body : .belly) }
        c.layer(body)
        c.hline(29, 32, 49, paw); c.hline(34, 37, 49, paw); c.hline(29, 32, 50, paw); c.hline(34, 37, 50, paw)
        for y in 48...50 { c.set(33, y, .outline) }
        if dog { for (x, y) in [(30, 41), (35, 41), (36, 48), (30, 47)] { c.set(x, y, .mark) } }
        shawl(&c, own.blanket, left: Hem((37, 28), (39, 26), (43, 25), (47, 24), (50, 22)), right: Hem((37, 38), (39, 40), (43, 41), (47, 42), (50, 44)),
              open: (Hem((38, 32), (42, 30), (50, 28)), Hem((38, 34), (42, 36), (50, 38))))
        c.hline(32, 34, 38, dog ? .body : .belly)
        c.paste(t) { _, y in y <= 36 }
        drawSnack(&c, 30, 42 - up, p.outfit)
        drawPaw(&c, 27, 45 - up, paw); drawPaw(&c, 38, 45 - up, paw)
    }
    if let s = steamy, p.sip == 0, p.outfit.steams { drawSteam(&c, s.x + 1, s.y - 3, frame: p.steam) }

    c.dropOuterLine()
    let dx = cx - 32, dy = out.h - c.h
    for y in 0..<c.h { for x in 0..<c.w where c.px[y * c.w + x] != 0 && x + dx >= 0 && x + dx < out.w && y + dy >= 0 { out.px[(y + dy) * out.w + x + dx] = c.px[y * c.w + x] } }
    a.headX += dx; a.headTop += dy; a.neck = (a.neck.0 + dx, a.neck.1 + dy)
    a.eyes = a.eyes.map { ($0.0 + dx, $0.1 + dy) }
    return a
}
