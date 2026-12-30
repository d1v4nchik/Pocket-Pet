import Cocoa

// What each pet comes down with when gravity is on: one of several umbrellas, balloons or flowers in its paw, three
// balloons on the tortoise, something soft for Puff to hop down on, a trail behind the shark, a cloud round the giraffe's
// neck. It has an everyday pick (nil: the usual one), and on a holiday something of its own (Festive.swift).

enum Floater: String, CaseIterable {
    // held in a paw
    case frog, kitty, leaf, toadstool, dandelion, parasol
    case star, heart, clover, bunch, bunny, bunnyEars, bamboo, moon, crescent, kandil, marigold, ghost, sixStar, tree, mint, lantern
    // the tortoise's three balloons, or its cap
    case propeller, fruit, flowers, planets, hearts, easterThree, spookyThree, christmasThree
    // what Puff hops down on
    case cottonCandy, mushroom, flower, pumpkin, present
    // behind the shark
    case bubbles, jellyfish, fishes, stars, rainbow, koi, bones, iceNeedles, heartTrail, blossoms
    // round the giraffe's neck
    case cloud, leaves, stardust, lights, snowCloud, smoke, dragon, heartSwirl, petals

    /// The everyday ones this pet can pick from, besides its usual one. The goose, the parrot and the bat just fly.
    static func everyday(_ sp: Species) -> [Floater] {
        switch sp {
        case .goose, .parrot, .bat: return []
        case .turtle: return [.propeller, .fruit, .flowers, .planets]
        case .sheep: return [.cottonCandy, .mushroom, .flower]
        case .shark: return [.bubbles, .jellyfish, .fishes, .stars, .rainbow, .blossoms]
        case .giraffe: return [.cloud, .snowCloud, .leaves, .stardust, .lights, .petals]
        default: return [.frog, .kitty, .leaf, .toadstool, .dandelion, .parasol]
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
            case .dayOfTheDead: return [.marigold]
            case .halloween: return [.ghost]
            case .hanukkah: return [.sixStar]
            case .christmas: return [.tree, .mint]
            case .winter, .spring, .summer, .autumn: return []
            }
        }
    }

    /// What it's called in the Closet.
    var name: String {
        switch self {
        case .parasol: return "Princess parasol"
        case .bunch: return "Balloons"
        case .bunny: return "Bunny balloon"
        case .bunnyEars: return "Bunny umbrella"
        case .sixStar: return "Star balloon"
        case .tree: return "Christmas tree"
        case .mint: return "Peppermint"
        case .propeller: return "Propeller cap"
        case .hearts, .heartTrail, .heartSwirl: return "Hearts"
        case .easterThree: return "Easter balloons"
        case .spookyThree: return "Halloween balloons"
        case .christmasThree: return "Christmas balloons"
        case .cottonCandy: return "Cotton candy"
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

    /// Behind whatever is already there, `grow` times its size (from the middle of its bottom row), pressed down by
    /// `sag` rows: `sag` gets how far a column is from the middle, -1 to 1.
    func drawBehind(_ c: inout Canvas, _ part: Int = 0, x: Int, y: Int, grow: Double = 1, sag: (Double) -> Double = { _ in 0 }) {
        guard grow > 0 else { return }
        let p = parts[part], rows = p.rows.map { Array($0.utf8) }, wide = rows[0].count, half = Double(wide) / 2
        let bottom = p.y + rows.count, mid = Double(p.x) + half - 0.5
        for dx in Int((Double(p.x) * grow).rounded(.down)) - 1...Int((Double(p.x + wide) * grow).rounded(.up)) + 1 {
            let sx = Int((mid + (Double(dx) - mid) / grow).rounded()) - p.x
            guard sx >= 0, sx < wide, let first = rows.indices.first(where: { rows[$0][sx] != 46 }) else { continue }
            let tall = Double(rows.count - first), press = min(tall - 1, sag((Double(sx) + 0.5 - half) / half))
            let top = Double(bottom) - (tall - press) * grow
            for dy in Int(top.rounded())..<bottom {
                let u = (Double(dy) + 0.5 - top) / (Double(bottom) - top)
                let sy = first + Int(u * tall)
                guard sy >= first, sy < rows.count, let col = Self.col(rows[sy][sx]), c.get(x + dx, y + dy) == 0 else { continue }
                c.set(x + dx, y + dy, col)
            }
        }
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
    /// How long one stays after Puff has left it.
    var padLife: Double { self == .present ? 1.15 : 0.7 }
    /// Puff's feet are this far below the top of the drawing's first row.
    private var padDepth: Int { [.cottonCandy, .flower, .present].contains(self) ? 2 : 1 }

    /// How far it's pressed down (rows) `q` seconds after a landing; below zero it springs up past where it was.
    func padSag(_ q: Double) -> Double {
        let (long, deep, back, quick, calm): (Double, Double, Double, Double, Double)
        switch self {
        case .mushroom: (long, deep, back, quick, calm) = (0.42, 4.4, 2.4, 17, 4.6)
        case .flower: (long, deep, back, quick, calm) = (0.40, 3.2, 2, 19, 5)
        case .pumpkin: (long, deep, back, quick, calm) = (0.26, 1.3, 0.6, 26, 8)
        case .present: (long, deep, back, quick, calm) = (0.40, 4.2, 0, 1, 1)
        default: (long, deep, back, quick, calm) = (0.34, 2, 0.6, 20, 6)
        }
        if q < 0 { return 0 }
        if q < long { return deep * sin(.pi * q / long) }
        return -back * exp(-calm * (q - long)) * sin((q - long) * quick)
    }

    /// One of them, behind Puff, its feet on row `feet`. `landed`: how long ago it came down on it; `left`: how long ago it
    /// sprang off again.
    func drawPad(_ c: inout Canvas, x: Int, feet: Int, grow: Double, landed: Double?, left: Double?) {
        guard let art else { return }
        let y = feet - padDepth, sag = landed.map(padSag) ?? 0
        let grow = left.map { min(grow, 1 - pow(max(0, ($0 - padLife + 0.3) / 0.3), 2)) } ?? grow
        switch self {
        case .pumpkin:
            // a lamp: it flickers on as Puff lands, and goes off again once it has left
            let q = landed ?? -1, out = left ?? 0
            let lit = q > 0.05 && !(q > 0.1 && q < 0.17) && !(out > 0.16 && out < 0.22) && out < 0.3
            art.drawBehind(&c, lit ? 1 : 0, x: x, y: y, grow: grow) { _ in sag }
            if lit && grow > 0.95 { art.drawBehind(&c, 2, x: x, y: y) }
        case .present:
            let press = max(0, sag), q = left ?? -1, open = 0.9
            let o = q > 0 && q < open ? sin(q / open * .pi) : 0
            let hop = q > open && q < open + 0.15 ? 1.2 * sin((q - open) / 0.15 * .pi) : 15 * o
            if o > 0 { drawSurprise(&c, art, x: x, y: y, q: q, o: o) }
            art.drawBehind(&c, 0, x: x, y: y + Int((press * 0.54 - hop).rounded()), grow: grow) { u in press * 0.42 * (1 - u * u) }
            art.drawBehind(&c, 1, x: x, y: y, grow: grow) { _ in press * 0.75 }
        case .mushroom: art.drawBehind(&c, x: x, y: y, grow: grow) { u in sag * (1 - 0.25 * u * u) }
        case .flower: art.drawBehind(&c, x: x, y: y + Int((max(0, sag) * 0.45).rounded()), grow: grow) { u in sag * (1 - u * u) }
        default: art.drawBehind(&c, x: x, y: y, grow: grow) { _ in sag }
        }
    }

    /// Out of the present: warm light, glitter and paper confetti. `q`: since the lid popped, `o`: how open it is.
    private func drawSurprise(_ c: inout Canvas, _ art: FloatArt, x: Int, y: Int, q: Double, o: Double) {
        func put(_ px: Int, _ py: Int, _ soft: UInt8) { if c.get(px, py) == 0, let col = FloatArt.col(97 + soft) { c.set(px, py, col) } }
        for i in 0..<20 {                                                // confetti first: it's in front of the light
            let d = dice(i, 1) * 0.1, z = q - d, side = i % 2 == 0 ? 1.0 : -1
            guard z > 0, z < 0.8 + dice(i, 2) * 0.2 else { continue }
            let px = side * (3 + 7 * dice(i, 3)) + side * (20 + 38 * dice(i, 4)) * (1 - exp(-2.2 * z)) / 2.2 + 0.9 * sin(z * 9 + Double(i))
            let py = -(14 + 48 * dice(i, 5)) * (1 - exp(-3 * z)) / 3 + 24 * z * z
            let cx = x + Int(px.rounded()), cy = y + 1 + Int(py.rounded()), col = UInt8(6 + i % 5)
            put(cx, cy, col)
            if sin(z * 14 + Double(i) * 2) > 0 { put(cx + 1, cy, col) } else { put(cx, cy + 1, col) }
        }
        for i in 0..<10 {
            let k = (q * 1.5 + dice(i, 6)).truncatingRemainder(dividingBy: 1), px = x + Int((dice(i, 7) * 20 - 10).rounded())
            let py = y + 1 - Int(((9 + 8 * dice(i, 8)) * k * 1.1 * o).rounded()), col = UInt8(3 + i % 3)
            put(px, py, col)
            if k < 0.45 { for (a, b) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { put(px + a, py + b, col) } }
        }
        let high = Int(13 * o)
        for up in 0..<max(0, high) {
            for dx in (-11 - up / 3)...(11 + up / 3) {
                let a = (1 - Double(up) / (13 * o)) * (1.25 - 0.4 * abs(Double(dx)) / 14)
                if a > 0.12 { put(x + dx, y + 2 - up, a > 0.75 ? 0 : a > 0.42 ? 1 : 2) }
            }
        }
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
            case .cottonCandy, .mushroom, .flower: art.draw(&c, x: 32, y: 30)
            default: art.draw(&c, x: 32, y: 46)
            }
        } else if let pic = f?.icon {
            // its own colours, in the places kept for them
            var hexes: [UInt32] = []
            for y in 0..<pic.h { for x in 0..<pic.w {
                let v = pic.cells[y * pic.w + x] & 0xffffff
                guard pic.cells[y * pic.w + x] != 0 else { continue }
                if !hexes.contains(v) { hexes.append(v) }
                if let col = Col(rawValue: Col.floatA.rawValue + UInt8(hexes.firstIndex(of: v)!)) { c.set(20 + x, 20 + y, col) }
            } }
            palette = FloatArt(solid: hexes, soft: [], parts: []).paint(palette)
            if [.bones, .koi, .fishes, .dragon, .hearts, .heartTrail, .heartSwirl, .leaves, .stardust, .stars, .bubbles].contains(f) { return (c.trimmed(0), palette) }      // drawn with a line already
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
