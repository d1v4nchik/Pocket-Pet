// When a call ends, the pets celebrate: ALL DONE!, two happy hops, and the notes go up in the air. While you're on it they
// sit with their snacks, like at the movies (`Pet.snacking`).
//
// Only a real call counts (see `callNow`): a call app or a browser that's using the microphone, or a meeting app that's
// keeping the screen awake and making sound, and still at it a few seconds later. Nothing is recorded or listened to;
// macOS is only asked which apps have the microphone open.
//
// To see it any time: `PocketPet --call` takes the app in front as being on a call for the first minute.

import Cocoa
import CoreAudio

/// The call you're on, if any.
struct CallWatch {
    var pid: pid_t?
    var since = 0.0
    fileprivate var pending: pid_t?, pendingSince = 0.0, lastSeen = 0.0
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
        guard call.on, t - call.lastSeen > 4 else { return }
        musicLog("call over")
        let long = t - call.since > 30                       // (not for one nobody picked up)
        call = CallWatch()
        if long && !hidden && !sharing { celebrate() }
    }

    /// No more meetings! Everyone who isn't busy or asleep.
    func celebrate() {
        let up = pets.filter(\.canCheer)
        for (i, p) in up.enumerated() { p.cheer(after: Double(i % 5) * 0.11, says: i == 0) }
    }

    private func startCall(_ pid: pid_t) {
        musicLog("on a call (\(NSRunningApplication(processIdentifier: pid)?.localizedName ?? "?"))")
        call = CallWatch()
        call.pid = pid; call.since = t; call.lastSeen = t
    }
}

extension Pet {
    var canCheer: Bool {
        [.idle, .walk, .fly, .typing, .watching, .listening, .beg, .vocal, .petted, .hunt, .zoomies, .tired].contains(mode)
            && !(mode == .idle && act == .peek) && stillness < 2 && !following && riding == nil && pal == nil && visiting == nil
    }

    func cheer(after wait: Double, says: Bool) {
        cheerWait = wait; cheerSays = says
        begin(.cheer)
    }

    /// Two happy hops, and its notes in the air.
    func cheerThink(_ dt: Double) {
        moving = false; running = false
        let k = modeT - cheerWait, was = k - dt, j = (k * 2).truncatingRemainder(dividingBy: 1), few = world.pets.count > 2
        func at(_ s: Double) -> Bool { was <= s && k > s }
        hopY = k > 0.5 && k < 1.5 ? CGFloat((24 * j * (1 - j)).rounded()) * s : 0
        if at(0.4) && cheerSays { say(["ALL DONE!"], 1.7) }
        if at(0.6) { throwPapers(few ? 3 : 6) }
        if at(1.1) { throwPapers(few ? 2 : 4) }
        if k > 2.8 { setMode(.idle); act = isBird || edge == 2 ? .stand : .sit; actT = 0; actDur = rnd(2, 4) }
    }

    /// (The bat's canvas is upside down, so there they fall the other way.)
    private func throwPapers(_ n: Int) {
        let fall: Double = edge == 2 ? -1 : 1
        for i in 0..<n {
            let side = Double(i) / Double(n - 1) * 2 - 1
            spawn(.paper, Double(cx) + side * 7, Double(head.y) + (edge == 2 ? 0 : 6), vx: side * 32 + rnd(-6, 6), vy: -fall * rnd(28, 46),
                  life: rnd(3, 4.2), g: fall * 55, size: i)
        }
    }

    func cheerPose(_ p: inout Pose) {
        p.stance = .sit; p.prop = .none; p.bob = 0; p.tailUp = false; p.arm = .rest
        p.eyes = .happy; p.mouth = t < bubbleUntil && Int(t * 6) % 2 == 0 ? .open : .closed
    }
}
