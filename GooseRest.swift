// The goose's ways of resting: sitting down plump, honking at the sky, a loaf, and dozing
// with its chin on its chest.

import Cocoa

/// W white, S cream shading, L the wing's line, B bill, D its shadow, F feet, E eye, P cheek, M open mouth.
enum GooseRest: CaseIterable {
    case plump, sky, loaf, chin
    fileprivate var art: [String] {
        switch self {
        case .plump: return goosePlump
        case .sky: return gooseSky
        case .loaf: return gooseLoaf
        case .chin: return gooseChin
        }
    }
}

private let goosePlump = [
    "...........WWWW........",
    "..........WWWWWW.......",
    ".........WWWWWWWW......",
    ".........WWWWWWWW......",
    ".........WWWWEWWW......",
    ".........WWWWEWWBB.....",
    ".........WWWPPWBBBB....",
    ".........SWWWWWBBBB....",
    ".........SWWWWWWDD.....",
    "........SWWWWWWWW......",
    ".......SWWWWWWWWWW.....",
    ".....SWWWWWWWWWWWWW....",
    "W...SWWWWWWWWWWWWWWW...",
    "WWWSWWWWWWWWWWWWWWWW...",
    "WWWWWWLWWWWWWWWWWWWW...",
    ".SWWWWLWWWWWLWWWWWWWW..",
    ".SSWWWWLLLLLWFFFWWWFFF.",
    "..SSWWWWWWWWFFFFFSFFFFF",
    "...SSSSWWWWWFDFDFSFDFDF",
    ".....SSSSSSSSSSSSSSSS..",
]
private let gooseSky = [
    "..................BB....",
    ".................BBB....",
    "..............WWBBB.BB..",
    ".............WWWWBBMBBB.",
    "............WWWWWWBMBB..",
    "............WWEWWWWDD...",
    "............WEWEWWWW....",
    "............WWWWPPWW....",
    "WW..........SWWWWWWW....",
    "WWWW........SWWWWWW.....",
    "WWWWWW......SWWWWWW.....",
    ".WWWWWWW...SWWWWWWW.....",
    ".SWWWWWWWWWWWWWWWWWW....",
    "..SWWWWWWWWWWWWWWWWWW...",
    "..SSWWWWWWWWWWWWWWWWWW..",
    "...SSWLWWWWWLWWWWWWWWW..",
    "....SWWLLLLLWWWWWWWWWWW.",
    "....SWWWWWWFFFWWWWFFFWW.",
    "...SSWWWWWFFFFFWWFFFFFW.",
    "...SSSSSSSFDFDFSSFDFDFS.",
    ".....SSSSSSSSSSSSSSSSS..",
]
private let gooseLoaf = [
    "...............WWWW......",
    "..............WWWWWW.....",
    ".............WWWWWWWW....",
    ".............WWWWWWWW....",
    ".............WWWWEWWW....",
    ".............WWWWEWWBB...",
    ".............WWWPPWBBBB..",
    ".............SWWWWWDDD...",
    "WW...........SWWWWWW.....",
    "WWWW...SWWWWWWWWWWWW.....",
    ".WWWWWWWWWWWWWWWWWWWW....",
    ".SWWWWWWWWWWWWWWWWWWWW...",
    "..SWWWWLWWWWWWWLWWWWWW...",
    "..SWWWWWLWWWWWLWWWWWWW...",
    "..SSWWWWWLLLLLWWWWWWWW...",
    "...SSSWWWWWWWWWWWWWWS....",
    "....SSSSSSSSSSSSSSSS.....",
]
private let gooseChin = [
    "..............WWWW.......",
    ".............WWWWWW......",
    "............WWWWWWWW.....",
    "............WWWWWWWWW....",
    "............WWWEWWEWW....",
    "............WWWWEEWWBB...",
    "W...........SWPPWWWBBBB..",
    "WWW....WWWWWSWWWWWWBBBB..",
    "WWWWWWWWWWWWWSWWWWWWDD...",
    ".WWWWWWWWWWWWWSSSSSSWWW..",
    ".SWWWLWWWWWWLWWWWWWWWWW..",
    ".SWWWLWWWWWWLWWWWWWWWWW..",
    "..SWWWLWWWWLWWWWWWWWWWW..",
    "..SSWWWLLLLWWWWWWWWWWW...",
    "...SSSWWWWWWWWWWWWWWS....",
    "....SSSSSSSSSSSSSSSS.....",
]

/// Sitting on the floor in one of its resting poses, facing right like the rest of the goose.
func drawRestingGoose(_ c: inout Canvas, _ p: Pose, cx: Int, _ rest: GooseRest) -> Anchors {
    let art = rest.art, ox = cx - 12, oy = c.h - 1 - art.count
    c.sprite(ox, oy, art, ["W": .body, "S": .bellyShade, "L": .wingDark, "B": .beak, "D": .beakDark, "F": .feet,
                           "E": .eye, "P": .blush, "M": .mouth])
    func at(_ x: Int, _ y: Int, neck: Int, w: Int = 6) -> Anchors {
        Anchors(headX: ox + x, headTop: oy + 1, headW: w, eyes: [(ox + x + (p.outfit.glasses == .round ? 0 : rest == .chin ? 2 : 1), oy + y)], profile: true, neck: (ox + x, oy + neck))
    }
    if (rest == .plump || rest == .loaf) && p.eyes != .open {         // a blink
        let ex = ox + (rest == .plump ? 13 : 17), ey = oy + 4
        c.set(ex, ey, .body); c.set(ex, ey + 1, .body)
        c.hline(ex - 1, ex, ey + 1, .eye)
    }
    switch rest {
    case .plump: return at(12, 4, neck: 9)
    case .sky: return at(15, 5, neck: 9)
    case .loaf: return at(16, 4, neck: 8)
    case .chin: return at(15, 4, neck: 8)
    }
}

extension Pet {
    /// Which way it settles this time: often one of these, sometimes the plain sit with its neck up.
    func pickGooseRest() {
        gooseRest = nil
        guard species == .goose, !world.musicPlaying, !inAir else { return }
        switch act {
        case .sit: gooseRest = [nil, .plump, .plump, .loaf, .loaf, .chin, .chin].randomElement()!
        case .vocal where outfit.hat == .none && outfit.glasses == .none && chance(0.5): gooseRest = .sky; actDur = 1.6
        default: break
        }
    }
}
