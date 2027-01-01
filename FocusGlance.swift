// What the Mac widget shows. The app writes a FocusGlance to a small file at every change (Focus.swift), the widget
// reads it (FocusWidget.swift), and both can draw it, so the app can make a picture of it too: `PocketPet --widget-shot`.
// Built into the app and into the widget, so it uses nothing else from the app.

import ImageIO
import SwiftUI

/// The widgets you can add, each a small and a medium one.
enum FocusDesign: String, CaseIterable {
    case focus, ring, pet, tasks, season
    var title: String { ["Focus", "Ring", "With your pet", "Tasks", "Season"][Self.allCases.firstIndex(of: self)!] }
    var about: String {
        switch self {
        case .focus: return "Your timer and today's tasks"
        case .ring: return "A ring that empties as the time runs"
        case .pet: return "Your timer, with your pet reading along"
        case .tasks: return "What's left today"
        case .season: return "Your timer in a scene that changes with the time of year"
        }
    }
    /// Its art goes up to the edges, so it keeps its own margins.
    var full: Bool { self == .pet || self == .season }
}

/// What color they are, picked in Settings.
enum FocusPaint: String, CaseIterable {
    case app, white, black, pink, mint, lavender, butter, sky
    var title: String { self == .app ? "Same as the app" : rawValue.capitalized }
    /// The same in light and dark mode. Nil: the app's own.
    var colors: FocusGlance.Colors? {
        let c: (paper: UInt32, ink: UInt32, accent: UInt32)
        switch self {
        case .app: return nil
        case .white: c = (0xf7f7f9, 0x1f1f22, 0x2f7bf6)
        case .black: c = (0x1c1c1f, 0xf5f5f7, 0x8ab6ff)
        case .pink: c = (0xfbd5e1, 0x54203a, 0xc22a62)
        case .mint: c = (0xd5eee0, 0x173f33, 0x1f8a63)
        case .lavender: c = (0xe2dbf8, 0x33265c, 0x6d4fc4)
        case .butter: c = (0xfbecc0, 0x4a3510, 0xa86a00)
        case .sky: c = (0xd3e7fa, 0x16334f, 0x2367b0)
        }
        return .init(paper: c.paper << 8 | 255, ink: c.ink << 8 | 255, accent: c.accent << 8 | 255, faint: c.ink << 8 | 41)
    }
}

struct FocusGlance: Codable, Equatable {
    struct Item: Codable, Equatable { var text: String; var done: Bool; var color: Int? }
    /// As 0xRRGGBBAA. The app works them out: today's look, for light and dark.
    struct Colors: Codable, Equatable {
        var paper, ink, accent, faint: UInt32
        /// Whether the paper is a dark one: dark mode has light papers too, once you pick a color.
        var night: Bool { 0.3 * Double(paper >> 24) + 0.59 * Double(paper >> 16 & 255) + 0.11 * Double(paper >> 8 & 255) < 128 }
    }

    var kind = "pomodoro", phase = "focus"          // as in StudyClock
    var running = false, active = false
    var ends: Date?                                 // when what's running is over; nil: paused, or a flow
    var beat = Date.distantPast                     // when it would have started without the pauses
    var shown = 25 * 60                             // the seconds on the clock while it's not running
    var length: Double? = 25 * 60                   // of this round or break; nil in a flow
    var task: String?                               // the one you're on
    var tasks: [Item] = []                          // the first four of today's list
    var done = 0, count = 0                         // of all of today's
    var day = Date.distantPast                      // the day that list and `today` are about
    var today = 0, todayAtEnd = 0                   // seconds of focus so far, and once this round is over
    var goal = 120                                  // minutes
    var light = Colors(paper: 0xf6f6f8ff, ink: 0x000000d9, accent: 0x007affff, faint: 0x0000001f)
    var dark = Colors(paper: 0x2a2a2eff, ink: 0xffffffd9, accent: 0x0a84ffff, faint: 0xffffff1f)
    var pet: String?                                // the picture of your pet reading, next to the file
    var season: Scene?                              // nil: none is on, so it's plain paper

