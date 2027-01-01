import Cocoa

// Things held in a paw that move by themselves: a kite, a hot air balloon, a pinwheel, butterflies on strings, a rain cloud,
// a jellyfish, and the tortoise's parachute. They need more room and finer steps than the pet's own window has, so each is
// drawn in a clear window behind it (FloatShow.swift), hanging from wherever the paw is in the pet's drawing (`Canvas.hold`).

extension Floater {
    /// It's drawn in a window of its own, held by a string.
    var isHeld: Bool { [.kite, .hotAir, .pinwheel, .butterflies, .rainCloud, .jelly, .parachute].contains(self) }
}

/// A little picture that's worked out anew each time, its middle at 0, 0. Solid cells get a line round them.
private struct Cells {
    static let n = 31, mid = 15
    var px = [UInt32](repeating: 0, count: n * n)
    subscript(_ x: Int, _ y: Int) -> UInt32 {
        get { abs(x) > Self.mid || abs(y) > Self.mid ? 0 : px[(y + Self.mid) * Self.n + x + Self.mid] }
        set { if abs(x) <= Self.mid && abs(y) <= Self.mid { px[(y + Self.mid) * Self.n + x + Self.mid] = newValue >> 24 == 0 ? 0xff000000 | newValue : newValue } }
    }
    func lined(_ line: UInt32 = 0x2b2738) -> Cells {
        var out = self
        for y in -Self.mid...Self.mid { for x in -Self.mid...Self.mid where self[x, y] == 0 && (self[x - 1, y] | self[x + 1, y] | self[x, y - 1] | self[x, y + 1]) != 0 { out[x, y] = line } }
        return out
    }
}

/// A picture of something held, and the paw in it.
struct HeldShow {
    let w: Int, h: Int, mid: (x: Double, y: Double)
    let kind: Floater

    init(_ kind: Floater) {
        self.kind = kind
        switch kind {
        case .kite: (w, h, mid) = (100, 52, (40, 42))
        case .hotAir: (w, h, mid) = (28, 42, (14, 38))
        case .pinwheel: (w, h, mid) = (28, 28, (14, 24))
        case .rainCloud: (w, h, mid) = (34, 52, (17, 24))
        case .jelly: (w, h, mid) = (52, 60, (26, 40))
        case .parachute: (w, h, mid) = (38, 34, (19, 28))
        default: (w, h, mid) = (38, 38, (19, 34))
        }
    }

    /// How long it's still there once it's let go of, and what it does then (in cells: up is above zero).
    var leaves: Double { kind == .parachute ? 0.7 : 0.8 }
    func lift(_ gone: Double) -> Double { kind == .parachute ? 0 : kind == .pinwheel ? 3 * ease(gone) : 13 * gone * gone }

    /// `side`: -1 if it's the other way round. `lag`: how far it swings behind the paw, in cells. `gone`: 0 to 1, once it's
    /// been let go of.
    func draw(_ r: inout FloatRaster, _ t: Double, lag: Double, side: Double, gone: Double) {
        switch kind {
        case .kite: kite(&r, t, lag, side)
        case .hotAir: hotAir(&r, t, lag)
        case .pinwheel: pinwheel(&r, t)
        case .butterflies: butterflies(&r, t, lag)
        case .rainCloud: rainCloud(&r, t, lag, gone)
        case .jelly: jelly(&r, t, lag)
        case .parachute: parachute(&r, t, gone)
        default: break
        }
    }

    // MARK: Drawing, in dots (four to a cell) from the paw

    private func dot(_ r: inout FloatRaster, _ x: Double, _ y: Double, _ rw: Int, _ rh: Int, _ c: UInt32, _ a: Double = 1) {
        r.fill(Int((mid.x * 4 + x).rounded()), Int((mid.y * 4 + y).rounded()), rw, rh, c >> 24 == 0 ? 0xff000000 | c : c, a)
    }
    private func put(_ r: inout FloatRaster, _ c: Cells, _ x: Double, _ y: Double) {
        let x0 = Int((mid.x * 4 + x).rounded()), y0 = Int((mid.y * 4 + y).rounded())
        for i in c.px.indices where c.px[i] != 0 { r.fill(x0 + (i % Cells.n - Cells.mid) * 4, y0 + (i / Cells.n - Cells.mid) * 4, 4, 4, c.px[i]) }
    }
    private func string(_ r: inout FloatRaster, _ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, sag: Double = 0, _ c: UInt32 = 0x2b2738) {
        let n = max(1, Int(max(abs(x1 - x0), abs(y1 - y0))))
        for i in stride(from: 0, through: n, by: 2) {
            let u = Double(i) / Double(n)
            dot(&r, ((x0 + (x1 - x0) * u + sag * sin(u * .pi)) / 2).rounded() * 2, ((y0 + (y1 - y0) * u) / 2).rounded() * 2, 4, 4, c)
        }
    }

