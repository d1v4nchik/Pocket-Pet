// Glass cards that pop up by the pet: the agenda (double-click) and the music controls (click while music plays).
// The pixel speech bubble is too small for a whole school day or a song title, so these use plain readable text.

import SwiftUI

struct AgendaRow: Identifiable {
    let id: String
    let time: String
    let title: String
    var until: String?          // set while it's happening
    var place: String?          // where: the room, or "Online"
}

struct Agenda {
    var date = ""
    var rows: [AgendaRow] = []
    var more = 0
    var allDay: [String] = []
    var empty: String?          // "Nothing else today"
    var tomorrow: [AgendaRow] = []
    var due: [AgendaRow] = []           // ManageBac and the calendars picked for it: what's due this week
    var dueMore = 0
    var calendar = true                 // false: only "Due soon" sources are connected

    var lineCount: Int { rows.count + tomorrow.count + (allDay.isEmpty ? 0 : 1) + due.count }

    static func build(_ events: [CalEvent], tasks: [CalEvent] = [], calendar: Bool = true, now: Date = Date()) -> Agenda {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now), tomorrow = today.addingTimeInterval(86400), after = tomorrow.addingTimeInterval(86400)
        func time(_ d: Date) -> String { d.formatted(date: .omitted, time: .shortened) }
        func clean(_ s: String) -> String { let t = s.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? "Event" : t }
        func place(_ e: CalEvent) -> String? { Agenda.place(e.location) }
        var a = Agenda()
        a.date = now.formatted(.dateTime.weekday(.wide).day().month(.wide))
        let left = events.filter { !$0.allDay && $0.end > now && $0.start < tomorrow }
        a.rows = left.prefix(7).map { e in
            AgendaRow(id: e.id, time: e.start <= now ? "Now" : time(e.start), title: clean(e.title),
                      until: e.start <= now ? "till " + time(e.end) : nil, place: place(e))
        }
        a.more = max(0, left.count - 7)
        a.allDay = events.filter { $0.allDay && $0.start < tomorrow && $0.end > today }.map { clean($0.title) }
        if a.rows.isEmpty {
            a.empty = events.contains { !$0.allDay && $0.start >= today && $0.start < tomorrow } ? "Nothing else today" : "Nothing on today"
        }
        // a peek at tomorrow when today is nearly done
        if a.rows.count < 3 {
            a.tomorrow = events.filter { !$0.allDay && $0.start >= tomorrow && $0.start < after }.prefix(3 - a.rows.count)
                .map { AgendaRow(id: $0.id, time: time($0.start), title: clean($0.title), place: place($0)) }
        }
        a.calendar = calendar
        // a task that's already on the card (ManageBac added to Google Calendar too) isn't listed twice
        func key(_ t: String) -> String { t.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let onCard = Set(events.filter { $0.start < after && $0.end > today }.map { key($0.title) })
        let due = Agenda.dueSoon(tasks, now: now).filter { !onCard.contains(key($0.title)) }
        a.due = Array(due.prefix(4))
        a.dueMore = max(0, due.count - 4)
        return a
    }

    /// The day a task is due: an all-day one on its day, a timed one on the day it ends (a deadline at midnight
    /// belongs to the day before; one with no length, like a Google Classroom due time, to its own day).
    static func dueDay(_ e: CalEvent) -> Date {
        Calendar.current.startOfDay(for: e.allDay ? e.start : max(e.start, e.end.addingTimeInterval(-1)))
    }

    /// Tasks due in the next week, soonest first: "Today", "Tomorrow" or the weekday.
    static func dueSoon(_ tasks: [CalEvent], now: Date = Date()) -> [AgendaRow] {
        let cal = Calendar.current, today = cal.startOfDay(for: now)
        return tasks.compactMap { e -> (Date, AgendaRow)? in
            let day = Agenda.dueDay(e)
            let left = cal.dateComponents([.day], from: today, to: day).day ?? 99
            guard left >= 0, left <= 7, e.allDay || e.end > now else { return nil }
            let when = left == 0 ? "Today" : left == 1 ? "Tomorrow" : day.formatted(.dateTime.weekday(.abbreviated).day())
            let t = e.title.trimmingCharacters(in: .whitespacesAndNewlines)
            return (e.end, AgendaRow(id: "due" + e.id, time: when, title: t.isEmpty ? "Task" : t))
        }.sorted { $0.0 < $1.0 }.map { $0.1 }
    }

