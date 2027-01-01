import Foundation


// Puff's own outfits, fitted to its big woolly head: hats sat snugly down in the wool, neckwear sized to its woolly neck,
// and a big floppy nightcap.

private let wool: [Character: Col] = ["w": .body, "c": .bodyShade, "o": .outline]
private func m(_ extra: [Character: Col]) -> [Character: Col] { wool.merging(extra) { a, _ in a } }

/// Each hat: its rows and colours, and the row of the head (from the top of the wool) its bottom row sits on.
private let puffHats: [Hat: ([String], [Character: Col], Int)] = [
    // small and cocked to one side, its tip flopping back with the pom
    .santa: ([
        "...........hRRRRRr..",
        ".........hRRRRRRRrr.",
        "........hRRRRRRRRr.W",
        ".......hRRRRRRRRRWWW",
        ".......RRRRRRRRRrWWW",
        "......WWWWRRRRRRr.W.",
        ".....WWWWWWWWRRRr...",
        ".....gWWWWWWWWWWW...",
        "......ggWWWWWWWWWW..",
        ".........gggWWWWg...",
    ], m(["R": .hatBand, "r": .santaDark, "h": .santaLight, "W": .white, "g": .santaCuff]), 2),
    .topHat: ([
        "..KKKKKKKH..",
        "..KKKKKKKH..",
        "..KKKKKKKH..",
        "..KKKKKKKH..",
        "..RRRRRRRR..",
        "..KKKKKKKH..",
        "HKKKKKKKKKKH",
    ], m(["K": .hatBlack, "H": .hatShine, "R": .hatBand]), 2),
    .crown: ([
        "Y...Y...Y",
        "YY.YYY.YY",
        "YYYYYYYYY",
        "YRYYRYYRY",
        "YYYYYYYYY",
    ], m(["Y": .gold, "R": .ruby]), 2),
    .party: ([
        "...S.S...",
        "....S....",
        "...S.S...",
        "....P....",
        "...PBP...",
        "...BPB...",
        "..PBPBP..",
        "..BPBPB..",
        ".PBPBPBP.",
        ".SPSPSPS.",
    ], m(["S": .star, "P": .partyPink, "B": .partyBlue]), 2),
    // big and floppy: the tip folds over, and the brim curves down over the wool
    .witch: ([
        "..............KK....",
        "..........hKKKKKK...",
        "........hKKKKKkkKK..",
        ".......hKKKKKKk..KK.",
        "......hKKKKKKKk...K.",
        "......KKKKKKKKKk....",
        ".....PPPPYYPPPPPP...",
        ".....PPPPYYPPPPPP...",
        "..hKKKKKKKKKKKKKKKk.",
        ".KKKKKKKKKKKKKKKKKKk",
        "KKk..............kKK",
    ], m(["K": .witch, "k": .witchDark, "h": .witchLight, "P": .witchBand, "Y": .popYellow]), 4),
    .cowboy: ([
        ".....CCCCCCC.....",
        "....CCCCDCCCC....",
        "....CCCCCCCCC....",
        "....DDDDDDDDD....",
        "CC..CCCCCCCCC..CC",
        ".CCCCCCCCCCCCCCC.",
    ], m(["C": .cowboy, "D": .cowboyDark]), 3),
    .bow: ([
        "PPP...PPP",
        "PPPP.PPPP",
        "PPPPDPPPP",
        "PPPP.PPPP",
        "PPP...PPP",
    ], m(["P": .bowPink, "D": .bowDark]), 3),
    .flower: ([
        "..P.P..",
        ".PPPPP.",
        "PPPYPPP",
        ".PPPPP.",
        "..P.P..",
    ], m(["P": .bowPink, "Y": .popYellow]), 3),
    .beret: ([".......RR.......", "....RRRRRRRRR...", "..RRRlRRRRRRRR..", ".RRllRRRRRRRRRR.", "RRllRRRRRRRRRRRR", "RRRRRRRRRRRRRRRR", ".dddddddddddddd."], m(["R": .berry, "l": .berryLight, "d": .berryDark]), 2),
    .ballcap: ([
        "......BBBBBB......",
        "....BBBBBBBBBB....",
        "...BlllBBBBBBBB...",
        "..BllBBWWWWBBBBB..",
        "..BlBBBWWWWBBBBB..",
        "..BBBBBWWWWBBBBB..",
        "..BBBBBBBBBBBBBB..",
        ".dddddddddddddddd.",
        "dddddddddddddddddd",
        "ddoooooooooooooodd",
    ], m(["B": .snowCloth, "l": .snowClothLight, "W": .page, "d": .snowClothDark]), 4),
    .chef: (["..WWWW.WWW.WWWW..", ".WWWWWWWWWWWWWWW.", "WWWWWWWWWWWWWWWWW", "WWWWWSWWWWWSWWWWW", ".WWWWSWWSWWSWWWW.", "..WWWSWWSWWSWWW..", "..WWWWWWWWWWWWW..", "..SSSSSSSSSSSSS.."], m(["W": .white, "S": .hemShade]), 2),
    .garland: (["..P.....Y.....P..", ".PPP...YYY...PPP.", "PPyPPGYYoYYGPPyPP", ".PPPGGGYYYGGGPPP.", "..PGG.GGYGG.GGP.."], m(["P": .bowPink, "y": .popYellow, "Y": .popYellow, "o": .witchBand, "G": .leaf]), 2),
    .straw: ([".....SSsSSSs.....", "....SsSSSsSSS....", "....SSSsSSSsS....", "....RRRRRRRRR....", "SSsSRRRRRRRRRSsSS", ".sSSSsSSSsSSSsSS."], m(["S": .bread, "s": .crust, "R": .heart]), 3),
]

