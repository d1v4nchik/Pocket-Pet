import Cocoa

// Bubbles and Noodle hold nothing on their way down: something happens round them instead. Bubbles trails fish, jellyfish,
// ink or ice behind it, Noodle's head comes out of a cloud or has a dragon coiling round it. That needs more room and finer
// steps than a pet's own window, so it gets clear windows of its own, over the whole screen but with only a small picture
// in them. They're there while it comes down, 30 times a second, and gone a moment after it lands.

// MARK: - The picture

/// A see-through picture, four dots to a cell so that things move smoothly.
struct FloatRaster {
    static let k = 4
    let w: Int, h: Int                           // in cells
    private(set) var px: [UInt32]                // premultiplied 0xAARRGGBB
    private(set) var used = false                // anything in it at all
    private var line: Int { w * Self.k }

    init(_ w: Int, _ h: Int) {
        self.w = w; self.h = h
        px = [UInt32](repeating: 0, count: w * h * Self.k * Self.k)
    }

    mutating func clear() {
        guard used else { return }
        used = false
        px.withUnsafeMutableBufferPointer { $0.update(repeating: 0) }
    }

    /// `c` (0xAARRGGBB) over what's there, a rectangle in dots.
    mutating func fill(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: UInt32, _ a: Double = 1) {
        let alpha = UInt32((Double(c >> 24) * a).rounded())
        let x0 = max(0, x), x1 = min(line, x + rw), y0 = max(0, y), y1 = min(h * Self.k, y + rh)
        guard alpha > 0, x0 < x1, y0 < y1 else { return }
        used = true
        func part(_ v: UInt32, _ shift: UInt32, _ by: UInt32) -> UInt32 { ((v >> shift & 255) * by / 255) << shift }
        let src = alpha << 24 | part(c, 16, alpha) | part(c, 8, alpha) | part(c, 0, alpha)
        let rest = 255 - alpha, wide = line
        px.withUnsafeMutableBufferPointer { p in
            for yy in y0..<y1 {
                for i in yy * wide + x0..<yy * wide + x1 {
                    if rest == 0 || p[i] == 0 { p[i] = src; continue }
                    let d = p[i]
                    p[i] = src &+ (part(d, 24, rest) | part(d, 16, rest) | part(d, 8, rest) | part(d, 0, rest))
                }
            }
        }
    }

    /// A picture with its middle at a spot (in cells).
    mutating func stamp(_ pic: FloatPic, _ x: Double, _ y: Double, _ a: Double = 1) {
        guard a > 0.03 else { return }
        let k = Self.k, x0 = Int((x * Double(k) - Double(pic.w * k) / 2).rounded()), y0 = Int((y * Double(k) - Double(pic.h * k) / 2).rounded())
        for r in 0..<pic.h { for i in 0..<pic.w where pic.cells[r * pic.w + i] != 0 { fill(x0 + i * k, y0 + r * k, k, k, pic.cells[r * pic.w + i], a) } }
    }

    /// The same, turned by `angle` (clockwise). `cell`: how big one of its cells is; `at` can bend it: from a spot in the
    /// picture's room to a spot in the picture.
    mutating func turned(_ pic: FloatPic, _ x: Double, _ y: Double, _ angle: Double, cell: Double = 1, reach: Double,
                         at: (Double, Double) -> (Double, Double)) {
        let k = Double(Self.k), ca = cos(angle) / cell, sa = sin(angle) / cell
        for py in Int((y - reach) * k)...Int((y + reach) * k) {
            for pxl in Int((x - reach) * k)...Int((x + reach) * k) {
                var n = 0.0, a = 0.0, r = 0.0, g = 0.0, b = 0.0
                for q in 0..<4 {                             // four looks for each dot: smooth edges
                    let dx = (Double(pxl) + (q & 1 == 0 ? 0.25 : 0.75)) / k - x, dy = (Double(py) + (q < 2 ? 0.25 : 0.75)) / k - y
                    let (u, v) = at(dx * ca + dy * sa, dy * ca - dx * sa)
                    let i = Int(u.rounded(.down)), j = Int(v.rounded(.down))
                    guard i >= 0, i < pic.w, j >= 0, j < pic.h else { continue }
                    let c = pic.cells[j * pic.w + i], ca = Double(c >> 24)
                    guard c != 0 else { continue }
                    n += 1; a += ca; r += Double(c >> 16 & 255) * ca; g += Double(c >> 8 & 255) * ca; b += Double(c & 255) * ca
                }
                guard n > 0 else { continue }
                fill(pxl, py, 1, 1, UInt32(a / 4) << 24 | UInt32(r / a) << 16 | UInt32(g / a) << 8 | UInt32(b / a))
            }
        }
    }

    /// A round dot in whole cells, lighter on top if `light` is given.
    mutating func disc(_ x: Double, _ y: Double, _ r: Double, _ c: UInt32, light: UInt32? = nil) {
        let k = Self.k, x0 = Int((x * Double(k)).rounded()) - k / 2, y0 = Int((y * Double(k)).rounded()) - k / 2, n = Int(r)
        for j in -n...n {
            let half = Int((r * r - Double(j * j)).squareRoot())
            fill(x0 - half * k, y0 + j * k, (2 * half + 1) * k, k, 0xff000000 | (Double(j) < -r * 0.35 ? light ?? c : c))
        }
    }

    /// Soft puffs that melt together into three flat tones (ink, smoke).
    mutating func puffs(_ all: [Puff], tones: [(over: Float, c: UInt32)], t: Double, flat: Double = 1) {
        let fw = w * 2, fh = h * 2
        var lo = fh, hi = 0, field = [Float](repeating: 0, count: fw * fh)
        field.withUnsafeMutableBufferPointer { f in
            for q in all where q.r > 0.3 && q.dark > 0 {
                let x0 = max(0, Int((q.x - 1.6 * q.r) * 2)), x1 = min(fw, Int((q.x + 1.6 * q.r) * 2) + 2)
                let y0 = max(0, Int((q.y - 1.6 * q.r / flat) * 2)), y1 = min(fh, Int((q.y + 1.6 * q.r / flat) * 2) + 2)
                guard x0 < x1, y0 < y1 else { continue }
                lo = min(lo, y0); hi = max(hi, y1)
                let r = Float(q.r), dark = Float(q.dark), ph = Float(q.ph), age = Float(q.age), reach = (1.56 * r) * (1.56 * r)
                for yy in y0..<y1 {
                    let dy = (Float(yy) / 2 - Float(q.y)) * Float(flat)
                    for xx in x0..<x1 {
                        let dx = Float(xx) / 2 - Float(q.x), d2 = dx * dx + dy * dy
                        if d2 > reach { continue }
                        let v = 1.25 - d2.squareRoot() / r - 0.165 * wave(dx * 1.13 + dy * 0.6 + ph + age * 2) - 0.14 * wave(dy * 1.3 - dx * 0.5 + ph * 2 - age * 1.6)
                        if v > 0 { f[yy * fw + xx] += dark * min(1, v) }
                    }
                }
            }
        }
        guard lo < hi else { return }
        for yy in lo..<hi {
            var xx = 0
            while xx < fw {                                  // runs of one tone at a time
                let tone = tones.last { field[yy * fw + xx] > $0.over }?.c, from = xx
                repeat { xx += 1 } while xx < fw && tones.last(where: { field[yy * fw + xx] > $0.over })?.c == tone
                if let tone { fill(from * 2, yy * 2, (xx - from) * 2, 2, tone) }
            }
        }
    }
    struct Puff { var x, y, r, dark, ph, age: Double }
}

/// A sine out of a table: the ink asks for thousands of them.
private let waves = (0..<512).map { Float(sin(Double($0) / 512 * 2 * .pi)) }
@inline(__always) private func wave(_ v: Float) -> Float {
    waves.withUnsafeBufferPointer { $0[Int((v * (512 / (2 * .pi))).rounded(.down)) & 511] }
}

private func ease(_ u: Double) -> Double { let u = clamp(u, 0, 1); return u * u * (3 - 2 * u) }

/// Pictures for these effects that are too small to be in FloatArt.swift.
let bubblePics: [FloatPic] = [
    FloatPic([0xdff4ff], ["A"]),
    FloatPic([0xdff4ff, 0xffffff], [".A.", "ABA", ".A."]),
    FloatPic([0xdff4ff, 0xffffff, 0xa9dcf5], [".AAA.", "ABCCA", "ACCCA", "ACCCA", ".AAA."]),
    FloatPic([0xdff4ff, 0xffffff, 0xa9dcf5], ["..AAA..", ".ACCCA.", "ABBCCCA", "ABCCCCA", "ACCCCCA", ".ACCCA.", "..AAA.."]),
]
/// Leaves in three greens, six turns each, and stars in three colours, from a speck to a big one.
let leafPics: [FloatPic] = [[0x27532f, 0xa6e08c, 0x6cbf5a, 0x3f8a3c], [0x3f6328, 0xc6ec8f, 0x93cf5e, 0x5f9a3a], [0x1c4a33, 0x86cf8c, 0x4fa857, 0x2f7a40]].flatMap { c in [
    ["....AA.", "..AABBA", ".ABBCDA", "ABCDCA.", "ACDCA..", "ADAA...", ".A....."],
    ["..AAA...", ".ABBBAA.", "ABCCCCDA", ".ADCCAA.", "..AAA..."],
    [".AA....", "ABBAA..", "ADCBBA.", ".ACDCBA", "..ACDCA", "...AADA", ".....A."],
    [".AAAAAA.", "ABCCCCDA", ".AAAAAA."],
    ["..A..", ".ABA.", "ABCCA", "ABDCA", "ACDCA", ".ACA.", ".ADA.", "..A.."],
    [".AAAAAA.", "ABCCCCDA", ".AAAAAA."],
].map { FloatPic(c, $0) } }
let starPics: [FloatPic] = [[0x9a6a14, 0xfff6cc, 0xffd84a, 0xeba526], [0xa84a80, 0xfff0f8, 0xffa9d0, 0xee7fb2], [0x4a72b0, 0xf0f8ff, 0x9ad4ff, 0x7fb0f0]].flatMap { c in [
    ["C"],
    [".C.", "CBC", ".C."],
    ["...A...", ".AABAA.", "ABCCCDA", ".ACCDA.", ".ADADA.", "..A.A.."],
    ["....A....", "...ABA...", ".AAACAAA.", "ABCCCCCDA", ".ABCCCDA.", "..ACCDA..", ".ACDACDA.", "..AA.AA.."],
].map { FloatPic(c, $0) } }
/// A star of one of the colours, bigger the more there is of it (0 to 1).
private func star(_ colour: Int, _ v: Double) -> FloatPic? { v > 0.08 ? starPics[colour * 4 + min(3, Int(v * 4))] : nil }
private let bulbs: [(glow: UInt32, pic: FloatPic)] = [(0xff5f6a, 0xa8323c), (0xffd65a, 0xa8781e), (0x7cc8ff, 0x3a6ea8), (0x7fe08a, 0x37834a)].map { (c: (UInt32, UInt32)) in
    (c.0, FloatPic([c.1, c.0, 0xffffff], ["..A..", ".ABA.", "ABCBA", ".ABA.", "..A.."]))
}
private let rainbow: [UInt32] = [0xf0565a, 0xff9a3d, 0xffd84a, 0x6cc95f, 0x4fa9f0, 0x9a6ad8]
private let koi = floatPics["koi"]!, fish = floatPics["fish"]!, bonePics = floatPics["bones"]!, dragonHead = floatPics["dragonHead"]![0],
            heartPics = floatPics["hearts"]!, petalPics = floatPics["petals"]!, butterflyPics = floatPics["butterflies"]!,
            blossomPics = floatPics["blossoms"]!, batPics = floatPics["bats"]!, specks = floatPics["goldSpecks"]!, flakes = floatPics["flakes"]!

// MARK: - Off the dandelion

