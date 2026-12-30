// Several pets at once: how they get along. Each pair of species has its own little scenes, run by the pet that
// walked over: two cats sniff noses, groom each other or play-fight; dogs and foxes play-bow and chase each other;
// a cat and a dog are careful with each other (sometimes a hiss, then they make up); the goose honks everyone off;
// the parrot copies whoever it meets.

import Cocoa

/// What a pet is doing in a moment with a friend.
enum Social {
    case greet, approach, boop, sniff, wag, groom, groomed, crouch, pounce, swat, hopBack, bow, chase, flee, tagged, pant,
         honk, proud, startled, scurry, wary, hiss, backOff, blink, snub, confused, mimic, listen, speak,
         rub,       // a cat pressing its head along its friend as it walks up, before it sits down to wash it
         peek,      // the rat up on its hind legs, looking back at the cat it just got away from
         ride,      // the rat sitting up on the sheep's head, in its curly bangs
         carry,     // the sheep holding very still (and very pleased) with the rat on its head
         // looks for the scenes each pair has to itself (Scenes.swift)
         act,       // one of its own idle actions (`act`), done with a friend about
         trail,     // following along
         stare, wiggle, chatter, reel, agape, slurp, longLick, dab, invite, nibble, munch, headDown, stamp, stalkEye, lean
}

/// The little scene the pet that walked over runs for both of them.
enum Game { case boop, sniff, groom, fight, chase, wary, hiss, snub, honk, mimic, mouse, ride,
            own }      // the pair's own scene, see Scenes.swift

extension Pet {
    /// Ready to join in: awake, on the floor, not busy, not holding still.
    var freeToPlay: Bool {
        [.idle, .walk].contains(mode) && !inAir && edge == 0 && onFloor && stillness < 2 && !following && t > scaredUntil
            && visiting == nil && pal == nil && !(mode == .idle && (act == .peek || act == .habit))
    }

    /// From its middle to the tip of its nose, on its feet (as drawn), so two pets can meet nose to nose.
    var noseReach: CGFloat {
        let cells: Int
        switch species {
        case .parrot: cells = 8
        case .bat: cells = 7
        case .goose, .redPanda: cells = 16
        case .dalmatian, .sheep, .giraffe: cells = 17
        case .fox: cells = 15
        case .rat: cells = 13
        default: cells = 14
        }
        return CGFloat(cells) * s
    }

    /// From its middle to its rump (its tail is up, out of the way).
    var rumpReach: CGFloat {
        CGFloat(species == .rat ? 9 : species == .giraffe ? 10 : species == .sheep ? 14 : isBird ? 11 : 13) * s
    }

    /// The same for what it's doing right now: low and stretched forward reaches further, sitting up not as far.
    private var poseReach: CGFloat {
        let more: CGFloat
        switch social {
        case .crouch, .wary, .startled, .backOff: more = 2
        case .swat: more = species == .giraffe || species == .sheep ? 0 : -4          // up on its hind legs
        case .greet, .listen, .speak, .pant, .confused, .blink, .snub, .peek, .proud: more = -3
        default: more = 0
        }
        return noseReach + more * s
    }

    /// Standing face to face, they shuffle apart until neither one's head is inside the other's.
    private func keepApart(_ f: Pet, _ dt: Double) {
        let close: Set<Social> = [.groom, .groomed, .rub, .sniff, .wag, .ride, .carry, .pounce, .hopBack,
                                  .slurp, .longLick, .headDown, .lean, .trail]
        guard riding == nil, f.riding == nil, !moving, !f.moving, grounded, f.grounded, !close.contains(social), !close.contains(f.social) else { return }
        let short = poseReach + f.poseReach - world.scale - abs(f.x - x)
        guard short > 2 else { return }
        let step = min(short, 60 * world.scale / 4 * CGFloat(dt)), side: CGFloat = x <= f.x ? -1 : 1
        if !inPlace { x = floorClamp(x + side * step / 2) }
        if !f.inPlace { f.x = f.floorClamp(f.x - side * step / 2) }
    }

    /// In front of the other pet, where they overlap on purpose (a head rub, a wash).
    private func comeForward() { if !world.hidden { panel.orderFrontRegardless() } }

    /// Half its body (without nose and tail): closer than two of these, two pets look stacked on top of each other.
    var bodyHalf: CGFloat {
        let cells = isBird ? (species == .goose ? 8 : 6) : species == .sheep ? 14 : species == .giraffe ? 11 : 9   // the sheep's a big puff
        return CGFloat(cells) * s
    }

    /// How far along the floor (or the edge track, gravity off) another pet is from this one: nil when it isn't on the
    /// same stretch. `heading`: where it's walking to, rather than where it is right now.
    func trackGap(to o: Pet, heading: Bool = false) -> CGFloat? {
        guard !inAir, !o.inAir, ![.held, .glide, .drift].contains(o.mode) else { return nil }
        var d: CGFloat
        if wallMode {
            guard o.area() == area() else { return nil }
            d = trackDelta(perimeterP(nearX: o.x, y: o.y))
        } else {
            guard o.edge == 0, abs(o.y - y) < 30 else { return nil }
            d = o.x - x
        }
        if heading {
            if let g = o.shuffleTo { d += o.trackDelta(g) } else if o.mode == .walk { d += o.trackDelta(o.walkTarget) }
        }
        return d
    }

    /// Another pet right on top of this one, that this one should step aside for (napping together and playing together
    /// are meant to be close; `tight` only minds the ones really inside each other). Pets just passing by don't count.
    func crowding(tight: Bool = false) -> Pet? {
        guard !inAir, grounded else { return nil }
        return world.pets.first { o in
            guard o !== self, o !== pal, !o.moving, !o.boxed, o.edge == edge, tight || !(isAsleep && o.isAsleep), shouldYield(to: o),
                  let d = trackGap(to: o) else { return false }
            let near = bodyHalf + o.bodyHalf + 2 * world.scale
            return abs(d) < near * (tight ? 0.6 : 1)
        }
    }

    /// Asleep, staying put, or showing you something: it won't move, so the others go round it.
    private var stayingHere: Bool { inPlace || isAsleep || mode == .agenda }

    /// The spots along the floor (or the top edge, under a fullscreen app) that are taken while this pet watches a video:
    /// pets that aren't moving from where they are, and the seats of the ones who came to watch before it.
    private func seatsTaken() -> [(at: CGFloat, need: CGFloat)] {
        world.pets.compactMap { o in
            guard o !== self else { return nil }
            let need = bodyHalf + o.bodyHalf + 10 * world.scale
            if o.mode == .watching {
                guard let sx = o.seatX, o.inPlace || (o.watchingSince, o.petIndex) < (watchingSince, petIndex) else { return nil }
                return (o.inPlace ? o.x : sx, need)
            }
            guard o.stayingHere, !o.inAir, o.edge == (ceilingMode ? 2 : 0) else { return nil }
            return (o.x, need)
        } + boxSeat()
    }

    func seatFree(_ sx: CGFloat) -> Bool { seatsTaken().allSatisfy { abs($0.at - sx) >= $0.need - 0.5 } }

    /// The free seat nearest the corner, under the video rather than beside it; if it's packed, the roomiest one there is.
    func findSeat(from corner: CGFloat, under f: CGRect, in r: ClosedRange<CGFloat>) -> CGFloat {
        let taken = seatsTaken()
        if taken.isEmpty { return corner }
        func cost(_ c: CGFloat) -> CGFloat { abs(c - corner) + (c < f.minX || c > f.maxX ? 40 * world.scale : 0) }
        let free = ([corner] + taken.flatMap { [$0.at - $0.need, $0.at + $0.need] }).filter { c in
            r.contains(c) && taken.allSatisfy { abs($0.at - c) >= $0.need - 0.5 }
        }
        if let best = free.min(by: { cost($0) < cost($1) }) { return best }
        func room(_ c: CGFloat) -> CGFloat { taken.map { abs($0.at - c) - $0.need }.min() ?? 0 }
        return stride(from: r.lowerBound, through: r.upperBound, by: 4 * world.scale).max { room($0) < room($1) } ?? corner
    }

    /// How settled it is where it is: 2 can't move, 1 busy but can shuffle over, 0 free.
    private var settled: Int {
        if inPlace { return 2 }
        switch mode {
        case .sleeping, .catnap, .waking, .eating, .refusing, .social, .agenda: return 2
        case .ball: return world.ballChaser() === self ? 2 : 1            // the others make way for whoever's got the ball
        case .typing, .watching, .listening, .study, .yawning, .butterfly: return 1
        default: return 0
        }
    }

    /// Which of two crowded pets moves: the less settled one, else the one added later. Never both.
    func shouldYield(to o: Pet) -> Bool {
        settled != o.settled ? settled < o.settled : petIndex > o.petIndex
    }

    /// The nearest free spot to one `want` along the track from here: beside the other pets, never on top of one.
    private func roomyStep(_ want: CGFloat) -> CGFloat {
        freeStep(want, taken: petsAlong() + (world.typingBox.map { boxAlong($0) } ?? [])) ?? want
    }

    /// Where the other pets are along the track from here, and how far to stay from each.
    func petsAlong() -> [(at: CGFloat, need: CGFloat)] {
        var out: [(at: CGFloat, need: CGFloat)] = world.pets.compactMap { o in
            guard o !== self, !o.boxed, let d = trackGap(to: o, heading: true) else { return nil }
            return (d, bodyHalf + o.bodyHalf + 6 * world.scale)
        }
        if let box = world.meetingBox, !wallMode, edge == 0, abs(y - box.floor) < 30 { out.append((box.x - x, box.half + bodyHalf)) }
        return out
    }