    // MARK: The kite

    private static func kiteBody(_ a: Double) -> Cells {
        var d = Cells()
        for y in -12...12 { for x in -12...12 {
            let u = Double(x) * cos(a) + Double(y) * sin(a), v = -Double(x) * sin(a) + Double(y) * cos(a)
            guard v >= -8.5, v <= 10, abs(u) <= (v < -3 ? (v + 8.5) / 5.5 * 6.4 : (10 - v) / 13 * 6.4) else { continue }
            d[x, y] = abs(u) < 0.5 || abs(v + 3) < 0.5 ? 0xfff6e6 : v < -3 ? (u < 0 ? 0xff6f7d : 0xffc845) : u < 0 ? 0x58b8f0 : 0x7ed67a
        } }
        return d.lined()
    }
    private func kite(_ r: inout FloatRaster, _ t: Double, _ lag: Double, _ side: Double) {
        let a = (0.42 + 0.12 * sin(t * 3.5)) * side, x = (26 + 8 * sin(t * 3.5)) * side + lag * 4, y = -76 + 5 * sin(t * 5.2)
        string(&r, 0, 0, x, y, sag: 6 * side)
        // its tail, with little bows
        let tx = x - 10 * sin(a) * 4, ty = y + 10 * cos(a) * 4
        let tail = (0..<27).map { i -> (Double, Double) in
            let k = Double(i)
            return (tx + (4 + k * 3.3) * side, ty + k * 0.9 + (1 + k * 0.3) * 2.1 * sin(k / 4.5 - t * 7))
        }
        for (p, q) in zip(tail, tail.dropFirst()) { string(&r, p.0, p.1, q.0, q.1, 0xfff6e6) }
        for (j, c) in [(7, 0xff6f7d), (15, 0xffc845), (23, 0x58b8f0)] as [(Int, UInt32)] {
            var bow = Cells()
            for s in [-1, 1] { for yy in -1...1 { bow[2 * s, yy] = c }; bow[s, 0] = c }
            bow[0, 0] = 0xfff6e6
            put(&r, bow.lined(), tail[j].0, tail[j].1)
        }
        put(&r, Self.kiteBody(a), x, y)
    }

    // MARK: The hot air balloon

    private static func envelope(lit: Bool) -> Cells {
        let stripes: [UInt32] = [0xff6f7d, 0xffd257, 0x5fc3e8, 0xff9fc0, 0xff6f7d, 0xffd257, 0x5fc3e8]
        var d = Cells()
        for y in -8...10 {
            let yy = Double(y), half = max(1.6, y < 2 ? max(0, 1 - yy * yy / 73.96).squareRoot() * 8 : 7.8 - pow(yy - 2, 1.35) * 0.36)
            for x in -8...8 where Double(abs(x)) <= half {
                let u = Double(x) / half
                d[x, y] = tint(stripes[Int((asin(clamp(u, -1, 1)) / .pi + 0.5) * 6.99)], (u < -0.35 && y < 2 ? 1.12 : u > 0.55 ? 0.86 : 1) * (lit && y > 3 ? 1.12 : 1))
            }
        }
        for (x, y) in [(-4, -5), (-5, -4), (-3, -6)] { d[x, y] = 0xffffff }
        return d.lined()
    }
    private static let envelopes = [envelope(lit: false), envelope(lit: true)]
    private static let basket: Cells = {
        var d = Cells()
        for (y, row) in ["BbBbB", "bBbBb", ".bBb."].enumerated() { for (x, ch) in row.enumerated() where ch != "." { d[x - 2, y] = ch == "B" ? 0xc98a4b : 0xa66b34 } }
        return d.lined()
    }()
    private func hotAir(_ r: inout FloatRaster, _ t: Double, _ lag: Double) {
        // the burner roars now and then, and a moment later it goes up a little
        let beat = t.truncatingRemainder(dividingBy: 2), lit = beat < 0.75, y = -76 - 3 * sin((t - 0.5) * .pi), x = lag * 2, low = y + 44
        for s in [-8.0, 8] { string(&r, x + s, low + 4, x + s, low + 20) }
        if lit {
            let high = 3 + Int(t * 10) % 2
            for k in 0..<high {
                dot(&r, x, low + 14 - Double(k) * 4, 4, 4, k < high - 1 ? 0xfff3a0 : 0xffd23f)
                if k < high - 1 { for s in [-4.0, 4] { dot(&r, x + s, low + 14 - Double(k) * 4, 4, 4, 0xffa53a) } }
            }
        }
        put(&r, Self.basket, x, low + 20)
        put(&r, Self.envelopes[lit ? 1 : 0], x, y)
        string(&r, x, low + 32, 0, 0)
    }

