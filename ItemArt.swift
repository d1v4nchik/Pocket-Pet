// Snack, toy and butterfly sprites.

import Cocoa

enum ItemKind: String { case fish, bone, milk, bread, cheese, berry, sausage, cookie, ball, yarn, butterfly, bamboo, leaves,
    drumstick, sushi, shrimp, egg, steak, peas, lettuce, nut, banana, carrot, dandelion, grapes, apple, mango, watermelon,
    squid, crab, peanut, clover,
    turkey, gingerbread, cupcake, pomegranate, dumpling, tangerine, heartCookie, rose, shamrockCookie, luckyClover,
    gujiya, laddu, easterEgg, crossBun, candy, pumpkin, latke, jellyDonut }

private let sprites: [ItemKind: ([String], [Character: Col])] = [
    .fish: ([
        "....DDD......",
        "..DDDDDD...tt",
        ".fffLLfff.ttt",
        "ffkDffffffft.",
        "DffDfDffffft.",
        ".LLLLLLLL.ttt",
        "..LLLLLL...tt",
    ], ["D": .fishDark, "f": .fish, "L": .fishLight, "k": .outline, "t": .fishDark]),
    .bamboo: ([                // a length of bamboo with a sprig of leaves, a red panda's favourite
        ".........ll..",
        ".......llL...",
        "......lL.....",
        ".hhhhNhhhhNh.",
        "bbbbbNbbbbNbb",
        ".ddddNddddNd.",
    ], ["l": .leaf, "L": .leafDark, "h": .bambooLight, "b": .bamboo, "d": .bambooDark, "N": .bambooDark]),
    .leaves: ([                // a sprig of acacia, a giraffe's favourite
        "...gg...gg...",
        "..gGg..gGg.gg",
        "gg.ggb.gg.gGg",
        "gGgbbbbbbbbg.",
        ".ggb.gg..gg..",
        "....gGg.gGg..",
        "....gg..gg...",
    ], ["g": .leaf, "G": .leafDark, "b": .handle]),
    .bone: ([
        ".HH......HW.",
        "HWWW....WWWS",
        ".WWHHHHHHWS.",
        ".SWWWWWWWWS.",
        "WWWS....SWSS",
        ".SS......SS.",
    ], ["W": .bone, "S": .boneShade, "H": .boneLight]),
    .milk: ([
        "..SSSS..",
        ".SMMMMS.",
        "SMMMMMMS",
        "MMMMMMMM",
        "MBBBBBBM",
        "MBWWWWBM",
        "MBBBBBBM",
        "MMMMMMMM",
        "MMMMMMMS",
        "SSSSSSSS",
    ], ["S": .milkShade, "M": .milk, "B": .milkBlue, "W": .white]),
    .bread: ([
        "...CCCCCC...",
        ".CCLCCLCCLC.",
        "CCcCCcCCcCCC",
        "CCCCCCCCCCCC",
        "CBBBBBBBBBBC",
        "DDDDDDDDDDDD",
    ], ["C": .crust, "c": .crustDark, "L": .bread, "B": .bread, "D": .crustDark]),
    .cheese: ([
        "......YY..",
        "....YYLYY.",
        "..YYLLYYYY",
        "YYYYYYYYYY",
        "YhYYYYYhYY",
        "YYYYhYYYYY",
        "DDDDDDDDDD",
    ], ["Y": .cheese, "L": .cheeseLight, "h": .cheeseDark, "D": .cheeseDark]),
    .berry: ([
        ".g.g.g.",
        "..GgG..",
        ".rLrrr.",
        "rLyrryr",
        "rrrrrrr",
        ".ryrrD.",
        "..rrD..",
        "...D...",
    ], ["g": .leaf, "G": .leafDark, "r": .berry, "L": .berryLight, "y": .seed, "D": .berryDark]),
    .sausage: ([
        ".SSSSSSSSS.",
        "SLLLLLLLLLS",
        "SSSSSSSSSSS",
        "DSSSSSSSSSD",
        ".DDDDDDDDD.",
    ], ["S": .sausage, "L": .sausageLight, "D": .sausageDark]),
    .cookie: ([
        "...cccc...",
        ".cLLccccc.",
        ".cLkkcccc.",
        "cLcccccckc",
        "cckccccccc",
        "ccccckcccD",
        "ccccccccKD",
        ".cckkcccD.",
        ".ccccckDD.",
        "...cDDD...",
    ], ["c": .cookie, "L": .bread, "k": .choc, "K": .choc, "D": .cookieDark]),
]

