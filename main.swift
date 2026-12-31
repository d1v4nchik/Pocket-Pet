// Pocket Pet — a little pixel pet (a goose, cats or a dalmatian) that lives on your desktop.
//
// They wander, type along with you, watch videos with popcorn,
// listen to music in headphones, nap when you're away, and wake up when you're back.
// Feed it, pet it, dress it up, throw it around, turn off gravity, or ask it what's on your calendar.
//
// Privacy: typing is detected from the system keystroke counter (never the keys themselves).

import Cocoa
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let world = World()
    private var up = false, clicked = false
    func applicationDidFinishLaunching(_ notification: Notification) {
        world.start()
        up = true
        if clicked { DispatchQueue.main.async { self.world.openFocus() } }
    }
    /// A click on the Mac widget. It can come before the app is up, when the click is what opened it.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(where: { $0.scheme == FocusGlance.scheme && $0.host == "focus" }) else { return }
        if up { world.openFocus() } else { clicked = true }
    }
    func applicationWillTerminate(_ notification: Notification) { world.save() }
    /// Opening the app again (Spotlight, Finder) while it runs: bring the pet back, or open its menu.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        world.summon()
        return false
    }
}

let args = CommandLine.arguments
if let i = args.firstIndex(of: "--sheet"), i + 1 < args.count {
    if i + 3 < args.count { sheetHat = Hat(rawValue: args[i + 3]); sheetGlasses = Glasses(rawValue: args[i + 3]) }
    renderSheet(args[i + 1], only: i + 2 < args.count ? args[i + 2] : nil)
    exit(0)
}
if let i = args.firstIndex(of: "--panel"), i + 2 < args.count {
    MainActor.assumeIsolated { renderPanel(args[i + 1], tab: Int(args[i + 2]) ?? 0) }
    exit(0)
}
if let i = args.firstIndex(of: "--ics"), i + 1 < args.count, let text = try? String(contentsOfFile: args[i + 1], encoding: .utf8) {
    for e in ICSCalendar.parse(text) { print(e.start, e.end, e.allDay ? "all-day" : "", e.title) }
    exit(0)
}
if args.contains("--agenda") {     // checks the Google sign-in: prints how many events it can see today and tomorrow
    var loaded = false
    DispatchQueue.global().async { Secrets.load(); DispatchQueue.main.async { loaded = true } }
    while !loaded { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
    let g = Google()
    g.loadSecrets()
    g.refreshEvents {
        print("signed in: \(g.signedIn), has client: \(g.hasClient), events: \(g.events.count), status: \(g.status)")
        g.diagnose { print("google says:", $0) }
        let df = DateFormatter(); df.dateFormat = "EEE HH:mm"
        for e in g.events { print(" ", df.string(from: e.start), "-", df.string(from: e.end), e.allDay ? "allday" : "", "[\(sanitize(e.title))]", e.title.count) }
        let a = Agenda.build(g.events)
        print(a.date, a.allDay, a.empty ?? "", "more:", a.more)
        for r in a.rows + a.tomorrow { print("  ", r.time, "|", r.title, r.until ?? "") }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { exit(0) }
    }
    RunLoop.main.run(until: Date().addingTimeInterval(20))
    print("timed out"); exit(1)
}
if let i = args.firstIndex(of: "--bubble-shot"), i + 2 < args.count {
    // a speech bubble with these lines, as the pet would say them (to check other scripts)
    let lines = args[(i + 2)...].map(sanitize)
    let px: CGFloat = 4
    let sz = bubbleSize(lines, px: px)
    let W = Int(sz.width) + 8, H = Int(sz.height) + 20
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(CGColor(gray: 0.85, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    ctx.setShouldAntialias(false)
    drawBubble(ctx, lines, bx: 4, by: 4, tipX: CGFloat(W / 2), px: px, tailUp: false)
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
    print(lines)
    exit(0)
}
if args.contains("--play-count-test") {
    // how often four pets get together to play, with gravity on and off (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let keys = ["multiPets", "companions", "pet", "gravity", "restingPets"]
        let saved = keys.map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(true)
        w.changeSpecies(to: .ginger)
        for c in w.companions { w.toggleCompanion(c.species) }
        for sp in [Species.dalmatian, .fox, .rat] { w.toggleCompanion(sp) }
        w.idleSecs = 5; w.stillness = 0
        for on in [true, false] {
            w.setGravity(on)
            var games = 0, had = Set<ObjectIdentifier>(), stuck = 0
            for _ in 0..<(30 * 60 * 10) {
                w.t += 0.1; w.updateStats(0.1)
                for q in w.pets { q.fullness = 80; q.energy = 80; q.happiness = 80; q.update(0.1) }
                for q in w.pets {
                    let id = ObjectIdentifier(q)
                    if q.game != nil && !had.contains(id) { games += 1; had.insert(id) } else if q.game == nil { had.remove(id) }
                    if q.mode == .social && q.edge != 0 { stuck += 1 }
                }
            }
            print("gravity \(on ? "on " : "off"): \(games) games in 30 minutes, \(stuck) frames playing off the floor")
        }
    }
    exit(0)
}
if args.contains("--crowd-cost") {
    // what a full desktop costs: the processor time ten minutes of five pets take, then of every pet there is, playing
    // for three minutes and then left alone (nothing's shown; your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let keys = ["multiPets", "companions", "pet", "gravity", "restingPets", "playTogether", "studying", "goCrazy", "stillness"]
        let saved = keys.map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        for everyone in [false, true] {
            let w = World()
            w.hidden = true
            w.load()
            w.setGravity(true); w.setGoCrazy(true)
            w.playTogether = true; w.stillness = 0
            if w.studying { w.toggleStudy() }
            w.sendOthersHome()
            w.changeSpecies(to: .sheep)
            for sp in everyone ? Species.lineup : [.giraffe, .rat, .fox, .goose] where sp != .sheep { w.toggleCompanion(sp) }
            let from = clock(), dt = 1.0 / 30
            w.lastPlay = w.t
            for _ in 0..<Int(600 / dt) {
                w.t += dt; w.idleSecs = 5
                for q in w.pets { q.fullness = 90; q.energy = 90; q.happiness = 80; q.step(dt) }
            }
            let secs = Double(clock() - from) / Double(CLOCKS_PER_SEC)
            print("\(w.pets.count) pets: \(String(format: "%.1f", secs)) s of processor time in 600 s, \(String(format: "%.2f", secs / 6))%")
        }
    }
    exit(0)
}
if args.contains("--crowd-test") {
    // a crowd of pets with a butterfly, a ball, music, typing, a video and a nap: how long any two rest on top of each
    // other, and how often one flips round or starts and stops in a flicker (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let keys = ["multiPets", "companions", "pet", "gravity", "restingPets", "playTogether", "studying", "goCrazy"]
        let saved = keys.map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setGravity(true)
        w.setMultiPets(true)
        w.playTogether = true; w.stillness = 0
        if w.studying { w.toggleStudy() }
        for c in w.companions { w.toggleCompanion(c.species) }
        w.changeSpecies(to: .sheep)
        w.goCrazy = args.contains("all")                      // `--crowd-test all`: every pet there is
        for sp in w.goCrazy ? Species.lineup.filter({ $0 != .sheep }) : [.giraffe, .rat, .fox, .ginger, .goose] { w.toggleCompanion(sp) }
        print("pets: \(w.pets.map { $0.species.rawValue })")
        let dt = 1.0 / 30
        func play(_ name: String, _ secs: Double, _ each: () -> Void) {
            var stacked = 0.0, settled = 0.0, flips = 0, flickers = 0
            var last: [ObjectIdentifier: (facing: Int, turned: Double, moving: Bool, changed: Double)] = [:]
            for k in 0..<Int(secs / dt) {
                w.t += dt; w.idleSecs = 5
                each()
                for q in w.pets { q.fullness = 90; q.energy = 90; q.happiness = 80; q.update(dt) }
                for it in w.items where !it.gone { it.update(dt, world: w) }
                w.items.removeAll { $0.gone }
                for q in w.pets where q.mode != .social {
                    let id = ObjectIdentifier(q)
                    var l = last[id] ?? (facing: q.facing, turned: -9.0, moving: q.moving, changed: -9.0)
                    if q.facing != l.facing { if w.t - l.turned < 0.3 { flips += 1 }; l.facing = q.facing; l.turned = w.t }
                    if q.moving != l.moving { if w.t - l.changed < 0.2 { flickers += 1 }; l.moving = q.moving; l.changed = w.t }
                    last[id] = l
                }
                let ps = w.pets
                var any = false
                for i in 0..<ps.count { for j in (i + 1)..<ps.count {
                    let a = ps[i], b = ps[j]
                    if a.mode != .social && b.mode != .social && !a.moving && !b.moving && !a.inAir && !b.inAir && a.edge == b.edge
                        && hypot(a.x - b.x, a.y - b.y) < (a.bodyHalf + b.bodyHalf) * 0.8 { any = true }
                } }
                if any { stacked += dt; if Double(k) * dt > secs - 5 { settled += dt } }
            }
            let f = { (v: Double) in String(format: "%.1f", v) }
            print("\(name): \(Int(secs)) s, stacked \(f(stacked)) s (\(f(settled)) s of the last 5), quick flips \(flips), start-stop flickers \(flickers), now \(w.pets.map { "\($0.mode)" }.joined(separator: " "))")
        }
        func heap() {                                    // everyone on one spot, as after a chase
            for q in w.pets { q.food = nil; q.pal = nil; q.game = nil; q.setMode(.idle); q.x = 800; q.nextSocial = w.t + 999 }
        }
        func quiet() { for q in w.pets { q.nextSocial = w.t + 999 } }
        play("coming down", 25) { quiet() }
        for on in [true, false] {
            w.setGravity(on)
            print("gravity \(on ? "on" : "off")")
            play("  settling in", 15) { quiet() }
            w.releaseButterfly()
            play("  butterfly", 21) { quiet() }
            play("  after the butterfly", 20) { quiet() }
            w.throwBall()
            play("  ball", 30) { quiet() }
            for it in w.items { it.close() }
            play("  after the ball", 20) { quiet() }
            if on {
                heap(); play("  all on one spot, idle", 20) { quiet() }
                heap(); w.musicPlaying = true; w.musicStartedAt = w.t
                play("  all on one spot, music", 20) { quiet() }
                w.musicPlaying = false; play("  music off", 5) { quiet() }
                heap(); for q in w.pets { w.toggleNap(for: q); if w.modesTogether { break } }
                play("  all on one spot, nap", 12) { quiet() }
                for q in w.pets where q.isAsleep { q.forcedNap = false; q.setMode(.idle) }
            }
            // a video while one pet's fast asleep right where the others would sit, and later one more nodding off
            let a = w.area(near: CGPoint(x: 800, y: 0))
            for q in w.pets { q.food = nil; q.pal = nil; q.game = nil; q.setMode(.idle) }
            play("  before the video", 6) { quiet() }
            let sleeper = w.pets[3]
            for corner in [true, false] {
                sleeper.forcedNap = true; sleeper.napUntil = .infinity; sleeper.setMode(.sleeping)
                sleeper.x = corner ? a.minX + 260 : a.maxX - 260
                if !on { sleeper.p = sleeper.perimeterP(nearX: sleeper.x, y: a.minY) }
                w.videoFrame = CGRect(x: a.minX + 200, y: a.minY + 200, width: a.width - 400, height: a.height - 300)
                w.videoPID = 1
                play("  video, one asleep at the \(corner ? "left" : "right") corner", 25) { quiet(); w.lastVideoSeen = w.t }
                print("     from the left: \(w.pets.sorted { $0.x < $1.x }.map { "\($0.species.rawValue) \(Int($0.x)) \($0.mode)" }.joined(separator: ", "))")
                w.videoPID = nil; w.videoFrame = nil; w.lastVideoSeen = -1000
                w.releaseButterfly()
                play("  butterfly, that one still asleep", 21) { quiet() }
                for it in w.items { it.close() }
                sleeper.forcedNap = false; sleeper.setMode(.idle)
                play("  after", 8) { quiet() }
            }
            play("  left alone, playing", 180) {}
        }
        w.setGravity(true)
    }
    exit(0)
}
if args.contains("--mode-test") {
    // pressing nap, study or gravity while a pet is still coming down, or while it's napping: does it end up doing what
    // you asked once it's down, without starting its fall over? (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let keys = ["multiPets", "companions", "pet", "gravity", "restingPets", "studying", "napLength"]
        let saved = keys.map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(false)
        w.idleSecs = 5; w.stillness = 0; w.napLength = 0
        if w.studying { w.toggleStudy() }
        func run(_ secs: Double, _ each: () -> Void = {}) {
            for _ in 0..<Int(secs * 10) { w.t += 0.1; w.updateStats(0.1); for q in w.pets { q.update(0.1) }; each() }
        }
        func drop(_ p: Pet) {            // let go high up, as if you'd dragged it there
            p.forcedNap = false; p.afterLand = nil; p.setMode(.idle)
            let a = p.area()
            p.y = a.maxY - 200; p.vx = 0; p.vy = 0; p.startFalling()
        }
        for sp in [Species.sheep, .giraffe, .ginger, .parrot, .bat] {
            w.setGravity(true)
            w.changeSpecies(to: sp)
            let p = w.pet!
            run(8)
            // 1. nap pressed mid-fall: keeps falling the same way, and sleeps once down
            drop(p); run(0.4)
            let fallMode = p.mode
            var restarts = 0, lastVy = p.vy
            w.toggleNap(for: p)
            let iconSays = p.napping
            run(15) { if p.mode == .glide && p.vy == 0 && lastVy < -50 && !p.onLedge && !p.feetDown { restarts += 1 }; lastVy = p.vy }   // (the giraffe's feet land before its head does)
            print("\(sp): nap while \(fallMode): button shows asleep \(iconSays), fall restarted \(restarts)x, now \(p.mode) forced \(p.forcedNap)")
            // 2. gravity off and back on while napping: still asleep when it's settled
            w.setGravity(false); run(10)
            let offMode = p.mode
            w.setGravity(true); run(15)
            print("   napping, gravity off -> \(offMode), back on -> \(p.mode) (asleep \(p.isAsleep), edge \(p.edge))")
            w.toggleNap(for: p); run(4)
            // 3. nap then wake again before it's down: no surprise nap after landing
            drop(p); run(0.3); w.toggleNap(for: p); run(0.2); w.toggleNap(for: p); run(15)
            print("   nap then wake mid-fall: \(p.mode), forced \(p.forcedNap)")
            // 4. study switched on mid-fall
            drop(p); run(0.3); w.toggleStudy(); run(15)
            print("   study on mid-fall: \(p.mode)")
            w.toggleStudy(); run(3)
            // 5. gravity turned off mid-fall with a nap waiting
            drop(p); run(0.3); w.toggleNap(for: p); w.setGravity(false); run(15)
            print("   nap, then gravity off mid-fall: \(p.mode) (asleep \(p.isAsleep))")
            w.toggleNap(for: p); run(4)
        }
        w.setGravity(true)
    }
    exit(0)
}
if args.contains("--bat-test") {
    // the bat: free flight with gravity off, flying down for a snack with gravity on; and feeding a pet that isn't
    // the main one (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let keys = ["multiPets", "companions", "pet", "gravity", "restingPets"]
        let saved = keys.map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(false)
        w.changeSpecies(to: .bat)
        let bat = w.pet!
        w.idleSecs = 5; w.stillness = 0
        func run(_ secs: Double, _ each: () -> Void = {}) {
            for _ in 0..<Int(secs * 10) {
                w.t += 0.1; w.updateStats(0.1); for q in w.pets { q.update(0.1) }
                for it in w.items where !it.gone { it.update(0.1, world: w) }
                w.items.removeAll { $0.gone }; each()
            }
        }
        w.setGravity(true); run(10)
        print("gravity on: edge \(bat.edge) (2 = hanging from the top), in the air: \(bat.inAir), mode \(bat.mode)")
        w.setGravity(false)
        var air = 0.0, flights = 0, wasAir = false, xs = Set<Int>(), ys = Set<Int>()
        run(180) {
            if bat.inAir { air += 0.1; xs.insert(Int(bat.x / 100)); ys.insert(Int(bat.y / 100)) }
            if bat.inAir && !wasAir { flights += 1 }
            wasAir = bat.inAir
        }
        print("gravity off, 3 minutes: \(flights) flights, flying \(Int(air / 1.8))% of the time, over \(xs.count)x\(ys.count) squares of 100 pt, now \(bat.mode) edge \(bat.edge)")
        w.setGravity(true); run(20)
        print("gravity back on: in the air \(bat.inAir), edge \(bat.edge), mode \(bat.mode)")
        bat.fullness = 40
        w.feed(.berry)
        var ate = false, wentDown = false, secs = 0.0
        let before = bat.fullness
        run(40) { secs += 0.1; if bat.inAir { wentDown = true }; if bat.fullness > before && !ate { ate = true; print("  ate the berries after \(String(format: "%.1f", secs)) s") } }
        print("snack on the floor: flew down \(wentDown), ate it \(ate), food left \(w.items.filter { $0.isFood && !$0.gone }.count), back home: edge \(bat.edge) in air \(bat.inAir)")
        // several pets: food for a pet that isn't the main one goes to that pet
        w.setMultiPets(true)
        w.changeSpecies(to: .ginger)
        for c in w.companions { w.toggleCompanion(c.species) }
        w.toggleCompanion(.turtle)
        let main = w.pet!, panda = w.companions[0]
        run(8)
        main.fullness = 40; panda.fullness = 40
        let m0 = main.fullness, p0 = panda.fullness
        w.feed(.berry, for: panda)
        run(30)
        print("fed the turtle (not the main pet): turtle \(Int(p0)) -> \(Int(panda.fullness)), main pet \(Int(m0)) -> \(Int(main.fullness))")
        // a full pet leaves food alone, and the food goes away
        main.fullness = 95; panda.fullness = 95
        w.feed(.fish)
        run(5); let claimed = w.items.contains { $0.claim != nil }
        run(60)
        print("food nobody's hungry for: claimed \(claimed), still there after a minute: \(w.items.contains { $0.isFood })")
        // each pet's meters change on its own
        let before2 = (main.fullness, panda.fullness); run(120)
        print("two minutes later, food: main \(String(format: "%.2f", before2.0 - main.fullness)) down, turtle \(String(format: "%.2f", before2.1 - panda.fullness)) down")
        // nap and modes: all pets together, or just the one
        let savedTogether = w.modesTogether
        w.modesTogether = true
        for q in w.pets where q.isAsleep { q.forcedNap = false; q.setMode(.idle) }      // both awake to start with
        w.toggleNap(for: main); run(4)
        print("together on, nap: main asleep \(main.isAsleep), turtle asleep \(panda.isAsleep)")
        w.toggleNap(for: main); run(4)
        w.modesTogether = false
        for q in w.pets where q.isAsleep { q.forcedNap = false; q.setMode(.idle) }
        w.toggleNap(for: panda); run(4)
        print("together off, nap the turtle: main asleep \(main.isAsleep), turtle asleep \(panda.isAsleep)")
        w.toggleNap(for: panda); run(4)
        w.cycleStillness(for: panda); w.cycleStillness(for: panda); run(3)
        print("together off, turtle to study: turtle \(panda.mode), main \(main.mode)")
        w.modesTogether = savedTogether
    }
    exit(0)
}
if args.contains("--social-test") {
    // every scene for each pair of species: does it play out, finish, and leave both pets free? (settings put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let saved = ["multiPets", "companions", "pet", "playTogether", "restingPets"].map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(true)
        w.playTogether = true; w.idleSecs = 5; w.stillness = 0
        // picture strips of each scene, saved where SOCIAL_SHOTS points (one PNG per pair of species)
        let shots = ProcessInfo.processInfo.environment["SOCIAL_SHOTS"]
        func frame(_ ps: [Pet]) -> CGImage? {
            let mid = (ps[0].x + ps[1].x) / 2, W = 360, H = 112
            guard let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.setFillColor(CGColor(red: 0.93, green: 0.93, blue: 0.95, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            ctx.setFillColor(CGColor(red: 0.5, green: 0.5, blue: 0.55, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: 4))
            ctx.interpolationQuality = .none
            for q in ps { if let im = q.spriteImage() {
                let cxp = (q.x - mid) / w.scale * 2 + CGFloat(W) / 2
                let k = q.s / w.scale                                   // drawn at its own size (the rat is smaller)
                ctx.draw(im, in: CGRect(x: cxp - CGFloat(im.width) * k / 2, y: 4 + q.hopY / w.scale * 2 - 2, width: CGFloat(im.width) * k, height: CGFloat(im.height) * k))
            } }
            return ctx.makeImage()
        }
        func sheet(_ rows: [[CGImage]], _ name: String) {
            guard let dir = shots, !rows.isEmpty else { return }
            let cols = rows.map(\.count).max() ?? 1, W = 360, H = 112, k = 2
            guard let ctx = CGContext(data: nil, width: cols * W * k, height: rows.count * H * k, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: cols * W * k, height: rows.count * H * k))
            ctx.interpolationQuality = .none
            for (r, row) in rows.enumerated() { for (c, im) in row.enumerated() {
                ctx.draw(im, in: CGRect(x: c * W * k + 2, y: (rows.count - 1 - r) * H * k + 2, width: W * k - 4, height: H * k - 4))
            } }
            guard let out = ctx.makeImage(), let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(dir)/\(name).png") as CFURL, "public.png" as CFString, 1, nil) else { return }
            CGImageDestinationAddImage(dest, out, nil); CGImageDestinationFinalize(dest)
        }
        let pairs: [(Species, Species, [Game])] = [
            (.ginger, .siamese, [.boop, .groom, .fight]), (.dalmatian, .fox, [.boop, .sniff, .chase, .fight]),
            (.calico, .fox, [.wary, .hiss]), (.dalmatian, .tuxedo, [.wary, .hiss, .snub]),
            (.goose, .ginger, [.honk, .boop]), (.fox, .goose, [.honk]), (.parrot, .dalmatian, [.mimic]), (.calico, .parrot, [.mimic]),
            (.redPanda, .ginger, [.fight, .groom]), (.redPanda, .dalmatian, [.hiss]), (.goose, .redPanda, [.honk]),
            (.ginger, .rat, [.mouse, .mouse, .mouse, .mouse]), (.rat, .tuxedo, [.mouse]), (.rat, .dalmatian, [.sniff, .chase]),
            (.rat, .fox, [.sniff, .boop]), (.sheep, .rat, [.ride, .ride]), (.rat, .sheep, [.ride]),
            (.giraffe, .fox, [.boop, .sniff, .fight, .chase]), (.giraffe, .ginger, [.boop, .wary])]
        for (a, b, games) in pairs {
            var plots = a == .ginger ? [0, 1, 3, 0] : [2]
            for c in w.companions { w.toggleCompanion(c.species) }
            w.changeSpecies(to: a); w.toggleCompanion(b)
            let p = w.pet!, f = w.companions[0]
            var rows: [[CGImage]] = []
            for g in games {
                p.x = 700; f.x = 1000
                for q in w.pets { q.food = nil; q.pal = nil; q.game = nil; q.setMode(.idle); q.happiness = 90; q.energy = 90; q.fullness = 90 }
                for _ in 0..<60 { w.t += 0.1; for q in w.pets { q.update(0.1) } }      // settle on the floor
                for q in w.pets { q.setMode(.idle); q.nextSocial = w.t + 999 }
                let plot = g == .mouse ? plots.removeFirst() : 0
                if plot == 3 { f.x = p.x + 40 * w.scale }
                p.start(g, with: f, plot: plot)
                var kinds: [String] = [], secs = 0.0, closest = CGFloat.infinity
                var row: [CGImage] = [], state = "", snapAt = -1.0
                while (p.mode == .social || f.mode == .social) && secs < 45 {
                    w.t += 0.05; secs += 0.05
                    for q in w.pets { q.update(0.05) }
                    let now = "\(p.social)\(f.social)\(p.mode)\(f.mode)\(p.moving)\(f.moving)"
                    if now != state { state = now; snapAt = secs + 0.3 }
                    if snapAt > 0 && secs >= snapAt && row.count < 8 { snapAt = -1; if let im = frame([p, f]) { row.append(im) } }
                    for q in [p, f] where q.mode == .social {
                        let k = "\(q === p ? "A" : "B").\(q.social)"
                        if kinds.last != k && !kinds.suffix(4).contains(k) { kinds.append(k) }
                    }
                    closest = min(closest, abs(p.x - f.x))
                }
                let clean = p.pal == nil && f.pal == nil && p.mode != .social && f.mode != .social
                print("\(a.rawValue)+\(b.rawValue) \(g)\(g == .mouse ? " plot \(plot)" : ""): \(String(format: "%.1f", secs))s \(clean ? "ok" : "STUCK") closest \(Int(closest / w.scale)) cells -> \(kinds.joined(separator: " "))")
                // afterwards: do they step apart instead of staying on top of each other?
                for _ in 0..<200 { w.t += 0.1; for q in w.pets { q.update(0.1) } }
                let gap = abs(p.x - f.x) / w.scale
                print("   20 s later: \(Int(gap)) cells apart, modes \(p.mode) / \(f.mode)")
                rows.append(row)
            }
            sheet(rows, "\(a.rawValue)-\(b.rawValue)")
        }
        // dropping the rat onto the sheep: it should end up on the sheep's head, then hop down and carry on
        do {
            for c in w.companions { w.toggleCompanion(c.species) }
            w.changeSpecies(to: .rat); w.toggleCompanion(.sheep)
            let rat = w.pet!, sheep = w.companions[0]
            sheep.x = 900; rat.x = 1300
            for q in w.pets { q.food = nil; q.pal = nil; q.game = nil; q.setMode(.idle); q.nextSocial = w.t + 999 }
            for _ in 0..<60 { w.t += 0.1; for q in w.pets { q.update(0.1) } }
            for q in w.pets { q.setMode(.idle) }
            rat.x = sheep.x + 4 * w.scale; rat.y = sheep.y + 14 * sheep.s
            let found = rat.sheepUnder() === sheep
            if found { rat.hopOnto(sheep) }
            var secs = 0.0, onTop = 0.0, row: [CGImage] = []
            while (rat.mode == .social || sheep.mode == .social) && secs < 45 {
                w.t += 0.05; secs += 0.05
                for q in w.pets { q.update(0.05) }
                if rat.rideHop >= 1 { onTop += 0.05 }
                if row.count < 6 && Int(secs / 0.05) % 30 == 6, let im = frame([rat, sheep]) { row.append(im) }
            }
            print("rat dropped on sheep: found \(found), \(String(format: "%.1f", secs))s, on its head \(String(format: "%.1f", onTop))s, \(rat.pal == nil && sheep.pal == nil && rat.riding == nil ? "ok" : "STUCK")")
            sheet([row], "rat-drop-sheep")
        }
        // left alone for five minutes with three pets: which scenes happen, and how long any two stand stacked
        for c in w.companions { w.toggleCompanion(c.species) }
        w.changeSpecies(to: .ginger); w.toggleCompanion(.siamese); w.toggleCompanion(.dalmatian)
        for q in w.pets { q.nextSocial = w.t + Double.random(in: 5...20) }
        var games: [String: Int] = [:], stacked = 0.0
        for _ in 0..<3000 {
            w.t += 0.1
            for q in w.pets {
                let before = q.game
                q.update(0.1)
                if let g = q.game, before == nil { games["\(g)", default: 0] += 1 }
            }
            let ps = w.pets
            for i in 0..<ps.count { for j in (i + 1)..<ps.count {
                let a = ps[i], b = ps[j]
                if a.mode != .social && b.mode != .social && a.mode != .walk && b.mode != .walk && !(a.isAsleep && b.isAsleep)
                    && abs(a.x - b.x) < a.bodyHalf + b.bodyHalf { stacked += 0.1 }
            } }
        }
        print("five minutes, three pets: scenes \(games.sorted { $0.key < $1.key }), stacked at rest \(Int(stacked)) s")
        // names stay with the pet when another one becomes the main pet
        let names = w.pets.map { "\($0.species.rawValue)=\($0.name)" }
        w.rename(w.companions[0], "Biscuit")
        w.makeMain(w.companions[0])
        w.setOutfit(Outfit(hat: .crown), for: w.companions[1])
        let who = w.companions[1].species
        w.toggleCompanion(who); w.toggleCompanion(who)
        let back = w.companions.first { $0.species == who }
        print("sent home and brought back: name \(back?.name ?? "-"), hat \(back?.outfit.hat.rawValue ?? "-")")
        let names3 = w.companions.map(\.name)
        w.setMultiPets(false); w.setMultiPets(true)
        print("several pets off and on again: before \(names3), after \(w.companions.map(\.name))")
        print("names before: \(names); after renaming and making it main: \(w.pets.map { "\($0.species.rawValue)=\($0.name)" })")
    }
    exit(0)
}
if args.contains("--name-test") {
    // names stay with their own pet: renaming, a half-typed name with the menu turning to another pet, a new animal,
    // sending pets home and back, and loading settings that already hold odd names (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let saved = ["multiPets", "companions", "pet", "restingPets", "goCrazy"].map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        var fails = 0
        func check(_ what: String, _ ok: Bool) { print((ok ? "ok   " : "FAIL ") + what); if !ok { fails += 1 } }
        func names(_ w: World) -> [String: String] {
            var r: [String: String] = [:]
            for p in w.pets { r[p.species.rawValue] = p.name }
            for p in w.resting where r[p.species.rawValue] == nil { r[p.species.rawValue] = p.name }
            return r
        }
        // settings as an update from 4.1.0 might find them: a cat that already carries the sheep's name
        let enc = JSONEncoder()
        let leaked = PetRecord(id: "T1", species: .tuxedo, name: "Puff", outfit: Outfit(), fullness: 80, happiness: 85, energy: 90, x: 300)
        let rest = [PetRecord(id: "T2", species: .sheep, name: "Puff", outfit: Outfit(), fullness: 80, happiness: 85, energy: 90, x: 0),
                    PetRecord(id: "T3", species: .shark, name: "Puff", outfit: Outfit(), fullness: 80, happiness: 85, energy: 90, x: 0),
                    PetRecord(id: "T4", species: .fox, name: "", outfit: Outfit(), fullness: 80, happiness: 85, energy: 90, x: 0)]
        d.set(try! enc.encode(leaked), forKey: "pet"); d.set(try! enc.encode(rest), forKey: "restingPets")
        d.set(try! enc.encode([PetRecord]()), forKey: "companions"); d.set(false, forKey: "multiPets")
        let w = World(); w.hidden = true; w.load()
        let before = names(w)
        print("loaded: \(before)")
        check("loading changes no names", before["tuxedo"] == "Puff" && before["sheep"] == "Puff" && before["shark"] == "Puff")
        w.save(); let w1 = World(); w1.hidden = true; w1.load()
        check("saving and loading again changes no names", names(w1)["tuxedo"] == "Puff" && names(w1)["shark"] == "Puff")
        // several pets, each with its own name
        w.setMultiPets(true)
        w.toggleCompanion(.sheep); w.toggleCompanion(.shark)
        let sheep = w.pets.first { $0.species == .sheep }!, shark = w.pets.first { $0.species == .shark }!
        w.rename(w.pet, "deftone"); w.rename(sheep, "Puff"); w.rename(shark, "Bubbles")
        check("renaming: cat deftone, sheep Puff, shark Bubbles", w.pet.name == "deftone" && sheep.name == "Puff" && shark.name == "Bubbles")
        let v = RootView(m: w.ui), m = w.ui
        // Settings > Your pet writes the main pet's name back without any typing (what the name field does when it loses focus)
        m.draft = w.pet.name; m.editing = true; m.draftFor = w.pet.id
        v.lookAfter(w, shark, insteadOf: w.pet)
        v.lookAfter(w, sheep, insteadOf: shark)
        check("an untouched draft, menu turning to other pets: no name moves", w.pet.name == "deftone" && sheep.name == "Puff" && shark.name == "Bubbles")
        m.focus = sheep.id
        m.draft = "Dee"; m.editing = true; m.draftFor = w.pet.id        // half-typed for the main pet, menu now on the sheep
        v.sendHome(w, sheep)
        check("half-typed name for the main pet, sheep sent home: sheep keeps Puff", w.resting.first { $0.species == .sheep }?.name == "Puff")
        v.lookAfter(w, shark, insteadOf: w.pet)
        check("the half-typed name goes on its own pet only", w.pet.name == "Dee" && shark.name == "Bubbles")
        w.rename(w.pet, "deftone")
        w.toggleCompanion(.sheep)
        check("sheep back with its own name", w.pets.first { $0.species == .sheep }?.name == "Puff")
        // a new animal for the main pet, swapping with a companion
        w.changeSpecies(to: .shark)
        let cat = w.pets.first { $0.species == .tuxedo }
        check("new animal: deftone keeps its name as a shark, Bubbles keeps its name as a cat (\(w.pet.name), \(cat?.name ?? "-"))", w.pet.name == "deftone" && cat?.name == "Bubbles")
        w.changeSpecies(to: .tuxedo)
        check("and back again", w.pet.name == "deftone" && w.pets.first { $0.species == .shark }?.name == "Bubbles")
        w.sendOthersHome()
        w.toggleCompanion(.sheep); w.toggleCompanion(.shark); w.toggleCompanion(.fox)
        let n = names(w)
        print("after home and back: \(n)")
        check("home and back: deftone, Puff, Bubbles", n["tuxedo"] == "deftone" && n["sheep"] == "Puff" && n["shark"] == "Bubbles")
        check("an empty name falls back to the animal's own (fox: \(n["fox"] ?? "-"))", n["fox"] == "Ember")
        w.save(); let w2 = World(); w2.hidden = true; w2.load()
        check("names survive a restart", names(w2)["tuxedo"] == "deftone" && names(w2)["sheep"] == "Puff" && names(w2)["shark"] == "Bubbles")
        print("name-test fails=\(fails)")
        exit(fails == 0 ? 0 : 1)
    }
}
if args.contains("--multi-test") {
    // several pets at once: add two, let them live for a while, save, load, remove (your settings are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let saved = ["multiPets", "companions", "pet", "restingPets"].map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(true)
        let other = Species.allCases.filter { $0 != w.pet.species }
        w.toggleCompanion(other[0]); w.toggleCompanion(other[1])
        w.playTogether = true; w.idleSecs = 5; w.stillness = 0
        var said: [String: Int] = [:], visits = 0, tags = 0
        var wasVisiting = Set<ObjectIdentifier>(), wasZooming = Set<ObjectIdentifier>()
        for _ in 0..<1200 {                      // two minutes
            w.t += 0.1
            for p in w.pets {
                p.update(0.1)
                let id = ObjectIdentifier(p)
                if p.visiting != nil, !wasVisiting.contains(id) { visits += 1; wasVisiting.insert(id) } else if p.visiting == nil { wasVisiting.remove(id) }
                if p.mode == .zoomies, !wasZooming.contains(id) { tags += 1; wasZooming.insert(id) } else if p.mode != .zoomies { wasZooming.remove(id) }
                if w.t < p.bubbleUntil, let line = p.bubbleLines.first { said[line, default: 0] += 1 }
            }
        }
        print("in two minutes: \(visits) visits, \(tags) dashes (tag), said: \(said.keys.sorted())")
        print("pets on the desktop: \(w.pets.map { $0.species.rawValue })")
        w.save()
        let w2 = World(); w2.hidden = true; w2.load()
        print("after loading again: \(w2.pets.map { $0.species.rawValue })")
        w2.toggleCompanion(other[0])
        print("after sending \(other[0].rawValue) home: \(w2.pets.map { $0.species.rawValue })")
        w2.setMultiPets(false)
        print("multiple pets off: \(w2.pets.map { $0.species.rawValue })")
    }
    exit(0)
}
if args.contains("--still-test") {
    // "completely still": counts how many different pictures and positions the pet shows over 20 seconds
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let w = World()
        w.hidden = true
        w.load()
        let p = w.pet!
        w.idleSecs = 0.2
        for (label, music, still) in [("roaming, music on", true, 0), ("completely still, music on", true, 2), ("completely still, quiet", false, 2)] {
            w.stillness = still; w.musicPlaying = music; w.stillMusic = true
            p.followUntil = 0; p.setMode(.idle)
            var frames = Set<[UInt8]>(), xs = Set<Int>()
            for i in 0..<200 { w.t += 0.1; p.update(0.1); if i > 20 { frames.insert(p.canvas.px); xs.insert(Int(p.x)) } }
            print("\(label): \(frames.count) different pictures, \(xs.count) positions, mode \(p.mode)")
        }
    }
    exit(0)
}
if args.contains("--startle-test") {
    // puts the pet to sleep in each kind of nap, starts music, and reports whether it jumped awake
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let w = World()
        w.hidden = true
        w.load()
        let p = w.pet!
        func run(_ label: String, forced: Bool, napLength: Double, startle: Bool, menuOpenFor: Double = 0) {
            w.startleOnMusic = startle; w.napLength = napLength; w.musicPlaying = false; w.idleSecs = 600
            p.followUntil = 0
            p.forcedNap = false; p.setMode(.idle)
            if forced { p.forcedNap = false; p.toggleNap() } else { p.forcedNap = false; p.setMode(.yawning) }
            for _ in 0..<40 { w.t += 0.1; p.update(0.1) }                 // falls asleep
            let before = p.mode
            w.musicPlaying = true                                         // press play
            w.idleSecs = 0.2                                              // you're right there
            w.t += menuOpenFor; p.modeT += menuOpenFor                    // ...in a menu that stays open a while (the pet's clock runs on)
            var hopped = false
            var scared = false
            for _ in 0..<15 { w.t += 0.1; p.update(0.1); if p.hopY > 0 || p.hopV > 0 { hopped = true }; if w.t < p.scaredUntil { scared = true } }
            let during = p.mode
            for _ in 0..<20 { w.t += 0.1; p.update(0.1) }
            print("\(label): \(before) -> \(scared ? "scared " : "")\(during) -> \(p.mode)\(hopped ? ", jolted" : "")")
        }
        run("natural nap", forced: false, napLength: 0, startle: true)
        run("nap button, until woken", forced: true, napLength: 0, startle: true)
        run("nap button, 15 min", forced: true, napLength: 900, startle: true)
        run("pressed play in the menu (open 6 s)", forced: true, napLength: 900, startle: true, menuOpenFor: 6)
        run("startle switched off", forced: true, napLength: 0, startle: false)
    }
    exit(0)
}
if let i = args.firstIndex(of: "--sanitize"), i + 1 < args.count {     // what a speech bubble can show of some text
    print(sanitize(args[i + 1]))
    exit(0)
}
if let i = args.firstIndex(of: "--card-shot"), i + 1 < args.count {
    // the music card in a real floating window, captured as macOS draws it (glass, edge and shadow)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let sp = MusicPlayer()
        sp.preview(connected: true, art: args.contains("loading") ? "preview:on-its-way" : "preview:cover")   // or a cover still on its way
        let card = FloatingCard()
        card.show(MusicCardView(player: sp, model: MusicCardModel()), tip: CGPoint(x: -3800, y: 300), below: false, until: .infinity)
        RunLoop.main.run(until: Date().addingTimeInterval(args.contains("loading") ? 0.9 : 1.5))
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let fn = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage").map { unsafeBitCast($0, to: Capture.self) }
        if let num = NSApp.windows.first(where: { $0.isVisible })?.windowNumber, let img = fn?(.null, 8, UInt32(num), 9)?.takeRetainedValue() {
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
        }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--card-swap"), i + 3 < args.count {
    // the music card open while the song changes: frames after the change, to see how soon the new cover shows
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let sp = MusicPlayer(), model = MusicCardModel()
        sp.onChange = { model.tick &+= 1 }
        sp.preview(connected: true, art: args[i + 2])
        let card = FloatingCard()
        card.show(MusicCardView(player: sp, model: model), tip: CGPoint(x: -3800, y: 300), below: false, until: .infinity)
        RunLoop.main.run(until: Date().addingTimeInterval(2.5))
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let fn = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage").map { unsafeBitCast($0, to: Capture.self) }
        func shot(_ name: String) {
            if let num = NSApp.windows.first(where: { $0.isVisible })?.windowNumber, let img = fn?(.null, 8, UInt32(num), 9)?.takeRetainedValue() {
                try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1] + name + ".png"))
            }
        }
        let cachedFirst = args.contains("cached")         // picked from the queue: its cover is already fetched
        if cachedFirst { ArtCache.prefetch([args[i + 3]]); RunLoop.main.run(until: Date().addingTimeInterval(1.5)) }
        shot("-before")
        let t0 = Date()
        sp.previewNext(art: args[i + 3])
        for t in [0.05, 0.15, 0.3, 0.5, 1.0, 2.0] {
            RunLoop.main.run(until: t0.addingTimeInterval(t))
            shot("-\(t)")
            if t == 0.5 { sp.previewNext(art: args[i + 3]) }          // Spotify reports the same song again
        }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--pets-shot"), i + 1 < args.count {
    // the menu's Pets tab with three pets, in a real window as macOS draws it (your pets are put back after)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let d = UserDefaults.standard
        let saved = ["multiPets", "companions", "pet", "restingPets"].map { ($0, d.object(forKey: $0)) }
        defer { for (k, v) in saved { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } } }
        let w = World()
        w.hidden = true
        w.load()
        w.setMultiPets(true)
        for c in w.companions { w.toggleCompanion(c.species) }
        let other = Species.allCases.filter { $0 != w.pet.species }
        w.toggleCompanion(other[0]); w.toggleCompanion(other[3])
        w.ui.world = w; w.ui.tab = 0
        if i + 2 < args.count, args[i + 2] == "music" { w.ui.tab = 2; w.player.preview(connected: true) }
        w.hidden = false
        let win = NSWindow(contentRect: NSRect(x: -3800, y: 200, width: 340, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
        win.contentView = NSHostingView(rootView: RootView(m: w.ui).padding(16).frame(width: 340).background(Color(nsColor: .windowBackgroundColor)))
        win.setContentSize(win.contentView!.fittingSize)
        win.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let fn = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage").map { unsafeBitCast($0, to: Capture.self) }
        if let img = fn?(.null, 8, UInt32(win.windowNumber), 9)?.takeRetainedValue() {
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
        }
        for c in w.companions { c.panel.orderOut(nil) }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--focus-shot"), i + 1 < args.count {
    // the Focus tab, the small timer, the tasks window open, pointed at and folded, and the stats, with made-up tasks
    // (nothing is saved): `PocketPet --focus-shot out.png [dark] [flow|flowing] [plain] [--season winter|none]`
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        plainGlass = true
        let w = World()
        w.hidden = true
        w.load()
        w.hidden = false
        w.ui.world = w; w.ui.tab = 3
        w.focus.showExample()
        if args.contains("plain") { w.focus.follows = false }       // the season widget doesn't follow the year
        if args.contains("flow") || args.contains("flowing") {      // the other timer in the menu, waiting or going
            w.focus.change { b, now in b.choose(.flow, now); if args.contains("flowing") { b.play(now.addingTimeInterval(-1500)) } }
        }
        let hubs = (0..<4).map { n -> FocusHub in let h = FocusHub(world: w); h.showExample(n == 3); h.folded = n == 2; h.pointed = n == 1; return h }
        let view = HStack(alignment: .top, spacing: 24) {
            RootView(m: w.ui).background(Color(nsColor: .windowBackgroundColor))
            VStack(spacing: 28) { FocusTasksView(hub: hubs[0]); FocusTasksView(hub: hubs[1]) }
            VStack(alignment: .leading, spacing: 28) { FocusPillView(hub: hubs[0]); FocusPillView(hub: hubs[3]); FocusTasksView(hub: hubs[2]) }
            Form { RootView(m: w.ui).focusPane(w) }.formStyle(.grouped).frame(width: 520, height: 960)
        }
        .padding(30).fixedSize().background(Color(red: 0.4, green: 0.47, blue: 0.56))
        let win = NSWindow(contentRect: NSRect(x: -5000, y: 100, width: 1300, height: 800), styleMask: [.borderless], backing: .buffered, defer: false)
        win.appearance = NSAppearance(named: args.contains("dark") ? .darkAqua : .aqua)
        win.contentView = NSHostingView(rootView: view)
        win.setContentSize(win.contentView!.fittingSize)
        win.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        if let v = win.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
            v.cacheDisplay(in: v.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
        }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--widget-shot"), i + 1 < args.count {
    // the Mac widgets in both sizes, with made-up tasks (nothing is saved): one design in everything the timer can be doing,
    // `colors` for every color, `seasons` for every season, or `pets` for every pet: `PocketPet --widget-shot out.png [ring|pet|tasks|season|colors|seasons|pets] [dark] [--season winter|none]`
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let w = World(), now = Date(), dark = args.contains("dark")
        w.hidden = true
        w.load()
        func hub(_ resting: Bool = false, _ edit: (FocusHub) -> Void = { _ in }) -> FocusHub { let h = FocusHub(world: w); h.paint = .app; h.showExample(resting); edit(h); return h }
        func glance(_ h: FocusHub) -> FocusGlance { try! JSONDecoder().decode(FocusGlance.self, from: JSONEncoder().encode(h.glance(now))) }      // as the widget gets it
        let design = FocusDesign.allCases.first { args.contains($0.rawValue) } ?? .focus, on = hub()
        typealias Shot = (name: String, hub: FocusHub, design: FocusDesign, glance: FocusGlance, at: Date, plain: Bool)
        var all: [Shot] = []
        if args.contains("colors") {
            for p in FocusPaint.allCases { for d in FocusDesign.allCases { let h = hub { $0.paint = p }; all.append(("\(p.title), \(d.title)", h, d, glance(h), now, false)) } }
        } else if args.contains("seasons") {
            for s in Season.allCases where Look.all[s] != nil {
                for long in [false, true] {
                    let h = hub { h in h.scenery = s; if long { h.change { b, now in b.rename(b.tasks[0].id, "Biology worksheet about cells, pages 12 to 19"); b.stop(now); b.set(now) { $0.setFocus(90) }; b.play(now.addingTimeInterval(-60)) } } }
                    let g = glance(h)
                    print(s, long, "room", g.season!.light.small.room, g.season!.dark.small.room, "wide", g.season!.light.wide.room, g.season!.dark.wide.room)
                    all.append((s.title, h, .season, g, now, false))
                }
            }
        } else if args.contains("pets") {
            for sp in Species.allCases {
                for o in [Outfit(), Outfit(hat: .witch, glasses: .round, neck: .scarf)] {
                    let h = hub(), g = glance(h)
                    h.posing = (sp, o)
                    all.append((sp.title, h, design == .focus ? .pet : design, { var g = g; g.pet = h.glance(now).pet; return g }(), now, false))
                }
            }
        } else {
            let long = hub { $0.change { b, now in b.rename(b.tasks[0].id, "Biology worksheet about cells, pages 12 to 19"); for n in 1...5 { b.add("One more thing to do today, number \(n)", category: nil) } } }
            let flow = hub { $0.change { b, now in b.choose(.flow, now); b.play(now.addingTimeInterval(-3723)) } }
            let hour = hub { $0.change { b, now in b.stop(now); b.set(now) { $0.setFocus(90) }; b.play(now.addingTimeInterval(-60)) } }
            let resting = hub(true), paused = hub { $0.playPause() }, off = hub { $0.stop() }, g = glance(on)
            all = [("Running", on, design, g, now, false), ("Break", resting, design, glance(resting), now, false), ("Paused", paused, design, glance(paused), now, false),
                   ("Not started", off, design, glance(off), now, false), ("Flow", flow, design, glance(flow), now, false), ("Over an hour", hour, design, glance(hour), now, false),
                   ("Over", on, design, g, g.ends ?? now, false), ("Long names, many tasks", long, design, glance(long), now, false),
                   ("Nothing yet", on, design, { var n = FocusGlance(); n.pet = g.pet; return n }(), now, false), ("Tomorrow", on, design, g, now.addingTimeInterval(86400), false),
                   ("No colors", on, design, g, now, true), ("Paused, no colors", paused, design, glance(paused), now, true)]
        }
        let view = LazyVGrid(columns: Array(repeating: GridItem(.fixed(530)), count: all.count > 12 ? 4 : 2), spacing: 18) {
            ForEach(Array(all.enumerated()), id: \.offset) { _, s in
                VStack(alignment: .leading, spacing: 5) {
                    Text(s.name).font(.system(size: 11)).foregroundStyle(.white)
                    HStack(spacing: 16) { ForEach([false, true], id: \.self) { FocusWidgetTile(hub: s.hub, design: s.design, glance: s.glance, at: s.at, wide: $0, plain: s.plain) } }
                }
            }
        }
        .padding(24).fixedSize().background(Color(red: 0.4, green: 0.47, blue: 0.56))
        let win = NSWindow(contentRect: NSRect(x: -5000, y: 100, width: 1200, height: 900), styleMask: [.borderless], backing: .buffered, defer: false)
        win.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        win.contentView = NSHostingView(rootView: view)
        win.setContentSize(win.contentView!.fittingSize)
        win.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        if let v = win.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
            v.cacheDisplay(in: v.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
        }
    }
    exit(0)
}
if let i = args.firstIndex(of: "--settings-shot"), i + 1 < args.count {
    _ = NSApplication.shared
    MainActor.assumeIsolated { renderSettingsWindow(args[i + 1], pane: i + 2 < args.count ? args[i + 2] : "Behaviour") }
    exit(0)
}
if let i = args.firstIndex(of: "--screens"), i + 1 < args.count {
    MainActor.assumeIsolated { renderScreens(args[i + 1]) }
    exit(0)
}
if let i = args.firstIndex(of: "--card"), i + 1 < args.count {
    MainActor.assumeIsolated { renderCard(args[i + 1]) }
    exit(0)
}
if args.contains("--bench") {     // times one animation frame: pose + pixel canvas, and painting a Retina-size window
    MainActor.assumeIsolated {
        let w = World()
        w.hidden = true
        w.sizeSetting = 4
        let pet = Pet(world: w, record: PetRecord(id: "x", species: .ginger, name: "M", outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
        w.pet = pet
        pet.mode = .walk; pet.moving = true
        let side = Int(pet.side * 2)
        let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: 2, y: 2)
        let n = 500
        var t0 = Date()
        for i in 0..<n { pet.walkT = Double(i) * 0.05; pet.renderCanvas() }
        let render = Date().timeIntervalSince(t0) / Double(n) * 1000
        t0 = Date()
        for _ in 0..<n { ctx.clear(CGRect(x: 0, y: 0, width: side, height: side)); pet.draw(ctx) }
        let paint = Date().timeIntervalSince(t0) / Double(n) * 1000
        t0 = Date()
        for _ in 0..<n { _ = pet.spriteImage() }
        let sprite = Date().timeIntervalSince(t0) / Double(n) * 1000
        t0 = Date()
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        for _ in 0..<n { _ = pet.smallPicture(space) }
        print(String(format: "one pixel per cell %.3f ms", Date().timeIntervalSince(t0) / Double(n) * 1000))
        var (fresh, again) = (0.0, 0.0)
        for i in 0..<n {
            pet.walkT = Double(i) * 0.05; pet.renderCanvas()
            t0 = Date(); _ = pet.picture(); fresh += Date().timeIntervalSince(t0)
            t0 = Date(); _ = pet.picture(); again += Date().timeIntervalSince(t0)
        }
        print(String(format: "window picture %.4f ms, one it knows %.4f ms", fresh / Double(n) * 1000, again / Double(n) * 1000))
        print(String(format: "pose+canvas %.3f ms, window paint %.3f ms, small sprite %.3f ms per frame", render, paint, sprite))
        // the sprite must match the same picture filled in rectangle by rectangle, pixel for pixel, for every pet on every edge
        var different = 0, checked = 0, smallOnes = 0
        for species in Species.allCases {
            let pet = Pet(world: w, record: PetRecord(id: "x", species: species, name: "M", outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
            w.pet = pet
            for hat in [Hat.none, .santa] {
                pet.outfit.hat = hat
                for edge in 0..<4 {
                    pet.edge = edge
                    pet.renderCanvas()
                    let b = pet.spriteImage()!
                    let old = CGContext(data: nil, width: b.width, height: b.height, bitsPerComponent: 8, bytesPerRow: b.bytesPerRow,
                                        space: b.colorSpace!, bitmapInfo: b.bitmapInfo.rawValue)!
                    old.translateBy(x: 0, y: CGFloat(b.height)); old.scaleBy(x: 2 / pet.s, y: -2 / pet.s); old.setShouldAntialias(false)
                    pet.draw(old)
                    let a = old.makeImage()!
                    // the small picture, blown up the way the window shows it, must come out the same too
                    if let small = pet.smallPicture(b.colorSpace!) {
                        let big = b.dataProvider!.data! as Data, little = small.image.dataProvider!.data! as Data
                        let dx = Int((small.part.minX * CGFloat(small.image.width) * 2).rounded()), dy = Int((small.part.minY * CGFloat(small.image.height) * 2).rounded())
                        var same = true
                        for v in 0..<b.height { for u in 0..<b.width { for i in 0..<4
                            where big[v * b.bytesPerRow + u * 4 + i] != little[(v + dy) / 2 * small.image.bytesPerRow + (u + dx) / 2 * 4 + i] { same = false } } }
                        smallOnes += 1
                        if !same { different += 1; print("SMALL ONE DIFFERENT: \(species) hat \(hat) edge \(edge)") }
                    }
                    checked += 1
                    if a.dataProvider!.data! as Data != b.dataProvider!.data! as Data { different += 1; print("DIFFERENT: \(species) hat \(hat) edge \(edge)") }
                }
            }
        }
        print("sprites checked: \(checked), small ones: \(smallOnes), different: \(different)")
    }
    exit(0)
}
if let i = args.firstIndex(of: "--wincheck"), i + 1 < args.count {   // photographs a real pet window (kept behind other windows)
    MainActor.assumeIsolated {
        _ = NSApplication.shared
        let w = World()
        w.hidden = true
        w.sizeSetting = 4
        let pet = Pet(world: w, record: PetRecord(id: "x", species: .goose, name: "H", outfit: Outfit(hat: .party), fullness: 80, happiness: 80, energy: 80, x: 0))
        w.pet = pet
        pet.mode = .idle
        pet.renderCanvas()
        let side = pet.side
        let win = NSWindow(contentRect: NSRect(x: 200, y: 200, width: side, height: side), styleMask: .borderless, backing: .buffered, defer: false)
        win.isOpaque = false
        win.backgroundColor = .clear
        let v = PetView(frame: NSRect(x: 0, y: 0, width: side, height: side))
        v.pet = pet
        win.contentView = v
        win.orderBack(nil)
        v.needsDisplay = true
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let fn = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage").map { unsafeBitCast($0, to: Capture.self) }
        // .optionIncludingWindow = 8, .boundsIgnoreFraming | .bestResolution = 1 | 8
        if let img = fn?(.null, 8, UInt32(win.windowNumber), 9)?.takeRetainedValue() {
            let rep = NSBitmapImageRep(cgImage: img)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
            print("captured \(img.width)x\(img.height)")
        } else { print("capture failed") }
        win.orderOut(nil)
    }
    exit(0)
}
if let i = args.firstIndex(of: "--simfs"), i + 1 < args.count {   // simulates entering and leaving a fullscreen app
    MainActor.assumeIsolated {
        let w = World()
        w.hidden = true
        w.sizeSetting = 4
        w.soundOn = false; w.synth.enabled = false
        let sp = i + 2 < args.count ? Species(rawValue: args[i + 2]) ?? .ginger : .ginger
        let pet = Pet(world: w, record: PetRecord(id: "x", species: sp, name: "M", outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
        w.pet = pet
        pet.spawnIn()
        let dt = 1.0 / 20
        func run(_ secs: Double, _ label: String, every: Double = 0.5) {
            var next = 0.0, elapsed = 0.0, edges = Set<Int>()
            while elapsed < secs {
                w.t += dt; elapsed += dt
                pet.update(dt)
                edges.insert(pet.edge)
                if elapsed >= next {
                    next += every
                    let a = pet.area()
                    print(String(format: "%@ t=%4.1f mode=%@ edge=%d y-from-top=%5.0f y-from-floor=%5.0f", label, elapsed, "\(pet.mode)", pet.edge, a.maxY - pet.y, pet.y - a.minY))
                }
            }
            print("\(label) edges visited: \(edges.sorted())")
        }
        if sp == .bat { run(40, "bat  ", every: 1); exit(0) }
        run(4, "floor", every: 2)
        w.fullscreen = true
        pet.environmentChanged()
        run(2.5, "jump ", every: 0.25)
        run(30, "top  ", every: 5)
        if let img = pet.spriteImage() {
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[i + 1]))
        }
        // a fullscreen video starts: back down to the bottom to watch
        w.videoPID = 1; w.lastVideoSeen = w.t
        for _ in 0..<3 { if w.fullscreenApp == false { pet.environmentChanged(); break } }
        run(3, "video", every: 0.5)
        w.videoPID = nil
        w.fullscreen = false
        pet.environmentChanged()
        run(6, "down ", every: 0.5)
    }
    exit(0)
}
if args.contains("--boop-test") {
    // the giraffe and a pretend cursor, unseen: does its nose get to the cursor, does it stop short of covering it, do
    // clicks still go through, and does its neck go back afterwards? (your real cursor is left alone)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let w = World()
        w.hidden = true
        w.soundOn = false; w.synth.enabled = false
        w.idleSecs = 1
        for (name, dx, up) in [("beside its head", 60.0, 90.0), ("high up on the left", -300.0, 420.0), ("over on the right", 330.0, 200.0), ("low down", -90.0, 60.0), ("moved away", 80.0, 300.0)] {
            let pet = Pet(world: w, record: PetRecord(id: "x", species: .giraffe, name: "N", outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
            w.pet = pet
            let a = pet.area(), dt = 1.0 / 30
            pet.x = a.midX; pet.y = a.minY; pet.setMode(.idle); pet.act = .stand; pet.actDur = 99; pet.nextBoop = 0
            var m = CGPoint(x: a.midX + dx, y: a.minY + up), nearest = 999.0, most = 0.0, blocked = 0, boops = 0, frames = 0, wrong = 0, last = 0
            Pet.testMouse = m
            while frames < 900 {
                w.t += dt; frames += 1
                pet.update(dt)
                if name == "moved away" && pet.booping && pet.boopStep == 0 && pet.neck > 20 { m.x += 400; Pet.testMouse = m }
                if pet.booping {
                    let nose = CGPoint(x: pet.x + (CGFloat(pet.facing) * 9 + CGFloat(pet.neckLean)) * pet.s, y: pet.y + (19.5 + CGFloat(pet.neck)) * pet.s)
                    if pet.boopStep == 1 { nearest = min(nearest, Double(hypot(nose.x - m.x, nose.y - m.y))) }
                    most = max(most, pet.neck)
                    if !pet.panel.ignoresMouseEvents { blocked += 1 }
                    if pet.boopStep == 1 && last == 0 { boops += 1 }
                    if abs(pet.panel.frame.minY - pet.windowOrigin().y) > 1 || abs(pet.panel.frame.height - pet.sideH) > 1 { wrong += 1 }
                }
                last = pet.booping ? pet.boopStep : 0
                if boops > 0 && !pet.booping && pet.neck == 0 { break }
            }
            print(String(format: "%@: %d boops, nose %.0f points from the cursor, neck %.0f cells longer, clicks blocked in %d frames, window wrong in %d, after %.1f s, now %@ neck %.0f tall %d",
                         name, boops, nearest, most, blocked, wrong, Double(frames) * dt, "\(pet.mode)", pet.neck, pet.tall))
            pet.close()
        }
        Pet.testMouse = nil
    }
    exit(0)
}
if args.contains("--neck-test") {
    // the giraffe coming down in its real window, for a few seconds: is the window always where the app thinks it is, and
    // do its feet get to the floor by themselves, never jumping there? (macOS moves or trims windows it doesn't like)
    _ = NSApplication.shared
    MainActor.assumeIsolated {
        let w = World()
        w.soundOn = false; w.synth.enabled = false
        let pet = Pet(world: w, record: PetRecord(id: "x", species: .giraffe, name: "N", outfit: Outfit(), fullness: 80, happiness: 80, energy: 80, x: 0))
        w.pet = pet
        pet.spawnIn()
        let a = pet.area(), screen = pet.panel.screen?.frame ?? .zero
        print("screen \(screen) usable \(a) scale \(pet.s) side \(pet.side)")
        var wrong = 0, jumps = 0, lastY = pet.y, lastMode = pet.mode, frames = 0
        let dt = 1.0 / 30
        while frames < 210 {
            w.t += dt; frames += 1
            pet.update(dt)
            RunLoop.main.run(until: Date().addingTimeInterval(dt))
            let f = pet.panel.frame, o = pet.windowOrigin()
            let off = abs(f.minX - o.x) > 1 || abs(f.minY - o.y) > 1 || abs(f.width - pet.side) > 1 || abs(f.height - pet.sideH) > 1
                || abs(pet.view.frame.height - pet.sideH) > 1
            let jump = lastY - pet.y > 40 * pet.s / 4
            if off { wrong += 1 }
            if jump { jumps += 1 }
            if off && wrong < 6 || jump || pet.mode != lastMode || frames % 10 == 1 {
                print(String(format: "%.2f %@ feet %.0f above the floor, neck %.0f, window y %.0f (meant %.0f) h %.0f (meant %.0f) view h %.0f%@%@", Double(frames) * dt,
                             "\(pet.mode)", pet.y - a.minY, pet.neck, f.minY, o.y, f.height, pet.sideH, pet.view.frame.height, off ? "  WRONG" : "", jump ? "  JUMP" : ""))
            }
            lastY = pet.y; lastMode = pet.mode
        }
        print("window wrong in \(wrong) of \(frames) frames, \(jumps) jumps")
    }
    exit(0)
}
if let i = args.firstIndex(of: "--bellprobe"), i + 1 < args.count {
    // runs the real banner watcher for 15 s and writes down what it saw
    var out = "trusted=\(AXIsProcessTrusted())\n"
    let w = BannerWatcher()
    let t0 = Date()
    w.log = { out += String(format: "%5.1f ", Date().timeIntervalSince(t0)) + $0 + "\n" }
    w.onNotice = { n in out += "NOTICE \(n.title) | \(n.detail) | app \(n.appBundle ?? "-")\n" }
    w.start()
    out += "running=\(w.running)\n"
    RunLoop.main.run(until: Date().addingTimeInterval(15))
    try? out.write(toFile: args[i + 1], atomically: true, encoding: .utf8)
    exit(0)
}
if let i = args.firstIndex(of: "--ncprobe"), i + 1 < args.count {   // what Notification Center looks like through Accessibility
    var out = "trusted=\(AXIsProcessTrusted())\n"
    func attr(_ e: AXUIElement, _ a: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
    func dump(_ e: AXUIElement, _ depth: Int, _ budget: inout Int) {
        guard depth < 14, budget > 0 else { return }
        budget -= 1
        var names: CFArray?; AXUIElementCopyActionNames(e, &names)
        var size = CGSize.zero
        if let v = attr(e, kAXSizeAttribute), CFGetTypeID(v) == AXValueGetTypeID() { AXValueGetValue(v as! AXValue, .cgSize, &size) }
        let text = [kAXDescriptionAttribute, kAXTitleAttribute, kAXValueAttribute, kAXIdentifierAttribute]
            .compactMap { attr(e, $0) as? String }.filter { !$0.isEmpty }.map { String($0.prefix(28)) }.joined(separator: " | ")
        out += String(repeating: "  ", count: depth) + "\(attr(e, kAXRoleAttribute) as? String ?? "?") \(attr(e, kAXSubroleAttribute) as? String ?? "") \(Int(size.width))x\(Int(size.height)) [\((names as? [String] ?? []).joined(separator: ","))] \(text)\n"
        for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? []) { dump(c, depth + 1, &budget) }
    }
    if let nc = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.notificationcenterui").first {
        let app = AXUIElementCreateApplication(nc.processIdentifier)
        for pass in 1...3 {
            var budget = 400
            out += "=== pass \(pass)\n"
            dump(app, 0, &budget)
            RunLoop.main.run(until: Date().addingTimeInterval(2.5))
        }
    } else { out += "Notification Center not running\n" }
    try? out.write(toFile: args[i + 1], atomically: true, encoding: .utf8)
    exit(0)
}
if let i = args.firstIndex(of: "--typing-box"), i + 1 < args.count {
    // where it thinks the box you're typing in is, once a second for 20 s (run with `open`, then click into some text box)
    _ = NSApplication.shared
    var out = "trusted=\(AXIsProcessTrusted())\n"
    let finder = TypingBoxFinder(), everywhere = NSScreen.screens.map(\.frame)
    for _ in 0..<20 {
        let app = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?", asked = Date()
        finder.find(pets: everywhere) { out += "\(app): \($0) in \(Int(Date().timeIntervalSince(asked) * 1000)) ms\n" }
        RunLoop.main.run(until: Date().addingTimeInterval(1))
    }
    try? out.write(toFile: args[i + 1], atomically: true, encoding: .utf8)
    exit(0)
}
if let i = args.firstIndex(of: "--axcheck"), i + 1 < args.count {   // run with `open` so macOS judges this app, not the shell
    try? "trusted=\(AXIsProcessTrusted())\n".write(toFile: args[i + 1], atomically: true, encoding: .utf8)
    exit(0)
}
// Updates (used by release.sh): make your signing key, sign a release, or try installing one without the internet.
if let i = args.firstIndex(of: "--make-update-key"), i + 1 < args.count {
    do { print(try Updater.makeKey(in: args[i + 1])); exit(0) } catch { fputs("\(error.localizedDescription)\n", stderr); exit(1) }
}
if let i = args.firstIndex(of: "--sign-update"), i + 2 < args.count {
    do { print(try Updater.sign(args[i + 1], keyFile: args[i + 2])); exit(0) } catch { fputs("\(error.localizedDescription)\n", stderr); exit(1) }
}
if let i = args.firstIndex(of: "--apply-update"), i + 2 < args.count {
    do {
        let zip = try Data(contentsOf: URL(fileURLWithPath: args[i + 1]))
        let app = try Updater.install(zip: zip, signature: try String(contentsOfFile: args[i + 2], encoding: .utf8))
        print("installed into \(app.path)"); exit(0)
    } catch { print("refused: \(error.localizedDescription)"); exit(1) }
}
if let i = args.firstIndex(of: "--secrets-test"), i + 1 < args.count {   // round-trips connections through a throwaway file
    Secrets.fileOverride = URL(fileURLWithPath: args[i + 1])
    Secrets.set("test-token-123", "refreshToken"); Secrets.set("https://example.com/cal.ics", "icsURL"); Secrets.flush()
    Secrets.set(nil, "icsURL"); Secrets.set("https://example.com/other.ics", "icsURL"); Secrets.flush()
    Secrets.load()
    print("read back:", Secrets.get("refreshToken") ?? "-", Secrets.get("icsURL") ?? "-")
    exit(0)
}
if let i = args.firstIndex(of: "--appicon"), i + 1 < args.count {
    renderAppIcon(args[i + 1])
    exit(0)
}
if let i = args.firstIndex(of: "--moments"), i + 1 < args.count {
    renderMoments(args[i + 1])
    exit(0)
}
if let i = args.firstIndex(of: "--hero"), i + 1 < args.count {
    renderHero(args[i + 1])
    exit(0)
}
if let i = args.firstIndex(of: "--hatrack"), i + 2 < args.count, let sp = Species(rawValue: args[i + 2]) {
    renderHatRack(args[i + 1], sp)
    exit(0)
}
if let i = args.firstIndex(of: "--icons"), i + 1 < args.count {
    renderIcons(args[i + 1])
    exit(0)
}
if let i = args.firstIndex(of: "--edges"), i + 1 < args.count {
    MainActor.assumeIsolated { renderEdges(args[i + 1]) }
    exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
