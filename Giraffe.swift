// Noodle the giraffe: how it's drawn, and its stretchy neck.
//
// The art is sonik's reference picture, cell for cell. Everything between its head and its shoulders is neck, and the
// neck can be any length: it appears at the top of the screen and lets its body down on the end of its
// neck until its feet touch the floor, then the neck draws its head down. Dropped from your hand, it does the same.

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
/// The same head in the middle of a big yawn: its nose tipped up, its jaw right down, its tongue inside (R mouth, T tongue).
private let giraffeYawn = [
    "..M.M.....",
    "..Y.Y.....",
    "..YSSY....",
    ".YYYYYY.SW",
    "YSYYYYYSWW",
    "..YPYYYWWR",
    "..SPPSRRR.",
    "..SSSRRT..",
    "..SSSRTT..",
    "...SSWWW..",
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
private let giraffeMap: [Character: Col] = ["Y": .body, "S": .bodyShade, "M": .mark, "W": .belly, "P": .blush, "K": .eye, "R": .mouth, "T": .tongue]

/// Rows of neck between its head and its shoulders when it isn't stretched.
private let neckRows = 6

func drawGiraffe(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    if p.stance == .curl { return drawSleepingGiraffe(&c, p, cx: cx) }
    let g = c.h - 2
    let ox = cx - 11                                   // the picture's column 0
    let st = p.stance
    let down = [.sit, .lie].contains(st)              // giraffes don't sit: they fold their legs and keep their neck up
    var drop = 0                                       // how far its body is lowered (rows)
    var up = 0                                         // ... or up off the ground
    var dx = p.headDX, dy = p.headDY - p.stretch       // where its head is, from its usual place over its shoulders
    let wig = st == .crouch ? p.wiggle : 0

    switch st {
    case .sit: drop = 3
    case .lie: drop = 3; dy += 1
    case .crouch: drop = 1; dy += 2
    case .squash: drop = 2; dy += 1
    case .stretch: dy -= Int((9 * max(0, p.bow)).rounded()); drop = p.low                             // a good stretch goes all the way up its neck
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
    hx = bx + dx; hy = by + dy
    if dy >= 5 {
        // bent down: over from its shoulders and into the back of its head
        bentNeck(&c, from: (Double(bx) + 14, Double(by) + 15), to: (Double(hx) + 13, Double(hy) + 6),
                 over: (Double(bx) + 15 + Double(dx) * 0.35, Double(min(by + 12, hy + 3)) - 1))
    } else {
        straightNeck(&c, x0: hx, x1: bx, top: hy + 9, bottom: by + 14)
    }
    let collar = giraffeNeckwear(&c, p.outfit.neck, bx + 13, by + 12)
    drawHead(&c, p, hx, hy)
    drawGiraffeProps(&c, p, ox, g, hx, hy)
    if p.phones { giraffePhones(&c, p, hx, hy) }
    if p.outfit.glasses == .round { giraffeSpecs(&c, p, hx, hy) }
    return Anchors(headX: hx + 14, headTop: hy + 4, headW: 8, eyes: [(hx + 15, hy + 5)], profile: true, neck: collar, hatDX: 1)
}

/// Nodding off: legs folded, its neck still up, leaning forward out of its back as it nods off. (These two are drawn facing right.)
private let giraffeDozing = [
    "..........................M.M....",
    "..........................YOY....",
    "..........................YSSY...",
    ".........................YYYYYY..",
    "........................YSYKYYKY.",
    "........................OOYPKKYSW",
    ".......................SYOSPPSSWW",
    "......................MMYOSSS....",
    ".....................MMYYO.......",
    ".....................MYYY........",
    "....................SYYY.........",
    "...................SYYYM.........",
    "..................SYYYYM.........",
    ".................SYYYYYY.........",
    "................SYYYYYYYY........",
    "............YYYMMMMMYYYYY........",
    ".........YYYYYYYYMMMYYYYY........",
    "........YYYYYYYYYYMYYYYYY........",
    ".......YYYYYYMMMYYYYYYMMY........",
    "......YYYYYYYMMMYYYYYYMMY........",
    "......YYYMMYYYYYYYYYYYYYY........",
    ".....YYYMMMYYYYYYYYYYYYYY........",
    "MM.SOYYOOOOOYYYYYYYYYYYOOO.......",
    "MMSSOSOMYYYYOSSSSSSSSSOYYYYYM....",
    ".....SOMMSSSOSSSSSSSSSOSSSSMM....",
]
/// Fast asleep: curled up in a ball like a calf, its neck wrapped round and its chin on the ground by its hind legs.
/// (Its body faces left here so its head faces right like every other pose; drawPet turns it back.)
private let giraffeAsleep = [
    ".......YYYYYYYYYYY.......",
    ".....YYYYMMMYYYMMYYY.....",
    "....YYYYYMMMYYMMMYYYY....",
    "...MMMMYYMMYYYYYYYYYYY...",
    "..MMMYYYYYYYYYYYYOYMOYY..",
    ".MMMYYYYYYYYYYYYOMOOMOY..",
    ".MMYYYYYYYYYYYOOOYOOYOY..",
    "YYYYYYYYYYYYOOSYOYYYYYO..",
    "YYYYMOOOOOOOYOSSOYYYYYY..",
    "YYYYYMMYYYMMYOSOYYYYYYYY.",
    "YYMYYYYYYYYYYMOSSYYKYYKYW",
    ".MMMMYYYMMYYYMMOSPPYKKYWW",
    "..MMMYYYMMMYYOOOOSYPYYWW.",
]

/// Fast asleep under its blanket: lying down with its neck stretched out along the floor.
private func drawFlatGiraffe(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    c.spans(cx - 32, g - 9, [(20, 30), (18, 32), (17, 33), (16, 34), (16, 34), (15, 35), (15, 35), (15, 35), (15, 35), (16, 35)], .body)
    for k in 0...14 {                                                  // its neck
        let e = Double(k) / 14, s = e * e * (3 - 2 * e)
        let y = g - 7 + Int((3 * s).rounded()), x = cx + 1 + k
        for yy in y...min(g, y + (k > 6 ? 3 : 4)) { c.set(x, yy, .body) }
    }
    for (x, y, w, h) in [(-5, 8, 3, 3), (-11, 9, 3, 2), (-16, 5, 3, 3), (-9, 4, 3, 3), (-4, 3, 3, 2), (2, 4, 3, 2), (8, 3, 3, 2)] {
        c.paint(.body, .mark) { xx, yy in xx >= cx + x && xx < cx + x + w && yy >= g - y && yy < g - y + h }
    }
    c.hline(cx - 2, cx + 9, g, giraffeMap["S"] ?? .body); c.hline(cx + 10, cx + 11, g, .mark)            // a front leg folded under it
    var head = [
        "....M.M....",
        "....M.M....",
        "....YSSY...",
        "...YYYYYY..",
        "..YSYKYYKY.",
        "..SYYPKKYSW",
        ".SYYSPPSSWW",
        ".YYYSSSWW..",
    ].map(Array.init)
    if p.nightcap || ![.none, .bow, .flower].contains(p.outfit.hat) { for r in 0...1 { head[r] = Array(repeating: ".", count: 11) } }
    if p.eyes != .closed { head[4][5] = "K"; head[4][8] = "Y"; head[5][6] = "Y"; head[5][7] = "Y"; head[5][5] = "K"; head[5][5] = "K" }
    let x0 = cx + 14, y0 = g - 7
    for (r, row) in head.enumerated() { for (i, ch) in row.enumerated() where ch != "." && r < 4 {
        for (ax, ay) in [(-1, 0), (0, -1)] where c.get(x0 + i + ax, y0 + r + ay) != 0 { c.set(x0 + i + ax, y0 + r + ay, .outline) }
    } }
    c.sprite(x0, y0, head.map { String($0) }, giraffeMap)
    return Anchors(headX: x0 + 5, headTop: y0 + 2, headW: 8, eyes: [(x0 + 6, y0 + 4)], profile: true, neck: (-9, -9), hatDX: 1)
}

private func drawSleepingGiraffe(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    if p.bed != nil && !p.doze { return drawFlatGiraffe(&c, p, cx: cx) }
    var art = (p.doze ? giraffeDozing : giraffeAsleep).map(Array.init)
    let w = art[0].count, top = p.doze ? 0 : 5                          // the row its horns start on
    // a hat or its nightcap goes on instead of its horns
    if p.nightcap || ![.none, .bow, .flower].contains(p.outfit.hat) {
        for r in max(0, top - 1)...(top + 1) { for x in (w - 9)..<(w - 3) { art[r][x] = p.doze ? "." : "Y" } }
    }
    let eye = (w - 6, top + (p.doze ? 4 : 5))                                       // the back end of its shut eye
    if p.eyes != .closed {                                              // just waking up
        for (x, y) in [(0, 0), (3, 0), (1, 1), (2, 1)] { art[eye.1 + y][eye.0 + x] = "Y" }
        for y in -1...1 { for x in 1...2 { art[eye.1 + y][eye.0 + x] = "K" } }
    }
    // breathing: its back sinks a row and comes up again; dozing, its head nods a row lower as well
    if p.bob > 0 { art.remove(at: p.doze ? 17 : 2) }
    if p.doze && p.headDY > 0 { art.remove(at: 10) }
    let x0 = cx - w / 2, y0 = c.h - 1 - art.count
    var map = giraffeMap; map["O"] = .outline
    c.sprite(x0, y0, art.map { String($0) }, map)
    if p.doze { _ = giraffeNeckwear(&c, p.outfit.neck, x0 + 21, y0 + 9) }       // (curled up, its neck is tucked away)
    return Anchors(headX: x0 + w - (p.doze ? 6 : 7), headTop: c.h - 1 - (p.doze ? art.count - 2 : 6), headW: 8, eyes: [(x0 + eye.0 + 1, y0 + eye.1)], profile: true, neck: (-9, -9), hatDX: 1)
}

/// What it wears goes round the bottom of its neck, just above its shoulders: that end keeps the same place and width
/// however long, short or bent the neck is, and all the rest of the neck shows. `x`, `y`: the left of the three columns
/// of its neck, and the top row. Returns where anything not drawn here goes.
private func giraffeNeckwear(_ c: inout Canvas, _ n: Neckwear, _ x: Int, _ y: Int) -> (Int, Int) {
    switch n {
    case .scarf:                                       // wound round once, one striped end hanging down its chest
        c.hline(x, x + 2, y, .scarf); c.hline(x - 1, x + 3, y + 1, .scarf); c.hline(x - 1, x + 3, y + 2, .berryDark)
        pinOn(&c, x + 1, y + 3, ["RR", "SS", "RR", "RR", "SS"], ["R": .scarf, "S": .scarfStripe], strap: .berryDark)
    case .bowtie:
        pinOn(&c, x - 1, y, sideBow, bowMap)
    case .bell:
        c.hline(x, x + 2, y + 1, .collar)
        pinOn(&c, x + 1, y + 2, sideBell, bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        c.hline(x, x + 2, y + 1, k.strap)
        pinOn(&c, x + 3 - k.small[0].count / 2, y + 2, k.small, k.map, strap: k.strap)
    case .bandana:                                     // its point at the front of its chest
        c.hline(x, x + 2, y, .bandana)
        pinOn(&c, x, y + 1, ["BBWB", "BBBB", ".BWB", "..B."], ["B": .bandana, "W": .white], strap: .bandana)
    default: return (x + 1, y)
    }
    return (-9, -9)
}

/// Its hat. The usual ones fit; its flower goes by its ear with a line round it, so it shows on its coat, and the cowboy
/// and straw hats have a brim out past its narrow head. With its neck or its back behind it, a hat gets a line there too.
func giraffeHat(_ c: inout Canvas, _ hat: Hat, _ a: Anchors, phones: Bool, asleep: Bool) {
    if hat == .flower {
        pinOn(&c, a.headX - 6, a.headTop - (phones ? 5 : 2), [".W.W.", "WWWWW", ".WYW.", "WWWWW", ".W.W."], ["W": .petal, "Y": .popYellow])
        return
    }
    let bare = c.px
    switch hat {
    case .cowboy: c.sprite(a.headX - 5, a.headTop - 4, ["...CC.CC...", "...CCCCC...", "C..DDDDD..C", "CCCCCCCCCCC"], ["C": .cowboy, "D": .cowboyDark])
    case .straw: c.sprite(a.headX - 5, a.headTop - 4, ["....SsS....", "...SSSsS...", "...RRRRR...", "SsSSsSSsSSs"], ["S": .bread, "s": .crust, "R": .heart])
    default:
        // up and about, always the same place on its head: centred on what's under it, it slid along its neck when its head came down
        var q = Pose(), b = a; q.outfit.hat = hat
        if !asleep { b.hatFit = false; b.hatDX = 2 }
        drawExtras(&c, q, b)
    }
    let worn = c
    func on(_ x: Int, _ y: Int) -> Bool { x >= 0 && x < c.w && y >= 0 && y < c.h && worn.px[y * c.w + x] != bare[y * c.w + x] }
    for y in 0..<max(0, a.headTop) { for x in 0..<c.w where !on(x, y) && worn.get(x, y) != 0 {
        if on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 1) { c.set(x, y, .outline) }
    } }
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
    var art = (p.gape ?? 0 > 3 ? giraffeYawn : giraffeHead).map(Array.init)
    // a hat sits where its horns are; a bow or a flower goes beside them
    let eared = p.phones && p.outfit.hat == .none && p.outfit.gear?.phones.topper?.pair == true        // headphones with ears of their own
    if eared || p.nightcap || ![.none, .bow, .flower].contains(p.outfit.hat) { art[0] = Array(repeating: ".", count: art[0].count); art[1] = art[0]; art[2] = art[0] }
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
    // chewing the cud: lips shut, its chin going round
    if let k = p.chew, k != 0 { c.set(hx + 16, hy + 8, .bodyShade); c.hline(hx + 17, hx + (k > 0 ? 18 : 17), hy + 8, .belly) }
    switch p.mouth {
    case .closed: drawJaw(&c, hx, hy, p.gape ?? 0)     // still on its way shut
    case .open: drawJaw(&c, hx, hy, p.gape ?? 2)
    case .tongue:                                      // a giraffe's tongue is long and purple
        if p.arm == .lick { c.set(hx + 20, hy + 7, .tongue); c.set(hx + 20, hy + 6, .tongue); c.set(hx + 20, hy + 5, .tongue); c.set(hx + 19, hy + 5, .tongue) }
        else {                                         // slipping out between its lips, over the bottom one
            let out = p.gape ?? 1
            drawJaw(&c, hx, hy, min(1, out))
            if out > 0 { c.rect(hx + 18, hy + 8, 1, 2, .tongue) }
        }
    }
}

/// Its lower jaw, down from its cheek: lips just parted (1), open (2), or on the way to a yawn (3; `giraffeYawn` is 4). It turns on its hinge, so the
/// chin goes back as it goes down, and the big upper lip hangs out over it.
private func drawJaw(_ c: inout Canvas, _ hx: Int, _ hy: Int, _ gape: Int) {
    guard (1...3).contains(gape) else { return }
    let x = hx + 16, y = hy + 8
    c.set(x, y, .bodyShade)
    if gape == 1 { c.hline(x + 1, x + 2, y, .belly); return }
    c.hline(x + 1, x + 2, y, .mouth)
    c.set(x - 1, y + 1, .bodyShade)
    if gape == 2 { c.hline(x, x + 1, y + 1, .belly); return }
    c.set(x, y + 1, .mouth); c.set(x + 1, y + 1, .tongue)
    c.set(x - 1, y + 2, .bodyShade); c.hline(x, x + 1, y + 2, .belly)
}

private func drawTail(_ c: inout Canvas, _ p: Pose, _ bx: Int, _ by: Int) {
    // thin, with its tuft on the end, swishing slowly up and down behind it
    if [.sit, .lie].contains(p.stance) {               // lying down, it trails on the ground
        c.hline(bx + 3, bx + 5, by + 21, .whisker); c.rect(bx + 1, by + 21 - (sin(p.tail) > 0.4 ? 1 : 0), 2, 1, .mark)
        return
    }
    let pts = tailLine(p, Double(bx) + 5, Double(by) + 19, 5, from: 218, to: 188, sway: 46)
    for q in pts { c.set(Int(q.0.rounded()), Int(q.1.rounded()), .whisker) }
    let x = Int(pts.last!.0.rounded()), y = Int(pts.last!.1.rounded())
    c.set(x, y, .mark); c.set(x, y + (y > by + 20 ? 1 : -1), .mark)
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
    case .book: drawBook(&c, x: ox + 12, y: g - 5, turn: p.turn)              // right in front of it, over its folded legs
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
    if p.outfit.hat == .none || p.nightcap { c.hline(hx + 13, hx + 16, hy + 3, .phones); c.set(hx + 12, hy + 4, .phones) }
    if c.get(hx + 10, hy + 5) == 0 { c.set(hx + 11, hy + 5, .clear) }          // the tip of its ear, tucked in
    c.rect(hx + 12, hy + 5, 2, 3, .phonesPad)
}

// MARK: - The stretchy neck

/// It never drops in from the bottom or bounces: it appears with its head at the top (of the screen, or where you let go
/// of it) and lowers its body from there, neck stretching longer and longer until its feet are on the floor. Then the
/// neck draws its head back down. Every move eases in and out; nothing springs.
extension Pet {
    /// Its jaw never snaps open or shut: it swings down and eases back up, and a yawn (eyes shut) goes slower and wider.
    func moveJaw(_ p: inout Pose) {
        // eating, it takes a bite, then chews with its lips shut
        if mode == .eating && p.stance == .eat {
            let k = t - peckStart
            p.mouth = k < 0.22 ? .open : .closed
            if k >= 0.4 { p.chew = [1, 0, -1, 0][Int(k / 0.17) % 4] }
        }
        let yawn = p.mouth == .open && p.eyes == .closed && t >= blinkUntil
        let to = p.mouth == .closed ? 0.0 : p.mouth == .tongue ? 1 : yawn ? 4 : 2
        let dt = min(0.2, max(0, t - lastJawT)); lastJawT = t
        if stillness == 2 { jaw = to }
        else if jaw < to { jaw = min(to, jaw + dt * (yawn ? 5 : 9)) }
        else { jaw = max(to, jaw - dt * 7) }
        p.gape = Int(jaw.rounded())
        if jaw > 2.5 { p.stretch += jaw > 3.5 ? 2 : 1 }      // its head goes up and back
    }

    /// From its feet up to where it's held (the top of its head), in cells, when its neck is its usual length.
    private var grip: CGFloat { 22 }
    /// How far in front of its middle its head is, in points.
    private var headAhead: CGFloat { CGFloat(3 * facing) * s }

    /// At the very top of the screen, about to come down.
    func neckArrive() {
        y = area().maxY - (grip + 6) * s
        apexY = y
        edge = 0; hopY = 0; vx = 0; vy = 0
        hang = nil; neck = 0; neckLean = 0
        arriving = true; panel?.alphaValue = 0                       // not seen until it's up there
        setMode(.glide)
    }

    /// Just picked up: from wherever you took hold of it, its head slides to your hand.
    func neckGrabbed(at m: CGPoint) {
        let h = hang ?? CGPoint(x: x + headAhead, y: y + (grip + CGFloat(neck)) * s)
        grab = CGPoint(x: m.x - h.x, y: m.y - h.y)
        hang = h; hangV = .zero; vx = 0; vy = 0
    }

    /// In your hand: held by the head, all of it comes along, its neck easing back to its usual length.
    func neckHeld(_ dt: Double) {
        let ease = CGFloat(pow(0.002, dt)), m = NSEvent.mouseLocation
        grab.x *= ease; grab.y *= ease
        let fl = wallMode ? -CGFloat.infinity : world.floorY(m.x, m.y)
        let h = CGPoint(x: m.x - grab.x, y: max(m.y - grab.y, fl + (grip - 5) * s))
        neck *= pow(0.02, dt)
        y = max(fl, h.y - (grip + CGFloat(neck)) * s)
        x += (h.x - headAhead - x) * CGFloat(1 - pow(0.00001, dt))      // its body follows a touch behind
        x = clamp(x, h.x - headAhead - 8 * s, h.x - headAhead + 8 * s)
        neckPose(h)
        // caught halfway down: its window keeps standing on the floor until its neck is short again
        if tall > 0 && neck > 8 && !wallMode { neckWindow(h, fl) } else { aloft = 0; setTall(0) }
    }

    /// Let go: `v` is how fast your hand was going.
    func neckLetGo(_ v: CGVector) {
        hangV = CGVector(dx: v.dx * 0.4, dy: v.dy * 0.4)
        vx = 0; vy = 0
        feetDown = false
    }

    /// Coming down. Its head stays where it was let go (or at the top, where it appeared) and its body goes down
    /// without it; once its feet are down, its head follows.
    func neckGlide(_ dt: Double) {
        let fdt = CGFloat(dt)
        let fl = world.floorY(x, y), goal = fl + grip * s
        if hang == nil { hangV = .zero; feetDown = false; vx = 0; vy = 0 }
        var h = hang ?? CGPoint(x: x + headAhead, y: y + (grip + CGFloat(neck)) * s)
        if !feetDown {
            // thrown, its head sails on a little first
            let r = world.xRange(margin), top = world.area(near: CGPoint(x: x, y: y)).maxY - 6 * s
            h.x = clamp(h.x + hangV.dx * fdt, r.lowerBound, r.upperBound)
            h.y = clamp(h.y + hangV.dy * fdt, fl + (grip - 5) * s, max(goal, h.y, top))
            let slow = CGFloat(pow(0.02, dt))
            hangV.dx *= slow; hangV.dy *= slow
            vy = -neckSpeed(-vy, left: y - fl, dt)
            y = min(y + vy * fdt, h.y - (grip - 5) * s)
            x += (h.x - headAhead - x) * min(1, fdt * 9)
            if y <= fl {
                y = fl; vy = 0; feetDown = true; feetAt = t; hangV = .zero
                if floatShow?.kind == .snowCloud { world.snow.fall(at: x, world) }        // it stays on the floor for a while
                world.synth.play("pop")
            }
        } else {
            y = fl
            if t - feetAt > 0.3 {                                   // a beat on its feet, then its head comes down too
                hangV.dy = -neckSpeed(-hangV.dy, left: h.y - goal, dt)
                h.y = h.y > goal ? max(goal, h.y + hangV.dy * fdt) : min(goal, h.y + 60 * s * fdt)
                h.x += (x + headAhead - h.x) * min(1, fdt * 5)
            }
            if h.y == goal {
                // all of it down: on with its day, or with what it was asked to do on the way
                hangV = .zero
                neck = 0; aloft = 0; neckLean = Double((h.x - headAhead - x) / s)
                quickDrop = false
                let dizzy = shake >= 6
                shake = 0
                if dizzy { setMode(.dizzy); stars(5) }
                else if let m = afterLand { afterLand = nil; setMode(m) }
                else { setMode(.idle); act = .stand; actT = 0; actDur = rnd(1.5, 3) }
                return
            }
        }
        neckPose(h)
        neckWindow(h, fl)
    }

    /// Its window stands on the floor and reaches up to its head: only the picture in it moves, never the window. It
    /// never reaches past the top of the screen, where macOS would push it down or trim it.
    private func neckWindow(_ h: CGPoint, _ fl: CGFloat) {
        let top = ((world.area(near: CGPoint(x: x, y: y)).maxY - fl) / s + 1).rounded(.down) * s
        aloft = Double((y - fl) / s)
        if top != roof { roof = top; if tall > 0 { sizeWindow() } }
        makeTall(Int(((h.y - fl) / s - grip).rounded(.up)) - 8)
    }

    /// The next speed down for something with `left` points to go: gathers pace gently, slows again before it gets there.
    private func neckSpeed(_ v: CGFloat, left: CGFloat, _ dt: Double) -> CGFloat {
        let k = s / 4
        let braking = 30 * k + (2 * 800 * k * max(0, left)).squareRoot()
        return min(v + 900 * k * CGFloat(dt), 620 * k, braking)
    }

    /// Its neck reaching from its body to its head at `h`.
    private func neckPose(_ h: CGPoint) {
        hang = h
        neck = Double((h.y - y) / s - grip)
        neckLean = clamp(Double((h.x - headAhead - x) / s), -12, 12)
    }

    /// Any other time: whatever stretch is left eases away, and its window goes back to its usual size.
    func neckSettle(_ dt: Double) {
        guard mode != .held && mode != .glide else { return }
        hang = nil; aloft = 0
        if booping { return }                                       // (stretched on purpose)
        neck -= clamp(neck * (1 - pow(0.01, dt)), -200 * dt, 200 * dt); neckLean *= pow(0.001, dt)
        if edge != 0 || (abs(neck) < 0.5 && abs(neckLean) < 0.5) { neck = 0; neckLean = 0; setTall(0) }
    }

    // MARK: Booping your cursor

    var booping: Bool { act == .boop && mode == .idle }

    /// Now and then, when your cursor comes to rest near it, it strolls over, stretches its neck out to it, bumps it with
    /// its nose and draws its neck back. The cursor itself never moves, and clicks go through it all the while.
    /// True while it's busy with that.
    func boopThink(_ dt: Double) -> Bool {
        let m = lastMouse                                           // where the cursor was a moment ago: nothing new to ask macOS
        if act == .boop { boop(m, dt); return true }
        let still = t - cursorMovedAt
        guard t > nextBoop, still > 0.8, still < 25, stillness < 2, edge == 0, !wallMode, !following, !mouseInside, !world.menuOpen,
              canReach(m), chance(dt * 1.2) else { return false }
        for side in m.x >= x ? [1, -1] : [-1, 1] {                  // whichever side it's on already, or the other if there's no room
            let spot = m.x - CGFloat(side) * 15 * s, far = abs(spot - x) / s
            if far <= 5 {
                facing = side; turnAt = t
                act = .boop; actT = 0
                boopStep = 0; boopT = t; boopAim = m; boopTries = 0
                return true
            }
            guard !inPlace, far < 100, boopTries < 3, abs(floorClamp(spot) - spot) < 1, abs(roomy(spot) - spot) < 1 else { continue }
            boopTries += 1
            walkTarget = spot; running = false
            setMode(.walk)
            return true
        }
        nextBoop = t + rnd(10, 20); boopTries = 0                   // it can't get there: another time
        return false
    }

    /// High enough for its nose, and not up at the very top of the screen.
    private func canReach(_ m: CGPoint) -> Bool { m.y > y + 13 * s && m.y < min(y + 130 * s, area().maxY - 10 * s) }

    private func boop(_ m: CGPoint, _ dt: Double) {
        let side = Double(facing)
        // its nose is 9 cells ahead of its middle and 19 up; it stops a little short of the cursor, then bumps it
        let gap = boopStep == 1 ? (t - boopT < 0.14 ? 0.5 : 3.5) : 5.0
        let follow = CGFloat(1 - pow(0.002, dt))
        boopAim.x += (m.x - boopAim.x) * follow; boopAim.y += (m.y - boopAim.y) * follow
        let lean = Double((boopAim.x - x) / s) - side * (9 + gap), up = Double((boopAim.y - y) / s) - 19.5
        if boopStep < 2 && (!canReach(m) || lean * side < -5 || lean * side > 12 || t - boopT > 6) { boopBack() }       // you moved it away
        switch boopStep {
        case 0:
            let k = min(1, (t - boopT) / (0.6 + abs(up) / 90)), e = k * k * (3 - 2 * k)
            neck = up * e; neckLean = lean * e
            if up > 8 { neckWindow(CGPoint(x: x, y: y + (grip + CGFloat(up)) * s), y) }     // room for all of it at once
            if k >= 1 && t - cursorMovedAt > 0.2 { boopStep = 1; boopT = t }
        case 1:
            let quick = 1 - pow(0.0000001, dt), before = t - dt - boopT
            neck += (up - neck) * quick; neckLean += (lean - neckLean) * quick
            if before < 0.12 && t - boopT >= 0.12 {
                say(["BOOP!"], 1.2)
                hearts(1)
                world.synth.play(species.cheer)
                happiness = min(100, happiness + 1)
            }
            if t - boopT > 1.1 { boopBack() }
        default:
            let k = min(1, (t - boopT) / (0.6 + abs(boopNeck) / 90)), e = 1 - k * k * (3 - 2 * k)
            neck = boopNeck * e; neckLean = boopLean * e
            if k >= 1 {
                neck = 0; neckLean = 0; setTall(0)
                nextBoop = t + rnd(40, 90)
                act = .stand; actT = 0; actDur = rnd(1.5, 3)
            }
        }
    }

    private func boopBack() { boopStep = 2; boopT = t; boopNeck = neck; boopLean = neckLean }

    /// Gives its window enough extra rows on top for the neck (in steps, so it's rarely resized).
    func makeTall(_ rows: Int) {
        let want = rows <= 0 ? 0 : (rows + 7) / 8 * 8
        if want > tall { setTall(want) }
    }

    func setTall(_ rows: Int) {
        guard rows != tall else { return }
        for i in particles.indices { particles[i].y += Double(rows - tall) }      // hearts and puffs stay where they are
        tall = rows
        if rows == 0 { roof = .infinity }
        sizeWindow()
    }
}
