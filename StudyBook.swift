// Everything the Focus tab remembers: the timer, your tasks with their categories and goals, and how long you focused
// each day. Time is added up when something changes (a pause, a break, another task), so nothing counts along.

import Foundation

struct StudyTask: Codable, Identifiable, Equatable {
    struct Step: Codable, Identifiable, Equatable {
        var id = UUID()
        var text: String
        var done = false
        fileprivate(set) var was: Kept?     // what it had as a task of its own, for when it's one again
    }
    struct Kept: Codable, Equatable {
        var category: UUID?
        var due: Date?
        var seconds: Double
        var doneOn: Date?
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
    static let colors = 10       // how many the views have; the first ones are the easiest to tell apart
    var id = UUID()
    var name: String
    var color: Int
    var emoji: String?

    /// The emoji a name starts with, a whole one (a flag, or one with a skin tone), and the rest of the name.
    static func split(_ s: String) -> (emoji: String, rest: String)? {
        guard let c = s.first, let u = c.unicodeScalars.first, u.properties.isEmoji, u.properties.isEmojiPresentation || u.value > 0x238c || c.unicodeScalars.count > 1 else { return nil }
        let drawn = c.unicodeScalars.count == 1 && !u.properties.isEmojiPresentation ? "\(c)\u{fe0f}" : String(c)
        return (drawn, String(s.dropFirst().drop(while: \.isWhitespace)))
    }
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

    /// Where a task or a subtask is or goes: before another task (nil: last), or in one that isn't done, that far down.
    enum Place: Equatable { case task(before: UUID?), step(of: UUID, at: Int) }

