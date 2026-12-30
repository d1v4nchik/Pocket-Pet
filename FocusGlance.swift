// What the Mac widget shows. The app writes a FocusGlance to a small file at every change (Focus.swift), the widget
// reads it (FocusWidget.swift), and both can draw it, so the app can make a picture of it too: `PocketPet --widget-shot`.
// Built into the app and into the widget, so it uses nothing else from the app.

import SwiftUI

struct FocusGlance: Codable, Equatable {
    struct Item: Codable, Equatable { var text: String; var done: Bool; var color: Int? }
    /// As 0xRRGGBBAA. The app works them out: today's look, for light and dark.
    struct Colors: Codable, Equatable { var paper, ink, accent, faint: UInt32 }

    var kind = "pomodoro", phase = "focus"          // as in StudyClock
    var running = false, active = false
    var ends: Date?                                 // when what's running is over; nil: paused, or a flow
    var beat = Date.distantPast                     // when it would have started without the pauses
    var shown = 25 * 60                             // the seconds on the clock while it's not running
    var length: Double? = 25 * 60                   // of this round or break; nil in a flow
    var task: String?                               // the one you're on
    var tasks: [Item] = []                          // the first four of today's list
    var day = Date.distantPast                      // the day that list and `today` are about
    var today = 0, todayAtEnd = 0                   // seconds of focus so far, and once this round is over
    var goal = 120                                  // minutes
    var light = Colors(paper: 0xf6f6f8ff, ink: 0x000000d9, accent: 0x007affff, faint: 0x0000001f)
    var dark = Colors(paper: 0x2a2a2eff, ink: 0xffffffd9, accent: 0x0a84ffff, faint: 0xffffff1f)

    static let scheme = "pocketpet"
    static let folder = "Library/Application Support/PocketPet"         // in your home folder; build.sh lets the widget read it
    static let file = folder + "/focus-widget.json"

    /// "6h 20m", "25m", "0m"
    static func text(_ seconds: Double) -> String {
        let m = Int(seconds / 60), h = m / 60
        return h == 0 ? "\(m)m" : m % 60 == 0 ? "\(h)h" : "\(h)h \(m % 60)m"
    }

    /// The colors categories come in, for light and dark.
    static let categories: [(UInt32, UInt32)] = [(0x148f5b, 0x2ba56c), (0xf0609a, 0xe8709f), (0x2f80d8, 0x4a8fe0),
                                                 (0xb98300, 0xc79224), (0x8a5cd6, 0xa07be5), (0xc2552d, 0xd9713f)]
}

/// The timer's little picture: a tomato, a mug for breaks or a leaf for a flow.
enum FocusBadge {
    case tomato, mug, leaf
    var art: (rows: [String], colors: [Character: UInt32]) {
        switch self {
        case .tomato:
            return (["....g....", "..ggmgg..", ".rrgmgrr.", "rrwrrrrrr", "rwrrrrrrd", "rrrrrrrrd", "rrrrrrrdd", ".rrrrrdd.", "..ddddd.."],
                    ["g": 0x6fbf6a, "m": 0x3f8f52, "r": 0xff6f61, "w": 0xffc2b4, "d": 0xd8493f])
        case .mug:
            return (["..w..w...", "...w..w..", ".........", "ppppppp..", "pcccccpp.", "ppppppp.p", "ppppppp.p", "pppppppp.", ".ddddd..."],
                    ["w": 0xb9c6e2, "p": 0xff9cc6, "c": 0x8a5a3c, "d": 0xd9709f])
        case .leaf:
            return (["......ll.", "....llgl.", "...lggld.", "..lglggd.", ".lglgggd.", ".lggggd..", ".dgggd...", ".sddd....", "s........"],
                    ["l": 0xa8e08f, "g": 0x6fbf6a, "d": 0x3f8f52, "s": 0x8a6a4f])
        }
    }
}

/// The widget. The system counts the seconds by itself, so nothing runs for it.
struct FocusGlanceView: View {
    let glance: FocusGlance
    let now: Date
    let wide: Bool
    var plain = false                               // macOS shows widgets without their colors behind your windows
    @Environment(\.colorScheme) private var scheme

    private var resting: Bool { glance.phase != "focus" }
    private var over: Bool { glance.running && glance.ends.map { now >= $0 } ?? false }
    private var today: Bool { Calendar.current.isDate(now, inSameDayAs: glance.day) }
    private var colors: FocusGlance.Colors { scheme == .dark ? glance.dark : glance.light }
    private var ink: Color { plain ? .primary : Self.color(colors.ink) }
    private var accent: Color { plain ? .primary : Self.color(colors.accent) }
    private var faint: Color { plain ? .primary.opacity(0.2) : Self.color(colors.faint) }

