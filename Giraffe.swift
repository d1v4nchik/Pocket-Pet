// Noodle the giraffe: how it's drawn, and its stretchy neck.
//
// The art is sonik's reference picture, cell for cell. Everything between its head and its shoulders is neck, and the
// neck can be any length: picked up, its feet stay on the floor while the neck stretches after your hand; let go, its
// body slides down on the end of its neck until its feet touch the floor, then the neck pulls its head back down.

import Cocoa

// MARK: - Art

/// Head, facing right: horns, the ear behind, the eye (K), cheeks (P) and the white muzzle. Its left column is 11, its
/// top row is 1 of the 21 x 27 picture (`Giraffe` cells are all in the picture's own columns and rows).
private let giraffeHead = [
    "..M.M....",
    "..Y.Y....",
    "..YSSY...",
    ".YYYYYY..",
    "YSYYKYYY.",
    "..YPKYYSW",
    "..SPPSSWW",
    "..SSS....",
]
/// Shoulders and body, from column 7, row 15.
private let giraffeBody = [
    ".....SYYM",
    "....SYYYY",
    ".MMMYMMYY",
    "MMMYYMMYY",
    "SYYYMYYYY",
    "SSYYYYYYS",
    "SSSSSSSSS",
]
/// The neck's coat from the head down (back, middle, front), over and over for as long as it is.
private let giraffeNeck = ["SYY", "MMY", "MMY", "MYY", "SYY", "SYM", "SYM", "SYY"].map(Array.init)
private let giraffeMap: [Character: Col] = ["Y": .body, "S": .bodyShade, "M": .mark, "W": .belly, "P": .blush, "K": .eye]

/// Rows of neck between its head and its shoulders when it isn't stretched.
private let neckRows = 6

func drawGiraffe(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let ox = cx - 11                                   // the picture's column 0
    let st = p.stance
    let down = [.sit, .lie, .curl].contains(st)        // giraffes don't sit: they fold their legs and keep their neck up
    var drop = 0                                       // how far its body is lowered (rows)
    var up = 0                                         // ... or up off the ground
    var dx = p.headDX, dy = p.headDY - p.stretch       // where its head is, from its usual place over its shoulders
    let wig = st == .crouch ? p.wiggle : 0

    switch st {
    case .sit: drop = 3
    case .lie: drop = 3; dy += 1
    case .curl: drop = 3
    case .crouch: drop = 1; dy += 2
    case .squash: drop = 2; dy += 1
    case .stretch: dy -= 9                             // a good stretch goes all the way up its neck
    case .upright: dy -= 4
    case .leap, .fly: up = 3
    case .walk:
        // walking, a giraffe swings both legs of one side together, and its neck nods along with each step
        if p.running { up = sin(p.phase) > 0 ? 1 : 0; dx += sin(p.phase) > 0 ? 2 : 1 } else { dx += sin(p.phase) > 0 ? 1 : 0 }
    default: break
    }
    if st == .eat { drop = 1; dx += 8; dy += 15 }                       // down to the ground, front legs apart
    if p.prop == .popcorn && p.arm == .scoop { dx += 4; dy += 8 }       // into the tub
    if p.prop == .glass && p.arm == .toMouth { dx += 3; dy += 7 }       // down for a sip
    if p.prop == .book { if p.onBook { dx += 6; dy += 6 } else { dx += 3; dy += 1 } }

    let by = g - 25 + drop - up + (down ? 0 : p.bob)                    // the picture's row 0, for its body
    let bx = ox + wig
    if down { dy += p.bob }

    drawTail(&c, p, bx, by)
    if down { drawFoldedLegs(&c, bx, g) } else { drawLegs(&c, p, bx, by, g: g, up: up) }
    c.sprite(bx + 7, by + 15, giraffeBody, giraffeMap)

    let hx: Int, hy: Int                                                // the picture's column 0 and row 0, for its head
    var collar: (Int, Int)
    if st == .curl {
        // asleep: its neck curves right back over its body and its head rests on its rump (drawn here the other way
        // round, tail to the right, so the head faces right like every other pose; drawPet turns it back)
        hx = ox + 4; hy = by + 9 + p.bob
        c.sprite(bx + 7, by + 15, giraffeBody.map { String($0.reversed()) }, giraffeMap)
        bentNeck(&c, from: (Double(bx) + 8, Double(by) + 15.5), to: (Double(hx) + 13, Double(hy) + 6), over: (Double(bx) + 7, Double(by) + 3))
        collar = (-9, -9)
    } else {
        hx = bx + dx; hy = by + dy
        if dy >= 5 {
            // bent down: over from its shoulders and into the back of its head
            bentNeck(&c, from: (Double(bx) + 14, Double(by) + 15), to: (Double(hx) + 13, Double(hy) + 6),
                     over: (Double(bx) + 15 + Double(dx) * 0.35, Double(min(by + 12, hy + 3)) - 1))
            collar = (bx + 14, by + 14)
        } else {
            straightNeck(&c, x0: hx, x1: bx, top: hy + 9, bottom: by + 14)
            collar = (hx + 14, hy + 10)
        }
    }
    drawHead(&c, p, hx, hy)
    drawGiraffeProps(&c, p, ox, g, hx, hy)
    if p.phones { giraffePhones(&c, p, hx, hy) }
    if p.outfit.glasses == .round && st != .curl { giraffeSpecs(&c, p, hx, hy) }
    return Anchors(headX: hx + 14, headTop: hy + 4, headW: 8, eyes: [(hx + 15, hy + 5)], profile: true, neck: collar, hatDX: 1)
}

