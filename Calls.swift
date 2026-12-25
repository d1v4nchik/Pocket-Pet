// When you're on a call, the pets join in. One crashes it: it peeks out from behind the call's window, once on each
// side, comes out to say hi to everyone, and falls asleep there. Another has a meeting of its own, in a cardboard box.
// They play each scene once per call and then rest until you hang up, without a sound: your microphone is on.
//
// Only a real call counts (see `callNow`): a call app or a browser that's using the microphone, or a meeting app that's
// keeping the screen awake and making sound, and still at it a few seconds later. Nothing is recorded or listened to;
// macOS is only asked which apps have the microphone open.
//
// To see it any time: `PocketPet --call` takes the app in front as being on a call for a minute (`--call --box`: the
// box first).

import Cocoa
import CoreAudio

enum CallScene { case crash, box }

/// What you can pick on the wheel (`World.pickMode`). Movies and studying are the modes the pets have anyway; for a
/// meeting it gets into its box, and when you leave it goes too.
enum BoxMode: CaseIterable {
    case meeting, movie, studying, leaving
    var title: String { switch self { case .meeting: return "Meeting"; case .movie: return "Movie"; case .studying: return "Studying"; case .leaving: return "Leaving" } }
    var icon: Icon { switch self { case .meeting: return .talk; case .movie: return .popcorn; case .studying: return .book; case .leaving: return .door } }
}

/// The call you're on, if any, and which scenes are still to come in it.
struct CallWatch {
    var pid: pid_t?
    /// Its window, in screen points from the bottom left (nil: not on this desktop, or not found yet).
    var frame: CGRect?
    var windowID: CGWindowID = 0
    /// Other windows lie over it: then it's no place to peek out from behind, or to sit on.
    var covered = false
    var since = 0.0
    var todo: [CallScene] = [], nextTurn = 0.0, retries = 1
    fileprivate var pending: pid_t?, pendingSince = 0.0, lastSeen = 0.0, nextSearch = 0.0
    var on: Bool { pid != nil }

    static let rehearsing = CommandLine.arguments.contains("--call")
    /// Apps that are for meetings: joined with the microphone off, they still keep the screen awake and make sound.
    fileprivate static let meetingApps = ["us.zoom.xos", "com.microsoft.teams", "com.apple.FaceTime", "com.cisco.webexmeetingsapp",
                                          "Cisco-Systems.Spark", "com.skype.skype"]
}

/// Tells when any app opens or closes the microphone. macOS sends word, so there's nothing to keep checking.
final class MicWatch {
    private(set) var on = false
    private var device = AudioObjectID(kAudioObjectUnknown)
    private let queue = DispatchQueue(label: "mic", qos: .utility)
    private var changed: (() -> Void)?
    private lazy var ran: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.look() }

    func start(_ changed: @escaping () -> Void) {
        self.changed = changed
        queue.async { [self] in
            var a = Self.address(kAudioHardwarePropertyDefaultInputDevice)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &a, queue) { [weak self] _, _ in self?.follow() }
            follow()
        }
    }

    private static func address(_ s: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: s, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    /// Another microphone became the one in use (headphones plugged in, say).
    private func follow() {
        var a = Self.address(kAudioHardwarePropertyDefaultInputDevice), d = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &d) == noErr else { return }
        if d != device {
            var r = Self.address(kAudioDevicePropertyDeviceIsRunningSomewhere)
            if device != kAudioObjectUnknown { AudioObjectRemovePropertyListenerBlock(device, &r, queue, ran) }
            device = d
            if d != kAudioObjectUnknown { AudioObjectAddPropertyListenerBlock(d, &r, queue, ran) }
        }
        look()
    }

    private func look() {
        var running: UInt32 = 0, size = UInt32(MemoryLayout<UInt32>.size), r = Self.address(kAudioDevicePropertyDeviceIsRunningSomewhere)
        let now = device != kAudioObjectUnknown && AudioObjectGetPropertyData(device, &r, 0, nil, &size, &running) == noErr && running != 0
        DispatchQueue.main.async { [self] in
            guard now != on else { return }
            on = now
            changed?()
        }
    }
}

extension World {
    /// The app that's on a call right now. `holds`: apps keeping the screen awake; `peers`: apps with a live connection
    /// to other people (WebRTC); `mics` and `sounds`: apps with the microphone open, and apps making sound.
    func callNow(holds: [pid_t], peers: [pid_t], mics: [String], sounds: [String]) -> pid_t? {
        guard !holds.isEmpty || !peers.isEmpty || !mics.isEmpty else { return nil }
        let calls = Self.callApps.filter { $0 != "com.apple.PhotoBooth" }
        func same(_ heard: String, _ app: String) -> Bool {
            // (Safari's sound and microphone go through a helper with a name of its own)
            app == "com.apple.Safari" ? heard.hasPrefix("com.apple.Safari") || heard.hasPrefix("com.apple.WebKit") : heard == app || heard.hasPrefix(app + ".")
        }
        var apps = Set(holds + peers).compactMap { NSRunningApplication(processIdentifier: $0) }
        if !mics.isEmpty {
            for id in calls + Array(DocBrowsers.all) where mics.contains(where: { same($0, id) }) {
                apps += NSRunningApplication.runningApplications(withBundleIdentifier: id)
            }
        }
        apps.sort { $0.processIdentifier < $1.processIdentifier }
        return apps.first { app in
            guard let id = app.bundleIdentifier else { return false }
            let pid = app.processIdentifier, going = call.pid == pid
            let browser = DocBrowsers.all.contains(id), meeting = CallWatch.meetingApps.contains { id.hasPrefix($0) }
            guard browser || calls.contains(where: { id.hasPrefix($0) }) else { return false }
            let held = holds.contains(pid), peer = peers.contains(pid)
            let mic = mics.contains { same($0, id) }, heard = sounds.contains { same($0, id) }
            if meeting { return going ? held || mic : held && (mic || heard) || mic && heard }
            if browser { return going ? mic || peer : mic && (peer || held || heard) }
            return going ? mic || peer : mic && (peer || held || heard) || peer && heard      // chat apps: a video clip isn't a call
        }?.processIdentifier
    }