    /// A tidy location: links become "Online", long addresses keep their first part.
    static func place(_ raw: String?) -> String? {
        guard var s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        if s.hasPrefix("http") || s.contains("zoom.us") || s.contains("meet.google") || s.contains("teams.microsoft") { return "Online" }
        if s.count > 28, let comma = s.firstIndex(of: ",") { s = String(s[..<comma]) }
        return s
    }
}

struct AgendaView: View {
    let agenda: Agenda
    var close: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(agenda.date).font(Look.today?.title(18) ?? .system(size: 13, weight: .semibold))
                Spacer()
                Image(systemName: "calendar").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            if !agenda.allDay.isEmpty {
                Text(agenda.allDay.joined(separator: "  ·  "))
                    .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2)
            }
            if let empty = agenda.empty, agenda.calendar {
                Text(empty).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            ForEach(agenda.rows) { row($0) }
            if agenda.more > 0 {
                Text("+\(agenda.more) more").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            if !agenda.tomorrow.isEmpty {
                Divider().opacity(0.5)
                Text("Tomorrow").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                ForEach(agenda.tomorrow) { row($0) }
            }
            if !agenda.due.isEmpty {
                if agenda.calendar { Divider().opacity(0.5) }
                Label("Due soon", systemImage: "checklist").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                    .labelStyle(TightLabel())
                ForEach(agenda.due) { row($0) }
                if agenda.dueMore > 0 {
                    Text("+\(agenda.dueMore) more this week").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            } else if !agenda.calendar {
                Text("Nothing due this week").font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(width: 270, alignment: .leading)
        .card()
        .contentShape(Rectangle())
        .onTapGesture { close() }
    }

    func row(_ r: AgendaRow) -> some View {
        let now = r.until != nil
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(r.time)
                .font(.system(size: 11.5, weight: now ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(now ? .primary : .secondary)
                .frame(width: 62, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(.system(size: 12.5, weight: now ? .semibold : .regular)).lineLimit(1).truncationMode(.tail)
                if let p = r.place {
                    Label(p, systemImage: p == "Online" ? "video" : "mappin").font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(1)
                        .labelStyle(TightLabel())
                }
            }
            Spacer(minLength: 0)
            if let until = r.until { Text(until).font(.system(size: 10.5)).foregroundStyle(.secondary).fixedSize() }
        }
    }
}

/// Icon and text close together, for the small location line.
struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) { configuration.icon.font(.system(size: 9)); configuration.title }
    }
}

extension View {
    /// The cards' look: the same material as the menu's popover, kept in its bright "active" look (a card's window is
    /// never the focused one, so glass on it was drawn dimmed and grey), with a faint edge and a soft shadow in the
    /// card's own rounded shape (the window has no shadow of its own, which macOS drew square). Measured on screen,
    /// it comes out as dark as the menu's popover over a dark background.
    func card() -> some View { modifier(CardLook(look: Look.today)) }
}

struct CardLook: ViewModifier {
    let look: Look?
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        if let look {           // its colors, and its art along the top (which reaches a little into the window's margin)
            content
                .padding(.top, look.cardRoom)       // clear of the art
                .foregroundStyle(look.ink, look.softInk)
                .tint(look.accent)
                .environment(\.look, look)
                .background(alignment: .bottom) { LookCardFoot(look: look) }
                .background(look.gradient(scheme == .dark))
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75))
                .overlay(alignment: .top) { GeometryReader { g in LookCap(look: look, width: (g.size.width / 2).rounded() * 2, corner: 16, place: .card) } }
                .shadow(color: .black.opacity(plainGlass ? 0 : 0.28), radius: 12, x: 0, y: 5)
        } else if plainGlass {
            content.background(shape.fill(Color(nsColor: .windowBackgroundColor)))
        } else {
            content.background(PopoverMaterial(cornerRadius: 16))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.28), radius: 12, x: 0, y: 5)
        }
    }
}