    /// A season's sky and art, for light and dark mode.
    struct Scene: Codable, Equatable {
        struct Stop: Codable, Equatable { var color: UInt32, at: Double }
        /// The art of one size: the names of its pictures, two points for a pixel, held to the right side. `room` is how
        /// many points a line under the time has before it runs into the art.
        struct Art: Codable, Equatable { var top: String?; var foot: String?; var room: Int }
        struct Side: Codable, Equatable { var sky: [Stop], ink: UInt32, small, wide: Art }
        var light, dark: Side
    }

    /// The files of all the pictures in it.
    var pictures: [String] { ([pet] + [season?.light, season?.dark].flatMap { s in [s?.small, s?.wide].flatMap { [$0?.top, $0?.foot] } }).compactMap { $0 } }

    static let scheme = "pocketpet"
    static let folder = "Library/Application Support/PocketPet"         // in your home folder; build.sh lets the widget read it
    static let file = folder + "/focus-widget.json"
    /// Your home folder, also for the widget: the sandbox gives it one of its own.
    static let home = URL(fileURLWithPath: getpwuid(getuid()).flatMap { $0.pointee.pw_dir }.map { String(cString: $0) } ?? NSHomeDirectory())
    static func picture(_ name: String) -> CGImage? {
        CGImageSourceCreateWithURL(home.appendingPathComponent(folder + "/" + name) as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }

    /// "6h 20m", "25m", "0m"
    static func text(_ seconds: Double) -> String {
        let m = Int(seconds / 60), h = m / 60
        return h == 0 ? "\(m)m" : m % 60 == 0 ? "\(h)h" : "\(h)h \(m % 60)m"
    }

    /// The colors categories come in, for light and dark.
    static let categories: [(UInt32, UInt32)] = [(0x148f5b, 0x2ba56c), (0xf0609a, 0xe8709f), (0x2f80d8, 0x4a8fe0),
                                                 (0xb98300, 0xc79224), (0x8a5cd6, 0xa07be5), (0xc2552d, 0xd9713f),
                                                 (0xc01f45, 0xe0414f), (0x7a9a10, 0xa9c440), (0x1296a3, 0x3bbccb), (0x6b4630, 0x9a7560)]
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

/// Pixel art with hard edges. It's blown up here, to the pixels of a Retina screen: drawn small and stretched, it can
/// come out smeared.
struct FocusPixels: View {
    let image: CGImage, scale: CGFloat              // points for a pixel of the picture, in steps of a half
    var body: some View { if let i = big { Image(decorative: i, scale: 2) } }
    private var big: CGImage? {
        let k = Int(scale * 2), w = image.width * k, h = image.height * k
        guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.interpolationQuality = .none
        c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return c.makeImage()
    }
    /// As big as `want` points for a pixel if there's room, in steps of a half so every pixel comes out as wide as the next.
    static func fit(_ i: CGImage, _ want: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGFloat {
        max(1, (min(want, w / CGFloat(i.width), h / CGFloat(i.height)) * 2).rounded(.down) / 2)
    }
}

/// What's behind the widget: its paper, or the season's sky and art.
struct FocusBackground: View {
    var design = FocusDesign.focus
    let glance: FocusGlance
    let wide: Bool
    var picture: (String) -> CGImage? = FocusGlance.picture
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if design == .season, let s = scheme == .dark ? glance.season?.dark : glance.season?.light {
            let art = wide ? s.wide : s.small
            LinearGradient(stops: s.sky.map { .init(color: FocusGlanceView.color($0.color), location: $0.at) }, startPoint: .top, endPoint: .bottom)
                .overlay(alignment: .topTrailing) { pixels(art.top) }
                .overlay(alignment: .bottomTrailing) { pixels(art.foot) }
                .clipped()
        } else {
            FocusGlanceView.color((scheme == .dark ? glance.dark : glance.light).paper)
        }
    }
    @ViewBuilder private func pixels(_ name: String?) -> some View {
        if let i = name.flatMap(picture) { FocusPixels(image: i, scale: 2) }
    }
}

/// The widget. The system counts the seconds by itself, so nothing runs for it.
struct FocusGlanceView: View {
    static let margin: CGFloat = 16
    var design = FocusDesign.focus
    let glance: FocusGlance
    let now: Date
    let wide: Bool
    var plain = false                               // macOS shows widgets without their colors behind your windows
    var picture: (String) -> CGImage? = FocusGlance.picture
    @Environment(\.colorScheme) private var scheme

    private var resting: Bool { glance.phase != "focus" }
    private var over: Bool { glance.running && glance.ends.map { now >= $0 } ?? false }
    private var today: Bool { Calendar.current.isDate(now, inSameDayAs: glance.day) }
    private var colors: FocusGlance.Colors { scheme == .dark ? glance.dark : glance.light }
    private var scene: FocusGlance.Scene.Side? { design != .season ? nil : scheme == .dark ? glance.season?.dark : glance.season?.light }
    private var ink: Color { plain ? .primary : Self.color(scene?.ink ?? colors.ink) }
    private var accent: Color { plain ? .primary : Self.color(colors.accent) }
    private var faint: Color { plain ? .primary.opacity(0.2) : Self.color(colors.faint) }

    static func color(_ c: UInt32) -> Color {
        Color(.sRGB, red: Double(c >> 24) / 255, green: Double(c >> 16 & 255) / 255, blue: Double(c >> 8 & 255) / 255, opacity: Double(c & 255) / 255)
    }

    var body: some View {
        Group {
            switch design {
            case .focus: halves { timer } _: { VStack(alignment: .leading, spacing: 0) { list(7); Spacer(minLength: 0); total } }
            case .ring: halves { ring } _: { VStack(alignment: .leading, spacing: 0) { list(7); Spacer(minLength: 0); total } }
            case .pet: petAndTime
            case .tasks: halves { tasks } _: { summary }
            case .season: seasonal
            }
        }
        .foregroundStyle(ink)
        .font(.system(size: 12, weight: .medium, design: .rounded))
        .lineLimit(1)
    }

    /// The left half, which is all of a small one, and the right half.
    private func halves(@ViewBuilder _ left: () -> some View, @ViewBuilder _ right: () -> some View) -> some View {
        HStack(spacing: 14) {
            left().frame(maxWidth: .infinity, maxHeight: .infinity)
            if wide {
                Rectangle().fill(faint).frame(width: 1)
                right().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: The timer

    private func clock(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> some View {
        time.font(.system(size: size, weight: weight, design: .rounded).monospacedDigit()).minimumScaleFactor(0.5)
    }
    private var under: some View { Text(caption).minimumScaleFactor(0.85).opacity(0.65).frame(height: 16) }

    /// The time and what it's for, and further down how far along you are.
    private var summary: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                clock(36).frame(height: 40)
                Spacer(minLength: design == .tasks ? 6 : 0)
                if design == .tasks { badge }
            }
            under
            Spacer(minLength: 0)
            bar.frame(height: 4)
            total.padding(.top, 9)
        }
    }

    /// How much of the round is left, 0 to 1. A flow has no end, so its ring stays full.
    private var left: Double {
        guard let l = glance.length, l > 0, glance.active else { return 1 }
        return min(1, max(0, glance.running ? (glance.ends ?? now).timeIntervalSince(now) / l : Double(glance.shown) / l))
    }
    private var ring: some View {
        ZStack {
            Circle().inset(by: 3.5).stroke(faint, lineWidth: 7)
            if left > 0 {
                Circle().inset(by: 3.5).trim(from: 0, to: left).stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            VStack(spacing: 5) { badge; clock(27).multilineTextAlignment(.center) }.padding(.horizontal, 16)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var petAndTime: some View {
        GeometryReader { g in
            let i = glance.pet.flatMap(picture)
            ZStack(alignment: wide ? .bottomLeading : .bottomTrailing) {
                Color.clear
                if let i {
                    // sat on the bottom edge
                    FocusPixels(image: i, scale: FocusPixels.fit(i, wide ? 3 : 2.5, wide ? g.size.width / 2 - 34 : g.size.width - 20, g.size.height - (wide ? 16 : 74)))
                        .padding(wide ? .leading : .trailing, wide ? 22 : 10).padding(.bottom, 1)
                }
                Group {
                    if wide { halves { Color.clear } _: { summary } }
                    else { VStack(alignment: .leading, spacing: 0) { clock(30).frame(height: 34); under; Spacer(minLength: 0) }.frame(maxWidth: .infinity, alignment: .leading) }
                }
                .padding(Self.margin)
            }
        }
    }

    /// Only the time and what it's for, clear of the art. The art is in FocusBackground.
    private var seasonal: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
            if wide, let i = glance.pet.flatMap(picture) {
                FocusPixels(image: i, scale: FocusPixels.fit(i, 3, 118, 124)).padding(.leading, 18).padding(.bottom, 8)
            }
            VStack(alignment: .leading, spacing: wide ? 4 : 3) {
                clock(wide ? 34 : 32, .heavy).frame(height: wide ? 34 : 32)
                Text(brief).font(.system(size: 12, weight: .bold, design: .rounded)).minimumScaleFactor(0.85).opacity(0.75)
                    .frame(maxWidth: plain ? nil : scene.map { CGFloat((wide ? $0.wide : $0.small).room) }, alignment: .leading)
            }
            .padding(.leading, wide ? 142 : Self.margin).padding(.trailing, Self.margin).padding(.top, wide ? 48 : 46)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var timer: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(resting ? "Break" : "Focus").font(.system(size: 13, weight: .bold, design: .rounded))
                Spacer(minLength: 0)
                badge
            }
            Spacer(minLength: 0)
            clock(36)
            under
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

    /// The same in fewer words, where the art leaves little room.
    private var brief: String {
        guard !plain, let room = wide ? scene?.wide.room : scene?.small.room, room < (wide ? 150 : 132) else { return caption }
        if over { return resting ? (room < 60 ? "Done" : "Break's over") : room < 60 ? "Break" : "Break time" }
        if !glance.active { return room < 60 ? "Ready" : "Press Start" }
        return caption == "Ready when you are" ? "Ready?" : caption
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

    /// Every task of today with its little heading, and the timer along the foot.
    private var tasks: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Today")
                Spacer(minLength: 0)
                if glance.count > 0 { Text("\(today ? glance.done : 0) of \(today ? glance.count : glance.count - glance.done)").monospacedDigit().opacity(0.65) }
            }
            .font(.system(size: 13, weight: .bold, design: .rounded)).padding(.bottom, 9)
            list(6)
            Spacer(minLength: 0)
            bar.frame(height: 4)
        }
    }

    private var total: some View {
        Text("\(FocusGlance.text(Double(!today ? 0 : over ? glance.todayAtEnd : glance.today))) of \(FocusGlance.text(Double(glance.goal * 60))) today")
            .monospacedDigit().opacity(0.65)
    }

    private func list(_ gap: CGFloat) -> some View {
        let items = today ? glance.tasks : glance.tasks.filter { !$0.done }
        return VStack(alignment: .leading, spacing: gap) {
            if items.isEmpty { Text("No tasks yet").opacity(0.65) }
            ForEach(Array(items.prefix(4).enumerated()), id: \.offset) { _, t in
                HStack(spacing: 7) {
                    tick(t)
                    Text(t.text).strikethrough(t.done).opacity(t.done ? 0.5 : 1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tick(_ t: FocusGlance.Item) -> some View {
        let pair = t.color.map { FocusGlance.categories[abs($0 % FocusGlance.categories.count)] }
        let color = plain ? Color.primary : pair.map { Self.color((colors.night ? $0.1 : $0.0) << 8 | 255) } ?? ink.opacity(0.45)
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
