// Everything the Focus tab remembers: the timer, your tasks with their categories and goals, and how long you focused
// each day. Time is added up when something changes (a pause, a break, another task), so nothing counts along.

import Foundation

struct StudyTask: Codable, Identifiable, Equatable {
    struct Step: Codable, Identifiable, Equatable {
        var id = UUID()
        var text: String
        var done = false
    }
    var id = UUID()
    var text: String
    var category: UUID?
    var due: Date?
    var steps: [Step] = []
    var seconds = 0.0           // focused on it so far
    fileprivate(set) var doneOn: Date?
    var done: Bool { doneOn != nil }
}

struct StudyCategory: Codable, Identifiable, Equatable {
    static let colors = 6       // how many the views have; the first ones are the easiest to tell apart
    var id = UUID()
    var name: String
    var color: Int
}

/// Hours a week, or a number of tasks to finish; for one category or for everything.
struct StudyGoal: Codable, Identifiable, Equatable {
    enum Kind: String, Codable { case hours, tasks }
    var id = UUID()
    var name = ""               // empty: the views say what it is, like "8h a week"
    var category: UUID?
    var kind: Kind
    var target: Int
    fileprivate(set) var made: Date
    fileprivate(set) var finished = 0
}

struct StudyBook: Codable, Equatable {
    private(set) var clock = StudyClock()
    private(set) var tasks: [StudyTask] = []
    private(set) var categories: [StudyCategory] = []
    private(set) var goals: [StudyGoal] = []
    private(set) var current: UUID?                             // the task the time goes to
    private(set) var dayGoal = 120                              // minutes
    private(set) var log: [String: [String: Double]] = [:]      // day: category (or "") : seconds
    private(set) var finished: [String: Int] = [:]              // day: tasks done
    private var counted: Date?                                  // focus time up to here is in the log

    static let dayGoalRange = 15...720
    static let keepDone = 30                                    // days a done task stays before it's cleared away

    // MARK: Timer

    mutating func play(_ now: Date) {
        settle(now)
        clock.play(now)
        if counted == nil && !clock.resting { counted = now }
    }
    mutating func pause(_ now: Date) { settle(now); clock.pause(now); counted = nil }
    mutating func stop(_ now: Date) { settle(now); clock.stop(); counted = nil }
    @discardableResult mutating func skip(_ now: Date) -> StudyClock.Event? {
        settle(now)
        let e = clock.skip(now)
        counted = nil
        return e
    }
    mutating func choose(_ k: StudyClock.Kind, _ now: Date) {
        guard k != clock.kind else { return }
        stop(now)
        clock.choose(k)
    }
    /// Moves on past what ended, like the clock does, and logs it.
    @discardableResult mutating func advance(_ now: Date) -> StudyClock.Event? {
        count(until: min(now, clock.ends ?? now))
        let e = clock.advance(now)
        if e != nil { counted = nil }
        return e
    }
    mutating func set(_ now: Date, _ change: (inout StudyClock) -> Void) { settle(now); change(&clock); settle(now) }
    mutating func setDayGoal(_ m: Int) { dayGoal = min(max(m, Self.dayGoalRange.lowerBound), Self.dayGoalRange.upperBound) }

    private mutating func settle(_ now: Date) { advance(now) }

    /// Adds the focus time since the last count to its day, category and task; a stretch over midnight goes to both days.
    private mutating func count(until end: Date) {
        guard let from = counted, clock.running, !clock.resting, end > from else { return }
        let i = tasks.firstIndex { $0.id == current }, key = i.flatMap { tasks[$0].category?.uuidString } ?? ""
        var a = from
        while a < end {
            let midnight = Self.calendar.dateInterval(of: .day, for: a)!.end, b = min(end, midnight)
            log[Self.day(a), default: [:]][key, default: 0] += b.timeIntervalSince(a)
            a = b
        }
        if let i { tasks[i].seconds += end.timeIntervalSince(from) }
        counted = end
    }

    // MARK: Tasks