/// The menu's popover material behind a card, always drawn active, with rounded corners.
struct PopoverMaterial: NSViewRepresentable {
    var cornerRadius: CGFloat
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .popover
        v.blendingMode = .behindWindow
        v.state = .active
        v.wantsLayer = true
        v.layer?.cornerRadius = cornerRadius
        v.layer?.cornerCurve = .continuous
        v.layer?.masksToBounds = true
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) { v.layer?.cornerRadius = cornerRadius }
}

/// Can take typing (for the search box) without activating the app.
private final class CardPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Clicks land straight away instead of only focusing the card.
private final class ClickHostingView<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Mini player shown when you click the pet while music plays.
final class MusicCardModel: ObservableObject {
    @Published var tick = 0
}

struct MusicCardView: View {
    let player: MusicPlayer
    @ObservedObject var model: MusicCardModel
    @State private var query = ""
    @State private var searching = false      // the search opens from the magnifying glass, and closes again
    @FocusState private var typing: Bool

    var body: some View {
        let sp = player
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                RecordPlayer(url: sp.song?.art, key: sp.song?.id, playing: sp.playing)
                    .padding(.leading, -3).padding(.vertical, -3)       // a little bigger than the row, without making it taller
                VStack(alignment: .leading, spacing: 1) {
                    Text(sp.song?.name ?? "Playing in \(sp.appName)").font(.system(size: 10.5, weight: .semibold)).lineLimit(1)
                    Text(sp.song?.artist ?? "").font(.system(size: 9.5)).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    searching.toggle()
                    if searching { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { typing = true } }
                    else { query = ""; sp.clearResults() }
                    model.tick &+= 1
                } label: {
                    Image(systemName: searching ? "xmark" : "magnifyingglass").font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary).frame(width: 20, height: 20).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(searching ? "Close search" : "Search and play")
            }
            // only when there's no other way in: with your Spotify account connected everything works through it
            if sp.full && !(sp.app == .spotify && sp.connected) && (sp.permission == AE.notAllowed || sp.permission == AE.notAsked) {
                Button { sp.askAgain() } label: {
                    Text("Allow Pocket Pet to control \(sp.appName) for the cover and buttons")
                        .font(.system(size: 10.5)).foregroundStyle(.secondary).underline()
                }
                .buttonStyle(.plain)
            }
            // only ticks while playing, and only while the card is up
            TimelineView(.periodic(from: .now, by: sp.playing ? 1 : 3600)) { _ in
                let dur = sp.song?.duration ?? 0, at = sp.elapsed
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.12))
                        Capsule().fill(Look.today?.accent ?? Color.accentColor).frame(width: dur > 0 ? g.size.width * min(1, at / dur) : 0)
                    }
                }
                .frame(height: 2.5)
                .padding(.vertical, 3).contentShape(Rectangle())        // easier to point at, for the times
                .help(dur > 0 ? "\(clock(at)) of \(clock(dur))" : "")
                .padding(.vertical, -3)
            }
            HStack(spacing: 0) {
                if sp.full { button("shuffle", 9, on: sp.shuffle) { sp.setShuffle(!sp.shuffle) } }
                Spacer()
                button("backward.fill", 10.5) { sp.previous() }
                button(sp.playing ? "pause.fill" : "play.fill", 14) { sp.playPause() }
                button("forward.fill", 10.5) { sp.next() }
                Spacer()
                if sp.full { button("repeat", 9, on: sp.repeating) { sp.setRepeat(!sp.repeating) } }
            }
            // search and play, right here (when you open it)
            if searching || plainGlass {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundStyle(.secondary)
                if plainGlass {         // pictures for the README: a text field can't be drawn offscreen
                    Text("Search and play").font(.system(size: 12)).foregroundStyle(.tertiary).frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    TextField("Search and play", text: $query, onCommit: { sp.quickSearch(query) }).textFieldStyle(.plain).font(.system(size: 12))
                        .focused($typing)
                }
                if !query.isEmpty {
                    Button { query = ""; sp.clearResults() } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.07)))
            if !sp.results.isEmpty {
                ScrollView {
                    VStack(spacing: 5) {
                        ForEach(sp.results) { s in
                            HStack(spacing: 4) {
                                // the song itself plays this song now; + puts it in the queue instead
                                Button { sp.play(s); query = ""; sp.clearResults() } label: {
                                    HStack(spacing: 8) {
                                        Art(url: s.art, size: 26)
                                        VStack(alignment: .leading, spacing: 0) {
                                            Text(s.name).font(.system(size: 11.5)).lineLimit(1)
                                            Text(s.artist).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "play.fill").font(.system(size: 10)).foregroundStyle(.secondary)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(RowButton())
                                .help("Play this song now")
                                if sp.connected && !s.id.hasPrefix("music:") {
                                    Button { sp.addToQueue(s); model.tick &+= 1 } label: {
                                        Image(systemName: "plus").font(.system(size: 12)).frame(width: 24, height: 24).contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .help("Add to queue")
                                }
                            }
                        }
                    }
                }
                .scrollIndicators(.never)              // no scroll bar over the rows' buttons
                .padding(.horizontal, -6)
                .frame(maxHeight: 160)
            } else if !sp.status.isEmpty {
                Text(sp.status).font(.system(size: 10.5)).foregroundStyle(.secondary)
            }
            }
        }
        .padding(.horizontal, 9).padding(.top, 9).padding(.bottom, 5)
        .frame(width: 182)
        .card()
    }

    func clock(_ s: Double) -> String { let n = Int(max(0, s)); return "\(n / 60):" + String(format: "%02d", n % 60) }

    func button(_ symbol: String, _ size: CGFloat, on: Bool? = nil, _ action: @escaping () -> Void) -> some View {
        Button { action(); model.tick &+= 1 } label: {
            Image(systemName: symbol).font(.system(size: size))
                .foregroundStyle(on == false ? .secondary : .primary)
                .frame(width: 28, height: 21).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The bell: who wants you, ringing for a moment. Tap it to go there.
struct BellView: View {
    let bell: NSImage
    let title: String
    let detail: String
    var open: () -> Void = {}
    @State private var swing = false
    @State private var still = false

    var body: some View {
        HStack(spacing: 10) {
            Pixel(img: bell).frame(width: 22, height: 22)
                .rotationEffect(.degrees(still ? 0 : (swing ? 16 : -16)), anchor: .top)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12.5, weight: .semibold)).lineLimit(1)
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
            }
            Image(systemName: "arrow.up.forward").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .frame(maxWidth: 240)
        .card()
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.12).repeatCount(15, autoreverses: true)) { swing = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) { withAnimation(.easeOut(duration: 0.2)) { still = true } }
        }
    }
}

