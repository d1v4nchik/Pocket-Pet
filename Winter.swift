// The menu's winter look: snow and icicles along the top, snowy hills with pines at the foot, icy colors.
// Everything here is a still picture, drawn once and kept, so it costs nothing while the menu is open.

import SwiftUI

/// The colors snow is painted with, by day (light mode) and by night (dark mode).
struct SnowPaint {
    let top, rim, snow, shade, dither, edge, hill, ice, iceTip: UInt32
    let pine, pineDark, trunk, pineSnow, pineShade: UInt32
    static let day = SnowPaint(top: 0xffffff, rim: 0xbfd9ef, snow: 0xffffff, shade: 0xdcebf8, dither: 0xf1f8fd, edge: 0xa9c8e6, hill: 0xc9dff2,
                               ice: 0xc4e2f7, iceTip: 0x93bfe4, pine: 0x4d8f80, pineDark: 0x3a7369, trunk: 0x6e5246,
                               pineSnow: 0xffffff, pineShade: 0xd3e5f4)
    static let night = SnowPaint(top: 0xffffff, rim: 0xffffff, snow: 0xe9effc, shade: 0xb9c8ea, dither: 0xd4def5, edge: 0x7f93c6, hill: 0x566a9f,
                                 ice: 0xa8c6ee, iceTip: 0x6f92c9, pine: 0x2f5f66, pineDark: 0x234a54, trunk: 0x1c2338,
                                 pineSnow: 0xdfe8fb, pineShade: 0x9fb1dc)
}

/// A small picture made of colored pixels (nil: see-through).
struct SnowArt {
    let w: Int, h: Int
    private(set) var px: [UInt32?]
    init(_ w: Int, _ h: Int) { self.w = w; self.h = h; px = .init(repeating: nil, count: w * h) }

    mutating func set(_ x: Int, _ y: Int, _ c: UInt32) {
        guard x >= 0, y >= 0, x < w, y < h else { return }
        px[y * w + x] = c
    }

    /// The same numbers every time for a seed, so the snow always lies the same way.
    struct Dice {
        var s: Int
        mutating func roll() -> Double { s = s * 16807 % 2147483647; return Double(s) / 2147483647 }
    }

    private static func round(_ v: Double) -> Int { Int((v + 0.5).rounded(.down)) }

    /// A gently bumpy line, one height per column.
    static func bumps(_ w: Int, base: Double, by amp: Double, seed: Int, every step: Int) -> [Int] {
        var dice = Dice(s: seed)
        let pts = (0...(w / step + 3)).map { _ in dice.roll() }
        return (0..<w).map { x in
            let i = x / step, f = Double(x % step) / Double(step), s = f * f * (3 - 2 * f)
            return round(base + amp * (pts[i] * (1 - s) + pts[i + 1] * s))
        }
    }

    /// Snow hanging over the top edge, with icicles.
    static func eave(_ w: Int, _ p: SnowPaint, seed: Int = 13) -> SnowArt {
        var a = SnowArt(w, 20)
        let low = bumps(w, base: 4, by: 6, seed: seed, every: 10)
        for x in 0..<w {
            for y in 0...low[x] {
                a.set(x, y, y == low[x] ? p.edge : y == low[x] - 1 ? p.shade : y >= low[x] - 3 && (x + y) % 2 == 1 && y > 1 ? p.dither : p.snow)
            }
        }
        var dice = Dice(s: seed + 3), x = 5
        while x < w - 5 {
            let n = 3 + Int(dice.roll() * 6)
            for i in 1...n {
                a.set(x, low[x] + i, i < n ? p.ice : p.iceTip)
                if Double(i) < Double(n) * 0.55 { a.set(x + 1, low[x] + i, p.iceTip) }
            }
            a.set(x, low[x] + 1, p.top)
            x += 5 + Int(dice.roll() * 13)
        }
        return a
    }