/// Each pet's own menu (Species.foods).
private let ownFoods: [ItemKind: ([String], [Character: Col])] = [
    .drumstick: ([
        ".....mmmm..",
        "....mLLmmm.",
        "...mLmmmmmm",
        "...mmmmmmmd",
        "...mmmmmmmd",
        "....mmmmmd.",
        "...Wmmddd..",
        "W.WW.......",
        "WWW........",
        ".WW........",
    ], ["m": .crust, "L": .bread, "d": .crustDark, "W": .bone]),
    .sushi: ([                 // salmon on rice, tied with a strip of seaweed
        "...ssnnss...",
        ".sLssnnLssL.",
        "sLsssnnssLss",
        "ssssdnnsLssd",
        "WWWWWnnWWWWW",
        "WWwWWnnWWwWW",
        "WWWWWnnWWWWw",
        ".wwwwnnwwww.",
    ], ["s": .beak, "L": .popCream, "d": .beakDark, "n": .lapDark, "W": .white, "w": .milkShade]),
    .shrimp: ([
        "...ppppp...",
        ".ppLpdpppp.",
        "ppkppdppppp",
        "ppppp..dppp",
        "........ddd",
        ".......pppp",
        "..t...dppp.",
        ".ttppdppp..",
        "tttppdpp...",
        ".tt........",
    ], ["p": .santaLight, "L": .popCream, "d": .santaDark, "k": .outline, "t": .santaDark]),
    .egg: ([
        "...ww...",
        "..wwww..",
        ".wLwwww.",
        ".wLwwww.",
        "wLwwwwww",
        "wwwwwwws",
        "wwwwwwws",
        "wwwwwwss",
        ".wwwwss.",
        "..ssss..",
    ], ["w": .bread, "L": .white, "s": .knitClothLight]),
    .steak: ([
        "..ffffff...",
        ".frrrrrrff.",
        "frrWWWrrrrf",
        "frWWWrrrrrf",
        "frrWrrLrrrf",
        ".frrrrrLrrf",
        "..ffrrrrrrf",
        "...dffrrrfd",
        ".....dfffd.",
    ], ["f": .bone, "r": .berry, "W": .white, "L": .berryLight, "d": .boneShade]),
    .peas: ([                  // an open pod
        "..........gs",
        ".......ggg..",
        ".....gggPPg.",
        "...ggPPGLPg.",
        ".ggPPGLPGgg.",
        "ggGLPGPPggg.",
        "gPPGPPgggg..",
        "gLPgggggG...",
        "gPPggGGG....",
        ".gGGG.......",
    ], ["g": .leaf, "G": .leafDark, "P": .bambooLight, "L": .popCream, "s": .handle]),
    .lettuce: ([
        "...lgg.ggl...",
        "..ggggLgggg..",
        ".lggGgLgGggl.",
        "gggggGLGggggg",
        "gGgggLLLgggGg",
        "ggGggGLGggGgg",
        ".gggGgLgGggg.",
        "..gggGLGggg..",
        "...gggLggg...",
        ".....LLL.....",
    ], ["g": .leaf, "l": .bambooLight, "G": .leafDark, "L": .popCream]),
    .nut: ([                   // a hazelnut
        "....cc....",
        "..cccccc..",
        ".cLLcccDc.",
        "cLLccccDcD",
        "cLccccccDD",
        "ccccccccDD",
        "ccBBBBBBcD",
        ".BBBBBBBb.",
        "..BBBBbb..",
        "....bb....",
    ], ["c": .cookie, "L": .bread, "D": .cookieDark, "B": .bread, "b": .crustDark]),
    .banana: ([
        ".........kk",
        ".........yy",
        "........Lyy",
        "........Lyy",
        ".......Lyyd",
        "......Lyyyd",
        "k...LLyyyd.",
        "yyyyyyyydd.",
        ".yyyyyydd..",
        "...dddd....",
    ], ["y": .sun, "L": .cheeseLight, "d": .sunDark, "k": .handle]),
    .carrot: ([
        "......g.g..",
        ".......gg.g",
        "......gGgg.",
        "....ooGggg.",
        "...oLoo.G..",
        "..oLoood...",
        "..ooddo....",
        ".oooood....",
        ".odood.....",
        "oooo.......",
        "oo.........",
    ], ["o": .beak, "L": .bread, "d": .beakDark, "g": .leaf, "G": .leafDark]),
    .dandelion: ([
        "...y.y.y...",
        "..yyyyyyy..",
        ".yyLyLyLyy.",
        "..yLLLLLy..",
        ".yyyLLLyyy.",
        "..yydydyy..",
        "...ydydy...",
        ".....g.....",
        "gg...g..gg.",
        ".ggg.gggg..",
        "...ggGg....",
    ], ["y": .sun, "L": .cheeseLight, "d": .sunDark, "g": .leaf, "G": .leafDark]),
    .grapes: ([
        "....sgg....",
        "....sggg...",
        ".vvvsvvvvv.",
        "vLvdvLvdvLv",
        "vvvdvvvdvvv",
        ".ddvvvdvvd.",
        "..vvLvdvLv.",
        "...ddvvvd..",
        "....vLvd...",
        "....vvv....",
        ".....d.....",
    ], ["v": .witch, "L": .witchLight, "d": .witchDark, "s": .handle, "g": .leaf]),
    .apple: ([
        ".....sgg..",
        ".....sg...",
        ".rrrrsrrr.",
        "rrLrrrrrrr",
        "rLLrrrrrrr",
        "rLrrrrrrrd",
        "rrrrrrrrrd",
        ".rrrrrrrd.",
        ".rrrrrrdd.",
        "..rrddrd..",
    ], ["r": .berry, "L": .berryLight, "d": .berryDark, "s": .handle, "g": .leaf]),
    .mango: ([
        ".......sgg..",
        "....oooosgg.",
        "..ooooooor..",
        ".oyyooooorr.",
        "oyLyyoooorr.",
        "yyLyyoooorr.",
        "yyyyyooorrr.",
        ".yyyyoorrr..",
        "..yyyooro...",
        "....ooo.....",
    ], ["o": .beak, "y": .sun, "L": .cheeseLight, "r": .santaLight, "s": .handle, "g": .leaf]),
    .watermelon: ([
        "......r.....",
        ".....rrr....",
        ".....rLr....",
        "....rrrrr...",
        "...rkrrkrr..",
        "...rrrrrrr..",
        "..rrrkrrrrr.",
        ".rkrrrrrkrr.",
        "WWWWWWWWWWWW",
        "GGgGGgGGgGGg",
        ".GGGGGGGGGG.",
    ], ["r": .berry, "L": .berryLight, "k": .outline, "W": .bambooLight, "G": .leafDark, "g": .leaf]),
    .squid: ([
        "....pp....",
        "...pLpp...",
        "..pLpppp..",
        "pppLpppppp",
        ".ppppppdp.",
        "..pppppd..",
        "..pkppkd..",
        "..pppppd..",
        ".pp.pp.pp.",
        ".p..pd..p.",
        "pp.pd..pp.",
    ], ["p": .yarn, "L": .yarnLight, "d": .yarnDark, "k": .outline]),
    .crab: ([
        "r.r......r.r",
        "rrr.W..W.rrr",
        ".r..k..k..r.",
        ".r.rrrrrr.r.",
        ".rrrLLrrrrr.",
        "..rLrrrrrr..",
        "..rrrrrrrd..",
        ".r.rdddd.r..",
        "r.r......r.r",
    ], ["r": .popRed, "L": .berryLight, "d": .berryDark, "W": .white, "k": .outline]),
    .peanut: ([                // in its shell
        ".......ccc.",
        "......cLcdc",
        "......LcccD",
        "......cdccD",
        "....cccccD.",
        "..cccdcDD..",
        ".cLcccc....",
        "cLcdccD....",
        "cccccdD....",
        "cdcccD.....",
        ".cDDD......",
    ], ["c": .knitClothLight, "L": .popCream, "d": .cookieDark, "D": .cookieDark]),
    .clover: ([
        "...gg.gg...",
        "..gggggLg..",
        "..ggLgLgg..",
        "gg.ggLgg.gg",
        "ggggGgGgggg",
        "gLLggGggLLg",
        "ggggGgGgggg",
        ".gg..G..gg.",
        ".....G.....",
        "....GG.....",
        "....G......",
    ], ["g": .leaf, "L": .bambooLight, "G": .leafDark]),
]