/// The neck, straight or leaning: `x0` where the head is, `x1` where the body is, eased so both ends leave upright.
private func straightNeck(_ c: inout Canvas, x0: Int, x1: Int, top: Int, bottom: Int) {
    guard bottom >= top else { return }
    let n = bottom - top + 1
    // stretched, the patches stretch too (up to about twice as long), then there are simply more of them
    let long = min(2.2, max(1, Double(n) / Double(neckRows)))
    var last = x0
    for i in 0..<n {
        let k = Double(i + 1) / Double(n + 1), e = k * k * (3 - 2 * k)
        let x = x0 + Int((Double(x1 - x0) * e).rounded())
        let y = top + i
        guard y >= 0 else { last = x; continue }
        let row = giraffeNeck[Int(Double(i) / long) % giraffeNeck.count]
        if abs(x - last) > 1 { c.hline(min(x, last) + 13, max(x, last) + 15, y, .body) }      // no gaps where it leans hard
        for j in 0..<3 { c.set(x + 13 + j, y, giraffeMap[row[j]] ?? .body) }
        last = x
    }
}

/// The neck, bent: a smooth curve three cells thick from its shoulders to the back of its head, pulled towards `over`.
private func bentNeck(_ c: inout Canvas, from a: (Double, Double), to b: (Double, Double), over m: (Double, Double)) {
    var pts: [(x: Double, y: Double, tx: Double, ty: Double, len: Double)] = []
    var len = 0.0
    for i in 0...48 {
        let k = Double(i) / 48, u = 1 - k
        let x = u * u * a.0 + 2 * u * k * m.0 + k * k * b.0, y = u * u * a.1 + 2 * u * k * m.1 + k * k * b.1
        if let q = pts.last { len += hypot(x - q.x, y - q.y) }
        pts.append((x, y, 2 * u * (m.0 - a.0) + 2 * k * (b.0 - m.0), 2 * u * (m.1 - a.1) + 2 * k * (b.1 - m.1), len))
    }
    let xs = pts.map(\.x), ys = pts.map(\.y)
    for y in Int(ys.min()!) - 2...Int(ys.max()!) + 2 {
        for x in Int(xs.min()!) - 2...Int(xs.max()!) + 2 {
            var best = 99.0, at = pts[0]
            for q in pts { let d = hypot(Double(x) - q.x, Double(y) - q.y); if d < best { best = d; at = q } }
            guard best <= 1.55 else { continue }
            // which side of the curve: its mane side, the middle, or its throat
            let side = ((Double(x) - at.x) * at.ty - (Double(y) - at.y) * at.tx) / max(0.01, hypot(at.tx, at.ty))
            let j = side < -0.6 ? 2 : side > 0.6 ? 0 : 1
            c.set(x, y, giraffeMap[giraffeNeck[Int((len - at.len) / 1.1) % giraffeNeck.count][j]] ?? .body)
        }
    }
}