/// Where its hat sits down in the wool: the top-left cell of its picture.
private func puffHatRest(_ h: Hat, _ rows: [String], _ base: Int, _ a: Anchors) -> (x: Int, y: Int) {
    let hx = a.headX, top = a.headTop
    switch h {
    case .bow: return (hx + 2, top - 2)
    case .flower: return (hx - 9, top)
    case .santa: return (hx - 11, top + base - (rows.count - 1))
    default: return (hx - (rows.map(\.count).max() ?? 0) / 2, top + base - (rows.count - 1))
    }
}

/// Its hat, sat down in the wool.
func drawPuffHat(_ c: inout Canvas, _ h: Hat, _ a: Anchors) {
    guard let (rows, map, base) = puffHats[h] else { return }
    let at = puffHatRest(h, rows, base, a)
    c.sprite(at.x, at.y, rows, map)
}

// MARK: - Pip shoves its hat off, and it puts it back on by itself

/// What its hat is up to while Pip rides on its head. `off`: seconds since Pip got up there and started shoving (the hat
/// goes over, tumbles down in front and stays on the floor). `back`: seconds since Pip hopped down (it bends over, picks
/// the hat up by the brim, has a good munch on it, then throws it up in the air and catches it on its head).
enum HatPlay: Equatable {
    case on, off(Double), back(Double)

    static let over = 1.15, down = 1.75, settled = 2.2                      // off: it topples, hits the floor, lies still
    static let grab = 0.95, munch = 1.35, windUp = 3.35, fling = 3.6, land = 4.4, done = 6.0      // back

    /// How far back from the middle of its head Pip is (cells): behind the hat while it shoves, then into the soft middle.
    var pipBack: Double {
        if self == .on { return 7 }
        guard case .off(let t) = self else { return 0 }
        if t < HatPlay.over { return 7 - Double(HatPlay.heave(t)) }
        return 4 * max(0, 1 - (t - HatPlay.over) / 0.5)
    }

    /// Three heaves, each a bit further than the last, slipping back in between.
    static func heave(_ t: Double) -> Int { t < 0.4 ? 0 : t < 0.55 ? 1 : t < 0.68 ? 0 : t < 0.83 ? 2 : t < 0.95 ? 1 : 3 }
}

extension Pose {
    /// Pip, shoving the hat with all its weight, then very pleased with itself.
    mutating func shoveHat(_ t: Double) {
        if t < HatPlay.over {
            let push = [0, 2, 1, 2, 1, 3][t < 0.4 ? 0 : t < 0.55 ? 1 : t < 0.68 ? 2 : t < 0.83 ? 3 : t < 0.95 ? 4 : 5]
            stance = .upright; lean = push; eyes = push > 1 ? .closed : .open; mouth = .closed; bob = 0
        } else if t < 2.6 {
            stance = .upright; eyes = .happy; mouth = t < 1.9 ? .open : .closed
            hop = t > 1.75 ? Int((abs(sin((t - 1.75) / 0.28 * .pi)) * 2).rounded()) : 0      // little jumps for joy
        }
    }

