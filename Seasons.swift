// The year's schedule: which seasons and holidays are on today. Looks and treats ask here (`Season.winter.isOn`), so
// each one shows up and goes away on its own days, and the normal version, which always stays in the code, comes back
// by itself. There's no timer: the date is looked at when something asks, and the answer is kept for up to an hour.

import Foundation

enum Season: String, CaseIterable {
    // holidays first: a holiday's look goes before the look of the season it falls in
    case newYear, lunarNewYear, valentines, stPatricks, holi, easter, halloween, hanukkah, christmas
    case winter, spring, summer, autumn

    /// Seasons with a menu look of their own. The others are only dates until theirs is drawn; add each one here then.
    static let menuLooks: Set<Season> = [.winter, .newYear, .lunarNewYear, .valentines, .holi, .hanukkah, .spring, .summer, .autumn]

    /// What it's called in Settings.
    var title: String {
        switch self {
        case .newYear: return "New Year's"
        case .lunarNewYear: return "Lunar New Year"
        case .valentines: return "Valentine's Day"
        case .stPatricks: return "St. Patrick's Day"
        case .holi: return "Holi"
        case .easter: return "Easter"
        case .halloween: return "Halloween"
        case .hanukkah: return "Hanukkah"
        case .christmas: return "Christmas"
        case .winter: return "Winter"
        case .spring: return "Spring"
        case .summer: return "Summer"
        case .autumn: return "Autumn"
        }
    }

    /// The food it brings: one for the pets that eat meat, one for the plant eaters. Seasons bring none.
    func food(meat: Bool) -> (ItemKind, String)? {
        switch self {
        case .newYear: return meat ? (.cupcake, "Cupcake") : (.pomegranate, "Pomegranate")
        case .lunarNewYear: return meat ? (.dumpling, "Dumpling") : (.tangerine, "Tangerine")
        case .valentines: return meat ? (.heartCookie, "Heart cookie") : (.rose, "Rose")
        case .stPatricks: return meat ? (.shamrockCookie, "Shamrock cookie") : (.luckyClover, "Lucky clover")
        case .holi: return meat ? (.gujiya, "Gujiya") : (.laddu, "Laddu")
        case .easter: return meat ? (.easterEgg, "Easter egg") : (.crossBun, "Hot cross bun")
        case .halloween: return meat ? (.candy, "Candy") : (.pumpkin, "Pumpkin")
        case .hanukkah: return meat ? (.latke, "Latke") : (.jellyDonut, "Jelly donut")
        case .christmas: return meat ? (.turkey, "Turkey") : (.gingerbread, "Gingerbread")
        case .winter, .spring, .summer, .autumn: return nil
        }
    }

    /// The ones switched off in Settings. Only these are saved, so a new one starts switched on.
    static var off: Set<Season> = [] { didSet { goodUntil = .distantPast } }

    /// The first and last day, for the one that starts in `year`.
    func days(startingIn year: Int) -> (first: DateComponents, last: DateComponents) {
        func day(_ m: Int, _ d: Int, _ y: Int = 0) -> DateComponents { DateComponents(year: year + y, month: m, day: d) }
        switch self {
        case .winter: return (day(12, 1), day(3, 0, 1))              // through the last day of February
        case .spring: return (day(3, 1), day(5, 31))
        case .summer: return (day(6, 1), day(8, 31))
        case .autumn: return (day(9, 1), day(11, 30))
        case .christmas: return (day(12, 18), day(12, 26))
        case .newYear: return (day(12, 31), day(1, 1, 1))
        case .valentines: return (day(2, 10), day(2, 14))
        case .stPatricks: return (day(3, 15), day(3, 17))
        case .halloween: return (day(10, 24), day(10, 31))
        case .lunarNewYear: return Self.around(Self.lunarNewYear(year), from: -1, to: 6)     // the eve and the first week
        case .easter: return Self.around(Self.easter(year), from: -2, to: 1)                 // Good Friday to Easter Monday
        case .holi: return Self.around(Self.holi(year), from: -1, to: 0)                     // the bonfire night and the day of colors
        case .hanukkah: return Self.around(Self.hanukkah(year), from: -1, to: 7)             // it starts the evening before
        }
    }

    func isOn(_ date: Date) -> Bool {
        let c = Calendar(identifier: .gregorian), year = c.component(.year, from: date)
        return [year - 1, year].contains { y in                      // the one that began last year may still be going
            let d = days(startingIn: y)
            guard let first = c.date(from: d.first), let last = c.date(from: d.last),
                  let end = c.date(byAdding: .day, value: 1, to: last) else { return false }
            return date >= first && date < end
        }
    }

    /// The days it's on this time around, or the next time.
    func dates(from now: Date) -> (first: Date, last: Date)? {
        let c = Calendar(identifier: .gregorian), year = c.component(.year, from: now), today = c.startOfDay(for: now)
        for y in year - 1...year + 1 {
            let d = days(startingIn: y)
            if let first = c.date(from: d.first), let last = c.date(from: d.last), last >= today { return (first, last) }
        }
        return nil
    }

    // MARK: Today

    /// Cheap enough to ask on every frame.
    var isOn: Bool { Self.today.contains(self) }