private func drawHead(_ c: inout Canvas, _ p: Pose, _ hx: Int, _ hy: Int) {
    var art = giraffeHead.map(Array.init)
    // a hat sits where its horns are; a bow or a flower goes beside them
    if p.nightcap || ![.none, .bow, .flower].contains(p.outfit.hat) { art[0] = Array("........."); art[1] = art[0]; art[2] = art[0] }
    if p.earsFlat { art[4][0] = "."; art[5][0] = "Y"; art[5][1] = "S"; art[4][1] = "Y" }
    if p.eyes != .open { art[4][4] = "Y"; art[5][4] = "Y" }
    c.sprite(hx + 11, hy + 1, art.map { String($0) }, giraffeMap)
    let x = hx + 15, y = hy + 5
    switch p.eyes {
    case .open: break
    case .closed: c.hline(x - 1, x + 1, y + 1, .eye)
    case .happy: c.set(x - 1, y + 1, .eye); c.set(x, y, .eye); c.set(x + 1, y + 1, .eye)
    case .half: c.set(x, y, .bodyShade); c.set(x + 1, y, .bodyShade); c.set(x, y + 1, .eye); c.set(x + 1, y + 1, .eye)
    case .wide: c.rect(x, y - 1, 2, 3, .eye); c.set(x + 1, y - 1, .eyeHi)
    case .angry: c.set(x - 1, y - 1, .eye); c.set(x, y, .eye); c.set(x + 1, y, .eye); c.set(x, y + 1, .eye)
    case .sad: c.set(x + 1, y - 1, .eye); c.set(x, y, .eye); c.set(x, y + 1, .eye)
    case .up: c.set(x, y - 1, .eye); c.set(x, y, .eye)
    case .dizzy: c.set(x - 1, y - 1, .eye); c.set(x + 1, y - 1, .eye); c.set(x, y, .eye); c.set(x - 1, y + 1, .eye); c.set(x + 1, y + 1, .eye)
    }
    if p.blush { c.set(hx + 13, hy + 7, .blush); c.set(hx + 16, hy + 7, .blush) }
    // chewing the cud: its chin slides from side to side
    if let k = p.chew, k != 0 { c.set(hx + (k > 0 ? 19 : 17), hy + 8, .belly); c.set(hx + 18, hy + 8, .belly) }
    switch p.mouth {
    case .closed: break
    case .open: c.hline(hx + 17, hx + 18, hy + 8, .mouth); c.hline(hx + 16, hx + 18, hy + 9, .belly)
    case .tongue:                                      // a giraffe's tongue is long and purple
        if p.arm == .lick { c.set(hx + 20, hy + 7, .tongue); c.set(hx + 20, hy + 6, .tongue); c.set(hx + 20, hy + 5, .tongue); c.set(hx + 19, hy + 5, .tongue) }
        else { c.rect(hx + 19, hy + 8, 1, 2, .tongue) }
    }
}

private func drawTail(_ c: inout Canvas, _ p: Pose, _ bx: Int, _ by: Int) {
    if p.stance == .curl { return }
    // hanging out behind with its tuft on the end, swishing up and down
    let s = sin(p.tail), lift = s > 0.4 ? 0 : s < -0.4 ? 3 : 1
    if [.sit, .lie].contains(p.stance) {               // lying down, it trails on the ground
        c.hline(bx + 3, bx + 5, by + 21, .whisker); c.rect(bx + 1, by + 21 - (lift == 0 ? 1 : 0), 2, 1, .mark)
        return
    }
    c.set(bx + 5, by + 19, .whisker); c.set(bx + 4, by + 20, .whisker); c.set(bx + 3, by + 20 + (lift == 3 ? 1 : 0), .whisker)
    c.set(bx + 2, by + (lift == 0 ? 19 : lift == 1 ? 20 : 22), .whisker)
    let ty = by + (lift == 0 ? 17 : lift == 1 ? 18 : 23)
    c.set(bx + 1, ty, .mark); c.set(bx + 1, ty + 1, .mark)
}