    /// Puff, for as long as its hat is being shoved off, and while it fetches it and puts it back on.
    mutating func puffWithHat(_ play: HatPlay) {
        hatPlay = play
        switch play {
        case .on: break
        case .off(let t):
            if t < HatPlay.over { eyes = .up; wiggle = 0 }
            else if t < 2.0 { eyes = .wide; mouth = t < 1.6 ? .open : .closed; blush = false }
            else if t < 2.9 { eyes = .open }
        case .back(let t):
            stance = .stand; blush = false; eyes = .open; mouth = .closed; bob = 0; tailUp = false
            switch t {
            case ..<0.5: break                                                       // there it is
            case ..<HatPlay.grab: tilt = -0.28; planted = true; slide = Int(((t - 0.5) / 0.3 * 5).rounded()).clamped(0, 5); eyes = t < 0.85 ? .open : .closed
            case ..<HatPlay.munch: slide = 3
            case ..<HatPlay.windUp:                                                  // chewing it over
                slide = 2; eyes = .happy; blush = true
                let n = Int(t / 0.14) % 4
                chew = [0, 1, 0, -1][n]; tilt = n % 2 == 0 ? -0.16 : 0; planted = true       // nodding along
            case ..<HatPlay.fling: tilt = -0.28; planted = true; slide = 1; eyes = .closed
            case ..<(HatPlay.fling + 0.18): tilt = 0.3; planted = true; slide = 1; eyes = .up; mouth = .open
            case ..<HatPlay.land: slide = 0; eyes = .up
            case ..<(HatPlay.land + 0.14): stance = .squash; eyes = .closed
            default: eyes = .happy; blush = true; mouth = t < HatPlay.land + 0.9 ? .open : .closed
            }
        }
    }
}

private extension Int { func clamped(_ lo: Int, _ hi: Int) -> Int { Swift.min(hi, Swift.max(lo, self)) } }

/// A picture turned clockwise by `n` quarter turns.
private func turned(_ rows: [String], _ n: Int) -> [String] {
    var g = rows.map(Array.init)
    let w = g.map(\.count).max() ?? 0
    g = g.map { $0 + Array(repeating: ".", count: w - $0.count) }
    for _ in 0..<((n % 4 + 4) % 4) {
        let h = g.count, ww = g.first?.count ?? 0
        g = (0..<ww).map { x in (0..<h).map { g[h - 1 - $0][x] } }
    }
    return g.map { String($0) }
}

/// A picture without the empty columns at its sides.
private func trimmed(_ rows: [String]) -> [String] {
    let lead = rows.map { $0.prefix(while: { $0 == "." }).count }.min() ?? 0
    return rows.map { r in String(String(r.dropFirst(lead).reversed().drop(while: { $0 == "." })).reversed()) }
}

