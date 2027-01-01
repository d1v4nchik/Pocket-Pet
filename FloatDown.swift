import Cocoa

// What each pet comes down with when gravity is on: one of several umbrellas, balloons or flowers in its paw, three
// balloons on the tortoise, something soft for Puff to hop down on, a trail behind the shark, a cloud round the giraffe's
// neck. It has an everyday pick (nil: the usual one), and on a holiday something of its own (Festive.swift).

enum Floater: String, CaseIterable {
    // held in a paw
    case frog, kitty, leaf, toadstool, strawberry, dandelion, parasol
    case kite, hotAir, pinwheel, butterflies, rainCloud, jelly              // these move (FloatHeld.swift)
    case star, heart, clover, bunch, bunny, bunnyEars, bamboo, moon, crescent, kandil, ghost, tree, mint, lantern
    // the tortoise's three balloons, its cap or its parachute
    case propeller, parachute, fruit, flowers, planets, hearts, easterThree, spookyThree, christmasThree
    // what Puff hops down on
    case cottonCandy, mushroom, flower, bun, pillow, pumpkin, present
    // behind the shark
    case bubbles, jellyfish, fishes, stars, rainbow, surf, koi, bones, iceNeedles, heartTrail, blossoms
    // round the giraffe's neck
    case cloud, leaves, stardust, fireflies, birds, lights, snowCloud, smoke, dragon, heartSwirl, petals

    /// The everyday ones this pet can pick from, besides its usual one. The goose, the parrot and the bat just fly.
    static func everyday(_ sp: Species) -> [Floater] {
        switch sp {
        case .goose, .parrot, .bat: return []
        case .turtle: return [.propeller, .parachute, .fruit, .flowers, .planets]
        case .sheep: return [.cottonCandy, .mushroom, .flower, .bun, .pillow]
        case .shark: return [.bubbles, .jellyfish, .fishes, .stars, .rainbow, .surf, .blossoms]
        case .giraffe: return [.cloud, .snowCloud, .leaves, .stardust, .fireflies, .birds] + (Season.wintry ? [.lights] : []) + [.petals]        // (the lights go away after winter, and come back by themselves)
        default: return [.frog, .kitty, .leaf, .toadstool, .strawberry, .dandelion, .parasol, .kite, .hotAir, .pinwheel, .butterflies, .jelly]        // (the rain cloud is out for now: its drawing is still in FloatHeld.swift)
        }
    }

    /// The ones for a holiday, the one it uses by itself first.
    static func festive(_ sp: Species, _ day: Season) -> [Floater] {
        switch sp {
        case .goose, .parrot, .bat: return []
        case .turtle:
            switch day {
            case .valentines: return [.hearts]
            case .easter: return [.easterThree]
            case .halloween: return [.spookyThree]
            case .christmas: return [.christmasThree]
            default: return []
            }
        case .sheep:
            switch day {
            case .easter: return [.flower]
            case .halloween: return [.pumpkin]
            case .christmas: return [.present]
            default: return []
            }
        case .shark:
            switch day {
            case .lunarNewYear: return [.koi]
            case .valentines: return [.heartTrail]
            case .easter: return [.blossoms]
            case .halloween: return [.bones]
            case .christmas: return [.iceNeedles]
            default: return []
            }
        case .giraffe:
            switch day {
            case .lunarNewYear: return [.dragon]
            case .valentines: return [.heartSwirl]
            case .easter: return [.petals]
            case .halloween: return [.smoke]
            case .christmas: return [.snowCloud]
            default: return []
            }
        default:
            switch day {
            case .newYear: return [.star]
            case .eid: return [.crescent]
            case .lunarNewYear: return [.lantern]
            case .valentines: return [.heart]
            case .stPatricks: return [.clover]
            case .holi: return [.bunch]
            case .easter: return [.bunny, .bunnyEars]
            case .tanabata: return [.bamboo]
            case .midAutumn: return [.moon]
            case .diwali: return [.kandil]
            case .halloween: return [.ghost]
            case .christmas: return [.tree, .mint]
            case .dayOfTheDead, .hanukkah, .winter, .spring, .summer, .autumn: return []
            }
        }
    }

