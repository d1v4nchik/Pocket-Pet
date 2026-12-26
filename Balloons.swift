import Cocoa

/// Down on the floor, the balloons still up pop this long after it lands, one after another. A popped one takes
/// `balloonFade` to be gone, scraps and string and all.
let balloonPops = [0.6, 1.1, 1.8], balloonFade = 0.5

/// Where the balloons (blue, yellow, red) are from the knot they're tied to: the middle of each, in cells.
/// `big`: the picked ones, which need more room.
func balloonSpots(sway: Double, big: Bool = false) -> [(dx: Int, dy: Int)] {
    let up = sway > 0 ? 1 : 0, lean = Int((sway * 1.4).rounded())
    if big { return [(-13 + lean, -21 + up), (13 + lean, -20 - up), (lean, -30 + up)] }
    return [(-9 + lean, -23 + up), (9 + lean, -22 - up), (lean, -30 + up)]
}

/// The tortoise floats down on three balloons tied to the top of its shell (at `x`, `y`). They bob against each other as
/// it sways (`sway` goes from -1 to 1). `since`: how long ago each one popped, below zero for the ones still up. A pop is
/// a burst, then scraps and a limp string dropping away.
func drawBalloons(_ c: inout Canvas, x: Int, y: Int, sway: Double, since: [Double], art: FloatArt? = nil) {
    let bunch = zip(balloonSpots(sway: sway, big: art != nil), art.map { a in (0..<3).map(a.mainColour) } ?? [Col.balloonBlue, .balloonYellow, .balloonRed]).map { (dx: $0.dx, dy: $0.dy, col: $1) }
    for (b, u) in zip(bunch, since) where u < 0.14 { c.thick(x, y, x + b.dx, y + b.dy + 6, 1, .propLine) }        // the strings
    for (i, (b, u)) in zip(bunch, since).enumerated() {
        let mx = x + b.dx, my = y + b.dy                                             // its middle
        if u < 0, let art {
            art.draw(&c, i, x: mx, y: my)
        } else if u < 0 {
            c.sprite(mx - 4, my - 4, [
                "..BBBBB..",
                ".BBBBBBB.",
                "BBwwBBBBB",
                "BBwBBBBBB",
                "BBwBBBBBB",
                "BBBBBBBBB",
                ".BBBBBBB.",
                ".BBBBBBB.",
                "..BBBBB..",
                "...BBB...",
                "....B....",
            ], ["B": b.col, "w": .white])
        } else if u < 0.14 {
            c.sprite(mx - 6, my - 6, [
                "B.....B.....B",
                ".B....B....B.",
                "..B.......B..",
                ".............",
                ".............",
                ".............",
                "BB.........BB",
                ".............",
                ".............",
                ".............",
                "..B.......B..",
                ".B....B....B.",
                "B.....B.....B",
            ], ["B": b.col])
        } else if u < balloonFade {
            let k = u - 0.14, fall = Int(110 * k * k + 10 * k), out = Int(k * 8)
            for (sx, sy) in [(-4 - out, -1), (-1, 3), (4 + out, 0)] where my + sy + fall < c.h - 3 {
                c.set(mx + sx, my + sy + fall, b.col); c.set(mx + sx + 1, my + sy + fall, b.col)
            }
            // the string goes slack from the top
            let keep = 1 - k / 0.36
            c.thick(x, y, x + Int(Double(b.dx) * keep), y + Int(Double(b.dy + 6) * keep), 1, .propLine)
        }
    }
    if since.contains(where: { $0 < balloonFade - 0.1 }) { c.hline(x - 1, x + 1, y - 1, .balloonRed) }          // the knot
}

/// All its balloons popped from high up: it comes down like a comet, round (`x`, `y`), with the tail streaming out behind
/// it along `back` (a unit vector, rows counted down). `grow`: how far it's caught, 0 to 1. Meant to go on after the
/// outline, since light has no border.
func drawComet(_ c: inout Canvas, x: Int, y: Int, grow: Double, back: (dx: Double, dy: Double), t: Double) {
    guard grow > 0 else { return }
    let long = min(40, 27 / max(0.1, abs(back.dx))) * grow                    // (as far as the window reaches)
    let x = x - Int((back.dx * 1.5).rounded()), y = y - Int((back.dy * 1.5).rounded())
    func put(_ u: Double, _ v: Double, _ col: Col, _ size: Int = 1) {           // u: along the tail, v: across it
        let px = Int((Double(x) + back.dx * u - back.dy * v).rounded()), py = Int((Double(y) + back.dy * u + back.dx * v).rounded())
        for i in 0..<size { for j in 0..<size where c.get(px + i, py + j) == 0 { c.set(px + i, py + j, col) } }
    }
    func cells(_ pick: (Double, Double) -> Col?) {
        for py in 0..<c.h { for px in 0..<c.w where c.get(px, py) == 0 {
            let ox = Double(px - x), oy = Double(py - y)
            if let col = pick(ox * back.dx + oy * back.dy, -ox * back.dy + oy * back.dx) { c.set(px, py, col) }
        } }
    }
    // a tight glowing nose and a long thin tail that breaks up, shedding sparks
    let r = 10.8 * (0.6 + 0.4 * grow)
    cells { u, v in
        let a = abs(v), far = u / long
        if u < 0 {
            let d = (u * u * 1.25 + v * v).squareRoot()
            return d < r - 2.6 ? .white : d < r - 1.2 ? .popCream : d < r ? .sun : d < r + 1.1 ? .sunDark : nil
        }
        // three streamers: the middle one the longest, wavering like a flag
        let wave = sin(u * 0.32 - t * 26) * min(1.3, u * 0.05)
        let body = (r + 0.8) * pow(max(0, 1 - far / 0.62), 0.8), core = (r - 1.5) * pow(max(0, 1 - far / 0.48), 0.9), hot = (r - 4) * max(0, 1 - far / 0.36)
        let mid = abs(v - wave)
        if mid < hot { return .popCream }
        if mid < core { return .sun }
        if mid < body { return .sunDark }
        if far < 0.8, a < r + 1, abs(a - (r - 0.5) * (1 - far * 0.75)) < 0.9 * (1 - far) + 0.25, sin(u * 0.9 - t * 40 + (v > 0 ? 2 : 0)) > -0.55 { return .popRed }
        if far < 1, mid < 0.9, sin(u * 0.75 - t * 40) > -0.2 { return far < 0.8 ? .sunDark : .popRed }
        return nil
    }
    for i in 0..<7 {                            // sparks it sheds
        let k = (t * 2.1 + Double(i) * 0.37).truncatingRemainder(dividingBy: 1), side = i % 2 == 0 ? 1.0 : -1
        put(4 + k * long * 0.9, side * (r - 1 + Double(i % 3) + k * 3), k < 0.4 ? .sun : k < 0.75 ? .sunDark : .popRed, k < 0.35 && i % 3 == 0 ? 2 : 1)
    }
}
