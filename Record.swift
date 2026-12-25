// The music card's record: the song's cover pressed into a small record that turns while the song plays, with a pixel
// arm that rests on it, and swings off when you pause.

import SwiftUI

/// The record and its arm. The card's own size: 36 points across, the arm reaching a little past it.
struct RecordPlayer: View {
    let url: String?
    let key: String?
    let playing: Bool
    var body: some View {
        ZStack(alignment: .topLeading) {
            Art(url: url, size: 36, key: key, record: true, turning: playing)
            Shine().fill(Color.white.opacity(0.2)).padding(1.5).frame(width: 36, height: 36).allowsHitTesting(false)
            Image(nsImage: playing ? Self.armOn : Self.armOff)
                .interpolation(.none)
                .offset(x: 21, y: -2)
                .allowsHitTesting(false)
        }
        .frame(width: 42, height: 36, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private static let armOn = arm(["..........kkk.", ".........kgwgk", ".........kgggk", "..........kwk.", "..........kwk.", "..........kwk.",
                                    "..........kwk.", "..........kwk.", "..........kwk.", ".........kwwk.", "........kwwk..", ".......kwwk...",
                                    "......kwwk....", ".....kpwk.....", "....kpppk.....", "....kppk......", ".....kk......."])
    private static let armOff = arm(["..........kkk.", ".........kgwgk", ".........kgggk", "..........kwk.", "..........kwk.", "..........kwk.",
                                     "..........kwk.", "..........kwk.", "..........kwk.", "..........kwk.", "..........kwk.", "..........kwk.",
                                     "..........kwk.", "..........kwk.", ".........kpppk", ".........kpppk", "..........kkk."])
    private static func arm(_ rows: [String]) -> NSImage {
        var art = PixelArt(14, rows.count)
        art.stamp(rows, 0, 0, ["k": 0x2b2738, "w": 0xeceef5, "g": 0x9aa1b3, "p": 0xff7fb2])
        let image = art.image
        image.size = NSSize(width: CGFloat(art.w) * 1.5, height: CGFloat(art.h) * 1.5)      // three screen pixels each, so they stay sharp
        return image
    }
}

/// Two streaks of light across the record. The light stays where it is while the record turns.
private struct Shine: Shape {
    func path(in rect: CGRect) -> Path {
        let mid = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        for angle in [-46.0, 134] {
            p.move(to: mid)
            p.addArc(center: mid, radius: rect.width / 2, startAngle: .degrees(angle - 12), endAngle: .degrees(angle + 12), clockwise: false)
            p.closeSubpath()
        }
        return p
    }
}

/// A cover as a record. macOS turns the finished picture by itself, so the app draws nothing while it goes round.
struct Disc: NSViewRepresentable {
    let cover: NSImage
    let size: CGFloat
    let turning: Bool

    func makeNSView(context: Context) -> DiscView { DiscView(Self.pressed(cover, size), size) }
    func updateNSView(_ v: DiscView, context: Context) { v.turning = turning }

    /// The cover cut round, with a dark rim, fine grooves and a hole in the middle.
    static func pressed(_ cover: NSImage, _ size: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let mid = NSPoint(x: rect.midX, y: rect.midY), R = size / 2
            let vinyl = NSColor(srgbRed: 0.106, green: 0.094, blue: 0.133, alpha: 1)
            func circle(_ r: CGFloat) -> NSBezierPath { NSBezierPath(ovalIn: NSRect(x: mid.x - r, y: mid.y - r, width: r * 2, height: r * 2)) }
            vinyl.setFill(); circle(R).fill()

            NSGraphicsContext.saveGraphicsState()
            circle(R - 1.5).addClip()
            let s = cover.size, side = min(s.width, s.height)
            cover.draw(in: rect, from: NSRect(x: (s.width - side) / 2, y: (s.height - side) / 2, width: side, height: side),
                       operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
            NSColor(srgbRed: 0.08, green: 0.055, blue: 0.12, alpha: 0.26).setStroke()
            for r in stride(from: R - 4, to: R * 0.36, by: -2.5) { let c = circle(r); c.lineWidth = 0.6; c.stroke() }
            NSGraphicsContext.restoreGraphicsState()

            NSColor(srgbRed: 0.08, green: 0.055, blue: 0.12, alpha: 0.32).setStroke()
            let label = circle(R * 0.3); label.lineWidth = 0.75; label.stroke()
            vinyl.setFill(); circle(2.3).fill()
            NSColor(white: 0.95, alpha: 1).setFill(); circle(1.3).fill()
            return true
        }
    }
}

final class DiscView: NSView {
    private let disc = CALayer(), picture: NSImage
    /// Stops where it is, and goes on from there.
    var turning = false { didSet { if turning != oldValue { turn() } } }

    init(_ picture: NSImage, _ size: CGFloat) {
        self.picture = picture
        super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
        wantsLayer = true
        disc.bounds = bounds
        disc.position = CGPoint(x: size / 2, y: size / 2)
        layer?.addSublayer(disc)
    }
    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        let scale = window.backingScaleFactor
        disc.contentsScale = scale
        disc.contents = picture.layerContents(forContentsScale: scale)
        turn()                                  // a layer forgets its animations when it leaves a window
    }

    private func turn() {
        let angle = (disc.presentation() ?? disc).value(forKeyPath: "transform.rotation.z") as? Double ?? 0
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.removeAnimation(forKey: "turn")
        disc.setValue(angle, forKeyPath: "transform.rotation.z")
        if turning, window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let a = CABasicAnimation(keyPath: "transform.rotation.z")
            a.fromValue = angle
            a.toValue = angle - 2 * Double.pi   // clockwise
            a.duration = 6
            a.repeatCount = .infinity
            a.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 24)      // plenty for something this small
            disc.add(a, forKey: "turn")
        }
        CATransaction.commit()
    }
}