/// A short note by the pet, e.g. how to bring it back after hiding it. Tap to dismiss.
struct ToastView: View {
    let title: String
    let detail: String
    var close: () -> Void = {}
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 12.5, weight: .semibold))
            Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 13).padding(.vertical, 10)
        .frame(width: 240, alignment: .leading)
        .card()
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
    }
}

/// A yes/no question by the pet (e.g. "Sharing your screen? Hide?").
struct AskView: View {
    let title: String
    let detail: String
    let yes: String, no: String
    var answer: (Bool) -> Void = { _ in }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12.5, weight: .semibold))
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 6) {
                Spacer()
                Button(no) { answer(false) }.buttonStyle(Pill())
                Button(yes) { answer(true) }.buttonStyle(Pill(strong: true))
            }
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
        .frame(width: 240, alignment: .leading)
        .card()
    }
}

/// What the pets in the meeting box should do, on a wheel: a slice for each mode, the one that's on filled in.
struct BoxPicker: View {
    let world: World
    let now: BoxMode?
    /// Whose turn it is (nil: it's for all of them).
    let pet: Pet?
    var pick: (BoxMode?) -> Void = { _ in }
    @State private var hovered: BoxMode?
    @State private var open = false
    private let look = Look.today
    @Environment(\.colorScheme) private var scheme