/// Holiday food, two for each: one for the pets that eat meat, one for the plant eaters (Season.food).
private let holidayFoods: [ItemKind: ([String], [Character: Col])] = [
    .turkey: ([                // Christmas
        "..........WW",
        ".........WWW",
        "...mmm..mmW.",
        ".mmLLmmmmmm.",
        "mmLmmmdLmmmd",
        "mLmmmdLmmmmd",
        "mmmmmdmmmmdd",
        "dmmmmmdmmdd.",
        ".ddmmmmddd..",
        "gGggGggGggGg",
        ".PPPPPPPPPP.",
    ], ["m": .crust, "L": .bread, "d": .crustDark, "W": .bone, "g": .leaf, "G": .leafDark, "P": .milkShade]),
    .gingerbread: ([
        "...cccc...",
        "..cccccc..",
        "..ckcckc..",
        "..ccWWcc..",
        "...cccc...",
        "WccccccccW",
        "WcccrrcccW",
        "...cccc...",
        "..ccrrcc..",
        ".cccccccc.",
        ".cWc..cWc.",
        ".ccc..ccc.",
    ], ["c": .cookie, "k": .outline, "W": .white, "r": .berry]),
    .cupcake: ([               // New Year's: just the cake, its sparkler burns (drawSparkler)
        "..ppppp..",
        ".pLppppp.",
        "pppppppdp",
        "BbBbBbBbB",
        ".bBbBbBb.",
    ], ["p": .yarn, "L": .yarnLight, "d": .yarnDark, "B": .bread, "b": .crust]),
    .pomegranate: ([           // halved and lying on its side: crown top right, seeds packed between the pale walls
        ".........Rs.",
        "..RRRR..DRRs",
        ".RPWWPRR.DR.",
        "RPsdsdPPWD..",
        "RWdhsdhWWcR.",
        "RPscdhWWdscR",
        "RcdsWWdhsdWR",
        "RPshdWshdhcR",
        "RcdsdcdsdscD",
        ".RcshcshscD.",
        ".DRccccccDD.",
        "...DDDDDD...",
    ], ["R": .lanDark, "D": .pomDark, "r": .lanDark, "d": .pomDark, "s": .blanket, "h": .berry, "W": .boneLight, "P": .roseClothLight, "c": .pomPith]),
    .dumpling: ([              // Lunar New Year
        "....sWs.....",
        "...WsWsWW...",
        "..WsWWsWWW..",
        ".WWsWWWsWWW.",
        ".WWWWWWWWWs.",
        "WWWWWWWWWWWs",
        "WWWWWWWWWWss",
        ".ssWWWWWsss.",
        "BBBBBBBBBBBB",
        "bBbbBbbBbbBb",
    ], ["W": .popCream, "s": .hemShade, "B": .crust, "b": .crustDark]),
    .tangerine: ([
        "....gGsg....",
        "..gggGsggg..",
        "...oGGGoo...",
        "..ooooooo...",
        ".oLLooooood.",
        ".oLoooodood.",
        ".oooooooood.",
        ".oodoooooDd.",
        "..ooooooDd..",
        "...ddddd....",
    ], ["o": .beak, "L": .bread, "d": .beakDark, "D": .beakDark, "g": .leaf, "G": .leafDark, "s": .handle]),
    .heartCookie: ([           // Valentine's Day
        "..ccc..ccc..",
        ".cpppccpppc.",
        "cpLLppppppDc",
        "cpLpppWpppDc",
        "cppppppppppc",
        ".cppWppppDc.",
        "..cppppWDc..",
        "...cpppDc...",
        "....cpDc....",
        ".....cc.....",
    ], ["c": .cookie, "p": .bowPink, "L": .petal, "D": .bowDark, "W": .white]),
    .rose: ([
        "...rrrrr...",
        "..rLrddrr..",
        "..rrdLrdr..",
        "..rdrrddr..",
        "..rrddrrd..",
        "...rrrrd...",
        "....GgG....",
        ".gg..g.....",
        "gGgg.g.gg..",
        "..ggGgggGg.",
        ".....g.gg..",
        ".....g.....",
    ], ["r": .berry, "L": .berryLight, "d": .berryDark, "g": .leaf, "G": .leafDark]),
    .shamrockCookie: ([        // St. Patrick's Day
        "...cccccc...",
        ".cWWWWWWWWc.",
        ".WWWGGGWWWW.",
        "cWWWGGGWWWWc",
        "cWGGGGGGGWWc",
        "cWGGGGGGGWWc",
        "cWGGWGWGGWWc",
        ".WWWWGWWWWD.",
        ".cWWGGWWWDD.",
        "...cccDDD...",
    ], ["c": .cookie, "D": .cookieDark, "W": .popCream, "G": .leafDark]),
    .luckyClover: ([
        "..ggg.ggg..",
        ".gLgg.ggLg.",
        ".ggggGgggg.",
        "..gggGggg..",
        "....GGG....",
        "..gggGggg..",
        ".ggggGgggg.",
        ".gLgg.ggLg.",
        "..ggg.gggG.",
        ".........GG",
    ], ["g": .leaf, "L": .bambooLight, "G": .leafDark]),
    .gujiya: ([                // Holi: a sweet fried dumpling
        "...cLcLcc...",
        ".cLBBBBBcLc.",
        ".LBBBBBBBBc.",
        "cBBLBBpBBBBc",
        "LBLBBBBBgBBL",
        "cBBBBgBBBBBc",
        "cccccccccccc",
        "DcDDcDDcDDcD",
    ], ["c": .crust, "L": .popCream, "B": .bread, "D": .crustDark, "p": .bowDark, "g": .leaf]),
    .laddu: ([                 // round orange sweets, piled up
        "....oooo....",
        "...oLyooo...",
        "...oyoood...",
        "...oooood...",
        ".ooodooddoo.",
        "oLyoodoLyooo",
        "oyoooDoyoood",
        "oooodDoooood",
        ".oodd.doodd.",
        "WWWWWWWWWWWW",
        ".WWWWWWWWWW.",
    ], ["o": .sunDark, "L": .cheeseLight, "y": .sun, "d": .beakDark, "D": .crustDark, "W": .milkShade]),
    .easterEgg: ([
        "...pp...",
        "..pppp..",
        ".WLpppp.",
        ".yWyWyW.",
        "WyWyWyWy",
        "bbbbbbbb",
        "bWbbWbbW",
        "bbbbbbbb",
        ".pppppd.",
        "..pppd..",
    ], ["p": .bowPink, "L": .white, "y": .star, "W": .white, "b": .partyBlue, "d": .bowDark]),
    .crossBun: ([
        "...cWWc...",
        ".cccWWccc.",
        ".cLcWWcck.",
        "cLccWWcccc",
        "WWWWWWWWWW",
        "WWWWWWWWWW",
        "ccckWWcccD",
        "ckccWWckcD",
        ".cccWWccD.",
        "..DDWWDD..",
    ], ["c": .crust, "L": .bread, "W": .popCream, "k": .crustDark, "D": .crustDark]),
    .candy: ([                 // Halloween
        "oo........oo",
        ".oo.oooo.oo.",
        "..ooLvvooo..",
        "ooooLvvooood",
        ".oovvvoovod.",
        "..ovvooovo..",
        ".oo.oovv.oo.",
        "oo........oo",
    ], ["o": .beak, "L": .popCream, "v": .witch, "d": .beakDark]),
    .pumpkin: ([
        "......gG....",
        ".....gg.....",
        "..oodooodoo.",
        ".oLodooodood",
        "oLoodooodood",
        "oLkkdoodkkod",
        "ookkdkkdkkod",
        "ooodooooodod",
        "ookkkkkkkkod",
        ".ookokkokod.",
        "..oddoooddd.",
    ], ["o": .beak, "L": .bread, "d": .beakDark, "k": .outline, "g": .leaf, "G": .leafDark]),
    .latke: ([                 // Hanukkah, with sour cream
        ".....WWW....",
        "....WWgWW...",
        "..ccWgWWWcc.",
        ".cLcWWWWccLc",
        "ccccLWWccLcc",
        "cLcLcccLcccc",
        "DccccLccccLD",
        ".DcLccccLcD.",
        "..DDDDDDDD..",
    ], ["c": .crust, "L": .cheeseLight, "D": .crustDark, "W": .white, "g": .leafDark]),
    .jellyDonut: ([
        "....rrr.....",
        "...rRrrr....",
        ".WWWrrrWWWW.",
        "WWWsWrWWWsWW",
        "cWWWWWWsWWWc",
        "cLccWWccccWc",
        "cLcccccccccD",
        "BBBBBBBBBBBB",
        ".cccccccccD.",
        "..DDDDDDDD..",
    ], ["c": .cookie, "L": .bread, "B": .bread, "D": .cookieDark, "W": .white, "s": .milkShade, "r": .berry, "R": .berryLight]),
]