/// Its hat while it's in play: wobbling on its head, tumbling, on the floor, hanging from its mouth or up in the air.
/// Drawn once Puff has been tipped and shifted, so the hat itself stays upright on its cells.
func drawHatInPlay(_ c: inout Canvas, _ p: Pose, _ a: Anchors, cx: Int) {
    guard let play = p.hatPlay, let (art, map, base) = puffHats[p.outfit.hat] else { return }
    let g = c.h - 2
    let up = Int((p.tilt * Double(a.headX - cx)).rounded()) + p.hop
    var head = a
    head.headX += p.slide; head.headTop -= up
    let rest = puffHatRest(p.outfit.hat, art, base, head)
    let rows = trimmed(art), w = rows.map(\.count).max() ?? 0, h = rows.count
    let lead = art.map { $0.prefix(while: { $0 == "." }).count }.min() ?? 0
    // the middle of the hat: on its head, on the floor, in its mouth
    let onHead = (x: Double(rest.x + lead) + Double(w) / 2, y: Double(rest.y) + Double(h) / 2)
    let floor = (x: min(Double(cx) + 21.5, Double(c.w - 2) - Double(w) / 2), y: Double(g + 1) - Double(h) / 2)
    let mouth = (x: Double(head.headX) + 3, y: Double(head.headTop + 13) + Double(h) / 2)

    func put(_ m: (x: Double, y: Double), _ quarter: Int, loose: Bool = true) {
        let r = turned(rows, quarter), rw = r.map(\.count).max() ?? 0
        let x = Int((m.x - Double(rw) / 2).rounded()), y = Int((m.y - Double(r.count) / 2).rounded())
        guard loose else { c.sprite(x, y, r, map); return }
        var s = Canvas(c.w, c.h)                              // with a line of its own round it, in front of Puff
        s.sprite(x, y, r, map); s.outline()
        for i in s.px.indices where s.px[i] != 0 && (s.px[i] != Col.outline.rawValue || c.px[i] != 0) { c.px[i] = s.px[i] }      // (past Puff, the usual line goes on later)
    }
    func arc(_ from: (x: Double, y: Double), _ to: (x: Double, y: Double), _ k: Double, top: Double) -> (x: Double, y: Double) {
        (from.x + (to.x - from.x) * k, from.y + (to.y - from.y) * k - sin(.pi * k) * top)
    }

    switch play {
    case .on: put(onHead, 0, loose: false)
    case .off(let t):
        if t < HatPlay.over { put((onHead.x + Double(HatPlay.heave(t)), onHead.y), 0, loose: false) }
        else if t < HatPlay.down {
            let k = (t - HatPlay.over) / (HatPlay.down - HatPlay.over)
            // over the edge, then faster and faster, once right round
            put((onHead.x + 3 + (floor.x - onHead.x - 3) * min(1, k * 1.25), onHead.y + (floor.y - onHead.y) * k * k - sin(.pi * min(1, k * 2)) * 3), min(4, Int(k * 4.4)))
        } else if t < HatPlay.settled {
            let k = (t - HatPlay.down) / (HatPlay.settled - HatPlay.down)
            put((floor.x, floor.y - (k < 0.65 ? sin(.pi * k / 0.65) * 3 : 0)), 0)              // one bounce
        } else { put(floor, 0) }
    case .back(let t):
        if t < HatPlay.grab { put(floor, 0) }
        else if t < HatPlay.munch {
            // swung up off the floor by the brim, so it hangs upside down
            let k = min(1, (t - HatPlay.grab) / 0.25)
            put(arc(floor, mouth, k, top: 2), k < 0.35 ? 0 : k < 0.75 ? 3 : 2)
        } else if t < HatPlay.windUp {
            let n = Int(t / 0.14) % 4                                          // tugged about as it chews
            put((mouth.x + [0, 1, 0, -1][n], mouth.y - (n % 2 == 0 ? 1 : 0)), 2)
        } else if t < HatPlay.fling { put(mouth, 2) }
        else if t < HatPlay.land {
            let k = (t - HatPlay.fling) / (HatPlay.land - HatPlay.fling)
            put(arc(mouth, onHead, k, top: 20), 2 + min(6, Int(k * 6.6)))       // up, head over heels
        } else {
            let k = t - HatPlay.land
            put((onHead.x, onHead.y - (k > 0.14 && k < 0.4 ? sin(.pi * (k - 0.14) / 0.26) * 2 : 0)), 0, loose: false)      // plop
        }
    }
}

/// Its neckwear, sized to its woolly neck. Facing you: under its chin, the scarf curving round with a knot and two
/// tails, the bell on a collar that dips in the middle, the bandana's point down its chest. Side on (standing, lying):
/// smaller, tucked under its chin between head and fleece so nothing sticks out past it. Asleep, chin on the ground: none.
/// Each is (rows, colours, the column of the neck's middle).
private let puffNecks: [Neckwear: ([String], [Character: Col], Int)] = [
    .scarf: ([
        "..RRRRRRRRR..",
        ".RRRRRRRRRRR.",
        ".ddddddRRRdd.",
        "......RSR....",
        "......RSR....",
        "......d.d....",
    ], m(["R": .scarf, "S": .scarfStripe, "d": .berryDark]), 6),
    .bowtie: ([
        "XX...XX",
        "XXXDXXX",
        "XXXDXXX",
        "XX...XX",
    ], m(["X": .ruby, "D": .bowDark]), 3),
    .bell: ([
        ".........",
        "...LLL...",
        "...GGG...",
        "..GWGGG..",
        "..GGoGG..",
        "...GGG...",
    ], m(["L": .collar, "G": .gold, "W": .white]), 4),
    .bandana: ([
        "BBBBBBBBBBB",
        ".BWBBBBBWB.",
        "..BBBWBBB..",
        "...BBBBB...",
        "....BWB....",
        ".....B.....",
    ], m(["B": .bandana, "W": .white]), 5),
    .locket: ([
        "..G..",
        "HH.HH",
        "HWHHH",
        "HHHHH",
        ".HHH.",
        "..H..",
    ], ["G": .gold, "H": .heart, "W": .page], 2),
    .tie: ([
        "bBBBb",
        ".BBB.",
        "BBBYB",
        "BBYBB",
        "BYBBB",
        ".BBB.",
        "..B..",
    ], ["B": .snowCloth, "b": .snowClothDark, "Y": .popYellow], 2),
    .medal: ([
        "HHPHH",
        ".HPH.",
        ".GGG.",
        "GWGGG",
        "GGGGG",
        ".GGG.",
    ], ["H": .heart, "P": .page, "G": .gold, "W": .page], 2),
    .sailor: ([
        "BBWRWBB",
        ".BWRWB.",
        ".RRRRR.",
        ".RR.RR.",
    ], ["B": .snowCloth, "W": .page, "R": .heart], 3),
]