    static func color(_ c: UInt32) -> Color {
        Color(.sRGB, red: Double(c >> 24) / 255, green: Double(c >> 16 & 255) / 255, blue: Double(c >> 8 & 255) / 255, opacity: Double(c & 255) / 255)
    }

    var body: some View {
        HStack(spacing: 14) {
            timer.frame(maxWidth: .infinity)
            if wide {
                Rectangle().fill(faint).frame(width: 1)
                list.frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(ink)
        .font(.system(size: 12, weight: .medium, design: .rounded))
        .lineLimit(1)
    }

    // MARK: The timer

    private var timer: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(resting ? "Break" : "Focus").font(.system(size: 13, weight: .bold, design: .rounded))
                Spacer(minLength: 0)
                badge
            }
            Spacer(minLength: 0)
            time.font(.system(size: 36, weight: .semibold, design: .rounded).monospacedDigit()).minimumScaleFactor(0.6)
            Text(caption).minimumScaleFactor(0.85).opacity(0.65).frame(height: 16)
            Spacer(minLength: 0)
            bar.frame(height: 4)
        }
    }

    @ViewBuilder
    private var time: some View {
        if over {
            Text("0:00")
        } else if glance.running, let end = glance.ends {
            Text(timerInterval: min(glance.beat, end)...end, countsDown: true)
        } else if glance.running {
            Text(glance.beat, style: .timer)
        } else {
            let s = glance.shown
            Text(s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60))
        }
    }

    private var caption: String {
        if over { return resting ? "Your break is over" : "Time for a break" }
        if !glance.active { return "Press Start in Pocket Pet" }
        if !glance.running { return glance.length.map { Double(glance.shown) >= $0 } ?? false ? "Ready when you are" : "Paused" }
        return glance.task ?? (resting ? "Take it easy" : "Keep going")
    }

    @ViewBuilder
    private var bar: some View {
        if over {
            Capsule().fill(accent)
        } else if glance.running, let end = glance.ends {
            ProgressView(timerInterval: min(glance.beat, end)...end, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
                .progressViewStyle(.linear).tint(accent)
                .frame(height: 4).clipShape(Capsule())                  // the system's own is twice as thick
        } else if let l = glance.length, l > 0 {
            GeometryReader { g in
                let part = glance.active ? 1 - Double(glance.shown) / l : 0
                Capsule().fill(faint)
                Capsule().fill(accent).frame(width: part > 0 ? max(4, g.size.width * part) : 0)
            }
        } else { Color.clear }                      // a flow has no end to fill up to
    }

    private var badge: some View {
        let b: FocusBadge = resting ? .mug : glance.kind == "flow" ? .leaf : .tomato
        return SwiftUI.Canvas { c, size in
            let (rows, colors) = b.art, p = size.width / 9
            for (y, r) in rows.enumerated() {
                for (x, k) in r.enumerated() {
                    if let v = colors[k] { c.fill(Path(CGRect(x: Double(x) * p, y: Double(y) * p, width: p, height: p)), with: .color(Self.color(v << 8 | 255))) }
                }
            }
        }
        .frame(width: 18, height: 18).accessibilityHidden(true)
    }

    // MARK: The tasks

    private var list: some View {
        let items = today ? glance.tasks : glance.tasks.filter { !$0.done }
        return VStack(alignment: .leading, spacing: 7) {
            if items.isEmpty { Text("No tasks yet").opacity(0.65) }
            ForEach(Array(items.prefix(4).enumerated()), id: \.offset) { _, t in
                HStack(spacing: 7) {
                    tick(t)
                    Text(t.text).strikethrough(t.done).opacity(t.done ? 0.5 : 1)
                }
            }
            Spacer(minLength: 0)
            Text("\(FocusGlance.text(Double(!today ? 0 : over ? glance.todayAtEnd : glance.today))) of \(FocusGlance.text(Double(glance.goal * 60))) today")
                .monospacedDigit().opacity(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tick(_ t: FocusGlance.Item) -> some View {
        let pair = t.color.map { FocusGlance.categories[$0 % FocusGlance.categories.count] }
        let color = plain ? Color.primary : pair.map { Self.color((scheme == .dark ? $0.1 : $0.0) << 8 | 255) } ?? ink.opacity(0.45)
        return ZStack {
            if t.done && !plain {
                Circle().fill(color)
                Image(systemName: "checkmark").font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
            } else {
                Circle().strokeBorder(color, lineWidth: 1.5)
                if t.done { Image(systemName: "checkmark").font(.system(size: 7, weight: .bold)) }
            }
        }
        .frame(width: 14, height: 14)
        .accessibilityLabel(t.done ? "Done" : "Not done")
    }
}
