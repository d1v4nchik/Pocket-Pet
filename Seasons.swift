// The year's schedule: which seasons and holidays are on today. Looks and treats ask here (`Season.winter.isOn`), so
// each one shows up and goes away on its own days, and the normal version, which always stays in the code, comes back
// by itself. There's no timer: the date is looked at when something asks, and the answer is kept for up to an hour.

import Foundation

enum Season: String, CaseIterable {
    // holidays first: a holiday's look goes before the look of the season it falls in
    case newYear, eid, lunarNewYear, valentines, stPatricks, holi, easter, tanabata, midAutumn, diwali, dayOfTheDead, halloween
    case hanukkah, christmas
    case winter, spring, summer, autumn

    /// Seasons with a menu look of their own: all but Christmas, which wears winter's.
    static let menuLooks = Set(allCases).subtracting([.christmas])

    /// What it's called in Settings.
    var title: String {
        switch self {
        case .newYear: return "New Year's"
        case .eid: return "Eid"
        case .lunarNewYear: return "Lunar New Year"
        case .valentines: return "Valentine's Day"
        case .stPatricks: return "St. Patrick's Day"
        case .holi: return "Holi"
        case .easter: return "Easter"
        case .tanabata: return "Tanabata"
        case .midAutumn: return "Mid-Autumn Festival"
        case .diwali: return "Diwali"
        case .dayOfTheDead: return "Day of the Dead"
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
        case .eid, .tanabata, .midAutumn, .diwali, .dayOfTheDead: return nil          // (no food of their own yet)
        case .winter, .spring, .summer, .autumn: return nil
        }
    }

    /// The ones switched off in Settings. Only these are saved, so a new one starts switched on.
    static var off: Set<Season> = [] { didSet { goodUntil = .distantPast } }

    typealias Days = (first: DateComponents, last: DateComponents)

    /// The first and last day, for each time it starts in `year`: once, but Eid comes twice or more.
    func days(startingIn year: Int) -> [Days] {
        func day(_ m: Int, _ d: Int, _ y: Int = 0) -> DateComponents { DateComponents(year: year + y, month: m, day: d) }
        switch self {
        case .winter: return [(day(12, 1), day(3, 0, 1))]            // through the last day of February
        case .spring: return [(day(3, 1), day(5, 31))]
        case .summer: return [(day(6, 1), day(8, 31))]
        case .autumn: return [(day(9, 1), day(11, 30))]
        case .christmas: return [(day(12, 18), day(12, 26))]
        case .newYear: return [(day(12, 31), day(1, 1, 1))]
        case .valentines: return [(day(2, 10), day(2, 14))]
        case .stPatricks: return [(day(3, 15), day(3, 17))]
        case .tanabata: return [(day(7, 5), day(7, 7))]
        case .halloween: return [(day(10, 24), day(10, 31))]
        case .dayOfTheDead: return [(day(11, 1), day(11, 2))]
        case .lunarNewYear: return [Self.around(Self.lunarNewYear(year), from: -1, to: 6)]   // the eve and the first week
        case .easter: return [Self.around(Self.easter(year), from: -2, to: 1)]               // Good Friday to Easter Monday
        case .holi: return [Self.around(Self.holi(year), from: -1, to: 0)]                   // the bonfire night and the day of colors
        case .hanukkah: return [Self.around(Self.hanukkah(year), from: -1, to: 7)]           // it starts the evening before
        case .midAutumn: return [Self.around(Self.midAutumn(year), from: -1, to: 1)]
        case .diwali: return [Self.around(Self.diwali(year), from: -1, to: 1)]               // around the night of the lamps
        case .eid: return Self.eids(year).map { Self.around($0, from: 0, to: 2) }
        }
    }

    func isOn(_ date: Date) -> Bool {
        let c = Calendar(identifier: .gregorian), year = c.component(.year, from: date)
        return (days(startingIn: year - 1) + days(startingIn: year)).contains { d in      // last year's may still be going
            guard let first = c.date(from: d.first), let last = c.date(from: d.last),
                  let end = c.date(byAdding: .day, value: 1, to: last) else { return false }
            return date >= first && date < end
        }
    }

