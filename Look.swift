// A look is what the menu, the cards and the settings window wear for a season: colors, a title font and pixel art.
// The views ask for today's look and nothing else; nil is the normal look, which stays as it always was.
// A new one: draw it in a file of its own (Winter.swift is the first), add it to `Look.all`, and its season to
// `Season.menuLooks`. Everything here is a still picture, drawn once and kept, so it costs nothing while the menu is open.

import SwiftUI

final class Look {
    // MARK: Colors (each for light and dark mode, see `pair`)
    let accent, ink, softInk: Color
    /// Tiles and quiet buttons, the unlit part of meters and bars, and the name tags.
    let tile, empty, tag: Color
    /// The letters on a strong button, which is filled with the accent.
    let onAccent: Color
    /// The background, from top to bottom: color and place, 0...1.
    let sky: (_ dark: Bool) -> [(UInt32, CGFloat)]

    // MARK: Title font (a .ttf in assets/fonts; the size is relative to the winter one's)
    let font: String
    let fontScale: CGFloat

    // MARK: Art. Widths are in art pixels, two points each.
    /// Along the top and the foot of the menu, and of the settings window (where it's much wider).
    let top, foot: (_ width: Int, _ dark: Bool) -> PixelArt
    /// On a card's top edge. The menu's own music card is `big`; the ones beside the pet are smaller.
    let cardTop: (_ width: Int, _ corner: Int, _ big: Bool, _ dark: Bool) -> PixelArt
    /// Along the foot of a card, at most five rows high.
    let cardFoot: (_ width: Int, _ dark: Bool) -> PixelArt
    /// On the pet you picked. `kind` differs from tile to tile, so they don't all look the same.
    let tileTop: (_ width: Int, _ corner: Int, _ kind: Int, _ dark: Bool) -> PixelArt

    // MARK: Room for the art, in points
    let menuTop, menuFoot, paneTop, paneFoot, cardRoom: CGFloat
    /// How far the picked pet moves down on its tile, to stay clear of the art on top.
    let tileDrop: CGFloat

    init(accent: Color, ink: Color, softInk: Color, tile: Color, empty: Color, tag: Color, onAccent: Color,
         sky: @escaping (Bool) -> [(UInt32, CGFloat)], font: String, fontScale: CGFloat = 1,
         top: @escaping (Int, Bool) -> PixelArt, foot: @escaping (Int, Bool) -> PixelArt,
         cardTop: @escaping (Int, Int, Bool, Bool) -> PixelArt, cardFoot: @escaping (Int, Bool) -> PixelArt,
         tileTop: @escaping (Int, Int, Int, Bool) -> PixelArt,
         menuTop: CGFloat, menuFoot: CGFloat, paneTop: CGFloat, paneFoot: CGFloat, cardRoom: CGFloat,
         tileDrop: CGFloat = 0) {
        self.accent = accent; self.ink = ink; self.softInk = softInk
        self.tile = tile; self.empty = empty; self.tag = tag; self.onAccent = onAccent
        self.sky = sky; self.font = font; self.fontScale = fontScale
        self.top = top; self.foot = foot; self.cardTop = cardTop; self.cardFoot = cardFoot; self.tileTop = tileTop
        self.menuTop = menuTop; self.menuFoot = menuFoot; self.paneTop = paneTop; self.paneFoot = paneFoot; self.cardRoom = cardRoom
        self.tileDrop = tileDrop
    }

    // MARK: Today's

    /// Every look there is, by the season it's for.
    static let all: [Season: Look] = [.winter: .winter, .newYear: .newYear, .lunarNewYear: .lunarNewYear, .valentines: .valentines, .holi: .holi,
                                      .hanukkah: .hanukkah, .spring: .spring, .summer: .summer, .autumn: .autumn,
                                      .eid: .eid, .stPatricks: .stPatricks, .easter: .easter, .tanabata: .tanabata, .midAutumn: .midAutumn,
                                      .diwali: .diwali, .dayOfTheDead: .dayOfTheDead, .halloween: .halloween]
    /// The Seasonal looks switch in Settings.
    static var wanted = true
    /// What the menu, the cards and the settings window wear today; nil is the normal look.
    static var today: Look? { wanted ? Season.menuLook.flatMap { all[$0] } : nil }