    // MARK: The pinwheel

    private static func vanes(_ a: Double) -> Cells {
        let colours: [(UInt32, UInt32)] = [(0xff6f9a, 0xffb0c8), (0xffcf4a, 0xffe99a), (0x5cb9f2, 0xa9dcfa), (0x7fd483, 0xbdeebb)]
        var d = Cells()
        for y in -9...9 { for x in -9...9 {
            let far = hypot(Double(x), Double(y)), turn = (atan2(Double(y), Double(x)) - a) / (.pi / 2)
            let th = turn - (turn / 4).rounded(.down) * 4, f = th - th.rounded(.down)
            // a paper vane: a full edge in front, folded back to the middle behind
            guard far <= 8.9 * (1 - 0.62 * pow(f, 1.1)), !(f > 0.9 && far > 2) else { continue }
            let c = colours[Int(th) % 4]
            d[x, y] = f > 0.34 && f < 0.72 && far < 7 * (1 - f) + 2.2 ? c.1 : c.0
        } }
        return d.lined()
    }
    private func pinwheel(_ r: inout FloatRaster, _ t: Double) {
        let y = -46.0
        for s in [-4.0, 4] { string(&r, s, y + 30, s, 0) }
        string(&r, 0, y, 0, 0, 0xfff3dc)
        put(&r, Self.vanes(t * 5.2 + 0.35 * sin(t * 3.5)), 0, y)
        for (x, yy, c) in [(0, 0, 0xffffff), (4, 0, 0xe8e2f0), (0, 4, 0xe8e2f0), (4, 4, 0xcfc6dc)] as [(Double, Double, UInt32)] { dot(&r, x - 2, y - 2 + yy, 4, 4, c) }
    }

    // MARK: Butterflies on strings

    private func butterflies(_ r: inout FloatRaster, _ t: Double, _ lag: Double) {
        let places: [(x: Double, y: Double, ph: Double)] = [(-40, -44, 0), (4, -78, 2.1), (44, -46, 4.2)]
        var all: [(x: Double, y: Double, ph: Double)] = []
        for p in places {
            let side = 5 * sin(t * 3.5 + p.ph), up = 5 * sin(t * 5.2 + p.ph)
            all.append((p.x + lag * 3 + side, p.y + up, p.ph))
        }
        for b in all { string(&r, 0, -2, b.x, b.y + 6, sag: 3 * sin(t * 3.5 + b.ph)) }
        for (i, b) in all.enumerated() {
            let wing = [0, 0, 1, 2, 1, 0][Int(t * 13 + b.ph * 2) % 6]
            let x: Double = mid.x + b.x / 4 + 0.5, lift: Double = wing == 2 ? 3 : 0
            let y: Double = mid.y + (b.y - lift) / 4 + 0.5
            r.stamp(paperWings[i][wing], x, y)
        }
    }

    // MARK: The rain cloud