/// Seeds that come loose from the dandelion's rim and drift off on the wind, turning over as they go.
struct DandelionSeeds {
    static let w = 84, h = 42, mid = (x: 42.0, y: 34.0)                      // the middle of the dandelion in the picture
    private static let every = 4.0 / 9, life = 2.6
    private static let pics: [FloatPic] = [
        FloatPic([0xffffff, 0xc3cad9, 0xaab2c4, 0x8a5530], ["B...B", ".A.A.", "..A..", "..C..", "..C..", "..D.."]),
        FloatPic([0xffffff, 0xc3cad9, 0xaab2c4, 0x8a5530], ["..B.B", "B.AA.", ".AA..", "..C..", "...C.", "....D"]),
        FloatPic([0xffffff, 0xc3cad9, 0xaab2c4, 0x8a5530], ["B.B..", ".AA.B", "..AA.", "..C..", ".C...", "D...."]),
    ]
    var landed: Double?

    /// `wind`: 1 to the right, -1 to the left. `lag`: how far the middle of its swaying is from where it is now, in cells;
    /// a loose seed doesn't sway along any more.
    func draw(_ r: inout FloatRaster, wind: Double, lag: Double, t: Double) {
        for i in max(0, Int((t - Self.life) / Self.every))...max(0, Int(t / Self.every)) {
            let t0 = Double(i) * Self.every, age = t - t0, u = age / Self.life, k = Double(i % 4)
            guard u > 0, u < 1, t0 < landed ?? .infinity else { continue }
            let a = -1.25 + 0.55 * sin(Double(i) * 2.7), turn = [0, 1, 0, 2, 0, 1, 1, 1][(i % 4 * 3 + Int(age * 2)) % 8]
            r.stamp(Self.pics[turn], Self.mid.x + lag * ease(u) + wind * (cos(a) * 8.5 + u * 24 + 2.2 * sin(age * 2.4 + k)),
                    Self.mid.y + sin(a) * 8.5 - u * 11 + 1.6 * sin(age * 3.1 + k * 2), 1 - ease((u - 0.8) / 0.2))
        }
    }
}

// MARK: - Under Puff

/// The things Puff hops down on, in a picture of their own: finer steps than its window has, and room for what flies off.
struct PuffPads {
    static let w = 128, h = 112
    /// Where Puff's hooves are when it stands on it (in cells, down is down), and when it came, was landed on and left.
    struct Pad { var x, y, born: Double; var landed, left: Double? }
    var pads: [Pad] = []
    private(set) var origin = (x: 0, y: 0)
    private let art: FloatArt, kind: Floater
    /// Each piece in its own colours with a line round it, and where its top left corner is from Puff's hooves.
    private let pieces: [(pic: FloatPic, x: Int, y: Int)]
    private static let goes = 0.62                                       // how long it's still there after Puff has left

    init(_ kind: Floater, _ art: FloatArt) {
        self.kind = kind; self.art = art
        let deep = [.cottonCandy, .flower, .present].contains(kind) ? 2 : 1       // its hooves are this far into it
        pieces = art.parts.enumerated().map { n, p in
            let colours = art.solid.map { 0xff000000 | $0 } + [UInt32](repeating: 0, count: 26 - art.solid.count) + art.soft
            let wide = p.rows[0].utf8.count + 2, rows = p.rows.map { Array($0.utf8) }
            var cells = [UInt32](repeating: 0, count: wide * (rows.count + 2))
            for (y, row) in rows.enumerated() { for (x, ch) in row.enumerated() where ch != 46 {
                cells[(y + 1) * wide + x + 1] = colours[ch < 91 ? Int(ch) - 65 : Int(ch) - 71]
            } }
            if !(kind == .pumpkin && n == 2) {                              // (the pumpkin's glow has none)
                let shape = cells
                for i in shape.indices where shape[i] == 0 {
                    let x = i % wide
                    if x > 0 && shape[i - 1] != 0 || x < wide - 1 && shape[i + 1] != 0 || i >= wide && shape[i - wide] != 0 || i + wide < shape.count && shape[i + wide] != 0 { cells[i] = 0xff2b2738 }
                }
            }
            return (FloatPic(wide, cells), p.x - 1, p.y - 1 - deep)
        }
    }

    mutating func tidy(_ t: Double) { let long = Self.goes + (kind == .pillow ? 0.65 : 0); pads.removeAll { t - ($0.left ?? t) > long } }      // (its feathers are still coming down)

    /// `x`, `y`: where Puff is.
    mutating func draw(_ r: inout FloatRaster, x: Double, y: Double, t: Double) {
        origin = (Int(x) - Self.w / 2, Int(y) - 68)
        for pad in pads { draw(&r, pad, pad.x - Double(origin.x), pad.y - Double(origin.y), t) }
    }

    private func draw(_ r: inout FloatRaster, _ pad: Pad, _ x: Double, _ y: Double, _ t: Double) {
        let q = pad.landed.map { t - $0 } ?? -1, left = pad.left.map { t - $0 } ?? -1, sag = kind.padSag(q)
        // it pops up a little too big and settles, and goes the same way: a bit bigger, then gone
        let u = (t - pad.born) / 0.26, come = u >= 1 ? 1 : 1 + 2.7 * pow(u - 1, 3) + 1.7 * pow(u - 1, 2)
        let v = clamp((left - Self.goes + 0.22) / 0.22, 0, 1), size = max(0, come) * (1 - 2.7 * v * v * v + 1.7 * v * v)
        if kind == .pillow { feathers(&r, x, y, left) }
        guard size > 0.04 else { return }
        switch kind {
        case .mushroom:
            piece(&r, 0, x, y, size, sag, wide: 0.5) { 1 - 0.3 * $0 * $0 }
            bits(&r, x, y, q, 14, [0xfff3dff0, 0xfff7e6c8], life: 0.75, out: 34, up: 16, down: 26, from: 9)
        case .flower:
            // its petals fold up round Puff as it sinks into the middle, and swing down as it leaves
            piece(&r, 0, x, y, size, sag, wide: -0.35) { 1 - 1.7 * $0 * $0 }
            bits(&r, x, y, q, 12, [0xffffe88a, 0xffffd23f], life: 0.7, out: 24, up: 30, down: 50, from: 4)
            petals(&r, x, y, left)
        case .cottonCandy: candy(&r, x, y, size, sag, left)
        case .pumpkin:
            // a lamp: it flickers on as Puff lands, and goes off again once it has left
            let lit = q > 0.05 && !(q > 0.1 && q < 0.16) && !(left > 0.2 && left < 0.26) && left < 0.34
            if lit { piece(&r, 2, x, y, size * (1 + 0.05 * max(0, sag) / 3), 0, wide: 0) { _ in 1 } }
            piece(&r, lit ? 1 : 0, x, y, size, sag, wide: 0.7) { 1 - 0.15 * $0 * $0 }
            if lit { bits(&r, x, y, q - 0.05, 12, [0xffffd23f, 0xffffa03a, 0xfffff3b0], life: 0.7, out: 38, up: 34, down: 44, from: 9) }
        case .bun:
            piece(&r, 0, x, y, size, sag, wide: 0.9) { 1 - 0.3 * $0 * $0 }
            steam(&r, x, y, q)
        case .pillow:
            // Puff sinks right in and its edges come up round it; let go, it shoots up tall and jiggles till it's calm
            puffs(&r, x, y, q)
            piece(&r, 0, x, y, size, sag, wide: 0.5) { 1 - 1.15 * $0 * $0 }
        case .present: present(&r, x, y, size, max(0, sag), left)
        default: break
        }
    }

    /// One of its pieces, `size` times as big (from the middle of its bottom row), pressed down by `sag` rows: as much of
    /// that as `at` says from the middle (0) to the edge (1). `wide`: how much it spreads to the sides for that.
    private func piece(_ r: inout FloatRaster, _ n: Int, _ x: Double, _ y: Double, _ size: Double, _ sag: Double, wide: Double, at: (Double) -> Double) {
        let p = pieces[n], w = p.pic.w, h = p.pic.h, half = Double(w) / 2, mid = x + Double(p.x) + half, bottom = y + Double(p.y + h)
        let spread = size * (1 + wide * sag / Double(h)), k = Double(FloatRaster.k)
        for i in 0..<w {
            guard let first = (0..<h).first(where: { p.pic.cells[$0 * w + i] != 0 }) else { continue }
            let tall = Double(h - first), high = max(1, tall - sag * at(abs((Double(i) + 0.5 - half) / half))) / tall * size
            let x0 = Int(((mid + (Double(i) - half) * spread) * k).rounded()), x1 = Int(((mid + (Double(i + 1) - half) * spread) * k).rounded())
            for j in first..<h where p.pic.cells[j * w + i] != 0 {
                let y0 = Int(((bottom - Double(h - j) * high) * k).rounded()), y1 = Int(((bottom - Double(h - j - 1) * high) * k).rounded())
                r.fill(x0, y0, x1 - x0, y1 - y0, p.pic.cells[j * w + i])
            }
        }
    }

    /// Little bits that jump out from under its hooves, `q` seconds after it came down.
    private func bits(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ q: Double, _ n: Int, _ colours: [UInt32], life: Double, out: Double, up: Double, down: Double, from: Double) {
        guard q > 0, q < life else { return }
        for i in 0..<n {
            let side = i % 2 == 0 ? 1.0 : -1, long = life * (0.6 + 0.4 * dice(i, 1)), slow = 1 - exp(-3 * q)
            guard q < long else { continue }
            let px = x + side * (from * (0.4 + 0.6 * dice(i, 2)) + out * (0.3 + 0.7 * dice(i, 3)) * slow / 3)
            let py = y - 1 - up * (0.4 + 0.6 * dice(i, 4)) * slow / 3 * 2 + down * q * q * 0.6
            let k = q > long * 0.7 ? 2 : 4                                    // smaller, then gone
            r.fill(Int(px * 4), Int(py * 4), k, k, colours[i % colours.count])
        }
    }

    /// Steam pressed out of the bun on both sides, rising and thinning out.
    private func steam(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ q: Double) {
        for i in 0..<8 {
            let side = i % 2 == 0 ? 1.0 : -1, z = q - 0.05 * Double(i / 2), long = 0.95
            guard z > 0, z < long else { continue }
            let px = x + side * (10 + Double(i / 2) * 1.6 + 11 * (1 - exp(-3 * z))) + 1.1 * sin(z * 7 + Double(i))
            puff(&r, px, y + 5 - Double(i / 2) * 2.4 - 15 * z, 2.7 * min(1, z / 0.12) * (1 - 0.75 * pow(z / long, 2)), 0xffffffff, 0.8 * (1 - pow(z / long, 2)))
        }
    }

    /// The air it's sat out of: a low row of soft puffs, out to both sides.
    private func puffs(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ q: Double) {
        for i in 0..<8 {
            let side = i % 2 == 0 ? 1.0 : -1, k = Double(i / 2), z = q - 0.03 * k, long = 0.42 + 0.06 * k
            guard z > 0, z < long else { continue }
            let u = z / long, px = x + side * (10 + 2 * k + (9 + 3 * k) * (1 - pow(1 - u, 3)))
            puff(&r, px, y + 6 - 1.4 * k - 2.5 * u, (3 - 0.35 * k) * min(1, z / 0.06) * (1 - u * u), i % 4 < 2 ? 0xffffffff : 0xffffe3ec, 0.95 - 0.3 * u)
        }
    }

    /// Down feathers, `q` seconds after it threw Puff up: they shoot up after it, hang there and rock slowly down.
    private func feathers(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ q: Double) {
        guard q > 0 else { return }
        let shapes = [["....XX", "..XWWX", ".XWWS.", "XWS...", "S....."], ["......", "...XXX", "XXWWWW", "SSSSS.", "......"], ["XX....", "XWWX..", ".SWWX.", "...SWX", ".....S"]]
        for i in 0..<14 {
            let side = i % 2 == 0 ? 1.0 : -1, long = 0.8 + 0.42 * dice(i, 1), z = q - 0.012 * Double(i / 2)
            guard z > 0, z < long else { continue }
            let rock = sin(z * 7 + Double(i) * 1.1), k = z > long - 0.14 ? 1 : i % 3 == 0 ? 3 : 2, pink = i % 3 == 1
            let px = x + side * (3 + 5 * dice(i, 2) + (5 + 20 * dice(i, 3)) * (1 - exp(-4 * z))) + 2.2 * rock * min(1, z * 3)
            let py = y - 2 - (14 + 18 * dice(i, 4)) * (1 - exp(-6 * z)) + 15 * z * z + 5 * z
            for (b, row) in shapes[rock > 0.4 ? 0 : rock < -0.4 ? 2 : 1].enumerated() { for (a, ch) in row.enumerated() where ch != "." {
                let c: UInt32 = ch == "S" ? (pink ? 0xfff7a4c2 : 0xffc9bfe6) : ch == "W" ? (pink ? 0xffffd3e2 : 0xffffffff) : pink ? 0xffffe3ec : 0xfff1ecff
                r.fill(Int(px * 4) + a * k, Int(py * 4) + b * k, k, k, c)
            } }
        }
    }

