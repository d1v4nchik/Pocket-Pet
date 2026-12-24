import Cocoa

/// The tortoise floats down on three balloons tied to the top of its shell (at `x`, `y`). They bob against each other as
/// it sways (`sway` goes from -1 to 1).
func drawBalloons(_ c: inout Canvas, x: Int, y: Int, sway: Double) {
    let up = sway > 0 ? 1 : 0, lean = Int((sway * 1.4).rounded())
    let bunch: [(dx: Int, dy: Int, col: Col)] = [(-9 + lean, -27 + up, .balloonBlue), (9 + lean, -26 - up, .balloonYellow), (lean, -34 + up, .balloonRed)]
    for b in bunch { c.thick(x, y, x + b.dx, y + b.dy + 10, 1, .whisker) }          // the strings
    for b in bunch {
        c.sprite(x + b.dx - 4, y + b.dy, [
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
    }
    c.hline(x - 1, x + 1, y - 1, .balloonRed)                                      // the knot
}