    /// Every second or so. A call starts once it's been there for a few seconds, and is over after a few without.
    func followCall(_ now: pid_t?) {
        var found = now
        if CallWatch.rehearsing {
            let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
            found = t > 5 && t < 65 ? call.pid ?? (front == getpid() ? nil : front) : nil
        }
        if let f = found {
            if call.pid == f { call.lastSeen = t }
            else if call.pending != f { call.pending = f; call.pendingSince = t }
            else if call.pid == nil && t - call.pendingSince > 2 { startCall(f) }
        } else { call.pending = nil }
        guard call.on else { return }
        if t - call.lastSeen > 4 {
            musicLog("call over")
            if let pid = call.pid { lastCall = (pid, t, call.todo) }
            call = CallWatch()
            return
        }
        findCallWindow()
    }

    private func startCall(_ pid: pid_t) {
        musicLog("on a call (\(NSRunningApplication(processIdentifier: pid)?.localizedName ?? "?"))")
        let before = lastCall
        call = CallWatch()
        call.pid = pid; call.since = t; call.lastSeen = t; call.nextTurn = t
        // the same call picking up again after a gap (in from the lobby, moved to another room): only what they hadn't got to yet
        if before.pid == pid && t - before.at < 180 { call.todo = before.todo; return }
        // one pet: the two scenes take turns, a call each; more pets: both
        let boxFirst = CallWatch.rehearsing ? CommandLine.arguments.contains("--box") : defaults.bool(forKey: "callBoxNext")
        defaults.set(!boxFirst, forKey: "callBoxNext")
        call.todo = boxFirst ? [.box, .crash] : [.crash, .box]
        if pets.count == 1 { call.todo.removeLast() }
    }

    /// Where the call's window is. Listing every window is the costly part: once it's found, only that one is asked about,
    /// and once nobody needs it, none.
    private func findCallWindow() {
        guard !call.todo.isEmpty || pets.contains(where: { $0.mode == .call }) else { return }
        let top = NSScreen.screens.first?.frame.height ?? 0
        func frame(_ w: [String: Any]) -> CGRect? {
            guard let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b as CFDictionary),
                  let layer = w[kCGWindowLayer as String] as? Int, layer >= 0, layer < 20, r.width > 150, r.height > 120 else { return nil }
            return CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height)
        }
        if call.windowID != 0 {
            var id = UnsafeRawPointer(bitPattern: UInt(call.windowID))
            if let ids = CFArrayCreate(nil, &id, 1, nil), let w = (CGWindowListCreateDescriptionFromArray(ids) as? [[String: Any]])?.first,
               w[kCGWindowIsOnscreen as String] as? Bool == true, let r = frame(w) { call.frame = r; checkCovered(); return }
            call.windowID = 0; call.frame = nil; call.nextSearch = 0
        }
        guard t >= call.nextSearch, let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return }
        call.nextSearch = t + 4
        // a browser's front window; a meeting app's biggest one (it has little bars and panels too)
        let app = NSRunningApplication(processIdentifier: call.pid ?? 0)?.bundleIdentifier ?? ""
        let meeting = CallWatch.meetingApps.contains { app.hasPrefix($0) }
        var best: (r: CGRect, id: CGWindowID)?
        for w in list where w[kCGWindowOwnerPID as String] as? Int32 == call.pid {
            guard let r = frame(w), let id = w[kCGWindowNumber as String] as? Int else { continue }
            if best == nil || r.width * r.height > best!.r.width * best!.r.height { best = (r, CGWindowID(id)) }
            if !meeting { break }
        }
        guard let best else { return }
        call.frame = best.r; call.windowID = best.id
        checkCovered()
    }

    /// Is another window in front of the call's? Only asked while a pet is about to use the window, or is at it.
    private func checkCovered() {
        guard !call.todo.isEmpty || pets.contains(where: { $0.mode == .call && $0.callAct.atWindow }), let f = call.frame else { return }
        let top = NSScreen.screens.first?.frame.height ?? 0
        let above = CGWindowListCopyWindowInfo([.optionOnScreenAboveWindow, .excludeDesktopElements], call.windowID) as? [[String: Any]] ?? []
        call.covered = above.contains { w in
            guard w[kCGWindowLayer as String] as? Int == 0, let pid = w[kCGWindowOwnerPID as String] as? Int32, pid != getpid(), pid != call.pid,
                  w[kCGWindowAlpha as String] as? Double ?? 1 > 0.1, let b = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b as CFDictionary) else { return false }
            let o = CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height).intersection(f)
            return !o.isNull && o.width > 40 && o.height > 40
        }
    }
}

// MARK: - The scenes

/// What a pet does on a call: a list of steps, one after the other. The last one lasts until you hang up.
struct CallAct {
    enum Step {
        case duck                               // down out of sight, past the edge it's standing on
        case turnUp(CGFloat, CGFloat, Int)      // out of sight still: now past this other edge (x, y, which way up)
        case walk(CGFloat)
        case wait(Double)
        case pop                                // up for a look, just its head, and down again
        case rise                               // all the way up
        case goBehind(CGFloat)                  // walking in behind the window
        case lean(CGFloat, CGFloat)             // leaning out from behind that side of it (-1 left, 1 right)
        case comeOut(CGFloat)
        case hello, settle, sleep
        case boxUp, boxHello, boxStay
        case boxFree, boxDown
        case goodbye, strollOff, lurk                    // you're leaving, so it leaves too, and peeks round the side of the screen now and then
        case wake, bye, leave
    }
    enum Look { case stand, hop, wide, happy, sit, half, lie, asleep }