    private static func cloud(_ sq: Double) -> Cells {
        let lumps = [(-5.5, 1, 4.2), (0, -1.8 + sq * 0.4, 5.4), (5.6, 0.8, 4.4), (0, 2, 4), (-3, 2.2, 3), (3, 2.2, 3)]
        func on(_ x: Int, _ y: Int) -> Bool { y < 6 && lumps.contains { a, b, r in let u = Double(x) - a, v = (Double(y) - b) * 1.02; return u * u + v * v <= r * r } }
        var d = Cells()
        for y in -7...5 { for x in -10...10 where on(x, y) { d[x, y] = on(x, y + 3) ? 0xffffff : on(x, y + 1) ? 0xe2ecf8 : 0xc3d3e8 } }
        for x in [-3, 3] { d[x, 0] = 0x4b4660; d[x, 1] = 0x4b4660 }
        for x in [-5, -4, 4, 5] { d[x, 2] = 0xffb8cc }
        for (x, y) in [(-1, 2), (1, 2), (0, 3)] { d[x, y] = 0x4b4660 }
        return d.lined()
    }
    private func rainCloud(_ r: inout FloatRaster, _ t: Double, _ lag: Double, _ gone: Double) {
        let y = -44.0, x = lag * 2
        for i in 0..<16 where gone == 0 {
            let run = t * 0.83 + Double(i) * 0.381, u = run - run.rounded(.down), yy = y + 20 + u * 124
            guard run >= 1 || t > 0.4, yy < 92 else { continue }
            let c: UInt32 = [0xff8fa8, 0xffd05a, 0x8fe08a, 0x7cc4ff, 0xbf9cff][i % 5], xx = -34 + Double(i * 7 % 16) * 4.4 + x, a = 1 - ease((yy - 64) / 28)
            dot(&r, xx, yy, 4, 8, c, a); dot(&r, xx, yy - 4, 4, 4, 0x90000000 | c, a)
        }
        string(&r, x, y + 16, 0, 0)
        put(&r, Self.cloud(0.5 * sin(t * 5.2)), x, y)
    }

    // MARK: The jellyfish

    /// A quick squeeze, then a slow opening, like a real one.
    private static func squeeze(_ p: Double) -> Double { let p = p - p.rounded(.down); return p < 0.28 ? ease(p / 0.28) : 1 - ease((p - 0.28) / 0.72) }

    /// Its bell: see-through, brighter round the edge, with the four rings of a moon jelly in it.
    private static func bell(_ s: Double) -> Cells {
        let a = 9.8 - 2.3 * s, high = 7.6 + 2 * s
        var d = Cells()
        for y in -12...2 where Double(y) >= -high - 0.3 {
            let yy = Double(y), v = max(0, -yy) / (high + 0.4), half = y <= 0 ? a * max(0, 1 - v * v).squareRoot() : a + (0.9 - 2.6 * s) * yy / 2.2
            for x in -13...13 where Double(abs(x)) <= half + 0.3 {
                if y == 2 && (x + 40) % 4 < 2 { continue }                   // a scalloped edge
                let w = -Double(x) / max(half, 1) * 0.5 - (yy + high / 2) / high * 0.9
                let c = w > -0.1 ? mix(0x7cc8f5, 0xc9f1ff, w + 0.1) : mix(0x7cc8f5, 0x5a8fe0, -w * 1.3)
                d[x, y] = y >= 1 ? mix(c, 0xffffff, 0.45) : c
            }
        }
        let whole = d
        for y in -12...0 { for x in -13...13 where whole[x, y] != 0 && whole[x - 1, y] != 0 && whole[x + 1, y] != 0 && whole[x, y - 1] != 0 { d[x, y] = 0xde000000 | whole[x, y] & 0xffffff } }
        func inside(_ x: Int, _ y: Int, _ c: UInt32) { if whole[x, y] != 0 { d[x, y] = 0xee000000 | c } }
        for (x, y) in [(-3, -3), (3, -3), (0, -5), (0, -2)] {
            let x = Int((Double(x) * a / 9.8).rounded())
            for (i, j) in [(-1, 0), (1, 0), (0, -1), (0, 1)] { inside(x + i, y + j, mix(0xff9fdc, 0xffffff, 0.45 * s)) }
            inside(x, y, 0xa88cf0)
        }
        for (x, y) in [(-0.55, -0.62), (-0.68, -0.45), (-0.42, -0.74), (-0.3, -0.8)] { let i = Int((x * a).rounded()), j = Int((y * high).rounded()); if whole[i, j] != 0 { d[i, j] = 0xffffff } }
        return d.lined(0x2d4a8c)
    }