    /// What it's called in the Closet.
    var name: String {
        switch self {
        case .parasol: return "Princess parasol"
        case .hotAir: return "Hot air balloon"
        case .rainCloud: return "Rainbow rain"
        case .jelly: return "Jellyfish"
        case .bunch: return "Balloons"
        case .bunny: return "Bunny balloon"
        case .bunnyEars: return "Bunny umbrella"
        case .tree: return "Christmas tree"
        case .mint: return "Peppermint"
        case .propeller: return "Propeller cap"
        case .hearts, .heartTrail, .heartSwirl: return "Hearts"
        case .easterThree: return "Easter balloons"
        case .spookyThree: return "Halloween balloons"
        case .christmasThree: return "Christmas balloons"
        case .cottonCandy: return "Cotton candy"
        case .bun: return "Steamed bun"
        case .pillow: return "Cushion"
        case .fishes: return "Fish"
        case .bones: return "Fish bones"
        case .iceNeedles: return "Ice"
        case .snowCloud: return "Snow cloud"
        case .petals: return "Petals and butterflies"
        default: return rawValue.prefix(1).uppercased() + rawValue.dropFirst()
        }
    }

    /// Its drawing; nil for the lantern, which has its own, and for the ones in a window of their own (FloatShow.swift).
    var art: FloatArt? { floatArt[drawing] }
    private var drawing: String {
        switch self {
        case .fruit: return "t_fruit"
        case .flowers: return "t_flowers"
        case .planets: return "t_planets"
        case .hearts: return "t_hearts"
        case .easterThree: return "t_easter"
        case .spookyThree: return "t_halloween"
        case .christmasThree: return "t_christmas"
        case .cottonCandy: return "p_cotton"
        case .bun: return "p_bun"
        case .pillow: return "p_pillow"
        case .mushroom: return "p_mushroom"
        case .flower: return "p_flower"
        case .pumpkin: return "p_pumpkin"
        case .present: return "p_box"
        default: return rawValue
        }
    }
}

// MARK: - Drawing them

extension FloatArt {
    /// The colour a letter stands for (`paint` puts this drawing's colours there).
    static func col(_ letter: UInt8) -> Col? {
        if letter == 46 { return nil }                                   // "."
        return letter < 91 ? Col(rawValue: Col.floatA.rawValue + (letter - 65)) : Col(rawValue: Col.floatSoftA.rawValue + (letter - 97))
    }

    /// The pet's colours with this drawing's in the places kept for them.
    func paint(_ palette: [CGColor]) -> [CGColor] {
        var out = palette
        for (i, hex) in solid.enumerated() { out[Int(Col.floatA.rawValue) + i] = cgColor(hex) }
        for (i, hex) in soft.enumerated() {
            let c = cgColor(hex & 0xffffff)
            out[Int(Col.floatSoftA.rawValue) + i] = c.copy(alpha: CGFloat(hex >> 24) / 255) ?? c
        }
        return out
    }

    func draw(_ c: inout Canvas, _ part: Int = 0, x: Int, y: Int) {
        let p = parts[part]
        for (r, row) in p.rows.enumerated() {
            for (i, ch) in row.utf8.enumerated() { if let col = Self.col(ch) { c.set(x + p.x + i, y + p.y + r, col) } }
        }
    }

    /// The colour there's most of in a piece, for the scraps of a popped balloon.
    func mainColour(_ part: Int) -> Col {
        var n = [UInt8: Int]()
        for row in parts[part].rows { for ch in row.utf8 where ch != 46 { n[ch, default: 0] += 1 } }
        return n.max { ($0.value, $1.key) < ($1.value, $0.key) }.flatMap { Self.col($0.key) } ?? .balloonRed
    }
}

extension Pet {
    /// What it comes down with today: the holiday's, or its everyday pick; nil is the usual one.
    var floater: Floater? { outfit.floater(species) }

