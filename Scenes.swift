// What each two pets do together: every pair of species has a little scene of its own, played by no other pair, and
// taken from how the real animals (or real pairs of friends) act with each other. `pairScene` lists them all; the few
// lines of engine above it walk both pets through a scene, one step at a time.

import Cocoa

/// Where a small pet sits on a bigger one.
enum Perch { case head, back }

/// One thing a pet does in a step of a scene. Distances are in cells: `gap` is what's left between the two noses.
enum Move {
    case keep                                       // carries on with what it was doing
    case act(IdleAct)                               // one of its own little actions, facing its friend
    case away(IdleAct)                              // the same with its back turned
    case be(Social)                                 // a look from Social.swift
    case to(Double, CGFloat, Social)                // walks up to `gap` cells away, at this speed
    case near(Double, CGFloat, IdleAct)             // the same, then one of its own actions there
    case behind(Double, CGFloat, Social)            // up to the friend's tail (which has its back turned)
    case off(CGFloat, CGFloat, IdleAct)             // walks this many cells away, then an action there
    case run(Social)                                // dashes off (over the friend, when that's the only way out)
    case chase(CGFloat)                             // after its friend, never into it
    case trail(CGFloat, CGFloat)                    // follows this many cells behind, at this speed
    case spring                                     // startled: a hop back
    case leap(CGFloat, Social)                      // straight up on the spot
    case bounce(CGFloat)                            // up and down for as long as the step lasts
    case over                                       // clean over the friend, to its other side
    case perch(Perch, IdleAct)                      // hops up onto its friend
    case down                                       // ... and off again
    case hover(CGFloat, Social)                     // the bat: beside its friend, this high up (0: on the floor)
    case above(CGFloat, Social)                     // ... right over its friend's head
    case loop(CGFloat)                              // ... round and round over it
}

/// One step of a scene: what each of the two does, for how long (it also waits until both have got where they're going).
struct Beat {
    var a: Move, b: Move, len: Double                // (a little longer than listed, never under a second: time to read it)
    var says = "", answers = ""
    var love = false, bang = false, stars = false, crumbs = false

    init(_ a: Move, _ b: Move, _ len: Double, says: String = "", answers: String = "", love: Bool = false,
         bang: Bool = false, stars: Bool = false, crumbs: Bool = false) {
        self.a = a; self.b = b; self.len = max(1, len * 1.15); self.says = says; self.answers = answers
        self.love = love; self.bang = bang; self.stars = stars; self.crumbs = crumbs
    }
}

/// What a pair does together: a scene of its own, or one of the longer games in Social.swift that only this pair plays.
enum PairPlay { case game(Game), beats([Beat]) }

extension Pet {
    // MARK: Playing a scene

    /// Starts this pair's own scene. The pet that walked over runs it, whichever of the two parts it plays.
    func playOwn(with f: Pet) {
        let first = pairScene(species, f.species), swapped = first == nil
        guard let play = first ?? pairScene(f.species, species) else { start(.boop, with: f); return }
        switch play {
        case .game(let g):
            // cat and rat: the rat sneaks up on the cat, or the cat stalks it, or they're friends today
            let wild = happiness > 45 && energy > 35 && f.energy > 35 && !inPlace && !f.inPlace
            start(g, with: f, plot: g != .mouse ? 0 : wild && chance(0.75) ? (family == .cat ? 0 : 2) : 1)
        case .beats(let b):
            beats = b
            start(.own, with: f, plot: swapped ? 1 : 0)
        }
    }

    /// The scene, step by step.
    func ownScene(_ f: Pet, _ dt: Double) {
        let (a, b) = plot == 1 ? (f, self) : (self, f)
        let i = stage - 1
        guard i < beats.count else { return endOwn(f) }
        let beat = beats[i]
        if stageT < lastDT + 0.001 {
            a.begin(beat.a, b, beat.len); b.begin(beat.b, a, beat.len)
            if !a.touches(beat.a, b, beat.b) { b.touches(beat.b, a, beat.a) }
            if !beat.says.isEmpty { a.say([beat.says], 1.3); world.synth.play(a.species.cheer) }
            if !beat.answers.isEmpty { b.say([beat.answers], 1.3); if beat.says.isEmpty { world.synth.play(b.species.cheer) } }
            if beat.bang { b.spawnBang() }
            if beat.stars { a.stars(2); b.stars(1) }
        }
        if beat.love && cross(min(0.6, beat.len / 2)) { a.hearts(1); b.hearts(1) }
        if beat.crumbs && Int(stageT / 0.5) != Int((stageT - lastDT) / 0.5) {
            a.spawn(.crumb, Double(a.head.x) + Double(a.facing) * 4, Double(a.head.y) + 4, vx: rnd(-2, 2), vy: 1, life: 0.9, g: 14)
        }
        a.carryOn(beat.a, b, dt); b.carryOn(beat.b, a, dt)
        let done = a.arrived(beat.a, b) && b.arrived(beat.b, a)
        if (stageT >= beat.len && done) || stageT > beat.len + 7 {
            for q in [a, b] { q.socialGoal = nil; q.bouncing = 0 }
            stage += 1; stageT = 0
        }
    }

    private func endOwn(_ f: Pet) {
        happiness = min(100, happiness + 6); f.happiness = min(100, f.happiness + 6)
        endSocial()
    }

    /// Takes up its part of a step.
    private func begin(_ m: Move, _ o: Pet, _ len: Double) {
        func act(_ k: IdleAct, _ s: Social = .act) { join(s, o); self.act = k; actT = 0; actDur = len }
        if case .keep = m { return }
        turnedAway = false; bouncing = 0
        let side: CGFloat = x <= o.x ? -1 : 1                           // the side of its friend it's on
        switch m {
        case .keep: break
        case .act(let k): act(k)
        case .away(let k): act(k); turnedAway = true
        case .be(let s):
            join(s, o); turnedAway = s == .wag
            if s == .hopBack && !inPlace { hopV = 230 * self.s / 4; leapAway(from: o, 200) }
        case .to(let gap, let v, let s): join(s, o); goUp(to: o, noseReach + o.noseReach + CGFloat(gap) * s4, v); if s == .pounce { spring(at: o) }
        case .near(let gap, let v, let k): act(k); goUp(to: o, noseReach + o.noseReach + CGFloat(gap) * s4, v)
        case .behind(let gap, let v, let s): join(s, o); goUp(to: o, noseReach + o.rumpReach + CGFloat(gap) * s4, v); if s == .pounce { spring(at: o) }
        case .off(let d, let v, let k):
            act(k)
            // the other way round its friend isn't an option: with no room left it stays where it is
            let g = floorClamp(x + side * d * s4)
            socialGoal = abs(g - x) < 6 ? nil : g; socialSpeed = v; socialRun = v >= 90
        case .run(let s):
            join(s, o); dashOff(from: o, 160)
        case .chase(let v): join(.chase, o); socialSpeed = v
        case .trail(_, let v): join(.trail, o); socialSpeed = v
        case .spring:
            join(.startled, o); spawnBang()
            if !inPlace && family != .bat { hopV = 230 * self.s / 4; leapAway(from: o, 130) }
        case .leap(let v, let s): join(s, o); if family != .bat { hopV = v * self.s / 4 }
        case .bounce(let v): act(.hop); bouncing = v
        case .over:
            join(.act, o); self.act = .hop; actT = 0; actDur = len
            let need = abs(o.x - x) + noseReach + o.noseReach + 4 * s4, dir: CGFloat = -side
            guard !inPlace, floorClamp(x + dir * need) == x + dir * need else { hopV = 260 * self.s / 4; break }   // no room: just a jump
            comeUpFront()
            vault(o, dir * need)
        case .perch(let where_, let k):
            act(k)
            guard !inPlace, riding == nil else { break }
            perchedOn = where_; riding = o; landedUp = 0; upFrom = x < o.x ? -1 : 1; rideHop = 0; rideStart = x; rideFrom = hopY
            hopV = 0; leapV = 0; climbing = 1
            comeUpFront()
        case .down:
            act(.stand)
            guard riding === o else { break }
            // back down the way it came up, unless there's no room left there
            func beside(_ side: CGFloat) -> CGFloat { side * (noseReach + (CGFloat(o.facing) == side ? o.noseReach + 2 * s4 : o.rumpReach + 6 * s4)) }
            var land = floorClamp(o.x + beside(upFrom))
            if abs(land - o.x) < abs(beside(upFrom)) - 1 { land = floorClamp(o.x + beside(-upFrom)) }
            rideStart = land; rideFrom = hover * self.s; climbing = -1
        case .hover(let h, let s):
            join(s, o); hover = h
            goUp(to: o, noseReach + o.noseReach + (o.family == .bat ? 20 : 4) * s4, 70)
        case .above(let h, let s): join(s, o); hover = h; socialSpeed = 80
        case .loop(let h): join(.trail, o); hover = h; loopA = x <= o.x ? .pi : 0
        }
    }