    /// The step nearest to `want` that keeps clear of everything in `taken` (nil: there's no room anywhere).
    func freeStep(_ want: CGFloat, taken: [(at: CGFloat, need: CGFloat)]) -> CGFloat? {
        func free(_ c: CGFloat) -> Bool { taken.allSatisfy { abs(c - $0.at) >= $0.need - 0.5 } }
        func inside(_ c: CGFloat) -> Bool {
            if ceilingMode && edge == 2 { return topSpan().contains(p + c) }      // (a bat reads down on the floor)
            return wallMode || floorClamp(x + c) == x + c
        }
        if free(want) { return want }
        let spots = taken.flatMap { [$0.at - $0.need, $0.at + $0.need] }.filter { free($0) && inside($0) }
        return spots.min { abs($0 - want) < abs($1 - want) }
    }

    /// Standing where two others have started playing: time to step out of it.
    var amongPlayers: Bool {
        world.pets.contains { $0 !== self && $0.mode == .social && $0.edge == edge && abs($0.x - x) < bodyHalf + $0.bodyHalf && abs($0.y - y) < 30 }
    }

    /// Two pets are playing on the way to `target`: how far it can go without walking through the middle of it.
    func clearOfPlay(_ target: CGFloat) -> CGFloat {
        guard edge == 0, !inAir, !wallMode else { return target }
        var lo = -CGFloat.infinity, hi = CGFloat.infinity
        for a in world.pets where a !== self && a.mode == .social && abs(a.y - y) < 30 {
            guard let b = a.pal, b !== self, b.pal === a, a.petIndex < b.petIndex else { continue }
            let room = noseReach + 12 * world.scale
            let left = min(a.x - a.bodyHalf, b.x - b.bodyHalf), right = max(a.x + a.bodyHalf, b.x + b.bodyHalf)
            // (in between the two already: it carries on, and out the other side)
            if x <= min(a.x, b.x) { hi = min(hi, left - room) } else if x >= max(a.x, b.x) { lo = max(lo, right + room) }
        }
        let stop = max(lo, min(hi, target))
        return stop == target ? target : floorClamp(stop)
    }

    /// A free spot near `target`.
    func roomy(_ target: CGFloat) -> CGFloat {
        let c = roomyStep(trackDelta(target))
        return wallMode ? p + c : floorClamp(x + c)
    }

    /// Where to step to when it's on top of another pet (looked at twice a second).
    private func spotAside(tight: Bool) -> CGFloat? {
        guard !inPlace, t > nextRoomCheck else { return nil }
        nextRoomCheck = t + 0.5
        guard let o = crowding(tight: tight), let d = trackGap(to: o) else { return nil }
        // the floor's full: a step aside now and then, not one after another looking for room there isn't
        if world.crowd > 1 && freeStep(0, taken: petsAlong()) == nil { nextRoomCheck = t + rnd(10, 20) }
        let side: CGFloat = abs(d) < 1 ? (petIndex % 2 == 0 ? -1 : 1) : d > 0 ? -1 : 1
        let spot = roomy((wallMode ? p : x) + d + side * (bodyHalf + o.bodyHalf + 6 * world.scale))
        // (no room left but in front of what you're typing: it stays close to the other pet instead)
        if let box = world.typingBox, freeStep(0, taken: petsAlong() + boxAlong(box)) == nil { return nil }
        return abs(trackDelta(spot)) > 3 ? spot : nil
    }

    /// Standing on top of another pet for a while: stroll a step to the side.
    func makeRoom() -> Bool {
        guard let spot = spotAside(tight: false) else { return false }
        walkTarget = spot
        running = false
        setMode(.walk)
        return true
    }

    /// Settling down to type, listen, study, nap or watch the others play right on top of another pet: it shuffles over
    /// first, then carries on. True while it's on its way.
    func settleApart(_ dt: Double) -> Bool {
        let settling: Bool
        switch mode {
        case .typing, .listening, .study, .yawning: settling = true
        case .watching: settling = world.seatBy == nil            // with a video on screen they have seats
        case .ball: settling = !chasing && world.ballChaser() !== self
        default: settling = false
        }
        guard settling, !inAir else { shuffleTo = nil; return false }
        if shuffleTo == nil { shuffleTo = spotAside(tight: mode == .yawning) }
        guard let g = shuffleTo else { return false }
        if go(g, speed: 70, dt) { shuffleTo = nil; return false }
        return true
    }

    /// Its own spot in the row of pets under the butterfly, so they chase it side by side instead of all in one heap.
    func rowSpot(around mx: CGFloat, y my: CGFloat) -> CGFloat {
        let row = world.butterflyRow()
        guard let me = row.firstIndex(where: { $0 === self }) else { return mx }
        let gap = 6 * world.scale
        var at: [CGFloat] = [0]
        for i in 1..<max(1, row.count) { at.append(at[i - 1] + row[i - 1].bodyHalf + row[i].bodyHalf + gap) }
        let a = world.area(near: CGPoint(x: mx, y: my))
        let lo = a.minX + margin, hi = max(lo, a.maxX - margin), span = at[row.count - 1]
        if span > hi - lo { return lo + at[me] * (hi - lo) / span }      // a very full screen: as far apart as there's room for
        let start = clamp(mx - span / 2, lo, hi - span)
        // the row opens up around anybody who's asleep there, so nobody ends up standing on them
        let resting = world.pets.filter { $0.stayingHere && !$0.inAir && $0.edge == edge && abs($0.y - y) < 30 }.sorted { $0.x < $1.x }
        guard !resting.isEmpty else { return start + at[me] }
        // the first `left` of the row make way to the left of anybody resting, the others to the right; nil if there's no room
        func lay(_ left: Int) -> [CGFloat]? {
            var spots = at.map { start + $0 }
            for i in (0..<left).reversed() {
                if i + 1 < left { spots[i] = min(spots[i], spots[i + 1] - row[i].bodyHalf - row[i + 1].bodyHalf - gap) }
                for o in resting.reversed() where abs(o.x - spots[i]) < row[i].bodyHalf + o.bodyHalf + gap { spots[i] = o.x - row[i].bodyHalf - o.bodyHalf - gap }
            }
            for i in left..<row.count {
                if i > left { spots[i] = max(spots[i], spots[i - 1] + row[i - 1].bodyHalf + row[i].bodyHalf + gap) }
                for o in resting where abs(o.x - spots[i]) < row[i].bodyHalf + o.bodyHalf + gap { spots[i] = o.x + row[i].bodyHalf + o.bodyHalf + gap }
            }
            return spots[0] >= lo && spots[row.count - 1] <= hi ? spots : nil
        }
        // the way it opened up last time while that still fits (so nobody runs back and forth), else all to the right, all to the left, or some each way
        for left in [world.chaseLeft, 0, row.count] + Array(1..<max(1, row.count)) {
            if let spots = lay(left) { world.chaseLeft = left; return spots[me] }
        }
        return row.count == 1 ? roomy(start) : start + at[me]      // no room to open up
    }

    func floorClamp(_ v: CGFloat) -> CGFloat {
        let vf = world.area(near: CGPoint(x: x, y: y))
        return clamp(v, vf.minX + margin, vf.maxX - margin)
    }

    /// Got to the friend it walked over to: pick what to do together, the way these two species would.
    func meet(_ f: Pet) {
        guard f.freeToPlay, abs(f.y - y) < 40 else { quickHi(f); return }
        playOwn(with: f)
    }

    /// The friend's busy: just a word and a heart from a little way off.
    func quickHi(_ f: Pet) {
        if abs(f.x - x) > 2 { facing = f.x > x ? 1 : -1 }
        say([["HI!", species.vocal.word + "!"].randomElement()!], 1.4)
        hearts(1)
        setMode(.idle); act = isBird ? .stand : .sit; actT = 0; actDur = rnd(2, 3.5)
    }

    func start(_ g: Game, with f: Pet, plot: Int = 0) {
        game = g; stage = 0; stageT = 0; gameT = 0; legs = 0; self.plot = plot; f.hatPlay = nil
        // the two of them in front: anybody who does come by (running after a toy, or your cursor) goes behind them
        f.comeForward(); comeForward()
        rounds = g == .chase ? Int.random(in: 2...4) : g == .fight ? Int.random(in: 1...2) : 1
        let catFriend = f.family == .cat && (g == .wary || g == .hiss)
        join(.approach, f)
        f.join(catFriend ? .wary : .greet, self)
        let reach = noseReach + f.noseReach
        let extra: CGFloat
        switch g {
        case .boop, .sniff: extra = -1
        case .groom: extra = 0
        case .fight: extra = 16
        case .chase, .snub: extra = 12
        case .wary, .hiss: extra = 2
        case .honk: extra = 8
        case .mimic: extra = 6
        case .mouse: extra = plot == 0 ? 26 : -1
        case .ride: extra = -1
        case .own: extra = 8
        }
        let careful = g == .wary || g == .hiss
        if g == .mouse {
            // stalking: the cat creeps up slowly while the rat, none the wiser, washes its face; the rat sneaking up
            // on a cat tiptoes; friends walk up as usual (the rat a bit unsure, hunched up)
            if plot == 0 || plot == 3 { f.join(plot == 3 ? .startled : .groom, self) }
            else if plot == 1 { f.join(f.family == .rodent ? .wary : .greet, self) }
            else { f.join(.greet, self) }
            if plot == 3 {                                   // they've just spotted each other: no walking over
                f.spawnBang(); f.say([f.eek], 1.2); world.synth.play(f.species.cheer)
                if !f.inPlace { f.hopV = 200 * s / 4 }
                socialGoal = nil
            } else {
                if plot == 0 && abs(f.x - x) > reach + 8 * s && abs(f.x - x) < reach + extra * s { return begun(f) }    // near enough to pounce
                head(to: f, gap: reach + extra * s, plot == 0 ? 16 : plot == 2 ? 20 : 30)
            }
        } else {
        // room enough to bow or crouch already: it stays there rather than backing off first
        if [.fight, .chase, .snub].contains(g) && abs(f.x - x) > reach + 2 * s && abs(f.x - x) < reach + extra * s { return begun(f) }
        // grooming cats sit close enough for their heads to touch; everyone else meets nose to nose (or a hop away)
        head(to: f, gap: g == .groom ? (family == .rodent ? 15 : 12) * s : reach + extra * s, careful ? (family == .cat ? 18 : 26) : 36)
        }
        begun(f)
    }