    /// The days it's on this time around, or the next time.
    func dates(from now: Date) -> (first: Date, last: Date)? {
        let c = Calendar(identifier: .gregorian), year = c.component(.year, from: now), today = c.startOfDay(for: now)
        for d in (year - 1...year + 1).flatMap({ days(startingIn: $0) }) {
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

    /// The holiday that's on, and a name for this time around ("easter-2027-3"), so what you pick during it only counts
    /// until it's over. Nil on a normal day, and with seasonal looks off.
    static var holiday: (season: Season, id: String)? {
        let on = today
        guard festive else { return nil }
        if on != holidayOf {
            holidayOf = on
            holidayToday = allCases.first { on.contains($0) && ![.winter, .spring, .summer, .autumn].contains($0) }.map { s in
                let day = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: s.dates(from: Date())?.first ?? Date())
                return (s, "\(s.rawValue)-\(day.year ?? 0)-\(day.month ?? 0)")
            }
        }
        return holidayToday
    }
    static var festive = true                                   // the "Seasonal looks" switch
    private static var holidayOf: Set<Season> = []
    private static var holidayToday: (season: Season, id: String)?

    /// For trying one out on any day: `PocketPet --season winter` (or `none`), or
    /// `defaults write local.honk.desktopgoose season winter`, then open the app again. Several: `winter,valentines`.
    private static let forced: Set<Season>? = {
        let args = CommandLine.arguments
        let flag = args.firstIndex(of: "--season").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
        guard let s = flag ?? UserDefaults.standard.string(forKey: "season"), !s.isEmpty else { return nil }
        return Set(s.split(separator: ",").compactMap { Season(rawValue: String($0)) })
    }()

    /// It's December, January or February, whatever is switched off in Settings.
    static var wintry: Bool { let on = today; return forced == nil ? cold : on.contains(.winter) }
    private static var cold = false

    private static var known: Set<Season> = []
    private static var goodUntil = Date.distantPast
    private static var today: Set<Season> {
        if let forced { return forced }
        let now = Date()
        if now >= goodUntil || goodUntil.timeIntervalSince(now) > 3600 {        // (the second: the clock was set back)
            known = Set(allCases.filter { !off.contains($0) && $0.isOn(now) })
            cold = Season.winter.isOn(now)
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

    /// Mid-Autumn from 2026 on (travelchinaguide.com), and the night of Diwali in India (testbook.com, diwali-info.pages.dev),
    /// as month * 100 + day.
    private static let midAutumns = [925, 915, 1003, 922, 912, 1001, 919, 908, 927, 916, 1004, 924, 913, 1002, 920,
                                     910, 929, 917, 1006]
    private static let diwalis = [1108, 1029, 1017, 1105, 1026, 1114, 1102, 1022, 1110, 1030, 1019, 1107, 1027, 1017, 1104, 1025, 1112, 1101, 1020]

    static func midAutumn(_ year: Int) -> DateComponents { listed(midAutumns, year) }
    static func diwali(_ year: Int) -> DateComponents { listed(diwalis, year) }

    /// A day from a list of 19 years that starts at 2026: after 19 years the moon is back at nearly the same dates.
    private static func listed(_ days: [Int], _ year: Int) -> DateComponents {
        let d = days[max(0, year - 2026) % days.count]
        return DateComponents(year: year, month: d / 100, day: d % 100)
    }

    /// Eid al-Fitr (1 Shawwal) and Eid al-Adha (10 Dhu al-Hijjah) by Saudi Arabia's calendar. Seeing the moon can move
    /// them a day. The Islamic year is about eleven days shorter, so now and then one of them comes twice.
    static func eids(_ year: Int) -> [DateComponents] {
        let g = Calendar(identifier: .gregorian)
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = g.timeZone
        guard let start = g.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12)) else { return [] }
        let first = hijri.component(.year, from: start)
        return (first...first + 1).flatMap { y in [(10, 1), (12, 10)].map { DateComponents(year: y, month: $0.0, day: $0.1, hour: 12) } }
            .compactMap { hijri.date(from: $0) }
            .map { g.dateComponents([.year, .month, .day], from: $0) }
            .filter { $0.year == year }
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