    /// Moves that are about touching (a boop, a lick, a push) need the two exactly nose to nose however they're sitting or
    /// lying, so it looks at how they'll be drawn and goes up just that far. False when this move isn't one of them.
    @discardableResult
    private func touches(_ m: Move, _ o: Pet, _ theirs: Move) -> Bool {
        let close: Set<Social> = [.boop, .groom, .slurp, .longLick, .dab, .lean, .swat, .rub]
        let gap: CGFloat, v: CGFloat
        switch m {
        case .to(let g, let speed, _) where g <= 0: gap = CGFloat(g) + 1; v = speed
        case .near(let g, let speed, _) where g <= 0: gap = CGFloat(g) + 1; v = speed
        case .be(let s) where close.contains(s): gap = 0; v = 28
        default: return false
        }
        if case .to = theirs { if case .be = m { return false } }                // it's coming over itself
        guard riding == nil, o.riding == nil, grounded, o.grounded, !inPlace else { return true }
        let theirs = o.reach(back: o.turnedAway)
        // (walking up it's longer than sat down: not so far that its head goes right into its friend on the way)
        let want = max(reach(back: turnedAway) + theirs + gap * s4, noseReach + theirs - 5 * s4), d = abs(o.x - x)
        socialGoal = nil
        if d > want + 1.5 * s4 { goUp(to: o, want, v) }
        return true
    }

    /// From its middle to the front (or the back) of it, as it's about to be drawn.
    private func reach(back: Bool) -> CGFloat {
        var c = Canvas(cw, chh)
        _ = drawPet(&c, species, makePose(), cx: cx)
        var far = 0
        for y in (chh - 24)..<chh { for x in 0..<cw where c.px[y * cw + x] != 0 { far = max(far, back ? cx - x : x - cx) } }
        return CGFloat(far) * s
    }

    /// Each frame of a step, for the moves that go on for as long as it lasts.
    private func carryOn(_ m: Move, _ o: Pet, _ dt: Double) {
        if bouncing > 0 && grounded && t - landedAt > 0.15 && actT < actDur && !frozen { hopV = bouncing * s / 4 * CGFloat(rnd(0.9, 1.1)) }
        if social == .act && act == .mousing && hopY == 0 && actT >= Pet.mouseLeapAt && actT - dt < Pet.mouseLeapAt { hopV = 420 * s / 4 }
        if riding != nil && rideHop >= 1 { landedUp += dt }
        if climbing != 0 {
            rideHop = min(1, max(0, rideHop + dt / 0.5 * Double(climbing)))
            if rideHop >= 1 { climbing = 0 }
            if rideHop <= 0 && climbing < 0 {
                climbing = 0; riding = nil
                x = rideStart; hopY = family == .bat ? hover * s : 0; hopV = 0
                facing = o.x > x ? 1 : -1
            }
        }
        switch m {
        case .trail(let gap, _):
            // keeps its distance, setting off again only once its friend has got a bit ahead
            let side: CGFloat = x <= o.x ? -1 : 1, want = noseReach + max(o.rumpReach, o.noseReach) + gap * s4
            let d = abs(o.x - x) - want
            if d > (moving ? 0 : 5 * s4) { _ = go(floorClamp(o.x + side * want), speed: socialSpeed, dt) }
        case .above where !inPlace:
            glideX(to: o.x + CGFloat(o.facing) * 6 * s4, dt)
        case .loop where !inPlace:
            loopA += dt * 2.6
            glideX(to: o.x + CGFloat(cos(loopA)) * 24 * s4, dt)
        default: break
        }
    }

    /// The bat drifting sideways on the wing.
    private func glideX(to gx: CGFloat, _ dt: Double) {
        let d = floorClamp(gx) - x
        x += clamp(d * CGFloat(min(1, dt * 5)), -190 * s4 / 4 * CGFloat(dt), 190 * s4 / 4 * CGFloat(dt))
        if abs(d) > 2 * s4 { facing = d > 0 ? 1 : -1 }
    }

    /// Got to where this step takes it?
    private func arrived(_ m: Move, _ o: Pet) -> Bool {
        if climbing != 0 || (!grounded && riding == nil && family != .bat) { return false }
        if socialGoal != nil { return false }
        if case .chase = m, let g = o.socialGoal, abs(g - o.x) > 3 { return false }
        return true
    }

    /// Runs off from its friend, over the top of it when that's the only way there's room.
    private func dashOff(from o: Pet, _ speed: CGFloat) {
        socialSpeed = speed; socialRun = true
        let away: CGFloat = x <= o.x ? -1 : 1, far = CGFloat(rnd(32, 46)) * s4
        let g = floorClamp(x + away * far)
        if abs(g - x) > 14 * s4 || inPlace { socialGoal = g; return }
        let past = abs(o.x - x) + o.noseReach + noseReach
        socialGoal = floorClamp(x - away * (past + far))
        vault(o, -away * past)
    }

    /// A leap this far along, high enough to clear its friend's head on the way.
    private func vault(_ o: Pet, _ along: CGFloat) {
        let pull = 1500 * s / 4, top = CGFloat(chh - o.head.y + 4) * o.s
        hopV = (2 * pull * top).squareRoot(); leapV = along / (2 * hopV / pull)
    }

    /// Goes to `gap` from its friend on its own side; in a corner, as far off as there's room for rather than right past it.
    private func goUp(to o: Pet, _ gap: CGFloat, _ v: CGFloat) {
        let side: CGFloat = x <= o.x ? -1 : 1, g = floorClamp(o.x + side * gap)
        guard abs(g - o.x) < gap - 1, abs(g - o.x) >= min(gap, noseReach + o.noseReach) - 1 else { return head(to: o, gap: gap, v, run: v >= 90) }
        socialSpeed = v; socialRun = v >= 90
        socialGoal = abs(g - x) < 3 ? nil : g
    }

    /// Off the ground in one go to where it was headed, front paws first: a pounce, not a run.
    private func spring(at o: Pet) {
        guard let g = socialGoal, !inPlace, grounded else { return }
        let d = clamp(g - x, -70 * s4, 70 * s4)
        socialGoal = nil; facing = d > 0 ? 1 : -1; comeUpFront()
        hopV = (220 + min(130, abs(d) / s4 * 2.5)) * s / 4; leapV = d / (2 * hopV / (1500 * s / 4))
    }

    private func comeUpFront() { if !world.hidden { panel.orderFrontRegardless() } }

    /// One cell at the size most pets are drawn.
    private var s4: CGFloat { world.scale }

    /// The top of its back (a tortoise's shell, a sheep's fleece) as it's drawn right now, for a friend to sit on.
    var backTop: CGFloat {
        let col = cx - facing * (species == .giraffe ? 3 : species == .turtle ? 1 : 4)
        for y in 0..<canvas.h where canvas.px[y * canvas.w + col] != 0 && canvas.px[y * canvas.w + col - 1] != 0 && canvas.px[y * canvas.w + col + 1] != 0 {
            // (nothing thinner than a body: not a tail held up, nor a hat's pompom)
            if y + 3 < canvas.h, (1...3).allSatisfy({ canvas.px[(y + $0) * canvas.w + col] != 0 }) { return CGFloat(canvas.h - 1 - y) * s }
        }
        return 14 * s
    }
    var backX: CGFloat { x - CGFloat(facing * (species == .giraffe ? 3 : species == .turtle ? 1 : 4)) * s }

    /// The bat on the wing in a scene: it floats up or down to how high the step wants it.
    func hoverStep(_ dt: Double) {
        hopV = 0; leapV = 0; edge = 0
        // not down through its friend: first out to the side, then down
        let clear = pal.map { abs($0.x - x) > noseReach + $0.noseReach } ?? true
        if hover * s > hopY || clear || socialGoal == nil { hopY += (hover * s - hopY) * CGFloat(min(1, dt * 4)) }
        if hover == 0 && hopY < 1 { hopY = 0 }
        y = world.floorY(x, y)
        flapT += dt
    }

    // MARK: The bat comes to visit

    /// The bat lives up on the top edge, so nobody can walk over to it: now and then it flies down to a friend instead.
    func batVisits() -> Bool {
        guard family == .bat, world.playTogether, !world.fullscreenUp, !world.companions.isEmpty, t > nextSocial, !inPlace, !following,
              fullness > 20, stillness < 2 else { return false }
        nextSocial = t + rnd(30, 75)
        let mine = area()
        let friends = world.pets.filter { o in
            o !== self && o.area() == mine && o.pal == nil && o.visiting == nil
                && (o.family == .bat ? [.idle, .walk].contains(o.mode) && !o.inPlace && o.stillness < 2 : o.freeToPlay)
        }
        guard let friend = friends.randomElement() else { return false }
        fliesTo(friend)
        if friend.family == .bat { friend.nextSocial = t + rnd(30, 60); friend.fliesTo(self) }      // two bats meet half way
        return true
    }