/// Butterfly colors: A forewings, D hindwings, B the edges and veins, C spots, E the eyespots on the hindwings.
/// All soft pastels, edged in a deeper shade of the same color (never black, never neon).
let butterflyPalettes: [[Col: UInt32]] = [
    [.bfA: 0xc9b8f0, .bfD: 0xe2c8f2, .bfB: 0x7a68a8, .bfC: 0xfff6fb, .bfE: 0xf7b8d2],   // lavender
    [.bfA: 0xffc9a8, .bfD: 0xffdcc0, .bfB: 0xb07a5e, .bfC: 0xfffaf0, .bfE: 0xf3a5a5],   // peach
    [.bfA: 0xb8e8d2, .bfD: 0xcdf1df, .bfB: 0x5e9a84, .bfC: 0xffffff, .bfE: 0xf6e7a8],   // mint
    [.bfA: 0xb8d8f5, .bfD: 0xcfe4f8, .bfB: 0x6286ad, .bfC: 0xffffff, .bfE: 0xf7c6dc],   // baby blue
    [.bfA: 0xf7c1d4, .bfD: 0xfad4e2, .bfB: 0xb06f8a, .bfC: 0xfffafc, .bfE: 0xc9b8f0],   // blush
    [.bfA: 0xf9e3a3, .bfD: 0xfbecbd, .bfB: 0xab9356, .bfC: 0xfffdf3, .bfE: 0xf3b0a0],   // butter
    [.bfA: 0xd7c4ee, .bfD: 0xb8d8f5, .bfB: 0x7a72a6, .bfC: 0xffffff, .bfE: 0xf7c1d4],   // lilac and sky
    [.bfA: 0xf6c6b8, .bfD: 0xc9b8f0, .bfB: 0x9a7590, .bfC: 0xfff8f4, .bfE: 0xf9e3a3],   // sunset
]