    private func puff(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ size: Double, _ c: UInt32, _ a: Double) {
        let n = Int((size * 4).rounded(.up))
        for j in -n...n where j % 2 == 0 {
            let half = (Double(n * n - j * j)).squareRoot(); if half < 1 { continue }
            r.fill(Int(x * 4) - Int(half) / 2 * 2, Int(y * 4) + j, Int(half) / 2 * 4, 2, c, a)
        }
    }

    /// Petals that come loose as Puff leaves the flower, and flutter down.
    private func petals(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ q: Double) {
        guard q > 0 else { return }
        for i in 0..<6 {
            let side = i % 2 == 0 ? 1.0 : -1, long = 0.42 + 0.2 * dice(i, 5)
            guard q < long else { continue }
            let px = x + side * (5 + 5 * dice(i, 6) + 11 * (1 - exp(-2.5 * q))) + 1.4 * sin(q * 8 + Double(i)), py = y - (10 + 8 * dice(i, 7)) * (1 - exp(-5 * q)) + 22 * q * q
            r.stamp(petalPics[Int(q * 11 + Double(i)) % 6], px, py)
        }
    }

    /// Cotton candy: Puff sinks into it, and as it leaves it comes apart into three tufts that drift off, like the cloud.
    private func candy(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ size: Double, _ sag: Double, _ left: Double) {
        guard left > 0 else {
            piece(&r, 0, x, y, size, sag, wide: 0.45) { 1 - 0.75 * $0 * $0 }
            return
        }
        let u = left / Self.goes, far = 1 - pow(1 - u, 2), k = pow(max(0, 1 - u), 0.6)
        let lumps: [(x: Double, y: Double, r: Double)] = [(-3.6, 1, 2.9), (0.2, -0.8, 3.8), (4, 1.2, 2.7), (0, 2, 3)]
        func fluff(_ i: Int, _ j: Int) -> Bool { j <= 4 && lumps.contains { hypot(Double(i) - $0.x, Double(j) - $0.y) <= $0.r } }
        for part in [0, 2, 1] {
            let side = Double(part - 1), cx = x + side * (10 + far * 11), cy = y + 3 - far * (part == 1 ? 7 : 4), flip = part == 2 ? -1 : 1
            for j in -6...6 {
                for i in -8...8 {
                    let a = i * flip, inside = fluff(a, j)
                    guard inside || fluff(a - 1, j) || fluff(a + 1, j) || fluff(a, j - 1) || fluff(a, j + 1) else { continue }
                    let c: UInt32 = !inside ? 0xff2b2738 : !fluff(a, j - 1) ? 0xffffdbe9 : !fluff(a, j + 2) ? 0xfff093ba : 0xffffbcd6
                    let x0 = Int(((cx + Double(i) * k) * 4).rounded()), x1 = Int(((cx + Double(i + 1) * k) * 4).rounded())
                    let y0 = Int(((cy + Double(j) * k) * 4).rounded()), y1 = Int(((cy + Double(j + 1) * k) * 4).rounded())
                    r.fill(x0, y0, x1 - x0, y1 - y0, c)
                }
            }
        }
    }

    /// The present: the lid throws Puff up, and out come light, glitter and paper.
    private func present(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ size: Double, _ press: Double, _ q: Double) {
        let open = 0.46, o = q > 0 && q < open ? pow(sin(pow(q / open, 0.7) * .pi), 0.8) : 0
        let hop = q > open && q < open + 0.1 ? 1.2 * sin((q - open) / 0.1 * .pi) : 15 * o, tilt = 2.2 * o * sin(q * 14)
        if o > 0 {
            for i in 0..<Int(13 * o) {                                       // the light
                let up = Double(i), a = 1 - up / (13 * o), half = 10 + up / 3
                r.fill(Int((x - half) * 4), Int((y - up) * 4), Int(half * 8), 4, 0xffffe07a, a * 0.75)
                r.fill(Int((x - half * 0.6) * 4), Int((y - up) * 4), Int(half * 4.8), 4, 0xfffff6c8, a * 0.7)
            }
        }
        if q > 0 {
            let paper = art.soft.suffix(5).map { $0 }
            for i in 0..<26 {
                let z = q - dice(i, 1) * 0.08, side = i % 2 == 0 ? 1.0 : -1
                guard z > 0, z < 0.42 + dice(i, 2) * 0.2 else { continue }
                let px = x + side * (3 + 7 * dice(i, 3)) + side * (20 + 44 * dice(i, 4)) * (1 - exp(-2.2 * z)) / 2.2 + 0.9 * sin(z * 9 + Double(i))
                let py = y - (24 + 62 * dice(i, 5)) * (1 - exp(-3 * z)) / 3 + 26 * z * z, flat = sin(z * 14 + Double(i) * 2) > 0
                r.fill(Int(px * 4), Int(py * 4), flat ? 8 : 4, flat ? 4 : 8, paper[i % paper.count])
            }
        }
        // the box gives, its lid goes down with Puff
        piece(&r, 1, x, y, size, press * 0.6, wide: 0.5) { _ in 1 }
        piece(&r, 0, x + tilt, y + (press * 0.6 - hop) * size, size, press * 0.4, wide: 0.2) { 1 - $0 * $0 }
    }
}

// MARK: - Behind the shark

/// Where the shark has been, in cells (down is down), and what follows it there.
struct SharkTrail {
    static let w = 112, h = 92
    /// How fast it usually goes: the things behind it keep their distance when it slows down.
    private static let speed = 27.0
    private var way: [(x: Double, y: Double, far: Double)] = []      // `far`: how far it had swum by then
    private var tails: [(x: Double, y: Double, t: Double)] = []
    private var ice: [(x: Double, y: Double, t0: Double, kind: Int, part: Int)] = [], nextIce = 0.0, iced = 0
    private(set) var origin = (x: 0, y: 0)                           // the picture's top left corner, in whole cells
    var landed: Double?
    private var up = 1.0                                             // -1 if it set off to the left, so the rainbow's red is on top either way

    mutating func swim(x: Double, y: Double, tail: (Double, Double), t: Double) {
        if let l = way.last {
            let d = hypot(x - l.x, y - l.y)
            if d > 0.2 { way.append((x, y, l.far + d)) }
        } else { way.append((x, y, 0)) }
        if way.count == 8 { up = x < way[0].x ? -1 : 1 }
        if way.count > 600 { way.removeFirst(200) }
        // the end of its tail, without the little jumps between the drawings
        let l = tails.last, soft = 0.3
        tails.append((l.map { $0.x + (tail.0 - $0.x) * soft } ?? tail.0, l.map { $0.y + (tail.1 - $0.y) * soft } ?? tail.1, t))
        if tails.count > 200 { tails.removeFirst(80) }
        // the shark sits towards one end of the picture, so there's room for what's behind it
        let h = heading(0)
        let gx = x - 30 * cos(h) - Double(Self.w) / 2, gy = y - 28 * sin(h) - Double(Self.h) / 2
        origin = way.count < 3 ? (Int(gx), Int(gy)) : (origin.x + Int((gx - Double(origin.x)) * 0.12), origin.y + Int((gy - Double(origin.y)) * 0.12))
    }

    /// The spot `d` cells back along its way, `side` cells to the side of it.
    private func at(_ d: Double, _ side: Double) -> (x: Double, y: Double) {
        let (x, y) = spot(d), h = heading(d)
        return (x - sin(h) * side - Double(origin.x), y + cos(h) * side - Double(origin.y))
    }
    private func spot(_ d: Double) -> (Double, Double) {
        guard let l = way.last, way.count > 1 else { return (way.last?.x ?? 0, way.last?.y ?? 0) }
        let far = l.far - d
        if far <= way[0].far {                               // before it began: straight on back
            let b = way[min(way.count - 1, 12)], a = way[0], len = max(0.1, hypot(b.x - a.x, b.y - a.y)), back = way[0].far - far
            return (a.x - (b.x - a.x) / len * back, a.y - (b.y - a.y) / len * back)
        }
        var lo = 0, hi = way.count - 1
        while hi - lo > 1 { let m = (lo + hi) / 2; if way[m].far <= far { lo = m } else { hi = m } }
        let u = (far - way[lo].far) / max(0.001, way[hi].far - way[lo].far)
        return (way[lo].x + (way[hi].x - way[lo].x) * u, way[lo].y + (way[hi].y - way[lo].y) * u)
    }
    private func heading(_ d: Double) -> Double { let a = spot(d + 2.5), b = spot(max(0, d - 2.5)); return atan2(b.1 - a.1, b.0 - a.0) }
    /// Where its tail was at a moment.
    private func tail(_ when: Double) -> (x: Double, y: Double)? {
        guard let i = tails.lastIndex(where: { $0.t <= when }) else { return nil }
        return (tails[i].x - Double(origin.x), tails[i].y - Double(origin.y))
    }

    mutating func draw(_ r: inout FloatRaster, _ kind: Floater, t: Double) {
        switch kind {
        case .jellyfish:
            bubbles(&r, t)
            for (j, s) in Self.school.enumerated() {
                let p = swimmer(j, s, t, wide: 1.1, back: 1.12), v = visit(j, t)
                if v.size > 0.08 { jelly(&r, j, p.x, p.y, t, v.size) }
                inBubble(&r, j, p.x, p.y + 1, 7.5 * Self.jellies[j], v)
            }
        case .fishes, .koi:
            bubbles(&r, t)
            for (j, s) in Self.school.enumerated() {
                let p = swimmer(j, s, t), beat = t * Double(13 + j % 3) + Double(j) * 1.3, pic = (kind == .koi ? koi : fish)[j], half = Double(pic.h) / 2, v = visit(j, t)
                defer { inBubble(&r, j, p.x, p.y, Double(pic.w) / 2 + 2, v) }
                guard v.size > 0.08 else { continue }
                let squeeze = 0.72 + 0.28 * cos(beat)                // the tail end narrows and widens as it beats
                let l = Self.lean(p.a)
                r.turned(pic, p.x, p.y, l.angle - 4 * sin(beat) * .pi / 180, cell: v.size, reach: 8.5 * max(0.3, v.size)) { u, v in
                    let u = u * l.flip
                    return (u >= -2 ? u + 5 : 3 + (u + 2) / squeeze, v + half)
                }
            }
        case .bones: bones(&r, t)
        case .iceNeedles: needles(&r, t)
        case .bubbles: bubbles(&r, t, alone: true)
        case .stars:
            for i in max(0, Int((t - 1.8) / 0.095))...max(0, Int(t / 0.095)) {
                let t0 = Double(i) * 0.095, age = t - t0, u = age / (1.1 + 0.7 * dice(i, 31))
                guard u > 0, u < 1, t0 < landed ?? .infinity, let p = tail(t0) else { continue }
                let side = (i % 2 == 0 ? 1 : -1) * (2 + 9 * dice(i, 32)) * (0.5 + 0.7 * u), h = headingThen(t0)
                let big = [0.3, 0.45, 0.6, 0.74, 0.95][Int(dice(i, 33) * 5)] * ease(age / 0.18) * (1 - ease((u - 0.4) / 0.6))
                if let pic = star(Int(dice(i, 34) * 3), big) { r.stamp(pic, p.x - sin(h) * side, p.y + cos(h) * side + u * (6 * dice(i, 35) - 3)) }
            }
        case .rainbow: ribbon(&r, t)
        case .surf: surf(&r, t)
        case .heartTrail:
            shed(t, every: 0.34, life: 2.3, wide: 11) { k, x, y, u, a, _ in r.stamp(heartPics[k % 3 * 3 + [0, 1, 1, 2][k / 3]], x, y - u * 9, a) }
        case .blossoms:
            shed(t, every: 0.085, life: 2.2, wide: 13) { k, x, y, u, a, b in
                let pic = [3, 5, 8].contains(k) ? blossomPics[k > 5 ? 5 : 4] : k % 2 == 1 ? petalPics[k % 4 * 6 + Int(b * 6 + t * 5) % 6] : blossomPics[k % 4]
                r.stamp(pic, x, y + u * 6, a)
            }
        default: break
        }
    }

