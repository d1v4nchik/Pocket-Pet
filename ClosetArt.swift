import Cocoa

// The closet's own drawings of things that are only a few pixels when a pet wears them, or lie flat on it: drawn big enough to
// tell what they are, at the same size as the rest. At most 15 wide and 13 tall with their outline, which fits every tile.

/// A hat, a pair of glasses or something for the neck by itself; nil where the worn one is clear enough (or there's nothing).
func closetPicture(_ o: Outfit) -> Canvas? {
    let art: (rows: [String], map: [Character: Col])
    switch (o.hat, o.glasses, o.neck) {
    case (.bow, _, _):
        art = ([".PPP...PPP.", "PPPPP.PPPPP", "PPPPDDDPPPP", "PPPPDDDPPPP", "PPPPDDDPPPP", "PPPPP.PPPPP", ".PPP...PPP."], ["P": .bowPink, "D": .bowDark])
    case (.flower, _, _):
        art = (["..PP.PP..", ".PPPPPPP.", "PPPPpPPPP", "PPPYYYPPP", ".PpYYYpP.", "PPPYYYPPP", "PPPPpPPPP", ".PPPPPPP.", "..PP.PP.."],
               ["P": .petal, "p": .bowPink, "Y": .popYellow])
    case (.crown, _, _):
        art = (["G....G....G", "GG..GGG..GG", "GGG.GGG.GGG", "GGGGGGGGGGG", "GGRGGRGGRGG", "GGGGGGGGGGG", "DDDDDDDDDDD"], ["G": .gold, "R": .ruby, "D": .cheeseDark])
    case (.topHat, _, _):
        art = (["...HHHHHHH...", "...HHHHHsH...", "...HHHHHsH...", "...HHHHHsH...", "...HHHHHsH...", "...RRRRRRR...", "...RRRRRRR...", "HHHHHHHHHHHHH", ".HHHHHHHHHHH."],
               ["H": .hatBlack, "s": .hatShine, "R": .hatBand])
    case (.party, _, _):
        art = (["....Y....", "...YYY...", "....P....", "...PPB...", "...PBB...", "..PBBPP..", "..BBPPP..", ".BBPPPBB.", ".BPPPBBP.", "PPPBBBPPP", "WWWWWWWWW"],
               ["Y": .star, "P": .partyPink, "B": .partyBlue, "W": .page])
    case (.witch, _, _):
        art = (["..WWW........", "...WWWW......", "....WWWW.....", "....WWWWW....", "...WWWWWW....", "...WWWWWWW...", "...OOOGOOO...", "WWWWWWWWWWWWW", ".WWWWWWWWWWW."],
               ["W": .witch, "O": .witchBand, "G": .gold])
    case (.cowboy, _, _):
        art = (["...CCC.CCC...", "...CCCCCCC...", "...CCCCCCC...", "...CCCCCCC...", "CC.DDDDDDD.CC", "CCCCCCCCCCCCC", ".CCCCCCCCCCC.", "...CCCCCCC..."], ["C": .cowboy, "D": .cowboyDark])
    case (.beret, _, _): art = (["......R.....", "...RRRRRRR..", ".RRlRRRRRRR.", "RRlRRRRRRRRR", "RRRRRRRRRRRR", "..dddddddd.."], ["R": .berry, "l": .berryLight, "d": .berryDark])
    case (.blueBeret, _, _): art = (["......R.....", "...RRRRRRR..", ".RRlRRRRRRR.", "RRlRRRRRRRRR", "RRRRRRRRRRRR", "..dddddddd.."], ["R": .snowCloth, "l": .bandana, "d": .snowClothDark])
    case (.ballcap, _, _): art = (["....BBBB....", "..BBBBBBB...", ".BBlBWWBBB..", ".BlBBWWBBB..", ".BBBBBBBBB..", ".ddddddddddd"], ["B": .snowCloth, "l": .snowClothLight, "W": .page, "d": .snowClothDark])
    case (.chef, _, _): art = (["..WWW.WWW..", ".WWWWWWWWW.", "WWWWWWWWWWW", "WWWSWWWSWWW", ".WWSWWWSWW.", "..WWWWWWW..", "..SSSSSSS.."], ["W": .white, "S": .hemShade])
    case (.garland, _, _): art = ([".P...Y...P.", "PyP.YoY.PyP", "GPGGGYGGGPG", ".GG.GGG.GG."], ["P": .bowPink, "y": .popYellow, "Y": .popYellow, "o": .witchBand, "G": .leaf])
    case (.straw, _, _): art = (["....SSSSS....", "...SSsSSSs...", "...SsSSsSS...", "...RRRRRRR...", "SSsSSSsSSSsSS", ".sSSsSSSsSSs."], ["S": .bread, "s": .crust, "R": .heart])
    case (.santa, _, _): return hangingCap { _, _ in .hatBand }
    case (_, .shades, _):
        art = (["LLLLLLLLLLLLL", "lWllll.lWllll", "Wlllll.Wlllll", ".mmmm...mmmm."], ["L": .hatBlack, "l": .nightCloth, "m": .nightClothLight, "W": .fishLight])
    case (_, .hearts, _):
        art = ([".PP.PP.PP.PP.", "PWPPPPFPWPPPP", "PPPPPP.PPPPPP", ".PPPP...PPPP.", "..PP.....PP.."], ["P": .lensPink, "W": .page, "F": .bowDark])
    case (_, .round, _):
        art = ([".FFFF...FFFF.", "FgWggF.FgWggF", "FWgggFFFWgggF", "FggggF.FggggF", "FgggGF.FgggGF", ".FFFF...FFFF."],
               ["F": .phones, "g": .glass, "W": .white, "G": .glassEdge])
    case (_, _, .scarf):
        art = (["..SSSSSSS..", ".SSSSSSSSS.", "SSS.....SSS", "SSSS...SSSS", ".SSSSSSSSS.", "..dddSSSS..", ".....SSSS..", ".....WWWW..", ".....SSSS..", ".....WWWW..", ".....S.SS.."],
               ["S": .scarf, "d": .berryDark, "W": .scarfStripe])
    case (_, _, .bowtie):
        art = (["RR.......RR", "RRRR...RRRR", "RRRRDDDRRRR", "RRRRDDDRRRR", "RRRRDDDRRRR", "RRRR...RRRR", "RR.......RR"], ["R": .ruby, "D": .berryDark])
    case (_, _, .spiked):
        art = ([".W...W...W.", ".L.KKKKK.L.", ".KKK...KKK.", "KK.......KK", "KK.......KK", "WLK.....KLW", ".KKKK.KKKK.", ".W.KKKKK.W.", "...LWLWL...", "....L.L...."],
               ["K": .hatBlack, "L": .lapLight, "W": .page])
    case (_, _, .bell):
        art = (["..CCCCCCC..", ".CC.....CC.", "CC.......CC", "CC.......CC", ".CC.....CC.", "..CCCGCCC..", "....GGG....", "...GWGGG...", "...GGGGG...", "...GGKGG...", "....GKG...."],
               ["C": .collar, "G": .gold, "W": .white, "K": .outline])
    case (_, _, .bandana):
        art = (["BB.........BB", "BBBBBBBBBBBBB", ".BWBBBWBBBWB.", "..BBBBBBBBB..", "...BBWBWBB...", "....BBBBB....", ".....BWB.....", "......B......"], ["B": .bandana, "W": .white])
    case (.sunflower, _, _):
        art = (["..PP.PP..", ".PPPPPPP.", "PPPPpPPPP", "PPPYYYPPP", ".PpYYYpP.", "PPPYYYPPP", "PPPPpPPPP", ".PPPPPPP.", "..PP.PP.."],
               ["P": .popYellow, "p": .cheeseDark, "Y": .choc])
    case (.pinkCowboy, _, _):
        art = (["...CCC.CCC...", "...CCCCCCC...", "...CCCCCCC...", "...CCCCCCC...", "CC.DDDDDDD.CC", "CCCCCCCCCCCCC", ".CCCCCCCCCCC.", "...CCCCCCC..."], ["C": .bowPink, "D": .bowDark])
    case (_, .gold, _):
        art = ([".FFFF...FFFF.", "FgWggF.FgWggF", "FWgggFFFWgggF", "FggggF.FggggF", "FgggGF.FgggGF", ".FFFF...FFFF."],
               ["F": .gold, "g": .glass, "W": .white, "G": .glassEdge])
    case (_, .violet, _):
        art = ([".PP.PP.PP.PP.", "PWPPPPFPWPPPP", "PPPPPP.PPPPPP", ".PPPP...PPPP.", "..PP.....PP.."], ["P": .note, "W": .page, "F": .witch])
    case (_, .threeD, _):
        art = (["WWWWWWWWWWWWW", "WRRRRWWWBBBBW", "WRRRRWWWBBBBW", "WRRRRW.WBBBBW", "WWWWW...WWWWW"], ["W": .page, "R": .popRed, "B": .partyBlue])
    case (_, _, .candyScarf):
        art = (["..PPWWPPW..", ".PPWWPPWWP.", "PPP.....PPP", "PPWW...WWPP", ".PWWPPWWPP.", "..dddPPPP..", ".....WWWW..", ".....PPPP..", ".....WWWW..", ".....PPPP..", ".....W.WW.."],
               ["P": .partyPink, "W": .petal, "d": .yarnDark])
    case (_, _, .blueScarf), (_, _, .yellowScarf), (_, _, .orangeScarf):
        art = (["..SSSSSSS..", ".SSSSSSSSS.", "SSS.....SSS", "SSSS...SSSS", ".SSSSSSSSS.", "..dddSSSS..", ".....SSSS..", ".....WWWW..", ".....SSSS..", ".....WWWW..", ".....S.SS.."],
               o.neck == .blueScarf ? ["S": .bandana, "d": .snowClothDark, "W": .scarfStripe]
               : o.neck == .yellowScarf ? ["S": .popYellow, "d": .cheeseDark, "W": .scarfStripe] : ["S": .bfA, "d": .beakDark, "W": .bfA])
    case (_, _, .locket):
        art = (["..GGGGGGG..", ".G.......G.", "G.........G", "G.........G", ".G.......G.", "..GGG.GGG..", "...HH.HH...", "..HWHHHHH..", "...HHHHH...", "....HHH....", ".....H....."], ["G": .gold, "H": .heart, "W": .page])
    case (_, _, .tie):
        art = (["..BBBBB..", "...BbB...", "....B....", "...BBB...", "...YBB...", "..BBYBB..", "..BBBYB..", "..YBBBB..", ".BBYBBBB.", "..BBYBB..", "...BBB..."], ["B": .snowCloth, "b": .snowClothDark, "Y": .popYellow])
    case (_, _, .medal):
        art = (["RRW...WRR", ".RRW.WRR.", "..RRWRR..", "...RRR...", "..GGGGG..", ".GGWGGGG.", ".GWGGGDG.", ".GGGGGDG.", "..GGDDG..", "...GGG..."], ["R": .heart, "W": .page, "G": .gold, "D": .cheeseDark])
    case (_, _, .sailor):
        art = (["BB.......BB", "BWBB...BBWB", "BBWBBBBBWBB", ".BBWBBBWBB.", "..BBWRWBB..", "...RRRRR...", "..RR.R.RR..", ".....R....."], ["B": .snowCloth, "W": .page, "R": .heart])
    default: return nil
    }
    var c = Canvas(17, 15)
    c.sprite(2, 2, art.rows, art.map)
    c.outline()
    return c.trimmed(0)
}