/// Four thin legs with orange hooves: the hind pair at columns 7 and 9, the front pair at 11 and 15.
private func drawLegs(_ c: inout Canvas, _ p: Pose, _ bx: Int, _ by: Int, g: Int, up: Int) {
    // where each hoof goes (columns along, rows up off the ground)
    var feet: [(Int, Int)] = [(0, 0), (0, 0), (0, 0), (0, 0)]           // hind near, hind far, front far, front near
    switch p.stance {
    case .walk where p.running:                        // galloping: the front pair and the hind pair in turn
        let out = sin(p.phase) > 0
        feet = out ? [(-2, 0), (-2, 1), (2, 1), (2, 0)] : [(1, 0), (1, 1), (0, 1), (-2, 0)]
    case .walk:                                        // walking: both legs of one side, then both of the other
        let k = sin(p.phase), a = k > 0
        let fwd = abs(k) > 0.5 ? 1 : 0
        feet = a ? [(fwd, 1), (0, 0), (0, 0), (fwd, 1)] : [(0, 0), (fwd, 1), (fwd, 1), (0, 0)]
    case .leap, .fly: feet = [(-2, 0), (-2, 1), (2, 1), (2, 0)]
    case .held, .umbrella:                             // dangling, kicking a little
        let k = sin(p.phase) > 0 ? 1 : 0
        feet = [(-k, k), (0, 1 - k), (0, k), (k, 1 - k)]
    case .eat: feet = [(-1, 0), (0, 0), (-1, 0), (3, 0)]                // front legs apart to get its head down
    case .squash, .crouch: feet = [(-1, 0), (0, 0), (0, 0), (1, 0)]
    default: break
    }
    if p.foot == 1 { feet[3] = (1, 1) }
    c.set(bx + 8, by + 22, .bodyShade); c.set(bx + 12, by + 22, .bodyShade)
    for (i, col) in [7, 9, 11, 15].enumerated() {
        let (fx, lift) = feet[i]
        let top = by + 22, foot = g - up - lift
        guard foot > top else { c.set(bx + col, foot, .mark); continue }
        let n = foot - top
        for y in top...foot {
            let x = bx + col + Int((Double(fx * (y - top)) / Double(n)).rounded())
            c.set(x, y, y == foot ? .mark : y == top || i < 2 ? .bodyShade : .body)
        }
    }
}

/// Lying down: legs folded under it, knees forward, hooves tucked.
private func drawFoldedLegs(_ c: inout Canvas, _ bx: Int, _ g: Int) {
    c.hline(bx + 7, bx + 17, g, .bodyShade)
    c.hline(bx + 15, bx + 17, g - 1, .body); c.set(bx + 17, g, .body)
    c.set(bx + 12, g, .mark); c.set(bx + 13, g, .mark); c.set(bx + 10, g, .mark)
}

private func drawGiraffeProps(_ c: inout Canvas, _ p: Pose, _ ox: Int, _ g: Int, _ hx: Int, _ hy: Int) {
    switch p.prop {
    case .none, .cocoa: break
    case .laptop:
        drawLaptop(&c, lx: ox + 20, g: g)
        // a front leg stretched out along the ground, its hoof tapping the keys
        let y = g - 2 - (p.arm == .tap && Int(p.phase * 10) % 2 == 0 ? 1 : 0)
        c.thick(ox + 16, g - 2, ox + 21, y, 1, .body); c.set(ox + 22, y, .mark)
    case .popcorn:
        drawPopcorn(&c, bx: ox + 20, g: g)
        if p.arm == .toMouth && p.mouth == .open { c.set(hx + 19, hy + 8, .popCream) }
    case .calendar:
        drawCalendar(&c, x: ox + 20, y: g - 7)
        c.hline(ox + 16, ox + 18, g - 2, .body); c.set(ox + 19, g - 2, .mark)       // a hoof holding it up
    case .glass: drawGlass(&c, x: ox + 20, y: g - 5)
    case .book: drawBook(&c, x: ox + 17, y: g - 5, turn: p.turn)
    }
}

/// Round glasses, sized to its narrow face: clear glass round its eye, the arm back to its ear.
private func giraffeSpecs(_ c: inout Canvas, _ p: Pose, _ hx: Int, _ hy: Int) {
    c.hline(hx + 14, hx + 16, hy + 4, .frame); c.hline(hx + 14, hx + 16, hy + 7, .frame)
    c.rect(hx + 13, hy + 5, 1, 2, .frame); c.rect(hx + 17, hy + 5, 1, 2, .frame); c.set(hx + 12, hy + 5, .frame)
    for y in (hy + 5)...(hy + 6) { for x in (hx + 14)...(hx + 16) where c.get(x, y) != Col.eye.rawValue { c.set(x, y, .glass) } }
}

