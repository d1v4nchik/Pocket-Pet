// Asleep under its blanket (the one it watches movies with): thrown over its back. The cloth lies close on the body, falls to the
// floor in folds that fan out from the highest spot, and spreads a little where it lands. The head, the paws and the tail stay out.

import Cocoa

/// Where its blanket is, frame by frame. It floats down once it's asleep, stays, and slips off again before it gets up.
/// Woken halfway, the blanket lifts away from wherever it was, so nothing ever pops on or off.
struct Bedding {
    private(set) var cloth: Blanket?
    private var down = 0.0, off = 0.0
    /// For `drawBed`: 0...1 floating down, below 0 slipping off, nil when there's none.
    var up: Double? { cloth == nil ? nil : off > 0 ? -off : down }
    var moving: Bool { cloth != nil && (off > 0 || down < 1) }

    /// `want` is the blanket it should be under now; `lying` whether it's still down in its sleeping pose.
    mutating func step(_ dt: Double, want: Blanket?, lying: Bool) {
        guard lying else { self = Bedding(); return }
        let dt = min(dt, 0.06)                                               // asleep it moves on 4 times a second: no jump to start with
        if off > 0 || want == nil && down >= 1 {
            off += dt / 0.5
            if off >= 1 { self = Bedding() }
        } else if let w = want {
            cloth = w
            down = min(1, down + dt / 1.3)
        } else if cloth != nil {
            down -= dt / 0.6
            if down <= 0 { self = Bedding() }
        }
    }
}

private typealias Line = [(Int, Int)]

private struct Throw {
    /// The back under it: (column, row) of the cloth's top, from end to end.
    var back: Line = []
    /// Its front edge: (row, column), from the neck to the floor. What's on the other side of it stays bare.
    var front: Line = []
    /// The pet faces right (its back is on the left of the front edge), or left.
    var right = true
    /// A cream border down its front edge (not when the head lies over that).
    var border = true
    /// The row its hem hangs down to.
    var hem = 50
    /// What lies over the cloth: the head, a tail.
    var over: (Int, Int) -> Bool = { _, _ in false }
    /// The folds: from (column, row) down to (column, row).
    var folds: [((Int, Int), (Int, Int))] = []
    /// Instead of the back and the front edge: the corners of the whole cloth, and the cream borders down its sides.
    var shape: [(Double, Double)] = []
    var borders: [Line] = []
}

private func oval(_ x: Int, _ y: Int, _ mx: Double, _ my: Double, _ rx: Double, _ ry: Double) -> Bool {
    let dx = (Double(x) - mx) / rx, dy = (Double(y) - my) / ry
    return dx * dx + dy * dy <= 1
}

/// Between the points of a line, or nil past its ends.
private func along(_ l: Line, _ at: Int) -> Int? {
    guard let a = l.first, let z = l.last, at >= a.0, at <= z.0 else { return nil }
    for (p, q) in zip(l, l.dropFirst()) where at >= p.0 && at <= q.0 {
        return p.1 + Int((Double(q.1 - p.1) * Double(at - p.0) / Double(max(1, q.0 - p.0))).rounded())
    }
    return z.1
}