    /// Two lines of foam that spread out behind it, with spray close to its tail.
    private func surf(_ r: inout FloatRaster, _ t: Double) {
        let step = 1.0 / 22, life = 1.85
        for i in max(0, Int((t - life) / step))...max(0, Int(t / step)) {
            let t0 = Double(i) * step, age = t - t0, u = age / life
            guard u > 0, u < 1, t0 < landed ?? .infinity, let p = tail(t0) else { continue }
            let h = headingThen(t0), fade = 1 - u * u
            func spot(_ side: Double, _ back: Double = 0) -> (Double, Double) { (p.x - sin(h) * side - cos(h) * back, p.y + cos(h) * side - sin(h) * back) }
            if i % 2 == 0, age < 1.3 { let q = spot(5 * (dice(i, 45) - 0.5)); r.fill(Int(q.0 * 4), Int(q.1 * 4), 4, 8, 0xbe9fe0ff, 1 - age / 1.3) }
            for s in [-1, 1] {
                let j = i * 7 + s, big = (2.5 - 1.1 * u) * pow(dice(j, 41), 0.8), n = Int(big)
                let q = spot(Double(s) * (1.25 + 7.9 * age) + (2 + 3 * u) * (dice(j, 42) - 0.5), 3 * (dice(j, 43) - 0.5)), x = Int((q.0 * 4).rounded()), y = Int((q.1 * 4).rounded())
                for a in -n...n {
                    let half = Int((big * big - Double(a * a)).squareRoot())
                    r.fill(x - half * 4, y + a * 4, (2 * half + 1) * 4, 4, dice(j, 44) > 0.35 ? 0xebffffff : 0xebc8efff, fade)
                }
            }
            if i % 3 == 0, age < 0.87 {                                      // spray
                let s = dice(i, 46) > 0.5 ? 1.0 : -1, q = spot(s * (2 + 20 * age)), dots = age > 0.45 ? 4 : 6
                r.fill(Int(q.0 * 4), Int((q.1 - 15 * age + 22 * age * age) * 4), dots, dots, 0xffffffff)
            }
        }
    }

    /// Each one comes in a bubble that swells till it pops, and springs out of it; a while later the next. When the shark is
    /// down, they go the same way. `size`: how big it is, `bubble`: how big the bubble round it, `burst`: since that popped.
    private func visit(_ j: Int, _ t: Double) -> (size: Double, bubble: Double, burst: Double?, gone: Bool) {
        let from = 0.15 + 0.3 * Double(j), q = t - from, swell = 0.45
        guard q > 0, from < landed ?? .infinity else { return (0, 0, nil, false) }
        if q < swell { return (0.45 * ease(q / swell), ease(q / swell), nil, false) }
        let p = q - swell, size = 1 - 0.55 * exp(-6.5 * p) * cos(15 * p)
        var e = -1.0
        if let l = landed { let start: Double = max(l + 0.1 + 0.15 * Double(j), from + swell + 0.3); e = t - start }
        if e > 0.4 { return (0, 0, e - 0.4, true) }
        if e > 0 { return (size * (1 - 0.55 * ease(e / 0.3)), ease(e / 0.25), nil, false) }
        return (size, 0, p, false)
    }

    /// The bubble one comes or goes in (`big`: from its middle to its rim), the drops as it pops, and what's left at the end.
    private func inBubble(_ r: inout FloatRaster, _ j: Int, _ x: Double, _ y: Double, _ big: Double, _ v: (size: Double, bubble: Double, burst: Double?, gone: Bool)) {
        if v.bubble > 0.1 {
            let rad = big * v.bubble, n = Int(rad), x0 = Int((x * 4).rounded()), y0 = Int((y * 4).rounded())
            func half(_ row: Int, _ rad: Double) -> Int { Int(max(0, rad * rad - Double(row * row)).squareRoot().rounded()) }
            for row in -n...n {
                let out = half(row, rad), next = abs(row) == n ? 0 : max(0, min(out - 1, half(abs(row) + 1, rad)))      // the rim, one cell wide
                if abs(row) == n { r.fill(x0 - out * 4, y0 + row * 4, (2 * out + 1) * 4, 4, 0xffdff4ff); continue }
                r.fill(x0 - out * 4, y0 + row * 4, (out - next) * 4, 4, 0xffdff4ff)
                r.fill(x0 + (next + 1) * 4, y0 + row * 4, (out - next) * 4, 4, 0xffdff4ff)
                r.fill(x0 - next * 4, y0 + row * 4, (2 * next + 1) * 4, 4, 0x58a9dcf5)
            }
            if rad > 3 { r.fill(x0 - (n / 2 + 1) * 4, y0 - (n / 2 + 1) * 4, 8, 4, 0xffffffff); r.fill(x0 - (n / 2 + 1) * 4, y0 - n / 2 * 4, 4, 4, 0xffffffff) }
        }
        guard let q = v.burst else { return }
        if q < 0.2 {
            for k in 0..<8 {
                let a = Double(k) * .pi / 4 + 0.3, far = big + 14 * q
                r.stamp(bubblePics[q < 0.1 && k % 2 == 0 ? 1 : 0], x + cos(a) * far, y + sin(a) * far)
            }
        }
        if v.gone {
            for k in 0..<3 where q < 0.45 + 0.15 * Double(k) {
                r.stamp(bubblePics[[2, 1, 1][k]], x + Double(k - 1) * 3.5 + sin(q * 7 + Double(j + k)), y - q * (9 + 3 * Double(k)))
            }
        }
    }

    private static let jellies = [1, 0.8, 0.62, 0.8, 0.62]
    private static let school = [(0.88, -7.0), (0.95, 6.0), (1.2, -1.0), (1.42, -10.0), (1.5, 6.0)]
    private func swimmer(_ j: Int, _ s: (Double, Double), _ t: Double, wide: Double = 1, back: Double = 1) -> (x: Double, y: Double, a: Double) {
        let j = Double(j), d = (s.0 * back + 0.06 * sin(t * 1.9 + j * 1.7)) * Self.speed + 5
        let p = at(d, s.1 * wide + 1.4 * sin(t * 2.3 + j * 2))
        return (p.x, p.y, heading(d))
    }

    /// How a fish that swims that way is turned: never on its back, so to the left it's the mirror of to the right.
    private static func lean(_ a: Double) -> (angle: Double, flip: Double) {
        let flip = cos(a) < 0 ? -1.0 : 1
        return (atan2(sin(a), abs(cos(a))) * 0.8 * flip, flip)
    }

    /// Things its tail leaves behind, which hang in the water, spread out and fade.
    private func shed(_ t: Double, every: Double, life: Double, wide: Double, _ draw: (Int, Double, Double, Double, Double, Double) -> Void) {
        for i in stride(from: max(0, Int((t - life) / every)), through: Int(t / every), by: 1) {
            let t0 = Double(i) * every, u = (t - t0) / life
            guard u > 0, u < 1, t0 < landed ?? .infinity, let p = tail(t0) else { continue }
            let k = Int(dice(i, 3) * 12), h = headingThen(t0), side = (dice(i, 1) * 2 - 1) * wide * (0.35 + 0.9 * u)
            draw(k, p.x - sin(h) * side + 1.3 * sin((t - t0) * 2.4 + Double(k)), p.y + cos(h) * side, u, ease(u / 0.08) * (1 - ease((u - 0.6) / 0.4)), dice(i, 2))
        }
    }
    private func headingThen(_ when: Double) -> Double {
        guard let i = tails.lastIndex(where: { $0.t <= when }), i > 4 else { return heading(10) }
        return atan2(tails[i].y - tails[i - 4].y, tails[i].x - tails[i - 4].x)
    }

    /// `alone`: twice as many, and bigger ones too.
    private func bubbles(_ r: inout FloatRaster, _ t: Double, alone: Bool = false) {
        let every = alone ? 0.19 : 0.38
        for i in max(0, Int((t - 2.4) / every))...max(0, Int(t / every)) {
            let t0 = Double(i) * every, life = 1.4 + 0.9 * dice(i, 11), u = (t - t0) / life
            guard u > 0, u < 1, t0 < landed ?? .infinity, let p = tail(t0) else { continue }
            let side = (i % 2 == 0 ? 1 : -1) * (2 + 9 * dice(i, 12)) * 0.7, h = headingThen(t0), big = (alone ? [0.45, 0.95, 0.6, 0.3, 0.74] : [0.3, 0.45, 0.6, 0.74])[i % (alone ? 5 : 4)] * ease((t - t0) / 0.6)
            if big > 0.08 { r.stamp(bubblePics[u > 0.93 ? 1 : min(3, Int(big * 4))], p.x - sin(h) * side, p.y + cos(h) * side - u * u * 9 - u * 3) }
        }
    }

    /// A rainbow off its tail that waves in the water and fades towards the end.
    private func ribbon(_ r: inout FloatRaster, _ t: Double) {
        let wide = Self.w * 2, high = Self.h * 2                             // in half cells
        let long = 47 * ease(t / 1.4), n = Int(long * 4)
        guard n > 1 else { return }
        var cells = [UInt32](repeating: 0, count: wide * high)
        for i in stride(from: n, through: 0, by: -1) {
            let u = Double(i) / Double(n), d = 21 + long * u, wave = 1.8 * ease(u * 46 / 12) * sin(t * 5 - d / Self.speed * 7.5)
            let mid = at(d, 0), side = at(d, 1), nx = (side.x - mid.x) * up, ny = (side.y - mid.y) * up
            let band = 1.45 * (0.35 + 0.65 * ease(u * 6)) * (1 - 0.4 * u), a = UInt32(255 * (1 - ease((u - 0.5) / 0.5)))
            guard a > 7 else { continue }
            for k in 0..<36 {
                let off = wave + (Double(k) / 6 - 3) * band, x = Int(((mid.x + nx * off) * 2).rounded(.down)), y = Int(((mid.y + ny * off) * 2).rounded(.down))
                if x >= 0, x < wide, y >= 0, y < high { cells[y * wide + x] = a << 24 | rainbow[k / 6] }
            }
        }
        for y in 0..<high {
            var x = 0
            while x < wide {                                                 // runs of one colour at a time
                let c = cells[y * wide + x], from = x
                repeat { x += 1 } while x < wide && cells[y * wide + x] == c
                if c != 0 { r.fill(from * 2, y * 2, (x - from) * 2, 2, c) }
            }
        }
    }

    // a moon jelly that glows: the bell squeezes and opens, the tentacles follow in a slow wave
    private static let glows: [(UInt32, UInt32, UInt32, UInt32)] = [
        (0x5a9cf5, 0x9cc8ff, 0xe2f1ff, 0x425b98), (0xf07fb8, 0xffb3d8, 0xffe4f1, 0x8d4c79), (0x46c8c8, 0x92e8e2, 0xdcfaf6, 0x387181), (0xa66bf0, 0xc79cff, 0xe9d6ff, 0x684295),
    ]
    private func jelly(_ r: inout FloatRaster, _ j: Int, _ x: Double, _ y: Double, _ t: Double, _ size: Double) {
        let c = Self.glows[j % 4], beat = t * 3.6 + Double(j) * 1.4, big = Self.jellies[j] * size, q = 0.5 + 0.5 * sin(beat)
        let w = (3.3 + 0.9 * q) * big, h = (4.4 - 0.8 * q) * big, left = Int((x * 4).rounded()), top = Int((y * 4).rounded())
        for (reach, a) in [(7.5, UInt32(30)), (6.5, 12), (5.5, 14)] {        // the glow, in rings
            let rr = reach * big * 4
            for yy in stride(from: -Int(rr), through: Int(rr), by: 2) {
                let half = Int((rr * rr - Double(yy * yy)).squareRoot() / 2) * 2
                r.fill(left - half, top + 4 + yy, half * 2, 2, a << 24 | c.0)
            }
        }
        for (k, u) in [-0.75, -0.3, 0.15, 0.6].enumerated() {
            for s in 0..<Int(13 * big) {
                let z = Double(s) / 2, xx = u * w * (1 - 0.03 * z) + 0.9 * sin(beat - 1 - z * 0.55 + Double(k)) * z / 7
                r.fill(left + Int((xx * 2).rounded(.down)) * 2, top + Int(1.2 + z * 0.95) * 4, 4, 4, UInt32(230 * (1 - z / 9)) << 24 | (k % 2 == 1 ? c.1 : c.2))
            }
        }
        for line in [true, false] {
            for row in 0..<8 where Double(row) <= h + 0.6 {
                let v = Double(row), wide = v < h - 0.7 ? w * max(0, 1 - pow((v + 0.7 - h) / h, 2)).squareRoot() : w - 0.4, half = Int(wide.rounded())
                let yy = top + Int((1.4 - h + v).rounded()) * 4
                if line {
                    r.fill(left - (half + 1) * 4, yy, (2 * half + 3) * 4, 4, 0xff000000 | c.3)
                    if row == 0 { r.fill(left - half * 4, yy - 4, (2 * half + 1) * 4, 4, 0xff000000 | c.3) }
                } else {
                    for xx in -half...max(-half, half) {
                        let lit = row <= 2 && xx < 0 || abs(xx) <= 1 && (row == 2 || row == 3)
                        r.fill(left + xx * 4, yy, 4, 4, 0xff000000 | (lit ? c.2 : v < h - 1 ? c.1 : c.0))
                    }
                }
            }
        }
    }