    // MARK: Helpers

    func gradient(_ dark: Bool) -> LinearGradient {
        LinearGradient(stops: sky(dark).map { Gradient.Stop(color: Color(cgColor: cgColor($0.0)), location: $0.1) },
                       startPoint: .top, endPoint: .bottom)
    }

    /// The font for titles. It comes inside the app, and is only loaded once its look is used.
    func title(_ size: CGFloat) -> Font { _ = fontLoaded; return .custom(font, fixedSize: size * fontScale) }
    private lazy var fontLoaded: Bool = {
        guard let url = Bundle.main.url(forResource: font, withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    /// One color for light mode and one for dark.
    static func pair(_ light: UInt32, _ dark: UInt32, _ lightAlpha: CGFloat = 1, _ darkAlpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { look in
            let night = look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua, h = night ? dark : light
            return NSColor(srgbRed: CGFloat(h >> 16 & 0xff) / 255, green: CGFloat(h >> 8 & 0xff) / 255, blue: CGFloat(h & 0xff) / 255,
                           alpha: night ? darkAlpha : lightAlpha)
        })
    }

    private var kept: [String: (image: NSImage, rise: Int)] = [:]
    /// A picture of this look, drawn the first time it's asked for.
    func picture(_ name: String, _ dark: Bool, _ draw: () -> PixelArt) -> (image: NSImage, rise: Int) {
        let key = name + (dark ? "-dark" : "-light")
        if let p = kept[key] { return p }
        let art = draw(), p = (image: art.image, rise: art.rise)
        kept[key] = p
        return p
    }
}

// MARK: - Pixel art

/// A small picture made of colored pixels (nil: see-through).
struct PixelArt {
    let w: Int, h: Int
    private(set) var px: [UInt32?]
    /// For art that sits on a tile or a card: how many of its rows stand above the thing's own top edge.
    var rise = 0
    init(_ w: Int, _ h: Int) { self.w = w; self.h = h; px = .init(repeating: nil, count: w * h) }

    mutating func set(_ x: Int, _ y: Int, _ c: UInt32) {
        guard x >= 0, y >= 0, x < w, y < h else { return }
        px[y * w + x] = c
    }

    /// The same numbers every time for a seed, so a picture always comes out the same.
    struct Dice {
        var s: Int
        mutating func roll() -> Double { s = s * 16807 % 2147483647; return Double(s) / 2147483647 }
    }

    static func round(_ v: Double) -> Int { Int((v + 0.5).rounded(.down)) }

    /// A gently bumpy line, one height per column.
    static func bumps(_ w: Int, base: Double, by amp: Double, seed: Int, every step: Int) -> [Int] {
        var dice = Dice(s: seed)
        let pts = (0...(w / step + 3)).map { _ in dice.roll() }
        return (0..<w).map { x in
            let i = x / step, f = Double(x % step) / Double(step), s = f * f * (3 - 2 * f)
            return round(base + amp * (pts[i] * (1 - s) + pts[i + 1] * s))
        }
    }

    /// A filled rectangle, colored by place inside it.
    mutating func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: (Int, Int) -> UInt32) {
        for j in 0..<h { for i in 0..<w { set(x + i, y + j, color(i, j)) } }
    }