    static let size: CGFloat = 128, hole: CGFloat = 17

    var body: some View {
        ZStack {
            ForEach(Array(BoxMode.allCases.enumerated()), id: \.element) { i, m in slice(i, m) }
            middle
        }
        .frame(width: Self.size, height: Self.size)
        .background { plate }
        .scaleEffect(open ? 1 : 0.7)
        .onAppear { smoothly { open = true } }
    }

    private func slice(_ i: Int, _ m: BoxMode) -> some View {
        let shape = WheelSlice(index: i, count: BoxMode.allCases.count, hole: Self.hole + 2)
        let accent = look?.accent ?? Color.accentColor
        let fill = m == now ? accent.opacity(0.28) : (look?.ink ?? Color.primary).opacity(hovered == m ? 0.14 : 0.06)
        let turn = shape.middle, reach = Self.size * 0.335
        return Button { pick(m) } label: {
            ZStack {
                shape.fill(fill)
                shape.stroke(accent.opacity(m == now ? 1 : 0), lineWidth: 1.5)
                VStack(spacing: 1) {
                    Pixel(img: world.iconImage(m.icon)).frame(width: 20, height: 20)
                    Text(m.title).font(.system(size: 8.5, weight: .medium)).foregroundStyle(look?.ink ?? Color.primary)
                }
                .offset(x: cos(turn) * reach, y: sin(turn) * reach)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 ? m : hovered == m ? nil : hovered }
        .help(m.title)
        .accessibilityLabel(m.title)
    }

    /// Who it's for. A click there just closes it.
    private var middle: some View {
        let who = pet.map { "This is for \($0.name)" } ?? "This is for all of them"
        return Button { pick(nil) } label: {
            Group {
                if let pet { Pixel(img: world.faceImage(pet.species, pet.outfit)).frame(width: 24, height: 24) }
                else { Text("All").font(.system(size: 11, weight: .semibold)).foregroundStyle(look?.ink ?? Color.primary) }
            }
            .frame(width: Self.hole * 2, height: Self.hole * 2)
            .background(Circle().fill((look?.ink ?? Color.primary).opacity(0.08)))
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(who + ". Click to close")
        .accessibilityLabel(who + ". Close")
    }

    /// The same material (or holiday sky) as the other cards, but round.
    @ViewBuilder private var plate: some View {
        Group {
            if let look { Color.clear.background(look.gradient(scheme == .dark)).clipShape(Circle()) }
            else if plainGlass { Circle().fill(Color(nsColor: .windowBackgroundColor)) }
            else { PopoverMaterial(cornerRadius: Self.size / 2).clipShape(Circle()) }
        }
        .overlay(Circle().strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75))
        .shadow(color: .black.opacity(plainGlass ? 0 : 0.28), radius: 12, x: 0, y: 5)
    }
}

/// One slice of a ring, the first one at the top and the rest clockwise, with an even gap between neighbors.
struct WheelSlice: Shape {
    let index: Int, count: Int
    var hole: CGFloat
    var gap: CGFloat = 4
    var middle: CGFloat { (CGFloat(index) / CGFloat(count)) * 2 * .pi - .pi / 2 }

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY), outer = min(rect.width, rect.height) / 2 - 5, half = .pi / CGFloat(count)
        // the gap is as wide at the hole as at the rim, so the two arcs stop at different angles
        let a = half - asin(gap / 2 / outer), b = half - asin(gap / 2 / hole)
        var p = Path()
        p.addArc(center: c, radius: outer, startAngle: .radians(Double(middle - a)), endAngle: .radians(Double(middle + a)), clockwise: false)
        p.addArc(center: c, radius: hole, startAngle: .radians(Double(middle + b)), endAngle: .radians(Double(middle - b)), clockwise: true)
        p.closeSubpath()
        return p
    }
}