    // fish skeletons in dark ink
    private static let ghosts = [(0.93, -8.0, 0), (1.0, 7.0, 1), (1.27, -0.5, 2), (1.55, -10.0, 1), (1.62, 8.5, 2)]
    private func bones(_ r: inout FloatRaster, _ t: Double) {
        var ink: [FloatRaster.Puff] = []
        for i in max(0, Int((t - 2.1) / 0.05))...max(0, Int(t / 0.05)) {
            let t0 = Double(i) * 0.05, life = 1.5 + 0.6 * dice(i, 21), age = t - t0, u = age / life
            guard u > 0, u < 1, t0 < landed ?? .infinity, let p = tail(t0) else { continue }
            let ph = dice(i, 22) * 6.3, side = (dice(i, 23) * 22 - 11) * (0.75 + 0.35 * u), h = headingThen(t0)
            ink.append(.init(x: p.x - sin(h) * side + 2.6 * u * sin(age * 2.3 + ph), y: p.y + cos(h) * side + 2.2 * u * cos(age * 1.9 + ph) - 3 * u * u,
                             r: (2 + 4.6 * pow(u, 0.7)) * (0.75 + 0.5 * dice(i, 24)), dark: ease(u / 0.1) * pow(1 - u, 1.1) * 1.15, ph: ph, age: age))
        }
        r.puffs(ink, tones: [(0.16, 0x464a3a70), (0.5, 0x872c204e), (1.0, 0xc3140d28)], t: t)
        for (j, g) in Self.ghosts.enumerated() {
            let j2 = Double(j), d = (g.0 + 0.05 + 0.05 * sin(t * 1.6 + j2 * 1.7)) * Self.speed + 5, p = at(d, g.1 + 1.3 * sin(t * 2 + j2 * 2))
            let snap = (t * 0.9 + j2 * 0.37).truncatingRemainder(dividingBy: 1) < 0.16, long = Double([22, 18, 14][g.2]), skull = [18.0, 19, 21][g.2]
            let beat = t * (8.5 + Double(j % 3)) + j2 * 2, pic = bonePics[g.2 * 2 + (snap ? 1 : 0)]
            let l = Self.lean(heading(d))
            r.turned(pic, p.x, p.y, l.angle, cell: 0.5, reach: 8) { u, v in      // its body bends as it swims, down to the tail
                let x = u * l.flip + 15, bend = 1.5 * pow(max(0, (skull + 3 - x) / 14), 1.4) * sin(beat + (x - 26 + long) * 0.27)
                return (x, v + 12 - bend.rounded())
            }
        }
    }

    // ice needles that grow off the end of its tail, every branch at 60 degrees like real ice
    private struct Needle { let x: Int, y: Int, far: Double, c: UInt32 }
    private static let crystals: [(ice: [Needle], edge: [Needle])] = (0..<12).map { n in
        let long = [24.0, 13, 19, 30, 11, 17][n % 6], arms = n % 3 == 0 ? 6 : 3, turn = Double(n % 6) * .pi / 3 + [0, 0.12, -0.12][n % 3]
        var cells: [Int: Needle] = [:], roll = 0
        func grow(_ ox: Double, _ oy: Double, _ ang: Double, _ long: Double, _ far: Double, _ depth: Int) {
            func put(_ x: Double, _ y: Double, _ f: Double, _ rgb: UInt32, _ a: Int) {
                let xi = Int((ox + x).rounded()), yi = Int((oy + y).rounded()), key = yi * 1000 + xi, a = UInt32(a - 20 * depth), old = cells[key]
                if let old, old.c >> 24 >= a { if far + f < old.far { cells[key] = Needle(x: xi, y: yi, far: far + f, c: old.c) }; return }
                cells[key] = Needle(x: xi, y: yi, far: min(far + f, old?.far ?? .infinity), c: a << 24 | rgb)
            }
            for s in 0...Int(long) {
                let d = Double(s), x = cos(ang) * d, y = sin(ang) * d
                put(x, y, d, depth == 1 && s > 1 ? 0xe8f5ff : 0xffffff, 255)
                if d < long * 0.55 { put(x - sin(ang), y + cos(ang), d, 0xa9d3f2, 235) }        // thicker at the bottom, with a shaded side
            }
            guard depth < 2 else { return }
            let step = depth == 0 ? 6.0 : 5
            for s in stride(from: step, to: long - 3, by: step) {
                for side in [-1.0, 1] {
                    roll += 1
                    let l = (long - s) * (depth == 0 ? 0.62 : 0.5) * (0.75 + 0.3 * dice(roll, 31 + n))
                    if l >= 2.5 { grow(ox + cos(ang) * s, oy + sin(ang) * s, ang + side * .pi / 3, l, far + s, depth + 1) }
                }
            }
        }
        for k in 0..<arms { grow(0, 0, turn + Double(k) * 2 * .pi / Double(arms), long * (k % 2 == 0 ? 1 : 0.62), 0, 0) }
        var edge: [Int: Needle] = [:]
        for c in cells.values {
            for dx in -1...1 { for dy in -1...1 where cells[(c.y + dy) * 1000 + c.x + dx] == nil {
                let key = (c.y + dy) * 1000 + c.x + dx
                if c.far < edge[key]?.far ?? .infinity { edge[key] = Needle(x: c.x + dx, y: c.y + dy, far: c.far, c: 0x504678b2) }
            } }
        }
        return (Array(cells.values), Array(edge.values))
    }
    private mutating func needles(_ r: inout FloatRaster, _ t: Double) {
        if t >= nextIce, landed == nil, let l = tails.last {
            nextIce = t + (iced % 2 == 1 ? 0.2 : 0.27)
            ice.append((l.x, l.y, t, iced % 12, 0)); iced += 1
        }
        ice.removeAll { t - $0.t0 > 2.8 }
        for edges in [true, false] {
            for c in ice {
                let ox = Int(((c.x - Double(origin.x)) * 2).rounded()), oy = Int(((c.y - Double(origin.y)) * 2).rounded()), shape = Self.crystals[c.kind]
                for n in edges ? shape.edge : shape.ice {
                    let age = t - c.t0 - n.far / 80, a = edges ? (age - 0.04) / 0.15 : age / 0.08
                    if a > 0 { r.fill((ox + n.x) * 2, (oy + n.y) * 2, 2, 2, n.c, min(1, a) * clamp(1 - (age - 1.6) / 0.7, 0, 1)) }
                }
            }
        }
    }
}

// MARK: - Round the giraffe's neck

/// Everything round its neck, in a picture whose top is `top` cells above its head. It's drawn twice: what's behind it,
/// and what's in front.
struct NeckShow {
    static let w = 72, h = 88, top = 17, mid = 37.0                          // (the picture gets as tall as the screen)
    /// The lights' picture is no wider than it needs.
    static let lightsWide = 48, lightsMid = 24.0
    /// How far down its feet are, and the floor, in rows of the picture; and when its head started to come down.
    var feet = 0.0, floor = 200.0, headDown: Double?
    /// How far down its head has come since (rows), and when it got there.
    var sunk = 0.0 { didSet { if sunk > (sinks.last?.far ?? 0) + 0.5 { sinks.append((now, sunk)) } } }
    var now = 0.0, home: Double?
    private var sinks: [(t: Double, far: Double)] = []
    private var clouds: [Int: (back: [UInt32], front: [UInt32])] = [:]

    /// It's over, whatever happens.
    func done(_ kind: Floater, _ t: Double) -> Bool {
        guard let d = headDown else { return false }
        if kind == .lights { return t > d + 1.9 }
        guard let home else { return t > d + 6 }
        return t > (kind == .dragon ? max(Self.dragonTime, home) : home + (kind == .snowCloud ? 1.6 : Self.lingers(kind) ? 0.75 : 1.1))
    }
    private static func lingers(_ k: Floater) -> Bool { [.cloud, .snowCloud, .smoke].contains(k) }

    mutating func draw(_ r: inout FloatRaster, _ kind: Floater, front: Bool, t: Double) {
        let x0 = Self.mid
        if Self.lingers(kind) {
            // round its neck, under its chin, all the way: it comes down with its head and breaks up when that's there
            let o = ease(t / 0.45) * (1 - ease(((home.map { t - $0 } ?? 0) - 0.05) / 0.65)), bob = 0.8 * sin(t * 1.9) + sunk
            switch kind {
            case .smoke: smoke(&r, front, t, o, bob)
            case .snowCloud:
                if front { snow(&r, front, t, o); cloud(&r, o, front, snowy: true, bob) } else { cloud(&r, o, front, snowy: true, bob); snow(&r, front, t, o) }
            default: cloud(&r, o, front, snowy: false, 1 + bob)
            }
            return
        }
        let o = ease((t - 0.1) / 0.6)
        switch kind {
        case .leaves:
            wind(front, t, gap: 7, speed: 9, spin: 2, 8, 13, fall: 1) { p, x, y, _, a in
                let own = dice(p, 44) * 6, turn = Int(own + t * 6) % 6
                r.stamp(leafPics[p % 3 * 6 + turn], x + 0.8 * sin(t * 3 + own), y, a)
            }
        case .stardust:
            wind(front, t, gap: 4.6, speed: 9, spin: 2, 7, 14, fall: 0.2) { p, x, y, z, a in
                let twinkle = 0.88 + 0.12 * sin(t * 6 + dice(p, 44) * 6), big = [0.8, 0.4, 0.62, 0.35][p % 4] * twinkle + 0.1 * z
                if let pic = star(p % 3, big * a) { r.stamp(pic, x, y) }
            }
        case .lights: lights(&r, front, t)
        case .fireflies: fireflies(&r, front, t, o)
        case .birds: birds(&r, front, t, o)
        case .heartSwirl:
            wind(front, t, gap: 13, speed: -10, spin: 2, 9, 12, fall: -1) { p, x, y, z, a in r.stamp(heartPics[p % 3 * 3 + min(2, p % 3 + (z < -0.3 ? 1 : 0))], x, y, a) }
        case .petals:
            wind(front, t, gap: 5.5, speed: 9, spin: 2.1, 7, 14, fall: 0.7) { p, x, y, _, a in
                let own = dice(p, 44) * 6, turn = Int(own + t * 5) % 6
                r.stamp(petalPics[p % 4 * 6 + turn], x + 0.8 * sin(t * 3 + own), y, a)
            }
            let long = max(26, neckLong)
            for j in 0..<3 {                                                 // the butterflies, each at a height of its own
                let j2 = Double(j), th = 1.35 * t + j2 * 2.1, z = sin(th), wing = [0, 1, 2, 1][Int(t * 13 + j2 * 1.3) % 4], deep = 2 + long * (0.12 + 0.33 * j2)
                let away = passed(deep).map { ease((t - $0) / 0.9) } ?? 0, y = Double(Self.top) + 10 + deep + 3.2 * sin(t * 1.7 + j2 * 2) + z * 2 + (wing == 2 ? 0.8 : 0) - away * 14
                if (z > 0) == front { r.stamp(butterflyPics[j * 3 + wing], x0 + (15 + away * 12) * cos(th), y, o * (1 - ease((away - 0.5) / 0.5))) }
            }
        case .dragon:
            wind(front, t, gap: 9, speed: -14, spin: 1.7, 9, 16, fall: -1) { p, x, y, _, a in
                let glint = sin(t * 7 + dice(p, 44) * 6)
                r.stamp(specks[p % 2], x, y, a * (0.45 + 0.55 * glint * glint))
            }
            dragon(&r, front, t)
        default: break
        }
    }