    /// Snow lying on something with rounded corners, piled a little higher to one side. The thing's own top edge is `rise` rows down.
    static func drape(_ w: Int, corner r: Int, pile: Double, _ p: SnowPaint, seed: Int) -> (art: SnowArt, rise: Int) {
        let rise = Int(pile) + 2
        var a = SnowArt(w, rise + 12), dice = Dice(s: seed)
        let peak = 0.3 + dice.roll() * 0.4
        let uneven = bumps(w, base: 0, by: 1.6, seed: seed + 2, every: 6), low = bumps(w, base: 0, by: 3, seed: seed + 5, every: 5)
        let left = 1 + Int(dice.roll() * 2), right = 1 + Int(dice.roll() * 3)
        let R = Double(r)
        for x in left..<(w - right) {
            let fromEdge = Double(min(x, w - 1 - x))
            let curve = fromEdge < R ? R - (R * R - (R - fromEdge - 0.5) * (R - fromEdge - 0.5)).squareRoot() : 0
            let e = Double(min(x - left, w - right - 1 - x)), f = min(1, e / 5), u = Double(x) / Double(w) - peak
            let surface = rise + round(curve)
            let height = round((1.2 + pile * exp(-u * u * 9)) * f.squareRoot() + Double(uneven[x]) * f * 0.6)
            let y0 = surface - height, y1 = surface + round(Double(1 + low[x]) * min(1, e / 3))
            for y in y0...max(y0, y1) { a.set(x, y, y == y1 ? p.edge : y == y1 - 1 ? p.shade : y == y0 ? p.rim : p.snow) }        // a rim, so white snow shows on the pale day sky
        }
        return (a, rise)
    }

    mutating func pine(_ cx: Int, _ by: Int, height h: Int, _ p: SnowPaint) {
        set(cx, by, p.trunk); set(cx, by - 1, p.trunk); set(cx + 1, by, p.trunk)
        for i in 0..<h {
            let k = h - 1 - i, tier = k % 5                       // k counts rows from the tip; five to a layer of branches
            let half = max(0, Self.round(Double(k) * 0.36 + (Double(tier) - 1.5) * 0.55)), H = Double(half)
            for x in -half...half {
                let X = Double(x)
                var c = X > H * 0.25 || tier == 4 ? p.pineDark : p.pine
                if (tier == 0 && k > 0 && i > 0) || (tier == 1 && i > 1 && X < H * 0.3) || k < 2 { c = X > H * 0.45 ? p.pineShade : p.pineSnow }
                set(cx + x, by - 2 - i, c)
            }
        }
    }

    /// A little snow along the bottom of a card.
    static func bank(_ w: Int, _ p: SnowPaint, seed: Int = 41) -> SnowArt {
        var a = SnowArt(w, 5)
        let low = bumps(w, base: 1, by: 2.6, seed: seed, every: 13)
        for x in 0..<w { for y in (5 - low[x])..<5 { a.set(x, y, y == 5 - low[x] ? p.edge : p.snow) } }
        return a
    }

    /// Two snowy hills with three pines between them, for the foot of the menu.
    static func hills(_ w: Int, _ p: SnowPaint, seed: Int = 19) -> SnowArt {
        let h = 26
        var a = SnowArt(w, h)
        let far = bumps(w, base: 7, by: 6, seed: seed, every: 22), near = bumps(w, base: 2, by: 5, seed: seed + 9, every: 16)
        for x in 0..<w { for y in (h - far[x])..<h { a.set(x, y, y == h - far[x] ? p.shade : p.hill) } }
        for (x, tall) in [(w - 41, 13), (w - 28, 17), (w - 13, 12)] { a.pine(x, h - 5, height: tall, p) }
        for x in 0..<w {
            let t = h - near[x]
            for y in t..<h { a.set(x, y, y == t ? p.top : y < t + 3 || (x + y) % 2 == 0 ? p.snow : p.dither) }
        }
        return a
    }
}

// MARK: - In the menu

extension SnowArt {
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

enum Winter {
    /// The Seasonal looks switch in Settings.
    static var wanted = true
    /// Whether the menu, the cards and the settings window wear the winter look today.
    static var on: Bool { wanted && Season.menuLook == .winter }
    static var accentNow: Color { on ? accent : .accentColor }

    /// The menu's colors in this look: light mode, dark mode.
    static let accent = pair(0x3d8fe0, 0x7db9ff)
    static let ink = pair(0x1b2a41, 0xf1f5ff)
    static let softInk = pair(0x55677f, 0xa9b6d6)
    static let tile = pair(0xffffff, 0x96b4f0, 0.62, 0.15)
    static let frost = pair(0xe6f1fb, 0x26345c)
    static let empty = pair(0x285082, 0xb4cdff, 0.17, 0.2)

