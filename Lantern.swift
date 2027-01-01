import Cocoa

// Lunar New Year: gravity brings the pets down on red lanterns instead of umbrellas (the cats, the dogs, the
// fox, Maple and Pip). The ones that fly, swim, hop or stretch their way down do that as always.

extension Pose {
    /// What it floats down on: the umbrella, or what it picked (FloatDown.swift). `top` is the umbrella's tip.
    func drawFloat(_ c: inout Canvas, ux: Int, top: Int, handleTo: (Int, Int)) {
        if float?.isHeld == true { c.hold = handleTo }
        else if let art = float?.art { art.draw(&c, x: handleTo.0, y: handleTo.1) }
        else if float == .lantern { drawLantern(&c, x: ux, bottom: top + 4, cordTo: handleTo) }
        else { drawUmbrella(&c, ux: ux, top: top, handleTo: handleTo) }
    }
}

/// A round red silk lantern: gold caps, ribs curving round it, lit from inside, its cord hanging down to `cordTo`,
/// where a paw holds it.
func drawLantern(_ c: inout Canvas, x: Int, bottom: Int, cordTo: (Int, Int)) {
    c.thick(x, bottom + 1, cordTo.0, cordTo.1, 1, .lanGold)
    c.sprite(x - 7, bottom - 13, [
        ".......g.......",
        ".....GGGGG.....",
        "....RrRRRrR....",
        "..RRrRRlRRrRR..",
        ".DRrRRlllRRrRD.",
        ".DRrRllwllRrRD.",
        "DRrRRlwwwlRRrRD",
        "DRrRRlwwwlRRrRD",
        ".DRrRllwllRrRD.",
        ".DRrRRlllRRrRD.",
        "..DDrRRlRRrDD..",
        "....DrDDDrD....",
        ".....GGGGG.....",
        ".......g.......",
    ], ["R": .lanRed, "r": .lanRib, "D": .lanDark, "l": .lanWarm, "w": .lanGlow, "G": .lanGold, "g": .lanGold])
}