    /// On its way down: this is what it uses till it's there, whatever you pick meanwhile.
    func takeFloater() {
        floating = floater
        guard let art = floating?.art else { return }
        palette = art.paint(makePalette(species.colors))
        if family == .rodent { roof = max(roof, side + 14 * s); setTall(14) }       // held up high, over its long tail: room for all of it
    }
}

// MARK: - What Puff hops down on

extension Floater {
    /// How each one takes Puff's weight: how long till it springs back, how deep it goes (rows), how fast it throws Puff up
    /// again, and how it wobbles afterwards: how far, how quickly, how soon it's calm.
    var spring: (long: Double, deep: Double, up: CGFloat, back: Double, quick: Double, calm: Double) {
        switch self {
        case .mushroom: return (0.40, 5.4, 205, 3.2, 19, 5)          // a trampoline
        case .cottonCandy: return (0.52, 5.0, 150, 0, 1, 1)          // soft and slow: Puff sinks right in
        case .flower: return (0.44, 4.4, 180, 2.6, 17, 5)
        case .bun: return (0.50, 5.6, 170, 2.6, 14, 4)               // soft dough
        case .pillow: return (0.60, 7.6, 232, 4.6, 16, 3.4)          // deep into the down, then up it goes
        case .pumpkin: return (0.36, 3.2, 175, 1.5, 24, 7)
        case .present: return (0.46, 4.6, 215, 0, 1, 1)              // the lid throws it up
        default: return (0.33, 2, 160, 0, 1, 1)
        }
    }
    /// It's drawn in a window of its own (FloatShow.swift).
    var isPad: Bool { [.mushroom, .cottonCandy, .flower, .bun, .pillow, .pumpkin, .present].contains(self) }

    /// How far it's pressed down (rows) `q` seconds after a landing: down fast, a moment of stillness, and up faster and
    /// faster till Puff leaves. Then it swings past where it was (below zero) and calms down.
    func padSag(_ q: Double) -> Double {
        let k = spring, u = q / k.long
        if u <= 0 { return 0 }
        if u < 0.42 { return k.deep * sin(.pi / 2 * u / 0.42) }
        if u < 1 { return k.deep * (1 - pow((u - 0.42) / 0.58, 2.2)) }
        return -k.back * exp(-k.calm * (q - k.long)) * sin((q - k.long) * k.quick)
    }
}

// MARK: - In the Closet