    /// Adds a task; nil when there's nothing in it.
    @discardableResult
    mutating func add(_ text: String, category: UUID? = nil, due: Date? = nil) -> UUID? {
        guard let t = Self.tidy(text) else { return nil }
        let task = StudyTask(text: t, category: categories.contains { $0.id == category } ? category : nil, due: due)
        tasks.append(task)
        return task.id
    }
    mutating func rename(_ id: UUID, _ text: String) { if let t = Self.tidy(text) { edit(id) { $0.text = t } } }
    mutating func setDue(_ id: UUID, _ d: Date?) { edit(id) { $0.due = d } }
    mutating func move(_ id: UUID, to category: UUID?, _ now: Date) {
        settle(now)             // what's done so far stays with the old category
        edit(id) { $0.category = category }
    }
    mutating func toggle(_ id: UUID, _ now: Date) {
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        settle(now)
        let was = tasks[i].doneOn, by = was == nil ? 1 : -1, day = Self.day(was ?? now)
        tasks[i].doneOn = was == nil ? now : nil
        let n = max(0, finished[day, default: 0] + by)
        finished[day] = n == 0 ? nil : n
        for g in goals.indices where goals[g].kind == .tasks && (goals[g].category == nil || goals[g].category == tasks[i].category)
            && (was ?? now) >= goals[g].made { goals[g].finished = max(0, goals[g].finished + by) }
        if current == id && was == nil { current = nil }
    }
    mutating func remove(_ id: UUID, _ now: Date) {
        settle(now)
        tasks.removeAll { $0.id == id }
        if current == id { current = nil }
    }
    /// The time goes to this task from now on; nil: to no task.
    mutating func work(on id: UUID?, _ now: Date) {
        settle(now)
        current = tasks.contains { $0.id == id && !$0.done } ? id : nil
    }
    mutating func reorder(_ id: UUID, before other: UUID?) {
        guard id != other, let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        let t = tasks.remove(at: i)
        tasks.insert(t, at: tasks.firstIndex { $0.id == other } ?? tasks.count)
    }
    private mutating func edit(_ id: UUID, _ change: (inout StudyTask) -> Void) {
        if let i = tasks.firstIndex(where: { $0.id == id }) { change(&tasks[i]) }
    }

    mutating func addStep(_ id: UUID, _ text: String) { if let t = Self.tidy(text) { edit(id) { $0.steps.append(.init(text: t)) } } }
    mutating func toggleStep(_ id: UUID, _ step: UUID) {
        edit(id) { t in if let i = t.steps.firstIndex(where: { $0.id == step }) { t.steps[i].done.toggle() } }
    }
    /// An empty text takes the step away.
    mutating func renameStep(_ id: UUID, _ step: UUID, _ text: String) {
        let new = Self.tidy(text)
        edit(id) { t in
            guard let i = t.steps.firstIndex(where: { $0.id == step }) else { return }
            if let new { t.steps[i].text = new } else { t.steps.remove(at: i) }
        }
    }

    /// What the tasks window lists: everything open, and what you did today.
    func list(_ category: UUID? = nil, _ now: Date) -> [StudyTask] {
        tasks.filter { t in (category == nil || t.category == category) && (t.doneOn.map { Self.day($0) == Self.day(now) } ?? true) }
    }
    /// Clears tasks that were done long ago. Their time and their count stay in the stats.
    mutating func clean(_ now: Date) {
        guard let old = Self.calendar.date(byAdding: .day, value: -Self.keepDone, to: now) else { return }
        tasks.removeAll { t in t.doneOn.map { $0 < old } ?? false }
    }

    // MARK: Categories and goals

    @discardableResult
    mutating func addCategory(_ name: String) -> UUID? {
        guard let n = Self.tidy(name) else { return nil }
        if let same = categories.first(where: { $0.name.caseInsensitiveCompare(n) == .orderedSame }) { return same.id }
        let used = Set(categories.map(\.color)), free = (0..<StudyCategory.colors).first { !used.contains($0) }
        let c = StudyCategory(name: n, color: free ?? categories.count % StudyCategory.colors)
        categories.append(c)
        return c.id
    }
    mutating func editCategory(_ id: UUID, name: String? = nil, color: Int? = nil) {
        guard let i = categories.firstIndex(where: { $0.id == id }) else { return }
        if let n = name.flatMap(Self.tidy) { categories[i].name = n }
        if let color, (0..<StudyCategory.colors).contains(color) { categories[i].color = color }
    }
    /// Its tasks stay, without a category; its goals go; its time counts as "Other" in the stats.
    mutating func removeCategory(_ id: UUID, _ now: Date) {
        settle(now)
        categories.removeAll { $0.id == id }
        goals.removeAll { $0.category == id }
        for i in tasks.indices where tasks[i].category == id { tasks[i].category = nil }
    }
    @discardableResult
    mutating func addGoal(_ kind: StudyGoal.Kind, _ target: Int, name: String = "", category: UUID? = nil, _ now: Date) -> UUID {
        let g = StudyGoal(name: Self.tidy(name) ?? "", category: category, kind: kind, target: max(1, target), made: now)
        goals.append(g)
        return g.id
    }
    mutating func removeGoal(_ id: UUID) { goals.removeAll { $0.id == id } }