/// Its headphones: a cup over its ear, the band up over its head between its horns.
private func giraffePhones(_ c: inout Canvas, _ p: Pose, _ hx: Int, _ hy: Int) {
    if p.outfit.hat == .none || p.nightcap { c.rect(hx + 13, hy + 3, 2, 1, .phones); c.set(hx + 12, hy + 4, .phones) }
    c.rect(hx + 11, hy + 5, 2, 3, .phonesPad)
}

// MARK: - The stretchy neck

/// Picked up by the head, its feet stay on the floor and the neck stretches up after your hand; pulled further than it
/// can reach, its feet pop off the floor and it dangles, bouncing on the end of its neck. Let go, its head stays up
/// there while its body slides down to the floor, neck growing all the way; feet down, the neck pulls its head back.
extension Pet {
    /// From its feet up to where it's held (the top of its head), in cells, when its neck is its usual length.
    private var grip: CGFloat { 22 }
    /// How far in front of its middle its head is, in points.
    private var headAhead: CGFloat { CGFloat(3 * facing) * s }
    /// The longest it stretches with its feet still on the floor, and how long it hangs once they're off it (cells).
    private var neckReach: CGFloat { 40 }
    private var neckDangle: CGFloat { 12 }

    /// Just picked up: from wherever you took hold of it, its head slides to your hand.
    func neckGrabbed(at m: CGPoint, standing: Bool) {
        let h = hang ?? CGPoint(x: x + headAhead, y: y + (grip + CGFloat(neck)) * s)
        grab = CGPoint(x: m.x - h.x, y: m.y - h.y)
        feetDown = standing
        hang = h; hangV = .zero; vx = 0; vy = 0
        makeTall(48)
    }

    /// In your hand.
    func neckHeld(_ dt: Double) {
        let ease = CGFloat(pow(0.002, dt)), m = NSEvent.mouseLocation
        grab.x *= ease; grab.y *= ease
        let h = CGPoint(x: m.x - grab.x, y: m.y - grab.y)
        hang = h
        neckFollow(h, dt)
    }

    /// Its body following its head, held at `h`.
    func neckFollow(_ h: CGPoint, _ dt: Double) {
        let fl = wallMode ? -CGFloat.infinity : world.floorY(h.x, h.y)
        let under = h.x - headAhead                                 // where its body hangs, right under your hand
        if feetDown {
            let need = (h.y - fl) / s - grip
            if need > neckReach {
                feetDown = false; vx = 0; vy = 0                    // off the floor, boing
                world.synth.play("boing")
            } else {
                y = min(fl, h.y - (grip - 5) * s)                   // pushed right down, its neck squashes a little
                // its feet trot along under your hand, a little behind it
                let d = under - x, slack = 2 * s
                if abs(d) > slack {
                    x += (d - (d > 0 ? slack : -slack)) * CGFloat(min(1, dt * 9))
                    if abs(d) > 4 * s { moving = true; walkT += dt }
                }
            }
        }
        if !feetDown {
            let n = max(1, Int((dt / 0.01).rounded(.up))), k = CGFloat(dt) / CGFloat(n)
            for _ in 0..<n {
                vy += ((h.y - (grip + neckDangle) * s - y) * 110 - vy * 8) * k; y += vy * k
                vx += ((under - x) * 90 - vx * 9) * k; x += vx * k
            }
            y = clamp(y, h.y - (grip + 56) * s, h.y - (grip - 5) * s)
            if y <= fl { y = fl; vx = 0; vy = 0; feetDown = true }
        }
        x = clamp(x, under - 12 * s, under + 12 * s)
        neck = Double((h.y - y) / s - grip); neckLean = Double((under - x) / s)
    }

    /// Let go: `v` is how fast your hand was going.
    func neckLetGo(_ v: CGVector) {
        hangV = CGVector(dx: v.dx * 0.5, dy: v.dy * 0.5)
        vx = 0; vy = 0
        feetAt = t
    }