    /// From under its chin to its body, in rows.
    private var neckLong: Double { feet + 2 - Double(Self.top) - 10 }
    /// When its head came past something that winds along its neck, `d` rows down it at the start; nil if it hasn't yet.
    private func passed(_ d: Double, _ speed: Double = 0) -> Double? { sinks.first { $0.far > d + speed * $0.t - 4 }?.t ?? home }

    /// Little things winding down round its neck (up, if `speed` is below zero), one every `gap` rows, all the way from its
    /// chin to its body however long that is by now. As its head comes down past them they let go: they drift outwards and
    /// drop (`fall`), or rise below zero. `draw` gets which one, where, how far to the front and how much of it there is.
    private func wind(_ front: Bool, _ t: Double, gap: Double, speed: Double, spin: Double, _ r0: Double, _ r1: Double, fall: Double,
                      _ draw: (Int, Double, Double, Double, Double) -> Void) {
        let long = neckLong, y0 = Double(Self.top) + 10, run = speed * t
        guard long > 4 else { return }
        let first = Int(((-run - abs(speed)) / gap).rounded(.up))             // (a second's worth more: what let go is still about)
        for i in first...max(first, Int((long - run + abs(speed)) / gap)) {
            let start = Double(i) * gap, gone = headDown == nil ? nil : passed(start, speed), off = gone.map { t - $0 } ?? 0
            let d = start + speed * (gone ?? t)                              // it stays where it let go
            guard d >= 0, d <= long else { continue }
            let p = i + 1000, th = Double(p) * 2.4 + spin * t, z = sin(th)
            guard off < 1, (z > 0) == front else { continue }
            let wide = (r0 + (r1 - r0) * dice(p, 50)) * (0.4 + 0.6 * ease(d / 8)) + off * 8, there = min(1, d / 4, (long - d) / 6) * ease((t - 0.1) / 0.3)
            draw(p, Self.mid + cos(th) * wide, min(floor - 2, y0 + d + z * 2 + fall * (off * off * 16 + off * 3)), z, there * (1 - ease((off - 0.45) / 0.55)))
        }
    }

    /// One every `gap` rows down its neck as that gets longer, each at a height of its own. `draw` gets which one, its height,
    /// how much of it there is, and since its head came down past it, when it can leave.
    private func along(_ t: Double, gap: Double, from: Double, _ draw: (Int, Double, Double, Double) -> Void) {
        for i in 0...max(0, Int((neckLong - from) / gap)) {
            let deep = from + Double(i) * gap
            draw(i, Double(Self.top) + 10 + deep, ease((neckLong - deep) / 8 + 0.2), passed(deep).map { t - $0 } ?? 0)
        }
    }

    /// Fireflies, each glowing up and going dark at its own pace.
    private func fireflies(_ r: inout FloatRaster, _ front: Bool, _ t: Double, _ o: Double) {
        along(t, gap: 6, from: 2) { i, y0, much, off in
            let way = i % 2 == 0 ? -1.0 : 1, own = dice(i, 81), ph = Double(i) * 2.4, a = t * 1.75 * way + ph, z = cos(a)
            guard (z > 0) == front, off < 1 else { return }
            let x = Self.mid + sin(a) * (7 + 5 * own + off * 9) + 2 * sin(t * 3.5 + ph * 2), y = y0 + 2.2 * sin(t * 3.5 + ph) - off * 7
            let shine = max(0, sin(t * (i % 2 == 0 ? 2.6 : 4.1) + own * 6.3)), a1 = o * much * (1 - ease((off - 0.4) / 0.6)), xx = Int((x * 4).rounded()), yy = Int((y * 4).rounded())
            if shine > 0.05 {
                for (far, glow) in [(18, 50.0), (12, 80), (7, 130)] {
                    for j in stride(from: -far, through: far, by: 2) {
                        let half = Int(Double(far * far - j * j).squareRoot()) / 2 * 2
                        if half > 0 { r.fill(xx + 2 - half, yy + 2 + j, half * 2, 2, UInt32(glow * shine) << 24 | 0xffe97a, a1) }
                    }
                }
            }
            r.fill(xx, yy - 4, 6, 4, 0xff5a4636, a1)
            r.fill(Int(t * 15 + ph) % 2 == 0 ? xx - 2 : xx + 4, yy - 8, 4, 4, 0xb0ffffff, a1)
            r.fill(xx, yy, 6, 6, shine > 0.3 ? 0xfffffbd0 : 0xffe0b040, a1)
        }
    }

    /// Little birds circling its neck both ways, and a tiny hummingbird after every two of them, its wings a blur. When its
    /// head comes down past them they fly off.
    private func birds(_ r: inout FloatRaster, _ front: Bool, _ t: Double, _ o: Double) {
        let beat = [0, 1, 2, 1]
        along(t, gap: 12, from: 3) { i, y0, much, off in
            let tiny = i % 3 == 1, way = i % 2 == 0 ? -1.0 : 1, ph = Double(i) * 2.3, kind = tiny ? 5 : (i - (i + 1) / 3) % 5
            let a = t * (tiny ? 2.4 : 1.75) * way + ph + (tiny ? 0.4 * sin(t * 5.2) : 0), z = cos(a), right = z * way > 0
            guard off > 0.15 ? front : (z > 0) == front, off < 1.2 else { return }
            let pic = birdPics[kind][beat[Int(t * (tiny ? 30 : 10) + Double(i)) % 4]], x = Self.mid + sin(a) * (tiny ? 10 : 12) + (right ? 1 : -1) * off * off * 16
            r.stamp(right ? pic : pic.mirrored, x, y0 + (tiny ? 1.2 : 3) * sin(t * (tiny ? 5 : 3.5) + ph) - off * off * 14, o * much * (1 - ease((off - 0.4) / 0.6)))
        }
    }

    /// Snow out of the cloud, down past its body and to the floor.
    private func snow(_ r: inout FloatRaster, _ front: Bool, _ t: Double, _ o: Double) {
        let y0 = Double(Self.top) + 14, from = y0 + 4 + sunk, low = headDown == nil ? min(floor, feet + 14) : floor, gap = 3.4, run = 24 * t
        let first = Int((-run / gap).rounded(.up))
        for i in first...max(first, Int((low - y0 - run) / gap)) where (i & 1 == 0) == front {
            let p = i + 1000, y = y0 + Double(i) * gap + run
            // (the last ones left the cloud when it broke up)
            guard y > from, y < low - 1, Double(-i) * gap / 24 < home ?? .infinity else { continue }
            let x = (dice(p, 92) * 2 - 1) * (12 + min(8, (y - from) / 8)) + 1.7 * sin(t * 1.6 + Double(p) * 1.3)
            r.stamp(flakes[[0, 1, 2, 1, 2, 2, 1][p % 7]], Self.mid + x, y, min(1, (low - 1 - y) / 5) * ease((t - 0.35) / 0.3))
        }
    }

    /// A string of lights that winds itself round its neck as that gets longer, and goes off in sparks once it's down.
    private func lights(_ r: inout FloatRaster, _ front: Bool, _ t: Double) {
        let left = headDown.map { t - $0 } ?? -1, a = 1 - ease(left / 0.5), y0 = Double(Self.top) + 12, long = min(feet + 3, Double(r.h) - 4) - y0, mid = Self.lightsMid
        let turn = 21.0, apart = 7.4                                         // rows for once round, and from bulb to bulb
        if a > 0, long > 1.5 {
            func spot(_ u: Double) -> (x: Double, y: Double, z: Double) {
                let th = long * u / turn * 2 * .pi + t * 1.6
                return (mid + cos(th) * 6.2, y0 + u * long, sin(th))
            }
            let n = Int(long * 12), count = Int(long / apart)
            for i in 0...n {
                let p = spot(Double(i) / Double(n))
                if (p.z > 0) == front { r.fill(Int(p.x * 4), Int(p.y * 4), 3, 3, 0xff2f6e46, a) }
            }
            for j in 0...count {
                let p = spot(min(1, Double(j) * apart / long)), on = 0.5 + 0.5 * sin(t * 7 + Double(j) * 2.1), b = bulbs[j % 4]
                guard (p.z > 0) == front else { continue }
                if on > 0.55 {
                    for yy in stride(from: -14, to: 14, by: 2) {
                        let half = Int((196 - Double(yy * yy)).squareRoot() / 2) * 2
                        r.fill(Int(p.x * 4) - half, Int((p.y + 1.5) * 4) + yy, half * 2, 2, UInt32(90 * on) << 24 | b.glow, a)
                    }
                }
                r.stamp(b.pic, p.x, p.y + 1.5, a)
            }
        }
        guard front, left > 0 else { return }
        let sparks = max(16, Int(long / 5))
        for j in 0..<sparks {
            let q = left - Double(j) / Double(sparks) * 0.32
            guard q > 0, q < 1.2 else { continue }
            r.stamp(starPics[1], mid + cos(Double(j) * 2.4) * (5 + q * 13), y0 + 4 + Double(j) / Double(sparks) * max(42, long) + q * q * 16 - q * 5, 1 - ease((q - 0.5) / 0.7))
        }
    }

    // MARK: Clouds

    private static let ring = (back: [(-6.0, -2.0, 3.6), (7, -2, 3.6), (0, -1.5, 4)], front: [(-11.0, 1.5, 3.4), (-5.5, 2, 4), (0.5, 2.6, 4.2), (6.5, 2, 4), (12, 1.5, 3.2)])
    private static let heap = (back: [(-6.5, -3.0, 3.6), (6.8, -2.8, 3.7), (-1.6, -2.6, 3.6), (2.6, -3, 3.4)],
                               front: [(-13.0, 2.6, 2.9), (12.8, 2.4, 2.8), (-8.6, 0.8, 3.9), (8.6, 1, 3.8), (-3.2, 2.6, 3.9), (3.6, 2.8, 4), (-10.5, 4, 2.6), (0.2, 4.6, 3.2), (9.8, 4.2, 2.7)])
    /// The cloud, open by `o`, half of it behind its neck. Every size is drawn once and kept.
    private mutating func cloud(_ r: inout FloatRaster, _ o: Double, _ front: Bool, snowy: Bool, _ dy: Double) {
        let step = Int((o * 16).rounded())
        guard step > 0 else { return }
        if clouds[step] == nil { clouds[step] = Self.make(Double(step) / 16, snowy) }
        let rows = front ? clouds[step]!.front : clouds[step]!.back, w = 48, shift = Int((dy * 4).rounded())
        for i in rows.indices where rows[i] != 0 { r.fill((i % w + 13) * 4, (i / w + 12) * 4 + shift, 4, 4, 0xff000000 | rows[i]) }
    }
    private static func make(_ o: Double, _ snowy: Bool) -> (back: [UInt32], front: [UInt32]) {
        let w = 48, h = 32, cy = snowy ? 30 : 29
        func body(_ lumps: [(Double, Double, Double)], _ tones: [UInt32]) -> [UInt32] {
            var out = [UInt32](repeating: 0, count: w * h)
            for y in 0..<h {
                for x in 0..<w {
                    let dx = Double(x + 13 - 37), dy = Double(y + 12 - cy)
                    if !snowy && dy > 5 { continue }                         // the plain one has a flat bottom
                    for (a, b, r) in lumps where r * o >= 0.6 {
                        let u = (dx - a * o) / (r * o), v = (dy - b * o) / (r * o * (snowy ? 0.95 : 0.88))
                        guard u * u + v * v <= 1 else { continue }
                        let light = 0.12 - u * 0.42 - v * 0.85               // from the top left
                        out[y * w + x] = snowy ? tones[light > 0.72 ? 0 : light > 0.3 ? 1 : light > -0.18 ? 2 : light > -0.6 ? 3 : 4] : tones[0]
                    }
                }
            }
            guard !snowy else { return out }
            let shape = out
            func on(_ x: Int, _ y: Int) -> Bool { y < h && shape[y * w + x] != 0 }
            for y in 0..<h { for x in 0..<w where on(x, y) { out[y * w + x] = !on(x, y + 1) || !on(x, y + 2) ? tones[2] : !on(x, y + 4) ? tones[1] : tones[0] } }
            return out
        }
        /// A line round it; softer where there's cloud behind.
        func lined(_ c: [UInt32], over: [UInt32]?, _ line: UInt32, _ soft: UInt32) -> [UInt32] {
            var out = c
            for i in w..<c.count - w where c[i] == 0 && (c[i - 1] != 0 || c[i + 1] != 0 || c[i - w] != 0 || c[i + w] != 0) { out[i] = over?[i] ?? 0 != 0 ? soft : line }
            return out
        }
        let shape = snowy ? heap : ring
        let back = body(shape.back, snowy ? [0xe9f2fb, 0xdce9f6, 0xc8daed, 0xb3c9e2, 0xa3bbd8] : [0xf1f5fc, 0xe4ebf6, 0xd6e0f0])
        let front = body(shape.front, snowy ? [0xffffff, 0xf7fbff, 0xe6f0fa, 0xcbdcef, 0xb0c6e0] : [0xffffff, 0xeef3fb, 0xcfdaec])
        let line: UInt32 = snowy ? 0x4a5f86 : 0x2b2738
        return (lined(back, over: nil, line, line), lined(front, over: back, line, snowy ? 0x9db6d6 : 0xbccbe2))
    }