    /// Ground with a light, slightly dotted edge. Each bump is a place, a width and a height, placed
    /// for the menu's 159 pixels; a wider strip repeats them to the left.
    mutating func hill(_ c: (color: UInt32, light: UInt32), base: Double, _ bumps: [(at: Double, wide: Double, high: Double)]) {
        for x in 0..<w {
            let place = Double(((x - w) % 159 + 159) % 159)
            var rise = base
            for b in bumps {
                for shift in [-159.0, 0, 159] {
                    let away = (place - b.at + shift) / b.wide
                    rise += b.high * exp(-away * away)
                }
            }
            let top = h - Self.round(rise)
            for y in top..<h { set(x, y, y == top || (y == top + 1 && (x + y) % 2 == 0) ? c.light : c.color) }
        }
    }

    /// A small drawing, a letter for each color; any other character is see-through.
    mutating func stamp(_ rows: [String], _ x: Int, _ y: Int, _ colors: [Character: UInt32]) {
        for (j, row) in rows.enumerated() {
            for (i, c) in row.enumerated() { if let color = colors[c] { set(x + i, y + j, color) } }
        }
    }

    /// A line that hangs down between points `n` pixels apart.
    static func sag(_ x: Int, every n: Int, from y: Double, by dip: Double) -> Int {
        round(y + dip * sin(.pi * Double(x % n) / Double(n)))
    }

    /// A filled circle, colored by how far from its middle a pixel is.
    mutating func disc(_ cx: Int, _ cy: Int, _ r: Double, _ color: (Int, Int) -> UInt32) {
        let m = Int(r.rounded(.up))
        for y in -m...m { for x in -m...m where hypot(Double(x), Double(y)) <= r + 0.25 { set(cx + x, cy + y, color(x, y)) } }
    }

    /// A plum or cherry blossom, seven pixels wide.
    mutating func flower(_ x: Int, _ y: Int, petal: UInt32, dark: UInt32) {
        stamp(["..ppp..", "..ppp..", "ppdpdpp", "pppyppp", ".dpypd.", "ppp.ppp", ".pp.pp."], x, y, ["p": petal, "d": dark, "y": 0xffd75e])
    }

    /// A treetop made of a few round shapes, lit from the top left.
    mutating func treetop(_ rounds: [(x: Int, y: Int, r: Double)], _ c: (color: UInt32, light: UInt32, dark: UInt32)) {
        func inside(_ x: Int, _ y: Int) -> Bool {
            rounds.contains { hypot(Double(x - $0.x), Double(y - $0.y)) <= $0.r + 0.25 }
        }
        for y in 0..<h {
            for x in 0..<w where inside(x, y) {
                let even = (x + y) % 2 != 0
                if !inside(x, y + 2) || (even && !inside(x, y + 4)) { set(x, y, c.dark) }
                else if !inside(x - 1, y - 2) || (even && !inside(x - 2, y - 3)) { set(x, y, c.light) }
                else { set(x, y, c.color) }
            }
        }
    }

    /// How far below the top edge a rounded corner is, `x` pixels along something `w` wide.
    static func curve(_ x: Int, _ w: Int, corner r: Int) -> Int {
        let edge = Double(min(x, w - 1 - x)), R = Double(r)
        return edge < R ? round(R - (R * R - (R - edge - 0.5) * (R - edge - 0.5)).squareRoot()) : 0
    }

    /// One screen pixel per art pixel; shown at 2 points each, like the pets.
    var image: NSImage {
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        for (i, c) in px.enumerated() {
            guard let c else { continue }
            bytes[i * 4] = UInt8(c >> 16 & 0xff); bytes[i * 4 + 1] = UInt8(c >> 8 & 0xff); bytes[i * 4 + 2] = UInt8(c & 0xff); bytes[i * 4 + 3] = 255
        }
        guard let data = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let cg = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: space,
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                               provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return NSImage() }
        return NSImage(cgImage: cg, size: NSSize(width: w * 2, height: h * 2))
    }
}

// MARK: - Wearing it

/// The look of the menu or card this is in. The settings window is Apple's own controls, so only its background, its
/// art and its highlight color change.
private struct LookKey: EnvironmentKey { static let defaultValue: Look? = nil }
extension EnvironmentValues {
    var look: Look? {
        get { self[LookKey.self] }
        set { self[LookKey.self] = newValue }
    }
}