private let puffSideNecks: [Neckwear: ([String], [Character: Col], Int)] = [
    .bowtie: ([
        "XX...XX",
        "XXXDXXX",
        "XXXDXXX",
        "XX...XX",
    ], ["X": .ruby, "D": .berryDark], 2),
    .bell: ([
        ".GGG.",
        "GWGGG",
        "GGGGG",
        "GGKGG",
        ".GGG.",
    ], ["G": .gold, "W": .white, "K": .outline], 2),
    .bandana: ([
        "BBBBBBBBB",
        ".BWBBBWB.",
        "..BBBBB..",
        "...BWB...",
        "....B....",
    ], ["B": .bandana, "W": .white], 4),
    .locket: ([
        "..G..",
        "HH.HH",
        "HWHHH",
        "HHHHH",
        ".HHH.",
        "..H..",
    ], ["G": .gold, "H": .heart, "W": .page], 2),
    .tie: ([
        "bBBBb",
        ".BBB.",
        "BBBYB",
        "BBYBB",
        "BYBBB",
        ".BBB.",
        "..B..",
    ], ["B": .snowCloth, "b": .snowClothDark, "Y": .popYellow], 2),
    .medal: ([
        "HHPHH",
        ".HPH.",
        ".GGG.",
        "GWGGG",
        "GGGGG",
        ".GGG.",
    ], ["H": .heart, "P": .page, "G": .gold, "W": .page], 2),
    .sailor: ([
        "BBWRWBB",
        ".BWRWB.",
        ".RRRRR.",
        ".RR.RR.",
    ], ["B": .snowCloth, "W": .page, "R": .heart], 3),
]

/// Its scarf side on, facing right, from 7 cells behind and 6 above the neck point under its chin.
private let puffSideScarf = [
    "RR...........",
    ".RR..........",
    ".RR..........",
    ".RR..........",
    "..RRR........",
    "...RRRRR.....",
    ".....RRRRRRRR",
    "......dRRdddd",
    ".......RSR...",
    ".......RS.R..",
    ".......d..d..",
]

/// Its scarf facing you, from 7 cells left of and 3 above the neck point under its chin.
private let puffFrontScarf = [
    "RR...........RR",
    "RRR.........RRR",
    "dRRRR.....RRRRd",
    ".dRRRRRRRRRRRdRRR",
    "..ddddddddddRRRRR",
    "............KRdRR",
    "...............dR",
]

/// The strap of its bow tie, collar or bandana: round its neck the way its scarf goes, from behind its head down to
/// under its chin. (dx, dy) from the neck point; facing you the other side mirrors this one, and it hugs the chin: what goes
/// round behind its face (`puffStrapBehind`) is in shadow, well below its cheeks.
private let puffFrontStrap = [(-6, -3), (-5, -2), (-4, -2), (-4, -1), (-3, -1), (-2, -1), (-1, -1), (0, -1)]
private let puffSideStrap = [(-6, -6), (-5, -5), (-5, -4), (-5, -3), (-4, -2), (-3, -1), (-2, -1), (-1, 0), (0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0)]
/// The strap's outer edge, catching the light; the cells above are its inner one, in the shade of its chin.
private let puffFrontEdge = [(-7, -3), (-6, -2), (-5, -1), (-4, 0), (-3, 0), (-2, 0), (-1, 0), (0, 0)]
private let puffSideEdge = [(-7, -6), (-6, -5), (-6, -4), (-6, -3), (-5, -2), (-4, -1), (-5, -1), (-3, 0), (-2, 0), (-4, 0), (-1, 1), (0, 1), (1, 1), (2, 1), (3, 1), (4, 1)]

