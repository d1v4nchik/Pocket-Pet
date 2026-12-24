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
    .witch: ([
        "KK...............",
        ".KK..............",
        "..KKK............",
        "...KKKK..........",
        "....KKKKK........",
        ".....KKKKK.......",
        ".....KKKKKK......",
        "....KKKKKKKK.....",
        "....PPPPPPPP.....",
        "KKKKKKKKKKKKKKKKK",
    ], m(["K": .witch, "P": .witchBand]), 3),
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
]

/// Its Santa hat with Pip up on its head: slipped off the back, the cuff caught on the wool, the cone and its pom
/// hanging down behind its ear.
private let puffSantaTipped = [
    "......hRRRWW.",
    "....hRRRRWWWW",
    "...hRRRRWWWWg",
    "..hRRRRRWWWg.",
    "..RRRRRWWWg..",
    ".RRRRr.WWg...",
    ".RRRr........",
    ".RRr.........",
    ".WWW.........",
    "WWWWW........",
    "WWWWg........",
    ".WWg.........",
]

/// The same for the hats with a brim: tipped off sideways, the brim against its wool.
private let puffTipped: [Hat: [String]] = [
    .santa: puffSantaTipped,
    .witch: [
        "......KKPPKK",
        ".....KKPPKK.",
        "....KKPPKK..",
        "...KKKPKK...",
        "..KKKK.KK...",
        "..KKK...K...",
        ".KKK........",
        ".KK.........",
        "KK..........",
        "K...........",
    ],
    .topHat: [
        ".....KKRR.KK",
        "...KKKKRRKK.",
        ".KKKKKRRKK..",
        "KKKKKRRKK...",
        "HKKKRRKK....",
        ".HKKRKK.....",
        "..HKKK......",
        "...KK.......",
    ],
    .cowboy: [
        ".....CCDDCCC",
        "...CCCDDCCC.",
        "..CCCDDCCC..",
        ".CCCDDCCC...",
        ".CCDDCCC....",
        "..CDCCC.....",
        "..CCCC......",
        ".CCC........",
    ],
]

/// A picture turned a quarter turn to the left, its bottom row ending up on the right.
private func quarterTurn(_ rows: [String]) -> [String] {
    let g = rows.map(Array.init), w = g.map(\.count).max() ?? 0
    return (0..<w).reversed().map { x in String(g.map { x < $0.count ? $0[x] : "." }) }
}

/// Its hat, sat down in the wool. `tip`: Pip has climbed up and knocked it askew, so it hangs tipped by the side of its head.
func drawPuffHat(_ c: inout Canvas, _ h: Hat, _ a: Anchors, tip: Bool) {
    guard var (rows, map, base) = puffHats[h] else { return }
    let hx = a.headX, top = a.headTop
    var w = rows.map(\.count).max() ?? 0
    var x0 = hx - w / 2, y0 = top + base - (rows.count - 1)
    switch h {
    case .bow: x0 = hx + 2; y0 = top - 2
    case .flower: x0 = hx - 9; y0 = top
    case .santa: x0 = hx - 11
    default: break
    }
    if tip {
        switch h {
        case .santa, .witch, .topHat, .cowboy: rows = puffTipped[h] ?? rows; x0 = hx - 15; y0 = top + 2
        case .bow, .flower: x0 = hx - 11; y0 = top + 3                                    // slid down the side, clear of Pip
        default:                                                                          // on its side, hung off the back
            rows = quarterTurn(rows); w = rows.map(\.count).max() ?? 0
            x0 = hx - 7 - w; y0 = top + 3
        }
    }
    c.sprite(x0, y0, rows, map)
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
        "..GGGGG..",
        "..GGGGG..",
        "..GGoGG..",
    ], m(["L": .collar, "G": .gold]), 4),
    .bandana: ([
        "BBBBBBBBBBB",
        ".BWBBBBBWB.",
        "..BBBWBBB..",
        "...BBBBB...",
        "....BWB....",
        ".....B.....",
    ], m(["B": .bandana, "W": .white]), 5),
]