    /// Adds a task or a subtask right there; a subtask has no category of its own.
    @discardableResult
    mutating func add(_ text: String, category: UUID? = nil, at place: Place) -> UUID? {
        switch place {
        case .task(let other):
            guard let id = add(text, category: category) else { return nil }
            reorder(id, before: other)
            return id
        case .step(let parent, let at):
            guard let t = Self.tidy(text), tasks.contains(where: { $0.id == parent && !$0.done }) else { return nil }
            let s = StudyTask.Step(text: t)
            edit(parent) { $0.steps.insert(s, at: min(max(at, 0), $0.steps.count)) }
            return s.id
        }
    }
    /// A list from somewhere else, a line each: its bullets, numbers and checkboxes go, and what's indented goes in the task
    /// above it. One long paste is cut at 100 lines, and a line at 200 letters.
    struct Pasted: Equatable {
        struct Item: Equatable { var text: String, done = false, steps: [Item] = [] }
        static let most = 100, longest = 200
        var items: [Item] = [], left = 0, shortened = 0         // lines that didn't fit, and ones cut short
    }
    static func parseList(_ s: String) -> Pasted {
        var p = Pasted(), base = Int.max, n = 0
        for raw in s.split(whereSeparator: \.isNewline) {
            var t = raw.drop { $0.isWhitespace || $0 == "\u{FEFF}" }, done = false
            let indent = raw[..<t.startIndex].reduce(0) { $0 + ($1 == "\t" ? 4 : $1 == "\u{FEFF}" ? 0 : 1) }
            func drop(_ mark: String) -> Substring? {
                guard let r = t.range(of: "^(?:\(mark))(?=\\s|$)", options: .regularExpression) else { return nil }
                let m = t[r]
                t = t[r.upperBound...].drop { $0.isWhitespace }
                return m
            }
            _ = drop("[-*+•◦▪–]|\\d{1,3}[.)]|[A-Za-z]\\)")
            if let box = drop("\\[[ xX]?\\]|☐|☑|☑\u{FE0F}|✓|✔|✔\u{FE0F}") { done = !["[ ]", "[]"].contains(box) && !box.hasPrefix("☐") }
            guard var text = tidy(String(t)) else { continue }
            n += 1
            if n > Pasted.most { p.left += 1; continue }
            if text.count > Pasted.longest { text = tidy(String(text.prefix(Pasted.longest))) ?? text; p.shortened += 1 }
            base = min(base, indent)
            if indent > base, !p.items.isEmpty { p.items[p.items.count - 1].steps.append(.init(text: text, done: done)) }
            else { p.items.append(.init(text: text, done: done)) }
        }
        return p
    }
    /// Adds them in order, right there; in a task all of them are its subtasks.
    mutating func add(_ list: [Pasted.Item], category: UUID?, at place: Place, _ now: Date) -> [UUID] {
        var ids: [UUID] = []
        switch place {
        case .task:
            for t in list {
                guard let id = add(t.text, category: category, at: place) else { continue }
                ids.append(id)
                edit(id) { $0.steps = t.steps.map { .init(text: $0.text, done: $0.done) } }
                if t.done { toggle(id, now) }
            }
        case .step(let parent, let at):
            guard let have = tasks.first(where: { $0.id == parent && !$0.done })?.steps.count else { return [] }
            for s in list.flatMap({ [$0] + $0.steps }) {
                guard let id = add(s.text, at: .step(of: parent, at: min(at, have) + ids.count)) else { continue }
                ids.append(id)
                if s.done { toggleStep(parent, id) }
            }
        }
        return ids
    }
    /// Takes those back out, as if they had never been there.
    mutating func takeBack(_ ids: [UUID], _ now: Date) {
        for id in ids {
            if let t = tasks.first(where: { $0.id == id }) { if t.done { toggle(id, now) }; remove(id, now) }
            else if let t = tasks.first(where: { $0.steps.contains { $0.id == id } }) { removeStep(t.id, id) }
        }
    }
    /// Moves a task or a subtask, and makes it the other one if that's what goes there. Nothing gets lost: a subtask keeps
    /// what it had as a task, and a task's own subtasks go in right after it. Places are counted without what moves.
    mutating func put(_ id: UUID, _ place: Place, _ now: Date) {
        settle(now)             // what's done so far stays with the old category
        switch place {
        case .task(let other):
            guard other != id else { return }
            if let i = tasks.firstIndex(where: { $0.steps.contains { $0.id == id } }), let n = tasks[i].steps.firstIndex(where: { $0.id == id }) {
                let s = tasks[i].steps.remove(at: n), had = s.was, c = had == nil ? tasks[i].category : had?.category
                tasks.append(StudyTask(id: s.id, text: s.text, category: categories.contains { $0.id == c } ? c : nil, due: had?.due,
                                       seconds: had?.seconds ?? 0, doneOn: had?.doneOn))
                if s.done != (had?.doneOn != nil) { toggle(id, now) }       // ticked on or off in the meantime
            }
            reorder(id, before: other)
        case .step(let parent, let at):
            guard parent != id, tasks.contains(where: { $0.id == parent && !$0.done }) else { return }
            var moved: [StudyTask.Step] = []
            if let i = tasks.firstIndex(where: { $0.id == id }) {
                let t = tasks.remove(at: i)
                moved = [.init(id: t.id, text: t.text, done: t.done, was: .init(category: t.category, due: t.due, seconds: t.seconds, doneOn: t.doneOn))] + t.steps
                if current == id { current = parent }
            } else if let i = tasks.firstIndex(where: { $0.steps.contains { $0.id == id } }), let n = tasks[i].steps.firstIndex(where: { $0.id == id }) {
                moved = [tasks[i].steps.remove(at: n)]
            }
            edit(parent) { $0.steps.insert(contentsOf: moved, at: min(max(at, 0), $0.steps.count)) }
        }
    }
    mutating func addStep(_ id: UUID, _ text: String) { add(text, at: .step(of: id, at: .max)) }
    mutating func toggleStep(_ id: UUID, _ step: UUID) {
        edit(id) { t in if let i = t.steps.firstIndex(where: { $0.id == step }) { t.steps[i].done.toggle() } }
    }
    /// An empty text takes the step away, unless it was a task: there's more to that than its name.
    mutating func renameStep(_ id: UUID, _ step: UUID, _ text: String) {
        let new = Self.tidy(text)
        edit(id) { t in
            guard let i = t.steps.firstIndex(where: { $0.id == step }) else { return }
            if let new { t.steps[i].text = new } else if t.steps[i].was == nil { t.steps.remove(at: i) }
        }
    }