    private func begun(_ f: Pet) {
        nextSocial = t + rnd(40, 90) * world.crowd
        f.nextSocial = t + rnd(30, 60) * world.crowd
    }

    /// Joins (or switches to) a moment with a friend.
    func join(_ k: Social, _ friend: Pet) {
        social = k; pal = friend; socialGoal = nil; wiggling = false
        socialT = game == nil ? -rnd(0.04, 0.22) : 0           // the friend's a beat behind, so they never move as one
        if mode != .social { setMode(.social) }
    }

    /// Walks up to `gap` from the friend, staying on its own side unless there's no room there.
    func head(to f: Pet, gap: CGFloat, _ speed: CGFloat, run: Bool = false) {
        var side: CGFloat = x <= f.x ? -1 : 1
        if floorClamp(f.x + side * gap) != f.x + side * gap { side = -side }
        let gx = floorClamp(f.x + side * gap)
        socialSpeed = speed; socialRun = run
        socialGoal = abs(gx - x) < 3 ? nil : gx
    }

    /// Runs off: away from the friend, or back the other way when there's no room left.
    func runOff(from f: Pet, _ speed: CGFloat) {
        var dir: CGFloat = x >= f.x ? 1 : -1
        var gx = floorClamp(x + dir * rnd(240, 400))
        if abs(gx - x) < 90 { dir = -dir; gx = floorClamp(x + dir * rnd(240, 400)) }
        socialGoal = gx; socialSpeed = speed; socialRun = true
    }

    func faceEach(_ f: Pet) {
        guard abs(f.x - x) > 1 else { return }
        facing = f.x > x ? 1 : -1
        f.facing = -facing
    }

    /// Ends the moment for both of them, each with something calm to do next.
    func endSocial(_ mine: IdleAct? = nil, _ theirs: IdleAct? = nil) {
        let f = pal
        finishSocial(mine)
        if let f, f.pal === self { f.finishSocial(theirs) }
    }

    func finishSocial(_ a: IdleAct?) {
        hatPlay = nil
        pal = nil; game = nil; socialGoal = nil; wiggling = false; running = false; leapV = 0
        turnedAway = false; bouncing = 0; climbing = 0; beats = []
        guard mode == .social else { return }
        setMode(.idle)
        // it's just been in front: anybody still playing goes back in front of it (whoever's sat on top last)
        func rank(_ q: Pet) -> Int { (q.riding != nil ? 2 : 0) + (q.game != nil ? 1 : 0) }
        for q in world.pets.filter({ $0 !== self && $0.mode == .social && $0.pal !== self }).sorted(by: { rank($0) < rank($1) }) { q.comeForward() }
        var next = a ?? (isBird ? .stand : .sit)
        if next == .groom && family != .cat && family != .rodent { next = .sit }
        if next == .preen && !isBird { next = .sit }
        if isBird && [.sit, .groom, .lie].contains(next) { next = .stand }
        act = next; actT = 0; actDur = rnd(2.5, 4.5)
    }

    // MARK: Every frame

    func socialStep(_ dt: Double) {
        socialT += dt
        guard let f = pal, f.pal === self, f.mode == .social, !f.inAir, f.edge == 0, !inAir, edge == 0,
              !world.items.contains(where: { !$0.gone && ($0.isFood || $0.isBall) }) else { endSocial(); return }
        // music that starts mid-game: they stop and listen together, rather than finishing the game first (a rat riding
        // the sheep stays up there; it dances where it is once the ride's over)
        if world.musicPlaying && world.musicStartedAt > t - socialT && social != .ride && social != .carry
            && allowed(.listening) && !following { endSocial(); return }
        switch social {
        case .chase:
            // up to its tail (or its nose, if it's turned round), never into it; both take a moment to get up to speed
            let side: CGFloat = x <= f.x ? -1 : 1
            let gap = noseReach + (f.moving || f.facing == Int(-side) ? f.rumpReach : f.noseReach)
            if socialT > 0.15 && (f.x - x) * -side > gap { go(f.x + side * gap, speed: socialSpeed * pickUp, dt, run: true) }
        case .backOff:
            if !inPlace {
                let away: CGFloat = x < f.x ? -1 : 1
                x = floorClamp(x + away * 30 * s / 4 * CGFloat(dt))
                moving = true; walkT += dt * 0.5
            }
            if abs(f.x - x) > 1 { facing = f.x > x ? 1 : -1 }
        default:
            if socialGoal != nil && leapV != 0 {
                // mid-leap: it runs on once it lands
            } else if let g = socialGoal {
                // still far off: an ordinary walk; the last bit at the scene's own pace (slow and careful, or brisk)
                let far = social == .approach && abs(g - x) > 40 * s
                let speed = far ? max(socialSpeed, isBird ? 55 : family == .dog ? 50 : 42) : socialSpeed
                if go(g, speed: socialRun ? speed * pickUp : speed, dt, run: socialRun) {
                    socialGoal = nil; moving = false
                    if game == .own || f.game == .own { socialT = 0; actT = 0 }     // there: now it can start
                }
            } else if social == .snub {
                if abs(f.x - x) > 1 { facing = f.x > x ? -1 : 1 }          // turns its back
            } else if riding != nil && social != .ride {
                facing = f.facing                                          // sat on its friend: looks the way it's going
            } else if f.riding === self && f.social != .ride {
                // keeps looking the way it was, with its friend up on top
            } else if turnedAway {
                if abs(f.x - x) > 1 { facing = f.x > x ? -1 : 1 }
            } else if social == .trail {
                // looks where it's going (see `carryOn`)
            } else if social == .ride || social == .carry {
                // the rat's facing is set by the ride scene; the sheep looks where it likes
            } else if social != .wag && social != .pounce && social != .hopBack && abs(f.x - x) > 2 {
                facing = f.x > x ? 1 : -1
            }
        }
        if game != nil { keepApart(f, dt) }
        if let g = game { runGame(g, f, dt) } else if socialT > 40 { endSocial() }
    }

    /// Setting off on a run: from a standstill to full speed in about a third of a second.
    private var pickUp: CGFloat { CGFloat(clamp(0.35 + socialT * 2, 0.35, 1)) }

    /// Fires once, the frame the scene's clock passes `s` seconds.
    func cross(_ s: Double) -> Bool { stageT >= s && stageT - lastDT < s }

    func runGame(_ g: Game, _ f: Pet, _ dt: Double) {
        stageT += dt; gameT += dt; lastDT = dt
        if gameT > 40 { endSocial(); return }
        if stage == 0 {                                   // walking up to the friend
            if g == .groom && social == .approach && socialGoal != nil && abs(f.x - x) < noseReach + f.noseReach - 3 * s {
                social = .rub; socialSpeed = 24            // the last bit: its head and cheek pressed along the other one
                comeForward()
                f.join(.groomed, self)
            }
            if socialGoal == nil { moving = false; faceEach(f); enter(g, f, 1) }
            else if stageT > 15 { endSocial() }           // couldn't get there: never mind
            return
        }
        switch g {
        case .boop: boopScene(f)
        case .sniff: sniffScene(f)
        case .groom: groomScene(f)
        case .fight: fightScene(f)
        case .chase: chaseScene(f)
        case .wary, .hiss: waryScene(f, hiss: g == .hiss)
        case .snub: snubScene(f)
        case .honk: honkScene(f)
        case .mimic: mimicScene(f)
        case .mouse: mouseScene(f)
        case .ride: rideScene(f)
        case .own: ownScene(f, dt)
        }
    }

    func enter(_ g: Game, _ f: Pet, _ st: Int) {
        stage = st; stageT = 0
        switch (g, st) {
        case (.ride, 1) where plot == 1: break                   // no time for a boop: it's hiding from a cat
        case (.boop, 1), (.sniff, 1), (.wary, 2), (.hiss, 13), (.ride, 1):
            booping(f)
        case (.groom, 1): join(.groom, f); if f.social != .groomed { f.join(.groomed, self) }; world.synth.play(f.purr)
        case (.groom, 2): f.comeForward(); f.join(.groom, self); join(.groomed, f); world.synth.play(purr)
        case (.fight, _): break                            // the fight scene handles its own steps
        case (.chase, 1):
            join(.bow, f); f.join(.greet, self)
            world.synth.play(species.vocal.sound); if chance(0.6) { say([species == .dalmatian ? "RUFF!" : species.vocal.word + "!"], 1) }
        case (.mouse, 1):
            let cat = family == .cat ? self : f, rat = cat === self ? f : self
            switch plot {
            case 0, 3:                                                // the wind-up: low, eyes wide, bum wiggling
                cat.join(.crouch, rat); cat.wiggling = true
                stageLen = plot == 3 ? rnd(0.8, 1.1) : rnd(1.3, 1.9)
                if plot == 3 { rat.join(.wary, cat); cat.say(["!"], 0.9) }
            case 1: booping(f)
            default: rat.join(.sniff, cat); cat.join(.blink, rat)  // tiptoed right up to its nose
            }
        case (.wary, 1), (.hiss, 1):
            let cat = family == .cat ? self : f, dog = cat === self ? f : self
            cat.join(.wary, dog); dog.join(.greet, cat)
        case (.snub, 1):
            join(.bow, f); f.join(.greet, self)
            world.synth.play(species.vocal.sound); say([species == .dalmatian ? "RUFF!" : species.vocal.word], 1)
        case (.snub, 2): f.join(.snub, self)
        default: break
        }
    }

    // MARK: Scenes