extension Floater {
    /// A picture of it by itself; nil: the usual one of a kind of pet, or nothing at all where that's what it has.
    static func picture(_ f: Floater?, _ sp: Species) -> (cells: Canvas, palette: [CGColor])? {
        var c = Canvas(64, 64), palette = basePalette
        if let art = f?.art {
            palette = art.paint(palette)
            switch f {
            case .pumpkin: art.draw(&c, x: 32, y: 30)
            case .present: art.draw(&c, 1, x: 32, y: 30); art.draw(&c, 0, x: 32, y: 30)
            case .propeller:                                 // only the cap: the tortoise under it stays a surprise
                art.draw(&c, x: 32, y: 60); art.draw(&c, 1, x: 32, y: 60)
                for y in 43..<c.h { c.hline(0, c.w - 1, y, .clear) }
            case _ where sp == .turtle: drawBalloons(&c, x: 32, y: 50, sway: 0, since: [-1, -1, -1], art: art)
            case .cottonCandy, .mushroom, .flower, .bun, .pillow: art.draw(&c, x: 32, y: 30)
            default: art.draw(&c, x: 32, y: 46)
            }
        } else if let pic = f?.icon {
            // its own colours, in the places kept for them (shades that are nearly the same share one)
            var hexes: [UInt32] = []
            let pic = pic.fewer(26)
            for y in 0..<pic.h { for x in 0..<pic.w {
                let v = pic.cells[y * pic.w + x] & 0xffffff
                guard pic.cells[y * pic.w + x] != 0 else { continue }
                if !hexes.contains(v) { hexes.append(v) }
                if let col = Col(rawValue: Col.floatA.rawValue + UInt8(hexes.firstIndex(of: v)!)) { c.set(20 + x, 20 + y, col) }
            } }
            palette = FloatArt(solid: hexes, soft: [], parts: []).paint(palette)
            if [.bones, .koi, .fishes, .dragon, .hearts, .heartTrail, .heartSwirl, .leaves, .stardust, .stars, .bubbles, .birds, .kite, .hotAir, .pinwheel, .butterflies, .rainCloud, .jelly, .parachute].contains(f) { return (c.trimmed(0), palette) }      // drawn with a line already
        } else if f == .lantern { drawLantern(&c, x: 32, bottom: 40, cordTo: (32, 44)) }
        else if f != nil { return nil }
        else {
            switch sp {
            case .turtle: drawBalloons(&c, x: 32, y: 50, sway: 0, since: [-1, -1, -1])
            case .sheep:
                for (x, y, r) in [(24.0, 33.0, 5.0), (32, 30, 7), (40, 33, 5)] {
                    for yy in 20...36 { for xx in 16...48 where hypot(Double(xx) - x, Double(yy) - y) <= r { c.set(xx, yy, .white) } }
                }
            case .shark, .giraffe: return nil
            case .rat:                                       // its tail, whirling
                palette = makePalette(sp.colors)
                c.hline(26, 38, 30, .accent); c.set(38, 29, .accent); c.set(26, 31, .accent)
                for y in 31...37 { c.set(y < 35 ? 32 : 31, y, .accent) }
            default: drawUmbrella(&c, ux: 32, top: 30, handleTo: (32, 46))
            }
        }
        c.outline()
        return (c.trimmed(0), palette)
    }

    private var icon: FloatPic? {
        let cloud = ["....AAA.....", "..AAAAAAA...", ".AAAAAAAAAA.", "AAAAAAAAAAAA", "ABBAABBBAABA", ".BBBBBBBBBB."]
        switch self {
        case .jellyfish: return FloatPic([0x9cc8ff, 0xe2f1ff, 0x5a9cf5], ["..AAAAA..", ".ABBAAAA.", "ABBAAAAAA", "ABAAAAAAA", "ACCCCCCCA", ".B.A.B.A.", ".B.A.B.A.", "..B.A.B..", "..B.A.B..", ".B.A....."])
        case .fishes: return floatPics["fish"]![0]
        case .koi: return floatPics["koi"]![0]
        case .bones: return floatPics["bones"]![0]
        case .iceNeedles: return FloatPic([0xcfe8fb], ["....A....", "..A.A.A..", "...AAA...", ".A..A..A.", "..AAAAA..", ".A..A..A.", "...AAA...", "..A.A.A..", "....A...."])
        case .heartTrail, .heartSwirl: return floatPics["hearts"]![0]
        case .blossoms: return floatPics["blossoms"]![4]
        case .cloud: return FloatPic([0xffffff, 0xcfdaec], cloud)
        case .snowCloud: return FloatPic([0xffffff, 0xcbdcef], cloud + ["............", "..A...A...A.", "............", "....A...A..."])
        case .smoke: return FloatPic([0x541e96, 0x301860], cloud)
        case .dragon: return floatPics["dragonHead"]![0]
        case .petals: return floatPics["butterflies"]![0]
        case .kite, .hotAir, .pinwheel, .butterflies, .rainCloud, .jelly, .parachute: return HeldShow.icon(self)
        case .birds: return birdPics[0][0]
        case .fireflies: return FloatPic([0x5a4636, 0xfffbd0, 0xffe97a, 0xd8ecf8], ["....CCC....", "..CCCCCCC..", ".CCDDADDCC.", ".CCDDADDCC.", "CCCCDADCCCC", "CCCCAAACCCC", "CCCCBBBCCCC", ".CCCBBBCCC.", ".CCCCBCCCC.", "..CCCCCCC..", "....CCC...."])
        case .surf: return FloatPic([0xffffff, 0x9fe0ff, 0x5cb8f0], ["....AAAA....", "..AAABBAA...", ".AABBCCBAA..", ".ABBC..AA.A.", "AABC....A...", "ABBC........", "ABBCC.....AA", "ABBBCCCCCABB", "BBBBBBBBBBBB"])
        case .leaves: return leafPics[0]
        case .stardust: return starPics[11]
        case .stars: return starPics[3]
        case .bubbles: return bubblePics[3]
        case .lights: return FloatPic([0x2f6e46, 0xff5f6a, 0xffd65a, 0x7cc8ff, 0x7fe08a], ["A.........A", ".AA.....AA.", ".BBAAAAADD.", ".BB.CC..DD.", "....CC....."])
        case .rainbow: return FloatPic([0xf0565a, 0xff9a3d, 0xffd84a, 0x6cc95f, 0x4fa9f0, 0x9a6ad8],
                                       ["...AAAAA...", ".AABBBBBAA.", "ABBCCCCCBBA", "ABCDDDDDCBA", "BCDEEEEEDCB", "BCDEFFFEDCB", "CDEF...FEDC", "CDEF...FEDC"])
        default: return nil
        }
    }
}