/// Its strap's two colours, main and shade.
private func puffStrap(_ n: Neckwear) -> (Col, Col) {
    n == .bowtie ? (.ruby, .berryDark) : n == .bandana ? (.bandana, .snowClothDark) : n == .tie ? (.snowCloth, .snowClothDark) : n == .spiked ? (.lens, .lens) : n == .bell ? (.collar, .berryDark) : (n.pendant.strap, n.pendant.shade)
}

func drawPuffNeck(_ c: inout Canvas, _ n: Neckwear, _ a: Anchors) {
    guard a.neck.0 >= 0 else { return }
    if n != .scarf {
        let (col, shade) = puffStrap(n), both = { (d: [(Int, Int)]) in d + d.map { (-$0.0, $0.1) } }
        for (cells, k) in a.upright ? [(both(puffFrontStrap), shade), (both(puffFrontEdge), col)] : [(puffSideStrap, shade), (puffSideEdge, col)] {
            for (dx, dy) in cells where a.neck.1 + dy <= c.h - 3 && c.get(a.neck.0 + dx, a.neck.1 + dy) != 0 { c.set(a.neck.0 + dx, a.neck.1 + dy, k) }
        }
    }
    if n == .spiked {                                      // steel spikes standing off it
        let (x, y) = a.neck
        for (dx, dy, tx, ty) in a.upright ? [(-6, -1, -1, 1), (-2, 1, 0, 1), (2, 1, 0, 1), (6, -1, 1, 1)] : [(-7, -4, -1, 0), (-5, 0, -1, 1), (-1, 2, 0, 1), (3, 2, 0, 1)] where y + dy < c.h - 3 {
            steelSpike(&c, x + dx, y + dy, tx, ty)
        }
        return
    }
    if n == .bandana && !a.upright { for (dx, dy) in [(-6, -4), (-5, -2), (-3, 0)] { c.set(a.neck.0 + dx, a.neck.1 + dy, .white) } }
    let lowest = c.h - 3                                   // lying down its chin is near the floor: nothing goes below it
    if n == .scarf && !a.upright {
        // side on: wrapped round its neck along the seam from the back of its head down under its chin, the back of the
        // wrap and its underside in the darker red, the knot and its two ends hanging under its chin
        let y0 = a.neck.1 - 6
        c.sprite(a.neck.0 - 7, y0, Array(puffSideScarf.prefix(max(0, lowest - y0 + 1))), m(["R": .scarf, "S": .scarfStripe, "d": .berryDark]))
        return
    }
    if n == .scarf {
        // facing you: hugging its chin, the tail flung back over its right shoulder
        c.sprite(a.neck.0 - 7, a.neck.1 - 3, puffFrontScarf, m(["R": .scarf, "d": .berryDark, "K": .berryDark]))
        return
    }
    if !a.upright {
        guard let (rows, map, half) = puffSideNecks[n] else { return }
        let strap: Col = n == .bandana ? .bandana : n.pendant.strap
        if a.neck.1 + rows.count - 1 <= lowest {
            pinOn(&c, a.neck.0 - half, a.neck.1 + (n == .bell ? 1 : 0), rows, map, strap: n == .bowtie ? nil : strap)
        }                                                  // (its chin down by the floor: what hangs there is under it, only the strap shows)
        return
    }
    guard let (rows, map, half) = puffNecks[n] else { return }
    let y = a.neck.1 - (n == .bell ? 1 : 0)
    var fit = Array(rows.prefix(max(0, lowest - y + 1)))
    // cut short by the floor, the bell or the bandana would only show a sliver of itself: just the collar band, then
    if fit.count < rows.count && (n == .bell || n == .bandana) { fit = Array(fit.prefix(1)) }
    if fit.count < rows.count && [.locket, .tie, .medal, .sailor].contains(n) {              // a little one instead
        let k = n.pendant
        return pinOn(&c, a.neck.0 - k.small[0].count / 2, min(y + 1, lowest - k.small.count + 1), k.small, k.map, strap: k.strap)
    }
    if n != .bandana { pinOn(&c, a.neck.0 - half, y, fit, map, strap: n == .bowtie ? nil : n.pendant.strap) } else { c.sprite(a.neck.0 - half, y, fit, map) }
}