    private func fliesTo(_ f: Pet) {
        let a = area()
        if !inAir { edge = 0; inAir = true; y = min(y, a.maxY - 24 * s); vx = 0; vy = -120 * s / 4 }
        visiting = f; napWithFriend = false
        flyGoal = .wander; flyTarget = nil; afterLand = nil; flyUntil = t + 14
        world.synth.play(species.cheer)
        setMode(.fly)
    }

    /// On its way down to a friend. True while it is; false once there's nobody to visit any more.
    func batArrives(_ dt: Double) -> Bool {
        guard family == .bat, let f = visiting else { return false }
        let twoBats = f.family == .bat
        guard t < flyUntil, !world.fullscreenUp, world.pets.contains(where: { $0 === f }),
              twoBats ? f.visiting === self && f.inAir : f.freeToPlay && f.area() == area() else { visiting = nil; flyGoal = .land; return false }
        let side: CGFloat = x == f.x ? (petIndex < f.petIndex ? -1 : 1) : x < f.x ? -1 : 1
        let gap = noseReach + f.noseReach + (twoBats ? 24 : 6) * s4
        let floor = area().minY
        var gx = floorClamp(f.x + side * gap)
        if abs(gx - f.x) < gap - 1 { gx = floorClamp(f.x - side * gap) }
        if twoBats { gx = floorClamp((x + f.x) / 2 + side * gap / 2) }
        let there = flyTo(CGPoint(x: gx, y: floor + 14 * s), speed: 130, dt) || hypot(gx - x, floor + 14 * s - y) < 12
        guard there, !twoBats || hypot(f.x - x, f.y - y) < gap * 1.6 else { return true }
        for q in twoBats ? [self, f] : [self] { q.lightsDown() }
        visiting = nil; f.visiting = nil
        playOwn(with: f)
        return true
    }

    /// From flying free to hovering beside a friend (the scenes count from the floor up).
    private func lightsDown() {
        let fl = area().minY
        inAir = false; edge = 0; vx = 0; vy = 0
        hopY = max(1, y - fl); hopV = 0; leapV = 0; y = fl; hover = 14
    }

    // MARK: The scenes