    /// Halloween: dark smoke that turns round its neck and drips down, with bats.
    private func smoke(_ r: inout FloatRaster, _ front: Bool, _ t: Double, _ o: Double, _ bob: Double) {
        func bats() {
            for j in 0..<3 {
                let j2 = Double(j), th = 1.7 * t + j2 * 2.1, z = sin(th)
                if (z > 0) == front { r.stamp(batPics[Int(t * 7 + j2) % 2], Self.mid + cos(th) * 21, 18 + sunk + j2 * 2 + 4 * z + 1.5 * sin(t * 3 + j2), o) }
            }
        }
        if !front { bats() }
        let tones: [(over: Float, c: UInt32)] = [(0.2, 0x96541e96), (0.55, 0xcd301860), (1.05, 0xf50d061c)]
        r.puffs((0..<20).filter { ($0 % 2 == 0) == front }.map { i in
            let v = (dice(i, 61) + t * (0.3 + 0.12 * dice(i, 62))).truncatingRemainder(dividingBy: 1), ph = dice(i, 63) * 6, s = 0.7 + 0.4 * dice(i, 64)
            return .init(x: Self.mid + dice(i, 65) * 26 - 13 + 2 * sin(t * 1.7 + ph), y: 33 + bob + v * 19, r: (3.4 - 1.2 * v) * s,
                         dark: 0.95 * ease(v / 0.15) * pow(1 - v, 1.2) * o, ph: ph, age: t)
        }, tones: tones, t: t, flat: 1.25)
        r.puffs((0..<26).compactMap { i in
            let a = dice(i, 71) * 6.28 + t * 0.75, wide = 0.85 + 0.3 * dice(i, 72)
            guard (sin(a) > 0) == front else { return nil }
            return .init(x: Self.mid + 13.5 * wide * cos(a) * (0.3 + 0.7 * o), y: 28 + bob + 4 * dice(i, 73) + 4 * sin(a), r: (front ? 4.6 : 4.2) * (0.8 + 0.4 * dice(i, 74)) * o,
                         dark: 1, ph: dice(i, 75) * 6, age: t)
        }, tones: tones, t: t, flat: 1.25)
        var wisps: [FloatRaster.Puff] = []
        wind(front, t, gap: 11, speed: 12, spin: 2.2, 5, 9, fall: 0.5) { p, x, y, z, a in
            wisps.append(.init(x: x, y: y, r: 2.6 + 1.4 * dice(p, 76), dark: 0.8 * a, ph: dice(p, 75) * 6, age: t))
        }
        r.puffs(wisps, tones: tones, t: t, flat: 1.25)
        if front { bats() }
    }

    // MARK: The dragon

    /// Its way: in from the left, down round the neck in tilted rings, each at a height of its own, and off up to the right.
    /// It takes as many rings as the neck is long.
    static let dragonTime = 4.75
    private var way: (at: [(x: Double, y: Double, z: Double)], far: [Double]) = ([], [])
    private static func way(_ floor: Double) -> (at: [(x: Double, y: Double, z: Double)], far: [Double]) {
        var pts = [(-34.0, 6.0, 0.6), (-16, 14, 0.6), (4, 25, 0.8)]
        let tilt = [0.30, 0.12, 0.34, 0.18, 0.30]
        let deep = max(29, floor - 33 - 22), rings = max(2.75, (deep / 34).rounded(.down) + 0.75), pitch = deep / rings
        for i in 0...Int(rings * 16) {
            let a = Double(i) / 16, th = .pi * 0.62 - a * 2 * .pi, n = Int(a), tl = tilt[n % 4] + (tilt[n % 4 + 1] - tilt[n % 4]) * (a - Double(n))
            let r = 12.5 + 1.3 * sin(a * 2.3), c = cos(th)
            pts.append((mid + r * c, 33 + pitch * a - c * r * tl + sin(th) * 3.4, sin(th)))
        }
        let e = pts.last!
        pts += [(e.0 + 9, e.1 - 9, 0.6), (66, e.1 - 22, 0.6), (76, e.1 - 40, 0.6), (90, e.1 - 58, 0.6), (118, e.1 - 88, 0.6)]
        let p = [pts[0]] + pts + [pts.last!]
        var at: [(x: Double, y: Double, z: Double)] = []
        for i in 1..<p.count - 2 {                                           // a smooth curve through all of them
            for k in 0..<10 {
                let u = Double(k) / 10
                func mix(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                    let first = (c - a) * u, second = (2 * a - 5 * b + 4 * c - d) * u * u, third = (3 * b - a - 3 * c + d) * u * u * u
                    return 0.5 * (2 * b + first + second + third)
                }
                let (a, b, c, d) = (p[i - 1], p[i], p[i + 1], p[i + 2])
                at.append((mix(a.0, b.0, c.0, d.0), mix(a.1, b.1, c.1, d.1), mix(a.2, b.2, c.2, d.2)))
            }
        }
        var far = [0.0]
        for i in 1..<at.count { far.append(far[i - 1] + hypot(at[i].x - at[i - 1].x, at[i].y - at[i - 1].y)) }
        return (at, far)
    }
    private func along(_ s: Double) -> (x: Double, y: Double, z: Double) {
        let (at, far) = way
        if s <= 0 { return (at[0].x + s, at[0].y, at[0].z) }
        var lo = 0, hi = far.count - 1
        if s >= far[hi] { return at[hi] }
        while hi - lo > 1 { let m = (lo + hi) / 2; if far[m] <= s { lo = m } else { hi = m } }
        let u = (s - far[lo]) / max(0.001, far[hi] - far[lo]), a = at[lo], b = at[hi]
        return (a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, a.z + (b.z - a.z) * u)
    }

    private mutating func dragon(_ r: inout FloatRaster, _ front: Bool, _ t: Double) {
        if way.at.isEmpty { way = Self.way(floor) }
        let nose = (t + 0.1) / 4.7 * way.far.last!, n = 110, long = 92.0
        func seg(_ d: Double) -> (x: Double, y: Double, z: Double) {
            let p = along(nose - d)
            guard nose > d else { return p }
            let a = along(max(0, nose - d - 0.6)), b = along(nose - d + 0.6), h = max(0.01, hypot(b.x - a.x, b.y - a.y))
            let sway = 0.6 * ease(d / 9) * sin(d / 4 - t * 8)
            return (p.x - (b.y - a.y) / h * sway, p.y + (b.x - a.x) / h * sway, p.z)
        }
        let body = (1...n).reversed().map { (j: $0, p: seg(Double($0) * long / Double(n))) }.filter { ($0.p.z > 0) == front }
        for layer in 0..<3 {
            for (j, p) in body {
                let thick = 1.95 * (1 - 0.75 * pow(Double(j) / Double(n), 2.6))
                switch layer {
                case 0: r.disc(p.x, p.y, thick + 1, 0x6e1420)
                case 1: r.disc(p.x, p.y, j == n ? 1.6 : thick, j == n ? 0xffc84a : p.z > -0.35 ? 0xe23b35 : 0xc22e30, light: j == n || p.z <= 0 ? nil : 0xf4604e)
                default: if j % 4 == 0 { r.disc(p.x, p.y - thick * 0.55, j < 76 ? 0.9 : 0.5, 0xffc84a) }
                }
            }
        }
        let p = seg(0)
        guard (p.z > 0) == front else { return }
        let a = seg(1.5), b = seg(-1.5), h = max(0.01, hypot(b.x - a.x, b.y - a.y)), vx = (b.x - a.x) / h, vy = (b.y - a.y) / h
        let wide = clamp(abs(vx) * 1.6, 0.62, 1), turn = clamp(atan2(vy, abs(vx) + 0.12), -1.15, 1.15), flip = vx < 0 ? -1.0 : 1
        let hw = Double(dragonHead.w) / 2, hh = Double(dragonHead.h) / 2
        r.turned(dragonHead, p.x + vx * 1.5, p.y + vy * 1.5 - 0.5, turn * flip, reach: 8.5) { u, v in (u * flip / wide + hw, v + hh) }
    }
}

// MARK: - On the screen

/// Covers the screen without being in the way: clear, clicks go through it, and only `picture` in it is ever drawn.
private final class FloatView: NSView {
    let picture = CALayer()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        picture.magnificationFilter = .nearest
        layer?.addSublayer(picture)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// The same picture, somewhere else.
    func move(_ r: FloatRaster, to p: CGPoint, scale s: CGFloat) {
        guard let o = window?.frame.origin else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let high = CGFloat(r.h) * s
        picture.frame = CGRect(x: p.x - o.x, y: p.y - high - o.y, width: CGFloat(r.w) * s, height: high)
        CATransaction.commit()
    }

    /// `at`: its top left corner on the screen.
    func show(_ r: FloatRaster, at p: CGPoint, scale s: CGFloat, opacity: Double) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let wide = CGFloat(r.w) * s, high = CGFloat(r.h) * s
        if let o = window?.frame.origin { picture.frame = CGRect(x: p.x - o.x, y: p.y - high - o.y, width: wide, height: high) }
        picture.opacity = Float(opacity)
        picture.contents = r.used ? r.image() : nil
        CATransaction.commit()
    }
}