    /// Nose to nose: a sniff and a boop.
    func booping(_ f: Pet) {
        join(.boop, f); f.join(.boop, self)
        if family == .cat || f.family == .cat { world.synth.play((family == .cat ? self : f).mrrp) }
    }

    func boopScene(_ f: Pet) {
        if cross(0.6) { hearts(1); f.hearts(1) }
        if stageT > 1.4 {
            happiness = min(100, happiness + 4); f.happiness = min(100, f.happiness + 4)
            endSocial(family == .cat ? .groom : .sit, f.family == .cat ? .groom : .sit)
        }
    }

    /// Dogs: noses first, then the other one turns round, tail going, for a polite sniff at its back end. Often they swap.
    func sniffScene(_ f: Pet) {
        let (nose, tail) = legs % 2 == 0 ? (self, f) : (f, self)
        switch stage {
        case 1:
            if cross(0.6) { hearts(1) }
            if stageT > 1.2 { turnRound(tail, for: nose) }
        case 2:
            if cross(0.35) {                                          // steps up to it
                nose.join(.approach, tail)
                nose.socialGoal = nose.floorClamp(tail.x + (nose.x <= tail.x ? -1 : 1) * (nose.noseReach + tail.rumpReach - 2 * world.scale))
                nose.socialSpeed = 30; nose.socialRun = false
            }
            if stageT > 0.4 && (nose.socialGoal == nil || stageT > 3) {
                nose.socialGoal = nil; nose.join(.sniff, tail)
                stage = 3; stageT = 0
            }
        default:
            if stageT > 1.7 {
                if legs == 0 && chance(0.5) {                         // and the other way round
                    legs = 1
                    tail.facing = nose.x > tail.x ? 1 : -1
                    turnRound(nose, for: tail)
                    return
                }
                happiness = min(100, happiness + 4); f.happiness = min(100, f.happiness + 5)
                tail.facing = nose.x > tail.x ? 1 : -1                // turned back to it
                endSocial(.sit, .stand)
            }
        }
    }

    private func turnRound(_ q: Pet, for o: Pet) {
        stage = 2; stageT = 0
        q.join(.wag, o); o.join(.greet, q)
        q.facing = o.x > q.x ? -1 : 1
    }

    /// Cats: one grooms the other, who leans into it purring; sometimes it returns the favour.
    func groomScene(_ f: Pet) {
        let groomed = stage == 1 ? f : self
        if cross(1.0) || cross(2.3) { groomed.hearts(1) }
        if stage == 1 && stageT > 3.4 {
            if chance(0.45) { enter(.groom, f, 2) } else { finishGroom(f) }
        } else if stage == 2 && stageT > 2.6 {
            finishGroom(f)
        }
    }

    func finishGroom(_ f: Pet) {
        happiness = min(100, happiness + 5); f.happiness = min(100, f.happiness + 6)
        endSocial(.groom, .lie)
    }

    /// Play-fight: the attacker crouches with a wiggle, pounces, they rear up and swat, and the other hops back.
    /// With two rounds, they swap. Ears go back but nobody gets hurt.
    func fightScene(_ f: Pet) {
        let (a, b) = legs % 2 == 0 ? (self, f) : (f, self)
        switch stage {
        case 1:                                                       // wind-up
            if stageT < lastDT + 0.001 {
                a.join(.crouch, b); a.wiggling = true; b.join(legs == 0 ? .greet : .crouch, a)
                stageLen = rnd(1.0, 1.6)
            }
            if legs == 0 && cross(0.45) { b.join(.crouch, a) }                     // the other one catches on
            if stageT > stageLen {
                stage = 2; stageT = 0
                a.faceEach(b)
                a.join(.pounce, b); b.join(.swat, a)
                let travel = max(0, abs(b.x - a.x) - (a.noseReach + b.noseReach - 5 * s))
                if !a.inPlace { a.hopV = 330 * s / 4; a.leapV = CGFloat(a.facing) * travel / 0.44 } else { a.hopV = 200 * s / 4 }
                world.synth.play(a.family == .cat ? a.mrrp : a.species.vocal.sound)
                if chance(0.5) { a.say([a.species == .redPanda ? "HUFF!" : a.family == .cat ? "MRRP!" : a.species.hoofed ? "HMPF!" : "RUFF!"], 1) }
            }
        case 2:                                                       // in the air
            if a.grounded && stageT > 0.2 {
                stage = 3; stageT = 0; stageLen = rnd(1.6, 2.2)
                a.leapV = 0; a.faceEach(b)
                a.join(.swat, b); b.join(.swat, a); b.swatOffset = 0.36; a.swatOffset = 0     // turn about: one bats, the other ducks
            }
        case 3:                                                       // the scuffle
            if cross(0.5) || cross(1.3) { (chance(0.5) ? a : b).stars(1) }
            if cross(0.8) { a.hopV = 110 * s / 4 }
            if cross(1.1) { b.hopV = 110 * s / 4 }
            if stageT > stageLen {
                stage = 4; stageT = 0
                b.join(.hopBack, a); a.join(.crouch, b)
                b.hopV = 260 * b.s / 4
                b.leapAway(from: a, 260)                              // well clear, with room for another pounce
                if b.leapV == 0 && !a.inPlace {                       // a wall behind it: the other one springs back instead
                    a.join(.hopBack, b); a.hopV = 260 * a.s / 4; a.leapAway(from: b, 260)
                }
            }
        case 4:                                                       // apart again
            if stageT > 0.8 {
                legs += 1
                if legs < rounds { stage = 1; stageT = 0 } else {
                    stage = 5; stageT = 0
                    join(.pant, f); f.join(.pant, self)
                }
            }
        default:                                                      // out of breath, then calm
            if stageT > (family == .cat ? 1.4 : 2.4) {
                energy = max(0, energy - 5); f.energy = max(0, f.energy - 5)
                happiness = min(100, happiness + 6); f.happiness = min(100, f.happiness + 6)
                endSocial(.groom, .groom)
            }
        }
    }

    /// Dogs and foxes: play bow, then one runs and the other chases; caught, they swap.
    func chaseScene(_ f: Pet) {
        switch stage {
        case 1:                                                       // both bow
            if cross(0.45) { f.join(.bow, self); f.world.synth.play(f.species.vocal.sound) }
            if stageT > 1.3 { startLeg(f) }
        case 2:                                                       // running
            let (runner, chaser) = legs % 2 == 0 ? (self, f) : (f, self)
            if stageT > 3 { runner.socialSpeed = 105 }                // lets itself get caught
            let cornered = runner.socialGoal == nil && runner.grounded       // out of room: it turns to face the music
            if cornered { runner.facing = chaser.x > runner.x ? 1 : -1 }
            let touch = chaser.noseReach + (cornered ? runner.noseReach : runner.rumpReach) + 2 * world.scale
            if (abs(runner.x - chaser.x) < touch && stageT > 0.6 && runner.grounded) || stageT > 7 {     // nose reaches tail: tagged
                stage = 3; stageT = 0
                runner.spawnBang()
                world.synth.play(chaser.species.vocal.sound)
                runner.join(.hopBack, chaser); chaser.join(.greet, runner)
                if !runner.inPlace {                                  // springs on out of reach and lands turned round
                    runner.hopV = 230 * runner.s / 4
                    if !cornered { runner.leapAway(from: chaser, 220) }
                }
            }
        case 3:                                                       // tagged: face to face, a quick bow, then swap
            let (runner, chaser) = legs % 2 == 0 ? (self, f) : (f, self)
            if stageT > 0.2 && runner.grounded && runner.social == .hopBack {
                runner.facing = chaser.x > runner.x ? 1 : -1
                if legs + 1 < rounds { chaser.join(.bow, runner); runner.join(.greet, chaser) }
            }
            if stageT > (legs + 1 < rounds ? 1.15 : 0.7) {
                legs += 1
                if legs < rounds { startLeg(f) } else {
                    stage = 4; stageT = 0
                    join(.pant, f); f.join(.pant, self)
                }
            }
        default:
            if cross(0.3) || cross(1.3) { spawnDrop(); f.spawnDrop() }
            if stageT > 2.4 {
                energy = max(0, energy - 6); f.energy = max(0, f.energy - 6)
                happiness = min(100, happiness + 7); f.happiness = min(100, f.happiness + 7)
                endSocial(.sit, .sit)
            }
        }
    }

    func startLeg(_ f: Pet) {
        stage = 2; stageT = 0
        let (runner, chaser) = legs % 2 == 0 ? (self, f) : (f, self)
        runner.join(.flee, chaser); chaser.join(.chase, runner)
        runner.runOff(from: chaser, 160)
        if let g = runner.socialGoal, (g - runner.x) * (chaser.x - runner.x) > 0 {      // the only way out is past it: up and over
            runner.hopV = 500 * runner.s / 4
            runner.leapV = (g > runner.x ? 1 : -1) * (abs(chaser.x - runner.x) + chaser.noseReach + runner.noseReach) / 0.66
        }
        chaser.socialSpeed = 195
    }

    /// A cat and a dog: a careful sniff. Fine, a boop. Not fine: a hiss, the dog backs off, the cat calms down
    /// with a slow blink and the dog comes back in for a boop.
    func waryScene(_ f: Pet, hiss: Bool) {
        let cat = family == .cat ? self : f, dog = cat === self ? f : self
        switch stage {
        case 1:
            if stageT > 1.6 {
                if hiss {
                    stage = 10; stageT = 0
                    cat.join(.hiss, dog); dog.join(.startled, cat)
                    world.synth.play(cat.species.alarm); cat.say([cat.species == .redPanda ? "HUFF!" : "HSSS!"], 1.2)     // a red panda's huff
                    if !dog.inPlace { dog.hopV = 210 * s / 4; dog.leapAway(from: cat, 130) }          // springs back
                    dog.spawnBang()
                } else { enter(.wary, f, 2) }
            }
        case 2: boopScene(f)
        case 10:
            if cross(0.45) { dog.join(.backOff, cat) }
            if stageT > 1.9 { stage = 11; stageT = 0; cat.join(.blink, dog); dog.join(.confused, cat) }
        case 11:
            if stageT > 1.8 {
                stage = 12; stageT = 0
                cat.join(.greet, dog); dog.join(.approach, cat)
                dog.head(to: cat, gap: dog.noseReach + cat.noseReach - s, 24)
            }
        case 12:
            if dog.socialGoal == nil || stageT > 5 { dog.socialGoal = nil; dog.faceEach(cat); enter(.hiss, f, 13) }
        default:
            boopScene(f)                                              // made up
        }
    }