/// A butterfly's look: one of the presets, or (half the time) a random pastel.
func randomButterflyPalette() -> [Col: UInt32] {
    if Bool.random() { return butterflyPalettes.randomElement()! }
    let h = Double.random(in: 0..<1)
    func hsv(_ h: Double, _ s: Double, _ v: Double) -> UInt32 {
        let hh = (h.truncatingRemainder(dividingBy: 1) + 1).truncatingRemainder(dividingBy: 1) * 6
        let i = Int(hh), f = hh - Double(i)
        let p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f))
        let (r, g, b): (Double, Double, Double) = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i % 6]
        return UInt32(r * 255) << 16 | UInt32(g * 255) << 8 | UInt32(b * 255)
    }
    // low saturation and high brightness make a pastel; the edge is the same hue, deeper and soft
    let spot = [0xffffff, 0xfff8ee, hsv(h + 0.5, 0.25, 0.98)].randomElement()!
    return [.bfA: hsv(h, 0.28, 0.98), .bfD: hsv(h + Double.random(in: -0.08...0.08), 0.22, 0.99),
            .bfB: hsv(h, 0.38, 0.62), .bfC: spot, .bfE: hsv(h + 0.45, 0.3, 0.97)]
}

/// Wing patterns: spots, veins, two-tone tips, eyespots. Frames: open, half, edge-on, half.
private let butterflyOpen: [[String]] = [
    ["BBB.k.k.BBB", "BAABBkBBAAB", "BACAAkAACAB", "BAAAAkAAAAB", ".BBAAkAABB.", "..BDDkDDB..", ".BDEDkDEDB.", ".BBB.k.BBB."],
    ["BBB.k.k.BBB", "BABBBkBBBAB", "BAABAkABAAB", "BABAAkAABAB", ".BBABkBABB.", "..BDBkBDB..", ".BDDDkDDDB.", ".BBB.k.BBB."],
    ["BBB.k.k.BBB", "BCCBBkBBCCB", "BCAAAkAAACB", "BAAAAkAAAAB", ".BBAAkAABB.", "..BDDkDDB..", ".BDDDkDDDB.", ".BBB.k.BBB."],
    ["BBB.k.k.BBB", "BAABBkBBAAB", "BAAAAkAAAAB", "BACAAkAACAB", ".BBAAkAABB.", ".BDDDkDDDB.", ".BECDkDCEB.", ".BBB.k.BBB."],
]
private let butterflyHalf = ["....k.k....", "..BABkBAB..", "..BACkCAB..", "..BAAkAAB..", "...BAkAB...", "...BDkDB...", "...BEkEB...", "....BkB...."]
private let butterflyEdge = ["....k.k....", ".....k.....", "....BAB....", "....BAB....", "....BDB....", "....BDB....", ".....k.....", "..........."]