    mutating func removeStep(_ id: UUID, _ step: UUID) { edit(id) { $0.steps.removeAll { $0.id == step } } }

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
        let c = StudyCategory(name: n, color: nextColor)
        categories.append(c)
        return c.id
    }
    /// The first color no category has yet.
    var nextColor: Int {
        let used = Set(categories.map(\.color))
        return (0..<StudyCategory.colors).first { !used.contains($0) } ?? categories.count % StudyCategory.colors
    }
    mutating func editCategory(_ id: UUID, name: String? = nil, color: Int? = nil, emoji: String?? = nil) {
        guard let i = categories.firstIndex(where: { $0.id == id }) else { return }
        if let n = name.flatMap(Self.tidy) { categories[i].name = n }
        if let color, (0..<StudyCategory.colors).contains(color) { categories[i].color = color }
        if let emoji { categories[i].emoji = emoji }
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
    /// The goal you set with a category: its hours a week or, if it has none of those, a number of tasks from before.
    func goal(of category: UUID) -> StudyGoal? {
        let all = goals.filter { $0.category == category }
        return all.first { $0.kind == .hours } ?? all.first
    }
    /// Changes that one, keeping what's done for it, or adds one of hours. Nil: it goes.
    mutating func setGoal(of category: UUID, _ target: Int?, _ now: Date) {
        guard let g = goal(of: category) else { if let target { addGoal(.hours, target, category: category, now) }; return }
        if let target { if let i = goals.firstIndex(where: { $0.id == g.id }) { goals[i].target = max(1, target) } } else { removeGoal(g.id) }
    }
    static let goalSteps = [1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20]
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
    static func text(_ seconds: Double) -> String { FocusGlance.text(seconds) }
    private static func tidy(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}

/// A task or a subtask on its way to another place in the list. The others make room where the cursor is; on the middle of a
/// task it goes into that one instead, and to the right or the left it goes in or out where the room is.
struct StudyDrag: Equatable {
    struct Row: Equatable { let id: UUID, parent: UUID?, open: Bool, top: Double, height: Double }
    let ids: Set<UUID>              // what moves: a task's own subtasks go along
    let top: Double, height: Double
    let id: UUID, wasStep: Bool
    private let first: Int, grabbed: Double
    private let others: [Row]       // as they'd be without it
    private(set) var hole: Int      // it has room before this one of them
    private(set) var on: UUID?      // or goes into this task
    private(set) var inside: Bool   // it's a subtask if you let go now

    /// Every row from the top down, the one that's picked up and the cursor on it.
    init?(_ id: UUID, _ rows: [Row], from y: Double) {
        guard let i = rows.firstIndex(where: { $0.id == id }) else { return nil }
        let mine = rows.filter { $0.id == id || $0.parent == id }
        self.id = id; ids = Set(mine.map(\.id)); first = i; hole = i; grabbed = y
        top = rows[i].top; height = mine.map(\.height).reduce(0, +)
        wasStep = rows[i].parent != nil; inside = wasStep
        let high = height
        others = rows.enumerated().filter { n, r in r.id != id && r.parent != id }
            .map { n, r in Row(id: r.id, parent: r.parent, open: r.open, top: n > i ? r.top - high : r.top, height: r.height) }
    }

    /// It's over something else than the list: everything stays where it was.
    mutating func rest() { hole = first; on = nil; inside = wasStep }
    mutating func move(_ dx: Double, _ dy: Double) {
        let y = grabbed + dy, end = others.last.map { $0.top + $0.height } ?? top
        var over: UUID?
        for (n, r) in others.enumerated() {
            let at = y - r.top - (n >= hole ? height : 0)
            guard at >= 0 && at < r.height else { continue }
            // once it's on a task it takes a little more to get off it, and the other way round
            let edge = r.height / 4 + (on == r.id ? -2.5 : 2.5)
            if r.parent == nil && r.open && at >= edge && at <= r.height - edge { over = r.id }
            else { hole = at < r.height / 2 ? n : n + 1 }
            break
        }
        if y < (others.first?.top ?? top) { hole = 0 }
        if y >= end + height { hole = others.count }
        on = over
        let above = hole > 0 ? others[hole - 1] : nil, below = hole < others.count ? others[hole] : nil
        let house = above.flatMap { a in a.parent == nil ? (a.open ? a.id : nil) : a.parent }
        if on != nil || below?.parent != nil { inside = true }          // between two subtasks there's nothing else to be
        else if house == nil || (wasStep && y > end + height + 12) { inside = false }
        else {
            let slack = inside ? -3.0 : 3
            inside = wasStep ? dx > -20 + slack : dx >= 20 + slack
        }
    }

    /// How far a row that stays moves over.
    func aside(_ id: UUID) -> Double {
        guard let i = others.firstIndex(where: { $0.id == id }) else { return 0 }
        return i < first && i >= hole ? height : i >= first && i < hole ? -height : 0
    }
    var holeTop: Double { hole < others.count ? others[hole].top : others.last.map { $0.top + $0.height } ?? top }
    var changed: Bool { on != nil || hole != first || inside != wasStep }
    var place: StudyBook.Place {
        if let on { return .step(of: on, at: others.filter { $0.parent == on }.count) }
        if inside, hole > 0 {
            let p = others[hole - 1].parent ?? others[hole - 1].id
            return .step(of: p, at: others[..<hole].filter { $0.parent == p }.count)
        }
        return .task(before: others[hole...].first { $0.parent == nil }?.id)
    }
}