/// A nightcap standing up with its tip hanging down on one side, in the cloth of each.
func nightcapPicture(_ s: Nightcap) -> Canvas { hangingCap(s.cloth) }

private func hangingCap(_ cloth: (Int, Int) -> Col) -> Canvas {
    let rows = [".......CCC...", ".....CCCCCC..", "....CCCCCCCC.", "...CCCCCC.CC.", "..CCCCCC..WW.", ".CCCCCCC.WWWW", ".CCCCCCC.WWWW", ".CCCCCCCC.WW.", "WWWWWWWWWW...", "WWWWWWWWWW..."]
    var c = Canvas(17, 14)
    for (y, row) in rows.enumerated() { for (x, ch) in row.enumerated() where ch != "." { c.set(x + 2, y + 2, ch == "C" ? cloth(x, y) : .capTrim) } }
    c.outline()
    return c.trimmed(0)
}

/// A folded blanket with a fringe.
func blanketPicture(_ b: Blanket) -> Canvas {
    let w = 13, h = 9
    var c = Canvas(w + 4, h + 5)
    for y in 0..<h { for x in 0..<w where !(y == 0 && (x == 0 || x == w - 1)) { c.set(x + 2, y + 2, y == 5 ? b.cloth.dark : b.weave(x + (b == .plaid ? 3 : 0), y < 5 ? y + 1 : y)) } }
    for x in stride(from: 0, to: w, by: 2) { c.set(x + 2, h + 2, .hem) }
    c.outline()
    return c.trimmed(0)
}