    /// A cat and a rat. Stalking (plot 0, or 3 when they've just spotted each other): the cat crouches with a bum
    /// wiggle and pounces, the rat leaps with a squeak and bolts, the cat gives chase but the rat's quicker; the cat
    /// sits down and washes as if it meant that, and the rat stands up to peek back, sometimes sneaking back to boop
    /// the cat's nose while it isn't looking. Teasing (plot 2): the rat creeps up and boops the cat, the cat jumps,
    /// then chases it. Friends (plot 1): a boop, then the cat washes the rat's head while it leans in, blushing.
    func mouseScene(_ f: Pet) {
        let cat = family == .cat ? self : f, rat = cat === self ? f : self
        switch stage {
        case 1 where plot == 1:                                       // friends: the boop, then the cat washes it
            if cross(0.6) { hearts(1); f.hearts(1) }
            if stageT > 1.4 {
                stage = 20; stageT = 0
                cat.faceEach(rat)                                     // turned to it, to wash its head
                cat.join(.groom, rat); rat.join(.groomed, cat); world.synth.play(cat.purr)
            }
        case 20:
            if cross(1.0) || cross(2.3) { rat.hearts(1) }
            if cross(1.6) { rat.say([rat.species.vocal.word + "!"], 1) }
            if stageT > 3.4 {
                happiness = min(100, happiness + 6); f.happiness = min(100, f.happiness + 6)
                endBoth(cat: .lie, rat: .groom)
            }
        case 1 where plot == 2:                                       // the rat sniffs the cat's nose... and boops it
            if cross(1.1) { rat.join(.boop, cat); rat.say([rat.species.vocal.word + "!"], 0.8) }
            if stageT > 1.5 {
                stage = 2; stageT = 0
                cat.join(.startled, rat); cat.spawnBang(); cat.say(["MRRP?!"], 1.1); world.synth.play(cat.mrrp)
                if !cat.inPlace { cat.hopV = 230 * s / 4; cat.leapAway(from: rat, 60) }
                rat.join(.startled, cat); rat.say([["HEHE!", "TEE-HEE!"].randomElement()!], 1)
                if !rat.inPlace { rat.hopV = 160 * s / 4; rat.leapAway(from: cat, 90) }
            }
        case 2 where plot == 2:                                       // a beat, then it's on
            if stageT > 0.55 && cat.grounded { startMouseChase(cat, rat) }
        case 1:                                                       // stalking: the wind-up
            if plot == 0 && cross(stageLen * 0.6) { rat.join(.listen, cat); rat.say(["?"], 0.8) }   // ears up: uh oh
            if stageT > stageLen {
                stage = 2; stageT = 0
                cat.faceEach(rat)
                cat.join(.pounce, rat)
                // it lands a whisker short: the rat's already leapt back out of the way
                let travel = max(0, abs(rat.x - cat.x) - (cat.noseReach + rat.noseReach + 10 * s))
                if !cat.inPlace { cat.hopV = 330 * s / 4; cat.leapV = CGFloat(cat.facing) * travel / 0.44 } else { cat.hopV = 200 * s / 4 }
                world.synth.play(cat.mrrp); if chance(0.5) { cat.say(["MRRP!"], 1) }
                rat.join(.startled, cat); rat.spawnBang(); rat.say([["EEK!", "SQUEAK!", "EEP!"].randomElement()!], 1.1)
                world.synth.play("squeak")
                if !rat.inPlace { rat.hopV = 240 * s / 4; rat.leapAway(from: cat, 120) }
            }
        case 2:                                                       // the cat lands where the rat just was
            if cat.grounded && stageT > 0.2 { cat.leapV = 0; startMouseChase(cat, rat) }
        case 3:                                                       // the chase: the rat's quicker
            if cat.socialSpeed < 200 && abs(rat.x - cat.x) < 16 * s { cat.socialSpeed = 90 }   // nearly! it lets it go
            if stageT > stageLen || abs(rat.x - cat.x) > 120 * s || (rat.socialGoal == nil && stageT > 1) {
                stage = 4; stageT = 0
                cat.join(.snub, rat)                                  // sits down and washes: it meant to do that
                cat.say([["...", "HMPH.", "MEH."].randomElement()!], 1.2)
            }
        case 4:                                                       // safe: up on its hind legs, peeking back
            if rat.social == .flee && (rat.socialGoal == nil || stageT > 1.2) {
                rat.join(.peek, cat); world.synth.play("squeak")
            }
            if stageT > 2.6 {
                if chance(0.45) && !rat.inPlace {                     // the cheek of it: it sneaks back
                    stage = 5; stageT = 0
                    rat.join(.approach, cat)
                    rat.head(to: cat, gap: rat.noseReach + cat.noseReach + 2 * s, 34)
                } else {
                    happiness = min(100, happiness + 5); f.happiness = min(100, f.happiness + 5)
                    energy = max(0, energy - 4); f.energy = max(0, f.energy - 4)
                    endBoth(cat: .groom, rat: .rear)
                }
            }
        case 5:                                                       // creeping up behind the washing cat
            if rat.socialGoal == nil || stageT > 6 {
                rat.socialGoal = nil
                stage = 6; stageT = 0
                rat.facing = cat.x > rat.x ? 1 : -1
                rat.join(.boop, cat)
                cat.join(.startled, rat); cat.spawnBang(); cat.say(["MRRP?!"], 1.1); world.synth.play(cat.mrrp)
                if !cat.inPlace { cat.hopV = 200 * s / 4; cat.leapAway(from: rat, 60) }
            }
        case 6:                                                       // the cat turns round... and gives it a slow blink
            if stageT > 0.7 && cat.social == .startled && cat.grounded {
                cat.faceEach(rat); cat.join(.blink, rat); rat.join(.proud, cat)
            }
            if cross(1.6) { cat.hearts(1); rat.hearts(1) }
            if stageT > 3 {
                happiness = min(100, happiness + 7); f.happiness = min(100, f.happiness + 7)
                endBoth(cat: .sit, rat: .sit)
            }
        default: endSocial()
        }
    }

    /// The rat and the sheep: a boop, then the rat scrambles up and sits on the sheep's head among its curly bangs.
    /// The sheep holds very still and looks very pleased (sometimes it takes the rat for a slow little stroll), the
    /// rat sits up for a look around from up there, then hops down in front of it.
    func rideScene(_ f: Pet) {
        let sheep = species == .sheep ? self : f, rat = sheep === self ? f : self
        switch stage {
        case 1:                                                       // the boop (or straight up, when it's hiding)
            if stageT > (plot == 1 ? 0.1 : 1.1) {
                stage = 2; stageT = 0
                sheep.join(.carry, rat); rat.join(.ride, sheep)
                rat.riding = sheep; rat.rideHop = 0; rat.rideStart = rat.x
                rat.facing = sheep.x > rat.x ? 1 : -1
                rat.panel.orderFrontRegardless()                     // drawn in front of the sheep
                world.synth.play("squeak"); rat.say([plot == 1 ? "HIDE ME!" : "HUP!"], 0.8)
            }
        case 2:                                                       // scrambling up
            if sheep.hatPlay == nil && (sheep.outfit.hat != .none || world.partyClock.hats) {
                sheep.hatPlay = .on                                   // its hat's in the way: that's coming off
                // it lands in front of the sheep, so that has to be the side with room on the screen
                let room = sheep.x + CGFloat(sheep.facing) * 24 * sheep.s
                if sheep.floorClamp(room) != room { sheep.facing = -sheep.facing }
            }
            rat.rideHop = min(1, stageT / 0.5)
            if stageT >= 0.5 {
                stage = 3; stageT = 0; stageLen = plot == 1 ? rnd(12, 16) : rnd(8, 12)
                rat.facing = sheep.facing
                if sheep.hatPlay != nil {                             // first that hat has to go (see below)
                    world.synth.play("squeak"); rat.say(["HNNG!"], 0.9)
                } else if plot == 1 {                                        // safe up there; the sheep doesn't mind a bit
                    world.synth.play("baa"); sheep.say(["BAA?"], 1.2)
                } else {
                    sheep.hearts(1); rat.hearts(1)
                    world.synth.play("baa"); sheep.say(["BAA~"], 1.2)
                }
            }
        case 3:                                                       // up there
            if sheep.socialGoal == nil { rat.facing = sheep.facing }
            if sheep.hatPlay != nil {
                sheep.hatPlay = .off(stageT)
                if cross(HatPlay.over) { world.synth.play("squeak"); sheep.say(["BAA?!"], 1); sheep.spawnBang() }
                if cross(HatPlay.down) { world.synth.play("poof"); rat.say([plot == 1 ? "HIDE ME!" : "HEHE!"], 1.1) }
            }
            if cross(2.0) || cross(6.5) { sheep.hearts(1); rat.hearts(1) }
            if cross(3.2) && plot == 0 && sheep.hatPlay == nil && !sheep.inPlace && chance(0.6) {          // a slow stroll, carrying it like a little hat
                let dir: CGFloat = Bool.random() ? 1 : -1
                var goal = sheep.floorClamp(sheep.x + dir * CGFloat(rnd(35, 70)) * s)
                if abs(goal - sheep.x) < 15 * s { goal = sheep.floorClamp(sheep.x - dir * CGFloat(rnd(35, 70)) * s) }
                sheep.socialGoal = goal; sheep.socialSpeed = 14
                rat.facing = goal > sheep.x ? 1 : -1
            }
            if cross(4.6) {
                rat.say([plot == 1 ? ["SAFE!", "PHEW!", "CAN'T GET ME!"].randomElement()! : ["WHEE!", "TALL!", "HI UP HERE!"].randomElement()!], 1.2)
                world.synth.play("squeak")
            }
            if stageT > stageLen && sheep.socialGoal == nil {
                stage = 4; stageT = 0
                // in front of it; with its hat on the floor there, behind it (or right past the hat, when there's no room)
                let hat = sheep.hatPlay != nil
                let side: CGFloat = CGFloat(hat ? -sheep.facing : sheep.facing)
                let gap = sheep.bodyHalf + rat.bodyHalf + 6 * s
                var land = rat.floorClamp(sheep.x + side * gap)
                if abs(land - sheep.x) < sheep.bodyHalf { land = rat.floorClamp(sheep.x - side * (hat ? gap + 20 * sheep.s : gap)) }
                rat.rideStart = land
                rat.facing = land > sheep.x ? 1 : -1
                world.synth.play("squeak")
            }
        case 4:                                                       // hops down in front
            rat.rideHop = max(0, 1 - stageT / 0.45)
            if stageT >= 0.45 {
                rat.riding = nil; rat.rideHop = 0; rat.hopY = 0; rat.hopV = 0; rat.x = rat.rideStart
                rat.facing = sheep.x > rat.x ? 1 : -1
                rat.hearts(1); sheep.hearts(1)
                happiness = min(100, happiness + 7); f.happiness = min(100, f.happiness + 7)
                if sheep.hatPlay != nil {
                    stage = 5; stageT = 0; sheep.hatPlay = .back(0)
                    rat.join(.listen, sheep)                          // watching
                } else if self === sheep { endSocial(.sit, .groom) } else { endSocial(.groom, .sit) }
            }
        case 5:                                                       // the sheep munches on its hat and throws it back on
            sheep.hatPlay = .back(stageT)
            if cross(HatPlay.munch) { sheep.say(["MUNCH MUNCH"], 1.6) }
            if cross(HatPlay.munch + 0.1) || cross(HatPlay.munch + 0.7) || cross(HatPlay.munch + 1.3) { world.synth.play("chomp") }
            if cross(HatPlay.fling) { world.synth.play("boing") }
            if cross(HatPlay.land) { world.synth.play("pop") }
            if cross(HatPlay.land + 0.25) { world.synth.play("baa"); sheep.say(["TA-BAA!"], 1.2); sheep.hearts(2); rat.hearts(1) }
            if stageT > HatPlay.done { if self === sheep { endSocial(.sit, .groom) } else { endSocial(.groom, .sit) } }
        default: endSocial()
        }
    }