    /// Coming down. Its head hangs where it was let go (or where it dropped in) and its body goes down without it.
    func neckGlide(_ dt: Double) {
        let fdt = CGFloat(dt), k = s / 4
        let fl = world.floorY(x, y)
        var h = hang ?? CGPoint(x: x + headAhead, y: y + (grip + CGFloat(neck)) * s)
        if hang == nil { hangV = .zero; feetDown = false; vx = 0; vy = 0 }
        let r = world.xRange(margin)
        if !feetDown {
            // thrown, its head sails on a little first
            h.x += hangV.dx * fdt; h.y += hangV.dy * fdt
            let slow = CGFloat(pow(0.02, dt))
            hangV.dx *= slow; hangV.dy *= slow
            h.x = clamp(h.x, r.lowerBound, r.upperBound)
            h.y = clamp(h.y, fl + (grip - 5) * s, max(fl + grip * s, world.area(near: CGPoint(x: x, y: y)).maxY - 4 * s))
            vy = max(vy - 1700 * k * fdt, -1500 * k)
            y = min(y + vy * fdt, h.y - (grip - 5) * s)
            x += (h.x - headAhead - x) * min(1, fdt * 9)
            if y <= fl {
                y = fl; vy = 0; feetDown = true; feetAt = t; hangV = .zero
                world.synth.play("pop")
                if (h.y - fl) / s - grip > 8 { for i in [-6.0, 6.0] { spawn(.puff, Double(cx) + i, Double(g) - 1, vx: i / 2, vy: -1, life: 0.5) } }
            }
        } else {
            y = fl
            let goal = fl + grip * s
            if t - feetAt > 0.12 {                                  // a beat on its feet, then the neck pulls its head down
                let far = h.y - goal, n = max(1, Int((dt / 0.01).rounded(.up))), q = fdt / CGFloat(n)
                for _ in 0..<n {
                    hangV.dy = clamp(hangV.dy + ((goal - h.y) * 90 - hangV.dy * 11) * q, -1500 * k, 1500 * k)
                    h.y = max(goal - 5 * s, h.y + hangV.dy * q)
                }
                if far > 6 * s && h.y - goal <= 6 * s { world.synth.play("boing") }
                h.x += (x + headAhead - h.x) * min(1, fdt * 8)
            }
            if t - feetAt > 0.12 && abs(h.y - goal) < 0.7 * s && abs(hangV.dy) < 25 * s {
                // all of it down: on with its day, or with what it was asked to do on the way
                neck = Double((h.y - goal) / s); neckV = Double(hangV.dy / s); neckLean = 0
                quickDrop = false
                let dizzy = shake >= 6
                shake = 0
                if dizzy { setMode(.dizzy); stars(5) }
                else if let m = afterLand { afterLand = nil; setMode(m) }
                else { setMode(.idle); act = .stand; actT = 0; actDur = rnd(1.5, 3) }
                return
            }
        }
        hang = h
        neck = Double((h.y - y) / s - grip); neckLean = Double((h.x - headAhead - x) / s)
        neckLean = clamp(neckLean, -12, 12)
        makeTall(Int(((h.y - fl) / s - grip).rounded(.up)) - 8)
    }

    /// Any other time: whatever stretch is left springs back, with a wobble, and its window goes back to its usual size.
    func neckSettle(_ dt: Double) {
        guard mode != .held && mode != .glide else { return }
        hang = nil
        if edge != 0 { neck = 0; neckV = 0; neckLean = 0 }
        if abs(neck) < 0.5 && abs(neckV) < 4 {
            neck = 0; neckV = 0; neckLean = 0
            setTall(0)
            return
        }
        let n = max(1, Int((dt / 0.01).rounded(.up))), k = dt / Double(n)
        for _ in 0..<n { neckV += (-neck * 220 - neckV * 11) * k; neck = max(-4, neck + neckV * k) }
        neckLean *= pow(0.001, dt)
        makeTall(Int(neck) - 8)
    }

    /// Gives its window enough extra rows on top for the neck (in steps, so it's rarely resized).
    func makeTall(_ rows: Int) {
        let want = rows <= 0 ? 0 : (rows + 15) / 16 * 16
        if want > tall { setTall(want) }
    }

    func setTall(_ rows: Int) {
        guard rows != tall else { return }
        for i in particles.indices { particles[i].y += Double(rows - tall) }      // hearts and puffs stay where they are
        tall = rows
        sizeWindow()
    }
}