/// The water glass: fills as you get through today's goal (an empty glass shows a sip of water).
func waterGlassImage(_ progress: Double) -> NSImage {
    var c = Canvas(14, 16)
    let water = 2 + min(10, Int((max(0, progress) * 10).rounded()))   // rows of water, of 12
    for y in 1...13 {
        let inset = y >= 12 ? y - 11 : 0
        let l = 1 + inset, r = 12 - inset
        if y == 13 { c.hline(l, r, y, .glassEdge); continue }
        c.set(l, y, .glassEdge); c.set(r, y, .glassEdge)
        guard l + 1 <= r - 1 else { continue }
        let wet = y > 13 - water
        c.hline(l + 1, r - 1, y, wet ? (y == 14 - water ? .waterLight : .water) : .glass)     // empty glass is tinted, so the outline stays outside
        if wet && y > 14 - water && y < 11 { c.set(l + 2, y, .white) }        // a glint
    }
    c.outline()
    return c.trimmed(0).image(basePalette, scale: 4)
}

/// The New Year's cupcake: its sparkler goes round in this many steps, ten a second.
let sparklerSteps = 24
/// ... and on the desktop its sparks fly this many cells past the usual 14, to the sides and up.
let sparklerRoom = 5

/// A burning sparkler stuck in at x, y (its lowest cell): a thin wire, a white-hot tip that flickers, short rays that
/// jump about, and sparks that fly out, fall and cool from white to gold to orange.
func drawSparkler(_ c: inout Canvas, _ x: Int, _ y: Int, step: Int) {
    let n = sparklerSteps, f = ((step % n) + n) % n
    let tip = y - 5
    c.rect(x, tip + 1, 1, 5, .sparkWire)
    func spot(_ dx: Int, _ dy: Int, _ col: Col) { c.set(x + dx, tip + dy, col) }
    for k in 0..<30 {                              // each spark has its own way out and its own moment to start
        let life = 6 + k % 4, age = (f + k * 7) % n
        guard age > 0, age <= life else { continue }
        let a = Double(k * 11 % 30) / 30 * 2 * .pi, v = 1.0 + Double(k % 3) * 0.2, d = Double(age) + 0.6
        let dx = Int((cos(a) * v * d).rounded()), dy = Int((sin(a) * v * d * 0.75 - 0.3 * d + 0.09 * d * d).rounded())
        if dy > 3 && abs(dx) < 6 { continue }      // not over the cake
        spot(dx, dy, age < 3 ? .sparkHot : age < life - 1 ? .confGold : .sparkCool)
    }
    let cross = [(1, 0), (0, -1), (-1, 0)], slant = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
    for (i, w) in cross.enumerated() {             // long and short by turns, straight and slanting
        let long = f % 2 == 0 ? 3 + (f / 2 + i * 2) % 3 / 2 : 2
        for r in 1...long { spot(w.0 * r, w.1 * r, r == 1 ? .sparkHot : .confGold) }
    }
    for (i, w) in slant.enumerated() {
        let long = f % 2 == 0 ? 1 : 2 + (f / 2 + i) % 4 / 3
        for r in 1...long { spot(w.0 * r, w.1 * r, .confGold) }
    }
    spot(0, 0, .sparkHot)
}