private func blanketOver(_ sp: Species) -> Throw {
    switch sp {
    case .goose:
        return Throw(back: [(16, 47), (17, 45), (19, 43), (22, 42), (33, 42), (35, 43)], front: [(42, 34), (46, 35), (50, 33)],
                     over: { x, y in x >= 34 && y <= 42 }, folds: [((27, 43), (22, 50)), ((30, 43), (29, 50))])
    case .parrot:
        return Throw(back: [(18, 48), (21, 46), (25, 44), (30, 43), (38, 44)], front: [(43, 35), (46, 36), (50, 34)],
                     over: { x, y in y <= 40 || oval(x, y, 32, 41, 6.6, 5.4) }, folds: [((27, 45), (24, 50)), ((31, 47), (30, 50))])
    case .dalmatian:
        let ear = [27, 26, 26, 25, 27, 28, 27]              // where its ear starts, row by row
        return Throw(back: [(17, 50), (19, 48), (21, 45), (23, 43), (30, 42)], front: [(42, 29), (48, 28), (50, 27)], border: false,
                     over: { x, y in y <= 41 || y <= 48 && x >= ear[y - 42] }, folds: [((22, 45), (21, 50))])
    case .fox:
        return Throw(back: [(33, 43), (35, 41), (40, 41), (43, 43), (45, 47), (46, 50)], front: [(41, 33), (45, 34), (50, 36)], right: false,
                     over: { x, y in x <= 32 }, folds: [((36, 42), (40, 50)), ((39, 42), (44, 50))])
    case .redPanda:                           // its tail stays out in front
        return Throw(right: false, over: { x, y in x <= 31 || x <= 37 && y >= 48 }, folds: [((37, 39), (41, 50)), ((40, 39), (44, 50))],
                     shape: [(33, 41), (34, 38.5), (42, 38.5), (45, 41), (46.5, 46), (47.5, 51), (37, 51), (33, 47)], borders: [[(33, 40), (32, 46)], [(34, 40), (33, 46)]])
    case .turtle:                             // slanted, a corner trailing behind it
        return Throw(hem: 50, folds: [((22, 33), (11, 50)), ((25, 33), (17, 49))],
                     shape: [(7, 51), (9.5, 49), (11.5, 45), (14, 39), (18, 34), (22, 32), (28, 32), (31, 35), (28, 42), (22, 51)],
                     borders: [[(30, 34), (28, 41), (21, 50)], [(29, 34), (27, 41), (20, 50)]])
    case .bat:
        return Throw(back: [(24, 38), (26, 37), (37, 37), (39, 38)], front: [(37, 39), (48, 39)], hem: 48, over: { _, y in y <= 36 },
                     folds: [((37, 38), (28, 47)), ((38, 38), (29, 47))])
    case .shark:
        return Throw(back: [(15, 48), (17, 43), (22, 40), (28, 37), (31, 34), (34, 31), (36, 31), (39, 35), (43, 39)], front: [(31, 39), (40, 40), (46, 38), (50, 36)],
                     over: { x, y in x < 16 }, folds: [((34, 33), (22, 50)), ((34, 33), (28, 50)), ((35, 33), (34, 50))])
    case .rat:
        return Throw(back: [(18, 50), (20, 46), (23, 41), (26, 38), (32, 38)], front: [(38, 31), (42, 31), (46, 30), (50, 27)],
                     folds: [((28, 39), (21, 50)), ((29, 39), (25, 50))])
    case .sheep:                              // down both its sides, open at the front
        return Throw(over: { x, y in y <= 36 || x >= 27 && x <= 47 && oval(x, y, 37, 43, 10.5, 12) }, folds: [((22, 39), (17, 50)), ((24, 41), (23, 50)), ((50, 41), (51, 50))],
                     shape: [(13, 51), (15, 46), (18, 41), (21, 38), (25, 37), (48, 38), (51, 41), (53, 46), (54, 51), (45, 51), (47, 45), (48, 41), (26, 41), (28, 46), (31, 51)],
                     borders: [[(27, 44), (28, 47), (31, 50)], [(47, 44), (47, 46), (45, 50)]])
    case .giraffe:                            // up to where its neck starts
        return Throw(right: true, over: { x, y in x >= 34 || x >= 29 && y >= 50 }, folds: [((26, 41), (24, 50)), ((21, 41), (17, 50))],
                     shape: [(12, 51), (14, 47), (17, 42), (21, 39.5), (31, 39.5), (34, 41), (32, 45), (33, 51)], borders: [[(32, 41), (31, 45), (31, 50)]])
    default:                                  // the cats
        return Throw(over: { x, y in x >= 31 && y >= 40 || x >= 28 && y >= 48 || x <= 12 }, folds: [((21, 40), (17, 50)), ((25, 40), (23, 50))],
                     shape: [(12.5, 51), (13.5, 46), (16, 41.5), (19, 38), (27, 38), (29.5, 40.5), (30, 45), (28, 51)],
                     borders: [[(29, 41), (29, 46), (27, 50)], [(28, 41), (28, 46), (26, 50)]])
    }
}

/// Every cell on a line through some points.
private func cells(_ l: Line) -> [(Int, Int)] {
    zip(l, l.dropFirst()).flatMap { a, b -> [(Int, Int)] in
        let n = max(abs(b.0 - a.0), abs(b.1 - a.1), 1)
        return (0...n).map { k in
            let e = Double(k) / Double(n)
            return (a.0 + Int((Double(b.0 - a.0) * e).rounded()), a.1 + Int((Double(b.1 - a.1) * e).rounded()))
        }
    }
}