    static func sky(_ dark: Bool) -> LinearGradient {
        LinearGradient(stops: dark ? [.init(color: hex(0x1a2440), location: 0), .init(color: hex(0x222e50), location: 0.6), .init(color: hex(0x2a3860), location: 1)]
                                   : [.init(color: hex(0xdcebf9), location: 0), .init(color: hex(0xeef6fd), location: 0.55), .init(color: hex(0xe3eefa), location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }

    /// The font for what your pet is up to. It comes inside the app, and is only loaded once the winter look is used.
    static func title(_ size: CGFloat) -> Font { _ = fontLoaded; return .custom("MountainsofChristmas-Bold", fixedSize: size) }
    private static let fontLoaded: Bool = {
        guard let url = Bundle.main.url(forResource: "MountainsofChristmas-Bold", withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    private static func hex(_ h: UInt32) -> Color { Color(cgColor: cgColor(h)) }
    private static func pair(_ light: UInt32, _ dark: UInt32, _ lightAlpha: CGFloat = 1, _ darkAlpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { look in
            let night = look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua, h = night ? dark : light
            return NSColor(srgbRed: CGFloat(h >> 16 & 0xff) / 255, green: CGFloat(h >> 8 & 0xff) / 255, blue: CGFloat(h & 0xff) / 255,
                           alpha: night ? darkAlpha : lightAlpha)
        })
    }

    private static var kept: [String: NSImage] = [:]
    static func picture(_ name: String, _ dark: Bool, _ draw: (SnowPaint) -> SnowArt) -> NSImage {
        let key = name + (dark ? "-night" : "-day")
        if let i = kept[key] { return i }
        let img = draw(dark ? .night : .day).image
        kept[key] = img
        return img
    }
}

/// Whether what's inside wears the winter look: the menu and the cards. The settings window is Apple's own controls,
/// so only its background, its snow and its highlight color change.
private struct WinterKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var winter: Bool {
        get { self[WinterKey.self] }
        set { self[WinterKey.self] = newValue }
    }
}

/// Snow on top of a tile or card `width` points wide.
struct SnowCap: View {
    let width: CGFloat
    let corner: CGFloat
    var pile: Double = 2
    var seed = 31
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Image(nsImage: Winter.picture("cap-\(Int(width))-\(seed)", scheme == .dark) {
            SnowArt.drape(Int(width / 2), corner: Int(corner / 2), pile: pile, $0, seed: seed).art
        })
        .interpolation(.none)
        .offset(y: -2 * (pile + 2))
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The menu's winter clothes: icy sky behind it, snow along the top, hills at the foot.
struct WinterLook: ViewModifier {
    let on: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        if on {
            let dark = scheme == .dark
            content
                .padding(.top, 23).padding(.bottom, 34)
                .foregroundStyle(Winter.ink, Winter.softInk)
                .tint(Winter.accent)
                .background(alignment: .top) { scenery(Winter.picture("eave", dark) { .eave(159, $0) }) }
                .background(alignment: .bottom) { scenery(Winter.picture("hills", dark) { .hills(159, $0) }) }
                .background(Winter.sky(dark))
                .environment(\.winter, true)
        } else {
            content
        }
    }
    private func scenery(_ img: NSImage) -> some View {
        Image(nsImage: img).interpolation(.none).allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Snow along the foot of a card, however wide the card is.
struct SnowBank: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Color.clear.frame(height: 10).overlay(alignment: .bottomLeading) {
            Image(nsImage: Winter.picture("bank", scheme == .dark) { .bank(200, $0) }).interpolation(.none).fixedSize()
        }
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// A pane of the settings window: the icy sky behind it, and for the big one snow under the title bar and hills at the foot.
struct WinterPane: ViewModifier {
    let on: Bool
    let snow: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        if on {
            let dark = scheme == .dark
            content
                .scrollContentBackground(.hidden)
                .tint(Winter.accent)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if snow { strip(Winter.picture("eave-wide", dark) { .eave(1000, $0) }, height: 40, .topLeading) }
                }
                .padding(.bottom, snow ? 52 : 0)           // the form ends above the hills: its text can't be read on snow
                .background(alignment: .bottom) {
                    if snow { strip(Winter.picture("hills-wide", dark) { .hills(1000, $0) }, height: 52, .bottomTrailing) }
                }
                .background(Winter.sky(dark).ignoresSafeArea())
        } else {
            content
        }
    }
    /// The picture is wider than any window, so it's cut to the pane instead of stretched.
    private func strip(_ img: NSImage, height: CGFloat, _ side: Alignment) -> some View {
        Color.clear.frame(maxWidth: .infinity).frame(height: height)
            .overlay(alignment: side) { Image(nsImage: img).interpolation(.none).fixedSize() }
            .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}