    private func jelly(_ r: inout FloatRaster, _ t: Double, _ lag: Double) {
        let p = t / 1.2, s = Self.squeeze(p), late = Self.squeeze(p - 0.14), a = 9.8 - 2.3 * s, high = 7.6 + 2 * s
        let cx = -4 + lag * 3, cy = -58 - 7 * late
        for (far, q) in [(1.55, 20.0), (1.28, 30)] {                         // light round it, breathing
            for y in -16..<12 {
                let v = Double(y + 3) / (high * far), half = Int(a * far * max(0, 1 - v * v).squareRoot())
                if half > 0 { dot(&r, cx - Double(half * 4), cy + Double(y * 4), (2 * half + 1) * 4, 4, UInt32(q * (0.7 + 0.6 * s)) << 24 | 0xc9f1ff) }
            }
        }
        // long tentacles down both sides of the pet, light running down them; each bit follows a little later
        for (i, l) in [(-0.95, -7.5, 1.0), (-0.7, -4, 0.82), (-0.4, -2, 0.6), (0.4, 2.5, 0.6), (0.72, 5, 0.85), (0.95, 8.5, 1)].enumerated() {
            let n = Int(48 * l.2)
            for j in 0..<n {
                let u = Double(j) / Double(n), d = Self.squeeze(p - 0.1 - u * 0.45), run = u - p - Double(i) * 0.37 + 100, lit = run - run.rounded(.down) < 0.11
                let x = cx * (1 - 0.6 * u) + (l.0 * a + l.1 * ease(u) * (1.15 - 0.5 * d) + (0.4 + 2.1 * u) * sin(Double(j) / 6.2 - t * 5.24 + Double(i) * 1.9)) * 4
                let y = cy + (1.5 + Double(j) * 0.5 * (1 + 0.1 * late)) * 4
                dot(&r, (x / 2).rounded() * 2, y, u < 0.62 ? 4 : u < 0.85 ? 3 : 2, 2, lit ? 0xffffff : mix(0xe4f7ff, 0x86b8f4, u), lit ? 0.96 : 1 - 0.5 * u)
            }
        }
        // frilly arms, twisting round each other, down to the paw
        let top = cy + 8, n = max(1, Int(-top / 2))
        for side in sin(t * 1.75) > 0 ? [1.0, -1] : [-1, 1] {
            for j in 0..<n {
                let k = Double(j), u = k / Double(n), x = cx * (1 - u) + side * 12.8 * pow(1 - u, 0.7) * sin(k / 5.5 - t * 3.5 + 0.8)
                let frill = (1.5 + sin(k * 1.25 - t * 10.5 * side)) * (1 - u * 0.55) * 2.48
                dot(&r, ((x - frill) / 2).rounded() * 2, top + k * 2, max(4, Int(frill.rounded()) * 2), 2, side < 0 || j % 5 == 0 ? 0xbfe4ff : 0xffffff)
            }
        }
        put(&r, Self.bell(s), cx, cy)
    }

    // MARK: The tortoise's parachute

    private static func canopy(_ a: Double, _ high: Double) -> Cells {
        let stripes: [UInt32] = [0xff6f7d, 0xfff3e0, 0x58b8f0, 0xfff3e0, 0xffc845, 0xfff3e0, 0x7ed67a]
        var d = Cells()
        for y in -11...0 { for x in -14...14 {
            let u = Double(x) / (a + 0.3), v = Double(y) / (high + 0.3)
            guard u * u + v * v <= 1, !(y == 0 && (x + 28) % 4 == 0) else { continue }
            let w = Double(y) / (high + 0.5), across = clamp(Double(x) / max(1, a * max(0, 1 - w * w).squareRoot()), -1, 1)
            d[x, y] = tint(stripes[min(6, Int((asin(across) / .pi + 0.5) * 7))], across < 0.5 ? 1 : 0.87)
        } }
        return d.lined()
    }
    /// Once it's down the air goes out of it, and it sinks over the shell.
    private func parachute(_ r: inout FloatRaster, _ t: Double, _ gone: Double) {
        let open = ease(t / 0.35), b = 0.06 * sin(t * 5.2), sink = ease(gone), a = 12 * (1 + b) * (0.3 + 0.7 * open) * (1 + 0.12 * sink), high = 9 * (1 - b) * (1 - 0.72 * sink)
        let y = -52 * (0.6 + 0.4 * open) + 34 * sink
        for x in [-11.0, -5, 5, 11] { string(&r, x * a / 12 * 4, y + 2, 0, 2, sag: x * sink) }
        put(&r, Self.canopy(a, high), 0, y)
        dot(&r, 0, y - high.rounded() * 4 - 2, 4, 4, 0xffffff)
    }

