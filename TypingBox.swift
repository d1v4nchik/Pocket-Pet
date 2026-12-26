// The box you're typing in: pets that are in front of it step off it, so you can see what you wrote. One that's
// told to stay put comes back once you're done. With no room beside a wide box they keep off the words you're typing;
// only when there's nowhere to go at all does a pet fade, and only while you're typing.
//
// macOS is asked where the text box is, never what's in it, and only while you're typing with a pet in front of the
// window you're typing in. It needs Accessibility, like the bell; without it the pets do what they always did.

import Cocoa

/// Finds the text box that has the keyboard. The questions go to the app you're typing in, so they're asked on a queue
/// of their own: a slow app can never hold the pets up.
final class TypingBoxFinder {
    enum Answer { case box(CGRect, line: CGRect?), none, noPetsThere }
    private let queue = DispatchQueue(label: "pocketpet.typingbox", qos: .utility)
    private var asking = false
    private var asked = Set<pid_t>()             // apps already asked to describe their web pages (used on the queue)

    /// `pets`: where they are, in screen points from the bottom left, like the answer.
    func find(pets: [CGRect], _ done: @escaping (Answer) -> Void) {
        guard !asking, let app = NSWorkspace.shared.frontmostApplication else { return }
        let screens = NSScreen.screens.map(\.frame), top = screens.first?.maxY ?? 0
        if let w = NSApp.keyWindow {                              // one of Pocket Pet's own boxes: no need to ask anybody
            guard let v = w.firstResponder as? NSTextView else { return done(.none) }
            let r = w.convertToScreen(v.convert(v.visibleRect, to: nil))
            return done(r.height < Self.tall ? .box(r, line: nil) : .none)
        }
        let pid = app.processIdentifier, bundle = app.bundleURL
        guard pid != getpid() else { return done(.none) }
        asking = true
        queue.async { [self] in
            let answer = look(pid, bundle, pets, screens, top)
            DispatchQueue.main.async { self.asking = false; done(answer) }
        }
    }

    /// Taller than this it's a whole document rather than a box: then only the line you're on counts.
    private static let tall: CGFloat = 260

    private func look(_ pid: pid_t, _ bundle: URL?, _ pets: [CGRect], _ screens: [CGRect], _ top: CGFloat) -> Answer {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        func flip(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height) }
        if let w = Self.element(app, kAXFocusedWindowAttribute), let f = Self.frame(w).map(flip), !pets.contains(where: f.intersects) { return .noPetsThere }
        var field = Self.element(app, kAXFocusedUIElementAttribute)
        if field == nil || !Self.isText(field!) {
            // browsers and apps made of web pages only say what's on the page once somebody asks
            wake(app, pid, bundle)
            field = Self.element(app, kAXFocusedUIElementAttribute)
        }
        guard let field, Self.isText(field), let whole = Self.frame(field).map(flip) else { return .none }
        // (a field in a page that scrolls can reach far outside its window)
        guard let screen = screens.max(by: { Self.area($0.intersection(whole)) < Self.area($1.intersection(whole)) }) else { return .none }
        let seen = whole.intersection(screen)
        guard !seen.isNull, seen.width > 8, seen.height > 6 else { return .none }
        // the words you're typing: some room before the text cursor, and some after it for what's coming
        var line: CGRect?
        if let c = Self.caret(field).map(flip), seen.intersects(c.insetBy(dx: -2, dy: -2)) {
            let left = max(seen.minX, c.minX - 260), right = min(seen.maxX, c.maxX + 120)
            if right > left { line = CGRect(x: left, y: c.minY - 4, width: right - left, height: c.height + 8) }
        }
        if whole.height <= Self.tall { return .box(seen, line: line) }
        return line.map { .box($0, line: $0) } ?? .none
    }

    private func wake(_ app: AXUIElement, _ pid: pid_t, _ bundle: URL?) {
        // Chrome and its relatives: asking what the app is, is enough
        _ = Self.value(app, kAXRoleAttribute)
        // Electron apps (Discord, Slack, Claude...) have a switch for it. Code editors take it for a screen reader and
        // change how they work, so they're left alone.
        guard let bundle, asked.insert(pid).inserted else { return }
        let files = FileManager.default
        guard files.fileExists(atPath: bundle.appendingPathComponent("Contents/Frameworks/Electron Framework.framework").path),
              !files.fileExists(atPath: bundle.appendingPathComponent("Contents/Resources/app/product.json").path) else { return }
        AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    }

    private static func area(_ r: CGRect) -> CGFloat { r.isNull ? 0 : r.width * r.height }

    private static func value(_ e: AXUIElement, _ a: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil
    }

    private static func element(_ e: AXUIElement, _ a: String) -> AXUIElement? {
        guard let v = value(e, a), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        let found = v as! AXUIElement
        AXUIElementSetMessagingTimeout(found, 0.25)
        return found
    }

    private static func isText(_ e: AXUIElement) -> Bool {
        guard let role = value(e, kAXRoleAttribute) as? String else { return false }
        return [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role)
    }

    private static func frame(_ e: AXUIElement) -> CGRect? {
        guard let p = value(e, kAXPositionAttribute), CFGetTypeID(p) == AXValueGetTypeID(),
              let s = value(e, kAXSizeAttribute), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var at = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &at), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: at, size: size)
    }

    /// Where the text cursor is: its own place if the app says, else the end of the letter before it.
    private static func caret(_ e: AXUIElement) -> CGRect? {
        var range = CFRange()
        guard let v = value(e, kAXSelectedTextRangeAttribute), CFGetTypeID(v) == AXValueGetTypeID(),
              AXValueGetValue(v as! AXValue, .cfRange, &range) else { return nil }
        func bounds(_ at: Int, _ length: Int) -> CGRect? {
            var r = CFRange(location: at, length: length), out: CFTypeRef?, box = CGRect.zero
            guard let ask = AXValueCreate(.cfRange, &r),
                  AXUIElementCopyParameterizedAttributeValue(e, kAXBoundsForRangeParameterizedAttribute as CFString, ask, &out) == .success,
                  let o = out, CFGetTypeID(o) == AXValueGetTypeID(), AXValueGetValue(o as! AXValue, .cgRect, &box),
                  box.height > 4, box.height < 90 else { return nil }
            return box
        }
        let end = range.location + range.length
        if let c = bounds(end, 0) { return c }
        guard end > 0, let c = bounds(end - 1, 1) else { return nil }
        return CGRect(x: c.maxX, y: c.minY, width: 0, height: c.height)
    }
}

