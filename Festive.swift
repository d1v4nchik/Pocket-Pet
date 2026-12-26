// The Closet on a holiday: some things have a version that only shows up while the holiday is on, next to the everyday
// ones. A pet wears it by itself, and goes back to what you had picked once the holiday is over: your pick stays where it
// was the whole time. Pick something else during the holiday and that's what it wears until the next one. The switch in
// Settings ("Holiday outfits") stops it from being worn by itself; you can still pick it.

import Foundation

/// The things with a holiday version.
enum FestiveKind: String { case blanket, float }

/// What you picked yourself during a holiday, for the things that have a version for it. Out of date once it's over.
struct Festive: Codable, Equatable {
    var holiday: String                       // this time around: "easter-2027-3"
    var picks: [String: String] = [:]         // the holiday version it wears, by kind; empty for its everyday one
    /// The holiday version is worn without asking.
    static var byItself = true
}

extension Outfit {
    /// The holiday version it wears today, out of today's `options` (the first one is the usual one of the holiday).
    func festive(_ kind: FestiveKind, _ options: [String]) -> String? {
        guard !options.isEmpty, let today = Season.holiday else { return nil }
        if let own = festive, own.holiday == today.id, let pick = own.picks[kind.rawValue] { return options.contains(pick) ? pick : nil }
        return Festive.byItself ? options[0] : nil
    }

    /// You picked a holiday version, or an everyday one (nil). On a normal day there's nothing to remember.
    mutating func pickFestive(_ kind: FestiveKind, _ option: String?) {
        guard let today = Season.holiday else { festive = nil; return }
        var own = festive.flatMap { $0.holiday == today.id ? $0 : nil } ?? Festive(holiday: today.id)
        own.picks[kind.rawValue] = option ?? ""
        festive = own
    }

    /// What it has on today: its own outfit, with the holiday versions in their place.
    var today: Outfit {
        guard Season.holiday != nil, let b = festive(.blanket, Blanket.festive.map(\.rawValue)).flatMap(Blanket.init) else { return self }
        var o = self, own = cozy ?? Cozy()
        own.blanket = b
        o.cozy = own
        return o
    }
}