    /// Riding on another pet's head: follows it about (the hop up and down is an arc between the floor and its head).
    func ride(on h: Pet) {
        // right down in the wool, never perched on its hat (it starts out behind that, and shoves it off)
        let back = perchedOn == .back && social != .ride
        let behind = social == .ride ? CGFloat(h.hatPlay?.pipBack ?? 0) * CGFloat(h.facing) : 0
        let wool = back && h.species == .sheep, cat = wool && family == .cat
        let topX = cat ? h.x - CGFloat(h.facing) * 6 * h.s : back ? h.backX : h.x + (CGFloat(h.head.x - cx) - behind) * h.s
        // on a fleece it sinks in, a touch too far at first and then back up; its lower half's in the wool (`tuckIntoWool`)
        let settle = CGFloat(clamp(landedUp / 0.35, 0, 1)), sunk = (cat ? 4 : 2) * settle + (settle < 1 ? 2 * sin(.pi * settle) : 0)
        let topY = back ? h.backTop - s - (wool ? sunk.rounded() * h.s : 0) : (CGFloat(chh - 1 - h.head.y) - 2) * h.s          // nestled into the bangs a little
        let k = CGFloat(rideHop)
        x = rideStart + (topX - rideStart) * k
        y = h.y
        hopY = topY * k + rideFrom * (1 - k) + sin(.pi * k) * 10 * s
        hopV = 0; leapV = 0; edge = 0
    }

    /// Sat on Puff's back: whatever of it is down in the fleece doesn't show, so the wool comes up round it in soft tufts
    /// (and its head's behind Puff's curls, not stuck on top of them).
    func tuckIntoWool(_ c: inout Canvas) {
        guard let h = riding, h.species == .sheep, perchedOn == .back, social != .ride, rideHop >= 1 else { return }
        let fleece = h.canvas, tufts = [1, 2, 2, 1, 2, 3, 3, 2]
        for col in 0..<c.w {
            let hc = h.cx + Int(((x + CGFloat(col - cx) * s - h.x) / h.s).rounded())
            guard hc >= 0, hc < fleece.w else { continue }
            var top = fleece.h - 8                                     // up the fleece from its middle to the top of it here
            guard fleece.px[top * fleece.w + hc] != 0 else { continue }
            while top > 0 && fleece.px[(top - 1) * fleece.w + hc] != 0 { top -= 1 }
            let deep = (hc - h.cx) * h.facing > -3 ? 1 : tufts[hc % tufts.count]              // its curls stay whole
            let line = h.hopY + CGFloat(fleece.h - 1 - top - deep) * h.s
            for row in 0..<c.h where hopY + CGFloat(c.h - 1 - row) * s <= line + 0.5 { c.px[row * c.w + col] = 0 }
        }
    }

    func startMouseChase(_ cat: Pet, _ rat: Pet) {
        stage = 3; stageT = 0; stageLen = rnd(1.8, 2.8)
        rat.join(.flee, cat); rat.runOff(from: cat, 300)              // (it's small: quick little legs)
        cat.join(.chase, rat); cat.socialSpeed = 150
    }

    /// Ends a cat-and-rat moment with each doing its own thing next, and a good while before the next hunt
    /// (otherwise the rat spots the cat right away and they'd go round again and again).
    func endBoth(cat c: IdleAct, rat r: IdleAct) {
        let rat = family == .rodent ? self : pal
        if family == .cat { endSocial(c, r) } else { endSocial(r, c) }
        if let rat {
            rat.nextCatCheck = t + rnd(45, 80)
            for q in [self, rat] { q.nextSocial = max(q.nextSocial, t + rnd(45, 80)) }   // nor straight off to play again
        }
    }

    /// A startled hop backwards, away from the other pet (not when there's no floor left behind it).
    func leapAway(from o: Pet, _ speed: CGFloat) {
        let away: CGFloat = x >= o.x ? 1 : -1
        let land = x + away * speed * s / 4 * 0.5
        if floorClamp(land) == land { leapV = away * speed * s / 4 }
    }

    /// A dog play-bows at a cat. The cat is not impressed: it turns its back and washes.
    func snubScene(_ f: Pet) {
        switch stage {
        case 1:
            if stageT > 1.5 { enter(.snub, f, 2) }
        default:
            if cross(0.6) { join(.confused, f) }
            if cross(0.8) { spawn(.question, Double(head.x), Double(head.y) - 3, vy: -2, life: 1.2) }
            if stageT > 2.8 { endSocial(.sit, .groom) }
        }
    }

    /// The goose honks with its head down and wings out; the other one jumps and scurries off, the goose chases a few
    /// steps and stands tall. Two geese just honk at each other.
    func honkScene(_ f: Pet) {
        if species == .goose && f.species == .goose { honkDuet(f); return }
        let goose = species == .goose ? self : f, other = goose === self ? f : self
        switch stage {
        case 1:
            if stageT < lastDT + 0.001 {
                goose.join(.honk, other); other.join(.greet, goose)
                world.synth.play("honk"); goose.say(["HONK!"], 1.2)
            }
            if cross(0.22) {
                other.join(.startled, goose); other.spawnBang()
                if !other.inPlace && other.family != .turtle { other.hopV = 250 * s / 4; other.leapAway(from: goose, 70) }      // a turtle just pulls in
                world.synth.play(other.species.vocal.sound)
                other.say([other.family == .cat ? other.eek : other.species == .sheep ? "BAA!" : other.species == .giraffe ? "HMPF!" : other.family == .dog ? "YIP!" : "SQUAWK!"], 1)
            }
            if cross(0.55) { world.synth.play("honk") }
            if stageT > 0.8 {
                stage = 2; stageT = 0
                other.join(.scurry, goose)
                other.runOff(from: goose, 210)
                other.socialGoal = other.floorClamp(other.x + (other.x >= goose.x ? 1 : -1) * rnd(170, 260))
                if abs(other.socialGoal! - other.x) < 60 || other.family == .turtle { other.socialGoal = nil }   // cornered (or a turtle): it stays put
                let dir: CGFloat = other.x >= goose.x ? 1 : -1
                goose.socialGoal = goose.floorClamp(goose.x + dir * 70 * s / 4); goose.socialSpeed = 90; goose.socialRun = false
            }
        case 2:
            if cross(0.6) { world.synth.play("honk") }
            if (other.socialGoal == nil && stageT > 0.8) || stageT > 2.6 {
                stage = 3; stageT = 0
                other.socialGoal = nil
                goose.join(.proud, other)
            }
        default:
            if cross(0.3) { other.spawnDrop() }
            if stageT > 1.8 { endSocial(goose === self ? .preen : .look, goose === self ? .look : .preen) }
        }
    }

