// The focus timer: Pomodoro and Flowmodoro. It keeps start times instead of counting, so nothing
// runs between one change and the next, and a Mac that slept or an app that restarted still shows the right time.

import Foundation

struct StudyClock: Codable, Equatable {
    /// Pomodoro counts down a set time. Flowmodoro counts up until you stop, and your break is a share of that.
    enum Kind: String, Codable { case pomodoro, flow }
    enum Phase: String, Codable { case focus, rest, longRest }
    enum Event: Equatable { case restBegan(minutes: Int), restOver }

    static let roundsPerSet = 4
    static let focusRange = 5...90, restRange = 1...30, longRange = 5...60, shareRange = 2...10
    static let longestFlowRest = 30 * 60.0      // left running all night, it still doesn't hand out a two hour break

    private(set) var kind = Kind.pomodoro
    private(set) var focus = 25, rest = 5, longRest = 15        // minutes
    private(set) var share = 5                                  // a flow break is one part in this many of the focus time
    private(set) var phase = Phase.focus
    private(set) var rounds = 0                                 // focus rounds finished in this set, 0 to 4
    private(set) var active = false                             // started, and not stopped since
    private var since: Date?                                    // running since then; nil: paused or waiting for you
    private var banked = 0.0                                    // seconds from before the last pause
    private var flowRest = 0.0                                  // how long this flow break is, in seconds

    var running: Bool { since != nil }
    var resting: Bool { phase != .focus }
    /// A new round is ready and waits for you to press play.
    var waiting: Bool { active && !running && phase == .focus && banked == 0 }

    func elapsed(_ now: Date) -> Double { banked + (since.map { max(0, now.timeIntervalSince($0)) } ?? 0) }

    /// How long this phase is; nil when it's open-ended (focus in Flowmodoro).
    var length: Double? {
        switch (phase, kind) {
        case (.focus, .flow): return nil
        case (.focus, .pomodoro): return Double(focus) * 60
        case (_, .flow): return flowRest
        case (.rest, .pomodoro): return Double(rest) * 60
        case (.longRest, .pomodoro): return Double(longRest) * 60
        }
    }

    /// When the phase that's running ends by itself: the one moment worth waking up for.
    var ends: Date? { length.flatMap { l in since.map { $0.addingTimeInterval(l - banked) } } }

    /// A moment the seconds on the clock change at while it runs, so a view that redraws once a second does it right then.
    var beat: Date { since.map { $0.addingTimeInterval(-banked) } ?? .distantPast }

    /// The seconds on the clock: what's left, or in a flow what you've done. A countdown rounds up, so it opens on
    /// 25:00 and reaches 0:00 exactly at the end.
    func shown(_ now: Date) -> Int {
        guard let length else { return Int(elapsed(now)) }
        return Int((max(0, length - elapsed(now)) - 0.001).rounded(.up))
    }
    func text(_ now: Date) -> String {
        let s = shown(now)
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
    /// 0 to 1 through the phase; nil in a flow.
    func progress(_ now: Date) -> Double? { length.map { $0 > 0 ? min(1, elapsed(now) / $0) : 1 } }
    /// The break a flow has earned so far, in seconds.
    func earned(_ now: Date) -> Double { min(Self.longestFlowRest, elapsed(now) / Double(share)) }

    // MARK: Buttons

    /// Start, carry on after a pause, or begin the round that's waiting.
    mutating func play(_ now: Date) {
        guard !running else { return }
        if phase == .focus && banked == 0 && rounds >= Self.roundsPerSet { rounds = 0 }        // a new set
        active = true
        since = now
    }
    mutating func pause(_ now: Date) {
        guard running else { return }
        banked = elapsed(now)
        since = nil
    }
    /// Back to the start: no phase, no rounds.
    mutating func stop() {
        phase = .focus; rounds = 0; active = false; since = nil; banked = 0; flowRest = 0
    }
    /// On to the next thing now: a break after focus (this is "Take a break" in a flow), or the next round after a break.
    /// A Pomodoro round you skip doesn't earn its tomato.
    @discardableResult
    mutating func skip(_ now: Date) -> Event? {
        guard active else { return nil }
        return next(at: now, finished: kind == .flow)
    }
    /// Another timer starts afresh.
    mutating func choose(_ k: Kind) {
        guard k != kind else { return }
        stop()
        kind = k
    }

    // MARK: Lengths

    mutating func setFocus(_ m: Int) { focus = Self.fit(m, Self.focusRange) }
    mutating func setRest(_ m: Int) { rest = Self.fit(m, Self.restRange) }
    mutating func setLongRest(_ m: Int) { longRest = Self.fit(m, Self.longRange) }
    mutating func setShare(_ n: Int) { share = Self.fit(n, Self.shareRange) }
    private static func fit(_ v: Int, _ r: ClosedRange<Int>) -> Int { min(max(v, r.lowerBound), r.upperBound) }

    // MARK: Time passing

    /// Moves on past everything that ended by `now`, and says what happened last. After focus the break begins by itself;
    /// after a break the next round waits, so it never runs while you're still in the kitchen.
    mutating func advance(_ now: Date) -> Event? {
        var last: Event?
        while let e = ends, e <= now { last = next(at: e, finished: true) }
        return last
    }

    private mutating func next(at now: Date, finished: Bool) -> Event {
        guard phase == .focus else {
            if phase == .longRest { rounds = 0 }
            phase = .focus; since = nil; banked = 0; flowRest = 0
            return .restOver
        }
        let done = elapsed(now)
        if kind == .flow {
            flowRest = max(60, min(Self.longestFlowRest, done / Double(share)))       // a minute at least
            phase = .rest
        } else {
            if finished { rounds = min(Self.roundsPerSet, rounds + 1) }
            phase = finished && rounds == Self.roundsPerSet ? .longRest : .rest
        }
        since = now; banked = 0
        return .restBegan(minutes: max(1, Int(((length ?? 0) / 60).rounded())))
    }
}