    // MARK: In the Closet

    /// It by itself, in whole cells.
    static func icon(_ kind: Floater) -> FloatPic? {
        var d = Cells()
        /// Another picture over it, or under it.
        func add(_ c: Cells, _ x: Int, _ y: Int) { for i in c.px.indices where c.px[i] != 0 { d[i % Cells.n - Cells.mid + x, i / Cells.n - Cells.mid + y] = c.px[i] } }
        switch kind {
        case .kite:
            for (x, y) in [(-4, 10), (-3, 11), (-2, 12), (-1, 12), (0, 11), (1, 10), (2, 10), (3, 11), (4, 12)] { d[x, y] = 0xfff6e6 }
            d = d.lined(); add(kiteBody(0.42), 0, 0)
        case .hotAir:
            for s in [-2, 2] { for y in 10...12 { d[s, y] = 0x2b2738 } }
            add(basket, 0, 13); add(envelopes[0], 0, -3)
        case .pinwheel:
            for y in 0...13 { d[0, y] = 0xfff3dc }
            d = d.lined(); add(vanes(0.3), 0, -3)
            d[0, -3] = 0xffffff
        case .rainCloud:
            for (i, x) in [-7, -3, 1, 5, 8].enumerated() { let y = [8, 10, 8, 10, 8][i], c: UInt32 = [0xff8fa8, 0xffd05a, 0x6fd06a, 0x5cb0ff, 0xa97cff][i]; d[x, y] = c; d[x, y + 1] = c }
            add(cloud(0), 0, -2)
        case .jelly:
            for (i, x) in [-7, -3, 0, 3, 7].enumerated() {
                let long = [9, 7, 10, 7, 9][i]
                for y in 2..<2 + long { d[x + [0, 1, 1, 0, -1, -1][(y + i * 2) % 6], y] = x == 0 ? 0xffffff : 0x8fc4f8 }
            }
            add(bell(0.2), 0, -2)
        case .parachute:
            for y in 0...11 { for x in [-11.0, -5, 5, 11] { d[Int((x * (1 - Double(y) / 11)).rounded()), y] = 0x2b2738 } }
            add(canopy(12, 9), 0, -1)
        case .butterflies: return paperWings[0][0]
        default: return nil
        }
        return FloatPic(Cells.n, d.px)
    }
}

private func ease(_ u: Double) -> Double { let u = clamp(u, 0, 1); return u * u * (3 - 2 * u) }
private func mix(_ a: UInt32, _ b: UInt32, _ u: Double) -> UInt32 {
    let k = clamp(u, 0, 1)
    func part(_ shift: UInt32) -> UInt32 {
        let from = Double((a >> shift) & 255), to = Double((b >> shift) & 255)
        return UInt32(from + (to - from) * k) << shift
    }
    return part(16) | part(8) | part(0)
}
/// Lighter or darker.
private func tint(_ c: UInt32, _ by: Double) -> UInt32 {
    func part(_ shift: UInt32) -> UInt32 { UInt32(min(255, Double((c >> shift) & 255) * by)) << shift }
    return part(16) | part(8) | part(0)
}

// MARK: - Pictures