/// Over the finished drawing of a sleeping pet. `up` is how far the blanket has floated down onto it (Pose.tucked:
/// 0 in the air, 1 settled; below 0 it's slipping off again), `bob` its breathing.
func drawBed(_ c: inout Canvas, _ sp: Species, _ cloth: Blanket, cx: Int, up: Double = 1, bob: Int = 0) {
    let b = blanketOver(sp), pet = c, dx = cx - 32, dy = c.h - 52
    let (_, dark, light) = cloth.cloth
    func over(_ x: Int, _ y: Int) -> Bool {
        let v = pet.get(x + dx, y + dy)
        return v != 0 && (b.over(x, y) || Canvas.propCells[Int(v)])                   // its nightcap is never under it
    }
    func lies(_ x: Int, _ y: Int) -> Bool {
        if b.shape.isEmpty {
            guard let t = along(b.back, x), t < b.hem - 1, let f = along(b.front, max(y, b.front[0].0)), y >= t, y <= b.hem else { return false }
            return b.right ? x <= f : x >= f
        }
        let px = Double(x) + 0.5, py = Double(y) + 0.5
        var inside = false
        for (n, a) in b.shape.enumerated() {
            let z = b.shape[(n + 1) % b.shape.count]
            if (a.1 > py) != (z.1 > py), px < (z.0 - a.0) * (py - a.1) / (z.1 - a.1) + a.0 { inside.toggle() }
        }
        return inside && y <= b.hem
    }
    // all of it, before the head goes over it
    var whole = [Bool](repeating: false, count: 64 * 52), tops = [Int](repeating: 99, count: 64)
    for x in 0..<64 { for y in 0..<52 where lies(x, y) { whole[y * 64 + x] = true; tops[x] = min(tops[x], y) } }
    let settled = tops, crest = tops.min() ?? 0                              // (the pattern keeps still while it breathes)
    if bob > 0 { for x in 0..<64 where tops[x] < 44 { whole[tops[x] * 64 + x] = false; tops[x] += 1 } }
    var hems = [Int](repeating: b.hem, count: 64)
    if up != 1 {
        let used = (0..<64).filter { tops[$0] < 99 }
        guard let l = used.first, let r = used.last, let peak = tops.min() else { return }
        for x in l...r where tops[x] < 99 {
            if up < 0 {      // slipping down off its back as it wakes
                tops[x] += Int((Double(b.hem + 1 - tops[x]) * min(1, -up)).rounded())
                if tops[x] >= b.hem { tops[x] = 99 }
                for y in 0..<min(52, tops[x]) { whole[y * 64 + x] = false }
                continue
            }
            // floating down: it opens out in the air, its middle meets the back first, then the sides sink to the floor
            let side = abs(Double(x) - Double(l + r) / 2) / (Double(r - l) / 2 + 0.5), air = 0.4
            guard side <= 0.5 + up * 1.6 else { tops[x] = 99; for y in 0..<52 { whole[y * 64 + x] = false }; continue }
            let down = up < air ? Double(peak) - 8 * (1 - up / air) : Double(peak) + Double(b.hem + 4 - peak) * (up - air) / (1 - air)
            let y0 = Int((down - 3 * side * side * (1 - up)).rounded())
            hems[x] = min(b.hem, y0 + 3)
            for y in 0..<52 where y > hems[x] { whole[y * 64 + x] = false }
            if y0 < tops[x] { for y in max(0, y0)...min(tops[x], hems[x]) { whole[y * 64 + x] = true }; tops[x] = max(0, y0) }
        }
    }
    let high = tops.min() ?? 99
    guard high < 99 else { return }
    func covers(_ x: Int, _ y: Int) -> Bool { x >= 0 && x < 64 && y >= 0 && y < 52 && whole[y * 64 + x] && !over(x, y) }
    var m = Canvas(c.w, c.h)
    let folds = b.folds.flatMap { cells([$0.0, $0.1]) }, borders = b.borders.flatMap(cells)
    for x in 0..<64 where tops[x] < 99 {
        let t = tops[x]
        for y in t...max(t, hems[x]) where covers(x, y) {
            var col = cloth.weave(x + 60, y - (settled[x] - crest) / 3 + (up == 1 ? 0 : settled[x] - t) + 60)           // the pattern bends a little with the back
            if y == t && y < hems[x] - 1 { col = light }
            if folds.contains(where: { $0 == (x, y) }) { col = dark }
            // its border: cream down the front edge and along the hem
            let next = b.right ? x + 1 : x - 1
            if b.shape.isEmpty && b.border && !covers(next, y) && !over(next, y) && pet.get(next + dx, y + dy) != 0 { col = .hem }
            if borders.contains(where: { $0 == (x, y) }) { col = .hem }
            if y == hems[x] { col = x % 2 == 0 ? .hemShade : .hem }
            m.set(x + dx, y + dy, col)
        }
    }
    // the pet stays as it is; where the cloth's edge lies on it there's a line
    for y in 0..<c.h { for x in 0..<c.w where m.get(x, y) == 0 && c.get(x, y) != 0 {
        if m.get(x - 1, y) != 0 || m.get(x + 1, y) != 0 || m.get(x, y - 1) != 0 || m.get(x, y + 1) != 0 {
            if !over(x - dx, y - dy) { c.set(x, y, .outline) }
        }
    } }
    let lines = [Col.seam.rawValue, Col.outline.rawValue]
    for y in 0..<c.h { for x in 0..<c.w where m.get(x, y) != 0 {
        // and the head's own line lies on the cloth
        let near = [(-1, 0), (1, 0), (0, -1), (0, 1)].contains {
            over(x - dx + $0.0, y - dy + $0.1) && m.get(x + $0.0, y + $0.1) == 0 && !lines.contains(pet.get(x + $0.0, y + $0.1))
        }
        c.px[y * c.w + x] = near ? Col.outline.rawValue : m.get(x, y)
    } }
    for y in 0..<c.h { for x in 0..<c.w where m.get(x, y) == 0 && c.get(x, y) == Col.seam.rawValue {
        if m.get(x - 1, y) != 0 || m.get(x + 1, y) != 0 || m.get(x, y - 1) != 0 || m.get(x, y + 1) != 0 { c.set(x, y, .outline) }
    } }
    // nothing of the back sticks out above the cloth (slipping off, it uncovers it)
    if up >= 0 { for x in 0..<64 where tops[x] < 99 && covers(x, tops[x]) && sp != .goose {
        for y in 0..<tops[x] where !over(x, y) && c.get(x + dx, y + dy) != 0 { c.px[(y + dy) * c.w + x + dx] = 0 }
    } }
}