    /// What `a` and `b` do together (nil: it's listed the other way round).
    func pairScene(_ a: Species, _ b: Species) -> PairPlay? {
        let again = chance(0.5)                 // some games get a second go
        switch (a, b) {

        // The goose
        case (.goose, .goose):        // the triumph ceremony: one sees off a rival that isn't there, then both call with necks stretched out, past each other
            return .beats([Beat(.off(26, 90, .flap), .be(.greet), 1.2, says: "HONK!"), Beat(.act(.flap), .be(.greet), 0.8),
                           Beat(.to(5, 60, .honk), .be(.honk), 1.8, says: "HONK HONK!", answers: "HONK!"), Beat(.act(.pump), .act(.pump), 2.4, love: true)])
        case (.goose, .parrot):       // the parrot honks right back, and the goose can't work out where the other goose is
            return .beats([Beat(.be(.honk), .be(.listen), 1.3, says: "HONK!"), Beat(.be(.startled), .be(.mimic), 1.3, answers: "HONK!", bang: true),
                           Beat(.away(.look), .act(.pump), 1.6, says: "WHO?"), Beat(.be(.honk), .be(.mimic), 1.4, says: "HONK?!", answers: "HONK HONK!"),
                           Beat(.act(.pump), .act(.flap), 1.8, love: true)])
        case (.goose, .ginger):       // farm geese see off a creeping cat; the cat washes as if it meant to stop there
            return .beats([Beat(.away(.peck), .to(12, 16, .crouch), 2.2), Beat(.be(.honk), .be(.wary), 1.1, says: "HONK!"),
                           Beat(.to(6, 60, .honk), .spring, 0.9), Beat(.be(.proud), .away(.groom), 2.6, answers: "...")])
        case (.goose, .siamese):      // the two loudest pets there are: a shouting match
            var b = [Beat(.be(.honk), .be(.listen), 1.1, says: "HONK!"), Beat(.be(.listen), .be(.speak), 1.1, answers: "MEOW!"),
                     Beat(.be(.honk), .be(.listen), 1.1, says: "HONK HONK!"), Beat(.be(.listen), .be(.speak), 1.1, answers: "MEOWWW!")]
            b += [Beat(.be(.honk), .be(.hiss), 1.3, says: "HONK!!", answers: "MROWW!!"), Beat(.away(.preen), .be(.snub), 2.4)]
            return .beats(b)
        case (.goose, .tuxedo):       // a goose nibbles at whatever's in reach: this time it's a tail
            return .beats([Beat(.behind(2, 36, .sniff), .away(.sit), 1), Beat(.act(.peck), .away(.sit), 1.3), Beat(.act(.look), .be(.confused), 1.2, answers: "MRRP?"),
                           Beat(.act(.peck), .away(.sit), 1.2), Beat(.be(.proud), .spring, 1, answers: "HEY!"), Beat(.to(-1, 30, .boop), .be(.boop), 1.3, love: true)])
        case (.goose, .calico):       // hiss for hiss: geese do it too, and neither gives way until both do
            return .beats([Beat(.be(.greet), .be(.hiss), 1.3, answers: "HSSS!"), Beat(.be(.honk), .be(.wary), 1.3, says: "HSSS!"),
                           Beat(.be(.honk), .be(.hiss), 1.2, says: "HSSS!", answers: "HSSS!"), Beat(.be(.backOff), .be(.backOff), 1.2),
                           Beat(.act(.preen), .act(.groom), 2.4)])
        case (.goose, .dalmatian):    // the dog asks to play; the goose's idea of play is running it off, which suits the dog
            return .beats([Beat(.be(.greet), .be(.bow), 1.4, answers: "RUFF!"), Beat(.chase(120), .run(.flee), 1.4, says: "HONK!"), Beat(.be(.proud), .be(.bow), 1.4),
                           Beat(.chase(120), .run(.flee), 1.2, says: "HONK!"), Beat(.act(.pump), .be(.pant), 1.8)])
        case (.goose, .fox):          // geese that have spotted a fox walk right at it, heads high, and see it off
            return .beats([Beat(.away(.peck), .to(16, 16, .crouch), 2), Beat(.be(.listen), .keep, 0.9, says: "!"),
                           Beat(.to(6, 30, .honk), .be(.wary), 1, says: "HONK!"), Beat(.be(.honk), .be(.backOff), 1.5),
                           Beat(.be(.proud), .act(.lie), 2.4, answers: "...FINE")])
        case (.goose, .turtle):       // knock knock on the shell
            return .beats([Beat(.to(0, 36, .sniff), .act(.sit), 1), Beat(.act(.peck), .act(.hide), 2.2, says: "HONK?"), Beat(.act(.look), .act(.hide), 1.6),
                           Beat(.act(.pump), .act(.stretch), 1.8, answers: "HMM?"), Beat(.to(-1, 24, .boop), .be(.boop), 1.4, love: true)])
        case (.goose, .redPanda):     // both make themselves as big as they can: wings out, arms up
            return .beats([Beat(.be(.honk), .be(.startled), 1.2, says: "HONK!"), Beat(.act(.flap), .act(.rear), 1.6), Beat(.be(.proud), .be(.hiss), 1.6, answers: "HUFF!"),
                           Beat(.act(.pump), .act(.sit), 2, love: true)])
        case (.goose, .bat):          // it cranes after the bat that flits round its head
            return .beats([Beat(.act(.gaze), .loop(28), 2.6), Beat(.be(.honk), .above(28, .proud), 1.3, says: "HONK!"), Beat(.act(.flap), .loop(27), 2.2, answers: "EEP!"),
                           Beat(.act(.pump), .hover(0, .greet), 2, love: true)])
        case (.goose, .shark):        // goslings follow whoever they've taken to, all in a line; so does this one
            return .beats([Beat(.off(50, 34, .stand), .trail(3, 40), 2.5), Beat(.act(.look), .act(.gaze), 1.3, says: "HONK?"), Beat(.off(35, 34, .stand), .trail(3, 40), 2),
                           Beat(.act(.preen), .act(.gape), 1.8, answers: "BLUB!", love: true)])
        case (.goose, .rat):          // a goose grazing leaves crumbs, and there's always somebody small to pick them up
            return .beats([Beat(.away(.peck), .behind(6, 24, .peek), 1.6, crumbs: true), Beat(.be(.listen), .be(.wary), 1.2, says: "?"),
                           Beat(.act(.peck), .to(1, 20, .sniff), 2.4, crumbs: true), Beat(.act(.peck), .act(.groom), 2.4, love: true)])
        case (.goose, .sheep):        // geese on farms take to herding the sheep about, then graze beside them
            return .beats([Beat(.be(.honk), .act(.graze), 1.2, says: "HONK!"), Beat(.trail(5, 60), .off(55, 50, .stand), 1.5, answers: "BAA!"),
                           Beat(.be(.proud), .act(.graze), 1.4), Beat(.to(6, 30, .greet), .act(.graze), 1), Beat(.act(.peck), .act(.graze), 3)])
        case (.goose, .giraffe):      // who's taller?
            return .beats([Beat(.act(.gaze), .be(.greet), 1.4), Beat(.act(.pump), .act(.browse), 3.2, says: "HONK!"), Beat(.act(.gaze), .keep, 1),
                           Beat(.be(.startled), .be(.boop), 1.4, answers: "HMM?", love: true)])

        // The parrot
        case (.parrot, .parrot):      // allopreening: one tips its head, the other runs its bill through the feathers, then they swap
            return .beats([Beat(.to(-1, 24, .greet), .act(.sit), 0.6), Beat(.act(.preen), .act(.scratch), 2.4), Beat(.act(.scratch), .act(.preen), 2.4, love: true),
                           Beat(.be(.mimic), .be(.mimic), 1.6, says: "HELLO!", answers: "HELLO!")])
        case (.parrot, .ginger):      // calls the cat in its own voice, over and over
            return .game(.mimic)
        case (.parrot, .siamese):     // a proper conversation, quicker and quicker until they both talk at once
            return .beats([Beat(.be(.speak), .be(.listen), 1.3, says: "MEOW?"), Beat(.be(.listen), .be(.speak), 1.1, answers: "MEOW."), Beat(.be(.speak), .be(.listen), 0.9, says: "MEOW MEOW!"),
                           Beat(.be(.listen), .be(.speak), 0.8, answers: "MROW!"), Beat(.be(.mimic), .be(.speak), 1.5, says: "MEOWWW!", answers: "MEOWWW!"), Beat(.act(.pump), .be(.blink), 1.8, love: true)])
        case (.parrot, .tuxedo):      // the old trick: tweak its tail, then look the other way
            var b = [Beat(.behind(1, 22, .listen), .away(.sit), 0.6), Beat(.act(.peck), .away(.sit), 0.7), Beat(.away(.gaze), .spring, 1.1, answers: "MRRP?!")]
            if again { b += [Beat(.keep, .away(.groom), 1.4), Beat(.behind(1, 22, .listen), .keep, 0.4), Beat(.act(.peck), .keep, 0.7), Beat(.away(.gaze), .spring, 1.1, answers: "HEY!")] }
            return .beats(b + [Beat(.act(.pump), .be(.crouch), 1.2, says: "HEHE!"), Beat(.act(.flap), .be(.snub), 2)])
        case (.parrot, .calico):      // barks like a dog, and laughs
            return .beats([Beat(.act(.stand), .away(.groom), 1.2), Beat(.be(.speak), .leap(300, .startled), 1.1, says: "WOOF!", bang: true), Beat(.be(.listen), .away(.look), 1.2, answers: "?"),
                           Beat(.act(.pump), .be(.hiss), 1.5, says: "HA HA HA!"), Beat(.act(.preen), .be(.snub), 2.2)])
        case (.parrot, .dalmatian):   // parrots pick up the household's orders and try them on the dog
            return .beats([Beat(.be(.speak), .be(.greet), 0.9, says: "SIT!"), Beat(.be(.listen), .act(.sit), 1), Beat(.be(.speak), .keep, 0.7, says: "DOWN!"), Beat(.be(.listen), .act(.lie), 1.3),
                           Beat(.be(.mimic), .be(.pant), 1.6, says: "GOOD DOG!", love: true)])
        case (.parrot, .fox):         // the fox creeps up; the parrot hops clean over it, and the fox can't think where it went
            return .beats([Beat(.away(.peck), .to(9, 16, .crouch), 1.6), Beat(.over, .be(.crouch), 0.9), Beat(.be(.listen), .away(.look), 1.5, answers: "?"),
                           Beat(.be(.mimic), .leap(230, .startled), 1.2, says: "PEEKABOO!"), Beat(.act(.pump), .be(.bow), 1.8, love: true)])
        case (.parrot, .turtle):      // a ride on the shell, preening all the way
            return .beats([Beat(.to(2, 34, .greet), .act(.nod), 1.6), Beat(.perch(.back, .stand), .act(.stand), 0.8, says: "UP!"), Beat(.act(.preen), .off(16, 9, .stand), 3),
                           Beat(.act(.pump), .act(.nod), 2.4, says: "GIDDY UP!", love: true), Beat(.down, .act(.stand), 0.8), Beat(.act(.preen), .act(.lie), 1.6)])
        case (.parrot, .redPanda):    // birds do pluck fluff for their nests off a living animal's tail
            return .beats([Beat(.behind(0, 22, .sniff), .away(.sit), 0.6), Beat(.act(.peck), .away(.sit), 0.9), Beat(.off(12, 60, .preen), .be(.startled), 1.4, answers: "EEP!"),
                           Beat(.act(.preen), .act(.groom), 2.6, says: "SOFT!"), Beat(.act(.pump), .act(.rear), 1.6)])
        case (.parrot, .bat):         // two kinds of wings, flapping face to face
            return .beats([Beat(.act(.flap), .hover(10, .greet), 1.6, says: "HELLO!"), Beat(.be(.mimic), .hover(16, .speak), 1.4, says: "SQUEAK!", answers: "SQUEAK?"),
                           Beat(.act(.flap), .hover(8, .proud), 1.2), Beat(.act(.flap), .hover(18, .proud), 1.2), Beat(.act(.pump), .hover(10, .boop), 1.6, love: true)])
        case (.parrot, .shark):       // cleaner birds and fish work inside open jaws, and the jaws hold still for it
            return .beats([Beat(.to(1, 24, .listen), .be(.agape), 1), Beat(.act(.peck), .be(.agape), 2.8), Beat(.be(.proud), .act(.gape), 1.4, says: "ALL CLEAN!"),
                           Beat(.act(.preen), .act(.stand), 1.4, answers: "CHOMP!", love: true)])
        case (.parrot, .rat):         // parrots are messy eaters, and rats aren't fussy
            return .beats([Beat(.act(.peck), .to(8, 22, .peek), 1.6, crumbs: true), Beat(.act(.scratch), .to(1, 20, .sniff), 1.2, crumbs: true), Beat(.act(.preen), .act(.groom), 2),
                           Beat(.act(.pump), .bounce(170), 2, says: "PRETTY RAT!", love: true)])
        case (.parrot, .sheep):       // like a starling on a sheep's back, picking through the wool while it grazes
            return .beats([Beat(.to(2, 30, .greet), .act(.graze), 1), Beat(.perch(.back, .stand), .act(.graze), 0.8), Beat(.act(.peck), .act(.graze), 3.2), Beat(.act(.preen), .act(.graze), 1.8, love: true),
                           Beat(.down, .act(.stand), 0.8, answers: "BAA!"), Beat(.act(.flap), .act(.stand), 1)])
        case (.parrot, .giraffe):     // like an oxpecker, the lookout on top of the tallest head around
            return .beats([Beat(.act(.gaze), .be(.greet), 1), Beat(.perch(.head, .stand), .act(.stand), 0.9, says: "GOING UP!"), Beat(.act(.look), .act(.stand), 1.8), Beat(.act(.peck), .act(.stand), 2, love: true),
                           Beat(.act(.flap), .act(.stand), 1.2, says: "HI DOWN THERE!"), Beat(.down, .act(.stand), 0.8), Beat(.act(.preen), .act(.nod), 1.4)])

        // The cats among themselves
        case (.ginger, .ginger):      // a mad dash, then they both drop
            return .beats([Beat(.be(.crouch), .be(.crouch), 0.9), Beat(.run(.flee), .chase(170), 1.6, says: "MRRP!"), Beat(.act(.lie), .near(4, 40, .lie), 3, love: true)])
        case (.ginger, .siamese):     // one has a lot to say; the other slow-blinks at it until it runs out
            return .beats([Beat(.act(.lie), .be(.speak), 1.1, answers: "MEOW!"), Beat(.keep, .be(.speak), 1.1, answers: "MROWW!"), Beat(.keep, .be(.speak), 1.1, answers: "MEOW MEOW!"),
                           Beat(.be(.blink), .be(.listen), 1.8), Beat(.act(.lie), .be(.blink), 1.8, love: true)])
        case (.ginger, .tuxedo): return .game(.fight)
        case (.ginger, .calico):      // an ambush, and away with its tail in the air
            return .beats([Beat(.away(.groom), .to(20, 18, .crouch), 1.4), Beat(.keep, .be(.wiggle), 1.2), Beat(.spring, .to(8, 130, .pounce), 0.7, answers: "GOTCHA!"),
                           Beat(.be(.confused), .off(24, 34, .sit), 1.4), Beat(.act(.groom), .away(.groom), 2.4)])
        case (.siamese, .siamese):    // Siamese stick together: nose to nose, tails up, then treading paws side by side
            return .beats([Beat(.be(.speak), .be(.listen), 1, says: "MEOW?"), Beat(.be(.listen), .be(.speak), 1, answers: "MEOW!"), Beat(.to(-1, 26, .boop), .be(.boop), 1.2, love: true),
                           Beat(.act(.knead), .act(.knead), 3.6)])
        case (.siamese, .tuxedo): return .game(.groom)
        case (.siamese, .calico):     // a staring contest: whoever blinks first has made friends
            return .beats([Beat(.be(.stare), .be(.stare), 2.6), Beat(.to(2, 12, .stare), .be(.stare), 1.8), Beat(.be(.stare), .be(.blink), 1.8), Beat(.be(.blink), .act(.sit), 1.6, love: true)])
        case (.tuxedo, .tuxedo):      // copycats: a stretch and a yawn go from one to the other
            return .beats([Beat(.act(.stretch), .act(.sit), 2), Beat(.act(.sit), .act(.stretch), 2), Beat(.act(.yawn), .act(.sit), 1.4), Beat(.act(.lie), .act(.yawn), 1.4), Beat(.keep, .act(.lie), 2.4, love: true)])
        case (.tuxedo, .calico):      // a twitching tail is a toy
            return .beats([Beat(.behind(4, 18, .crouch), .away(.sit), 0.8), Beat(.be(.wiggle), .away(.sit), 1.1), Beat(.be(.swat), .away(.sit), 1.3), Beat(.act(.sit), .be(.hiss), 1, answers: "HEY!"),
                           Beat(.act(.lie), .be(.snub), 2.2)])
        case (.calico, .calico):      // they turn their backs, peek, turn away again... and give in
            return .beats([Beat(.away(.sit), .away(.sit), 1.2, says: "HMPH."), Beat(.act(.sit), .away(.sit), 1), Beat(.away(.sit), .act(.sit), 1), Beat(.act(.sit), .act(.sit), 0.8),
                           Beat(.to(2, 24, .greet), .act(.sit), 0.5), Beat(.be(.boop), .be(.boop), 1.3, love: true)])

        // Cats and dogs
        case (.ginger, .dalmatian):   // at home it's more often the dog that licks the cat
            return .beats([Beat(.act(.sit), .to(-2, 30, .sniff), 1), Beat(.be(.groomed), .be(.slurp), 2.2), Beat(.keep, .keep, 1, says: "MRRP!"), Beat(.be(.snub), .act(.sit), 2.6, love: true)])
        case (.ginger, .fox):         // hunting side by side, both after the same rustle in the grass
            return .beats([Beat(.be(.crouch), .act(.mousing), 1.4), Beat(.be(.wiggle), .keep, 0.8), Beat(.leap(330, .pounce), .keep, 1.8), Beat(.be(.confused), .be(.confused), 1.4, says: "?", answers: "?"),
                           Beat(.act(.groom), .act(.pose), 2)])
        case (.siamese, .dalmatian):  // the dog begs for a game; the cat has some washing to do
            return .beats([Beat(.be(.greet), .be(.bow), 1.4, answers: "RUFF!"), Beat(.be(.snub), .be(.bow), 1.3), Beat(.keep, .be(.confused), 1.5, answers: "?"), Beat(.keep, .act(.lie), 2), Beat(.be(.blink), .act(.lie), 1.8, love: true)])
        case (.siamese, .fox):        // a fox says hello with its mouth wide open; the cat has never been so insulted
            return .beats([Beat(.be(.greet), .be(.agape), 1.5), Beat(.be(.hiss), .be(.greet), 1.2, says: "MROW!"), Beat(.be(.wary), .be(.bow), 1.3, answers: "YIP!"), Beat(.act(.sit), .run(.flee), 1),
                           Beat(.act(.sit), .be(.bow), 1), Beat(.be(.snub), .act(.lie), 2)])
        case (.tuxedo, .dalmatian):   // ambushes are the commonest game cats and dogs play at home
            return .beats([Beat(.off(16, 36, .hide), .away(.look), 1), Beat(.be(.wiggle), .away(.sit), 1.3), Beat(.to(4, 140, .pounce), .leap(230, .startled), 0.7, says: "BOO!"),
                           Beat(.run(.flee), .chase(150), 1.2), Beat(.act(.sit), .be(.bow), 1.6, love: true)])
        case (.tuxedo, .fox): return .game(.wary)
        case (.calico, .dalmatian): return .game(.hiss)
        case (.calico, .fox):         // the fox flattens itself, ears down, until the cat comes over by itself
            return .beats([Beat(.be(.hiss), .be(.backOff), 1.1, says: "HSSS!"), Beat(.be(.wary), .act(.lie), 2), Beat(.to(-1, 14, .sniff), .keep, 1.4), Beat(.act(.sit), .act(.lie), 1.8, love: true)])

        // Cats and the rest
        case (.ginger, .turtle):      // a warm shell in the sun: the cat gets on and lies down
            // (from behind, like onto Puff, and the tortoise carries it off for a slow little ride)
            return .beats([Beat(.to(1, 30, .sniff), .act(.lie), 1), Beat(.off(5, 26, .sit), .away(.stand), 1.4), Beat(.be(.wiggle), .keep, 1), Beat(.perch(.back, .lie), .keep, 2.6), Beat(.keep, .off(12, 7, .stand), 3, answers: "HMM.", love: true),
                           Beat(.down, .act(.stand), 0.8), Beat(.act(.stretch), .act(.lie), 1.8)])
        case (.siamese, .turtle):     // tells the tortoise all about its day; the tortoise nods along
            return .beats([Beat(.be(.speak), .act(.nod), 1.8, says: "MEOW MEOW!"), Beat(.be(.speak), .act(.nod), 1.8, says: "MROW MEOW!"), Beat(.be(.speak), .act(.nod), 1.8, says: "MEOWWW?"),
                           Beat(.be(.listen), .act(.stretch), 1.6, answers: "HMM."), Beat(.be(.blink), .act(.nod), 1.8, love: true)])
        case (.tuxedo, .turtle):      // anybody in there?
            return .beats([Beat(.to(0, 24, .sniff), .act(.hide), 1.8), Beat(.act(.beg), .act(.hide), 1.4, says: "?"), Beat(.be(.sniff), .act(.hide), 1.4), Beat(.spring, .act(.stretch), 1.2, answers: "HMM!"),
                           Beat(.to(-1, 22, .boop), .be(.boop), 1.4, love: true)])
        case (.calico, .turtle):      // washes the shell, very thoroughly
            return .beats([Beat(.to(-1, 28, .sniff), .act(.lie), 1), Beat(.be(.groom), .be(.groomed), 3.4, love: true), Beat(.act(.lie), .act(.lie), 2.6)])
        case (.ginger, .redPanda):    // the red panda asks for a wrestle the way red pandas do: sat up tall, arms up by its ears
            return .beats([Beat(.act(.sit), .be(.invite), 1.6), Beat(.act(.beg), .be(.invite), 1.2, says: "MRRP?"), Beat(.be(.swat), .be(.swat), 1.8, stars: true), Beat(.act(.sit), .act(.rear), 1.4),
                           Beat(.act(.groom), .act(.groom), 2.2)])
        case (.siamese, .redPanda):   // red pandas say hello with a nose to the neck, and a twitter
            return .beats([Beat(.be(.speak), .be(.listen), 1.1, says: "MEOW!"), Beat(.be(.listen), .be(.speak), 1.1, answers: "TWEET?"), Beat(.be(.groomed), .to(-3, 22, .sniff), 1.6, love: true),
                           Beat(.act(.knead), .act(.lie), 2.8)])
        case (.tuxedo, .redPanda):    // both wash the same way: lick the paws, wipe the face
            return .beats([Beat(.act(.groom), .act(.look), 2), Beat(.act(.groom), .act(.groom), 3.4), Beat(.act(.sit), .act(.sit), 0.9, says: "!", answers: "!"), Beat(.be(.blink), .act(.rear), 1.8, love: true)])
        case (.calico, .redPanda):    // that big ringed tail is too much to resist
            return .beats([Beat(.behind(5, 16, .crouch), .away(.sit), 0.6), Beat(.be(.wiggle), .away(.sit), 1), Beat(.behind(-4, 140, .pounce), .away(.sit), 0.5), Beat(.be(.hopBack), .be(.startled), 1.2, answers: "HUFF!", bang: true),
                           Beat(.act(.sit), .be(.dab), 1.6), Beat(.be(.blink), .act(.groom), 2.2)])
        case (.ginger, .bat):         // up it goes after the fluttering thing; the fluttering thing is always a bit higher
            return .beats([Beat(.be(.wiggle), .above(30, .proud), 1.1), Beat(.leap(330, .pounce), .above(39, .proud), 0.8), Beat(.be(.wiggle), .above(26, .proud), 0.9), Beat(.leap(360, .pounce), .above(41, .proud), 0.8, answers: "EEP EEP!"),
                           Beat(.act(.lie), .hover(0, .greet), 2, says: "PHEW", love: true)])
        case (.siamese, .bat):        // chatters at it the way cats chatter at birds, until it comes down to see
            return .beats([Beat(.act(.gaze), .hover(26, .greet), 1), Beat(.be(.chatter), .hover(26, .listen), 1.8, says: "EK-EK-EK!"), Beat(.be(.chatter), .hover(14, .listen), 1.4, answers: "?"),
                           Beat(.act(.sit), .hover(6, .boop), 1.6, love: true)])
        case (.tuxedo, .bat):         // follows it round and round until it has to lie down
            return .beats([Beat(.act(.gaze), .loop(26), 2.8), Beat(.be(.reel), .loop(24), 2.2), Beat(.act(.lie), .hover(12, .listen), 1.6, says: "@_@"), Beat(.act(.sit), .hover(0, .greet), 1.6, love: true)])
        case (.calico, .bat):         // buzzed, low and fast, and then again
            return .beats([Beat(.act(.sit), .hover(20, .proud), 0.8), Beat(.be(.wary), .above(24, .proud), 0.9), Beat(.act(.beg), .loop(27), 1.8, says: "MROW!"), Beat(.be(.wary), .above(24, .proud), 0.9, answers: "WHEE!"),
                           Beat(.be(.snub), .hover(10, .greet), 2.2)])
        case (.ginger, .shark):       // it smells like fish. It is a fish
            return .beats([Beat(.to(0, 20, .sniff), .act(.stand), 1.6, says: "FISH?"), Beat(.be(.slurp), .act(.stand), 1.8), Beat(.spring, .act(.gape), 1.2, answers: "CHOMP!"),
                           Beat(.to(0, 18, .slurp), .act(.stand), 2, love: true), Beat(.act(.groom), .act(.pose), 2)])
        case (.siamese, .shark):      // sharks scratch on the sea bed, cats roll and rub: having a good itch together
            return .beats([Beat(.be(.confused), .act(.chafe), 2.4), Beat(.act(.knead), .act(.chafe), 2.6), Beat(.be(.speak), .act(.gape), 1.4, says: "MEOW!", answers: "BLUB!"), Beat(.act(.lie), .act(.pose), 2.2, love: true)])
        case (.tuxedo, .shark):       // sharks go quite still turned belly up. The cat has to check
            return .beats([Beat(.be(.greet), .act(.pose), 1.6), Beat(.to(1, 14, .sniff), .keep, 1.8, says: "...?"), Beat(.act(.beg), .keep, 0.9), Beat(.leap(300, .startled), .act(.gape), 1.2, answers: "CHOMP!"),
                           Beat(.act(.sit), .act(.stand), 1.6, answers: "HA HA", love: true)])
        case (.calico, .shark):       // grandmother's footsteps: it only moves while she's not looking
            return .beats([Beat(.off(34, 24, .sit), .trail(6, 26), 1.4), Beat(.act(.sit), .act(.stand), 1.2, says: "?"), Beat(.off(28, 24, .sit), .trail(5, 26), 1.4), Beat(.act(.sit), .act(.stand), 1.2, says: "HMM."),
                           Beat(.away(.groom), .to(1, 16, .greet), 1.2), Beat(.leap(260, .startled), .act(.gape), 1.2, answers: "BOO!"), Beat(.be(.blink), .act(.stand), 1.8, love: true)])
        case (.ginger, .rat): return .game(.mouse)
        case (.siamese, .rat):        // some rats wash their cat's face and follow it everywhere
            return .beats([Beat(.act(.sit), .to(-2, 26, .sniff), 1), Beat(.be(.groomed), .be(.groom), 2.8, love: true), Beat(.off(26, 26, .sit), .trail(1, 34), 1.4), Beat(.be(.blink), .act(.sit), 2)])
        case (.tuxedo, .rat):         // hide and seek: rats really will play it, and jump for joy when they're found
            return .beats([Beat(.away(.sit), .off(30, 90, .rear), 1.2, says: "1...2...3..."), Beat(.act(.look), .be(.wary), 1.2), Beat(.to(0, 34, .sniff), .be(.wary), 0.9), Beat(.act(.beg), .bounce(210), 1.8, says: "FOUND YOU!", answers: "HEHE!", love: true)])
        case (.calico, .rat):         // dares itself to touch the tail
            return .beats([Beat(.away(.sit), .behind(1, 26, .sniff), 0.8), Beat(.act(.look), .off(16, 130, .rear), 1.1, says: "?"), Beat(.away(.groom), .behind(0, 24, .sniff), 0.9), Beat(.leap(200, .startled), .off(16, 130, .rear), 1.1, answers: "TEE-HEE!"),
                           Beat(.act(.lie), .near(1, 24, .groom), 2.4, love: true)])
        case (.ginger, .sheep):       // the best bed on the farm: farm cats do sleep on sheep
            // (Puff turns round and lies down first: the cat gets on from behind, never over its face)
            return .beats([Beat(.to(1, 30, .greet), .act(.stand), 1), Beat(.act(.sit), .away(.cud), 1.4), Beat(.be(.wiggle), .keep, 1), Beat(.perch(.back, .knead), .keep, 3.6), Beat(.act(.lie), .keep, 5, love: true),
                           Beat(.down, .keep, 0.8), Beat(.act(.yawn), .act(.stand), 1.4, answers: "BAA?")])
        case (.siamese, .sheep):      // sheep answer a call, and follow whoever's calling
            return .beats([Beat(.be(.speak), .act(.graze), 1.1, says: "MEOW!"), Beat(.be(.listen), .be(.speak), 1.1, answers: "BAA!"), Beat(.off(34, 28, .sit), .trail(3, 32), 1.6), Beat(.be(.speak), .be(.listen), 1, says: "MEOW?"),
                           Beat(.act(.sit), .be(.speak), 1.3, answers: "BAAA!", love: true)])
        case (.tuxedo, .sheep):       // both say hello forehead first
            return .beats([Beat(.act(.sit), .be(.headDown), 1.2), Beat(.to(-3, 22, .rub), .be(.headDown), 1.8, love: true), Beat(.be(.hopBack), .be(.swat), 0.9), Beat(.to(-3, 22, .rub), .be(.headDown), 1.8), Beat(.act(.sit), .act(.graze), 2)])
        case (.calico, .sheep):       // a calico called Luci gives her sheep a massage before every nap
            return .beats([Beat(.to(-3, 26, .rub), .act(.lie), 1), Beat(.near(-3, 26, .knead), .act(.lie), 4.2, love: true), Beat(.act(.lie), .act(.lie), 3, answers: "BAA~")])
        case (.ginger, .giraffe):     // a giraffe explores its friends with its tongue
            return .beats([Beat(.act(.beg), .act(.stand), 1.2, says: "MRRP?"), Beat(.act(.sit), .be(.boop), 1), Beat(.be(.groomed), .be(.longLick), 2.2), Beat(.act(.groom), .act(.nod), 2.4, answers: "MMMM", love: true)])
        case (.siamese, .giraffe):    // can't see who's meowing, all the way down there
            return .beats([Beat(.be(.speak), .act(.browse), 2, says: "MEOW!"), Beat(.be(.speak), .away(.look), 1.4, says: "MEOWWW!", answers: "?"), Beat(.act(.sit), .act(.stand), 0.8), Beat(.be(.speak), .be(.sniff), 1.6, says: "MEOW!", answers: "OH!"),
                           Beat(.be(.blink), .be(.boop), 1.4, love: true)])
        case (.tuxedo, .giraffe):     // rubs along its legs, back and forth
            return .beats([Beat(.to(-7, 24, .rub), .act(.stand), 1.4), Beat(.off(12, 24, .sit), .act(.nod), 1), Beat(.to(-7, 24, .rub), .act(.nod), 1.4, love: true), Beat(.act(.sit), .be(.boop), 1.4, answers: "HMM~")])
        case (.calico, .giraffe):     // bats at the knobs on its head: up it goes, out of reach
            return .beats([Beat(.act(.sit), .be(.sniff), 1.2), Beat(.be(.dab), .be(.sniff), 0.8), Beat(.act(.beg), .act(.browse), 2.6, says: "MROW!"), Beat(.act(.sit), .be(.sniff), 1.2), Beat(.be(.blink), .be(.sniff), 1.8, love: true)])

        // The dog and the fox
        case (.dalmatian, .dalmatian): return .game(.sniff)
        case (.dalmatian, .fox): return .game(.chase)
        case (.fox, .fox):            // foxes greet with their mouths agape, then stand up and push, paws on each other's chests
            return .beats([Beat(.be(.agape), .be(.agape), 1.4), Beat(.to(-3, 24, .swat), .be(.swat), 2.4, stars: true), Beat(.be(.hopBack), .be(.greet), 0.8), Beat(.act(.mousing), .act(.sit), 4.2), Beat(.act(.pose), .act(.pose), 2, love: true)])
        case (.dalmatian, .turtle):   // the tortoise charges like a slow bulldozer, the dog dodges, every day the same
            var b = [Beat(.be(.bow), .to(4, 14, .greet), 1), Beat(.spring, .act(.nod), 0.9, says: "RUFF!"), Beat(.be(.bow), .to(4, 14, .greet), 1)]
            if again { b += [Beat(.spring, .act(.nod), 0.9), Beat(.be(.bow), .to(4, 14, .greet), 1)] }
            return .beats(b + [Beat(.act(.lie), .to(-1, 12, .boop), 1.6, love: true)])
        case (.dalmatian, .redPanda): // arms up: "I'm huge". The dog lies down so it isn't
            return .beats([Beat(.be(.wag), .be(.hiss), 1.5, says: "WOOF!", answers: "HUFF!"), Beat(.be(.confused), .be(.hiss), 1.2), Beat(.act(.lie), .be(.wary), 1.6), Beat(.keep, .to(-1, 16, .sniff), 1.6), Beat(.act(.lie), .act(.sit), 1.8, love: true)])
        case (.dalmatian, .bat):      // barking up at it, going round after it
            return .beats([Beat(.be(.speak), .loop(30), 1.6, says: "WOOF!"), Beat(.bounce(240), .loop(40), 2.4), Beat(.be(.speak), .above(32, .proud), 1.2, says: "WOOF WOOF!", answers: "EEP!"), Beat(.be(.pant), .hover(8, .greet), 2, love: true)])
        case (.dalmatian, .shark):    // the one just out of the water, and the one that shakes like it is
            return .beats([Beat(.be(.sniff), .act(.chafe), 1.6), Beat(.act(.shakeOff), .act(.stand), 1.4), Beat(.act(.sit), .act(.shakeOff), 1.4, answers: "BLUB!"), Beat(.act(.shakeOff), .act(.shakeOff), 1.4), Beat(.be(.wag), .act(.gape), 1.6, love: true)])
        case (.dalmatian, .rat):      // a big dog makes itself small for a small friend
            return .beats([Beat(.act(.lie), .be(.peek), 1.6), Beat(.keep, .to(0, 24, .sniff), 1.2, love: true), Beat(.be(.wag), .bounce(180), 1.6, answers: "SQUEAK!"), Beat(.be(.bow), .run(.flee), 0.8), Beat(.be(.bow), .to(0, 130, .greet), 1), Beat(.act(.lie), .act(.groom), 2)])
        case (.dalmatian, .sheep):    // the sheepdog's stare; the sheep stamps, and it's the dog that gives way
            return .beats([Beat(.be(.stalkEye), .act(.graze), 1.4), Beat(.to(9, 12, .stalkEye), .be(.listen), 1.2), Beat(.be(.stalkEye), .be(.stamp), 1.5, answers: "BAA!"), Beat(.spring, .be(.headDown), 1), Beat(.be(.bow), .act(.stand), 1.4, love: true), Beat(.act(.sit), .act(.graze), 1.8)])
        case (.dalmatian, .giraffe):  // up for a kiss
            return .beats([Beat(.leap(300, .greet), .act(.stand), 0.9, says: "WOOF!"), Beat(.act(.beg), .be(.boop), 1.4), Beat(.act(.sit), .be(.longLick), 1.8, love: true), Beat(.be(.wag), .act(.stand), 1.4), Beat(.be(.bow), .be(.bow), 1.6)])
        case (.fox, .turtle):         // the hare and the tortoise, with a fox for a hare
            return .beats([Beat(.be(.crouch), .act(.stand), 1, says: "READY?"), Beat(.off(34, 170, .lie), .act(.stand), 1.2), Beat(.act(.lie), .to(3, 22, .greet), 2, says: "ZZZ"), Beat(.act(.lie), .act(.nod), 2, answers: "I WIN."), Beat(.leap(220, .startled), .act(.nod), 1.6)])
        case (.fox, .redPanda):       // two red coats, two big tails: comparing
            return .beats([Beat(.act(.pose), .act(.look), 1.8), Beat(.act(.pose), .act(.groom), 2), Beat(.away(.stand), .act(.sit), 1.3, says: "MINE?"), Beat(.act(.sit), .away(.stand), 1.3, answers: "MINE!"), Beat(.to(-1, 26, .boop), .be(.boop), 1.4, love: true)])
        case (.fox, .bat):            // a fox hunts by ear: it pounces where the squeak was
            return .beats([Beat(.act(.mousing), .hover(24, .speak), 1, answers: "EEP!"), Beat(.keep, .above(44, .proud), 3), Beat(.be(.confused), .hover(20, .greet), 1.4, answers: "UP HERE!"), Beat(.act(.sit), .hover(7, .boop), 1.6, love: true)])
        case (.fox, .shark):          // foxes tease bigger animals: nip in, dart off with a grin
            return .beats([Beat(.to(3, 14, .crouch), .act(.pose), 1.2), Beat(.be(.sniff), .keep, 0.8), Beat(.off(30, 130, .stand), .act(.gape), 1, says: "YIP!"), Beat(.be(.agape), .to(12, 22, .greet), 1.2, says: "HEHEHE"), Beat(.be(.bow), .act(.chafe), 2, love: true)])
        case (.fox, .rat):            // listens for a mouse in the grass; the rat is right behind it
            return .beats([Beat(.away(.mousing), .be(.wary), 2), Beat(.keep, .be(.peek), 2.4), Beat(.away(.look), .behind(1, 24, .sniff), 0.9, says: "?"), Beat(.leap(280, .startled), .act(.rear), 1.2, answers: "BOO!"), Beat(.act(.sit), .bounce(160), 1.6, love: true)])
        case (.fox, .sheep):          // sheep stamp at a fox; this one only came to lie in the grass
            return .beats([Beat(.to(14, 20, .wary), .be(.stamp), 1.5, answers: "BAA!"), Beat(.act(.stretch), .be(.stamp), 1.4), Beat(.act(.lie), .be(.listen), 1.6), Beat(.keep, .to(3, 14, .sniff), 1.4), Beat(.act(.lie), .act(.graze), 2.4, love: true)])
        case (.fox, .giraffe):        // other animals trust a giraffe to see trouble first
            return .beats([Beat(.act(.lie), .act(.browse), 2.4), Beat(.be(.crouch), .away(.look), 1.4, answers: "!"), Beat(.be(.wary), .act(.stand), 1.2, says: "?"), Beat(.act(.lie), .act(.nod), 1.4, answers: "HMM. NO."), Beat(.act(.lie), .act(.cud), 2.6, love: true)])

        // The tortoise
        case (.turtle, .turtle):      // whoever can stretch its neck highest wins; the other pulls its head in
            return .beats([Beat(.to(2, 13, .greet), .act(.stand), 0.6), Beat(.act(.stretch), .act(.stand), 1.4), Beat(.act(.stretch), .act(.stretch), 2.4), Beat(.act(.stretch), .act(.hide), 2, says: "HMM!"), Beat(.act(.nod), .act(.nod), 2.4, love: true)])
        case (.turtle, .redPanda):    // a nose along the shell, then a paw held up hello
            return .beats([Beat(.act(.stand), .to(-2, 22, .sniff), 1.6), Beat(.act(.hide), .be(.sniff), 1.8), Beat(.act(.stretch), .act(.sit), 1.6), Beat(.act(.stand), .be(.dab), 1.2), Beat(.act(.nod), .act(.rear), 2, love: true)])
        case (.turtle, .bat):         // a tortoise stands up tall with its neck out so little finches can clean it. A bat will do
            return .beats([Beat(.act(.stand), .hover(16, .speak), 1.1, answers: "EEP?"), Beat(.act(.stretch), .hover(9, .sniff), 2.2), Beat(.act(.stretch), .above(20, .sniff), 2), Beat(.act(.nod), .hover(0, .greet), 2, says: "AHHH", love: true)])
        case (.turtle, .shark):       // the slowest chase there is
            return .beats([Beat(.act(.look), .act(.gape), 1.2, answers: "CHOMP!"), Beat(.off(13, 11, .stand), .trail(3, 13), 3), Beat(.act(.hide), .to(-1, 12, .sniff), 2), Beat(.act(.hide), .be(.confused), 1.2, answers: "BLUB?"), Beat(.act(.lie), .act(.pose), 2.4, love: true)])
        case (.turtle, .rat):         // taking cover behind the biggest shell in the room
            return .beats([Beat(.act(.stand), .to(0, 90, .wary), 0.8, answers: "EEK!"), Beat(.act(.look), .be(.wary), 1.8), Beat(.act(.nod), .be(.peek), 2, says: "SAFE."), Beat(.act(.stand), .act(.groom), 2, love: true)])
        case (.turtle, .sheep):       // a head rested on a tortoise's shell, then a nap side by side
            return .beats([Beat(.act(.stand), .to(-3, 24, .sniff), 1.2), Beat(.act(.stand), .be(.headDown), 2.2, love: true), Beat(.act(.lie), .act(.cud), 4, answers: "BAA~")])
        case (.turtle, .giraffe):     // the longest necks in the family, one of them all the way down for a slow blink
            return .beats([Beat(.act(.stretch), .act(.look), 1.8), Beat(.act(.stretch), .be(.sniff), 1.8, says: "HMM."), Beat(.be(.blink), .be(.boop), 1.6), Beat(.act(.nod), .act(.nod), 3.2, answers: "HMMM.", love: true)])

        // The red panda
        case (.redPanda, .redPanda):  // the invitation, answered, and a wrestle
            return .beats([Beat(.be(.invite), .act(.sit), 1.4), Beat(.be(.invite), .be(.invite), 1.2, says: "HUFF!", answers: "HUFF!"), Beat(.to(-3, 90, .swat), .be(.swat), 2.4, stars: true), Beat(.be(.hopBack), .act(.sit), 0.8), Beat(.act(.groom), .act(.groom), 2.4, love: true)])
        case (.redPanda, .bat):       // arms up to catch it, and it comes down into them
            return .beats([Beat(.act(.rear), .above(38, .greet), 1), Beat(.be(.invite), .above(33, .greet), 1.6), Beat(.be(.invite), .above(40, .proud), 1.2, answers: "HEE!"), Beat(.act(.sit), .hover(5, .boop), 1.8, love: true)])
        case (.redPanda, .shark):     // open wide: a yawn is catching
            return .beats([Beat(.act(.sit), .be(.agape), 1.4), Beat(.act(.yawn), .act(.stand), 1.4), Beat(.act(.sit), .act(.gape), 1.6), Beat(.be(.startled), .act(.gape), 1, says: "EEP!"), Beat(.act(.sit), .act(.pose), 2, love: true)])
        case (.redPanda, .rat):       // stand up tall, both of them, one a good deal taller
            return .beats([Beat(.act(.rear), .act(.sit), 1.3), Beat(.act(.rear), .act(.rear), 1.6, answers: "SQUEAK!"), Beat(.act(.sit), .act(.rear), 1), Beat(.act(.groom), .act(.groom), 3, love: true)])
        case (.redPanda, .sheep):     // red pandas like it cold and wrapped in fluff
            return .beats([Beat(.to(-3, 22, .sniff), .act(.stand), 1.4), Beat(.be(.rub), .act(.stand), 1.6, says: "FLUFFY"), Beat(.act(.sit), .act(.lie), 1.2), Beat(.act(.lie), .act(.lie), 3.4, answers: "BAA~", love: true)])
        case (.redPanda, .giraffe):   // the giraffe drops leaves, the red panda sits up and nibbles them from its paws
            return .beats([Beat(.act(.sit), .act(.browse), 2.8), Beat(.be(.nibble), .act(.browse), 3, crumbs: true), Beat(.be(.nibble), .be(.sniff), 1.6, crumbs: true), Beat(.act(.rear), .act(.nod), 1.6, love: true)])

        // The bat
        case (.bat, .bat):            // round each other, then close enough to sniff
            return .beats([Beat(.hover(22, .speak), .hover(12, .listen), 1.3, says: "EEP!"), Beat(.hover(12, .listen), .hover(22, .speak), 1.3, answers: "EEP EEP!"), Beat(.loop(34), .hover(8, .listen), 2.4), Beat(.hover(8, .boop), .hover(8, .boop), 1.6, love: true)])
        case (.bat, .shark):          // jumping at what flies past, and missing
            return .beats([Beat(.above(26, .proud), .be(.listen), 1.2), Beat(.above(36, .proud), .leap(260, .agape), 0.8, answers: "CHOMP!"), Beat(.above(26, .proud), .be(.listen), 1, says: "HEE!"), Beat(.above(36, .proud), .leap(260, .agape), 0.8, answers: "CHOMP!"),
                           Beat(.hover(10, .greet), .act(.pose), 2, love: true)])
        case (.bat, .rat):            // the Germans call a bat a flutter-mouse; the mouse would like a go
            return .beats([Beat(.hover(10, .listen), .act(.rear), 1.3), Beat(.hover(18, .proud), .bounce(230), 2.2, answers: "ME TOO!"), Beat(.hover(0, .greet), .act(.sit), 1.2), Beat(.hover(0, .boop), .be(.boop), 1.5, love: true)])
        case (.bat, .sheep):          // roosts on the warm fleece, wings wrapped round
            return .beats([Beat(.above(30, .listen), .act(.stand), 1), Beat(.perch(.back, .stand), .act(.stand), 0.8), Beat(.act(.lie), .act(.cud), 4.5, love: true), Beat(.down, .act(.stand), 0.8, answers: "BAA?")])
        case (.bat, .giraffe):        // the one friend who's up there too: eye to eye, and a lick
            return .beats([Beat(.hover(30, .listen), .act(.stand), 1.2), Beat(.hover(24, .speak), .act(.look), 1.2, says: "EEP!"), Beat(.hover(13, .groomed), .act(.groom), 1.8, love: true), Beat(.loop(46), .act(.browse), 2.6)])

        // The shark
        case (.shark, .shark):        // sharks that are friends swim one behind the other, and take turns in front
            return .beats([Beat(.off(28, 26, .stand), .trail(2, 30), 1.6), Beat(.act(.gape), .act(.stand), 1.2, says: "BLUB!"), Beat(.trail(2, 30), .off(28, 26, .stand), 1.6), Beat(.act(.stand), .act(.gape), 1.2, answers: "BLUB!"), Beat(.act(.chafe), .act(.chafe), 2.2, love: true)])
        case (.shark, .rat):          // how close dare it go?
            return .beats([Beat(.act(.pose), .to(8, 22, .peek), 1), Beat(.keep, .to(1, 14, .sniff), 1), Beat(.keep, .off(14, 130, .rear), 1, answers: "HEE!"), Beat(.keep, .to(0, 16, .boop), 1), Beat(.act(.gape), .run(.flee), 1, says: "CHOMP!"), Beat(.act(.stand), .act(.rear), 1.6, answers: "AGAIN!", love: true)])
        case (.shark, .sheep):        // tries a bite of the grass
            return .beats([Beat(.act(.look), .act(.graze), 1.6), Beat(.to(3, 20, .munch), .act(.graze), 2), Beat(.act(.shakeOff), .be(.listen), 1.2, says: "PFFT!"), Beat(.act(.stand), .be(.speak), 1.2, answers: "BAA HA!"), Beat(.act(.pose), .act(.graze), 2, love: true)])
        case (.shark, .giraffe):      // leaps like a shark out of the sea, nearly as high as a giraffe
            return .beats([Beat(.act(.gaze), .act(.browse), 1.6), Beat(.leap(420, .proud), .act(.look), 1.1, says: "TALL!"), Beat(.leap(460, .proud), .act(.look), 1.2), Beat(.act(.stand), .be(.boop), 1.5, answers: "HMM!", love: true)])

        // The rat
        case (.rat, .rat):            // rat play: go for the nape, roll, let the other one win, squeak with joy
            return .beats([Beat(.act(.rear), .act(.rear), 0.9), Beat(.to(-2, 120, .pounce), .be(.tagged), 0.9, says: "HEE!"), Beat(.be(.tagged), .be(.swat), 1, answers: "HEE!"), Beat(.be(.swat), .be(.swat), 1.4), Beat(.bounce(190), .bounce(190), 1.4),
                           Beat(.be(.groom), .be(.groomed), 2, love: true)])
        case (.rat, .sheep):          // a boop; then it tidies the sheep's curls (it only rides when you put it up there)
            return .beats([Beat(.to(-1, 28, .sniff), .be(.boop), 1.4, love: true), Beat(.be(.groom), .act(.lie), 2.8), Beat(.act(.sit), .act(.lie), 2, answers: "BAA~")])
        case (.rat, .giraffe):        // hello? Down here!
            return .beats([Beat(.act(.rear), .act(.browse), 1.8, says: "HELLO?"), Beat(.bounce(240), .away(.look), 1.8, says: "DOWN HERE!", answers: "?"), Beat(.act(.rear), .be(.sniff), 1.6, answers: "OH!"), Beat(.be(.boop), .be(.boop), 1.4, love: true)])

        // The sheep and the giraffe
        case (.sheep, .sheep):        // back a few steps, heads down, and bonk
            var b = [Beat(.off(8, 26, .stand), .off(8, 26, .stand), 0.6), Beat(.to(-1, 100, .headDown), .be(.headDown), 0.3), Beat(.be(.swat), .be(.swat), 0.9, stars: true)]
            if again { b += b }
            return .beats(b + [Beat(.act(.graze), .act(.graze), 3, love: true)])
        case (.sheep, .giraffe):      // a lamb once taught a baby rhino to prance. The giraffe has a go
            return .beats([Beat(.bounce(260), .act(.look), 1.8, says: "BAA!"), Beat(.be(.listen), .leap(200, .proud), 1), Beat(.bounce(260), .bounce(170), 2.2), Beat(.act(.graze), .act(.browse), 3, love: true)])
        case (.giraffe, .giraffe):    // necking: rubbing, leaning, a slow swing each, and no hard feelings
            return .beats([Beat(.be(.lean), .be(.lean), 1.8), Beat(.be(.swat), .be(.lean), 1.6), Beat(.be(.lean), .be(.swat), 1.6), Beat(.be(.lean), .be(.lean), 1.6, love: true), Beat(.act(.browse), .act(.browse), 3)])

        default: return nil
        }
    }
}