/// The birds round the giraffe, five colours and a tiny hummingbird: wings up, level and down. They fly to the right.
let birdPics: [[FloatPic]] = [
    [FloatPic([0x2b2738, 0x2f7fca, 0x5cb0f0, 0xff9a2e, 0xfff3dc], [".....AA....", "..AAACCA", ".ABCCCCCA", ".ABBCCCACA", "ACBBBCCCCDA", ".ACEEEECAA", "..AEEEEA", "...AAAA", ""]),
     FloatPic([0x2b2738, 0x2f7fca, 0x5cb0f0, 0xff9a2e, 0xfff3dc], ["...AAAAA...", ".AACCCCCA", "ABBBCCCACA", ".ABBBCCCCDA", "..AEEEECAA", ".ABBEEEA", "..AAAAA"]),
     FloatPic([0x2b2738, 0x2f7fca, 0x5cb0f0, 0xff9a2e, 0xfff3dc], ["..AA.......", ".ABBAAAA", ".ABBCCCCA", ".AABBCCACA", "ACCBBCCCCDA", ".ACEEEECAA", "..AEEEEA", "...AAAA", ""])],
    [FloatPic([0x2b2738, 0xe09a22, 0xff9a2e, 0xffd24a, 0xfff6d8], [".....AA....", "..AAADDA", ".ABDDDDDA", ".ABBDDDADA", "ADBBBDDDDCA", ".ADEEEEDAA", "..AEEEEA", "...AAAA", ""]),
     FloatPic([0x2b2738, 0xe09a22, 0xff9a2e, 0xffd24a, 0xfff6d8], ["...AAAAA...", ".AADDDDDA", "ABBBDDDADA", ".ABBBDDDDCA", "..AEEEEDAA", ".ABBEEEA", "..AAAAA"]),
     FloatPic([0x2b2738, 0xe09a22, 0xff9a2e, 0xffd24a, 0xfff6d8], ["..AA.......", ".ABBAAAA", ".ABBDDDDA", ".AABBDDADA", "ADDBBDDDDCA", ".ADEEEEDAA", "..AEEEEA", "...AAAA", ""])],
    [FloatPic([0x2b2738, 0xd95a74, 0xff8f9f, 0xff9a2e, 0xffe6e6], [".....AA....", "..AAACCA", ".ABCCCCCA", ".ABBCCCACA", "ACBBBCCCCDA", ".ACEEEECAA", "..AEEEEA", "...AAAA", ""]),
     FloatPic([0x2b2738, 0xd95a74, 0xff8f9f, 0xff9a2e, 0xffe6e6], ["...AAAAA...", ".AACCCCCA", "ABBBCCCACA", ".ABBBCCCCDA", "..AEEEECAA", ".ABBEEEA", "..AAAAA"]),
     FloatPic([0x2b2738, 0xd95a74, 0xff8f9f, 0xff9a2e, 0xffe6e6], ["..AA.......", ".ABBAAAA", ".ABBCCCCA", ".AABBCCACA", "ACCBBCCCCDA", ".ACEEEECAA", "..AEEEEA", "...AAAA", ""])],
    [FloatPic([0x2b2738, 0x4ba357, 0x86d68a, 0xf3ffe6, 0xff9a2e], [".....AA....", "..AAACCA", ".ABCCCCCA", ".ABBCCCACA", "ACBBBCCCCEA", ".ACDDDDCAA", "..ADDDDA", "...AAAA", ""]),
     FloatPic([0x2b2738, 0x4ba357, 0x86d68a, 0xf3ffe6, 0xff9a2e], ["...AAAAA...", ".AACCCCCA", "ABBBCCCACA", ".ABBBCCCCEA", "..ADDDDCAA", ".ABBDDDA", "..AAAAA"]),
     FloatPic([0x2b2738, 0x4ba357, 0x86d68a, 0xf3ffe6, 0xff9a2e], ["..AA.......", ".ABBAAAA", ".ABBCCCCA", ".AABBCCACA", "ACCBBCCCCEA", ".ACDDDDCAA", "..ADDDDA", "...AAAA", ""])],
    [FloatPic([0x2b2738, 0x8f6bdc, 0xc3a2ff, 0xf4ecff, 0xff9a2e], [".....AA....", "..AAACCA", ".ABCCCCCA", ".ABBCCCACA", "ACBBBCCCCEA", ".ACDDDDCAA", "..ADDDDA", "...AAAA", ""]),
     FloatPic([0x2b2738, 0x8f6bdc, 0xc3a2ff, 0xf4ecff, 0xff9a2e], ["...AAAAA...", ".AACCCCCA", "ABBBCCCACA", ".ABBBCCCCEA", "..ADDDDCAA", ".ABBDDDA", "..AAAAA"]),
     FloatPic([0x2b2738, 0x8f6bdc, 0xc3a2ff, 0xf4ecff, 0xff9a2e], ["..AA.......", ".ABBAAAA", ".ABBCCCCA", ".AABBCCACA", "ACCBBCCCCEA", ".ACDDDDCAA", "..ADDDDA", "...AAAA", ""])],
    // the hummingbird
    [FloatPic([0x257a4c, 0x2b2738, 0x3fb56b, 0x8be39a, 0xe8405f, 0xf6f3ea, 0xa0e9fbff, 0xe0f2fdff, 0xff2b2738], ["GH...........", "GHH", ".GHH.BB", "..GHBCCB", "...HCCBCIII", "..BDCEEB", ".BCCFFB", "BACFBB", "BABB", ".B", "", "", ""]),
     FloatPic([0x257a4c, 0x2b2738, 0x3fb56b, 0x8be39a, 0xe8405f, 0xf6f3ea, 0xa0e9fbff, 0xe0f2fdff, 0xff2b2738], ["......BB.......", ".....BCCB", "GGHHBCCBCIII", ".HHHDCEEB", "..BCCFFB", ".BACFBB", ".BABB", "..B", ""]),
     FloatPic([0x257a4c, 0x2b2738, 0x3fb56b, 0x8be39a, 0xe8405f, 0xf6f3ea, 0xa0e9fbff, 0xe0f2fdff, 0xff2b2738], [".....BB......", "....BCCB", "...BCCBCIII", "..BDCEEB", ".BCCFFB", "BACFBB", "BAHH", ".GH", ""])],
]
/// A butterfly seen from behind, its wings from flat to nearly shut, in three colours.
let paperWings: [[FloatPic]] = [[FloatPic([0x2b2738, 0x4a3a4c, 0xff8fb4, 0xffd0df], [".....A.....", "..AAABAAA", ".ACCAAACCA", "ACDDCACDDCA", "ACDDDBDDDCA", ".ACCDBDCCA", "..ACDBDCA", ".ACCCACCCA", "..ACA.ACA", "...A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0xff8fb4, 0xffd0df], ["....A....", "..AABAA", ".ACAAACA", "ACDCACDCA", "ACDDBDDCA", ".ACDBDCA", ".ACDBDCA", ".ACCACCA", ".ACA.ACA", "..A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0xff8fb4, 0xffd0df], ["...A...", ".AABAA", "ACCACCA", "ADCADCA", "ADDBDCA", "ACDBCCA", ".ADBCA", "ACCACCA", ".ACACA", "..A.A", ""])],
    [FloatPic([0x2b2738, 0x4a3a4c, 0xffb43c, 0xffe39a], [".....A.....", "..AAABAAA", ".ACCAAACCA", "ACDDCACDDCA", "ACDDDBDDDCA", ".ACCDBDCCA", "..ACDBDCA", ".ACCCACCCA", "..ACA.ACA", "...A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0xffb43c, 0xffe39a], ["....A....", "..AABAA", ".ACAAACA", "ACDCACDCA", "ACDDBDDCA", ".ACDBDCA", ".ACDBDCA", ".ACCACCA", ".ACA.ACA", "..A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0xffb43c, 0xffe39a], ["...A...", ".AABAA", "ACCACCA", "ADCADCA", "ADDBDCA", "ACDBCCA", ".ADBCA", "ACCACCA", ".ACACA", "..A.A", ""])],
    [FloatPic([0x2b2738, 0x4a3a4c, 0x7aa8ff, 0xc9dcff], [".....A.....", "..AAABAAA", ".ACCAAACCA", "ACDDCACDDCA", "ACDDDBDDDCA", ".ACCDBDCCA", "..ACDBDCA", ".ACCCACCCA", "..ACA.ACA", "...A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0x7aa8ff, 0xc9dcff], ["....A....", "..AABAA", ".ACAAACA", "ACDCACDCA", "ACDDBDDCA", ".ACDBDCA", ".ACDBDCA", ".ACCACCA", ".ACA.ACA", "..A...A", ""]),
     FloatPic([0x2b2738, 0x4a3a4c, 0x7aa8ff, 0xc9dcff], ["...A...", ".AABAA", "ACCACCA", "ADCADCA", "ADDBDCA", "ACDBCCA", ".ADBCA", "ACCACCA", ".ACACA", "..A.A", ""])]]