func itemCanvas(_ kind: ItemKind, bites: Int, frame: Int, variant: Int = 0, room: Int = 0) -> Canvas {
    var c = Canvas(14 + 2 * room, 14 + room)
    var rows: [String]
    var map: [Character: Col]
    switch kind {
    case .butterfly:
        let open = butterflyOpen[((variant % butterflyOpen.count) + butterflyOpen.count) % butterflyOpen.count]
        rows = [open, butterflyHalf, butterflyEdge, butterflyHalf][((frame % 4) + 4) % 4]
        map = ["A": .bfA, "B": .bfB, "C": .bfC, "D": .bfD, "E": .bfE, "k": .bfBody]
    case .ball, .yarn:
        let spans = [(2, 5), (1, 6), (0, 7), (0, 7), (0, 7), (0, 7), (1, 6), (2, 5)]
        let f = ((frame % 4) + 4) % 4
        let hl = [(2, 1), (4, 1), (4, 4), (2, 4)][f]
        rows = spans.enumerated().map { r, sp in
            String((0..<8).map { i -> Character in
                guard i >= sp.0 && i <= sp.1 else { return "." }
                if kind == .yarn { return (i + r + f) % 3 == 0 ? "d" : (r <= 1 ? "l" : "r") }
                if (i == hl.0 || i == hl.0 + 1) && (r == hl.1 || r == hl.1 + 1) { return "w" }
                return r >= 6 || i >= 7 ? "d" : "r"
            })
        }
        map = kind == .yarn ? ["r": .yarn, "d": .yarnDark, "l": .yarnLight] : ["r": .ballRed, "d": .ballRedDark, "w": .white]
    default:
        (rows, map) = sprites[kind] ?? ownFoods[kind] ?? holidayFoods[kind] ?? ([], [:])
    }
    let sw = rows.map { $0.count }.max() ?? 0, sh = rows.count
    let ox = room + (14 - sw) / 2, oy = room + 14 - 1 - sh
    c.sprite(ox, oy, rows, map)
    if kind == .yarn { c.hline(ox + 7, ox + 10, oy + 7, .yarnDark) }
    if bites > 0 {
        for r in 0..<sh {
            let cut = sw - bites * max(2, sw / 4) + (r % 3 == 1 ? 1 : 0)
            if cut < sw { for i in max(0, cut)..<sw { c.set(ox + i, oy + r, .clear) } }
        }
    }
    c.outline()
    if kind == .cupcake { drawSparkler(&c, ox + sw / 2, oy, step: frame) }      // after the outline: it's all light
    return c
}

/// Pixel icons for the menu's buttons, drawn like the snacks (outlined, shaded).
enum Icon { case moon, sun, pin, heart, bolt, bell, roam, anchor, still, book }