    var scene = CallScene.crash
    var steps: [Step] = [], at = 0, stepT = 0.0, started = 0.0
    var ending = false
    /// Where its feet are when it's all the way up, and how far down past that edge it is (cells).
    var base = CGPoint.zero, sunk = 0.0
    /// It's on the call's own window (which may be moved or closed), or behind it (what's out of sight then).
    var perch: CGRect?, behind: CGRect?
    /// In front of your call: clicks go to the call, and it ducks away from your cursor.
    var covering = false, ducked = 0.0, cursorAt = -10.0
    var look = Look.stand
    // as last drawn, in cells: the whole picture's height, the pet's own, from the top of its head to its eyes, its nose
    var height = 34, tall = 34, eyes = 8, nose = 16
    // the box: how far up it is, how wide, where; how much of the pet shows over the rim, and is about to
    var box = 0.0, boxWide = 0, boxMid = 0, over = 0.0, overTo = 0.0, free = false, wiggleUntil = 0.0, nextPeep = 0.0, hop = 0
    var sign = BoxMode.meeting
    /// You picked this yourself, so it goes on until you pick something else. (A box you're on a call with goes when the call does.)
    var chosen = false
    /// You've said you're leaving: whether you really have, and when the pet last looked.
    var away = false, looked = Date(), welcome = false
    /// The meeting's over: what's next?
    var askNext = false
    /// Off the side of the screen (-1 left, 1 right; 0: not), where that side is, and when it last leaned out.
    var off: CGFloat = 0, wall: CGFloat = 0, leanAt = -10.0, goneAt = 0.0
    var step: Step { at < steps.count ? steps[at] : .leave }
    /// Sitting on the call's window, or half behind it.
    var atWindow: Bool { perch != nil || behind != nil && off == 0 }
}

private func smooth(_ k: Double) -> Double { let q = clamp(k, 0, 1); return q * q * (3 - 2 * q) }
private let boxHigh = 15