    /// How far a goal is, in its own unit (seconds or tasks), and out of how much.
    func progress(_ g: StudyGoal, _ now: Date) -> (done: Double, of: Double) {
        guard g.kind == .hours else { return (Double(g.finished), Double(g.target)) }
        let week = Self.calendar.dateInterval(of: .weekOfYear, for: now)!
        var sum = 0.0, d = week.start
        while d < week.end {
            sum += seconds(on: d, g.category, now)
            d = Self.calendar.date(byAdding: .day, value: 1, to: d)!
        }
        return (sum, Double(g.target) * 3600)
    }

    // MARK: Stats

    /// Focus on a day, with what's running now.
    func seconds(on d: Date, _ category: UUID? = nil, _ now: Date) -> Double {
        let day = Self.day(d), l = upToNow(now).log[day] ?? [:]
        return category.map { l[$0.uuidString] ?? 0 } ?? l.values.reduce(0, +)
    }
    private func upToNow(_ now: Date) -> StudyBook {
        guard counted != nil else { return self }
        var b = self
        b.advance(now)
        return b
    }

    enum Span: String, CaseIterable { case week, month, year }
    struct Stats {
        var bars: [(from: Date, seconds: Double)] = []          // a day each, or a month each for a year
        var total = 0.0, perDay = 0.0
        var days = 0, atGoal = 0, tasks = 0, streak = 0
        var categories: [(category: StudyCategory?, seconds: Double)] = []      // most first; nil: no category
    }
    /// The last 7 days, 30 days or 12 months, today included.
    func stats(_ span: Span, _ now: Date) -> Stats {
        let book = upToNow(now), cal = Self.calendar, today = cal.startOfDay(for: now)
        var s = Stats(), by: [String: Double] = [:]
        let start: Date
        switch span {
        case .week: start = cal.date(byAdding: .day, value: -6, to: today)!
        case .month: start = cal.date(byAdding: .day, value: -29, to: today)!
        case .year: start = cal.date(byAdding: .month, value: -11, to: cal.dateInterval(of: .month, for: now)!.start)!
        }
        var d = start, begun = false
        while d <= today {
            let l = book.log[Self.day(d)] ?? [:], sum = l.values.reduce(0, +), n = book.finished[Self.day(d)] ?? 0
            if span == .year && !s.bars.isEmpty && cal.isDate(d, equalTo: s.bars.last!.from, toGranularity: .month) {
                s.bars[s.bars.count - 1].seconds += sum
            } else { s.bars.append((d, sum)) }
            for (k, v) in l { by[k, default: 0] += v }
            s.total += sum; s.tasks += n
            if sum >= Double(book.dayGoal) * 60 { s.atGoal += 1 }
            begun = begun || sum > 0
            if begun { s.days += 1 }                             // days before you ever started don't pull the average down
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        s.perDay = s.days > 0 ? s.total / Double(s.days) : 0
        // days in a row; today only counts once you've started, but doesn't break it
        var c = today
        if (book.log[Self.day(c)] ?? [:]).isEmpty { c = cal.date(byAdding: .day, value: -1, to: c)! }
        while !(book.log[Self.day(c)] ?? [:]).isEmpty { s.streak += 1; c = cal.date(byAdding: .day, value: -1, to: c)! }
        var other = 0.0
        for (k, v) in by {
            if let cat = categories.first(where: { $0.id.uuidString == k }) { s.categories.append((cat, v)) } else { other += v }
        }
        s.categories.sort { $0.seconds > $1.seconds }
        if other > 0 { s.categories.append((nil, other)) }
        return s
    }

    // MARK: Helpers

    static var calendar = Calendar.current
    static func day(_ d: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    /// "6h 20m", "25m", "0m"
    static func text(_ seconds: Double) -> String {
        let m = Int(seconds / 60), h = m / 60
        return h == 0 ? "\(m)m" : m % 60 == 0 ? "\(h)h" : "\(h)h \(m % 60)m"
    }
    private static func tidy(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