    /// Whose look the menu wears today; nil is the normal menu.
    static var menuLook: Season? { let on = today; return allCases.first { on.contains($0) && menuLooks.contains($0) } }

    /// The holiday whose food is in the menu today; nil is each pet's normal three.
    static var foodToday: Season? { let on = today; return allCases.first { on.contains($0) && $0.hasFood } }
    var hasFood: Bool { food(meat: true) != nil }

    /// For trying one out on any day: `PocketPet --season winter` (or `none`), or
    /// `defaults write local.honk.desktopgoose season winter`, then open the app again. Several: `winter,valentines`.
    private static let forced: Set<Season>? = {
        let args = CommandLine.arguments
        let flag = args.firstIndex(of: "--season").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
        guard let s = flag ?? UserDefaults.standard.string(forKey: "season"), !s.isEmpty else { return nil }
        return Set(s.split(separator: ",").compactMap { Season(rawValue: String($0)) })
    }()

    private static var known: Set<Season> = []
    private static var goodUntil = Date.distantPast
    private static var today: Set<Season> {
        if let forced { return forced }
        let now = Date()
        if now >= goodUntil || goodUntil.timeIntervalSince(now) > 3600 {        // (the second: the clock was set back)
            known = Set(allCases.filter { !off.contains($0) && $0.isOn(now) })
            let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
            goodUntil = min(midnight ?? now.addingTimeInterval(3600), now.addingTimeInterval(3600))
        }
        return known
    }

    // MARK: Holidays that move

    /// Lunar New Year from 2026 on, as month * 100 + day. Written down because the system's Chinese calendar is a day off
    /// when the new moon falls close to midnight in China: it says February 7 for 2027 and February 2 for 2030.
    private static let lunarNewYears = [217, 206, 126, 213, 203, 123, 211, 131, 219, 208, 128, 215, 204,
                                        124, 212, 201, 122, 210, 130, 217, 206, 126, 214, 202, 123]

    /// The first day of the Chinese calendar's year. Past the list, it's the calendar's own answer, between January 21
    /// and February 21.
    static func lunarNewYear(_ year: Int) -> DateComponents {
        if lunarNewYears.indices.contains(year - 2026) {
            let d = lunarNewYears[year - 2026]
            return DateComponents(year: year, month: d / 100, day: d % 100)
        }
        let g = Calendar(identifier: .gregorian)
        var chinese = Calendar(identifier: .chinese)
        chinese.timeZone = g.timeZone
        for n in 0..<32 {
            guard let noon = g.date(from: DateComponents(year: year, month: 1, day: 21 + n, hour: 12)) else { continue }
            let c = chinese.dateComponents([.month, .day], from: noon)
            if c.month == 1 && c.day == 1 { return g.dateComponents([.year, .month, .day], from: noon) }
        }
        return DateComponents(year: year, month: 2, day: 1)
    }

    /// Easter Sunday (Western churches), by the Gregorian rule.
    static func easter(_ year: Int) -> DateComponents {
        let a = year % 19, b = year / 100, c = year % 100
        let h = (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
        let l = (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
        let n = h + l - 7 * ((a + 11 * h + 22 * l) / 451) + 114
        return DateComponents(year: year, month: n / 31, day: n % 31 + 1)
    }

    /// The day of colors in India, from 2026 on, as month * 100 + day (timeanddate.com, calendardate.com).
    private static let holiDays = [304, 322, 311, 301, 320, 309]

    /// Past the list, it's worked out from the same new moon as Lunar New Year, which is right to about a day: the full
    /// moon after it, or the next one when that would still be in February.
    static func holi(_ year: Int) -> DateComponents {
        if holiDays.indices.contains(year - 2026) {
            let d = holiDays[year - 2026]
            return DateComponents(year: year, month: d / 100, day: d % 100)
        }
        let g = Calendar(identifier: .gregorian)
        guard let new = g.date(from: lunarNewYear(year)), let early = g.date(from: DateComponents(year: year, month: 2, day: 27)),
              let first = g.date(byAdding: .day, value: 15, to: new), let next = g.date(byAdding: .day, value: 44, to: new)
        else { return DateComponents(year: year, month: 3, day: 15) }
        return g.dateComponents([.year, .month, .day], from: first < early ? next : first)
    }

    /// Hanukkah's first day: 25 Kislev, the third month of the Hebrew calendar.
    static func hanukkah(_ year: Int) -> DateComponents {
        let g = Calendar(identifier: .gregorian)
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = g.timeZone
        for n in 0..<45 {
            guard let noon = g.date(from: DateComponents(year: year, month: 11, day: 20 + n, hour: 12)) else { continue }
            let c = hebrew.dateComponents([.month, .day], from: noon)
            if c.month == 3 && c.day == 25 { return g.dateComponents([.year, .month, .day], from: noon) }
        }
        return DateComponents(year: year, month: 12, day: 15)
    }

    private static func around(_ d: DateComponents, from: Int, to: Int) -> (DateComponents, DateComponents) {
        func moved(_ by: Int) -> DateComponents { DateComponents(year: d.year, month: d.month, day: (d.day ?? 1) + by) }
        return (moved(from), moved(to))
    }
}