private let puffSideNecks: [Neckwear: ([String], [Character: Col], Int)] = [
    .scarf: ([
        "RRRRRRRR",
        "RRRRRRRR",
        "ddRRRddd",
        "..RSR...",
        "..RSR...",
        "..d.d...",
    ], m(["R": .scarf, "S": .scarfStripe, "d": .berryDark]), 5),
    .bowtie: ([
        "XX...XX",
        "XXXDXXX",
        "XXXDXXX",
        "XX...XX",
    ], m(["X": .ruby, "D": .bowDark]), 2),
    .bell: ([
        "LLLLLLL",
        "..GGG..",
        ".GGGGG.",
        ".GGGGG.",
        ".GGoGG.",
    ], m(["L": .collar, "G": .gold]), 3),
    .bandana: ([
        "BBBBBBBBB",
        ".BWBBBWB.",
        "..BBBBB..",
        "...BWB...",
        "....B....",
    ], m(["B": .bandana, "W": .white]), 4),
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
/// under its chin. (dx, dy) from the neck point; facing you the other side mirrors this one.
private let puffFrontStrap = [(-7, -3), (-7, -2), (-6, -1), (-5, 0), (-4, 0), (-3, 1), (-2, 1), (-1, 1), (0, 1)]
private let puffSideStrap = [(-6, -6), (-5, -5), (-5, -4), (-5, -3), (-4, -2), (-3, -1), (-2, -1), (-1, 0), (0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0)]

func drawPuffNeck(_ c: inout Canvas, _ n: Neckwear, _ a: Anchors) {
    guard a.neck.0 >= 0 else { return }
    if n != .scarf {
        let (col, thick): (Col, Int) = n == .bowtie ? (.ruby, 1) : n == .bell ? (.collar, 1) : (.bandana, 2)
        for (dx, dy) in a.upright ? puffFrontStrap + puffFrontStrap.map({ (-$0.0, $0.1) }) : puffSideStrap {
            for k in 0..<thick where a.neck.1 + dy + k <= c.h - 3 { c.set(a.neck.0 + dx, a.neck.1 + dy + k, col) }
        }
    }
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
    guard let (rows, map, half) = (a.upright ? puffNecks : puffSideNecks)[n] else { return }
    let y = a.neck.1 - (a.upright && n == .bell ? 1 : 0)
    var fit = Array(rows.prefix(max(0, lowest - y + 1)))
    // cut short by the floor, the bell or the bandana would only show a sliver of itself: just the collar band, then
    if fit.count < rows.count && (n == .bell || n == .bandana) { fit = Array(fit.prefix(1)) }
    c.sprite(a.neck.0 - half, y, fit, map)
}

/// Its nightcap: big and striped, the tip flopped over to one side with its bobble hanging by its cheek.
private let puffCapA = [
    "......NNNNN...........",
    "....NNNNNNNNN.........",
    "...nnnnnnnnnnnn.......",
    "...NNNNNNNNNNNNNN.....",
    "..NNNNNNNNNNNNNNNNNN..",
    "..nnnnnnnnnnnnnnnnNNN.",
    "..NNNNNNNNNNNNNNN..NNN",
    "..WWWWWWWWWWWWWWW...NN",
    "..WcWWcWWcWWcWWcW..WWW",
    "..................WWWW",
    "...................WW.",
]

func drawPuffNightcap(_ c: inout Canvas, _ a: Anchors) {
    let t = Array(puffCapA[7])                                  // the trim: centred on its head
    let l = t.firstIndex(of: "W")!, r = t[l...].firstIndex { $0 != "W" }! - 1
    c.sprite(a.headX - (l + r) / 2, a.headTop + 3 - 7, puffCapA, m(["N": .cap, "n": .zzz, "W": .white]))
}