func iconCanvas(_ icon: Icon) -> Canvas {
    var c = Canvas(14, 14)
    func dist(_ x: Int, _ y: Int, _ cx: Double, _ cy: Double) -> Double { hypot(Double(x) - cx, Double(y) - cy) }
    switch icon {
    case .moon:
        // a crescent opening to the right, with a twinkle beside it
        for y in 1..<12 { for x in 1..<11 {
            let inBig = dist(x, y, 5.5, 6.5) <= 5.0, inBite = dist(x, y, 8.6, 5.0) <= 4.3
            guard inBig && !inBite else { continue }
            c.set(x, y, dist(x, y, 8.6, 5.0) <= 5.4 ? .moonShade : .moon)
        } }
        c.set(3, 5, .moonShade); c.set(4, 8, .moonShade)
        for (x, y) in [(11, 1), (10, 2), (11, 2), (12, 2), (11, 3)] { c.set(x, y, .star) }
    case .sun:
        // rays first, joined to the disc so the outline wraps one shape
        for k in 0..<8 {
            let a = Double(k) * .pi / 4
            for d in [3.9, 4.8, 5.6] where k % 2 == 0 || d < 5.5 {
                c.set(Int((6.5 + d * cos(a)).rounded(.down)), Int((6.5 + d * sin(a)).rounded(.down)), .sunDark)
            }
        }
        for y in 0..<14 { for x in 0..<14 {
            let d = dist(x, y, 6.5, 6.5)
            if d <= 3.6 { c.set(x, y, x + y >= 15 && d > 1.8 ? .sunDark : .sun) }
        } }
        c.set(5, 4, .white); c.set(4, 5, .white)
    case .bell:
        c.sprite(2, 1, ["....BB....", "...BBBB...", "..BLBBBB..", "..BLBBBB..", "..BLBBBB..", ".BBLBBBBB.", ".BBBBBBBB.",
                        "BBBBBBBBBB", "DDDDDDDDDD", "....CC...."], ["B": .star, "L": .white, "D": .sunDark, "C": .handle])
    case .roam:         // stay in place, off: a paw print, free to wander
        c.sprite(1, 2, ["...XX.XX...", "...XX.XX...", ".XX.....XX.", ".XX.....XX.", "....XXX....", "...XXXXX...",
                        "..XXXXXXX..", "..XXXXXXX..", "...XX.XX..."], ["X": .cookie])
    case .anchor:       // stays put: an anchor
        c.sprite(1, 1, ["....XXX....", "....X.X....", "....XXX....", "..XXXXXXX..", ".....X.....", ".....X.....",
                        ".X...X...X.", ".XX..X..XX.", "..XXXXXXX..", "....XXX...."], ["X": .lapLight])
    case .still:        // completely still: frozen, a snowflake
        c.sprite(1, 1, [".....X.....", "...X.X.X...", "....XXX....", ".X..XXX..X.", "..X..X..X..", "XXXXXXXXXXX",
                        "..X..X..X..", ".X..XXX..X.", "....XXX....", "...X.X.X...", ".....X....."], ["X": .zzz])
    case .book:         // study mode: an open book
        c.sprite(1, 3, ["PPPPP.PPPPP", "PLLLPKPLLLP", "PPPPPKPPPPP", "PLLLPKPLLLP", "PPPPPKPPPPP", "BBBBBBBBBBB"],
                 ["P": .page, "L": .lapLight, "K": .lapDark, "B": .bandana])
    case .heart:
        c.sprite(3, 4, [".HH.HH.", "HWHHHHH", "HHHHHHH", ".HHHHH.", "..HHH..", "...H..."], ["H": .heart, "W": .white])
    case .bolt:
        c.sprite(4, 2, ["....YY", "...YY.", "..YY..", ".YYYYY", "YYYYY.", "...YY.", "..YY..", ".YY...", "YY...."], ["Y": .star])
    case .pin:
        // a map pin: round head with a hole, tapering to a point
        for y in 0..<13 { for x in 0..<13 {
            let head = dist(x, y, 6, 4.6) <= 4.0
            let tail = y >= 6 && y <= 12 && abs(Double(x) - 6) <= 3.6 * Double(12 - y) / 6
            guard head || tail else { continue }
            c.set(x, y, x >= 8 && y >= 3 ? .pinDark : .pin)
        } }
        for y in 3...5 { for x in 5...7 { c.set(x, y, .white) } }
        c.set(4, 2, .berryLight); c.set(3, 3, .berryLight); c.set(3, 4, .berryLight)
    }
    c.outline()
    return c
}
