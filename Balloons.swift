import Cocoa

/// When each of the tortoise's balloons (blue, yellow, red) pops, in seconds after it lands; then it comes out of its shell.
let balloonPops = [0.6, 1.1, 1.8], balloonsGone = 2.3

/// The tortoise floats down on three balloons tied to the top of its shell (at `x`, `y`). They bob against each other as
/// it sways (`sway` goes from -1 to 1). Once it's down (`landed` seconds ago; below zero, it's still in the air) they pop
/// one after another: a burst, then scraps and a limp string dropping to the floor.
func drawBalloons(_ c: inout Canvas, x: Int, y: Int, sway: Double, landed: Double = -1) {
    let up = sway > 0 ? 1 : 0, lean = Int((sway * 1.4).rounded())
    let bunch: [(dx: Int, dy: Int, col: Col)] = [(-9 + lean, -27 + up, .balloonBlue), (9 + lean, -26 - up, .balloonYellow), (lean, -34 + up, .balloonRed)]
    let since = balloonPops.map { landed - $0 }                                      // how long ago each one popped
    for (b, u) in zip(bunch, since) where u < 0.14 { c.thick(x, y, x + b.dx, y + b.dy + 10, 1, .whisker) }       // the strings
    for (b, u) in zip(bunch, since) {
        let mx = x + b.dx, my = y + b.dy + 4                                         // its middle
        if u < 0 {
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
        } else if u < 0.5 {
            let k = u - 0.14, fall = Int(110 * k * k + 10 * k), out = Int(k * 8)
            for (sx, sy) in [(-4 - out, -1), (-1, 3), (4 + out, 0)] where my + sy + fall < c.h - 3 {
                c.set(mx + sx, my + sy + fall, b.col); c.set(mx + sx + 1, my + sy + fall, b.col)
            }
            // the string goes slack from the top
            let keep = 1 - k / 0.36
            c.thick(x, y, x + Int(Double(b.dx) * keep), y + Int(Double(b.dy + 10) * keep), 1, .whisker)
        }
    }
    if landed < balloonsGone - 0.1 { c.hline(x - 1, x + 1, y - 1, .balloonRed) }     // the knot
}