    func honkDuet(_ f: Pet) {
        switch stage {
        case 1:
            if stageT < lastDT + 0.001 { join(.honk, f); f.join(.listen, self); world.synth.play("honk"); say(["HONK!"], 1) }
            if stageT > 1.0 { stage = 2; stageT = 0; f.join(.honk, self); join(.listen, f); world.synth.play("honk"); f.say(["HONK HONK!"], 1.1) }
        case 2:
            if stageT > 1.1 { stage = 3; stageT = 0; join(.honk, f); f.join(.honk, self); world.synth.play("honk") }
        default:
            if cross(0.4) { world.synth.play("honk") }
            if stageT > 1.0 { endSocial(.preen, .preen) }
        }
    }

    /// The parrot says the other pet's word in its voice; the other one stares, answers, and gets copied again.
    func mimicScene(_ f: Pet) {
        let parrot = species == .parrot ? self : f, other = parrot === self ? f : self
        let both = species == .parrot && f.species == .parrot
        let word = both ? "HELLO" : other.species.vocal.word
        let sound = other.species.vocal.sound
        switch stage {
        case 1:
            if stageT < lastDT + 0.001 {
                parrot.join(.mimic, other); other.join(.listen, parrot)
                parrot.say(["\(word)!"], 1.2); world.synth.play(sound)
            }
            if cross(0.6) && !both { other.spawn(.question, Double(other.head.x), Double(other.head.y) - 3, vy: -2, life: 1) }
            if stageT > 1.3 {
                stage = 2; stageT = 0
                if both { other.join(.mimic, parrot) } else { other.join(.speak, parrot) }
                parrot.join(.listen, other)
                other.say([both ? "HELLO!" : "\(word)?"], 1.1); world.synth.play(sound)
            }
        case 2:
            if stageT > 1.1 {
                stage = 3; stageT = 0
                parrot.join(.mimic, other)
                if both { other.join(.mimic, parrot) }
                else { other.join(.listen, parrot) }
                parrot.say([both ? "PRETTY BIRD!" : "\(word)? \(word)?"], 1.4); world.synth.play(sound)
            }
        default:
            if cross(0.45) { world.synth.play(sound) }
            if cross(0.7) { other.hearts(1); parrot.hearts(1) }
            if stageT > 1.5 {
                happiness = min(100, happiness + 4); f.happiness = min(100, f.happiness + 4)
                endSocial()
            }
        }
    }

    // MARK: Poses

    func socialPose(_ p: inout Pose) {
        socialLook(&p)
        if species == .sheep, let play = hatPlay { p.puffWithHat(play) }
        if social == .ride, rideHop >= 1, case .off(let at)? = riding?.hatPlay { p.shoveHat(at) }
        if family == .bat && hopY > 1 && riding == nil && p.stance != .leap { p.stance = .fly }      // still on the wing
    }