// MARK: - The pets

/// The box you're typing in, for as long as it matters.
struct TypingBox {
    var frame: CGRect?
    /// The part of it around the text cursor, if the app says where that is.
    var line: CGRect?
    var nextLook = 0.0
    /// How long after your last key it still counts: you're reading it over, or thinking what to write next.
    static let lingers = 8.0
}

extension World {
    /// Called with every check of the keyboard: finds the box while you type, and forgets it a little after you stop.
    func followTypingBox(_ finder: TypingBoxFinder, keys: Int) {
        if typing.frame != nil && t - lastKeyT > TypingBox.lingers { typing = TypingBox() }
        guard trusted, !hidden, keys >= 2, t - lastKeyT < 1, t >= typing.nextLook else { return }
        typing.nextLook = t + 0.8
        finder.find(pets: pets.compactMap { $0.hitRectScreen() }) { [weak self] answer in
            guard let self else { return }
            switch answer {
            case .box(let r, let line): self.typing.frame = r; self.typing.line = line
            case .none: self.typing.frame = nil; self.typing.line = nil
            case .noPetsThere: break
            }
        }
    }

    var typingBox: CGRect? { typing.frame }
}

extension Pet {
    /// How far it reaches along the track either way, and how tall it stands, right now.
    private var room: (half: CGFloat, height: CGFloat) {
        guard let r = hitRectScreen() else { return (max(bodyHalf, noseReach), 24 * s) }
        let flat = edge == 0 || edge == 2
        return (max(noseReach, (flat ? r.width : r.height) / 2), max(24 * s, flat ? r.height : r.width))
    }

    /// The stretches of the track where it would be in front of `box`: how far along from here, and how far to stay off.
    func boxAlong(_ box: CGRect) -> [(at: CGFloat, need: CGFloat)] {
        let a = area(), (half, height) = room, gap = half + 6 * world.scale
        guard a.intersects(box) else { return [] }
        guard wallMode else {
            return box.minY < y + height && box.maxY > y ? [(box.midX - x, box.width / 2 + gap)] : []
        }
        let (R, L) = perimeter(a)
        guard L > 0 else { return [] }
        var out: [(at: CGFloat, need: CGFloat)] = []
        func add(_ q: CGFloat, _ length: CGFloat) { out.append((trackDelta(q), length / 2 + gap)) }
        if box.minY < a.minY + height { add(box.midX - R.minX, box.width) }
        if box.maxX > a.maxX - height { add(R.width + box.midY - R.minY, box.height) }
        if box.maxY > a.maxY - height { add(R.width + R.height + R.maxX - box.midX, box.width) }
        if box.minX < a.minX + height { add(2 * R.width + R.height + R.maxY - box.midY, box.height) }
        return out
    }

