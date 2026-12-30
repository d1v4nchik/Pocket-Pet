// Debug renders for checking the art: `PocketPet --sheet out.png [species]`

import Cocoa
import SwiftUI

let canvasW = 64, canvasH = 52

/// Optional hat for every pose in a sheet: `PocketPet --sheet out.png goose party`
var sheetHat: Hat?
/// Optional glasses for every pose in a sheet: `PocketPet --sheet out.png fox round`
var sheetGlasses: Glasses?

func renderSheet(_ path: String, only: String? = nil) {
    let key = only == "key"
    let s: CGFloat = only == nil ? 2 : (key || only == "sheepkit" ? 3 : 5)
    var cells: [(String, Canvas, [CGColor])] = []

    func add(_ name: String, _ sp: Species, _ edit: (inout Pose) -> Void) {
        var p = Pose()
        edit(&p)
        if let h = sheetHat, !p.nightcap { p.outfit.hat = h }
        if let g = sheetGlasses { p.outfit.glasses = g }
        var c = Canvas(canvasW, canvasH)
        let a = drawPet(&c, sp, p, cx: canvasW / 2)
        drawBlower(&c, sp, a, length: p.blower)
        c.outline()
        c.finishLines()
        cells.append((name, c, makePalette(sp.colors)))
    }

    if only == "sheepkit" {            // every accessory on Puff, one per row, across every pose it takes
        let poses: [(String, (inout Pose) -> Void)] = [
            ("STAND", { _ in }), ("WALK", { $0.stance = .walk; $0.phase = 1.2 }), ("SIT", { $0.stance = .sit }),
            ("HOP", { $0.stance = .leap; $0.eyes = .happy }), ("DROP", { $0.stance = .leap; $0.arm = .down }),
            ("LAND", { $0.stance = .crouch }), ("LIE", { $0.stance = .lie; $0.eyes = .half }),
            ("POPCORN", { $0.stance = .sit; $0.prop = .popcorn; $0.arm = .scoop; $0.eyes = .up }),
            ("READ", { $0.prop = .book; $0.stance = .lie; $0.headDY = 1 }),
            ("TYPE", { $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap; $0.headDY = 1 }),
            ("NAP", { $0.stance = .curl; $0.eyes = .closed }), ("WAKE", { $0.stance = .curl; $0.eyes = .wide }),
            ("HELD", { $0.stance = .held }), ("UMBRELLA", { $0.stance = .umbrella }),
            ("GLASS", { $0.stance = .front; $0.eyes = .happy }), ("UPRIGHT", { $0.stance = .upright; $0.eyes = .happy }),
            ("DANCE", { $0.stance = .stand; $0.lean = 1; $0.hop = 1; $0.eyes = .happy }),
            ("CARRY", { $0.stance = .sit; $0.blush = true; $0.eyes = .up }),
        ]
        var kits: [(String, (inout Pose) -> Void)] = [("NONE", { _ in })]
        for h in Hat.allCases where h != .none { kits.append((h.rawValue.uppercased(), { $0.outfit.hat = h })) }
        for g in Glasses.allCases where g != .none { kits.append((g.rawValue.uppercased(), { $0.outfit.glasses = g })) }
        for n in Neckwear.allCases where n != .none { kits.append((n.rawValue.uppercased(), { $0.outfit.neck = n })) }
        kits.append(("PHONES", { $0.phones = true })); kits.append(("NIGHTCAP", { $0.nightcap = true }))
        for (kn, kit) in kits { for (pn, pose) in poses { add("\(kn) \(pn)", .sheep) { pose(&$0); kit(&$0) } } }
    }
    if only == "puffpop" {             // Puff watching with its popcorn, every frame of the cycle, plain, in a hat, with headphones
        let frames: [(String, (inout Pose) -> Void)] = [
            ("WATCH", { $0.eyes = .up }), ("CHEW", { $0.eyes = .up; $0.mouth = .open }), ("BLINK", { $0.eyes = .closed }),
            ("DIP", { $0.arm = .scoop }), ("MUNCH", { $0.arm = .toMouth; $0.eyes = .up; $0.mouth = .open }),
            ("MUNCH 2", { $0.arm = .toMouth; $0.eyes = .up }),
        ]
        for (kn, kit) in [("", { (_: inout Pose) in }), ("HAT ", { (p: inout Pose) in p.outfit.hat = .santa }), ("PHONES ", { (p: inout Pose) in p.phones = true })] {
            for (fn, f) in frames { add(kn + fn, .sheep) { $0.stance = .sit; $0.prop = .popcorn; $0.tailUp = false; f(&$0); kit(&$0) } }
        }
    }
    if only == "cozy" {                // movie nights: every pet with its blanket and cocoa, and mid-sip in a hat
        for sp in Species.allCases {
            add(sanitize(sp.title), sp) { $0.stance = .sit; $0.prop = .cocoa; $0.eyes = .up }
            add("SIP", sp) { $0.stance = .sit; $0.prop = .cocoa; $0.sip = sipSteps; $0.eyes = .happy; $0.outfit.hat = .santa }
        }
        for b in Blanket.allCases {            // every blanket, on one facing you and one side on, with the cups in turn
            for (i, sp) in [Species.ginger, .parrot].enumerated() {
                let n = Blanket.allCases.firstIndex(of: b)! + i
                add(b.rawValue.uppercased(), sp) { $0.stance = .sit; $0.prop = .cocoa; $0.outfit.cozy = Cozy(blanket: b, cup: Cup.allCases[n % Cup.allCases.count]) }
            }
        }
    }
    if only == "newyear" {             // New Year's: every pet blowing its party blower, rolled up and out
        for sp in Species.allCases {
            for n in [1, 10] { add(n == 1 ? sanitize(sp.title) : "TOOT", sp) { $0.stance = .sit; $0.eyes = .happy; $0.outfit.hat = .party; $0.blower = n } }
        }
    }
    if only == "lantern" {             // Lunar New Year: the ones that float down on a lantern, and the tortoise's balloons
        for sp in [Species.ginger, .siamese, .tuxedo, .calico, .dalmatian, .fox, .redPanda, .rat] {
            add(sanitize(sp.title), sp) { $0.stance = .umbrella; $0.eyes = .happy; $0.float = .lantern }
        }
        for u in [0.3, 0.65, 0.85, 1.15, 1.4, 1.85, 2.1] { add("POP \(u)", .turtle) { $0.stance = .squash; $0.balloons = balloonPops.map { u - $0 }; $0.tuck = 1 } }
        for k in 0..<4 { add("SWAY \(k + 1)", .turtle) { $0.stance = .umbrella; $0.eyes = .happy; $0.phase = Double(k) * 1.57 } }
    }
    if only == "turn" {                // one page turn, frame by frame
        for (i, k) in [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1.0].enumerated() {
            add("FRAME \(i + 1)", .ginger) { $0.prop = .book; $0.turn = k; $0.stance = .lie; $0.headDY = 1; $0.tailUp = false; if k > 0.15 && k < 0.8 { $0.headDX = -1 } }
        }
    }
    if only == "glass" {               // every pet up against the screen
        for sp in Species.lineup where !sp.isBird && sp != .bat && sp != .turtle {
            add(sanitize(sp.title), sp) { $0.stance = .front }
        }
    }
    if only == "dress" {               // the tortoise in its outfits, every pose
        let outfits: [Outfit] = [Outfit(hat: .topHat, glasses: .round, neck: .bowtie), Outfit(hat: .crown, glasses: .hearts, neck: .scarf),
                                 Outfit(hat: .witch, glasses: .shades, neck: .bell), Outfit(hat: .flower, glasses: .none, neck: .bandana)]
        for o in outfits {
            add("STAND", .turtle) { $0.outfit = o }
            add("WALK", .turtle) { $0.outfit = o; $0.stance = .walk; $0.phase = 1 }
            add("READ", .turtle) { $0.outfit = o; $0.stance = .upright; $0.prop = .book }
            add("TYPE", .turtle) { $0.outfit = o; $0.stance = .upright; $0.prop = .laptop }
            add("SHELL", .turtle) { $0.outfit = o; $0.stance = .squash; $0.tuck = 1 }
            add("TUCKING", .turtle) { $0.outfit = o; $0.stance = .stand; $0.tuck = 0.6 }
        }
        for o in [Outfit(), outfits[0], outfits[1]] {
            add("TYPE MUSIC", .turtle) { $0.outfit = o; $0.stance = .upright; $0.prop = .laptop; $0.phones = true; $0.arm = .tap }
            add("READ MUSIC", .turtle) { $0.outfit = o; $0.stance = .upright; $0.prop = .book; $0.phones = true }
            add("WALK MUSIC", .turtle) { $0.outfit = o; $0.stance = .walk; $0.phones = true }
        }
    }
    if only == "necks" {               // every pet side on, in each neckwear
        for sp in Species.lineup {
            for n in Neckwear.allCases where n != .none {
                add(n.rawValue.uppercased(), sp) { $0.outfit = Outfit(neck: n); $0.stance = .walk; $0.phase = 1 }
            }
        }
    }
    if only == "ratlook" {             // Pip in every outfit, pose by pose, plus a walk cycle and getting spooked
        let outfits: [Outfit] = [Outfit(), Outfit(hat: .topHat, glasses: .none, neck: .bowtie), Outfit(hat: .crown, glasses: .hearts, neck: .bell),
                                 Outfit(hat: .party, glasses: .round, neck: .scarf), Outfit(hat: .witch, glasses: .shades, neck: .bandana),
                                 Outfit(hat: .bow, glasses: .none, neck: .none), Outfit(hat: .flower, glasses: .round, neck: .none),
                                 Outfit(hat: .cowboy, glasses: .none, neck: .scarf), Outfit(hat: .santa, glasses: .none, neck: .bell)]
        for o in outfits {
            add("STAND", .rat) { $0.outfit = o }
            add("WALK", .rat) { $0.outfit = o; $0.stance = .walk; $0.phase = 1.2 }
            add("SIT", .rat) { $0.outfit = o; $0.stance = .sit }
            add("UPRIGHT", .rat) { $0.outfit = o; $0.stance = .upright }
            add("SCARED", .rat) { $0.outfit = o; $0.stance = .crouch; $0.eyes = .wide; $0.earsFlat = true; $0.wiggle = 1 }
            add("PROPELLER", .rat) { $0.outfit = o; $0.stance = .umbrella; $0.eyes = .happy }
        }
        for o in [Outfit(), Outfit(hat: .topHat, glasses: .round, neck: .bowtie)] {
            add("TYPE", .rat) { $0.outfit = o; $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap; $0.headDY = 1 }
            add("TYPE 2", .rat) { $0.outfit = o; $0.stance = .sit; $0.prop = .laptop; $0.arm = .forward }
            add("MUSIC", .rat) { $0.outfit = o; $0.stance = .sit; $0.phones = true; $0.eyes = .happy }
            add("MUSIC WALK", .rat) { $0.outfit = o; $0.stance = .walk; $0.phase = 1.2; $0.phones = true }
            add("MUSIC TYPE", .rat) { $0.outfit = o; $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap; $0.phones = true }
            add("MUSIC HANG", .rat) { $0.outfit = o; $0.stance = .umbrella; $0.phones = true; $0.eyes = .happy }
            add("READ", .rat) { $0.outfit = o; $0.prop = .book; $0.stance = .lie; $0.headDY = 1 }
            add("THINKING", .rat) { $0.outfit = o; $0.prop = .book; $0.thinking = true; $0.spin = 3; $0.stance = .sit; $0.arm = .tap }
            add("PAGE", .rat) { $0.outfit = o; $0.prop = .book; $0.turn = 0.35; $0.stance = .lie; $0.headDY = 1 }
            add("DOZING", .rat) { $0.outfit = o; $0.prop = .book; $0.eyes = .closed; $0.blush = true; $0.stance = .lie; $0.headDY = 3; $0.headDX = 2; $0.onBook = true }
            add("READ MUSIC", .rat) { $0.outfit = o; $0.prop = .book; $0.stance = .lie; $0.headDY = 1; $0.phones = true }
            add("SLEEP", .rat) { $0.outfit = o; $0.stance = .curl; $0.eyes = .closed; $0.nightcap = true }
        }
        for i in 0..<8 { add("WALK \(i)", .rat) { $0.stance = .walk; $0.phase = Double(i) * Double.pi / 4; $0.tail = Double(i) * 0.12 } }
        for i in 0..<4 { add("SPOOK \(i)", .rat) { $0.stance = .crouch; $0.eyes = .wide; $0.earsFlat = true; $0.wiggle = i % 2 == 0 ? 1 : -1 } }
        add("REAR SCARED", .rat) { $0.stance = .upright; $0.eyes = .wide }
        add("FLEE", .rat) { $0.stance = .walk; $0.phase = 1.2; $0.eyes = .wide; $0.earsFlat = true }
    }
    if only == "pandalook" {           // Maple in every outfit, pose by pose, plus its picker face, the glass and dancing
        let outfits: [Outfit] = [Outfit(), Outfit(hat: .topHat, glasses: .none, neck: .bowtie), Outfit(hat: .crown, glasses: .hearts, neck: .bell),
                                 Outfit(hat: .party, glasses: .round, neck: .scarf), Outfit(hat: .witch, glasses: .shades, neck: .bandana),
                                 Outfit(hat: .bow, glasses: .none, neck: .none), Outfit(hat: .flower, glasses: .round, neck: .none),
                                 Outfit(hat: .cowboy, glasses: .none, neck: .scarf), Outfit(hat: .santa, glasses: .none, neck: .bell)]
        for o in outfits {
            add("STAND", .redPanda) { $0.outfit = o }
            add("WALK", .redPanda) { $0.outfit = o; $0.stance = .walk; $0.phase = 1.2 }
            add("SIT", .redPanda) { $0.outfit = o; $0.stance = .sit; $0.tailUp = false }
            add("UPRIGHT", .redPanda) { $0.outfit = o; $0.stance = .upright }
            add("LIE", .redPanda) { $0.outfit = o; $0.stance = .lie; $0.tailUp = false }
            add("READ", .redPanda) { $0.outfit = o; $0.prop = .book; $0.stance = .lie; $0.headDY = 1; $0.tailUp = false }
        }
        for o in [Outfit(), Outfit(hat: .topHat, glasses: .round, neck: .bowtie)] {
            add("TYPE", .redPanda) { $0.outfit = o; $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap; $0.headDY = 1; $0.tailUp = false }
            add("MUSIC", .redPanda) { $0.outfit = o; $0.stance = .sit; $0.phones = true; $0.eyes = .happy; $0.tailUp = false }
            add("MUSIC WALK", .redPanda) { $0.outfit = o; $0.stance = .walk; $0.phase = 1.2; $0.phones = true }
            add("SCARED", .redPanda) { $0.outfit = o; $0.stance = .crouch; $0.eyes = .wide; $0.earsFlat = true; $0.wiggle = 1 }
            add("ARMS UP", .redPanda) { $0.outfit = o; $0.stance = .upright; $0.arm = .raised; $0.eyes = .wide; $0.mouth = .open }
            add("SLEEP", .redPanda) { $0.outfit = o; $0.stance = .curl; $0.eyes = .closed; $0.nightcap = true }
        }
        for g in [Glasses.round, .shades, .hearts] {
            add("FACE " + g.rawValue.uppercased(), .redPanda) { $0.outfit = Outfit(glasses: g); $0.stance = .sit; $0.tailUp = false }
        }
        add("PAW ON GLASS", .redPanda) { $0.stance = .front; $0.eyes = .happy; $0.mouth = .open; $0.blush = true }
        add("GLASS BLINK", .redPanda) { $0.stance = .front; $0.glassT = 2.5; $0.glassIn = 1 }
        // the pet picker's face, cropped the way the picker crops it
        for o in [Outfit(), Outfit(hat: .crown), Outfit(glasses: .round)] {
            var p = Pose(); p.outfit = o; p.stance = .sit; p.tailUp = false; p.headDY = 99
            var c = Canvas(canvasW, canvasH)
            let a = drawPet(&c, .redPanda, p, cx: canvasW / 2)
            c.outline()
            c.finishLines()
            cells.append(("PICKER", c.cropped(a.headX - 7, a.headTop - (o.hat != .none ? 8 : 3), a.headX + 7, a.headTop + 9), makePalette(Species.redPanda.colors)))
        }
    }
    if only == "caps" {                // every pet asleep in its nightcap
        for sp in Species.lineup {
            add(sanitize(sp.title), sp) { $0.nightcap = true; $0.stance = .curl; $0.eyes = .closed; $0.tailUp = false }
            add("LIE", sp) { $0.nightcap = true; $0.stance = .lie; $0.eyes = .closed; $0.tailUp = false }
        }
    }
    if only == "hats" {                // every hat on every pet: standing, walking side on, sitting, reading
        for sp in Species.lineup {
            for h in Hat.allCases where h != .none {
                add(h.rawValue.uppercased(), sp) { $0.outfit = Outfit(hat: h) }
                add("WALK", sp) { $0.outfit = Outfit(hat: h); $0.stance = .walk; $0.phase = 1 }
                add("SIT", sp) { $0.outfit = Outfit(hat: h); $0.stance = .sit; $0.tailUp = false }
                add("READ", sp) { $0.outfit = Outfit(hat: h); $0.prop = .book; $0.tailUp = false; if sp == .turtle { $0.stance = .upright } else if sp.isBird { $0.stance = .sit } else if sp != .bat { $0.stance = .lie; $0.headDY = 1 } }
            }
        }
    }
    if only == "paw" {                 // paw on the glass, frame by frame: rising in, pressing, a high five
        let frames: [(String, Double, Double, Double)] = [("IN 1", 0.1, 0.25, -1), ("IN 2", 0.25, 0.6, -1), ("PRESS L", 0.6, 1, -1), ("PRESS R", 1.1, 1, -1),
                                                            ("BLINK", 2.5, 1, -1), ("HIGH FIVE", 1.0, 1, 0.1), ("HIGH FIVE 2", 1.0, 1, 0.5), ("OUT", 3.5, 0.3, -1)]
        for (name, gt, gin, hf) in frames { add(name, .calico) { $0.stance = .front; $0.glassT = gt; $0.glassIn = gin; $0.highFive = hf } }
    }
    if only == "tuck" {                // the turtle pulling into its shell, frame by frame
        for (i, k) in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0].enumerated() {
            add("TUCK \(i + 1)", .turtle) { $0.tuck = k; $0.stance = k >= 0.95 ? .squash : .stand }
        }
    }
    if only == "study" {               // study mode for every pet: reading, thinking hard, dozing off
        for sp in Species.lineup {
            let quad = !sp.isBird && sp != .bat && sp != .turtle
            add(sanitize(sp.title), sp) { $0.prop = .book; $0.tailUp = false; if quad { $0.stance = .lie; $0.headDY = 1 }; if sp == .turtle { $0.stance = .upright }; if sp.isBird { $0.stance = .sit }; if sp == .goose { $0.headDY = 3; $0.headDX = 2 } }
            add("THINKING", sp) { $0.prop = .book; $0.thinking = true; $0.spin = 3; $0.tailUp = false; if quad { $0.stance = .sit; $0.arm = .tap }; if sp == .turtle { $0.stance = .upright }; if sp.isBird { $0.stance = .sit } }
            add("PAGE", sp) { $0.prop = .book; $0.turn = 0.35; $0.tailUp = false; if quad { $0.stance = .lie; $0.headDY = 1 }; if sp == .turtle { $0.stance = .upright }; if sp.isBird { $0.arm = .raised }; if sp.isBird { $0.stance = .sit }; if sp == .goose { $0.headDY = 3; $0.headDX = 2 } }
            add("DOZING", sp) { $0.prop = .book; $0.eyes = .closed; $0.blush = true; $0.tailUp = false; if quad { $0.stance = .lie; $0.headDY = 3; $0.headDX = 2; $0.onBook = true }; if sp == .turtle { $0.stance = .upright; $0.onBook = true }; if sp.isBird { $0.stance = .sit; $0.headDY = sp == .goose ? 6 : 2 } }
        }
    }
    if key {
        for sp in Species.lineup {
            add(sanitize(sp.title), sp) { _ in }
            add("SIT", sp) { $0.stance = .sit; $0.tailUp = false }
            add("HAPPY", sp) { $0.eyes = .happy; $0.mouth = sp.family == .dog ? .tongue : .open; $0.blush = true; if !sp.isBird { $0.stance = .sit } }
        }
    }
    for sp in Species.allCases where (only == nil || sp.rawValue == only) && only != "study" && only != "turn" && only != "glass" && only != "tuck" && only != "paw" && only != "dress" && only != "necks" && only != "hats" && only != "caps" && only != "ratlook" && only != "sheepkit" && only != "puffpop" && only != "cozy" && only != "newyear" && only != "lantern" && only != "pandalook" {
        add(sanitize(sp.title), sp) { _ in }
        add("WALK", sp) { $0.stance = .walk; $0.phase = 1.2 }
        add("SIT", sp) { $0.stance = .sit; $0.tailUp = false }
        if sp == .goose { add("FLOP", sp) { $0.stance = .lie; $0.flop = true }; add("FLOP BLINK", sp) { $0.stance = .lie; $0.flop = true; $0.eyes = .closed } }
        if sp == .goose { for r in GooseRest.allCases { add("REST \(r)".uppercased(), sp) { $0.stance = .sit; $0.rest = r } } }
        if sp == .fox { add("FRONT SIT", sp) { $0.stance = .sit; $0.frontSit = true }; add("FRONT BLINK", sp) { $0.stance = .sit; $0.frontSit = true; $0.eyes = .closed }
            for o in [0, -11, -30] { add("PEEK \(-o)", sp) { $0.stance = .sit; $0.peek = o } } }
        add("TYPE", sp) { $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap; $0.tailUp = false; if sp == .goose { $0.headDX = 2; $0.headDY = 7 } else { $0.headDY = 1 }; if sp == .turtle { $0.stance = .upright; $0.headDY = 0 } }
        add("TYPE 2", sp) { $0.stance = .sit; $0.prop = .laptop; $0.arm = .forward; $0.tailUp = false; if sp == .goose { $0.headDX = 2; $0.headDY = 7 }; if sp == .turtle { $0.stance = .upright; $0.arm = .tap; $0.phase = 0.15 } }
        add("POPCORN", sp) { $0.stance = .sit; $0.prop = .popcorn; $0.arm = sp.isBird ? .forward : .scoop; $0.eyes = .up; $0.tailUp = false }
        add("MUSIC", sp) { $0.stance = sp.isBird ? .stand : .sit; $0.phones = true; $0.eyes = .happy; $0.tailUp = false }
        add("CALENDAR", sp) { $0.stance = .sit; $0.prop = .calendar; $0.arm = .hold; $0.tailUp = false }
        add("WATER", sp) { $0.stance = .sit; $0.prop = .glass; $0.arm = sp.isBird ? .forward : .hold; $0.tailUp = false }
        add("SIP", sp) { $0.stance = .sit; $0.prop = .glass; $0.arm = sp.isBird ? .forward : .toMouth; $0.eyes = .happy; $0.tailUp = false }
        add("SCARED", sp) { $0.stance = sp.isBird || sp == .bat ? .stand : .crouch; $0.eyes = .wide; $0.earsFlat = true; $0.mouth = .open; $0.wiggle = 1; if sp.isBird || sp == .bat { $0.arm = .raised } }
        add("NAP", sp) { $0.stance = sp.isBird ? .sit : .curl; $0.eyes = .closed; if sp == .goose { $0.headDX = -1; $0.headDY = 12 } else if sp.isBird { $0.headDY = 3 } }
        add("SLEEP", sp) { $0.stance = sp.isBird ? .sit : .curl; $0.eyes = .closed; $0.nightcap = true; if sp == .goose { $0.headDX = -1; $0.headDY = 12 } else if sp.isBird { $0.headDY = 3 } }
        if sp.isBird {
            let goose = sp == .goose
            add("PECK", sp) { $0.headDX = goose ? 4 : 3; $0.headDY = goose ? 24 : 9; $0.eyes = .closed }
            add("PREEN", sp) { $0.headDX = goose ? -2 : -3; $0.headDY = goose ? 11 : 2; $0.eyes = .closed }
            add("SNACK", sp) { $0.stance = .sit; $0.prop = .popcorn; $0.headDX = goose ? 4 : 3; $0.headDY = goose ? 13 : 4; $0.eyes = .closed }
            add("GAZE", sp) { $0.eyes = .up; $0.headDY = -2 }
            add("FLY", sp) { $0.stance = .fly; $0.arm = .raised }
            add("FLY 2", sp) { $0.stance = .fly; $0.arm = .down }
            add("HONK", sp) { $0.mouth = .open; $0.arm = .raised; $0.eyes = .wide }
        } else {
            add("LIE", sp) { $0.stance = .lie; $0.eyes = .half }
            add("STRETCH", sp) { $0.stance = .stretch; $0.eyes = .closed; $0.mouth = .open }
            add("HUNT", sp) { $0.stance = .crouch; $0.eyes = .wide; $0.wiggle = 1 }
            add("LEAP", sp) { $0.stance = .leap; $0.eyes = .wide }
            add("UPRIGHT", sp) { $0.stance = .upright; $0.eyes = .happy; $0.mouth = .tongue }
            add("EAT", sp) { $0.stance = .eat; $0.eyes = .happy }
            add("UMBRELLA", sp) { $0.stance = .umbrella }
            add("HELD", sp) { $0.stance = .held }
            add("HAPPY", sp) { $0.eyes = .happy; $0.mouth = .open; $0.blush = true }
            add("PAW ON GLASS", sp) { $0.stance = .front; $0.eyes = .happy; $0.mouth = .open; $0.blush = true }
            if sp == .redPanda {
                add("ARMS UP", sp) { $0.stance = .upright; $0.arm = .raised; $0.eyes = .wide; $0.mouth = .open }
                add("LOOK ROUND", sp) { $0.stance = .upright; $0.tailUp = true }
                add("EAT FROM PAW", sp) { $0.stance = .sit; $0.arm = .toMouth; $0.eyes = .happy; $0.mouth = .open; $0.tailUp = false }
                add("GROOM", sp) { $0.stance = .sit; $0.arm = .lick; $0.eyes = .closed; $0.mouth = .tongue; $0.tailUp = false }
            }
        }
    }
    if only == nil {
        let outfits: [Outfit] = [
            Outfit(hat: .topHat, glasses: .none, neck: .bowtie), Outfit(hat: .crown, glasses: .hearts, neck: .none),
            Outfit(hat: .party, glasses: .none, neck: .scarf), Outfit(hat: .crown, glasses: .round, neck: .bell),
            Outfit(hat: .witch, glasses: .none, neck: .bandana), Outfit(hat: .cowboy, glasses: .shades, neck: .none),
            Outfit(hat: .bow, glasses: .none, neck: .bell), Outfit(hat: .flower, glasses: .round, neck: .scarf),
        ]
        for (i, o) in outfits.enumerated() {
            let sp = [Species.goose, .ginger, .calico, .dalmatian, .siamese, .tuxedo, .ginger, .dalmatian][i]
            add("OUTFIT", sp) { $0.outfit = o; $0.stance = sp.isBird ? .stand : .sit; $0.tailUp = false }
        }
        for k in [ItemKind.fish, .milk, .bread, .cheese, .berry, .sausage, .cookie, .ball, .yarn] {
            cells.append(("ITEM", itemCanvas(k, bites: 0, frame: 0), basePalette))
        }
        for (i, bp) in butterflyPalettes.enumerated() { cells.append(("BFLY", itemCanvas(.butterfly, bites: 0, frame: 0, variant: i), makePalette(bp))) }
        for i in 0..<4 { cells.append(("RANDOM", itemCanvas(.butterfly, bites: 0, frame: i == 3 ? 1 : 0, variant: i), makePalette(randomButterflyPalette()))) }
    }

    let cols = only == "sheepkit" ? 18 : only == nil ? 10 : (key ? 9 : (only == "necks" || only == "hats" ? 8 : 6))
    let cellW = CGFloat(canvasW) * s + 8, cellH = CGFloat(canvasH) * s + 22
    let rowsN = (cells.count + cols - 1) / cols
    let W = Int(CGFloat(cols) * cellW), H = Int(CGFloat(rowsN) * cellH)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    ctx.translateBy(x: 0, y: CGFloat(H))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setShouldAntialias(false)
    ctx.setFillColor(CGColor(srgbRed: 0.93, green: 0.90, blue: 0.86, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    for (i, cell) in cells.enumerated() {
        let ox = CGFloat(i % cols) * cellW + 4, oy = CGFloat(i / cols) * cellH + 4
        ctx.setFillColor(CGColor(srgbRed: 0.97, green: 0.95, blue: 0.92, alpha: 1))
        ctx.fill(CGRect(x: ox, y: oy, width: CGFloat(canvasW) * s, height: CGFloat(canvasH) * s))
        let c = cell.1
        cell.1.draw(ctx, ox + (CGFloat(canvasW - c.w) * s) / 2, oy + (CGFloat(canvasH - c.h) * s) / 2, s, cell.2)
        drawText(cell.0, ctx, ox, oy + CGFloat(canvasH) * s + 4, 2, basePalette[1])
    }
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// Renders the control panel to a PNG (for checking the UI): `PocketPet --panel out.png <tab> [dark] [color] [--season winter|none]`
@MainActor func renderPanel(_ path: String, tab: Int) {
    plainGlass = true
    let w = World()
    w.hidden = true
    w.load()
    w.ui.world = w
    w.ui.tab = tab >= 10 ? 4 : tab          // 3: Focus, 4: Settings, 11-13: Settings with a calendar way open
    if tab >= 10 && tab < 20 { w.ui.calWay = tab - 10 }
    if tab == 30 { w.ui.tab = 1; w.ui.slot = .blanket }                                     // 30: the closet's blankets
    if tab >= 31 && tab <= 34 { w.ui.tab = 1; w.ui.touched = [.phones, .snack, .nightcap, .laptop][tab - 31] }       // 31-34: all of them, its headphones, snack, nightcap or laptop in use
    if tab == 40 { w.ui.tab = 0; w.ui.choosing = true }                                    // 40: every pet, after the Pets tab's +
    if tab == 41 { w.ui.tab = 0; w.ui.pointed = w.pet.id }                                 // 41: the cursor on your main pet, with its x
    if tab == 42 || tab == 43 {                                                            // 42: three more pets out (not saved); 43: after the +
        w.ui.tab = 0; w.ui.choosing = tab == 43
        w.companions = [Species.giraffe, .redPanda, .rat, .goose].filter { $0 != w.pet.species }.prefix(3).map {
            Pet(world: w, record: PetRecord(id: $0.rawValue, species: $0, name: $0.defaultName, outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
        }
    }
    if tab == 44 {                                                                         // 44: every pet out (not saved)
        w.ui.tab = 0; w.multiPets = true; w.goCrazy = true
        w.companions = Species.lineup.filter { $0 != w.pet.species }.map {
            Pet(world: w, record: PetRecord(id: $0.rawValue, species: $0, name: $0.defaultName, outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
        }
    }
    if tab == 2 || tab == 20 { w.ui.tab = 2; w.player.preview(connected: tab == 20) }
    w.hidden = false                // windows were never shown; this just keeps the menu's header normal
    w.seasonalLooks = true
    w.colorIcons = CommandLine.arguments.contains("color")
    w.pet.mode = .idle
    w.pet.renderCanvas()
    // on a white panel over the same backdrop as the cards, so it reads on light and dark pages alike
    let r = ImageRenderer(content: RootView(m: w.ui)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(nsColor: .windowBackgroundColor)))
        .padding(20).background(Color.gray.opacity(0.4))
        .environment(\.colorScheme, CommandLine.arguments.contains("dark") ? .dark : .light))
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return }
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// Renders the pet walking on each edge (floor, right wall, ceiling, left wall): `PocketPet --edges out.png`
@MainActor func renderEdges(_ path: String) {
    let w = World()
    w.hidden = true
    w.sizeSetting = 4
    let pet = Pet(world: w, record: PetRecord(id: "x", species: .ginger, name: "Mango", outfit: Outfit(hat: .party), fullness: 80, happiness: 80, energy: 80, x: 0))
    w.pet = pet
    pet.mode = .walk
    let side = pet.side
    let W = Int(side * 4 + 30), H = Int(side + 20)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(CGColor(gray: 0.85, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    for e in 0..<4 {
        pet.edge = e
        pet.renderCanvas()
        ctx.saveGState()
        ctx.translateBy(x: 10 + CGFloat(e) * (side + 4), y: 10)
        ctx.setFillColor(CGColor(gray: 0.95, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
        ctx.setFillColor(CGColor(red: 0.3, green: 0.6, blue: 0.9, alpha: 1))
        let wall: CGRect = [CGRect(x: 0, y: side - 3, width: side, height: 3), CGRect(x: side - 3, y: 0, width: 3, height: side),
                            CGRect(x: 0, y: 0, width: side, height: 3), CGRect(x: 0, y: 0, width: 3, height: side)][e]
        ctx.fill(wall)
        pet.draw(ctx)
        ctx.restoreGState()
    }
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// Renders the agenda card from sample events: `PocketPet --card out.png`
@MainActor func renderCard(_ path: String) {
    plainGlass = true
    let d = Calendar.current.startOfDay(for: Date())
    func ev(_ h: Double, _ m: Double, _ title: String, all: Bool = false, day: Double = 0) -> CalEvent {
        let s = d.addingTimeInterval(day * 86400 + h * 3600 + m * 60)
        return CalEvent(id: title, title: title, start: s, end: s.addingTimeInterval(all ? 86400 : 3600), allDay: all)
    }
    let now = d.addingTimeInterval(9.75 * 3600)
    func at(_ e: CalEvent, _ place: String) -> CalEvent { var e = e; e.location = place; return e }
    // made-up sample day for the README
    let events = [ev(0, 0, "Mom's birthday", all: true), ev(0, 0, "Project due", all: true), at(ev(9, 15, "Team standup"), "Room 3"),
                  ev(10, 45, "Coffee with Alex"), at(ev(11, 30, "Design review"), "https://meet.google.com/abc"),
                  at(ev(12, 30, "Yoga"), "Studio, 2nd floor, 12 Main Street"), ev(13, 30, "Lunch"), ev(15, 0, "Study session"),
                  ev(18, 0, "Dentist"), ev(19, 30, "Movie night"), ev(9, 30, "Piano lesson", day: 1)]
    let late = d.addingTimeInterval(20.6 * 3600)
    let sp = MusicPlayer()
    sp.preview(connected: false)
    let view = VStack(spacing: 20) {
        AgendaView(agenda: Agenda.build(events, now: now))
        AgendaView(agenda: Agenda.build(events, tasks: [ev(13, 20, "History essay", day: 1), ev(15, 45, "Maths worksheet", day: 3),
                                                         ev(11, 5, "Biology lab report", day: 5), ev(9, 30, "Piano  Lesson", day: 1)], now: late))
        AgendaView(agenda: Agenda.build([], tasks: [ev(13, 20, "History essay", day: 1)], calendar: false, now: late))
        MusicCardView(player: sp, model: MusicCardModel())
        HStack(spacing: 16) {
            WaterView(had: "3", goal: "8", progress: 3 / 8)
            WaterView(had: "4", goal: "8", progress: 4 / 8, done: true)
            WaterView(had: "1,250", goal: "2,000 ml", progress: 0.625)
        }
        BellView(bell: World().iconImage(.bell), title: "Alex", detail: "2 new messages")
        ToastView(title: "Goose is hidden", detail: "Press ⌃⌥P, or open Pocket Pet again, to bring them back.")
        AskView(title: "Sharing your screen?", detail: "Goose can hide until you're done.", yes: "Hide", no: "Stay")
        HabitView(text: "Stretch", schedule: "Every hour")
        NameTagView(name: "Goose")
    }.padding(20).background(Color.gray.opacity(0.4))
    .environment(\.colorScheme, CommandLine.arguments.contains("dark") ? .dark : .light)
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return }
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// The Advanced Settings window, drawn by the app itself (no screen recording needed): `PocketPet --settings-shot out.png Water`
@MainActor func renderSettingsWindow(_ path: String, pane: String) {
    let w = World()
    w.hidden = true
    w.load()
    w.ui.world = w
    let win = w.makeAdvancedWindow()
    win.contentView = NSHostingView(rootView: AdvancedSettingsView(m: w.ui, start: pane))
    win.setFrame(NSRect(x: -4000, y: 200, width: 720, height: 560), display: true)     // off screen
    win.orderFrontRegardless()
    RunLoop.main.run(until: Date().addingTimeInterval(1.5))
    // `scrolled`: the page scrolled halfway, to see its rows at both edges
    if CommandLine.arguments.contains("scrolled") {
        func scrolls(_ v: NSView) -> [NSScrollView] { (v as? NSScrollView).map { [$0] } ?? v.subviews.flatMap(scrolls) }
        // what the mouse is over in the middle of the page has to be in the scrolling part, or the wheel does nothing
        if let v = win.contentView {
            let spots = [0.3, 0.45, 0.6, 0.75].map { v.convert(NSPoint(x: v.bounds.width * 0.65, y: v.bounds.height * $0), to: v.superview) }
            print("under the mouse:", spots.map { p in v.hitTest(p).map { $0.enclosingScrollView != nil ? "scrolls" : "BLOCKED by \(type(of: $0))" } ?? "nothing" })
        }
        let far = { (s: NSScrollView) in (s.documentView?.frame.height ?? 0) - s.contentView.bounds.height }
        if let s = win.contentView.map(scrolls)?.filter({ $0.frame.width > 300 }).max(by: { far($0) < far($1) }), far(s) > 0 {
            s.contentView.scroll(to: NSPoint(x: 0, y: far(s) / 2))
            s.reflectScrolledClipView(s.contentView)
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        }
    }
    // `view` at the end: drawn without the window server, for when it has nothing to show (a locked or sleeping screen)
    if CommandLine.arguments.contains("view"), let v = win.contentView?.superview ?? win.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        return
    }
    // the window as the window server drew it (an app may always capture its own windows)
    typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
    let fn = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage").map { unsafeBitCast($0, to: Capture.self) }
    if let img = fn?(.null, 8, UInt32(win.windowNumber), 9)?.takeRetainedValue() {
        try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    win.orderOut(nil)
}

/// The README's screenshots in one picture, on the pets lineup's cream: the menu, today's calendar, the music card and
/// a water break, side by side. `PocketPet --screens out.png`
@MainActor func renderScreens(_ path: String) {
    plainGlass = true
    let w = World()
    w.hidden = true
    w.load()
    w.ui.world = w
    w.ui.tab = 0
    w.hidden = false
    w.pet.mode = .idle
    w.pet.fullness = 84; w.pet.happiness = 92; w.pet.energy = 76          // a well looked-after pet for the picture
    w.pet.renderCanvas()
    // a made-up cover for the sample song: a warm gradient, nothing real
    let cover = NSImage(size: NSSize(width: 120, height: 120), flipped: false) { r in
        let g = NSGradient(colors: [NSColor(red: 1, green: 0.62, blue: 0.45, alpha: 1), NSColor(red: 0.93, green: 0.36, blue: 0.56, alpha: 1)])
        g?.draw(in: r, angle: -60)
        return true
    }
    ArtCache.put("preview:cover", cover)
    let d = Calendar.current.startOfDay(for: Date())
    func ev(_ h: Double, _ m: Double, _ title: String, _ place: String? = nil, all: Bool = false) -> CalEvent {
        let s = d.addingTimeInterval(h * 3600 + m * 60)
        var e = CalEvent(id: title, title: title, start: s, end: s.addingTimeInterval(all ? 86400 : 3600), allDay: all)
        e.location = place
        return e
    }
    // made-up sample day
    let events = [ev(0, 0, "Mom's birthday", all: true), ev(9, 15, "Team standup", "Room 3"), ev(10, 45, "Coffee with Alex"),
                  ev(11, 30, "Design review", "https://meet.google.com/abc"), ev(12, 30, "Yoga", "Studio, 2nd floor"),
                  ev(15, 0, "Study session"), ev(18, 0, "Dentist")]
    let sp = MusicPlayer()
    sp.preview(connected: false)
    let lift = { (v: AnyView) in v.shadow(color: .black.opacity(0.10), radius: 14, y: 5) }
    let menu = RootView(m: w.ui).background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
    let view = HStack(alignment: .top, spacing: 26) {
        lift(AnyView(menu))
        lift(AnyView(AgendaView(agenda: Agenda.build(events, now: d.addingTimeInterval(9.75 * 3600)))))
        VStack(spacing: 22) {
            lift(AnyView(MusicCardView(player: sp, model: MusicCardModel())))
            lift(AnyView(WaterView(had: "3", goal: "8", progress: 3 / 8)))
        }
    }
    .padding(34)
    .background(Color(red: 0xfd / 255, green: 0xf3 / 255, blue: 0xe3 / 255))
    .environment(\.colorScheme, .light)
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return }
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// Every snack, toy and button icon, in color and in the menu's gray: `PocketPet --icons out.png`
func renderIcons(_ path: String) {
    var items: [ItemKind] = []
    for s in Species.allCases { for f in s.foods where !items.contains(f.0) { items.append(f.0) } }
    for h in Season.allCases { for meat in [true, false] { if let f = h.food(meat: meat) { items.append(f.0) } } }
    items += [.yarn, .ball, .butterfly]
    var cans = items.map { itemCanvas($0, bites: 0, frame: 0) }
    var pals = items.map { $0 == .butterfly ? makePalette(butterflyPalettes[1]) : basePalette }
    for ic in [Icon.moon, .sun, .pin, .roam, .anchor, .still] { cans.append(iconCanvas(ic)); pals.append(basePalette) }
    let k = 10, cell = 16 * k
    let W = cell * cans.count, H = cell * 2
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(gray: 0.82, alpha: 1)); ctx.fill(CGRect(x: 0, y: cell, width: W, height: cell))
    ctx.setFillColor(CGColor(gray: 0.22, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: cell))
    ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)
    for (i, c) in cans.enumerated() {
        c.draw(ctx, CGFloat(i * cell + k), CGFloat(k), CGFloat(k), pals[i])
        c.draw(ctx, CGFloat(i * cell + k), CGFloat(cell + k), CGFloat(k), grayPalette(pals[i]))
    }
    if let img = ctx.makeImage() { try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
}

/// The paw on the app icon: pink pads with a shine and soft shading. At 16 pixels there's no room for the outline.
func pawPrint(tiny: Bool = false) -> Canvas {
    if tiny {
        let rows = ["..XX...XX..", "..XX...XX..", "XX.......XX", "XX..XXX..XX", "...XXXXX...", "..XXXXXXX..", "..XXXXXXX..", "...XXXXX..."]
        var c = Canvas(11, rows.count)
        for (y, row) in rows.enumerated() { for (x, ch) in row.enumerated() where ch == "X" { c.set(x, y, .inner) } }
        return c
    }
    var c = Canvas(23, 21)
    func blob(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) {
        for y in 0..<21 { for x in 0..<21 {
            let dx = (Double(x) + 0.5 - cx) / rx, dy = (Double(y) + 0.5 - cy) / ry
            guard dx * dx + dy * dy <= 1 else { continue }
            let shaded = (dx + 0.22) * (dx + 0.22) + (dy + 0.3) * (dy + 0.3) > 1     // the lower right edge
            c.set(x + 1, y, shaded ? .inner : dx < -0.2 && dy < -0.2 ? .blush : .nose)
        } }
    }
    blob(10.5, 14.8, 5.2, 4.2)                         // the big pad
    for (x, y) in [(3.0, 9.6), (7.2, 5.2), (13.8, 5.2), (18.0, 9.6)] { blob(x, y, 2.0, 2.5) }   // toes, a gap between each
    c.outline()
    return c.trimmed(0)
}

/// The app icon: a pixel paw print (for every kind of pet) on a soft rounded square. `PocketPet --appicon dir.iconset`
func renderAppIcon(_ dir: String) {
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let pal = makePalette([.nose: 0xff8fa8, .blush: 0xffcbd6, .inner: 0xec6a8b, .outline: 0x8a2f54])
    for (px, name) in [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"), (128, "128x128"), (256, "128x128@2x"),
                       (256, "256x256"), (512, "256x256@2x"), (512, "512x512"), (1024, "512x512@2x")] {
        let S = CGFloat(px)
        guard let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { continue }
        // Apple's icon grid: the tile is ~80% of the canvas, centered
        let inset = S * 0.1, tile = CGRect(x: inset, y: inset, width: S - 2 * inset, height: S - 2 * inset)
        let path = CGPath(roundedRect: tile, cornerWidth: tile.width * 0.225, cornerHeight: tile.width * 0.225, transform: nil)
        ctx.addPath(path); ctx.setFillColor(cgColor(0xffe6cf)); ctx.fillPath()
        ctx.addPath(path); ctx.setStrokeColor(cgColor(0xf2cfae)); ctx.setLineWidth(max(1, S / 128)); ctx.strokePath()
        // whole pixels only, so it stays crisp
        let face = pawPrint(tiny: px == 16)
        let cell = max(1, (tile.width * 0.8 / CGFloat(max(face.w, face.h))).rounded())
        let fw = CGFloat(face.w) * cell, fh = CGFloat(face.h) * cell
        ctx.translateBy(x: 0, y: S); ctx.scaleBy(x: 1, y: -1)
        ctx.setShouldAntialias(false)
        face.draw(ctx, ((S - fw) / 2).rounded(), ((S - fh) / 2 + cell * 0.5).rounded(), cell, pal)
        if let img = ctx.makeImage() {
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: dir).appendingPathComponent("icon_\(name).png"))
        }
    }
}

/// Every pet in a row, in color, for the README: `PocketPet --hero out.png`
func renderHero(_ path: String) {
    let looks: [(Species, Outfit)] = [(.goose, Outfit(hat: .party)), (.parrot, Outfit(hat: .crown)), (.ginger, Outfit(neck: .bell)),
                                      (.siamese, Outfit(hat: .bow)), (.tuxedo, Outfit(hat: .topHat, neck: .bowtie)), (.calico, Outfit(hat: .flower)),
                                      (.dalmatian, Outfit(glasses: .shades, neck: .bandana)), (.fox, Outfit()), (.turtle, Outfit(hat: .cowboy)),
                                      (.bat, Outfit(hat: .witch))]
    renderRow(path, looks.map { sp, o in (sp, { p in
        p.outfit = o
        if !sp.isBird && sp != .turtle { p.stance = .sit; p.tailUp = sp == .fox }       // the fox shows off its tail
        if sp == .dalmatian { p.mouth = .tongue }
    }) })
}

/// What they get up to, for the README: reading, typing to music, popcorn, headphones, thinking hard, a nap...
/// `PocketPet --moments out.png`
func renderMoments(_ path: String) {
    renderRow(path, [
        (.ginger, { $0.stance = .lie; $0.prop = .book; $0.headDY = 1; $0.tailUp = false }),
        (.turtle, { $0.stance = .upright; $0.prop = .laptop; $0.phones = true; $0.arm = .tap }),
        (.dalmatian, { $0.stance = .sit; $0.prop = .popcorn; $0.tailUp = false }),
        (.calico, { $0.stance = .sit; $0.phones = true; $0.eyes = .happy; $0.tailUp = false }),
        (.siamese, { $0.stance = .sit; $0.prop = .book; $0.thinking = true; $0.spin = 3; $0.arm = .tap; $0.tailUp = false }),
        (.parrot, { $0.stance = .sit; $0.prop = .laptop; $0.arm = .tap }),
        (.fox, { $0.stance = .curl; $0.nightcap = true; $0.eyes = .closed; $0.tailUp = false }),
        (.bat, { $0.stance = .fly; $0.phase = 1.2 }),
    ])
}

/// Pets side by side on the cream, all standing on one line, in big crisp pixels.
func renderRow(_ path: String, _ pets: [(Species, (inout Pose) -> Void)]) {
    let pics = pets.map { sp, edit -> (Canvas, [CGColor]) in
        var p = Pose(); edit(&p)
        var c = Canvas(canvasW, canvasH)
        drawPet(&c, sp, p, cx: canvasW / 2)
        c.outline()
        c.finishLines()
        return (c.trimmed(0), makePalette(sp.colors))
    }
    let k = 6, gap = 6, pad = 10
    let H = (pics.map { $0.0.h }.max() ?? 0) + 2 * pad
    let W = pics.reduce(0) { $0 + $1.0.w } + gap * (pics.count - 1) + 2 * pad
    guard let ctx = CGContext(data: nil, width: W * k, height: H * k, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    ctx.setFillColor(cgColor(0xfdf3e3)); ctx.fill(CGRect(x: 0, y: 0, width: W * k, height: H * k))
    ctx.translateBy(x: 0, y: CGFloat(H * k)); ctx.scaleBy(x: 1, y: -1)
    var x = pad
    for (c, pal) in pics {
        c.draw(ctx, CGFloat(x * k), CGFloat((H - pad - c.h) * k), CGFloat(k), pal)      // all standing on one line
        x += c.w + gap
    }
    if let img = ctx.makeImage() { try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
}

/// One pet wearing every hat, a few poses each: `PocketPet --hatrack out.png bat`
func renderHatRack(_ path: String, _ sp: Species) {
    var cells: [Canvas] = []
    for h in Hat.allCases where h != .none {
        for stance in (sp.isBird ? [Stance.stand, .fly] : [.sit, .walk]) {
            var p = Pose(); p.outfit.hat = h; p.stance = stance; p.tailUp = false
            var c = Canvas(canvasW, canvasH)
            drawPet(&c, sp, p, cx: canvasW / 2)
            c.outline()
            c.finishLines()
            cells.append(c)
        }
    }
    let k = 4, cols = 6, cw = canvasW * k, ch = canvasH * k
    let rows = (cells.count + cols - 1) / cols
    guard let ctx = CGContext(data: nil, width: cols * cw, height: rows * ch, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    ctx.setFillColor(cgColor(0xf5efe6)); ctx.fill(CGRect(x: 0, y: 0, width: cols * cw, height: rows * ch))
    ctx.translateBy(x: 0, y: CGFloat(rows * ch)); ctx.scaleBy(x: 1, y: -1)
    for (i, c) in cells.enumerated() { c.draw(ctx, CGFloat(i % cols * cw), CGFloat(i / cols * ch), CGFloat(k), makePalette(sp.colors)) }
    if let img = ctx.makeImage() { try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
}