/// The art on top of a tile or a card `width` points wide.
struct LookCap: View {
    enum Place { case tile(Int), card, bigCard }
    let look: Look
    let width: CGFloat
    let corner: CGFloat
    let place: Place
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let dark = scheme == .dark, w = Int(width / 2), r = Int(corner / 2)
        let p = look.picture("cap-\(w)-\(place)", dark) {
            switch place {
            case .tile(let kind): return look.tileTop(w, r, kind, dark)
            case .card: return look.cardTop(w, r, false, dark)
            case .bigCard: return look.cardTop(w, r, true, dark)
            }
        }
        Image(nsImage: p.image)
            .interpolation(.none)
            .offset(y: -2 * CGFloat(p.rise))
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The menu's clothes: a colored sky behind it, art along the top and the foot.
struct MenuLook: ViewModifier {
    let look: Look?
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        if let look {
            let dark = scheme == .dark
            content
                .padding(.top, look.menuTop).padding(.bottom, look.menuFoot)
                .foregroundStyle(look.ink, look.softInk)
                .tint(look.accent)
                .background(alignment: .top) { scenery(look.picture("top", dark) { look.top(159, dark) }.image) }
                .background(alignment: .bottom) { scenery(look.picture("foot", dark) { look.foot(159, dark) }.image) }
                .background(look.gradient(dark))
                .environment(\.look, look)
        } else {
            content
        }
    }
    private func scenery(_ img: NSImage) -> some View {
        Image(nsImage: img).interpolation(.none).allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The art along the foot of a card, however wide the card is.
struct LookCardFoot: View {
    let look: Look
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let dark = scheme == .dark
        Color.clear.frame(height: 10).overlay(alignment: .bottomLeading) {
            Image(nsImage: look.picture("card-foot", dark) { look.cardFoot(200, dark) }.image).interpolation(.none).fixedSize()
        }
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// A pane of the settings window: the sky behind it, and for the big one the art under the title bar and at the foot.
struct PaneLook: ViewModifier {
    let look: Look?
    let art: Bool
    @Environment(\.colorScheme) private var scheme
    /// The window's height, which the sky is stretched over.
    @State private var tall: CGFloat = 500
    func body(content: Content) -> some View {
        if let look {
            let dark = scheme == .dark
            content
                .scrollContentBackground(.hidden)
                .tint(look.accent)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if art {
                        strip(look.picture("top-wide", dark) { look.top(1000, dark) }.image, height: look.paneTop, .topLeading)
                            .background { sky(look, dark) }          // rows scroll away behind it, and behind the window's title
                    }
                }
                .padding(.bottom, art ? look.paneFoot : 0)           // the form ends above the art: its text can't be read on it
                .background(alignment: .bottom) {
                    if art { strip(look.picture("foot-wide", dark) { look.foot(1000, dark) }.image, height: look.paneFoot, .bottomTrailing) }
                }
                .background(look.gradient(dark).ignoresSafeArea())
                .background {
                    GeometryReader { g in
                        Color.clear.onAppear { tall = g.size.height }.onChange(of: g.size.height) { tall = $0 }
                    }
                    .ignoresSafeArea()
                }
        } else {
            content
        }
    }
    /// The top of the window's own sky, as tall as the strip and the title bar over it, so there's no edge to see.
    private func sky(_ look: Look, _ dark: Bool) -> some View {
        GeometryReader { _ in look.gradient(dark).frame(height: tall) }
            .clipped().ignoresSafeArea(edges: .top)
    }
    /// The picture is wider than any window, so it's cut to the pane instead of stretched.
    private func strip(_ img: NSImage, height: CGFloat, _ side: Alignment) -> some View {
        Color.clear.frame(maxWidth: .infinity).frame(height: height)
            .overlay(alignment: side) { Image(nsImage: img).interpolation(.none).fixedSize() }
            .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}