    private func socialLook(_ p: inout Pose) {
        let k = max(0, socialT), t = self.t + danceShift          // on its own clock: two tails never wag as one
        let flap = Int(t / 0.125) % 2 == 0
        let dog = family == .dog, bird = isBird
        if moving {                                       // walking or running: the walk cycle, with the right face
            switch social {
            case .flee, .scurry: p.eyes = .wide; p.tailUp = social == .flee; p.earsFlat = social == .scurry
                if bird { p.arm = flap ? .raised : .rest }
            case .chase: p.eyes = .happy; p.tailUp = true
            case .rub: p.eyes = .closed; p.tailUp = true; p.headDX = 1; p.headDY = 1; p.blush = true
            case .backOff: p.earsFlat = true; p.eyes = .sad; p.tailUp = false; if dog { p.mouth = .closed }
            case .honk: p.arm = flap ? .raised : .rest; p.mouth = Int(t / 0.16) % 2 == 0 ? .open : .closed; p.eyes = .angry
                if species == .goose { p.headDX = 4; p.headDY = 5 }
            default: break
            }
            if dog && social != .backOff { p.mouth = .tongue }
            if running && [.chase, .flee].contains(social) && (family == .cat || species == .dalmatian || species == .fox) {
                // flat out: a gallop, stretched right out in the air, then legs gathered under it
                let beat = (walkT / 0.34).truncatingRemainder(dividingBy: 1)
                if beat < 0.5 { p.stance = .leap; p.hop = beat > 0.12 && beat < 0.4 ? 2 : 1 }
            }
            return
        }
        switch social {
        case .act:
            idlePose(&p)
            if family == .cat, let h = riding, h.species == .sheep, perchedOn == .back {
                if climbing != 0 { p.stance = .leap; p.eyes = .open; p.tailUp = true; p.mouth = .closed }
                else {
                    p.stance = .lie; p.nest = true; p.tailUp = false; p.bob = 0; p.arm = .rest
                    if act == .knead { p.headDY = p.knead == 1 ? 0 : 1; p.eyes = actT < 0.6 ? .open : .half }
                    else { p.eyes = actT > 1.2 ? .closed : .half; p.blush = true; p.headDY = actT > 1.2 ? 2 : 1 }      // dozing off, chin down
                }
            }
        case .trail:
            if bird { break }
            p.stance = .stand; p.tailUp = true; if dog { p.mouth = .tongue; p.wag(t, species) }
        case .wiggle:                                      // low, eyes wide, bum going: about to spring
            p.stance = .crouch; p.eyes = .wide; p.tailUp = true; p.tail = t * 3; if dog { p.wag(t, species, 0.8) }; p.earsFlat = family == .cat
            p.wiggle = Int(t / 0.13) % 2 == 0 ? 1 : -1
        case .stare:                                       // not blinking. Not blinking
            p.stance = .sit; p.eyes = .wide; p.tailUp = false; p.bob = 0
        case .chatter:                                     // a cat's teeth going at something it can't reach
            p.stance = .sit; p.eyes = .up; p.tailUp = false; p.tail = t * 4; p.mouth = Int(k / 0.09) % 2 == 0 ? .open : .closed
        case .reel:                                        // dizzy: its head goes on round by itself
            p.stance = .sit; p.eyes = .half; p.tailUp = false
            p.headDX = Int((1.5 * cos(k * 6)).rounded()); p.headDY = Int((sin(k * 6)).rounded())
        case .agape:                                       // jaws wide open, held there
            p.stance = .stand; p.mouth = .open; p.eyes = k > 0.6 && k < 1.1 ? .closed : .happy; p.chomp = true; p.tailUp = true
            if dog { p.wag(t, species, 0.5); p.earsFlat = true }
        case .slurp:                                       // big licks
            let lick = Int(k / 0.36) % 2 == 0
            p.stance = .stand; p.eyes = .happy; p.tailUp = true; p.tail = t * 3; if dog { p.wag(t, species) }; p.mouth = lick ? .tongue : .closed
            p.headDX = 1; p.headDY = lick ? 0 : 1
        case .longLick:                                    // the giraffe's long tongue, from all the way down there
            let lick = Int(k / 0.4) % 2 == 0
            p.stance = .stand; p.headDX = 8; p.headDY = lick ? 8 : 9; p.eyes = .happy; p.mouth = lick ? .tongue : .closed; p.arm = lick ? .lick : .rest
        case .dab:                                         // a careful little pat, paw low
            p.stance = .sit; p.eyes = .wide; p.tailUp = true; p.tail = t * 4; p.arm = k > 0.3 && Int(k / 0.3) % 2 == 1 ? .forward : .rest
        case .invite:                                      // a red panda asking to wrestle: up on its hind legs, arms by its ears
            p.stance = .upright; p.arm = .raised; p.phase = t * 5; p.eyes = .happy; p.tailUp = false
            p.headDX = Int(k / 0.25) % 2 == 0 ? 0 : 1
        case .nibble:                                      // sat up with a leaf in its paws
            p.stance = .sit; p.arm = .toMouth; p.eyes = Int(k / 1.3) % 3 == 2 ? .open : .happy; p.mouth = Int(k / 0.16) % 2 == 0 ? .open : .closed; p.tailUp = false
        case .munch:                                       // a try at grazing
            p.headDY = 1; p.mouth = Int(k / 0.2) % 2 == 0 ? .open : .closed; p.eyes = k > 1.2 ? .wide : .happy; p.chomp = true
        case .headDown:                                    // forehead first
            p.stance = .stand; p.tilt = -0.22; p.planted = true; p.eyes = .happy; p.mouth = .closed; p.blush = true
        case .stamp:                                       // stands its ground and stamps
            p.stance = .stand; p.eyes = .wide; p.mouth = k < 0.4 ? .open : .closed; p.earsFlat = true; p.hop = k.truncatingRemainder(dividingBy: 0.5) < 0.1 ? 1 : 0
        case .stalkEye:                                    // a sheepdog giving a sheep the eye: low, still, tail down
            p.stance = .crouch; p.eyes = .wide; p.tailUp = false; p.tail = 0; p.mouth = .closed
        case .lean:                                        // necks side by side, a slow push each way
            let push = sin((t + swatOffset) * 1.8)
            p.stance = .stand; p.headDX = 2 + Int((1.5 * push).rounded()); p.eyes = .happy; p.mouth = .closed; p.blush = true
        case .greet, .approach:
            if bird { break }
            p.stance = dog ? .stand : .sit; p.tailUp = true
            if dog { p.wag(t, species); p.mouth = .tongue }
        case .boop:
            let shut = k > 0.3 && k < 0.95
            p.eyes = shut ? .closed : .happy
            if species == .giraffe { p.stance = .stand; p.headDX = 8; p.headDY = 9; p.mouth = .closed }      // all the way down on its long neck
            else if species == .goose { p.headDX = 4; p.headDY = 9 }            // bends its long neck down to the other's nose
            else if bird { p.headDX = 2; p.headDY = 2 } else { p.stance = .stand; p.headDX = 1; p.tailUp = true; if dog { p.mouth = .closed; p.wag(t, species, 0.7) } }
        case .rub:
            p.stance = .stand; p.eyes = .closed; p.tailUp = true; p.headDX = 1; p.headDY = 1; p.blush = true
        case .sniff:
            p.stance = .stand; p.headDX = 1; p.headDY = 2; p.eyes = .half; p.mouth = .closed; p.tail = t * 5
            if species == .giraffe { p.headDX = 8; p.headDY = 10 + Int(t / 0.3) % 2 }
        case .wag:
            p.stance = .stand; p.eyes = .happy; p.tailUp = true
            if dog { p.wag(t, species); p.mouth = .tongue }
        case .groom:
            let lick = Int(k / 0.36) % 2 == 0
            p.stance = .sit; p.tailUp = false; p.eyes = .closed
            p.headDX = lick ? 1 : 0; p.headDY = lick ? 1 : 0; p.mouth = lick ? .tongue : .closed
            if family == .rodent { p.arm = .lick; p.headDX = 0; p.headDY = 0 }        // scrubbing its face with both paws
        case .groomed:
            p.stance = .sit; p.eyes = .happy; p.blush = true; p.tailUp = true; p.tail = t * 2; p.headDY = 1
        case .crouch where species == .redPanda && wiggling:
            // red pandas square up to play the way they square up to fight: up on the hind legs, forelimbs high
            p.stance = .upright; p.arm = .raised; p.phase = t * 9; p.eyes = .wide; p.tailUp = true
        case .crouch:
            p.stance = .crouch; p.eyes = .wide; p.tailUp = true; p.tail = t * 3; if dog { p.wag(t, species, 0.8) }; p.earsFlat = family == .cat
            if wiggling { p.wiggle = Int(t / 0.13) % 2 == 0 ? 1 : -1 }
            if dog { p.mouth = .tongue }
        case .pounce:
            p.stance = hopY > 0 ? .leap : .crouch; p.eyes = .wide; p.mouth = .open; p.earsFlat = family == .cat
            if hopY > 0 { p.tilt = clamp(Double(hopV / s) / 200, -0.35, 0.45) }          // nose up on the way up, paws first on the way down
        case .swat where species == .giraffe:              // giraffes spar with their necks: a big gentle swing
            let swing = sin((t + swatOffset) * 5)
            p.stance = .stand; p.headDX = Int((5 + 4 * swing).rounded()); p.headDY = Int((3 + 2 * swing).rounded()); p.eyes = swing > 0.5 ? .closed : .happy
        case .swat where species == .sheep:                // sheep don't box: heads down, they butt
            let hit = Int((t + swatOffset) / 0.28) % 2 == 0
            p.stance = .stand; p.tilt = -0.25; p.planted = true; p.slide = hit ? 3 : -1; p.eyes = hit ? .closed : .open
        case .swat:
            // a quick bat with a bent paw, kept at its chin (never an arm straight up), then it draws back with its eyes shut while the other one has a go
            let beat = (k + swatOffset).truncatingRemainder(dividingBy: 0.72), hit = beat < 0.2, duck = beat > 0.34 && beat < 0.58
            p.stance = .upright; p.arm = species == .redPanda ? (hit ? .raised : .forward) : hit ? .toMouth : .forward; p.lean = duck ? -1 : 0
            p.eyes = duck ? .closed : .wide; p.mouth = hit ? .open : .closed; p.headDX = hit ? 1 : 0
            p.earsFlat = family == .cat; p.tailUp = true; p.tail = t * (family == .rodent ? 2 : 4)
        case .hopBack:
            p.stance = hopY > 0 ? .leap : .stand; p.eyes = .wide; p.tailUp = true
            if dog { p.mouth = .tongue }
        case .bow where family == .rodent:                 // a rat asks to play up on its hind legs, bright-eyed
            p.stance = .upright; p.eyes = .happy; p.tailUp = true; p.tail = t * 3
        case .bow where species == .giraffe:               // legs apart, head right down, up again
            p.stance = k < 0.7 ? .eat : .stand; p.eyes = .happy; p.mouth = .closed
        case .bow where dog && species != .sheep:          // a real play bow: chest right down, rump up, tail going
            p.stance = .stretch; p.tailUp = true; p.wag(t, species); p.eyes = .happy; p.mouth = k < 0.35 ? .open : .tongue
        case .bow where species == .sheep:                 // lambs ask with a springy little bounce on the spot
            p.stance = .stand; p.eyes = .happy; p.hop = Int((abs(sin(k * 9)) * 3).rounded())
        case .bow:
            p.stance = .crouch; p.tailUp = true; p.tail = t * 3; if dog { p.wag(t, species) }; p.eyes = .happy; p.mouth = dog ? .tongue : .open
            if k < 0.35 { p.mouth = .open }
        case .chase, .flee:
            p.stance = .stand; p.eyes = .happy; p.tailUp = true; if dog { p.mouth = .tongue }
        case .tagged:
            p.stance = .squash; p.eyes = .happy; p.mouth = .open
        case .pant:
            p.stance = .sit; p.eyes = .happy; p.bob = 0; p.tailUp = true; p.tail = t * 3
            p.mouth = Int(t / 0.2) % 2 == 0 ? (dog ? .tongue : .open) : .closed
        case .honk:
            p.mouth = Int(t / 0.16) % 2 == 0 ? .open : .closed; p.eyes = .angry; p.arm = flap ? .raised : .rest
            if species == .goose { p.headDX = 6; p.headDY = 8 } else { p.headDX = 2; p.headDY = 2 }
        case .proud:
            p.headDY = -3; p.eyes = k < 1.0 ? .closed : .open
            p.arm = k < 0.9 && Int(k / 0.2) % 2 == 0 ? .raised : .rest
            p.mouth = k < 0.4 ? .open : .closed
        case .startled where species == .redPanda:
            p.stance = .upright; p.arm = .raised; p.phase = t * 9; p.eyes = .wide; p.mouth = .open; p.tailUp = true
        case .startled:
            p.eyes = .wide; p.earsFlat = true; p.mouth = .open
            if bird { p.arm = flap ? .raised : .rest } else { p.stance = hopY > 0 ? .leap : .crouch; p.tailUp = true }
        case .scurry where family == .turtle:
            p.stance = .crouch; p.eyes = .wide                // stays tucked in its shell
        case .scurry:
            p.eyes = .wide; p.earsFlat = true
            if bird { p.headDY = -1 } else { p.stance = .stand; p.tailUp = false }
            if k < 0.6 { p.mouth = .open } else if dog { p.mouth = .closed }
        case .wary:
            p.stance = .crouch; p.headDX = 1; p.eyes = .wide; p.tailUp = false; p.tail = t * 3
        case .hiss where species == .redPanda:
            // its threat display: stands up tall, forelimbs above its head, a long stare and a huff
            p.stance = .upright; p.arm = .raised; p.phase = t * 9; p.eyes = .wide; p.tailUp = true
            p.mouth = k < 0.7 ? .open : .closed
        case .hiss:
            p.stance = .stand; p.earsFlat = true; p.eyes = .angry; p.tailUp = true
            p.mouth = k < 1.1 ? .open : .closed
        case .backOff:
            p.stance = .stand; p.earsFlat = true; p.eyes = .sad; p.tailUp = false; p.mouth = .closed
        case .blink:                                       // a cat's slow blink: "we're fine"
            p.stance = .sit; p.tailUp = true
            p.eyes = k < 0.4 ? .open : k < 0.7 ? .half : k < 1.3 ? .closed : k < 1.6 ? .half : .open
        case .snub:
            let lick = Int(k / 0.35) % 2 == 0
            p.stance = .sit; p.tailUp = false; p.eyes = .closed
            p.arm = lick ? .lick : .toMouth; p.mouth = lick ? .tongue : .closed
        case .confused:
            p.stance = .sit; p.tailUp = false; p.eyes = .open; p.tail = 0
            if dog { p.mouth = .closed }
        case .mimic:
            p.mouth = k < 1.0 && Int(k / 0.12) % 2 == 0 ? .open : .closed
            p.eyes = .happy; p.blush = species == .parrot; p.bob = Int(t / 0.2) % 2
            if bird { p.arm = k < 0.8 && flap ? .raised : .rest; p.headDX = 1 } else { p.stance = .sit }
        case .listen:
            p.eyes = .wide
            if bird { p.headDY = -1 } else { p.stance = .sit; p.tailUp = true; if dog { p.mouth = .closed } }
        case .speak:
            p.mouth = k < 0.5 ? .open : .closed; p.eyes = k < 0.5 ? .open : .happy
            if bird { p.arm = k < 0.5 && flap ? .raised : .rest } else { p.stance = .sit; p.tailUp = true }     // a flutter, not a wing held up
        case .peek:
            p.stance = family == .rodent ? .upright : .sit; p.tailUp = true
            p.eyes = Int(k / 1.1) % 3 == 2 ? .closed : .wide
        case .ride:
            // up on the sheep's head: it settles in and flops down flat in the soft wool, chin on its paws, eyes shut
            // happily, now and then sitting up tall for a look round. Hiding from the cat it keeps watch instead.
            let up = rideHop >= 1, hiding = plot == 1
            let cyc = k.truncatingRemainder(dividingBy: 10)
            p.tailUp = false; p.tail = t * 1.2; p.blush = up
            if !up { p.stance = .leap; p.eyes = .wide; p.tailUp = true }
            else if k > 4.6 && k < 6.2 { p.stance = .upright; p.eyes = .open; if k < 5.4 { p.mouth = .open } }
            else if hiding { p.stance = .sit; p.eyes = Int(k / 1.4) % 3 == 2 ? .wide : .open }
            else if k < 1.2 || (cyc > 8.2 && k > 10) { p.stance = .sit; p.eyes = .happy }      // settling, then a stretch
            else { p.stance = .lie; p.eyes = Int(k / 3.1) % 4 == 3 ? .open : .happy; p.bob = 0 }
        case .carry:
            // the sheep holds very still and every so often rolls its eyes up to peek at its passenger
            p.stance = .sit; p.blush = true; p.mouth = .closed; p.bob = 0
            p.eyes = Int(k / 2.2) % 3 == 1 ? .up : .happy
        }
    }
}