extension FloatRaster {
    func image() -> CGImage? {
        let wide = w * Self.k, high = h * Self.k
        guard let data = px.withUnsafeBytes({ CGDataProvider(data: Data($0) as CFData) }) else { return nil }
        return CGImage(width: wide, height: high, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: wide * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

/// One way down: from when it lets go of the top till everything has faded.
final class FloatShow {
    let kind: Floater
    private let neck: Bool, area: CGRect
    private var t = 0.0, since = 1.0, landed: Double?
    private var pads: PuffPads?
    private var trail = SharkTrail(), ring = NeckShow(), seeds = DandelionSeeds(), held: HeldShow?, raster: FloatRaster
    private var windows: [(panel: Panel, view: FloatView)] = []
    private var top = CGPoint.zero                                           // where the giraffe's head was, till its feet were down

    private var flower = CGPoint.zero, calm = 0.0, wind = 1.0                // the dandelion, and the middle of its swaying

    /// `neck`: round the giraffe's neck, or else behind the shark or off a dandelion.
    init(_ kind: Floater, neck: Bool, on area: CGRect, _ s: CGFloat) {
        self.kind = kind; self.neck = neck; self.area = area
        raster = neck ? FloatRaster(kind == .lights ? NeckShow.lightsWide : NeckShow.w, max(NeckShow.h, Int(area.height / s) + 1)) 
            : kind == .dandelion ? FloatRaster(DandelionSeeds.w, DandelionSeeds.h) : kind.isPad ? FloatRaster(PuffPads.w, PuffPads.h)
            : kind.isHeld ? { let h = HeldShow(kind); return FloatRaster(h.w, h.h) }() : FloatRaster(SharkTrail.w, SharkTrail.h)
        if kind.isPad, let art = kind.art { pads = PuffPads(kind, art) }
        if kind.isHeld { held = HeldShow(kind) }
        for off in neck ? [-1, 1] : kind == .dandelion ? [1] : [-1] {                                   // behind the pets, and in front of them
            let panel = Panel(size: area.size), view = FloatView(frame: NSRect(origin: .zero, size: area.size))
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + off)
            panel.ignoresMouseEvents = true
            panel.contentView = view
            panel.setFrameOrigin(area.origin)
            panel.orderFrontRegardless()
            windows.append((panel, view))
        }
    }

    func close() { windows.forEach { $0.panel.orderOut(nil) }; windows = [] }

    /// The shark, its middle and the end of its tail on the screen. False once it's all over.
    func swim(_ middle: CGPoint, tail: CGPoint, down: Bool, _ s: CGFloat, _ dt: Double) -> Bool {
        t += dt; since += dt
        if down && landed == nil { landed = t; trail.landed = t }
        let popping = [.fishes, .koi, .jellyfish, .bubbles].contains(kind)       // these come and go in bubbles, no fading
        let gone = landed.map { (t - $0) / (popping ? 2.3 : 0.9) } ?? 0
        guard gone < 1 else { return false }
        let cell = { (p: CGPoint) in (Double((p.x - self.area.minX) / s), Double((self.area.maxY - p.y) / s)) }
        let m = cell(middle)
        trail.swim(x: m.0, y: m.1, tail: cell(tail), t: t)
        guard since > 0.03 else { return true }                              // 30 times a second is plenty
        since = 0
        raster.clear()
        trail.draw(&raster, kind, t: t)
        windows[0].view.show(raster, at: CGPoint(x: area.minX + CGFloat(trail.origin.x) * s, y: area.maxY - CGFloat(trail.origin.y) * s), scale: s,
                             opacity: popping ? 1 : min(1, t / 0.5) * (1 - gone))
        return true
    }

    /// The dandelion's middle on the screen; nil once it's let go of. False when the last seed has gone.
    func blow(_ middle: CGPoint?, _ s: CGFloat, _ dt: Double) -> Bool {
        if let middle {
            if t == 0 { calm = Double(middle.x); wind = middle.x > area.midX ? -1 : 1 }      // towards the roomy side
            flower = middle
            calm += (Double(middle.x) - calm) * min(1, dt * 0.8)
        } else if landed == nil { landed = t; seeds.landed = t }
        t += dt; since += dt
        if let landed, t - landed > 2.6 { return false }
        guard since > 0.03 else { return true }
        since = 0
        raster.clear()
        seeds.draw(&raster, wind: wind, lag: (calm - Double(flower.x)) / Double(s), t: t)
        windows[0].view.show(raster, at: CGPoint(x: flower.x - CGFloat(DandelionSeeds.mid.x) * s, y: flower.y + CGFloat(DandelionSeeds.mid.y) * s),
                             scale: s, opacity: 1)
        return true
    }

    /// Something that moves by itself, held at `paw` on the screen; nil once it's let go of. False when it's gone.
    func hold(_ paw: CGPoint?, _ s: CGFloat, _ dt: Double) -> Bool {
        guard let held else { return false }
        if let paw {
            if t == 0 { calm = Double(paw.x); wind = paw.x > area.midX ? -1 : 1 }            // the kite's tail is on the roomy side
            flower = paw
            calm += (Double(paw.x) - calm) * min(1, dt * 5)
        } else if landed == nil { landed = t }
        t += dt; since += dt
        let gone = landed.map { (t - $0) / held.leaves } ?? 0
        guard gone < 1 else { return false }
        let corner = CGPoint(x: flower.x - CGFloat(held.mid.x) * s, y: flower.y + CGFloat(held.mid.y + held.lift(gone)) * s)
        guard since > 0.03 else { windows[0].view.move(raster, to: corner, scale: s); return true }
        since = 0
        raster.clear()
        held.draw(&raster, t, lag: clamp((calm - Double(flower.x)) / Double(s), -3, 3), side: wind, gone: gone)
        windows[0].view.show(raster, at: corner, scale: s, opacity: min(1, t / 0.12) * (1 - max(0, gone - 0.35) / 0.65))
        return true
    }

    /// Puff at `at`: the pad it's about to land on or stands on, if any, since when it's on that, or that it just left it.
    func hop(_ at: CGPoint, coming: CGPoint?, landed: Double?, on ledge: Bool, _ s: CGFloat, _ dt: Double) -> Bool {
        t += dt; since += dt
        guard pads != nil else { return false }
        let cell = { (p: CGPoint) in (Double((p.x - self.area.minX) / s), Double((self.area.maxY - p.y) / s)) }
        let last = pads!.pads.count - 1
        if ledge {
            if last >= 0, pads!.pads[last].landed == nil { pads!.pads[last].landed = t - (landed ?? 0) }
        } else if last >= 0, pads!.pads[last].left == nil, pads!.pads[last].landed != nil || coming == nil {
            pads!.pads[last].left = t
        } else if let coming {
            let c = cell(coming)
            if last >= 0, pads!.pads[last].left == nil { pads!.pads[last].x = c.0; pads!.pads[last].y = c.1 }
            else { pads!.pads.append(.init(x: c.0, y: c.1, born: t)) }
        }
        pads!.tidy(t)
        guard since > 0.03 else { return true }
        since = 0
        raster.clear()
        let m = cell(at)
        pads!.draw(&raster, x: m.0, y: m.1, t: t)
        windows[0].view.show(raster, at: CGPoint(x: area.minX + CGFloat(pads!.origin.x) * s, y: area.maxY - CGFloat(pads!.origin.y) * s), scale: s, opacity: 1)
        return !pads!.pads.isEmpty
    }

    /// The giraffe: its head, its feet, the floor, and whether its head is on its way down too.
    func hang(_ head: CGPoint, facing: Int, feet: CGFloat, floor: CGFloat, held: Bool, leaving: Bool, there: Bool, _ s: CGFloat, _ dt: Double) -> Bool {
        t += dt; since += dt; ring.now = t
        if there && ring.home == nil { ring.home = t }
        if leaving && landed == nil { landed = t; ring.headDown = t }
        guard !ring.done(kind, t) else { return false }
        if held { top = CGPoint(x: head.x - CGFloat(2 * facing) * s, y: head.y) }
        if !held && !there { ring.sunk = max(ring.sunk, Double((top.y - head.y) / s)) }
        guard since > 0.03 else { return true }
        since = 0
        let corner = CGPoint(x: top.x - CGFloat(kind == .lights ? NeckShow.lightsMid : NeckShow.mid) * s, y: top.y + CGFloat(NeckShow.top) * s)
        ring.feet = Double((corner.y - feet) / s) - 22
        ring.floor = Double((corner.y - floor) / s)
        for (i, w) in windows.enumerated() {
            raster.clear()
            ring.draw(&raster, kind, front: i == 1, t: t)
            w.view.show(raster, at: corner, scale: s, opacity: 1)
        }
        return true
    }
}

extension Pet {
    /// Each frame, for the shark, the giraffe and whoever holds a dandelion: something of its own on the way down, and only then.
    func floatAlong(_ dt: Double) {
        if outfit.drawFloater(species) { world.save() }
        let blowing = mode == .glide && umbrella && floating == .dandelion
        if blowing || floatShow?.kind == .dandelion {
            let middle = blowing ? dandelionMiddle() : nil
            if floatShow == nil, middle != nil, !world.hidden { floatShow = FloatShow(.dandelion, neck: false, on: world.area(near: CGPoint(x: x, y: y)), s) }
            if world.hidden || floatShow?.blow(middle, s, dt) == false { endFloat() }
            return
        }
        let holding = mode == .glide && umbrella && floating?.isHeld == true
        if holding || floatShow?.kind.isHeld == true {
            let paw = holding ? gripPoint() : nil
            if floatShow == nil, paw != nil, !world.hidden { floatShow = FloatShow(floating!, neck: false, on: world.area(near: CGPoint(x: x, y: y)), s) }
            if world.hidden || floatShow?.hold(paw, s, dt) == false { endFloat() }
            return
        }
        if species == .sheep {
            let hopping = mode == .glide && !quickDrop && edge == 0 && ledgeY != 0
            guard let kind = hopping ? floating : floatShow?.kind, kind.isPad, !world.hidden else { endFloat(); return }
            let next = ledgeY - ledgeDrop, coming = hopping && !onLedge && vy < 0 && next - world.floorY(x, y) > ledgeDrop * 0.6
            if floatShow == nil {
                guard coming else { return }
                floatShow = FloatShow(kind, neck: false, on: world.area(near: CGPoint(x: x, y: y)), s)
            }
            let going = floatShow!.hop(CGPoint(x: x, y: y), coming: coming ? CGPoint(x: cloudX, y: next) : nil, landed: t - cloudLandT, on: hopping && onLedge, s, dt)
            if !going && !hopping { endFloat() }
            return
        }
        guard species == .shark || species == .giraffe else { endFloat(); return }
        let neck = species == .giraffe, falling = neck ? mode == .glide : inAir && mode == .fly && flyGoal == .land
        if floatShow == nil {
            guard falling, !floated else { floated = falling; return }
            floated = true                                                   // once for each way down
            let far = y - world.floorY(x, y)
            guard !world.hidden, far > 40 * s, let kind = floater else { return }
            floatShow = FloatShow(kind, neck: neck, on: world.area(near: CGPoint(x: x, y: y)), s)
        }
        floated = falling
        guard let show = floatShow else { return }
        let going: Bool
        if world.hidden { going = false }
        else if neck {
            let head = hang ?? CGPoint(x: x, y: y + 22 * s)
            going = show.hang(head, facing: facing, feet: y, floor: world.floorY(x, y), held: falling && !feetDown,
                              leaving: !falling || feetDown && t - feetAt > 0.3, there: !falling, s, dt)
        } else {
            let (middle, tail) = sharkEnds()
            going = show.swim(middle, tail: tail, down: !falling, s, dt)
        }
        if !going { endFloat() }
    }

    func endFloat() {
        floatShow?.close()
        floatShow = nil
    }

    /// The middle of the dandelion, wherever the drawing has it now; nil till it's drawn.
    private func dandelionMiddle() -> CGPoint? {
        let c = canvas
        var left = c.w, right = -1, top = c.h
        for yy in 0..<c.h { for xx in 0..<c.w where c.px[yy * c.w + xx] >= Col.floatA.rawValue {
            left = min(left, xx); right = max(right, xx); top = min(top, yy)
        } }
        return right < 0 ? nil : cellToScreen(Double(left + right + 1) / 2, Double(top) + Double(right - left + 1) / 2)
    }

    /// Where its paw holds the string.
    private func gripPoint() -> CGPoint? { canvas.hold.map { cellToScreen(localX($0.x) + 0.5, Double($0.y) + 0.5) } }

    /// The middle of the shark and the end of its tail, wherever its drawing has them now.
    private func sharkEnds() -> (CGPoint, CGPoint) {
        let c = canvas
        let h = hypot(vx, vy) > 5 ? atan2(-Double(vy), Double(vx)) : (facing > 0 ? 0 : .pi)
        var n = 0.0, sx = 0.0, sy = 0.0, ends: [(d: Double, x: Double, y: Double)] = []
        for yy in 0..<c.h { for xx in 0..<c.w where c.px[yy * c.w + xx] != 0 {
            n += 1; sx += Double(xx); sy += Double(yy)
            ends.append((Double(xx) * cos(h) + Double(yy) * sin(h), Double(xx), Double(yy)))
        } }
        guard n > 0 else { return (centerPoint(), centerPoint()) }
        let last = ends.map(\.d).min()! + 4, tip = ends.filter { $0.d < last }, m = Double(tip.count)
        return (cellToScreen(sx / n, sy / n), cellToScreen(tip.map(\.x).reduce(0, +) / m, tip.map(\.y).reduce(0, +) / m))
    }
}