extension Outfit {
    /// What's picked for the way down today; nil: the usual one.
    func floater(_ sp: Species) -> Floater? {
        if let day = Season.holiday {
            let options = Floater.festive(sp, day.season), mine = festive?.holiday == day.id ? festive?.picks ?? [:] : [:]
            // ("mix" was a choice for a short while)
            if let pick = mine[FestiveKind.float.rawValue], pick != "mix" {
                if let f = Floater(rawValue: pick), options.contains(f) { return f }
            } else if options.contains(.tree) {
                if Festive.byItself, float == nil, let f = mine[Self.drawn].flatMap(Floater.init), options.contains(f) { return f }
            } else if sp != .rat, let f = festive(.float, options.map(\.rawValue)).flatMap(Floater.init) {
                return f                  // (Pip has a tail that whirls like a propeller: a holiday doesn't take that away)
            }
        }
        return float.flatMap(Floater.init).flatMap { Floater.everyday(sp).contains($0) ? $0 : nil }
    }

    /// Where the one it drew for Christmas is kept, apart from what you pick yourself.
    private static let drawn = "floatDrawn"

    /// Its first time at Christmas it draws one, the tree, the peppermint or its usual way (empty), and keeps it till the
    /// holiday is over. True if it just did.
    mutating func drawFloater(_ sp: Species) -> Bool {
        guard let day = Season.holiday, day.season == .christmas, festive?.holiday != day.id || festive?.picks[Self.drawn] == nil else { return false }
        let options = Floater.festive(sp, day.season)
        guard options.contains(.tree) else { return false }
        var own = festive.flatMap { $0.holiday == day.id ? $0 : nil } ?? Festive(holiday: day.id)
        own.picks[Self.drawn] = ([""] + options.map(\.rawValue)).randomElement()!
        festive = own
        return true
    }

    /// Everything a pet can pick from today, the usual one first.
    static func floaters(_ sp: Species) -> [Floater?] {
        [nil] + Floater.everyday(sp) + (Season.holiday.map { d in Floater.festive(sp, d.season).filter { !Floater.everyday(sp).contains($0) } } ?? [])
    }

    mutating func float(on f: Floater?, _ sp: Species) {
        let everyday = f.map { Floater.everyday(sp).contains($0) } ?? true
        if everyday { float = f?.rawValue }
        pickFestive(.float, everyday ? nil : f!.rawValue)
    }
}

/// The same number, 0 to 1, every time for the same `a` and `b`: scattered, but it holds still from frame to frame.
func dice(_ a: Int, _ b: Int) -> Double {
    var h = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663)) &+ 0x9e3779b97f4a7c15
    h = (h ^ (h >> 30)) &* 0xbf58476d1ce4e5b9
    h = (h ^ (h >> 27)) &* 0x94d049bb133111eb
    return Double((h ^ (h >> 31)) >> 11) / Double(1 << 53)
}