extension Pet {
    private func up(_ e: Int) -> CGVector { [CGVector(dx: 0, dy: 1), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: -1), CGVector(dx: 1, dy: 0)][e] }

    private var canJoinCall: Bool {
        (boxWanted != nil || stillness == 0 && !studying) && !forcedNap && !following && grounded && riding == nil && pal == nil && visiting == nil
            && (!inAir || isBird && mode == .fly)
    }

    /// Joining the call, if it's this pet's turn. True: it's off.
    func joinCall() -> Bool {
        if let want = boxWanted {
            if boxForCall && !world.call.on { boxWanted = nil; return false }          // the call ended meanwhile
            guard canJoinCall, !isAsleep, ![.held, .glide, .drift, .landing, .dizzy, .eating, .waking, .agenda, .social].contains(mode) else { return false }
            if inAir { if flyGoal != .land || afterLand != .call { callAct = CallAct(); begin(.call) }; return false }
            openBox(want)
            begin(.call)
            return mode == .call
        }
        guard world.call.on, let scene = world.call.todo.first, t >= world.call.nextTurn, !world.sharing, canJoinCall else { return false }
        if [.sleeping, .catnap].contains(mode) {               // dozed off: up it gets, if nobody else is
            guard t - world.call.since < 40, !world.pets.contains(where: { $0 !== self && $0.canJoinCall && !$0.isAsleep }) else { return false }
            setMode(.waking)
            return true
        }
        guard [.idle, .walk, .fly, .typing, .watching, .listening, .beg, .vocal, .petted].contains(mode),
              !(mode == .idle && [.peek, .habit, .hop].contains(act)) else { return false }
        if inAir { if flyGoal != .land || afterLand != .call { begin(.call); callAct = CallAct(); callAct.scene = scene }; return false }
        takeTurn(scene)
        begin(.call)
        return mode == .call
    }

    /// In its box or out of the door (nil: neither).
    var boxSign: BoxMode? { mode == .call && callAct.scene == .box && !callAct.ending ? callAct.sign : boxWanted }

    private func openBox(_ m: BoxMode) {
        callAct = CallAct()
        callAct.scene = .box; callAct.sign = m; callAct.started = t
        callAct.chosen = !boxForCall
    }

    /// You picked its box for a meeting, or that you're leaving (nil: neither any more; `done`: with a little celebration).
    func pickBox(_ m: BoxMode?, done: Bool = true) {
        let busy = mode == .call && callAct.scene == .box && !callAct.ending
        if let m, busy, callAct.sign == m { return }
        boxWanted = m; boxForCall = m == .meeting && world.call.on
        guard m != nil else {
            if busy { callAct.chosen = false; endCallAct(done) }
            return
        }
        if mode == .call { endCallAct(false) }
        forcedNap = false; followUntil = 0
        if afterLand == .yawning || afterLand == .sleeping { afterLand = nil }
        if isAsleep { setMode(.waking) }
    }

    private func takeTurn(_ scene: CallScene) {
        world.call.todo.removeAll { $0 == scene }
        world.call.nextTurn = t + 20
        callAct = CallAct()
        callAct.scene = scene
        callAct.started = t
    }

    /// Where it all happens, depending on the size of the call's window and the room around it.
    private func planCall() {
        let bat = family == .bat, room = 36 * s, e = bat ? 2 : 0
        let half = callAct.scene == .box || species == .shark ? 27 * s : max(bodyHalf + 7 * s, 20 * s)          // from its middle to the window it's beside
        callAct.base = CGPoint(x: x, y: y)
        let w = world.fullscreen || world.call.covered ? nil : world.call.frame
        let a = world.area(near: w.map { CGPoint(x: $0.midX, y: $0.midY) } ?? CGPoint(x: x, y: y + upVec().dy * 10))
        let line = bat ? a.maxY : a.minY
        let here = edge == e && abs(y - line) < 3
        func within(_ px: CGFloat) -> CGFloat { clamp(px, a.minX + margin, max(a.minX + margin, a.maxX - margin)) }
        func get(to px: CGFloat, _ ly: CGFloat) -> [CallAct.Step] {
            here && ly == line && abs(px - x) < 220 * world.scale && (species != .turtle || abs(px - x) < 40 * s) ? [.walk(px)] : [.duck, .turnUp(px, ly, e), .wait(0.4), .rise]
        }
        // room to stand beside the window, on the floor (the bat: under the menu bar), not on another pet
        let taken = world.pets.filter { $0 !== self && $0.mode == .call }.map { $0.callAct.base.x }
        func beside(_ side: CGFloat) -> CGFloat? {
            guard let w else { return nil }
            let px = (side < 0 ? w.minX : w.maxX) + side * half
            return px > a.minX + half - 6 * s && px < a.maxX - half + 6 * s && !taken.contains { abs($0 - px) < 40 * s } ? px : nil
        }
        let near: CGFloat = w.map { x < $0.midX ? -1 : 1 } ?? 1
        let clear = w.map { bat ? a.maxY - $0.maxY : $0.minY - a.minY } ?? 0                 // between the window and where it stands

        if callAct.scene == .box {
            let spot: CGFloat
            if callAct.chosen || boxWanted != nil {                                 // you decide: right where it is, or beside whoever is in the way
                let wide = 23 * s + 4 * world.scale
                spot = callAct.sign == .leaving || !here ? within(x)
                    : within(x + (freeStep(0, taken: petsAlong().map { ($0.at, $0.need - bodyHalf + wide) }) ?? 0))
            }
            else if w != nil, clear > 42 * s, !taken.contains(where: { abs($0 - x) < 40 * s }) { spot = within(x) }
            else if let b = beside(near) ?? beside(-near) { spot = b }
            else { spot = [a.minX + a.width * 0.16, a.maxX - a.width * 0.16].first { px in !taken.contains { abs($0 - px) < 40 * s } } ?? within(x) }
            callAct.steps = get(to: spot, line) + (callAct.sign == .leaving ? [.goodbye, .strollOff, .lurk] : [.boxUp, .boxHello, .boxStay])
            return
        }
        if let w {
            let little = w.width < a.width * 0.45 && w.height < a.height * 0.6
            // on top of the window; the bat hangs from under it
            let edgeY = bat ? w.minY : w.maxY, above = bat ? w.minY - a.minY : a.maxY - w.maxY
            let onTop = above > room && w.width > 44 * s && (bat || w.maxY > a.minY + room)
            // round its sides, when it reaches down to the floor
            let sides = [-near, near].filter { side in (side < 0 ? w.minX - a.minX : a.maxX - w.maxX) > 20 * s }
            let out = sides.last { beside($0) != nil }
            if let out, !bat, clear < 14 * s, w.width > 90 * s, !(little && onTop) {
                let wall: CGFloat = out < 0 ? w.minX : w.maxX
                let inside = wall - out * 26 * s, outside = wall + out * half, front = wall - out * 24 * s
                var steps: [CallAct.Step] = here ? [.walk(outside)] : [.duck, .turnUp(inside, line, e)]
                steps.append(.goBehind(inside))
                for side in [out, sides.contains(-out) ? -out : out] {
                    steps.append(.wait(0.6))
                    steps.append(.lean(side, side < 0 ? w.minX : w.maxX))
                }
                steps += [.wait(0.4), .turnUp(inside, line, e), .comeOut(outside), .walk(front), .hello]
                steps += [.walk(outside), .settle, .sleep]
                callAct.steps = steps
                return
            }
            if onTop && (little || !bat) {
                callAct.perch = w
                let gap = min(w.width / 4, 60 * s), l = max(w.minX + 18 * s, w.midX - gap), r = min(w.maxX - 18 * s, w.midX + gap)
                let steps: [CallAct.Step] = [.duck, .turnUp(l, edgeY, e), .wait(0.8), .pop, .turnUp(max(l, r), edgeY, e), .wait(0.5), .pop]
                callAct.steps = steps + [.wait(0.6), .rise, .hello, .settle, .sleep]
                return
            }
        }
        // the call fills the screen: up from the bottom edge (the bat: down from the top)
        let span = w ?? a
        let corner = [a.minX + 20 * s, a.maxX - 20 * s].first { px in !taken.contains { abs($0 - px) < 40 * s } } ?? a.minX + 20 * s
        let l = within(span.minX + span.width / 4), r = within(span.maxX - span.width / 4)
        callAct.covering = true
        var steps: [CallAct.Step] = [.duck, .turnUp(l, line, e), .wait(0.8), .pop, .turnUp(r, line, e), .wait(0.5), .pop]
        steps += [.turnUp(within(span.midX), line, e), .wait(0.6), .rise, .hello]
        steps += [.duck, .turnUp(corner, line, e), .wait(0.3), .rise, .settle, .sleep]
        callAct.steps = steps
    }

    /// Wrapping up: the call's over (or something better came along: food, a toy, you).
    private func endCallAct(_ over: Bool) {
        guard !callAct.ending else { return }
        if callAct.steps.isEmpty { setMode(.idle); return }       // it hadn't started yet
        callAct.ending = true
        // interrupted early on in the call: another go at it later
        if !over && !callAct.chosen && world.call.on && world.call.retries > 0 && t - callAct.started < 12 {
            world.call.retries -= 1
            world.call.todo.insert(callAct.scene, at: 0)
            world.call.nextTurn = t + 6
        }
        let asleep = [.half, .lie, .asleep].contains(callAct.look), out = callAct.off != 0
        if !out { callAct.behind = nil }
        callAct.covering = false
        callAct.at = 0; callAct.stepT = 0
        var steps: [CallAct.Step] = []
        if out {                            // back in from the side
            steps = [.walk(callAct.wall - callAct.off * 34 * s)] + (over ? [.bye] : [])
        } else if callAct.box > 0 {
            steps = over ? [.boxFree, .boxDown] : [.boxDown]
        } else {
            if callAct.sunk > 0 { steps.append(.rise) }
            if over && asleep { steps.append(.wake) }
            if over { steps.append(.bye) }
        }
        callAct.steps = steps + [.leave]
    }

    /// The screen changed under it (fullscreen, gravity): it gives up its place and carries on like everyone else.
    func callMoved() { endCallAct(false) }

    func callThink(_ dt: Double) {
        if callAct.steps.isEmpty {
            // (a bird that had to land first takes its turn now)
            if callAct.started == 0, let want = boxWanted { openBox(want) }
            if callAct.started == 0 {
                guard world.call.todo.contains(callAct.scene) else { setMode(.idle); return }
                takeTurn(callAct.scene)
            }
            planCall()
        }
        callAct.stepT += dt
        if !callAct.ending {
            if callAct.chosen && callAct.sign == .meeting && world.call.on { callAct.chosen = false; boxForCall = true }
            if callAct.chosen { if following || studying { boxWanted = nil; endCallAct(false) } }
            else if !world.call.on { boxWanted = nil; callAct.askNext = callAct.scene == .box; endCallAct(true) }
            else if stillness > 0 && boxWanted == nil || studying || following || (world.typingNow && isEarlyWalk) { endCallAct(false) }
            else if let f = callAct.perch, windowMoved(from: f) { endCallAct(false) }
            else if callAct.atWindow && world.call.covered { endCallAct(false) }
            if !callAct.ending, resting, world.items.contains(where: { !$0.gone && ($0.isBall && family != .bat && callAct.scene == .crash || $0.isFood && hungry && $0.claim == nil && !$0.refusedBy) }) { endCallAct(false) }
        }
        duckFromCursor(dt)
        let k = callAct.stepT
        switch callAct.step {
        case .duck:
            callAct.look = .wide
            callAct.sunk = Double(callAct.height + 2) * smooth(k / 0.35)
            if k > 0.35 { callNext() }
        case let .turnUp(nx, ny, e):
            edge = e; facing = 1
            callAct.base = CGPoint(x: nx, y: ny); callAct.sunk = 60
            callAct.look = .wide
            callNext()
        case let .walk(to):
            callAct.look = .stand
            if stroll(to, dt) { callNext() }
        case let .wait(secs):
            if k > secs { callNext() }
        case .pop:
            callAct.look = .wide
            let shown = Double(min(callAct.height, max(13, callAct.eyes + 5)))
            let q = min(smooth(k / 0.4), smooth((2 - k) / 0.28))
            callAct.sunk = k >= 2 ? 60 : Double(callAct.height + 2) - (shown + 2) * q
            if k >= 2 { callNext() }
        case .rise:
            callAct.look = callAct.ending ? .sit : .happy
            callAct.sunk = Double(callAct.height + 2) * (1 - smooth(k / 0.45))
            if k > 0.45 { callAct.sunk = 0; callNext() }
        case let .goBehind(to):
            callAct.look = .stand
            callAct.behind = veil
            callAct.sunk = 0
            if stroll(to, dt) { callNext() }
        case let .lean(side, wall):
            callAct.look = .stand
            facing = Int(side)
            callAct.behind = veil
            let q = min(smooth(k / 0.45), smooth((2 - k) / 0.28))
            callAct.sunk = 0
            callAct.base.x = wall + side * (CGFloat(min(17, callAct.nose + 4)) * CGFloat(q) - CGFloat(callAct.nose + 3)) * s
            if k >= 2 { callNext() }
        case let .comeOut(to):
            callAct.look = .stand
            callAct.sunk = 0
            callAct.behind = veil
            if stroll(to, dt) { callAct.behind = nil; callNext() }
        case .hello:
            callAct.look = .happy
            if !callAct.covering, callAct.perch == nil { callAct.covering = true }
            if k - dt <= 0.15 && k > 0.15 { say(["HI EVERYONE!"], 1.9) }
            if k > 2.5 {
                if case .walk? = callAct.at + 1 < callAct.steps.count ? callAct.steps[callAct.at + 1] : nil { callAct.covering = false }
                callNext()
            }
        case .settle:
            callAct.look = k < 1.2 ? .half : .lie
            if k > 2.2 { nextZ = t + 0.8; callNext() }
        case .sleep:
            callAct.look = .asleep
            if t > nextZ && callAct.ducked == 0 { nextZ = t + rnd(1.4, 2.2); spawnZ() }
        case .boxUp:
            // up it hops, the box pops up underneath, and it drops in
            callAct.look = k < 0.3 ? .sit : .hop
            if k < 0.3 { break }
            let j = min(1, (k - 0.3) / 0.7), feet = Double(callAct.tall - boxHigh)
            callAct.box = max(0.01, smooth((j - 0.12) / 0.38))
            callAct.over = j < 0.5 ? feet + 68 * j * (1 - j) : feet + 17 + (-20 - feet) * pow(j * 2 - 1, 2)
            if k > 1.15 { callNext() }
        case .boxHello:
            callAct.look = .happy
            overRim(peep: false)
            if k - dt <= 0.25 && k > 0.25 { say([world.call.on ? "I HAVE ONE TOO" : "IN A MEETING"], 2.1) }
            if k > 2.8 { overRim(peep: true); callAct.nextPeep = t + 5; callNext() }
        case .boxStay: boxThink()
        case .boxFree:
            callAct.free = true; callAct.look = .happy
            overRim(peep: false)
            let j = (k * 2).truncatingRemainder(dividingBy: 1)
            callAct.hop = k > 0.5 && k < 1.5 ? Int((24 * j * (1 - j)).rounded()) : 0          // two happy little hops
            if k - dt <= 0.4 && k > 0.4 { say(["ALL DONE!"], 1.7) }
            if k - dt <= 0.6 && k > 0.6 { throwPapers(6) }
            if k - dt <= 1.1 && k > 1.1 { throwPapers(4) }
            if k > 2.4 { callNext() }
        case .boxDown:
            callAct.look = .sit; callAct.hop = 0
            // the box goes, and it's left standing there
            callAct.overTo = Double(callAct.tall - boxHigh)
            callAct.box = 1 - smooth((k - 0.15) / 0.4)
            if k > 0.6 { callAct.box = 0; callAct.boxWide = 0; callNext() }
        case .goodbye:
            callAct.look = .happy
            if k - dt <= 0.15 && k > 0.15 { say(["SEE YOU SOON!"], 1.9) }
            if k > 2.3 { callNext() }
        case .strollOff:
            callAct.look = .stand
            if callAct.off == 0 {                       // the nearer side of its screen
                let u = up(edge), a = world.area(near: CGPoint(x: callAct.base.x, y: callAct.base.y + u.dy * 10))
                callAct.off = callAct.base.x < a.midX ? -1 : 1
                callAct.wall = callAct.off < 0 ? a.minX : a.maxX
                callAct.behind = CGRect(x: callAct.off < 0 ? callAct.wall - 1e5 : callAct.wall, y: -1e5, width: 1e5, height: 2e5)
            }
            if stroll(callAct.wall + callAct.off * 26 * s, dt) {
                callAct.nextPeep = t + 5; callAct.looked = Date(); callAct.goneAt = t
                callNext()
            }
        case .lurk: lurk()
        case .wake:
            callAct.look = k < 0.5 ? .lie : .sit
            particles.removeAll()
            if k > 0.9 { callNext() }
        case .bye:
            callAct.look = .happy
            if k - dt <= 0.1 && k > 0.1 { say([callAct.off == 0 ? "BYE!" : callAct.welcome ? "WELCOME BACK!" : "I'M BACK!"], callAct.off == 0 ? 1.2 : 1.8) }
            if k > (callAct.off == 0 ? 1.4 : 2) { callNext() }
        case .leave:
            leaveCall()
            return
        }
        if callAct.box > 0 {                                // up and down in the box, quickly but never in one jump
            let d = callAct.overTo - callAct.over
            if case .boxUp = callAct.step {} else { callAct.over += abs(d) < 0.5 ? d : d * min(1, dt * 11) }
        }
        placeForCall()
    }

    private func windowMoved(from f: CGRect) -> Bool {
        guard let w = world.call.frame else { return true }
        return abs(w.minX - f.minX) + abs(w.minY - f.minY) > 6 || abs(w.width - f.width) + abs(w.height - f.height) > 6
    }

    private func callNext() { callAct.at += 1; callAct.stepT = 0 }
    private var resting: Bool { switch callAct.step { case .sleep, .settle, .boxStay: return true; default: return false } }
    /// Only just setting off: if you start typing now it types along instead.
    private var isEarlyWalk: Bool { if case .walk = callAct.step { return callAct.at == 0 }; return false }

    /// The strip of screen the call's window covers, floor to ceiling: what's in it is behind the window.
    private var veil: CGRect? { (world.call.frame).map { CGRect(x: $0.minX, y: -1e5, width: $0.width, height: 2e5) } ?? callAct.behind }

    private func stroll(_ to: CGFloat, _ dt: Double) -> Bool {
        let d = to - callAct.base.x
        guard abs(d) > 2 else { return true }
        facing = (d > 0) == (edge != 2) ? 1 : -1
        let far = abs(d) > 90 * s
        let speed: CGFloat = species == .turtle ? 34 : far && !isBird ? 130 : isBird ? 75 : 70
        callAct.base.x += (d > 0 ? 1 : -1) * min(abs(d), speed * world.scale / 4 * CGFloat(dt))
        moving = true; running = far && !isBird && species != .turtle
        walkT += dt
        return false
    }

    /// Off the side of the screen while you're away: every now and then it leans in from the corner for a look, and once
    /// you're back it comes back too.
    private func lurk() {
        callAct.look = .stand
        let side = -callAct.off
        if t > callAct.nextPeep {
            callAct.leanAt = t
            callAct.nextPeep = t + rnd(25, 70)
            if chance(0.4) { say(["BRB"], 2.2) }
        }
        let k = t - callAct.leanAt
        let q = min(smooth(k / 0.45), smooth((3.2 - k) / 0.4))
        facing = Int(side) * (edge == 2 ? -1 : 1)
        callAct.base.x = callAct.wall + side * (CGFloat(min(17, callAct.nose + 4)) * CGFloat(q) - CGFloat(callAct.nose + 3)) * s
        // (a locked screen stops the pets' clock, so the real one is looked at too)
        if world.idleSecs > 45 || Date().timeIntervalSince(callAct.looked) > 45 { callAct.away = true }
        callAct.looked = Date()
        let stayed = !callAct.away && t - callAct.goneAt > 90            // you never left after all: it's not staying out there alone
        if (callAct.away && world.idleSecs < 1 || stayed) && k > 3.2 {
            boxWanted = nil
            callAct.welcome = callAct.away
            endCallAct(true)
        }
    }
    var lurking: Bool { if case .lurk = callAct.step { return mode == .call }; return false }

    /// No more meetings: its notes go up in the air. (The bat's canvas is upside down, so there they fall the other way.)
    private func throwPapers(_ n: Int) {
        let fall: Double = edge == 2 ? -1 : 1
        for i in 0..<n {
            let side = Double(i) / Double(n - 1) * 2 - 1
            spawn(.paper, Double(callAct.boxMid) + side * 7, Double(head.y) + (edge == 2 ? 0 : 6), vx: side * 32 + rnd(-6, 6), vy: -fall * rnd(28, 46),
                  life: rnd(3, 4.2), g: fall * 55, size: i)
        }
    }

    private func overRim(peep: Bool) {
        let eyes = Double(callAct.eyes + (species == .goose ? 6 : 4))
        callAct.overTo = peep ? eyes : min(Double(callAct.tall - 3), max(eyes + 3, 15))
    }

    /// In its meeting: its eyes over the rim for a while, down out of sight for longer, the box giving a wiggle.
    private func boxThink() {
        callAct.look = .wide
        guard t > callAct.nextPeep else { return }
        if callAct.overTo > 0 {
            callAct.overTo = -3
            callAct.nextPeep = t + rnd(12, 40)
            callAct.wiggleUntil = t + 1.6
        } else {
            overRim(peep: chance(0.75))
            callAct.nextPeep = t + rnd(4, 9)
        }
    }

    /// In front of your call and your cursor's coming: down it goes, and back up a little after you've gone.
    private func duckFromCursor(_ dt: Double) {
        if callAct.covering {
            let m = Pet.testMouse ?? NSEvent.mouseLocation, u = up(edge), b = callAct.base
            let wide = max(20, CGFloat(callAct.boxWide) / 2 + 10) * s, high = 36 * s
            let spot = CGRect(x: b.x - wide, y: u.dy > 0 ? b.y - 4 * s : b.y - high, width: 2 * wide, height: high + 4 * s)
            if spot.contains(m) { callAct.cursorAt = t }
        }
        let down = callAct.covering && t - callAct.cursorAt < 1.5
        callAct.ducked = clamp(callAct.ducked + (down ? 1 : -1) * dt / 0.22, 0, 1)
    }

    /// Its window goes where its feet are; whatever is past the edge isn't drawn (`veilCall`).
    private func placeForCall() {
        let u = up(edge), down = CGFloat(max(callAct.sunk, Double(callAct.height + 2) * smooth(callAct.ducked)).rounded()) * s
        x = callAct.base.x - u.dx * down
        y = callAct.base.y - u.dy * down
        hopY = 0; hopV = 0; vx = 0; vy = 0
    }

    /// Off the call, and back to normal: down off the window, or up to the top edge if that's where everyone is.
    private func leaveCall() {
        if world.fullscreenUp && !isBird && edge != 2 && callAct.perch == nil {
            let a = world.area(near: CGPoint(x: callAct.base.x, y: callAct.base.y + 10))
            callAct.steps = [.duck, .turnUp(clamp(x, a.minX + margin, a.maxX - margin), a.maxY, 2), .wait(0.3), .rise, .leave]
            callAct.at = 0; callAct.stepT = 0
            placeForCall()
            return
        }
        let ask = callAct.askNext
        setMode(.idle)
        act = isBird || edge == 2 ? .stand : .sit; actT = 0; actDur = rnd(2, 4)
        if ask { world.askWhatNext(self) }
    }

    /// Something else takes over, from wherever it is. True: it's up on a window, so it comes down first and does it then.
    func quitCall(for m: Mode) -> Bool {
        let perched = callAct.perch != nil && edge % 2 == 0 && abs(callAct.base.y - (edge == 2 ? area().maxY : area().minY)) > 3
        // off to bed or to its book: that's the end of the box. Picked up, or out for a snack, it sets it up again after
        if m == .yawning || m == .study { boxWanted = nil }
        else if callAct.scene == .box && !callAct.ending && (callAct.box > 0 || callAct.off != 0) && boxWanted == nil { boxWanted = callAct.sign; boxForCall = !callAct.chosen }
        let b = callAct.base, begun = !callAct.steps.isEmpty, off = callAct.off, wall = callAct.wall
        callAct = CallAct()
        let inside: (CGFloat) -> CGFloat = { [bodyHalf] v in off == 0 ? v : off < 0 ? max(v, wall + bodyHalf) : min(v, wall - bodyHalf) }     // (called back from past the side of the screen)
        x = inside(x)
        guard begun, ![.held, .glide, .drift, .fly].contains(m) else { return false }
        x = inside(b.x); y = b.y
        if perched {
            mode = .idle
            if family == .bat { swoop(home: true) }
            else if wallMode { edge = 0; vx = 0; vy = -60; setMode(.drift) }
            else { edge = 0; startFalling() }
            afterLand = m == .idle || m == .walk ? nil : m
            return true
        }
        if wallMode {
            // (not right on a corner, which already counts as the next side)
            let (r, _) = perimeter(area())
            if edge % 2 == 0 { x = clamp(x, r.minX + 2, r.maxX - 2) }
            p = perimeterP(nearX: x, y: y)
        }
        return false
    }

    // MARK: How it looks

    var callFPS: Double {
        if callAct.ducked > 0 && callAct.ducked < 1 { return 24 }
        switch callAct.step {
        case .sleep: return 4
        case .wait: return 10
        case .lurk:
            let k = t - callAct.leanAt
            return k > 3.3 ? 2 : k > 0.5 && k < 2.8 ? 8 : 24
        case .settle, .hello, .bye, .wake: return 8
        case .boxStay: return abs(callAct.over - callAct.overTo) > 0.3 ? 24 : t < callAct.wiggleUntil ? 14 : callAct.over < 0 ? 2 : 5
        case .boxHello: return callAct.stepT < 0.6 ? 24 : 8
        case .pop, .lean: return callAct.stepT > 0.5 && callAct.stepT < 1.6 ? 8 : 24
        default: return 24
        }
    }

    func callPose(_ p: inout Pose, blink: Bool) {
        guard !moving else { return }
        p.prop = .none; p.bob = 0; p.tailUp = false; p.arm = .rest; p.mouth = .closed
        switch callAct.look {
        case .stand: p.stance = .stand; p.eyes = blink ? .closed : .wide
        case .wide: p.stance = .sit; p.eyes = blink ? .closed : .wide
        case .hop: p.stance = species == .turtle || species == .shark || isBird || family == .bat ? .sit : .leap; p.eyes = .happy
        case .sit: p.stance = .sit; p.eyes = blink ? .closed : .open
        case .happy: p.stance = .sit; p.eyes = .happy; p.mouth = t < bubbleUntil && Int(t * 6) % 2 == 0 ? .open : .closed
        case .half: p.stance = .sit; p.eyes = blink ? .closed : .half
        case .lie: p.stance = isBird ? .sit : .lie; p.eyes = Int(t * 2.5) % 2 == 0 ? .closed : .half
        case .asleep:
            p.eyes = .closed
            p.bob = t.truncatingRemainder(dividingBy: 3.2) < 1.6 ? 0 : 1
            if isBird { p.stance = .sit; birdSleepHead(&p, k: 1) } else { p.stance = .curl }
        }
    }

    /// Called with the pet drawn, before its outline: takes its measure, and puts the box round it.
    func boxUp(_ c: inout Canvas, _ a: Anchors) {
        guard let b = c.bounds() else { return }
        callAct.tall = g - b.1 + 1
        callAct.eyes = (a.eyes.first?.1 ?? b.1 + 7) - b.1
        callAct.nose = facing > 0 ? b.2 - cx : cx - b.0
        callAct.height = callAct.tall
        if callAct.boxWide == 0, case .boxUp = callAct.step {        // wide enough for it sitting down
            callAct.boxWide = min(47, max(35, b.2 - b.0 + 6)) | 1
            callAct.boxMid = clamp((b.0 + b.2) / 2, cx - 4, cx + 4)
        }
        guard callAct.box > 0 else { return }
        let wiggle = t < callAct.wiggleUntil && callAct.over < 0 ? [0, 1, 0, -1][Int(t * 13) % 4] : 0
        let w = callAct.boxWide, L = callAct.boxMid - w / 2 + wiggle, R = L + w - 1
        let rim = g - boxHigh + 1 + Int((Double(boxHigh + 5) * (1 - callAct.box)).rounded())
        // the pet, moved up or down behind the front of the box
        let shift = (g - boxHigh + 1) - Int(callAct.over.rounded()) - callAct.hop - b.1, was = c
        c = Canvas(c.w, c.h)
        for y in [rim - 3, rim - 2] where y <= g { c.hline(L + 1, R - 1, y, .crustDark) }
        for y in 0...g { for x in 0..<c.w {
            let v = was.get(x, y - shift)
            if v != 0 { c.px[y * c.w + x] = v }
            else if c.get(x, y) == Col.crustDark.rawValue, [(1, 0), (-1, 0), (0, 1), (0, -1)].contains(where: { was.get(x + $0.0, y - shift + $0.1) != 0 }) { c.set(x, y, .outline) }
        } }
        func row(_ l: Int, _ r: Int, _ y: Int, _ k: Col) { if y <= g { c.hline(l, r, y, k) } }
        for y in rim...(rim + boxHigh + 4) { row(max(0, L - 1), min(c.w - 1, R + 1), y, .clear) }        // (nothing of the pet through the front)
        row(L - 1, R + 1, rim - 1, .outline)
        for y in rim..<(rim + boxHigh) { row(L, R, y, y < rim + 2 ? .bread : .cookie); row(L - 1, L - 1, y, .outline); row(R + 1, R + 1, y, .outline) }
        for y in rim..<(rim + 3) { row(L - 7, L - 2, y, .bread); row(R + 2, R + 7, y, .bread) }          // the flaps
        for y in (rim + 12)..<(rim + 15) { row(L + w / 2 - 2, L + w / 2 + 2, y, .cheeseLight) }          // tape
        // the sign on the front (the right way up for the bat too, whose box hangs upside down)
        let sign = callAct.free ? "FREE" : "MEETING", wide = textWidth(sign) - 1
        var tx = L + (w - wide) / 2
        for ch in sign {
            guard let rows = glyphs[ch] else { continue }
            for (r, line) in rows.enumerated() { for (i, dot) in line.enumerated() where dot == "X" {
                let (px, py) = (tx + i, rim + 5 + r)
                if edge == 2 { row(L + R - px, L + R - px, 2 * rim + 14 - py, .choc) } else { row(px, px, py, .choc) }
            } }
            tx += rows[0].count + 1
        }
        if let n = c.bounds() { callAct.height = g - n.1 + 1 }
        head = (callAct.boxMid, min(rim - 1, b.1 + shift))
    }

    /// Rubs out whatever is past the edge it's ducked under, or behind the call's window.
    func veilCall(_ c: inout Canvas) {
        let down = callAct.sunk > 0 || callAct.ducked > 0
        guard down || callAct.behind != nil else { return }
        let o = windowOrigin(), u = up(edge), b = callAct.base
        for yy in 0..<c.h { for xx in 0..<c.w where c.px[yy * c.w + xx] != 0 {
            let v = toView(Double(xx) + 0.5, Double(yy) + 0.5), q = CGPoint(x: o.x + v.x, y: o.y + sideH - v.y)
            if down && (q.x - b.x) * u.dx + (q.y - b.y) * u.dy < 0 || callAct.behind?.contains(q) == true { c.px[yy * c.w + xx] = 0 }
        } }
        hitCells = c.bounds()
    }
}