/// One of your own reminders, by the pet.
struct HabitView: View {
    let text: String
    let schedule: String
    var answer: (Bool) -> Void = { _ in }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "checklist").font(.system(size: 18)).foregroundStyle(Look.today?.accent ?? Color.accentColor).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(text).font(.system(size: 12.5, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                    Text(schedule).font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 6) {
                Spacer()
                Button("Later") { answer(false) }.buttonStyle(Pill())
                Button("Done") { answer(true) }.buttonStyle(Pill(strong: true))
            }
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
        .frame(width: 240, alignment: .leading)
        .card()
    }
}

/// The pet's name above it, when switched on in Settings.
struct NameTagView: View {
    let name: String
    var body: some View {
        Text(name).font(.system(size: 10.5, weight: .semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .foregroundStyle(Look.today?.ink ?? Color.primary)
            .background(Capsule().fill(Look.today.map { AnyShapeStyle($0.tag) } ?? AnyShapeStyle(.regularMaterial)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
    }
}

/// The water reminder, on one line: a glass that fills up over the day, how much you've had, and two answers (an x
/// for later, a tick for "I drank some"). After the tick it shows the new count for a moment, then closes.
struct WaterView: View {
    let had, goal: String               // "3" and "8", "750" and "2,000 ml"
    let progress: Double
    var drink = "I drank some"
    var done = false
    var answer: (Bool) -> Void = { _ in }

    var body: some View {
        HStack(spacing: 6) {
            WaterGlass(progress: progress)
            HStack(spacing: 3) {
                Text(had).fontWeight(.semibold)
                Text("of \(goal)").foregroundStyle(.secondary)
            }
            .font(.system(size: 11.5)).monospacedDigit().lineLimit(1).fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Water: \(had) of \(goal) today")
            if !done {
                HStack(spacing: 0) {
                    button("xmark", "Later", strong: false) { answer(false) }
                    button("checkmark", drink, strong: true) { answer(true) }
                }
            }
        }
        .frame(height: 20)
        .padding(.leading, 10).padding(.trailing, done ? 11 : 5)
        .padding(.top, Look.today == nil ? 6 : 8).padding(.bottom, 6)        // the season's art hangs a little lower than its room
        .card()
    }

    private func button(_ symbol: String, _ label: String, strong: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { Image(systemName: symbol).font(.system(size: strong ? 9.5 : 8.5, weight: .bold)) }
            .buttonStyle(RoundAnswer(strong: strong)).help(label).accessibilityLabel(label)
    }
}

/// A round button on a card. The strong one is filled with the accent color.
private struct RoundAnswer: ButtonStyle {
    let strong: Bool
    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, strong: strong) }
    struct Face: View {
        let configuration: ButtonStyleConfiguration
        let strong: Bool
        @Environment(\.look) private var look
        var body: some View {
            let mark = strong ? look?.onAccent ?? Color.white : look?.ink ?? Color.primary
            let fill = strong ? look?.accent ?? Color.accentColor : look?.tile ?? Color.primary.opacity(0.08)
            configuration.label
                .foregroundStyle(mark)
                .frame(width: 20, height: 20)
                .background(Circle().fill(fill))
                .frame(width: 25, height: 30).contentShape(Rectangle())      // easier to hit than it looks
                .opacity(configuration.isPressed ? 0.6 : 1)
        }
    }
}

/// A plain glass in the text's color, in pixels of two points: seven wide, nine high, with up to seven rows of water.
private struct WaterGlass: View {
    let progress: Double
    var body: some View {
        let rows = CGFloat(max(1, min(7, Int((progress * 7).rounded()))))
        ZStack(alignment: .bottom) {
            HStack(spacing: 10) { Rectangle().frame(width: 2); Rectangle().frame(width: 2) }.padding(.bottom, 2)
            Rectangle().frame(width: 10, height: 2)
            VStack(spacing: 0) {
                Color(red: 0.56, green: 0.82, blue: 1).frame(height: 2)
                Color(red: 0.24, green: 0.61, blue: 0.94).frame(height: (rows - 1) * 2)
            }
            .frame(width: 10).padding(.bottom, 2)
        }
        .frame(width: 14, height: 18)
        .accessibilityHidden(true)
    }
}

/// A borderless glass window by the pet that takes clicks without stealing focus from your app.
final class FloatingCard {
    private var panel: NSPanel?
    private var generation = 0          // a fade-out finishing late must not hide a card that was shown again
    var until = 0.0
    var onClose: (() -> Void)?
    var clickThrough = false            // the name tag: the mouse goes right through it

    var visible: Bool { panel?.isVisible ?? false }
    /// The card itself, inside the window's margin (the margin leaves room for its shadow).
    var frame: NSRect { (panel?.frame ?? .zero).insetBy(dx: Self.margin, dy: Self.margin) }
    static let margin: CGFloat = 18

    /// Shows `view` next to `tip` (the top of the pet's head); `below` when the pet hangs from the top of the screen.
    func show<V: View>(_ view: V, tip: CGPoint, below: Bool, until: Double) {
        self.until = until
        generation += 1
        let host = ClickHostingView(rootView: view.padding(Self.margin))
        let size = host.fittingSize
        let p = panel ?? makePanel()
        panel = p
        p.contentView = host
        p.setFrame(frame(for: size, tip: tip, below: below), display: true)
        lastTip = (tip, below)
        if !p.isVisible { p.alphaValue = 0; p.orderFrontRegardless() }
        NSAnimationContext.runAnimationGroup { $0.duration = 0.18; p.animator().alphaValue = 1 }
    }

    /// Keeps the card next to the pet while it moves (or you drag it): only moves the window, nothing is redrawn.
    func follow(tip: CGPoint, below: Bool) {
        guard let p = panel, p.isVisible, let last = lastTip,
              abs(last.tip.x - tip.x) >= 1 || abs(last.tip.y - tip.y) >= 1 || last.below != below else { return }
        lastTip = (tip, below)
        p.setFrameOrigin(frame(for: p.frame.size, tip: tip, below: below).origin)
    }

    private var lastTip: (tip: CGPoint, below: Bool)?

    /// The window for a card of `size` (margin included): the card itself sits just above (or below) the tip.
    private func frame(for size: CGSize, tip: CGPoint, below: Bool) -> NSRect {
        let vf = (NSScreen.screens.first { $0.frame.contains(tip) } ?? NSScreen.main)?.visibleFrame ?? .zero
        let m = Self.margin, edge = 8 - m
        let x = clamp(tip.x - size.width / 2, vf.minX + edge, max(vf.minX + edge, vf.maxX - size.width - edge))
        let y = clamp(below ? tip.y - size.height - 10 + m : tip.y + 10 - m, vf.minY + edge, max(vf.minY + edge, vf.maxY - size.height - edge))
        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }

    func hide() {
        guard let p = panel, p.isVisible else { return }
        onClose?()
        generation += 1
        let g = generation
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.08; p.animator().alphaValue = 0 }, completionHandler: { [weak self] in
            guard self?.generation == g else { return }
            p.orderOut(nil)
            p.contentView = nil
        })
    }

    var isKey: Bool { panel?.isKeyWindow ?? false }

    private func makePanel() -> NSPanel {
        let p = CardPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.becomesKeyOnlyIfNeeded = true        // takes the keyboard only for a text field (the music search), never your app's focus otherwise
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false                    // the glass card draws its own edge; a window shadow turned square when tapped
        p.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        p.isReleasedWhenClosed = false
        p.ignoresMouseEvents = clickThrough
        return p
    }
}