/// Its neckwear asleep, its chin on the floor: only the side of it shows, coming round behind its cheek.
func drawPuffAsleepNeck(_ c: inout Canvas, _ n: Neckwear, _ fx: Int, _ fy: Int) {
    guard n != .none else { return }
    let (col, shade) = n == .scarf ? (.scarf, .berryDark) : puffStrap(n), full = n == .scarf || n == .bandana || n == .spiked ? 1 : 0
    for (i, x) in [-2, -2, -2, -1, 0, 2].enumerated() {
        for k in 0...(1 + full) where [Col.body.rawValue, Col.bodyShade.rawValue].contains(c.get(fx + x - k, fy + 4 + i)) {
            c.set(fx + x - k, fy + 4 + i, n == .bandana && k == 1 && i % 2 == 1 ? .white : k == 0 ? shade : col)
        }
    }
    if n == .spiked { for i in [0, 4] { steelSpike(&c, fx - 5 + i / 2, fy + 4 + i, -1, 0) } }
}

/// Its neckwear with its head down in the grass, drawn before the head so nothing covers its mouth: a band close behind
/// its cheek, from under its ear down to its throat, and whatever hangs from it hanging there by its front leg. `hx`,
/// `top`: the top left of its head's picture; `down`: how many rows the head is lowered (7 all the way).
func drawPuffGrazeNeck(_ c: inout Canvas, _ n: Neckwear, _ hx: Int, _ top: Int, down: Int) {
    let floor = c.h - 3
    let (col, shade) = n == .scarf ? (.scarf, .berryDark) : puffStrap(n), wide = n == .scarf || n == .bandana || n == .spiked ? 3 : 2
    for (i, x) in [0, 1, 1, 1, 3].enumerated() {              // (one cell off its head, where the line round it goes)
        for k in 0..<wide where top + 9 + i <= floor { c.set(hx + x - k, top + 9 + i, k == 0 ? shade : col) }
    }
    if n == .spiked { for i in [0, 4] where top + 9 + i < floor { steelSpike(&c, hx - 2 + i / 2, top + 9 + i, -1, 0) }; return }
    let up = 7 - min(7, down), x = hx + 1 + up                // coming up, it swings back round to under its chin
    func hang(_ rows: [String], _ map: [Character: Col], strap: Col?) {
        pinOn(&c, x - (rows.map(\.count).max() ?? 0) / 2, min(top + 11 + up, floor - rows.count + 1), rows, map, strap: strap)
    }
    switch n {
    case .none: break
    case .scarf: hang(["RRRR", "RRRR", "RSR.", "RSR.", "d.d."], ["R": .scarf, "S": .scarfStripe, "d": .berryDark], strap: .scarf)
    case .bowtie: hang(sideBow, bowMap, strap: nil)
    default:
        guard let (rows, map, _) = puffSideNecks[n] else { return }
        hang(rows, map, strap: n == .bandana ? .bandana : n.pendant.strap)
    }
}

/// Its nightcap, asleep: snug on its wool, the tip flopping down beside its face. It has its own line (K) and a shadow under
/// the cuff (s) where it lies on the wool, or the white would melt into it.
private let puffNightcap = [
    "......NNNNNN.........",
    "....NNNNNNNNNN.......",
    "...nnnnnnnnnnnnn.....",
    "..NNNNNNNNNNNNNNN....",
    "..nnnnnnnnnnnnKnnn...",
    ".WWWWWWWWWWWWWWKNNN..",
    ".WWWWWWWWWWWWWWKNNN..",
    "..ssssssssssss.KWWK..",
    "..............KWWWWK.",
    "..............KWWWWK.",
    "...............KWWK..",
]

func drawPuffNightcap(_ c: inout Canvas, _ a: Anchors) {
    c.sprite(a.headX - 7, a.headTop - 2, puffNightcap, ["N": .cap, "n": .capShade, "W": .capTrim, "s": .bodyShade, "K": .outline])
}