    /// The same for its seat at a video, which goes by where it is across the screen.
    func boxSeat() -> [(at: CGFloat, need: CGFloat)] {
        guard let box = world.typingBox, area().intersects(box) else { return [] }
        let a = area(), (half, height) = room
        guard ceilingMode ? box.maxY > a.maxY - height : box.minY < a.minY + height else { return [] }
        return [(box.midX, box.width / 2 + half + 6 * world.scale)]
    }

    /// In front of what you're typing (just touching the edge of the box doesn't count).
    var blocksTyping: Bool {
        guard let box = world.typingBox, let r = hitRectScreen() else { return false }
        return r.insetBy(dx: world.scale, dy: world.scale).intersects(box)
    }

    /// In front of the box you're typing in: over it goes to the nearest free spot beside it, and carries on there with
    /// what it was doing (a sleeping one gets up for it, eyes half shut). One that's staying put goes back to its place
    /// afterwards. True while it's on its way.
    func leaveTypingBox(_ dt: Double) -> Bool {
        if !inPlace || mode == .held { boxHome = nil }
        if leavingBox {
            guard let g = shuffleTo, !inAir, !(goingHome && world.typingBox != nil) else { shuffleTo = nil; leavingBox = false; return false }
            if !go(g, speed: family == .turtle ? 90 : 150, dt, run: family != .turtle) { return true }
            shuffleTo = nil; leavingBox = false
            if goingHome { boxHome = nil }
            nextRoomCheck = t + 4                     // squeezed in next to another pet: no shuffling back and forth
            return false
        }
        guard world.typingBox != nil || boxHome != nil, t >= nextBoxCheck, !inAir, !following, grounded, riding == nil, shuffleTo == nil else { return false }
        if mode == .social, blockingFor > 0.8 { endSocial(); return false }              // the game can wait
        let able: Set<Mode> = [.idle, .typing, .listening, .watching, .study, .yawning, .sleeping, .catnap, .waking, .vocal, .petted, .beg, .tired]
        guard able.contains(mode), !(mode == .idle && act == .peek) else { return false }
        guard let box = world.typingBox else {
            guard let home = boxHome else { return false }                                // you're done: back to its place
            goingHome = stepOff(trackDelta(wallMode ? perimeterP(nearX: home.x, y: home.y) : home.x))
            if !goingHome { boxHome = nil }
            return goingHome
        }
        guard !(mode == .watching && world.videoFrame != nil && !inPlace),                // (it has a seat, and picks another by itself)
              blocksTyping else { return false }
        // beside the other pets if there's room, else clear of the words you're typing at least; a crowded screen is
        // still better than a covered box
        let there = boxAlong(box), words = world.typing.line.map { boxAlong($0) }, pets = petsAlong()
        let step = freeStep(0, taken: there + pets) ?? words.flatMap { freeStep(0, taken: $0 + pets) }
            ?? freeStep(0, taken: there) ?? words.flatMap { freeStep(0, taken: $0) }
        cornered = step == nil
        if let step, abs(step) > 3 {
            goingHome = false
            if inPlace && boxHome == nil { boxHome = CGPoint(x: x, y: y) }
            return stepOff(step)
        }
        nextBoxCheck = t + 0.5
        return false
    }

    private func stepOff(_ step: CGFloat) -> Bool {
        guard abs(step) > 3 else { return false }
        shuffleTo = (wallMode ? p : x) + step
        leavingBox = true
        if mode == .idle && stillness < 2 { act = isBird ? .stand : .sit; actT = 0; actDur = rnd(2, 4) }
        return true
    }

    /// The last resort, for a pet with nowhere to go (or in a box you put out yourself): it fades while you're typing.
    func letTypingShow(_ dt: Double) {
        let blocking = world.typingBox != nil && !moving && !boxed && blocksTyping           // (the meeting box moves over by itself)
        guard blocking || seeThrough > 0 || blockingFor > 0 || cornered else { return }
        if blocking { blockingFor += dt } else { blockingFor = 0; if !moving { cornered = false } }
        // sat in front of your call: it heads off, unless you picked what its box says
        let ownBox = mode == .call && callAct.sign == .leaving
        if mode == .call && !ownBox && blockingFor > 0.8 && !callAct.ending { callMoved() }
        let goal = blocking && (cornered && mode != .held || ownBox) && blockingFor > 0.8 && t - world.lastKeyT < 2.5 ? 1.0 : 0
        guard seeThrough != goal else { return }
        seeThrough = goal > seeThrough ? min(goal, seeThrough + dt * 4) : max(goal, seeThrough - dt * 4)
        if !arriving { panel.alphaValue = 1 - 0.75 * CGFloat(seeThrough) }
    }
}
