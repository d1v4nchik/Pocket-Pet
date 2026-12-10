import Foundation


// Puff's own outfits, fitted to its big woolly head: hats sat snugly down in the wool, neckwear sized to its woolly neck,
// and a big floppy nightcap.

private let wool: [Character: Col] = ["w": .body, "c": .bodyShade, "o": .outline]
private func m(_ extra: [Character: Col]) -> [Character: Col] { wool.merging(extra) { a, _ in a } }

/// Each hat: its rows and colours, and the row of the head (from the top of the wool) its bottom row sits on.
private let puffHats: [Hat: ([String], [Character: Col], Int)] = [
    .santa: ([
        ".....RRRRRR........",
        "...RRRRRRRRRR......",
        "..RRRRRRRRRRRR.....",
        ".RRRRRRRRRRRRRR....",
        "RRRRRRRRRRRRRRRR...",
        "RRWWRRRRRRRRRRRRR..",
        ".WWWWRRRRRRRRRRRR..",
        ".WWWWWWWWWWWWWWWWW.",
        "..WWcWWcWWcWWcWWcW.",
    ], m(["R": .hatBand, "W": .white]), 3),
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

/// Slants a picture over: each row `k` cells further right per row up from the bottom (negative: to the left).
private func shear(_ rows: [String], _ k: Double) -> [String] {
    let n = rows.count, w = rows.map(\.count).max() ?? 0
    let shifts = (0..<n).map { Int((Double(n - 1 - $0) * k).rounded()) }
    let lo = min(0, shifts.min() ?? 0), hi = max(0, shifts.max() ?? 0)
    return rows.enumerated().map { i, r in
        String(repeating: ".", count: shifts[i] - lo) + r.padding(toLength: w, withPad: ".", startingAt: 0) + String(repeating: ".", count: hi - shifts[i])
    }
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
    default: break
    }
    if tip {
        rows = shear(rows, -0.8); w = rows.map(\.count).max() ?? 0
        x0 = hx - 9 - w / 2; y0 = top + 8 - rows.count
    }
    c.sprite(x0, y0, rows, map)
}

private let puffNecks: [Neckwear: ([String], [Character: Col], Int)] = [
    .scarf: ([
        "RRRRRRRRRRRRR",
        "RSRRSRRSRRSRR",
        "..RR.........",
        "..RS.........",
        "..RR.........",
        "..R.R........",
    ], m(["R": .scarf, "S": .scarfStripe]), 6),
    .bowtie: ([
        "XX...XX",
        "XXX.XXX",
        "XXXDXXX",
        "XXX.XXX",
        "XX...XX",
    ], m(["X": .ruby, "D": .bowDark]), 3),
    .bell: ([
        "LLLLLLLLLLL",
        "....GGG....",
        "...GGGGG...",
        "...GGGGG...",
        "...GGoGG...",
    ], m(["L": .collar, "G": .gold]), 5),
    .bandana: ([
        "BBBBBBBBBBB",
        ".BBWBBBBWB.",
        "..BBBBBBB..",
        "...BBWBB...",
        "....BBB....",
        ".....B.....",
    ], m(["B": .bandana, "W": .white]), 5),
]

func drawPuffNeck(_ c: inout Canvas, _ n: Neckwear, _ a: Anchors) {
    guard let (rows, map, half) = puffNecks[n] else { return }
    c.sprite(a.neck.0 - half, a.neck.1, rows, map)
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
