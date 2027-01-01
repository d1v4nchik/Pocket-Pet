// The pet: its body, brain, drawing and how it reacts to the mouse.

import Cocoa

enum Mode {
    case fly, glide, drift, landing, dizzy, held,
         idle, walk, typing, watching, listening, yawning, sleeping, waking, catnap,
         eating, refusing, ball, tired, butterfly, vocal, angry, petted, beg, zoomies, hunt, agenda,
         social,                                 // doing something with another pet (Social.swift)
         cheer,                                  // your call's over: hooray (Calls.swift)
         party,                                  // New Year's Eve: the countdown and the cheer (Countdown.swift)
         snow,                                   // playing in the snow the giraffe's cloud left (Snow.swift)
         study                                   // study mode: reading a book (thinking hard now and then, dozing off)
}
enum IdleAct { case stand, look, preen, peck, sit, vocal, yawn, flap, hop, gaze, lie, groom, stretch, beg,
                rear,       // a red panda standing up on its hind legs for a look around
                hide,       // a turtle pulling into its shell for a moment
                press,      // facing you, a paw pressed against the screen (click it for a high five)
                pose,       // the fox: sitting facing you, tail curled up beside it, like its picture
                peek,       // the fox: leaning out from behind the side of the screen (FoxPeek.swift)
                knead,      // a cat treading with its front paws, one then the other
                mousing,    // the fox: listens for something in the grass, then pounces up and down onto it
                shakeOff,   // a whole-body shake, like coming out of the water
                pump,       // the goose: head pumping down and up on its long neck
                graze,      // the sheep: head down, nibbling
                cud,        // the sheep and the giraffe: lying down chewing the cud
                browse,     // the giraffe: neck stretched right up, nibbling leaves
                boop,       // the giraffe: reaching over to bump your cursor with its nose
                scratch,    // the parrot: a foot up to scratch its head
                wing,       // the bat: stretching out one wing, then the other
                nod,        // the tortoise: slow head bobs
                chafe,      // the shark: wriggling its belly on the ground, scratching an itch
                gape,       // the shark: opening and shutting its jaws to settle them
                habit,      // its own little habit (Habits.swift)
                drowsy }    // New Year's Eve: fighting to stay awake (NewYearMoments.swift)
enum FlyGoal { case wander, land }

/// Things a pet has to be on the floor for.
private let edgeAngle: [CGFloat] = [0, -.pi / 2, .pi, .pi / 2]

private let groundModes: Set<Mode> = [.typing, .watching, .listening, .yawning, .sleeping, .waking, .catnap,
                                      .tired, .beg, .zoomies, .hunt, .walk, .refusing, .agenda, .social, .study, .party, .cheer, .snow]

struct PetRecord: Codable {
    var id: String
    var species: Species
    var name: String
    var outfit: Outfit
    var fullness: Double
    var happiness: Double
    var energy: Double
    var x: Double
}

/// Shows the pet as a tiny bitmap that the graphics card scales up with hard pixel edges,
/// instead of repainting a Retina-size window on the CPU for every frame.
final class PetView: NSView {
    weak var pet: Pet?
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.magnificationFilter = .nearest
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { showPicture() }

    /// Straight onto the layer: going through needsDisplay makes macOS walk through the whole window for every frame.
    func showPicture() {
        guard let layer, let shown = pet?.picture() else { return }
        if layer.contentsRect != shown.part { layer.contentsRect = shown.part }
        layer.contents = shown.image
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { pet?.mouseDown() }
    override func mouseDragged(with event: NSEvent) { pet?.mouseDragged() }
    override func mouseUp(with event: NSEvent) { pet?.mouseUp(clicks: event.clickCount) }
    override func rightMouseDown(with event: NSEvent) {
        guard let pet else { return }
        pet.world.showPopover(for: pet)
    }
}

/// Speech bubbles live in their own little window so they never get cut off.
final class BubbleWindow {
    let panel = Panel(size: CGSize(width: 10, height: 10))
    private let view = BubbleView()
    private var shown: ([String], CGPoint, Bool)?

    init() {
        panel.contentView = view
        panel.ignoresMouseEvents = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
    }

    func show(_ lines: [String], tip: CGPoint, below: Bool, px: CGFloat) {
        let key = (lines, CGPoint(x: tip.x.rounded(), y: tip.y.rounded()), below)
        if let s = shown, s.0 == key.0, s.1 == key.1, s.2 == key.2 { return }
        shown = key
        let sz = bubbleSize(lines, px: px)
        let tail = 3 * px
        let screen = NSScreen.screens.first { $0.frame.contains(tip) } ?? NSScreen.main
        let vf = screen?.visibleFrame ?? .zero
        let w = sz.width, h = sz.height + tail
        let ox = clamp(tip.x - w / 2, vf.minX + 2, max(vf.minX + 2, vf.maxX - w - 2))
        let oy = clamp(below ? tip.y - h : tip.y, vf.minY + 2, max(vf.minY + 2, vf.maxY - h - 2))
        panel.setFrame(NSRect(x: ox.rounded(), y: oy.rounded(), width: w, height: h), display: false)
        view.frame = NSRect(x: 0, y: 0, width: w, height: h)
        view.lines = lines
        view.tipX = tip.x - ox.rounded()
        view.below = below
        view.px = px
        view.needsDisplay = true
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    func hide() {
        guard shown != nil else { return }
        shown = nil
        panel.orderOut(nil)
    }
}

final class BubbleView: NSView {
    var lines: [String] = []
    var tipX: CGFloat = 0
    var below = false
    var px: CGFloat = 2
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, !lines.isEmpty else { return }
        ctx.setShouldAntialias(false)
        drawBubble(ctx, lines, bx: 0, by: below ? 3 * px : 0, tipX: tipX, px: px, tailUp: below)
    }
}

final class Pet {
    unowned let world: World
    let id: String
    var species: Species { didSet { palette = makePalette(species.colors) } }
    var name: String
    var outfit: Outfit
    var palette: [CGColor] { didSet { inks = []; recent = Recent(); older = Recent() } }
    var fullness: Double, happiness: Double, energy: Double

    let cw = canvasW, cx = canvasW / 2
    /// Rows in its picture: always the same, but the giraffe's gets taller while its neck is stretched.
    var chh: Int { canvasH + tall }
    var g: Int { chh - 2 }
    /// Points per pixel: the rat is drawn smaller than the others, so it's a little thing next to a cat or a dog.
    var s: CGFloat { world.scale * species.bodySize }
    var t: Double { stoppedAt ?? world.t }
    /// While it's drawn with a menu or card open: the moment it stopped, so its dance, tail and blinks stop too.
    private var stoppedAt: Double?
    /// Each pet runs its little loops (tail swish, wing beats, bobs, dances) on its own clock, a few bars ahead or
    /// behind the others (whole beats, so dances stay on the beat), and some bob at half time: no lockstep.
    let danceShift = Double(Int.random(in: 0..<96)) * 0.42
    let halfTimeBob = Bool.random()
    private var mt: Double { t + danceShift }
    var panel: Panel!
    var view: PetView!
    let bubble = BubbleWindow()
    var side: CGFloat = 0

    // body: (x, y) is where the pet touches the floor/wall/ceiling, in screen points
    var x: CGFloat, y: CGFloat = 0
    var p: CGFloat = 0              // position around the screen edge (zero gravity)
    var edge = 0                    // 0 floor, 1 right wall, 2 ceiling, 3 left wall
    var vx: CGFloat = 0, vy: CGFloat = 0
    var hopY: CGFloat = 0, hopV: CGFloat = 0, leapV: CGFloat = 0
    private var hopTop: CGFloat = 0, crouched = 0.0, landedFrom: CGFloat = 0
    var landedAt = -1.0
    var facing = 1, turnAt = -10.0
    var apexY: CGFloat = 0
    var inAir = false               // birds flying
    var umbrella = false
    var snowing = SnowPlay()        // what it's up to in the snow (Snow.swift)
    var floating: Floater?          // what it's coming down with, if it isn't the usual (FloatDown.swift)
    var floated = false             // the shark's trail or the giraffe's cloud (FloatShow.swift), once for each way down
    var floatShow: FloatShow?
    // the sheep hopping down like a goat down a cliff: zigzagging from ledge to ledge, a little stop on each one
    var perchUntil = -1.0, ledgeY: CGFloat = 0, onLedge = false
    /// Puff hopping down: the little clouds it lands on (where the next one forms, when it touched down on the
    /// current one, and the ones it has left that are drifting away in puffs)
    var cloudX: CGFloat = 0, cloudLandT = -10.0, cloudsLeft: [(x: CGFloat, y: CGFloat, t0: Double)] = []
    var grass: [GrassPatch] = []    // Puff's, while it grazes (Grass.swift)
    var moving = false, running = false, walkT = 0.0, flapT = 0.0

    // brain
    var mode: Mode = .glide, modeT = 0.0
    var act: IdleAct = .stand, actT = 0.0, actDur = 2.0
    var habitNo = Int.random(in: 0...1)              // which of its habits it did last (or is doing)
    var nextHabit = rnd(20, 90)                      // when it may next do its own little habit (Habits.swift)
    var habitSeen: HabitLeft?, habitLeft: HabitLeft?         // how it was last drawn, and what a cut-off one leaves to clear up
    var walkTarget: CGFloat = 0
    var flyGoal: FlyGoal = .land, afterLand: Mode?, flyTarget: CGPoint?, nextFlyPick = 0.0
    var nextBlink = 2.0, blinkUntil = 0.0, blushUntil = 0.0
    var greeted = false
    var forcedNap = false, sleptAt = 0.0, napEnd = 0.0
    var napUntil = Double.infinity       // a nap from the menu: until then (forever = until you wake it)
    var scaredUntil = 0.0                // jolted awake by music: crouches and trembles until then
    // Several pets: walking over to a friend (to say hi, or to nap next to it), and when to think about it next
    // off the text box you're typing in (TypingBox.swift), and how faded it is when it can't get off it (0: not at all)
    var leavingBox = false, nextBoxCheck = 0.0, blockingFor = 0.0, seeThrough = 0.0, cornered = false
    var goingHome = false
    var boxHome: CGPoint?             // staying put, it stepped off the box for a moment: where it goes back to
    var shuffleTo: CGFloat?, nextRoomCheck = 0.0      // stepping aside for another pet while it types, listens...
    var chasing = false                               // running after the butterfly or ball, until it's caught up
    var nextShift = 0.0                               // under the butterfly: when it may next shift over from another pet
    var watchingSince = 0.0
    weak var visiting: Pet?
    var napWithFriend = false, nextSocial = 0.0
    // A moment with a friend (Social.swift): what it's doing, with whom, where it's heading; the pet that walked over
    // also runs the scene for both
    var social = Social.greet, socialT = 0.0, wiggling = false, swatOffset = 0.0
    weak var pal: Pet?
    /// Its name above it, when name tags are on (each pet has its own).
    let nameTag: FloatingCard = { let c = FloatingCard(); c.clickThrough = true; return c }()
    var tagShows = ""
    var socialGoal: CGFloat?, socialSpeed: CGFloat = 36, socialRun = false
    var game: Game?, stage = 0, stageT = 0.0, stageLen = 0.0, gameT = 0.0, lastDT = 0.0, legs = 0, rounds = 1, plot = 0
    var seated = false, popT = 0.0, munchAt = 0.0           // (munchAt: resting between bites until then)
    var cheerWait = 0.0, cheerSays = false
    // the tortoise's balloons: when each one pops (never, until it does), whether you've popped them all and it's falling,
    // from high enough to come down like a comet, and a click that went into popping one
    var popAt: [Double] = [], tumbling = false, comet = false, poppedOne = false
    var burning = 0.0                 // how far the comet's caught fire, 0 to 1
    /// Down on the floor with its balloons still to pop.
    var balloons: Bool { mode == .landing && !popAt.isEmpty }
    var partyBursts = 0               // New Year's: how many handfuls of confetti it's thrown
    // ... staying up (when it next nods off, whether it's walking to a friend for that, a yawn it's caught), and
    // watching the sky (how fast it walks to its place, Pip behind Puff and on which side)
    var nextDrowsy = 0.0, drowsyNext = false, yawnAt = 0.0
    var skyPace: CGFloat = 0, hiding = false, hideSide: CGFloat = 1
    var nextReact = 0.0, nextBeg = 90.0, nextPeck = 0.0, peckStart = -10.0
    var nextKick = 0.0, kickUntil = 0.0, kicks = 0
    var refuseFacing = 1
    weak var food: Item?
    var celebrateText = "", celebrateUntil = 0.0
    var bubbleLines: [String] = [], bubbleUntil = 0.0
    var particles: [Particle] = []
    var canvas = Canvas(canvasW, canvasH)
    var hitCells: (Int, Int, Int, Int)?
    var head = (x: 32, y: 10)
    var sharkPitch = 0.0                 // the swimming shark's nose angle, eased so it turns smoothly
    var sharkPitchAt = 0.0, sharkHeading = 0.0, sharkVeer = 0.0      // where it swims, and how fast it's turning
    var comingBack = false, backTo = CGPoint.zero                    // thrown: slowing down, then curving back to this spot
    var sharkSeenAt = -100.0             // when the swimming shark last went right past this pet
    var circling: Pet?, circleUntil = 0.0, circleA = 0.0, nextCircle = 30.0   // the shark swimming a lap round a friend
    var nextZ = 0.0, nextSweat = 0.0, nextNote = 0.0
    var zoomLeft = 0, huntPhase = 0, huntT = 0.0, agendaUntil = 0.0
    var agendaProp = Prop.calendar, drinkUntil = 0.0      // what it holds up: the calendar, or a glass of water
    var quickDrop = false
    var noticedUntil = -10.0
    var playUntil = -10.0           // playing with a toy you just gave it: typing waits a moment
    var sliding = false           // dragged along the top edge in fullscreen
    var flyUntil = 0.0                // a bat's free flight: when it heads home to hang again
    var seatLeft: Bool?               // watching a video: sitting at its bottom-left corner (or bottom-right)
    var seatOff: CGFloat = 0, seatX: CGFloat?, nextSeatCheck = 0.0      // its seat: how far from that corner, and where that is now
    var gooseRest: GooseRest?            // how the goose is resting right now
    var nextPeek = 0.0, peekT = 0.0, peekHold = 4.0, peekStep = 0, peekFrom = 1     // the fox's peek round the side of the screen
    var highFiveAt = -10.0            // paw on the glass: when you last high-fived it
    var tuck = 0.0, lastTuckT = 0.0   // the turtle: how far into its shell (0 out, 1 all the way in)
    // the rat: a quick dash (or bolting from a cat), and when it next looks round for cats
    var dashing = false, fleeing = false, nextCatCheck = 0.0
    weak var fleeFrom: Pet?
    // the rat riding on the sheep's head: whose head, how far up it is (0 on the floor, 1 on top), where it hopped from
    weak var riding: Pet?
    var rideHop = 0.0, rideStart: CGFloat = 0
    var hatPlay: HatPlay?            // the sheep: Pip shoving its hat off, and getting it back on (PuffDress.swift)
    // the scene this pair has to itself (Scenes.swift): its steps, and this pet's part in them: its back turned, hopping up
    // and down, getting on (1) or off (-1) its friend and where it sits on it; the bat: how high it hovers, how far round
    var beats: [Beat] = []
    var turnedAway = false, bouncing: CGFloat = 0, climbing = 0, perchedOn = Perch.head, rideFrom: CGFloat = 0
    var landedUp = 0.0, upFrom: CGFloat = 1           // up on its friend: for how long now, and the side it hopped up from
    var hover: CGFloat = 0, loopA = 0.0
    // the giraffe's stretchy neck (Giraffe.swift): how many rows longer than usual it is and how fast that's changing,
    // how far its head is to one side of its body, where its head is held or left hanging, whether its feet are on the
    // floor (and since when), and the extra rows its window has for all that
    var neck = 0.0, neckLean = 0.0, tall = 0
    var aloft = 0.0                 // how far its feet are above the floor while its window stands on the floor under it (cells)
    var roof = CGFloat.infinity     // the most its window may be, stood on the floor, to stay on the screen (points)
    var resized = false, arriving = false
    // booping your cursor: 0 reaching for it, 1 the boop, 2 drawing its neck back; since when, where it's aiming, how far it had to stretch
    var boopStep = 0, boopT = 0.0, boopAim = CGPoint.zero, boopNeck = 0.0, boopLean = 0.0, nextBoop = 10.0, boopTries = 0
    var dozing = false              // asleep, but only just: its head is still up
    var hang: CGPoint?, hangV = CGVector.zero, feetDown = false, feetAt = -10.0
    // study mode: 0 reading, 1 thinking very hard, 2 dozing over the book, 3 jolted awake
    var studyState = 0, studyUntil = 0.0, nextThink = 0.0, nextPage = 0.0, pageUntil = 0.0, dozeAt = 0.0
    var followUntil = 0.0             // "come here": tags along after the cursor until then (forever = until you stop it)
    var following: Bool { t < followUntil }
    /// "Stay in place": 0 moves around, 1 stays put but still grooms and looks around, 2 holds still. Following wins.
    var stillness: Int { following ? 0 : (world.together ? world.stillness : ownStillness) }
    /// This pet's own mode, when modes aren't shared between several pets.
    var ownStillness = 0, ownStudying = false
    var studying: Bool { world.together ? world.studying : ownStudying }
    var inPlace: Bool { stillness > 0 }
    /// Staying put, it types along, watches and listens only if you said so in Settings.
    func allowed(_ m: Mode) -> Bool {
        guard inPlace else { return true }
        switch m {
        case .typing: return world.stillTyping
        case .watching: return world.stillWatching
        case .listening: return world.stillMusic
        default: return true
        }
    }
    var lastStance = Stance.stand, transitionUntil = 0.0
    private var heldSince: Double?         // when it came to a complete stop for an open menu or card
    var drawnEdge = -1
    /// Holds still while any of its menus or cards is open, so they stay with it.
    var frozen: Bool { world.popoverPet === self || world.menuOpen }

    // mouse
    var downAt: CGPoint?, grab = CGPoint.zero, dragging = false
    var samples: [(Double, CGPoint)] = []
    var shake = 0, lastDir = 0
    var clicks: [Double] = []
    private var lastClick: (at: Double, pt: CGPoint)?, pendingClick: DispatchWorkItem?
    var jaw = 0.0, lastJawT = 0.0          // the giraffe: how far its jaw is down
    var strokeDist: CGFloat = 0, strokeIdle = 0.0, lastMouse = CGPoint.zero, petCooldown = 0.0
    var cursorMovedAt = -10.0, mouseInside = false

    init(world: World, record r: PetRecord) {
        self.world = world
        id = r.id
        species = r.species
        name = r.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? r.species.defaultName : r.name   // only a missing name falls back
        outfit = r.outfit
        palette = makePalette(r.species.colors)
        fullness = r.fullness; happiness = r.happiness; energy = r.energy
        x = CGFloat(r.x)
        buildWindow()
    }

    var record: PetRecord {
        PetRecord(id: id, species: species, name: name, outfit: outfit, fullness: fullness, happiness: happiness, energy: energy, x: Double(x))
    }

    var family: Family { species.family }
    /// Only goes for food when it has room for it; a full pet leaves snacks alone (they vanish after a while).
    var hungry: Bool { fullness < 85 }
    /// Its place in the line-up: 0 your main pet, then the others in the order they came along.
    var petIndex: Int { world.pets.firstIndex { $0 === self } ?? 0 }
    /// A red panda is cat-like in this app, but it twitters instead of mrrping, never purrs, and squeaks instead of shrieking.
    var mrrp: String { species.cheer }
    var purr: String { family == .cat && species != .redPanda ? "purr" : species.cheer }
    var eek: String { species == .redPanda ? "EEP!" : "EEK!" }
    var isBird: Bool { species.isBird }
    /// What a bird says when startled, picked up or told off (the shark blows a bubble).
    /// Walking the screen edges instead of the floor: zero gravity, or a fullscreen app (then only the top edge).
    /// While it plays with a friend down on the bottom edge (gravity off), it's on the floor like any other pet.
    var wallMode: Bool {
        !isBird && (!world.gravity || world.fullscreenUp || family == .bat) && !(mode == .social && (edgeWalker || family == .bat) && edge == 0)
    }
    /// Gravity off, a ground pet walks round the screen edges: it still comes down to the bottom one to meet friends.
    var edgeWalker: Bool { !isBird && family != .bat && !world.gravity && !world.fullscreenUp }
    /// Where pets meet up and play: the floor, or the bottom edge of the screen with gravity off.
    var onFloor: Bool { !wallMode || (edgeWalker && edge == 0) }
    var flyMode: Bool { isBird ? (!world.gravity || world.fullscreenUp) : batFlies }
    /// Gravity off: the bat goes on long free flights round the screen, and hangs from the top edge to rest.
    var batFlies: Bool { family == .bat && !world.gravity && !world.fullscreenUp }
    /// A fullscreen app: four-legged pets get spooked, leap to the top edge and hang out there upside down.
    /// Bats always live up there, hanging.
    var ceilingMode: Bool { !isBird && (world.fullscreenUp || family == .bat) }
    /// Its blanket (when it's on in the Closet) while it sleeps. Only lying the right way up; the bat hangs, wrapped in it.
    private(set) var bedding = Bedding()
    private var bedSpot: Bool { (family == .bat || (edge == 0 && onFloor)) && riding == nil && !inAir }
    /// Waking up, it stays down until the blanket has slipped off, and only then stirs.
    private var throwingOff: Bool { mode == .waking && modeT == 0 && bedding.cloth != nil }
    private var bedPose: Blanket?         // lying under it, or about to: some sleep differently then
    private var wokeCapped = false        // it had its nightcap on when it woke

    private func stepBedding(_ dt: Double) {
        let asleep = mode == .sleeping || mode == .catnap, down = modeT >= (species == .giraffe ? 15.2 : 0.4)      // (the giraffe nods off first)
        bedding.step(dt, want: asleep && down ? outfit.cover : nil, lying: bedSpot && (asleep || throwingOff))
        if asleep && bedSpot { bedPose = bedding.cloth ?? outfit.cover } else if mode != .waking || modeT > 0.5 || !bedSpot { bedPose = nil }
    }
    var isAsleep: Bool { mode == .sleeping || mode == .yawning || mode == .catnap }
    /// On its way down (falling, drifting to an edge, flying down, or held) with a nap from the menu waiting for when it lands.
    var napPending: Bool { forcedNap && (afterLand == .yawning || afterLand == .sleeping) && (falling || inAir || mode == .held || balloons) }
    /// The nap button's view of it: asleep, or about to be as soon as it's down.
    var napping: Bool { isAsleep || napPending }
    /// Coming down with gravity on (the umbrella, the sheep's goat hops) or drifting to an edge with it off.
    var falling: Bool { mode == .glide || mode == .drift }
    var sleepThreshold: Double { world.sleepAfter <= 0 || world.partyClock.hats ? .infinity : world.sleepAfter * (energy < 25 ? 0.5 : 1) }      // 0 = never naps by itself (nor on New Year's Eve, near midnight)

    /// The dalmatian wagging to itself: three seconds of it, then a rest, not going non-stop. It eases in and out.
    var idleWag: Double {
        guard species == .dalmatian, mode == .idle, happiness > 70, act == .stand || act == .sit else { return 0 }
        let k = mt.truncatingRemainder(dividingBy: 11)
        return k < 3.2 ? min(1, k / 0.4, (3.2 - k) / 0.6) : 0
    }

    /// How often this pet needs to be redrawn right now (lower = less CPU).
    var wantsFPS: Double {
        // As few frames as each moment needs: being dragged or thrown is the only thing that gets 30.
        if mode == .held || mode == .glide || mode == .drift || (hopY > 0 && (riding == nil || rideHop < 1)) { return 30 }
        if hopV != 0 { return 30 }                        // a quick crouch for a jump
        if habitLeft != nil { return 20 }                 // a cut-off habit's cup or box sinking away: under a second
        if t - landedAt < 0.17 { return 20 }              // just landed: its legs give a little
        if climbing != 0 { return 30 }                    // half a second up onto a friend's back, or down again
        if floatShow != nil { return 30 }                 // what came down with it is still fading
        if particles.contains(where: { $0.kind == .dust }) { return 20 }       // half a second of dust
        if comingBack && inAir { return 30 }              // the shark thrown: a few seconds, till it's swum back
        if neck != 0 { return 30 }                        // the giraffe's neck easing back
        if t < scaredUntil { return 20 }                  // the trembling needs the frames
        if stillness == 2 && !inAir && !leavingBox && [.idle, .typing, .watching, .listening].contains(mode) { return 2 }     // nothing moves
        if mode == .watching && moving { return 30 }      // the quick dash to its seat: smooth, and only for a second
        if balloons { return 20 }                         // popping: two seconds of it
        if mode == .social && running { return 30 }       // a chase: a few seconds of it, and it's fast
        if mode == .cheer { return 30 }
        if inAir || running { return family == .bat && inAir ? 30 : 20 }      // a bat's quick wing beats need more frames
        if moving { return 15 }                           // its pixels are 4 pt wide, so walking looks the same at 15
        if bedding.moving && !frozen { return 24 }        // its blanket coming down or slipping off: a second or so
        switch mode {
        case .party: return world.partyClock.cheering ? 15 : 6
        case .snow: return [.look, .watch, .tuck, .sniff].contains(snowing.move) ? 8 : 15
        case .sleeping, .catnap: return 4                // drifting Zzz read fine at 4
        case .study: return studyState == 1 ? 12 : (studyState == 2 ? 4 : (t < pageUntil + 0.2 ? 16 : 6))
        default: break
        }
        if mode == .watching && !inAir && sipsMovie {
            return !particles.isEmpty ? 12 : sipping > 0 && sipping < 1 ? 12 : 3         // only steam between sips
        }
        if mode == .watching && !inAir {
            // popcorn: munching and the scoop to the mouth get even frames (the mouth moves 6 times a second), the
            // still stretches in between barely any
            if snacking && t < munchAt && particles.isEmpty { return t > nextBlink - 0.5 || t < blinkUntil + 0.1 ? 10 : 2 }      // still, but for a blink
            let cyc = popT.truncatingRemainder(dividingBy: 3.4)
            return cyc < 1.0 || cyc > 1.9 ? 12 : (particles.isEmpty ? 6 : 12)
        }
        if !particles.isEmpty { return 12 }               // hearts and notes float slowly
        switch mode {
        case .idle where act == .press: return 15            // the paw on the glass is animated
        case .listening where species != .bat && dancingShow(): return 14     // its own dance has jumps in it (about 10 s in every 40)
        case .idle where act == .shakeOff: return 20         // a second of quick shaking
        case .idle where act == .peek: return peekSliding ? 20 : 8
        case .idle where act == .habit: return habitNo == 0 && (species == .siamese || species == .dalmatian || species == .bat) ? 6 : species == .sheep || (species == .shark && habitNo == 1) ? 20 : 10
        case .idle where act == .graze: return 12            // a quick tug at each tuft
        case .idle where act == .cud || act == .nod || act == .wing: return 6
        case .idle where idleWag > 0: return 16              // a wag needs the frames, or it only jitters
        case .idle, .listening, .watching, .agenda, .beg: return 8
        case .typing: return 12
        case .social where calmScene: return 10
        default: return 16
        }
    }

    /// Standing or sitting with a friend, doing nothing quicker than a lick or a blink (a wagging tail needs more).
    private var calmScene: Bool {
        guard species != .dalmatian, species != .fox, family != .bat, riding == nil else { return false }
        if social == .act { return ![.hop, .mousing, .shakeOff, .habit].contains(act) }
        return [.blink, .boop, .sniff, .listen, .peek, .groom, .groomed, .snub, .wary, .confused, .stare, .lean].contains(social)
    }

    // MARK: Window & geometry

    func buildWindow() {
        side = CGFloat(max(cw, canvasH) + 4) * s
        if panel == nil {
            panel = Panel(size: CGSize(width: side, height: side))
            view = PetView(frame: NSRect(x: 0, y: 0, width: side, height: side))
            view.pet = self
            panel.contentView = view
            panel.acceptsMouseMovedEvents = true
            if !world.hidden { panel.orderFrontRegardless() }
        } else {
            sizeWindow()
        }
        drawnEdge = -1
    }

    /// How tall the window is: as tall as it's wide, except while the giraffe's neck is stretched.
    var sideH: CGFloat { min(side + CGFloat(tall) * s, max(side, roof)) }

    func sizeWindow() {
        guard panel != nil else { return }
        panel.setFrame(NSRect(origin: windowOrigin(), size: NSSize(width: side, height: sideH)), display: false)
        view.frame = NSRect(x: 0, y: 0, width: side, height: sideH)
        resized = true
        drawnEdge = -1                       // drawn afresh at its new size
    }

    func close() {
        releaseFood()
        endFloat()
        bubble.hide()
        panel.orderOut(nil)
    }

    /// Where the feet sit inside the (square) window for the current edge.
    func anchorView() -> CGPoint {
        switch edge {
        case 1: return CGPoint(x: side - s, y: side / 2)
        case 2: return CGPoint(x: side / 2, y: s)
        case 3: return CGPoint(x: s, y: side / 2)
        default: return CGPoint(x: side / 2, y: sideH - s - CGFloat(aloft.rounded()) * s)
        }
    }

    /// Canvas cell -> point inside the window. The canvas is turned onto walls and the ceiling.
    func toView(_ cxp: Double, _ cyp: Double) -> CGPoint {
        let dx = (CGFloat(cxp) - (CGFloat(cx) + 0.5)) * s, dy = (CGFloat(cyp) - CGFloat(chh - 1)) * s
        let a = edgeAngle[edge]
        let c = cos(a).rounded(), sn = sin(a).rounded()
        let av = anchorView()
        return CGPoint(x: av.x + dx * c - dy * sn, y: av.y + dx * sn + dy * c)
    }

    func cellToScreen(_ cxp: Double, _ cyp: Double) -> CGPoint {
        let v = toView(cxp, cyp)
        return CGPoint(x: panel.frame.minX + v.x, y: panel.frame.minY + sideH - v.y)
    }

    func localX(_ lx: Int) -> Double { Double(facing > 0 ? lx : 2 * cx - lx) }
    /// How far in front of its middle its mouth is when it eats off the ground (cells).
    var mouthReach: Int { species == .giraffe ? 16 : 12 }
    func mouthPoint() -> CGPoint {
        family == .bat ? cellToScreen(Double(cx), Double(head.y + 6)) : cellToScreen(localX(cx + mouthReach), Double(chh - 6))
    }
    func centerPoint() -> CGPoint { cellToScreen(Double(cx), Double(chh - 12)) }

    func hitRectScreen() -> CGRect? {
        guard let hc = hitCells else { return nil }
        // Symmetric around the body so turning around never changes the clickable area.
        let reach = max(cx - hc.0, hc.2 - cx)
        let pts = [cellToScreen(Double(cx - reach), Double(hc.1)), cellToScreen(Double(cx + reach + 1), Double(hc.1)),
                   cellToScreen(Double(cx - reach), Double(hc.3 + 1)), cellToScreen(Double(cx + reach + 1), Double(hc.3 + 1))]
        let xs = pts.map { $0.x }, ys = pts.map { $0.y }
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }

    func windowOrigin() -> NSPoint {
        let av = anchorView(), up = upVec()
        return NSPoint(x: (x + up.dx * hopY - av.x).rounded(),
                       y: (y + up.dy * hopY - (sideH - av.y) - CGFloat(cloudRoom) * s - CGFloat(aloft - aloft.rounded()) * s).rounded())
    }

    func place() {
        let o = windowOrigin()
        if panel.frame.origin != o { panel.setFrameOrigin(o) }
    }

    func upVec() -> CGVector { [CGVector(dx: 0, dy: 1), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: -1), CGVector(dx: 1, dy: 0)][edge] }
    func fwdVec() -> CGVector { [CGVector(dx: 1, dy: 0), CGVector(dx: 0, dy: 1), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: -1)][edge] }

    func area() -> CGRect {
        let up = upVec()
        return world.area(near: CGPoint(x: x + up.dx * 10, y: y + up.dy * 10))
    }

    var margin: CGFloat { 17 * s }

    func perimeter(_ a: CGRect) -> (CGRect, CGFloat) {
        let R = a.insetBy(dx: margin, dy: margin)
        return (R, 2 * (R.width + R.height))
    }

    func placeOnPerimeter() {
        let a = area()
        let (R, L) = perimeter(a)
        guard L > 0 else { return }
        var q = p.truncatingRemainder(dividingBy: L)
        if q < 0 { q += L }
        p = q
        if q < R.width { edge = 0; x = R.minX + q; y = a.minY }
        else if q < R.width + R.height { edge = 1; x = a.maxX; y = R.minY + (q - R.width) }
        else if q < 2 * R.width + R.height { edge = 2; x = R.maxX - (q - R.width - R.height); y = a.maxY }
        else { edge = 3; x = a.minX; y = R.maxY - (q - 2 * R.width - R.height) }
    }

    func perimeterP(nearX px: CGFloat, y py: CGFloat) -> CGFloat {
        let a = area()
        let (R, _) = perimeter(a)
        let dB = abs(py - a.minY), dT = abs(a.maxY - py), dL = abs(px - a.minX), dR = abs(a.maxX - px)
        let m = min(dB, dT, dL, dR)
        if m == dB { return clamp(px, R.minX, R.maxX) - R.minX }
        if m == dR { return R.width + clamp(py, R.minY, R.maxY) - R.minY }
        if m == dT { return R.width + R.height + (R.maxX - clamp(px, R.minX, R.maxX)) }
        return 2 * R.width + R.height + (R.maxY - clamp(py, R.minY, R.maxY))
    }

    func trackDelta(_ target: CGFloat) -> CGFloat {
        guard wallMode else { return target - x }
        let L = perimeter(area()).1
        guard L > 0 else { return 0 }
        var d = (target - p).truncatingRemainder(dividingBy: L)
        if d > L / 2 { d -= L }
        if d < -L / 2 { d += L }
        return d
    }

    /// Walk along the floor (or climb around the walls) toward a track position.
    @discardableResult
    func go(_ target: CGFloat, speed: CGFloat, _ dt: Double, run: Bool = false) -> Bool {
        if inPlace && mode != .held && !leavingBox { moving = false; running = false; return true }
        let d = trackDelta(target)
        if abs(d) < 3 { return true }
        facing = d > 0 ? 1 : -1
        // over the ground at the usual pace whatever its size (a little rat just scurries along on quicker legs)
        let v = speed * world.scale / 4 * (fullness < 15 ? 0.7 : 1) * CGFloat(dt)
        if wallMode { p += CGFloat(facing) * min(abs(d), v) } else { x += CGFloat(facing) * min(abs(d), v) }
        moving = true
        running = run
        walkT += dt
        return false
    }

    func floorTarget(_ px: CGFloat, _ py: CGFloat) -> CGFloat {
        if ceilingMode { let top = topSpan(); return clamp(perimeterP(nearX: px, y: area().maxY), top.lowerBound, top.upperBound) }
        return wallMode ? perimeterP(nearX: px, y: area().minY) : px
    }

    @discardableResult
    func flyTo(_ tp: CGPoint, speed: CGFloat, _ dt: Double) -> Bool {
        let dx = tp.x - x, dy = tp.y - y
        let d = hypot(dx, dy)
        let sp = min(speed * s / 4, d * 3)
        let tvx = d > 0.1 ? dx / d * sp : 0, tvy = d > 0.1 ? dy / d * sp : 0
        let k = CGFloat(min(1, dt * 3))
        vx += (tvx - vx) * k
        vy += (tvy - vy) * k
        x += vx * CGFloat(dt)
        y += vy * CGFloat(dt)
        if abs(vx) > 8 { facing = vx > 0 ? 1 : -1 }
        flapT += dt * (vy > 20 || abs(vx) > 60 ? 1.6 : 1)
        return d < 6
    }

    /// The shark cruising: it keeps a steady speed and turns in smooth wide arcs towards where it's heading, the way a
    /// shark glides, instead of braking at each spot and darting off to the next. Returns true once it's close.
    /// Nothing here ever happens at once: thrown, it slows down like something in water (sooner past the edge of the
    /// screen), and it eases into every turn and out of it.
    @discardableResult
    func cruiseTo(_ tp: CGPoint, speed: CGFloat, turn: Double, _ dt: Double) -> Bool {
        let b = flyBounds(), cruise = speed * s / 4
        var sp = hypot(vx, vy)
        if sp > 5 { sharkHeading = atan2(Double(vy), Double(vx)) }
        var diff = atan2(Double(tp.y - y), Double(tp.x - x)) - sharkHeading
        while diff > Double.pi { diff -= 2 * Double.pi }
        while diff < -Double.pi { diff += 2 * Double.pi }
        // turning right round, it keeps going the way it started
        if abs(diff) > 2.5, abs(sharkVeer) > 0.2, (diff > 0) != (sharkVeer > 0) { diff += diff > 0 ? -2 * Double.pi : 2 * Double.pi }
        // the edge coming up: it turns a little tighter, so it stays on the screen by itself
        let soon = CGPoint(x: x + vx * 1.5, y: y + vy * 1.5)
        let most = soon.x < b.minX || soon.x > b.maxX || soon.y < b.minY || soon.y > b.maxY ? max(turn, 2.2) : turn
        sharkVeer += (clamp(diff * 2.5, -most, most) - sharkVeer) * (1 - exp(-5 * dt))
        sharkHeading += sharkVeer * dt
        let out = hypot(x - clamp(x, b.minX, b.maxX), y - clamp(y, b.minY, b.maxY))
        let pull = sp > cruise ? 2.2 + 5 * min(1, Double(out / 120)) : 1.5
        sp += (cruise - sp) * CGFloat(1 - exp(-pull * dt))
        vx = CGFloat(cos(sharkHeading)) * sp; vy = CGFloat(sin(sharkHeading)) * sp
        var mx = vx, my = vy
        if !comingBack {                                    // and the edge itself is soft: slower and slower towards it, while it turns
            mx = max((b.minX - x) * 2, min((b.maxX - x) * 2, mx)); my = max((b.minY - y) * 2, min((b.maxY - y) * 2, my))
        }
        x += mx * CGFloat(dt); y += my * CGFloat(dt)
        if abs(vx) > 5 { facing = vx > 0 ? 1 : -1 }
        flapT += dt
        return hypot(tp.x - x, tp.y - y) < 40 * s
    }

    /// Let go of the shark: where the throw will run out, and the spot on the screen it swims back to from there.
    func sharkThrown() {
        let sp = hypot(vx, vy)
        if sp <= 40 { vx = 0; vy = 0 }                    // just put down: it sets off the way it's facing
        sharkHeading = sp > 40 ? atan2(Double(vy), Double(vx)) : (facing > 0 ? 0 : Double.pi)
        sharkPitch = sharkHeading; sharkPitchAt = t; sharkVeer = 0
        circling = nil
        let end = CGPoint(x: x + vx / 2.2, y: y + vy / 2.2), b = flyBounds(near: end)
        let ahead = CGPoint(x: end.x + CGFloat(cos(sharkHeading)) * 60 * s, y: end.y + CGFloat(sin(sharkHeading)) * 60 * s)
        func back(_ v: CGFloat, _ on: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
            v < lo ? lo + (hi - lo) * 0.3 : v > hi ? hi - (hi - lo) * 0.3 : clamp(on, lo, hi)
        }
        backTo = CGPoint(x: back(end.x, ahead.x, b.minX, b.maxX), y: back(end.y, ahead.y, b.minY, b.maxY))
        comingBack = true
    }

    /// After a throw: it slows down as it would in water, curves round and swims back, then goes on with its usual
    /// swimming, or glides all the way down to the floor, slower and slower.
    func sharkReturns(_ dt: Double) {
        let b = flyBounds(), fl = world.floorY(x, y), landing = flyGoal == .land
        let across = x >= b.minX && x <= b.maxX, slow = hypot(vx, vy) < 160 * s / 4
        var to = backTo, speed: CGFloat = 120
        if landing {
            let high = max(0, y - fl)
            if across && slow {                             // down on a slant, whichever way it's going (or back, if that's the edge)
                let on = max(high * 0.5, 30 * s), way = CGFloat(facing)
                let room = way > 0 ? b.maxX - x : x - b.minX, other = way > 0 ? x - b.minX : b.maxX - x
                to = CGPoint(x: x + (room >= on || room >= other ? way : -way) * on, y: fl)
                speed = 60 + 80 * min(1, high / (15 * s))
            } else if !across { to.y = max(to.y, fl + 45 * s) }       // off the side, low down: it comes back up and over
        }
        cruiseTo(to, speed: speed, turn: 1.5, dt)
        if landing {                                        // the floor coming up: it levels off just above it
            let least = (fl - y) * 4
            if vy < least { y += (least - vy) * CGFloat(dt); vy = least; sharkVeer = 0 }
        }
        guard slow, across else { return }
        if landing { comingBack = abs(y - fl) >= 4 }
        else if b.contains(CGPoint(x: x + vx * 0.6, y: y + vy * 0.6)), y >= b.minY, y <= b.maxY {       // and not about to leave again
            comingBack = false
            flyTarget = backTo; nextFlyPick = t + rnd(2.5, 5)
        }
    }

    func flyBounds(near pt: CGPoint? = nil) -> CGRect {
        let a = pt.map { world.area(near: $0) } ?? area()
        return CGRect(x: a.minX + margin, y: a.minY + 10, width: max(1, a.width - 2 * margin), height: max(1, a.height - CGFloat(canvasH) * s - 20))
    }

    /// Turn toward a point, with a dead zone and a short cooldown so it never flickers.
    func face(toward pt: CGPoint, dead: CGFloat = 40) {
        guard t - turnAt > 0.8 else { return }
        let f = fwdVec()
        let d = (pt.x - x) * f.dx + (pt.y - y) * f.dy
        guard abs(d) > dead else { return }
        let nf = d > 0 ? 1 : -1
        if nf != facing { facing = nf; turnAt = t }
    }

    // MARK: Lifecycle

    func spawnIn() {
        let main = NSScreen.main ?? NSScreen.screens[0]
        let r = world.xRange(margin)
        if x == 0 || !r.contains(x) { x = main.visibleFrame.midX + CGFloat.random(in: -250...250) }
        x = clamp(x, r.lowerBound, r.upperBound)
        let a = world.area(near: CGPoint(x: x, y: main.frame.midY))
        y = a.maxY - CGFloat(canvasH) * s * 0.9
        apexY = y
        edge = 0
        mode = .idle
        if isBird {
            inAir = true; vy = -60
            flyGoal = flyMode ? .wander : .land
            setMode(.fly)
        } else if !wallMode {
            if species == .giraffe { neckArrive() } else { setMode(.glide) }
        } else {
            y = a.midY
            vx = CGFloat.random(in: -160...160); vy = CGFloat.random(in: -160...160)
            setMode(.drift)
        }
    }

    private struct Drawn: Equatable { var mode: Mode, act: IdleAct, facing: Int, edge: Int, inAir: Bool }
    private var lookNow: Drawn { Drawn(mode: mode, act: act, facing: facing, edge: edge, inAir: inAir) }
    private var steppedLook: Drawn?, nextStep = 0.0, owed = 0.0, steppedRate = 0.0

    /// The clock runs as fast as the liveliest pet needs; every other pet only moves on (and draws, and looks where the
    /// mouse is) as often as it needs itself. Two in a scene together keep step with each other, and anything new that
    /// happens to a pet shows right away.
    func step(_ dt: Double) {
        owed = min(0.3, owed + dt)
        let rate = max(1, wantsFPS, mode == .social ? pal?.wantsFPS ?? 0 : 0), quicker = rate > steppedRate
        let fresh = quicker || lookNow != steppedLook || edge != drawnEdge || resized || arriving || dragging
        guard fresh || t >= nextStep - dt / 2 else { return }
        update(quicker ? min(owed, max(dt, 1 / rate)) : owed)      // something quick just began: it starts from here, not from a while ago
        owed = 0; steppedLook = lookNow; steppedRate = rate
        nextStep = max(fresh ? t : nextStep, t - dt / 2) + 1 / rate
    }

    func update(_ dt: Double) {
        // with a menu or a card open it stays just as it was, asleep or sitting or mid-stretch, and carries on from there
        let live = !frozen || inAir || mode == .held || mode == .glide || mode == .drift
        if live { if !throwingOff { modeT += dt }; actT += dt }
        moving = false; running = false
        if live && t > nextBlink { blinkUntil = t + 0.12; nextBlink = t + rnd(2.5, 6) }
        if live {
            think(dt)
            physics(dt)
            stepBedding(dt)
        } else if hopY > 0 || hopV != 0, riding == nil, family != .bat { physics(dt) }      // caught mid-hop: it lands first
        if species == .giraffe { neckSettle(dt) } else if (tall != 0 || aloft != 0) && !(family == .rodent && umbrella) { neck = 0; aloft = 0; setTall(0) }
        updateParticles(dt)
        let old = canvas.px
        // (a blink, a landing or getting up is finished first, so it never stops halfway through one)
        if live || hopY > 0 || hopV != 0 || t < blinkUntil || t < transitionUntil || t - landedAt < 0.2 || !popAt.isEmpty { heldSince = nil }
        else if heldSince == nil { heldSince = t }
        stoppedAt = heldSince
        renderCanvas()
        stoppedAt = nil
        if canvas.px != old || edge != drawnEdge {
            drawnEdge = edge
            if resized { view.needsDisplay = true } else { view.showPicture() }
        }
        place()
        floatAlong(dt)
        letTypingShow(dt)
        updateMouse(dt)
        // its window just changed size: the new picture goes up right away, or the old one would flash up stretched
        if resized { resized = false; view.displayIfNeeded() }
        if arriving && (mode != .glide || modeT > 0.1) { arriving = false; panel.alphaValue = 1 }
        updateBubble()
    }

    func environmentChanged() {
        guard mode != .held else { return }
        if ceilingMode {
            guard edge != 2 || mode == .drift else { return }
            if family == .bat {
                if inAir { flyGoal = .land; return }       // mid-flight: it flies home by itself (still napping after, if it was going to)
                if mode != .drift {
                    let asleep = keepSleeping()                  // napping from the menu: it flies home and hangs there asleep
                    swoop(home: true)
                    if let m = asleep { afterLand = m }
                }
                return
            }
            // Startled by the fullscreen app: a jump, and a dash for the top edge.
            let asleep = keepSleeping()
            releaseFood()
            spawnBang()
            say([family == .cat ? eek : "WHOA!"], 1.4)
            world.synth.play(species.alarm)
            hopY = 0; hopV = 0; umbrella = false
            vx = 0; vy = 1500 * s / 4
            setMode(.drift)
            afterLand = asleep
            return
        }
        if world.gravity {
            if isBird {
                if inAir && !flyMode { flyGoal = .land }       // down it comes, still going to nap or study after if it was
                if !inAir && flyMode && (mode == .idle || mode == .walk) { takeOff() }
            } else if edge != 0 || mode == .drift {
                // back from the top edge (fullscreen ended, or gravity turned on): a quick drop, no slow umbrella float;
                // asleep from the nap button, it drops still asleep and carries on sleeping on the floor
                let asleep = keepSleeping()
                let a = area()
                x = clamp(x, a.minX + margin, a.maxX - margin)
                y = clamp(y, a.minY, a.maxY - CGFloat(canvasH) * s * 0.8)
                edge = 0
                startFalling()
                quickDrop = true
                if let m = asleep { afterLand = m }
            }
        } else {
            if isBird {
                if !inAir && !isAsleep && mode != .study { takeOff() }     // a sleeping or reading bird stays where it is for now
            } else {
                p = perimeterP(nearX: x, y: y)
                if mode == .glide { let m = afterLand; umbrella = false; setMode(.drift); afterLand = m }
            }
        }
    }

    /// Drops off the top edge into a free flight (gravity off), fluttering about for a while before it hangs up again.
    func batFlight() {
        guard !inPlace else { return }
        let a = area()
        edge = 0
        inAir = true
        y = min(y, a.maxY - 24 * s)
        vx = CGFloat(facing) * 60; vy = -120 * s / 4
        flyGoal = .wander; flyTarget = nil; afterLand = nil
        flyUntil = t + rnd(10, 28)
        world.synth.play(species.cheer)
        setMode(.fly)
    }

    func takeOff() {
        if inPlace { return }
        inAir = true
        edge = 0
        vy = 220 * s / 4
        vx = CGFloat(facing) * 40
        flyGoal = .wander
        flyTarget = nil
        afterLand = nil
        setMode(.fly)
    }

    /// What a pet napping from the menu goes back to once a fall it didn't ask for is over (nil: it isn't).
    func keepSleeping() -> Mode? {
        guard forcedNap else { return nil }
        if napPending { return afterLand }
        return isAsleep ? (mode == .yawning ? .yawning : .sleeping) : nil
    }

    func startFalling() {
        apexY = y
        hopY = 0
        if isBird {
            inAir = true; flyGoal = .land; afterLand = nil
            setMode(.fly)
        } else {
            umbrella = false
            vx = 0; vy = 0
            hang = nil
            setMode(.glide)
        }
    }

    // MARK: Brain

    func setMode(_ m: Mode) {
        if (m == .listening) != (mode == .listening) || (m == .watching) != (mode == .watching) { world.musicLog("\(name) \(mode) -> \(m)") }
        if inPlace && [.walk, .zoomies, .hunt].contains(m) {      // staying put: a calm moment instead of wandering off
            if mode != .idle { mode = .idle; modeT = 0 }
            act = [.groom, .stretch, .look, .sit].randomElement()!
            if family != .cat && family != .rodent && act == .groom { act = .look }
            actT = 0; actDur = rnd(2, 5)
            return
        }
        guard m != mode else { return }
        if mode == .cheer { hopY = 0 }
        if act == .habit { act = isBird || family == .bat ? .stand : .sit; actT = 0; actDur = 2 }       // cut off: it doesn't pick up in the middle of it later
        shuffleTo = nil; leavingBox = false; chasing = false
        let floorPlay = mode == .social && edgeWalker
        if mode == .social && family == .bat {                 // done visiting: off again, from wherever it's hovering
            y += max(hopY, 6 * s); hopY = 0; hopV = 0; hover = 0; riding = nil; rideHop = 0
            inAir = true; vx = 0; vy = 60; flyGoal = .land; afterLand = nil
        }
        if mode == .eating { releaseFood() }
        if mode == .party { leaveHiding() }
        if balloons && popAt.contains(where: { $0 > t }) { world.synth.play("pop") }        // picked up or called away: the rest go at once
        popAt = []; tumbling = false; comet = false; burning = 0
        if mode == .glide { umbrella = false; onLedge = false; ledgeY = 0 }
        if m == .waking { wokeCapped = world.isNight && (mode == .sleeping || mode == .yawning && modeT > 3) }
        // woken before it had lain down: it gets up from there, instead of lying down first
        let early = mode == .yawning && modeT < 3 && family != .bat
        let from = !early ? 0 : !isBird ? 0.45 : modeT < 1.6 ? 1 : 0.95 - 0.36 * (modeT - 1.6)
        mode = m
        modeT = m == .waking ? from : 0
        if floorPlay { p = perimeterP(nearX: x, y: y) }        // done playing on the bottom edge: back on the edge track
        switch m {
        case .waking:
            spawnBang()
            world.synth.play("yawn")
        case .watching:
            seated = false; seatLeft = nil; seatX = nil; watchingSince = t
            if !inAir { spawnBang() }          // a "!" the moment it notices, before it runs over
            nextReact = t + rnd(30, 60); munchAt = 0
        case .ball:
            kicks = 0
        case .zoomies:
            walkTarget = farTarget()
        case .hunt:
            huntPhase = 0; huntT = 0
        case .study:
            moving = false
            studyState = 0; nextThink = t + rnd(20, 50); nextPage = t + rnd(4, 9); dozeAt = t + rnd(240, 600)
        case .catnap:
            nextZ = t + 1
        case .sleeping:
            sleptAt = t; nextZ = t + 0.4
        case .listening:
            nextNote = t + 0.3
        default:
            break
        }
    }

    func releaseFood() {
        if let f = food, f.claim === self { f.claim = nil }
        food = nil
    }

    func say(_ lines: [String], _ dur: Double) {
        bubbleLines = lines.map(sanitize).filter { !$0.isEmpty }
        bubbleUntil = t + dur
    }

    /// Starts a mode, landing or climbing down first if the pet needs the floor for it.
    @discardableResult
    func begin(_ m: Mode) -> Bool {
        if inAir && (groundModes.contains(m) || (m == .eating && world.gravity)) {
            flyGoal = .land
            afterLand = m
            if mode != .fly { setMode(.fly) }
            return true
        }
        // still coming down (or in your hand): it does it once it's down, instead of switching mid-air, which made it
        // start falling all over again and forget what it was asked
        if (falling || mode == .held) && (groundModes.contains(m) || m == .eating) {
            afterLand = m
            return true
        }
        setMode(m)
        return true
    }

    /// High-priority reasons to stop whatever ambient thing the pet is doing.
    /// `finishing`: in the middle of a little habit, which your typing and its own bedtime can wait for.
    func ambientInterrupt(skipMusic: Bool = false, finishing: Bool = false) -> Bool {
        let w = world
        if !finishing && w.typingNow && allowed(.typing) { return begin(.typing) }
        if w.videoPlaying && allowed(.watching) { return begin(.watching) }
        if hungry, let f = w.items.first(where: { $0.isFood && !$0.gone && $0.claim == nil && !$0.refusedBy && reachable($0) }) {
            f.claim = self
            food = f
            spawnBang()
            return begin(.eating)
        }
        if family != .bat, w.items.contains(where: { $0.isBall && !$0.gone && reachable($0) }) { return begin(.ball) }
        // staying put, it still watches and paws at a butterfly right there; holding completely still, it doesn't
        if stillness < 2, w.items.contains(where: { $0.kind == .butterfly && !$0.leaving && !$0.gone }) {
            spawnBang()
            return begin(.butterfly)
        }
        if !skipMusic && !following && w.musicPlaying && allowed(.listening) && w.idleSecs < max(sleepThreshold * 3, 600) { return begin(.listening) }
        if !finishing && w.idleSecs > sleepThreshold { return begin(.yawning) }
        return false
    }

    /// Staying put: only things that land right next to it.
    func reachable(_ it: Item) -> Bool { !inPlace || abs(it.x - x) < 60 * s / 4 }

    func think(_ dt: Double) {
        if t < scaredUntil && mode != .held { moving = false; return }     // too frightened to do anything else yet
        if world.partyClock.left < 15 && party(dt) { return }
        if world.snow.on { if snowTime(dt) { return } } else if mode == .snow || snowing.cap > 0 { snowing.cap = 0; if mode == .snow { greetOrIdle() } }
        if mode == .cheer { cheerThink(dt); return }
        if following { follow() }
        if inPlace && leaveTypingBox(dt) { return }
        // "completely still": one calm pose (it still blinks) until you switch it off, put it to sleep or pick it up;
        // typing along, watching and listening still happen in place if Settings allows them
        let busy: Set<Mode> = [.held, .glide, .drift, .landing, .dizzy, .sleeping, .yawning, .catnap, .waking, .agenda, .study]
        let reacting = [.typing, .watching, .listening].contains(mode) && allowed(mode)
        if stillness == 2 { hopV = 0; hopY = 0 }                  // no hops either
        if stillness == 2 && !inAir && !busy.contains(mode) && !reacting {
            if world.typingNow && allowed(.typing) { begin(.typing); return }
            if world.videoPlaying && allowed(.watching) { begin(.watching); return }
            if world.musicPlaying && allowed(.listening) { begin(.listening); return }
            if mode != .idle { mode = .idle; modeT = 0 }
            act = isBird ? .stand : .sit; actT = 0; actDur = 1e9
            moving = false
            return
        }
        // pressed while on the move: stop and look at you right away (the click's answer follows a beat later)
        if t < noticedUntil && !inAir && [.walk, .zoomies, .hunt, .ball, .butterfly].contains(mode) {
            moving = false
            face(toward: NSEvent.mouseLocation, dead: 10)
            return
        }
        // food and toys get noticed even mid-typing or mid-movie
        if !inAir && [.typing, .watching, .listening].contains(mode) {
            if hungry, let f = world.items.first(where: { $0.isFood && !$0.gone && $0.claim == nil && !$0.refusedBy && reachable($0) }) {
                f.claim = self; food = f; spawnBang(); begin(.eating); return
            }
            if world.items.contains(where: { $0.isBall && !$0.gone && reachable($0) }) { playUntil = t + 10; spawnBang(); begin(.ball); return }
        }
        // notice typing and videos whatever it's busy with, except moments it can't stop (held, falling, landing, eating)
        // study mode: a snack still gets eaten (then straight back to the book); toys, typing and videos don't pull it away
        if studying && mode == .study && !inAir && hungry,
           let f = world.items.first(where: { $0.isFood && !$0.gone && $0.claim == nil && !$0.refusedBy && reachable($0) }) {
            f.claim = self; food = f; spawnBang(); begin(.eating); return
        }
        if studying && !inAir && ![.held, .glide, .drift, .landing, .dizzy, .study, .eating, .refusing].contains(mode) && !forcedNap {
            begin(.study); return
        }
        let cannot: Set<Mode> = [.held, .glide, .drift, .landing, .dizzy, .eating, .typing, .watching, .waking, .study,
                                 .sleeping, .yawning, .catnap, .agenda]
        if !inAir && !cannot.contains(mode) && !(mode == .ball && t < playUntil) {
            if world.typingNow && allowed(.typing) && !(mode == .idle && act == .habit) { begin(.typing); return }      // (a habit it finishes first)
            if world.videoPlaying && mode != .listening && allowed(.watching) { begin(.watching); return }
            // music that's just started is answered at once, not once a little routine (begging, a yowl, zoomies) ends
            if world.musicPlaying && world.musicStartedAt > t - modeT && !following && allowed(.listening),
               [.beg, .vocal, .zoomies, .hunt, .tired, .butterfly].contains(mode) {
                begin(.listening); return
            }
        }
        if ratWatch() { return }
        if !inPlace && leaveTypingBox(dt) { return }
        if settleApart(dt) { return }
        switch mode {
        case .held: if species == .giraffe { neckHeld(dt) }
        case .fly: flyThink(dt)
        case .glide: glideThink(dt)
        case .drift: driftThink(dt)
        case .landing:
            if balloons {
                if popAt.contains(where: { t >= $0 && t - dt < $0 }) { world.synth.play("pop") }
                if t > (popAt.max() ?? 0) + balloonFade { greetOrIdle() }
            } else if modeT > 0.35 { greetOrIdle() }
        case .dizzy: if modeT > 2.6 { say(["WOAH..."], 1.6); greetOrIdle() }
        case .idle: idleThink(dt)
        case .walk:
            if ambientInterrupt() { return }
            if !following && !fleeing {
                let stop = clearOfPlay(walkTarget)             // not through the middle of two pets playing
                if stop != walkTarget { walkTarget = stop; visiting = nil; napWithFriend = false; dashing = false }
            }
            let pace: CGFloat = following ? [0.6, 1, 1.9][max(0, min(2, world.followSpeed))] : 1
            let ratPace: CGFloat = fleeing ? 230 : dashing ? 120 : 62                    // a rat scurries, and bolts when scared
            if go(walkTarget, speed: (isBird ? 55 : family == .dog ? 50 : family == .turtle ? 15 : family == .rodent ? ratPace : 42) * pace, dt,
                  run: (running && family != .turtle) || (family == .rodent && (dashing || fleeing))) {
                dashing = false
                if fleeing {                     // got away: a moment hunched and shaking, then up on its hind legs to check
                    fleeing = false
                    scaredUntil = t + rnd(1.2, 2)
                    setMode(.idle); act = .rear; actT = 0; actDur = rnd(2, 3.5)
                    if let c = fleeFrom { facing = c.x > x ? 1 : -1 }
                    fleeFrom = nil
                    return
                }
                if let friend = visiting, abs(friend.x - x) < 60 * s, abs(friend.y - y) < 40 {         // got to the friend it was visiting
                    visiting = nil
                    if napWithFriend { napWithFriend = false; face(toward: CGPoint(x: friend.x, y: friend.y), dead: 0); begin(.yawning) }
                    else { meet(friend) }
                    return
                }
                visiting = nil
                if drowsyNext { getDrowsy(); return }
                setMode(.idle); act = .stand; actT = 0; actDur = rnd(1.5, 4)
            }
        case .typing:
            if !world.typingRecently {
                setMode(.idle)
                act = isBird ? .stand : .sit; actT = 0; actDur = rnd(2, 4)
            }
        case .watching: watchThink(dt)
        case .party, .cheer, .snow: break                         // (looked after above)
        case .listening: listenThink(dt)
        case .yawning:
            if startledByMusic() { return }
            if !forcedNap && world.idleSecs < 0.8 && modeT > 0.3 {
                spawn(.question, Double(head.x), Double(head.y) - 3, vy: -2, life: 1)
                setMode(.idle)
                return
            }
            if modeT > 3.8 { setMode(.sleeping) }
        case .sleeping:
            if t > nextZ { nextZ = t + rnd(1.0, 1.6); spawnZ() }
            if startledByMusic() { return }
            if forcedNap {
                if t > napUntil { forcedNap = false; setMode(.waking) }
            } else if world.idleSecs < 0.8 || (world.videoPlaying && modeT > 2) {
                setMode(.waking)
            }
        case .catnap:
            if t > nextZ { nextZ = t + rnd(1.2, 1.8); spawnZ() }
            if startledByMusic() { return }
            if t > napEnd || world.typingNow || world.videoPlaying || world.items.contains(where: { !$0.gone && $0.kind != .butterfly }) {
                setMode(.waking)
            }
        case .waking:
            // coming back to press play wakes it gently a moment before the music starts: that's still a fright
            if modeT < 3, startledByMusic() { return }
            // (a good stretch first, cut short if you're already typing or watching something)
            if modeT > 3.8 || modeT > 2.6 && (world.typingNow || world.videoPlaying || world.musicPlaying) {
                if world.typingNow { setMode(.typing); return }
                if t - sleptAt > 60 && sleptAt > 0 { say([t - sleptAt > 1800 ? "GOOD MORNING!" : "HI!"], 1.8) }
                sleptAt = 0
                setMode(.idle)
                act = isBird ? .stand : .sit; actT = 0; actDur = 2
                lastStance = isBird ? .stand : .sit                  // already sitting down: no extra frame for it
            }
        case .eating: eatThink(dt)
        case .refusing:
            facing = modeT < 1.2 && Int(modeT / 0.2) % 2 == 1 ? -refuseFacing : refuseFacing
            if modeT > 1.8 { setMode(.idle) }
        case .ball: ballThink(dt)
        case .tired:
            if t > nextSweat {
                nextSweat = t + 0.7
                spawn(.drop, Double(head.x) - Double(facing) * 2, Double(head.y), vx: -Double(facing) * 2, vy: -2, life: 0.8, g: 14)
            }
            if modeT > 3.5 { energy = max(0, energy - 5); setMode(.idle) }
        case .butterfly: butterflyThink(dt)
        case .vocal, .petted:
            if modeT > (mode == .vocal ? 0.9 : 2.6) { setMode(.idle) }
        case .angry: angryThink(dt)
        case .beg:
            if modeT > 3.2 { setMode(.idle) }
        case .agenda:
            if t > agendaUntil || (world.typingNow && world.lastKeyT > t - modeT + 0.5) { setMode(.idle) }
        case .zoomies:
            if world.typingNow || world.videoPlaying { setMode(.idle); return }
            if go(walkTarget, speed: 200, dt, run: true) {
                zoomLeft -= 1
                if zoomLeft <= 0 {
                    setMode(.idle); act = family == .cat ? .groom : .sit; actT = 0; actDur = 3
                    say(["!"], 0.8)
                } else {
                    walkTarget = farTarget()
                }
            }
        case .hunt: huntThink(dt)
        case .social: socialStep(dt)
        case .study: studyThink(dt)
        }
    }

    /// Study mode: reads, turns a page now and then, sometimes thinks very hard (never while music's on), and
    /// eventually dozes off over the book; a tap jolts it awake and back to work.
    func studyThink(_ dt: Double) {
        guard studying else { setMode(.idle); act = isBird ? .stand : .sit; actT = 0; actDur = 2; return }
        moving = false
        if family == .bat && (edge != 0 || inAir) {
            // a bat comes down off the ceiling to read on the floor with everyone else
            let a = area()
            if !inAir { edge = 0; inAir = true; vx = 0; vy = -60 }
            flyTo(CGPoint(x: x, y: a.minY), speed: 130, dt)
            if y - a.minY < 4 { inAir = false; vx = 0; vy = 0; p = perimeterP(nearX: x, y: a.minY); placeOnPerimeter() }
            return
        }
        switch studyState {
        case 1:
            if t > studyUntil || world.musicPlaying {
                studyState = 0; nextThink = t + rnd(35, 90)
                if chance(0.45) { say([["AHA!", "GOT IT!", "OH!", "HMM..."].randomElement()!], 1.4) }
            }
        case 2:
            if t > nextZ { nextZ = t + rnd(1.2, 1.8); spawnZ() }
            if t > studyUntil { studyState = 0; dozeAt = t + rnd(300, 700); say(["*YAWN*"], 1.2) }
        case 3:
            if t > studyUntil { studyState = 0 }
        default:
            if t > nextPage { pageUntil = t + 1.1; nextPage = t + rnd(5, 11) }          // turns a page
            if t > nextThink && !world.musicPlaying {
                studyState = 1; studyUntil = t + rnd(3, 5)
            }
            else if t > dozeAt || (energy < 30 && chance(dt / 90)) { studyState = 2; studyUntil = t + rnd(60, 180); nextZ = t + 1 }
        }
    }

    /// Tapped while dozing over its book: a jolt, and straight back to studying.
    func startleStudying() {
        spawnBang()
        say([["HUH?!", "I'M AWAKE!", "I WAS READING!"].randomElement()!], 1.4)
        world.synth.play(species.vocal.sound)
        if !inPlace || stillness < 2 { hopV = 230 * s / 4 }
        studyState = 3; studyUntil = t + 1.3; dozeAt = t + rnd(300, 700)
    }

    func greetOrIdle() {
        if let m = afterLand, !inAir { afterLand = nil; setMode(m); return }      // dizzy after a throw, then what it was asked
        setMode(.idle)
        act = isBird ? .stand : .sit; actT = 0; actDur = 2.5
        guard !greeted else { return }
        greeted = true
        if world.firstRun {
            say(["HI! I'M \(sanitize(name))", "DRAG ME AROUND!"], 4)
        } else if world.awaySeconds > 3 * 3600 {
            say(["MISSED YOU!"], 2.5)
            hearts(3)
        } else {
            say(["HI!"], 1.8)
        }
        world.synth.play(species.cheer)
    }

    func idleThink(_ dt: Double) {
        if inAir {
            flyGoal = flyMode ? .wander : .land
            afterLand = nil
            setMode(.fly)
            return
        }
        if pal != nil { pal = nil; game = nil; socialGoal = nil }          // a game that got interrupted
        visiting = nil; napWithFriend = false; drowsyNext = false
        if let c = fleeFrom, family == .rodent { bolt(from: c); return }
        if ambientInterrupt(finishing: act == .habit) { return }
        if act == .peek { peekThink(dt); return }
        // once it's started, nothing it thinks of by itself cuts a habit short: no walk, visit, flight or hunt till it's done
        if act == .habit {
            habitThink(dt)
            if actT > actDur { restAfterHabit() }
            return
        }
        if species == .giraffe && boopThink(dt) { return }
        // your cursor resting on it: it comes right up to the glass and presses a paw against it
        if mouseInside && t - cursorMovedAt > 1.0 && act != .press && (edge == 0 || family == .bat) && !isBird && family != .turtle && family != .rodent && !species.hoofed && chance(dt * 1.5) {   // (no hoof up on the glass)
            act = .press; actT = 0; actDur = rnd(3, 4.5)
            world.synth.play(species.cheer)
            return
        }
        if batVisits() || friendThink() { return }
        if modeT > (amongPlayers ? 0.4 : 2) && !following && makeRoom() { return }
        if flyMode && modeT > (t - world.lastPlay > 180 ? 20 : 1.5) * (family == .bat ? 4 : 1) {    // calm birds perch a while
            if startHabit() { return }                      // (it would hardly ever sit long enough otherwise)
            if family == .bat { batFlight() } else { takeOff() }
            return
        }
        if fullness < 25 && t > nextBeg {
            nextBeg = t + rnd(70, 140)
            setMode(.beg)
            say([isBird ? "HUNGRY..." : "\(species.vocal.word)..."], 3)
            return
        }
        if family == .cat && edge == 0 && !ceilingMode && act != .lie && act != .stretch {
            let m = NSEvent.mouseLocation
            let near = abs(m.x - x) < 420 && m.y - y < 170 && m.y > y - 10 && !mouseInside
            if near && t - cursorMovedAt < 0.4 && chance(dt * 0.25) { setMode(.hunt); return }
        }
        switch act {
        case .look, .rear:
            if Int(actT / 1.4) != Int((actT - dt) / 1.4) && chance(0.6) && edge == 0 { facing = -facing; turnAt = t }
        case .press:
            break
        case .drowsy:
            drowsyThink(dt)
            if mode != .idle { return }
        case .mousing:
            // the spring: up and forward onto whatever it heard
            if actT >= Pet.mouseLeapAt && actT - dt < Pet.mouseLeapAt && edge == 0 && stillness < 2 {
                hopV = 420 * s / 4
                if !inPlace { leapV = CGFloat(facing) * 90 * s / 4 }
            }
        case .hop where species == .sheep || family == .rodent:
            // jumping for joy: straight up again as soon as it lands, sometimes facing the other way
            if grounded && t - landedAt > 0.15 && actT > 0.1 && actDur - actT > 0.8 && stillness < 2 {
                hopV = CGFloat(rnd(230, 320)) * s / 4
                if chance(0.4) && !inPlace { facing = -facing; turnAt = t }
            }
        case .pose where species == .goose:
            // sat low, content: a little heart floats up from in front of its face now and then
            if actT > 1 && chance(dt * 0.4) {
                spawn(.softHeart, Double(head.x) + Double(facing) * 7, Double(head.y) - 2, vx: Double(facing) * rnd(0.4, 1.0), vy: -rnd(2.2, 3.2), life: rnd(1.6, 2.2))
            }
        case .stand, .gaze, .sit, .lie:
            let m = NSEvent.mouseLocation
            if !mouseInside && hypot(m.x - x, m.y - y) < 500 { face(toward: m, dead: 60) }
        default:
            break
        }
        if yawnAt > 0 && t > yawnAt {                  // caught a friend's yawn
            yawnAt = 0
            if act != .drowsy { act = .yawn; actT = 0; actDur = Pet.yawnLength }
        }
        if actT > actDur { nextAct() }
    }

    func nextAct() {
        actT = 0
        defer { if mode == .idle && [.sit, .lie, .stand].contains(act) { actDur *= world.crowd } }
        if staysUp() || startHabit() { return }
        let r = Double.random(in: 0..<1)
        if ceilingMode {
            // Fullscreen app: pad along the top edge upside down, now and then stopping to look around.
            defer { if family == .bat && mode == .idle { trueToLife() } }
            let top = topSpan()
            if edge != 2 || !top.contains(p) { walkTarget = clamp(p, top.lowerBound, top.upperBound); running = false; setMode(.walk); return }
            let calm = t - world.lastPlay > 180
            if family == .bat {
                if r < (calm ? 0.06 : 0.18) { swoop(home: false); return }
                if r < (calm ? 0.2 : 0.4) { startWalk(); return }
                act = [.stand, .stand, .look, .lie].randomElement()!
                actDur = calm ? rnd(12, 30) : rnd(3, 8)
                return
            }
            if r < (calm ? 0.25 : 0.5) { startWalk(); return }
            act = [.stand, .look, .stand].randomElement()!
            actDur = calm ? rnd(8, 20) : rnd(2, 6)
            return
        }
        if startPeek() { return }
        // now and then, while you're at the computer: up to the glass to say hi
        if edge == 0 && !isBird && family != .bat && family != .turtle && family != .rodent && !species.hoofed && world.idleSecs < 10 && chance(0.03) {
            act = .press; actDur = rnd(3, 4.5)
            return
        }
        if t - world.lastPlay > 180 && chance(0.5) {
            // Left alone for a few minutes, pets settle down like real ones: longer rests, fewer walks (and much less power).
            act = isBird ? (species == .goose ? [.sit, .pose, .sit, .stand] : [.sit, .stand, .sit]).randomElement()! : [.lie, .sit, .lie, family == .cat || family == .rodent ? .groom : .lie].randomElement()!
            actDur = rnd(10, 25)
            pickGooseRest()
            if species.hoofed || family == .bat { trueToLife() }           // resting sheep chew the cud
            return
        }
        if wallMode && edge != 0 {
            // clinging to a wall or the ceiling: mostly keep climbing
            if r < 0.6 { startWalk() } else { act = .stand; actDur = rnd(2, 5) }
            return
        }
        switch family {
        case .bird:
            switch r {
            case ..<0.34: startWalk(); return
            case ..<0.48: act = .look; actDur = rnd(3, 5)
            case ..<0.58: act = .sit; actDur = rnd(5, 12)
            case ..<0.66: act = .preen; actDur = rnd(2, 3.5)
            case ..<0.74: act = .peck; actDur = rnd(1.5, 3)
            case ..<0.78: act = .vocal; actDur = 0.9; say([species.vocal.word], 0.9)
            case ..<0.83: act = .flap; actDur = 1.0
            case ..<0.87: act = .hop; actDur = 1.3; hopV = 320 * s / 4
            case ..<0.92: act = .gaze; actDur = rnd(1.5, 3)
            default:
                if species == .goose && chance(0.45) { act = .pose; actDur = rnd(8, 16) }    // sits low and cosy
                else { act = .stand; actDur = rnd(2, 5) }
            }
        case .cat:
            if species == .redPanda {
                // most awake at dawn and dusk, drowsy through the middle of the day and the night; now and then it
                // stands up on its hind legs for a look around
                let h = Calendar.current.component(.hour, from: Date())
                let lively = (6...9).contains(h) || (17...21).contains(h)
                if !lively && energy < 95 && chance(0.07) { napEnd = t + rnd(30, 70); setMode(.catnap); return }
                if r > 0.9 { act = .rear; actDur = rnd(2.5, 4.5); return }
            }
            switch r {
            case ..<0.26: startWalk(); return
            case ..<0.40: act = .sit; actDur = rnd(5, 14)
            case ..<0.50: act = .lie; actDur = rnd(8, 20)
            case ..<0.60: act = .groom; actDur = Bool.random() ? 4.2 : 8.4
            case ..<0.65: act = .stretch; actDur = 3.2
            case ..<0.71: act = .look; actDur = rnd(3, 5)
            case ..<0.74: act = .vocal; actDur = 1.0
                say([(species == .redPanda ? ["EEP", "EEP EEP", "HUFF?"] : ["MEOW", "MRRP?", "MEW"]).randomElement()!], 1.0)
            case ..<0.80:
                if energy < 85 { napEnd = t + rnd(20, 50); setMode(.catnap); return }
                act = .lie; actDur = rnd(6, 12)
            case ..<0.84: zoomLeft = Int.random(in: 3...5); setMode(.zoomies); return
            case ..<0.90: act = .gaze; actDur = rnd(2, 4)
            default: act = .stand; actDur = rnd(2, 5)
            }
        case .bat:
            act = .stand; actDur = rnd(3, 8)
        case .rodent:
            // a rat's day: quick little dashes and stops, sniffing the air with its nose going, up on its hind legs for a
            // look round, lots of face washing, a happy jump now and then, and naps curled up in a ball
            switch r {
            case ..<0.30: startWalk(); dashing = chance(0.5); return
            case ..<0.44: act = .look; actDur = rnd(1.5, 3.5)
            case ..<0.56: act = .rear; actDur = rnd(1.5, 3)
            case ..<0.70: act = .groom; actDur = rnd(2.5, 5)
            case ..<0.80: act = .sit; actDur = rnd(4, 10)
            case ..<0.86: act = .lie; actDur = rnd(6, 14)
            case ..<0.90:
                if energy < 85 { napEnd = t + rnd(20, 50); setMode(.catnap); return }
                act = .sit; actDur = rnd(4, 8)
            case ..<0.93: act = .vocal; actDur = 0.9; say([species.vocal.word], 0.9)
            case ..<0.96: act = .hop; actDur = 1.3; hopV = 300 * s / 4           // a happy little jump
            default: act = .stand; actDur = rnd(1.5, 4)
            }
        case .turtle:
            // slow and steady: short strolls, long rests in the sun, a stretch of the neck, a moment in its shell
            switch r {
            case ..<0.24: startWalk(); return
            case ..<0.44: act = .sit; actDur = rnd(6, 16)
            case ..<0.58: act = .lie; actDur = rnd(8, 20)
            case ..<0.66: act = .stretch; actDur = rnd(2, 3.5)
            case ..<0.72: act = .hide; actDur = rnd(3, 6)
            case ..<0.80:
                if energy < 90 { napEnd = t + rnd(30, 80); setMode(.catnap); return }
                act = .lie; actDur = rnd(8, 16)
            case ..<0.88: act = .gaze; actDur = rnd(2, 4)
            case ..<0.91: act = .vocal; actDur = 1.0; say([["HMM", "..."].randomElement()!], 1.0)
            default: act = .stand; actDur = rnd(3, 6)
            }
        case .dog:
            switch r {
            case ..<0.34: startWalk(); return
            case ..<0.48: act = .sit; actDur = rnd(4, 10)
            case ..<0.58: act = .lie; actDur = rnd(6, 16)
            case ..<0.64: act = .stretch; actDur = 2.8
            case ..<0.70: act = .look; actDur = rnd(3, 5)
            case ..<0.74: act = .vocal; actDur = 0.9; say([species.vocal.word + "!"], 0.9)
            case ..<0.79: zoomLeft = Int.random(in: 3...4); setMode(.zoomies); return
            case ..<0.84: act = .hop; actDur = 1.3; hopV = 300 * s / 4
            case ..<0.90: act = .gaze; actDur = rnd(2, 4)
            default:
                if species == .fox && chance(0.5) { act = .pose; actDur = rnd(6, 12) }     // sits facing you for a while
                else { act = .stand; actDur = rnd(2, 5) }
            }
        }
        trueToLife()
        pickGooseRest()
        if energy < 30 && chance(0.3) { act = .yawn; actDur = Pet.yawnLength }
    }

    /// Swaps an everyday act the animal wouldn't really do for one it would.
    private func trueToLife() {
        func now(_ a: IdleAct, _ lo: Double, _ hi: Double) { act = a; actT = 0; actDur = rnd(lo, hi); if a != .hop { hopV = 0 } }
        switch species {
        case .shark:                          // no feathers to preen, nothing to peck, no hopping
            switch act {
            case .preen, .hop: now(.chafe, 1.6, 2.6)
            case .peck, .flap: now(.gape, 1.6, 2.4)
            default: break
            }
        case .goose:
            switch act {
            case .hop: now(.pump, 2.7, 3.6)
            case .flap: if chance(0.5) { now(.shakeOff, 1.3, 1.6) }
            case .peck: actDur = rnd(3, 7)            // geese graze for a good while
            default: break
            }
        case .parrot:
            if act == .peck || (act == .preen && chance(0.4)) { now(.scratch, 2, 3.5) }
        case .ginger, .siamese, .tuxedo, .calico:
            if act == .gaze || (act == .sit && chance(0.25)) { now(.knead, 5, 10) }
        case .dalmatian:
            if act == .hop || (act == .stretch && chance(0.4)) { now(.shakeOff, 1.4, 1.7) }
        case .fox:
            if (act == .hop || ((act == .look || act == .gaze) && chance(0.4))) && edge == 0 && !wallMode && stillness < 2 { now(.mousing, 4.6, 5.4) }
        case .sheep:
            switch act {
            case .lie: now(.cud, 12, 24)
            case .stretch, .gaze: if !world.snow.on { now(.graze, 5, 10) }     // no grass while there's snow
            case .hop: actDur = rnd(1.6, 2.4)
            default: break
            }
        case .giraffe:                        // it browses high up, chews the cud lying down, and washes its nose with its tongue
            switch act {
            case .lie, .sit: now(.cud, 10, 22)
            case .stretch, .gaze: now(.browse, 5, 8)
            case .hop: if chance(0.6) { now(.browse, 5, 8) }
            case .look: if chance(0.4) { now(.groom, 2.4, 3.6) }
            default: break
            }
        case .rat: if act == .hop { actDur = rnd(1.2, 1.8) }
        case .turtle: if act == .gaze || (act == .stand && chance(0.4)) { now(.nod, 3.2, 6.4) }
        case .bat: if act == .stand && chance(0.35) { if chance(0.6) { now(.groom, 4.8, 9.6) } else { now(.wing, 4, 4) } }
        case .redPanda: break
        }
    }

    /// A bat lets go of the top edge, flutters out in an arc and flies back up (or just flies up, `home`).
    func swoop(home: Bool) {
        if inPlace && !home { return }
        let a = area()
        edge = 0
        y = min(y, a.maxY - 30 * s)
        if home { vx = 0; vy = 300 * s / 4 }
        else {
            vx = (Bool.random() ? 1 : -1) * CGFloat(rnd(380, 560)) * s / 4
            vy = -CGFloat(rnd(750, 1000)) * s / 4
            world.synth.play(species.cheer)
        }
        setMode(.drift)
    }

    func startWalk() {
        walkTarget = randomWalkTarget()
        if family == .rodent && !wallMode { walkTarget = floorClamp(x + clamp(walkTarget - x, -240, 240)) }   // a rat goes in short runs
        if !inAir { walkTarget = roomy(walkTarget) }     // not right on top of another pet
        running = false
        setMode(.walk)
    }

    /// The stretch of the edge track along the top of the screen.
    func topSpan() -> ClosedRange<CGFloat> {
        let (R, _) = perimeter(area())
        let lo = R.width + R.height
        return (lo + 4)...(lo + max(8, R.width - 4))
    }

    func randomWalkTarget() -> CGFloat {
        if ceilingMode {
            let top = topSpan()
            return clamp(p + CGFloat.random(in: -450...450), top.lowerBound, top.upperBound)
        }
        if wallMode {
            let L = perimeter(area()).1
            return p + CGFloat.random(in: -L * 0.3...L * 0.3)
        }
        let vf = world.area(near: CGPoint(x: x, y: y))
        let lo = max(vf.minX + margin, x - 450), hi = min(vf.maxX - margin, x + 450)
        return lo < hi ? CGFloat.random(in: lo...hi) : x
    }

    func farTarget() -> CGFloat {
        if ceilingMode { return CGFloat.random(in: topSpan()) }
        if wallMode {
            let L = perimeter(area()).1
            return p + (Bool.random() ? 1 : -1) * CGFloat.random(in: L * 0.15...L * 0.4)
        }
        let vf = world.area(near: CGPoint(x: x, y: y))
        let lo = vf.minX + margin, hi = vf.maxX - margin
        guard lo < hi else { return x }
        let mid = (lo + hi) / 2
        return x > mid ? CGFloat.random(in: lo...max(lo, mid)) : CGFloat.random(in: min(hi, mid)...hi)
    }

    func flyThink(_ dt: Double) {
        if batArrives(dt) { return }
        if flyGoal == .wander && (!flyMode || shake >= 6 || (family == .bat && t > flyUntil)) { flyGoal = .land; afterLand = nil }
        if comingBack { sharkReturns(dt); return }
        if flyGoal == .wander {
            if frozen { flyTarget = CGPoint(x: x, y: y); nextFlyPick = t + 1; flyTo(flyTarget!, speed: 95, dt); return }   // hover by the open menu
            // with music on it stays up and dances on the wing (notes float off it) instead of landing to listen
            if ambientInterrupt(skipMusic: world.musicPlaying) && (mode != .fly || flyGoal == .land) { return }
            if world.musicPlaying && t > nextNote && stillness < 2 {
                nextNote = t + rnd(1.6, 2.6)
                spawn(.note, Double(head.x) + rnd(-5, 5), Double(head.y) - 2, vx: rnd(-2.5, 2.5), vy: -rnd(3.5, 5.5), life: 1.8)
            }
            let b = flyBounds()
            // a bat plays round your cursor: move it near a flying bat and it circles it
            if family == .bat {
                let m = NSEvent.mouseLocation
                if hypot(m.x - x, m.y - y) < 280 && t - cursorMovedAt < 2.5 {
                    let a = mt * 2.4
                    flyTo(CGPoint(x: m.x + CGFloat(cos(a)) * 70, y: m.y - 30 + CGFloat(sin(a)) * 45), speed: 170, dt)
                    flyUntil = max(flyUntil, t + 6)
                    return
                }
            }
            if species == .shark {
                sharkMeets()
                if sharkCircles(dt) { return }
            }
            if flyTarget == nil || t > nextFlyPick {
                if family == .bat {
                    // short, flowing hops from where it is, not darts across the screen
                    let ang = Double.random(in: 0..<(2 * .pi)), d = CGFloat(rnd(120, 260))
                    flyTarget = CGPoint(x: clamp(x + cos(ang) * d, b.minX, b.maxX), y: clamp(y + sin(ang) * d * 0.6, b.minY, b.maxY))
                } else if species == .shark {
                    // a shark never stops: it cruises off somewhere new, all over the screen, mostly across rather than
                    // straight up or down (seen from above, it only ever tilts a little)
                    let tx = CGFloat.random(in: b.minX...b.maxX), rise = max(20 * s, abs(tx - x) * 0.6)
                    flyTarget = CGPoint(x: tx, y: clamp(y + CGFloat.random(in: -rise...rise), b.minY, b.maxY))
                } else if chance(0.3) {
                    flyTarget = CGPoint(x: x, y: y)
                } else {
                    flyTarget = CGPoint(x: CGFloat.random(in: b.minX...b.maxX), y: CGFloat.random(in: min(b.maxY, b.minY + 40)...b.maxY))
                }
                nextFlyPick = t + (family == .bat ? rnd(1.2, 3) : species == .shark ? rnd(2.5, 5) : rnd(3, 7))       // a bat flits about
            }
            if species == .shark {
                if cruiseTo(flyTarget!, speed: 80, turn: 0.8, dt) { nextFlyPick = t }    // nearly there: on to the next spot without slowing
            } else {
                flyTo(flyTarget!, speed: family == .bat ? 115 : 95, dt)
            }
            return
        }
        if family == .bat {
            // home: up to the top edge, to hang there
            let a = area(), R = perimeter(a).0
            flyTo(CGPoint(x: clamp(x + vx * 0.25, R.minX + 4, R.maxX - 4), y: a.maxY), speed: 130, dt)
            if a.maxY - y < 4 {
                y = a.maxY; vx = 0; vy = 0
                inAir = false
                p = perimeterP(nearX: clamp(x, R.minX + 4, R.maxX - 4), y: y)
                placeOnPerimeter()
                if let m = afterLand { afterLand = nil; setMode(m) } else { setMode(.landing) }
            }
            return
        }
        let fl = world.floorY(x, y)
        let r = world.xRange(margin)
        let tx = clamp(x + vx * 0.25, r.lowerBound, r.upperBound)
        flyTo(CGPoint(x: tx, y: fl), speed: 130, dt)
        if y - fl < 4 {
            y = fl; vx = 0; vy = 0
            inAir = false
            edge = 0
            if shake >= 6 {
                shake = 0
                setMode(.dizzy)
                stars(5)
            } else if let m = afterLand {
                afterLand = nil
                setMode(m)
            } else {
                setMode(.landing)
            }
        }
    }

    /// From one ledge to the next, on Puff's way down: a bit further where it bounces.
    var ledgeDrop: CGFloat { (floating?.isPad == true ? 100 : 80) * s / 4 }

    /// Gravity on: pop an umbrella and float down.
    func glideThink(_ dt: Double) {
        if species == .giraffe { neckGlide(dt); return }             // no umbrella: it comes down on its own neck
        let fdt = CGFloat(dt)
        let fl = world.floorY(x, y)
        if species == .sheep {
            // no umbrella: it hops down like a goat coming down a cliff. Goats zigzag: a hop down and across to a
            // ledge, all four hooves landing together, a short stop to steady itself and turn, then a hop down the
            // other way. Unhurried: about one hop a second, each dropping roughly its own height.
            let drop = ledgeDrop
            if onLedge {
                vx = 0; vy = 0; y = ledgeY
                let pad = floating.flatMap { $0.isPad ? $0 : nil }
                if pad == .pillow { x += (cloudX - x) * min(1, fdt * 14) }        // right into the middle of it
                if let pad, t <= perchUntil { y -= CGFloat(max(0, pad.padSag(t - cloudLandT))) * s }        // down with it and up again
                if t > perchUntil {                                   // spring off, down the other way
                    onLedge = false
                    if pad == nil { cloudsLeft.append((cloudX, ledgeY, t)) }                // the cloud it leaves drifts off in puffs
                    let r = world.xRange(margin)
                    var dir: CGFloat = -CGFloat(facing)
                    if x < r.lowerBound + 40 { dir = 1 } else if x > r.upperBound - 40 { dir = -1 }
                    facing = dir < 0 ? -1 : 1
                    vx = dir * (pad == nil ? 55 : 72) * s / 4; vy = (pad?.spring.up ?? 160) * s / 4
                    world.synth.play("boing")
                }
            } else if !quickDrop && modeT > 0.15 && vy < 0 {
                if ledgeY == 0 { takeFloater() }
                if ledgeY == 0 || ledgeY < fl { ledgeY = y + drop * 0.5 }           // first hop: wherever it was let go
                let next = ledgeY - drop
                if y <= next && next - fl > drop * 0.6 {                  // lands on the next ledge down (not the floor yet)
                    onLedge = true; ledgeY = next; y = next; vx = 0; vy = 0
                    perchUntil = t + (floating.flatMap { $0.isPad ? $0.spring.long : nil } ?? rnd(0.28, 0.38))
                    cloudLandT = t
                } else if next - fl > drop * 0.6 && vy < 0 {
                    // the cloud it's about to land on forms where it will come down
                    let a = 900 * s / 4, v = -vy, d = max(0, y - next)
                    cloudX = x + vx * (-v + (v * v + 2 * a * d).squareRoot()) / a
                }
            }
            if !onLedge { vy = max(vy - 900 * fdt * s / 4, -420 * s / 4) }
        } else if !umbrella && !tumbling && !quickDrop && modeT > 0.2 && vy < 0 && y - fl > 60 {
            umbrella = true
            takeFloater()
            if species == .turtle { popAt = floating == .propeller || floating == .parachute ? [] : balloonPops.map { _ in .infinity } }
            world.synth.play(family == .rodent && floating == nil ? "whoosh" : "pop")       // the rat's tail starts whirling
        }
        if species == .sheep {
        } else if umbrella {
            // (the tortoise comes down faster with each balloon you pop)
            let pace: CGFloat = species == .turtle ? [1, 1, 1.9, 3.2][min(3, 1 + popAt.filter { $0 <= t }.count)] : 1
            vy += (-105 * pace * s / 4 - vy) * min(1, fdt * 4)
            vx *= pow(0.3, fdt)
            x += CGFloat(sin(mt * 2.2)) * 22 * fdt * s / 4
        } else if tumbling {                              // slow enough to watch it come down
            vy = max(vy - 900 * fdt * s / 4, (comet ? -430 : -720) * s / 4)
            if comet { burning = min(1, burning + dt * 2.8) }
        } else {
            vy -= 2200 * fdt * s / 4
        }
        x += vx * fdt
        y += vy * fdt
        apexY = max(apexY, y)
        // pushed or thrown off screen: drift back in smoothly instead of snapping to the edge
        let r = world.xRange(margin)
        let inX = clamp(x, r.lowerBound, r.upperBound)
        if inX != x {
            x += (inX - x) * min(1, fdt * 6)
            if (x < inX && vx < 0) || (x > inX && vx > 0) { vx *= CGFloat(pow(0.05, dt)) }
        }
        let top = world.area(near: CGPoint(x: x, y: y)).maxY - CGFloat(chh) * s
        if y > top { y += (top - y) * min(1, fdt * 6); vy = min(vy, 0) }
        if y <= fl {
            y = fl; vx = 0; vy = 0
            quickDrop = false
            onLedge = false; ledgeY = 0; cloudsLeft = []
            let floated = umbrella && species == .turtle && shake < 6, fell = tumbling, ablaze = comet
            let left = popAt.filter { $0 > t }
            if umbrella {
                umbrella = false
                if !floated { spawn(.puff, Double(cx), Double(chh - 30), vy: -2, life: 0.5) }
            }
            if floated { kickUpDust(1) }
            if floated {                                   // its balloons pop first, then whatever it was asked to do
                var next = balloonPops.prefix(left.count).map { t + $0 }[...], pops = popAt
                for i in pops.indices where pops[i] > t { pops[i] = next.removeFirst() }
                setMode(.landing)
                popAt = pops
            } else if fell {                               // no balloons left to hold it up: down with a bump
                setMode(.dizzy)
                stars(ablaze ? 9 : 5)
                world.synth.play(ablaze ? "poof" : "boing")
                hopV = (ablaze ? 260 : 150) * s / 4
                kickUpDust(ablaze ? 3 : 2)
            } else if shake >= 6 {
                setMode(.dizzy)
                stars(5)
            } else if let m = afterLand {                  // down: on with what it was asked to do on the way
                afterLand = nil
                setMode(m)
            } else {
                setMode(.landing)
                world.synth.play(family == .cat ? mrrp : "pop")
            }
            shake = 0
        }
    }

    /// Zero gravity: zip over to the nearest screen edge and hold on to it.
    func driftThink(_ dt: Double) {
        let fdt = CGFloat(dt)
        let a = area()
        // let go somewhere off screen: glide back inside first, then head for an edge
        let inside = CGPoint(x: clamp(x, a.minX, a.maxX), y: clamp(y, a.minY, a.maxY))
        if hypot(inside.x - x, inside.y - y) > 6 {
            x += (inside.x - x) * min(1, fdt * 7)
            y += (inside.y - y) * min(1, fdt * 7)
            vx *= CGFloat(pow(0.1, dt)); vy *= CGFloat(pow(0.1, dt))
            return
        }
        let dB = y - a.minY, dT = a.maxY - y, dL = x - a.minX, dR = a.maxX - x
        let m = min(dB, dT, dL, dR)
        let dir = ceilingMode ? CGVector(dx: 0, dy: 1)
            : m == dB ? CGVector(dx: 0, dy: -1) : m == dT ? CGVector(dx: 0, dy: 1) : m == dL ? CGVector(dx: -1, dy: 0) : CGVector(dx: 1, dy: 0)
        // straight up to the top edge, fast; a bat's gentler pull turns its swoops into arcs
        let pull = (family == .bat ? 1500 : ceilingMode ? 5200 : 2600) * s / 4 * fdt
        vx = vx * pow(0.15, fdt) + dir.dx * pull
        vy = vy * pow(0.15, fdt) + dir.dy * pull
        x += vx * fdt
        y += vy * fdt
        if x <= a.minX || x >= a.maxX || y <= a.minY || y >= a.maxY {
            x = clamp(x, a.minX, a.maxX)
            y = clamp(y, a.minY, a.maxY)
            if ceilingMode { let R = perimeter(a).0; x = clamp(x, R.minX + 4, R.maxX - 4); y = a.maxY }
            p = perimeterP(nearX: x, y: y)
            vx = 0; vy = 0
            placeOnPerimeter()
            if shake >= 6 { shake = 0; setMode(.dizzy); stars(5) }
            else if let m = afterLand { afterLand = nil; setMode(m) }
            else { setMode(.landing) }
        }
    }

    /// Sat with its snack while you're on a call, with nothing to watch.
    var snacking: Bool { mode == .watching && world.videoPID == nil && world.call.on }
    /// Watches videos under its blanket.
    var cozyMovie: Bool { outfit.wrapped }
    /// Watches them calmly, a sip or a bite now and then, instead of munching all the time.
    var sipsMovie: Bool { cozyMovie || outfit.drink != nil }

    /// How far into a sip it is (0 = cup down, 1 = at its mouth). One every 15 seconds, each pet at its own time.
    var sipping: Double {
        let c = (popT + Double(petIndex) * 4.7).truncatingRemainder(dividingBy: 15)
        return max(0, min(1, (c - 11) / 0.8, (14.6 - c) / 0.8))
    }

    /// Past the middle of it: a bite's paw goes back empty.
    private var sipTurned: Bool { (popT + Double(petIndex) * 4.7).truncatingRemainder(dividingBy: 15) > 12.8 }

    func watchThink(_ dt: Double) {
        if world.typingNow { begin(.typing); return }
        if !world.videoPlaying && t - world.lastVideoSeen > 1.5 {      // paused: done watching within a couple of seconds
            if t - world.lastVideoSeen < 10 { say(["THAT WAS FUN!"], 2.2) }          // (not after a call)
            setMode(.idle)
            return
        }
        if let f = world.videoFrame, !snacking {
            let r = world.xRange(margin)
            // near the bottom corner of the video nearest to it (chosen once, so it doesn't change its mind), on the first
            // free spot from there: not on another pet that's watching, nor on one that's asleep. It keeps its seat, and
            // moves along with the video, until somebody who was there first is in the way
            if seatLeft == nil { seatLeft = abs(x - f.minX) < abs(x - f.maxX) }
            let left = seatLeft!
            let corner = clamp(left ? f.minX + 60 * s / 4 : f.maxX - 60 * s / 4, r.lowerBound, r.upperBound)
            if seatX == nil || t > nextSeatCheck {
                nextSeatCheck = t + 0.5
                let now = clamp(corner + seatOff, r.lowerBound, r.upperBound)
                if seatX == nil || !seatFree(now) { seatOff = findSeat(from: corner, under: f, in: r) - corner }
            }
            let seat = clamp(corner + seatOff, r.lowerBound, r.upperBound)
            seatX = seat
            let target = floorTarget(seat, area().minY)
            if seated && abs(trackDelta(target)) > 14 * world.scale { seated = false }
            if !seated {
                // hurry over so it doesn't miss the start
                // fast enough to get there in about a second from anywhere on the screen
                let dist = abs(trackDelta(target))
                if go(target, speed: min(480, max(180, dist / 1.2)), dt, run: true) { seated = true; popT = 0 } else { return }
            }
            if edge == 0 { facing = f.midX > x ? 1 : -1 }
        } else {
            seated = true
        }
        if snacking && t < munchAt { return }
        let before = popT.truncatingRemainder(dividingBy: 3.4)
        popT += dt
        let cyc = popT.truncatingRemainder(dividingBy: 3.4)
        if before < 2.05 && cyc >= 2.05 && !sipsMovie && chance(0.35) {
            spawn(.kernel, localX(cx + (isBird ? 12 : [.sheep, .turtle, .bat].contains(species) ? 4 : 10)), Double(chh - 12), vx: Double(facing) * rnd(2, 6), vy: -rnd(8, 12), life: 1.6, g: 30, size: Snack.allCases.firstIndex(of: outfit.gear?.snack ?? .cocoa) ?? 0)
        }
        if snacking {                              // a call can be long: a few bites, then a rest, and no remarks
            if before < 1.2 && cyc >= 1.2 && !sipsMovie { munchAt = t + rnd(4, 9) }
            return
        }
        if t > nextReact {
            nextReact = t + rnd(40, 100)
            say([["OOH", "HAHA", "WOW!", "NICE", "!!"].randomElement()!], 1.6)
        }
    }

    func listenThink(_ dt: Double) {
        if world.typingNow { begin(.typing); return }
        if world.videoPlaying { begin(.watching); return }
        if !world.musicPlaying { if modeT > 1 { setMode(.idle) }; return }
        if ambientInterrupt(skipMusic: true) { return }
        if t > nextNote && stillness < 2 {
            nextNote = t + rnd(1.6, 2.6)
            spawn(.note, Double(head.x) + rnd(-5, 5), Double(head.y) - 2, vx: rnd(-2.5, 2.5), vy: -rnd(3.5, 5.5), life: 1.8)
        }
    }

    func eatThink(_ dt: Double) {
        guard let f = food, !f.gone else { food = nil; setMode(.idle); return }
        if family == .bat {
            // it can't reach a snack from the ceiling: it flies down, eats it on the wing, then flies home to hang
            let m = mouthPoint()
            if hypot(f.x - m.x, f.y - m.y) > 8 * s {
                if !inAir { edge = 0; inAir = true; vx = 0; vy = -60 }
                face(toward: CGPoint(x: f.x, y: f.y), dead: 4)
                flyTo(CGPoint(x: f.x - (m.x - x), y: f.y - (m.y - y)), speed: 140, dt)
                return
            }
        } else if world.gravity && !wallMode {
            if f.held || !f.onGround {
                face(toward: CGPoint(x: f.x, y: f.y), dead: 10)
                if !f.held && !inAir { go(f.x - CGFloat(facing * mouthReach) * s, speed: 120, dt, run: true) }
                return
            }
            if inAir { begin(.eating); return }
            let dir: CGFloat = f.x >= x ? 1 : -1
            let standX = f.x - dir * CGFloat(mouthReach) * s
            if abs(standX - x) > 3 && !go(standX, speed: 130, dt, run: true) { return }
            facing = Int(dir)
        } else {
            let m = mouthPoint()
            if hypot(f.x - m.x, f.y - m.y) > 10 * s { return }
        }
        if fullness > 90 && f.bites == 0 {
            f.refusedBy = true
            f.life = min(f.life, world.t - f.born + 5)          // nobody wants it: it goes away soon
            releaseFood()
            refuseFacing = facing
            setMode(.refusing)
            say(["I'M FULL!"], 2)
            return
        }
        guard t > nextPeck else { return }
        nextPeck = t + 0.6
        peckStart = t
        f.bites += 1
        world.synth.play("chomp")
        for _ in 0..<3 {
            spawn(.crumb, localX(cx + mouthReach) + rnd(-2, 2), Double(chh - 5), vx: rnd(-4, 4), vy: -rnd(4, 9), life: 1.2, g: 30)
        }
        if f.bites >= 3 {
            f.close()
            food = nil
            fullness = min(100, fullness + f.value)
            let favorite = species.foods[0].0 == f.kind
            happiness = min(100, happiness + (favorite ? 12 : 6))
            hearts(favorite ? 6 : 4)
            say([favorite ? "MY FAVORITE!" : "YUM!"], 1.8)
            world.synth.play(purr)
            setMode(.idle)
            act = family == .cat || family == .rodent ? .groom : .stand; actT = 0; actDur = 2.5
        }
    }

    func ballThink(_ dt: Double) {
        guard let b = world.items.first(where: { $0.isBall && !$0.gone }) else { setMode(.idle); return }
        if world.typingNow { begin(.typing); return }
        if world.videoPlaying { begin(.watching); return }
        if kicks >= 8 || t - b.born > 50 {
            b.close()
            world.synth.play("poof")
            say(["PHEW!"], 1.5)
            begin(.tired)
            return
        }
        if b.held { face(toward: CGPoint(x: b.x, y: b.y), dead: 10); return }
        if !inPlace && world.ballChaser() !== self { waitForBall(b, dt); return }
        if world.gravity && !wallMode && !inAir {
            // it runs up to the ball and kicks as soon as it's in reach; one that rolls under it or bounces over it is
            // kicked the way it's facing, instead of backing off and turning round again
            let off = abs(b.x - x)
            let dir: CGFloat = off < 4 * s ? CGFloat(facing) : b.x > x ? 1 : -1
            if off > 14 * s { chasing = true } else if off < 7 * s { chasing = false }
            if chasing { go(b.x, speed: 150, dt, run: true) }
            if !chasing || inPlace { face(toward: CGPoint(x: b.x, y: b.y), dead: 4 * s) }
            let low = b.y - world.floorY(b.x, b.y) < 10 * s
            if low && off < 15 * s && t > nextKick { facing = Int(dir); kick(b, CGVector(dx: dir, dy: 1)) }
        } else {
            if inAir {
                flyTo(CGPoint(x: b.x - CGFloat(facing) * 10 * s, y: b.y), speed: 160, dt)
            } else {
                // not after every little drift of the ball: that made it start and stop many times a second
                let spot = perimeterP(nearX: b.x, y: b.y)
                if abs(trackDelta(spot)) > 8 * s { chasing = true }
                if chasing { if go(spot, speed: 150, dt, run: true) { chasing = false } }
                else { face(toward: CGPoint(x: b.x, y: b.y), dead: 2 * s) }
            }
            let m = mouthPoint(), c = centerPoint()
            if hypot(b.x - m.x, b.y - m.y) < 10 * s && t > nextKick {
                let dx = b.x - c.x, dy = b.y - c.y, d = max(1, hypot(dx, dy))
                kick(b, CGVector(dx: dx / d, dy: dy / d))
            }
        }
    }

    /// Somebody else is nearest the ball: it stays close and watches, ready for its turn when the ball comes its way.
    func waitForBall(_ b: Item, _ dt: Double) {
        let side: CGFloat = x < b.x ? -1 : 1
        if inAir {
            let n = CGFloat(world.pets.prefix(petIndex).filter { $0.mode == .ball && $0.inAir }.count)
            flyTo(CGPoint(x: b.x + side * (36 + n * 18) * s, y: b.y + 12 * s), speed: 120, dt)
            return
        }
        let spot = wallMode && !ceilingMode ? perimeterP(nearX: b.x, y: b.y) : floorTarget(b.x, b.y)
        let off = abs(trackDelta(spot))
        if off > 90 * s { chasing = true } else if off < 45 * s { chasing = false }
        if chasing { go(spot, speed: 120, dt, run: true) }
        else { face(toward: CGPoint(x: b.x, y: b.y), dead: 6 * s) }
    }

    func kick(_ b: Item, _ dir: CGVector) {
        nextKick = t + 0.7
        kickUntil = t + 0.25
        kicks += 1
        let sp = CGFloat(rnd(330, 560)) * s / 4
        b.vx = dir.dx * sp
        b.vy = world.gravity ? CGFloat(rnd(280, 540)) * s / 4 : dir.dy * sp
        world.synth.play("kick")
        happiness = min(100, happiness + 2)
        if chance(0.3) { say([species.vocal.word + "!"], 0.8) }
    }

    func butterflyThink(_ dt: Double) {
        if world.typingNow { begin(.typing); return }
        if world.videoPlaying { begin(.watching); return }
        guard let b = world.items.first(where: { $0.kind == .butterfly && !$0.gone }), !b.leaving else {
            say(["BYE BYE!"], 1.5)
            setMode(.idle)
            return
        }
        if family == .bat && !inAir { edge = 0; inAir = true; vx = 0; vy = -60 }       // bats hunt moths on the wing
        if inAir {
            // from the side it's already on, each a bit further out than the one before, so they don't fly in a clump
            let n = CGFloat(world.pets.prefix(petIndex).filter { $0.mode == .butterfly && $0.inAir }.count)
            flyTo(CGPoint(x: b.x + (x < b.x ? -1 : 1) * (12 + n * 18) * s, y: b.y - 8 * s), speed: 120, dt)
        } else {
            // it runs after it until it's caught up, then stands and watches till the butterfly's well away again:
            // keeping up with every flutter made it flip round and start and stop many times a second
            let spot = floorTarget(rowSpot(around: b.x, y: b.y), b.y)
            let off = abs(trackDelta(spot))
            if !inPlace && !chasing { chasing = off > 12 * s || (off > 3 * s && t > nextShift && tooClose()) }
            if chasing { if go(spot, speed: 120, dt, run: true) { chasing = false; nextShift = t + 0.5 } }
            else { face(toward: CGPoint(x: b.x, y: b.y), dead: inPlace ? 6 : 6 * s) }
            let reach: CGFloat = (inPlace ? 80 : 60) * s / 4
            if edge == 0 && abs(b.x - x) < reach && b.y - y < 110 * s / 4 && grounded && chance(dt * (inPlace ? 1.6 : 2.5)) {
                hopV = (inPlace ? 300 : 360) * s / 4
            }
        }
    }

    /// Overlapping a pet that's resting, or one that's after the butterfly too.
    private func tooClose() -> Bool {
        world.pets.contains { o in
            o !== self && !o.inAir && o.edge == edge && (o.mode == .butterfly || o.isAsleep || o.inPlace)
                && hypot(o.x - x, o.y - y) < bodyHalf + o.bodyHalf
        }
    }

    func angryThink(_ dt: Double) {
        let m = NSEvent.mouseLocation
        if family == .cat {
            if modeT > 1.3 { go(floorTarget(x + (x > m.x ? 1 : -1) * 300, y), speed: 200, dt, run: true) }
            if modeT > 3.0 { say(["HMPH."], 1.5); setMode(.idle) }
        } else {
            if inAir { flyTo(CGPoint(x: m.x, y: m.y - 20), speed: 190, dt) }
            else { go(floorTarget(m.x, m.y), speed: 190, dt, run: true) }
            if modeT > 3.6 { say(["HMPH."], 1.5); setMode(.idle) }
        }
    }

    func huntThink(_ dt: Double) {
        if world.typingNow || world.videoPlaying { setMode(.idle); return }
        let m = NSEvent.mouseLocation
        huntT += dt
        switch huntPhase {
        case 0:
            face(toward: m, dead: 20)
            // near enough to pounce already: it stays there (heading for the far side of the cursor made it turn round every frame)
            let tx = floorTarget(m.x - CGFloat(facing) * 80 * s / 4, y)
            if abs(m.x - x) <= 80 * s / 4 || go(tx, speed: 30, dt) || huntT > 5 { huntPhase = 1; huntT = 0 }
            if abs(m.x - x) > 650 || m.y - y > 300 { spawn(.question, Double(head.x), Double(head.y) - 3, vy: -2, life: 1); setMode(.idle) }
        case 1:
            face(toward: m, dead: 20)
            if huntT > 1.3 {
                huntPhase = 2; huntT = 0
                hopV = 380 * s / 4
                leapV = CGFloat(facing) * max(120, min(320, abs(m.x - x) * 1.6)) * s / 4
            }
        case 2:
            if grounded && huntT > 0.15 {
                huntPhase = 3; huntT = 0
                let mp = mouthPoint()
                if hypot(m.x - mp.x, m.y - mp.y) < 70 {
                    say(["GOTCHA!"], 1.2)
                    hearts(2)
                    happiness = min(100, happiness + 3)
                } else {
                    spawn(.question, Double(head.x), Double(head.y) - 3, vy: -2, life: 1)
                }
            }
        default:
            if huntT > 1.0 { setMode(.idle); act = .sit; actT = 0; actDur = rnd(2, 4) }
        }
    }

    // MARK: Physics

    /// Not in the middle of a jump, nor crouching for one.
    var grounded: Bool { hopY == 0 && hopV == 0 }
    /// A fright: straight up, no crouch first, and quicker.
    private var jolted: Bool { t < scaredUntil || (mode == .social && social == .startled) || mode == .study }
    /// How fast time runs for it in a jump: the bigger the animal, the longer it's up there.
    private var jumpPace: Double {
        switch species {
        case .giraffe: return 0.85
        case .turtle: return 0.9
        case .redPanda, .goose, .shark: return 0.95
        case .rat: return 1.15
        case .parrot: return 1.05
        default: return 1
        }
    }
    private var crouchTime: Double { jolted || stillness == 2 ? 0 : hopV > 150 * s / 4 ? 0.1 : 0.05 }

    /// Legs bending before a jump, and giving as it lands.
    private func springLegs(_ p: inout Pose) {
        guard family != .bat, family != .turtle, riding == nil, p.prop == .none, [.stand, .leap, .walk].contains(p.stance) else { return }
        let since = t - landedAt, big = (hopV > 0 ? hopV : landedFrom) > 280 * s / 4
        let dip: Int
        if hopY == 0 && hopV > 0 { dip = crouched < 0.04 ? 1 : big ? 3 : 2 }
        else if grounded && since < 0.17 { dip = since < 0.08 ? (big ? 3 : landedFrom > 150 * s / 4 ? 2 : 1) : 1 }
        else { return }
        p.tilt = 0
        if isBird { p.stance = .stand; p.bob = min(2, dip) } else {
            p.stance = .stretch; p.bow = 0; p.low = dip; p.bob = family == .rodent ? min(2, dip) : 0
        }
    }

    func physics(_ dt: Double) {
        let fdt = CGFloat(dt)
        if let h = riding {
            if mode == .social, pal === h, h.pal === self, h.mode == .social, h.edge == 0, !h.inAir { ride(on: h); return }
            riding = nil; rideHop = 0; hopV = 0; climbing = 0    // the ride's over (picked up, food...): it drops down
            if mode != .held {                                   // beside the sheep, not into it
                let side: CGFloat = x >= h.x ? 1 : -1
                var land = floorClamp(h.x + side * (h.bodyHalf + bodyHalf + 6 * s))
                if abs(land - h.x) < h.bodyHalf { land = floorClamp(h.x - side * (h.bodyHalf + bodyHalf + 6 * s)) }
                if hopY > 4 * s && family != .bat {          // jumps off
                    hopV = 120 * s / 4
                    let pull = 1500 * s / 4
                    leapV = (land - x) / ((hopV + (hopV * hopV + 2 * pull * hopY).squareRoot()) / pull)
                } else { x = land }
            }
            if mode == .social, pal === h { endSocial() }        // and the scene ends with it
        }
        if family == .bat && mode == .social { hoverStep(dt); return }
        if mode != .cheer && (hopV != 0 || hopY > 0) {
            // a crouch to gather itself (not when it's startled), then up, with time running slower towards the top so it
            // hangs there a moment: as high and as far as ever, only never rushed
            hopTop = max(hopTop, abs(hopV))
            if hopY == 0 && crouched < crouchTime { crouched += dt } else {
                let time = fdt * CGFloat(jolted ? 1.1 : jumpPace) * (0.6 + 0.4 * min(1, abs(hopV) / hopTop))
                hopV -= 1500 * time * s / 4
                hopY += hopV * time
                if hopY <= 0 {
                    landedAt = t; landedFrom = hopTop
                    hopY = 0; hopV = 0; leapV = 0; crouched = 0; hopTop = 0
                } else if leapV != 0 {
                    if wallMode { p += leapV * time } else { x += leapV * time }
                }
            }
        } else { crouched = 0; hopTop = 0 }
        if mode == .held || mode == .glide || mode == .drift || inAir { return }
        if wallMode { placeOnPerimeter(); return }
        edge = 0
        let r = world.xRange(margin), inside = clamp(x, r.lowerBound, r.upperBound)
        if !(mode == .idle && act == .peek) { x = inside }          // (off the side of the screen, about to peek back round it)
        let fl = world.floorY(inside, y)
        if y > fl + 2 { startFalling() } else { y = fl }
    }

    // MARK: Particles

    func spawn(_ k: PKind, _ px: Double, _ py: Double, vx: Double = 0, vy: Double = 0, life: Double = 1.2, g: Double = 0, size: Int = 0) {
        particles.append(Particle(kind: k, x: px, y: py, vx: vx, vy: vy, life: life, gravity: g, size: size))
        if particles.count > 40 { particles.removeFirst() }
    }

    /// A landing: little clouds roll out over the floor to both sides, more and bigger ones the harder it was (1 to 3).
    func kickUpDust(_ hard: Int) {
        for side in [-1.0, 1] {
            for k in 0..<hard {
                spawn(.dust, Double(cx) + side * Double(11 + 3 * k), Double(g), vx: side * Double(hard * (7 + 5 * k)), vy: -Double(k) * 5, life: 0.36 + 0.07 * Double(k), size: max(0, hard - 1 - k))
            }
        }
    }

    func spawnDrop() {
        spawn(.drop, Double(head.x) + rnd(-4, 4), Double(head.y) - 6, vx: rnd(-1, 1), vy: -rnd(2, 4), life: 1.2)
    }

    func spawnBang() {
        spawn(.bang, Double(head.x) + 1, Double(head.y) - 3, vy: -3, life: 0.9)
    }

    func spawnZ() {
        let back = -Double(facing)
        spawn(.z, Double(head.x) + back * 2, Double(head.y) - 2, vx: back * 1.6, vy: -3.2, life: 2.6, size: chance(0.5) ? 1 : 0)
    }

    func hearts(_ n: Int) {
        for _ in 0..<n {
            spawn(.heart, Double(head.x) + rnd(-4, 4), Double(head.y) - 2 - rnd(0, 3), vx: rnd(-1.5, 1.5), vy: rnd(-6, -3.5), life: rnd(1.0, 1.6))
        }
    }

    func stars(_ n: Int) {
        for _ in 0..<n {
            spawn(.star, Double(head.x) + rnd(-3, 3), Double(head.y) - 2, vx: rnd(-9, 9), vy: rnd(-11, -4), life: rnd(0.6, 1.1), g: 18)
        }
    }

    func updateParticles(_ dt: Double) {
        // the shark trails bubbles while it swims about (or flops along)
        if species == .shark && (inAir || moving) && chance(dt * 1.8) {
            spawn(.bubble, Double(head.x + 5 * facing) + rnd(-1, 1), Double(head.y) + rnd(2, 6), vx: rnd(-1.5, 1.5), vy: -rnd(4, 7),
                  life: rnd(1.2, 2.0), size: chance(0.5) ? 1 : 0)
        }
        guard !particles.isEmpty else { return }
        let floorRow = Double(chh - 2)
        for i in particles.indices {
            particles[i].life -= dt
            particles[i].vy += particles[i].gravity * dt
            if particles[i].kind == .paper {            // up in a burst, then floating down from side to side
                let fall = particles[i].gravity < 0 ? -1.0 : 1.0
                particles[i].vy = fall * min(fall * particles[i].vy, 9)
                particles[i].vx *= max(0, 1 - dt * 1.4)
                particles[i].x = clamp(particles[i].x + sin(particles[i].life * 5 + Double(particles[i].size)) * 7 * dt, 4, Double(cw - 5))
                particles[i].y = max(particles[i].y, fall > 0 ? 3 : -6)          // not over the top of the window
            }
            particles[i].x += particles[i].vx * dt
            particles[i].y += particles[i].vy * dt
            if particles[i].kind == .z || particles[i].kind == .note || particles[i].kind == .bubble || particles[i].kind == .softHeart { particles[i].x += sin(particles[i].life * 4) * 0.05 }
            if particles[i].y > floorRow {
                particles[i].y = floorRow
                particles[i].vy = 0
                particles[i].vx *= 0.5
            }
        }
        particles.removeAll { $0.life <= 0 || $0.y < -6 }
    }

    // MARK: Things people do

    func celebrate(_ text: String) {
        celebrateText = text
        celebrateUntil = t + 2.4
        stars(8)
        world.synth.play("chime")
        happiness = min(100, happiness + 3)
    }

    func petted() {
        happiness = min(100, happiness + 6)
        blushUntil = t + 2.5
        hearts(3)
        world.synth.play(purr)
        if family == .cat && chance(0.6) { say(["PRRR"], 1.4) }
        switch mode {
        case .idle, .walk, .beg, .vocal:
            setMode(.petted)
            if family != .cat && chance(0.4) { say(["♥"], 1.5) }
        default:
            break
        }
    }

    func admire() {
        hearts(4)
        say([["CUTE!", "FANCY!", "SO STYLISH", "♥ ♥ ♥"].randomElement()!], 1.6)
        world.synth.play(species.cheer)
        if mode == .idle || mode == .walk { setMode(.petted) }
    }

    func transformed() {
        buildWindow()                                // a rat is smaller than the rest: its window changes size
        for _ in 0..<6 { spawn(.puff, Double(cx) + rnd(-10, 10), Double(chh - 10) - rnd(0, 14), vx: rnd(-4, 4), vy: rnd(-4, 0), life: 0.7) }
        stars(6)
        say(["TA-DA!"], 1.6)
        world.synth.play("poof")
        if inAir && !isBird { inAir = false; startFalling() }
        if !inAir && isBird && flyMode { takeOff() }
        if wallMode { p = perimeterP(nearX: x, y: y) }
        if isBird && edge != 0 { edge = 0; startFalling() }
        if species == .giraffe && !wallMode && mode != .held {        // it doesn't pop up on the floor: it comes down from the top
            let then = keepSleeping() ?? (mode == .study ? .study : afterLand)      // still napping or studying once it's down
            releaseFood()
            neckArrive()
            afterLand = then
        }
    }

    /// Follows the cursor around for as long as Settings says, or until you press the pin again.
    func comeHere() {
        world.lastPlay = t
        if following { followUntil = 0; say(["OKAY!"], 1.2); return }
        followUntil = world.followFor > 0 ? t + world.followFor : .infinity
        if napPending { afterLand = nil }
        forcedNap = false
        if isAsleep { setMode(.waking) }
        else if !inAir && (mode == .idle || mode == .listening || mode == .agenda) { setMode(.walk) }
        say(["COMING!"], 1.2)
    }

    /// Steers toward the cursor, stopping a little to the side of it so it never sits under the pointer and blocks clicks.
    func follow() {
        let m = NSEvent.mouseLocation
        let gap = 55 * s / 4
        if inAir {
            guard flyGoal == .wander else { return }
            let side: CGFloat = x < m.x ? -1 : 1
            flyTarget = CGPoint(x: m.x + side * gap * 1.3, y: max(m.y - 20, world.floorY(m.x, m.y) + 10))
            nextFlyPick = t + 1
            return
        }
        guard mode == .idle || mode == .walk else { return }
        let raw = ceilingMode ? floorTarget(m.x, m.y) : wallMode ? perimeterP(nearX: m.x, y: m.y) : m.x
        let d = trackDelta(raw)
        // several following: they line up behind each other on their side of the cursor, instead of all on one spot
        let line = world.pets.filter { q in
            guard q !== self, q.following, [.idle, .walk].contains(q.mode), let g = trackGap(to: q) else { return false }
            let theirs = d - g                                     // how far it still is from the cursor
            return theirs * d > 0 && (abs(theirs), q.petIndex) < (abs(d), petIndex)
        }
        let ahead = line.reduce(CGFloat(0)) { $0 + 2 * $1.bodyHalf + 6 * world.scale }
        var target = raw - (d > 0 ? 1 : -1) * (gap + ahead)
        if !wallMode { let r = world.xRange(margin); target = clamp(target, r.lowerBound, r.upperBound) }
        if world.typingBox != nil { target = roomy(target) }          // beside the box you're typing in, not in front of it
        let far = abs(trackDelta(target))
        if mode == .idle {
            if far > 40 { walkTarget = target; setMode(.walk) }
            else { face(toward: m) }
        } else {
            walkTarget = target
        }
        running = far > (world.followSpeed == 2 ? 60 : 220)
    }

    func toggleNap() {
        if napPending { forcedNap = false; afterLand = nil; return }      // changed your mind before it got down
        if isAsleep {
            forcedNap = false
            setMode(.waking)
        } else {
            forcedNap = true
            napUntil = world.napLength > 0 ? t + world.napLength : .infinity
            begin(.yawning)
        }
    }

    // MARK: The shark and its friends with gravity off

    /// Cruising past another pet, the shark gets noticed: a cat hisses, a dog barks, a bird or bat darts off.
    func sharkMeets() {
        for o in world.pets where o !== self && t - o.sharkSeenAt > 10 && o.mode != .held && !o.isAsleep
                                  && hypot(o.x - x, o.y - y) < 40 * s {
            o.sharkSeenAt = t
            o.noticeShark(self)
        }
    }

    /// What this pet does when the shark swims right by.
    func noticeShark(_ sh: Pet) {
        if species == .shark { hearts(1); say(["♥"], 0.9); return }
        switch family {
        case .cat: say([["HSS!", "*SWAT*"].randomElement()!], 1.0); world.synth.play(species.alarm)
        case .dog: say([species == .sheep ? "BAA!" : species == .giraffe ? "HUMMM!" : species == .fox ? "YIP!" : ["WOOF!", "WOOF WOOF!"].randomElement()!], 1.0); world.synth.play(species.vocal.sound)
        case .bird, .bat:
            say([family == .bat ? "EEP!" : eek], 0.9); world.synth.play(species.vocal.sound)
            if inAir {                                   // darts off out of its way
                let b = flyBounds(), away: CGFloat = x >= sh.x ? 1 : -1
                flyTarget = CGPoint(x: clamp(x + away * 60 * s, b.minX, b.maxX), y: clamp(y + (y >= sh.y ? 1 : -1) * 30 * s, b.minY, b.maxY))
                nextFlyPick = t + 2.5
            }
        default: say([species.vocal.word + "!"], 0.9)
        }
    }

    /// Now and then the shark picks a friend and swims a slow, playful lap round it, then says hi with hearts.
    func sharkCircles(_ dt: Double) -> Bool {
        if let f = circling {
            if t > circleUntil || f.mode == .held || !world.pets.contains(where: { $0 === f }) {
                circling = nil; nextFlyPick = t
                hearts(2); say([["♥", "HI!"].randomElement()!], 1.0); world.synth.play(species.cheer)
                return false
            }
            circleA += dt * 0.9
            let b = flyBounds()                                  // round it, but never off the screen
            cruiseTo(CGPoint(x: clamp(f.x + CGFloat(cos(circleA)) * 34 * s, b.minX, b.maxX),
                             y: clamp(f.y + CGFloat(sin(circleA)) * 22 * s, b.minY, b.maxY)), speed: 120, turn: 1.6, dt)
            return true
        }
        guard t > nextCircle else { return false }
        nextCircle = t + rnd(25, 50)
        guard let f = world.pets.filter({ $0 !== self && $0.mode != .held }).randomElement() else { return false }
        circling = f; circleUntil = t + 7.5
        circleA = atan2(Double(y - f.y), Double(x - f.x))      // join the lap from where it is
        f.say(["!"], 0.8)
        return true
    }

    // MARK: Friends (several pets at once)

    /// Now and then: walk over to another pet (to play, see Social.swift), or curl up next to a friend that's asleep.
    func friendThink() -> Bool {
        // gravity off it may be up a wall or on the ceiling: it climbs down to a friend on the bottom edge
        guard world.playTogether, !world.companions.isEmpty, t > nextSocial, !inPlace, !following, !inAir,
              (edge == 0 && onFloor) || edgeWalker, fullness > 20 else { return false }
        nextSocial = t + rnd(30, 75) * world.crowd
        let myArea = area()
        let friends = world.pets.filter { $0 !== self && ($0.freeToPlay || $0.isAsleep) && !$0.inAir && $0.edge == 0 && $0.onFloor
                                          && (abs($0.y - y) < 40 || (edgeWalker && $0.area() == myArea)) }
        guard let friend = friends.randomElement() else { return edgeWalker && meetDownstairs(myArea) }
        let gap = 24 * s
        let side: CGFloat = x < friend.x ? -1 : 1
        if friend.isAsleep {
            // snuggle up only when you're away (a pet that naps by itself wakes when you're back) and it's tired too
            guard energy < 75 && world.idleSecs > 60 else { return false }
            visiting = friend; napWithFriend = true
            walkTarget = friend.x + side * gap * 0.7
        } else {
            visiting = friend; napWithFriend = false
            walkTarget = floorClamp(friend.x + side * gap * 1.6)
            if !wallMode { walkTarget = roomy(walkTarget) }        // not on top of somebody else there
        }
        if wallMode { walkTarget = perimeterP(nearX: walkTarget, y: friend.y) }     // a spot on the edge track
        running = false
        setMode(.walk)
        return true
    }

    /// Gravity off and nobody free on the bottom edge: call over a friend from up the walls, and both climb down to meet there.
    func meetDownstairs(_ myArea: CGRect) -> Bool {
        guard let friend = world.pets.filter({ o in
            o !== self && o.edgeWalker && o.edge != 0 && !o.inAir && [.idle, .walk].contains(o.mode) && !o.inPlace && !o.following
                && o.stillness < 2 && t > o.scaredUntil && o.visiting == nil && o.pal == nil && o.area() == myArea
        }).randomElement() else { return false }
        let a = myArea, lo = a.minX + margin, hi = a.maxX - margin
        guard lo + 40 * s < hi else { return false }
        let mid = clamp((x + friend.x) / 2, lo + 20 * s, hi - 20 * s)
        let mine = mid + (x <= friend.x ? -1 : 1) * 14 * s, theirs = mid + (x <= friend.x ? 1 : -1) * 14 * s
        for (q, gx, o) in [(self, mine, friend), (friend, theirs, self)] {
            q.visiting = o; q.napWithFriend = false; q.running = false
            q.walkTarget = q.perimeterP(nearX: gx, y: a.minY)
            q.setMode(.walk)
        }
        friend.nextSocial = max(friend.nextSocial, t + 20)
        friend.say([["!", friend.species.vocal.word + "!"].randomElement()!], 0.9)
        return true
    }

    /// The rat keeps an eye out for the cats: one awake and close by on the floor makes it freeze with a squeak,
    /// hunched and shaking, then bolt the other way (see `bolt`).
    func ratWatch() -> Bool {
        guard family == .rodent, t > nextCatCheck, fleeFrom == nil, !fleeing, edge == 0, !inAir, onFloor, !following else { return false }
        nextCatCheck = t + 0.4
        guard [.idle, .walk, .eating, .ball, .butterfly, .social, .listening].contains(mode), pal == nil else { return false }
        guard let cat = world.pets.first(where: { $0 !== self && $0.family == .cat && !$0.isAsleep && $0.edge == 0 && !$0.inAir
                                                   && abs($0.y - y) < 40 && abs($0.x - x) < 48 * s && $0.pal == nil }) else { return false }
        // a cat that's free to play notices it too: crouches, wiggles and pounces, and the chase is on (see `mouseScene`)
        let hideout = refugeSheep(from: cat)
        if world.playTogether && cat.freeToPlay && !cat.inPlace && !inPlace && mode != .eating && t > cat.nextSocial
            && chance(hideout == nil ? 0.7 : 0.3) {
            releaseFood()
            cat.start(.mouse, with: self, plot: 3)
            return true
        }
        panic(from: cat)
        cat.noticeRat(self)
        return true
    }

    func panic(from cat: Pet) {
        if mode == .social { endSocial() }
        releaseFood()
        spawnBang()
        say([["EEK!", "SQUEAK!", "EEP!"].randomElement()!], 1.2)
        world.synth.play(species.cheer)
        facing = cat.x > x ? 1 : -1               // frozen, staring at it
        if !inPlace { hopV = 200 * s / 4 }
        scaredUntil = t + rnd(0.6, 1.0)
        fleeFrom = inPlace ? nil : cat           // staying put: it just cowers
        setMode(.idle); act = .stand; actT = 0; actDur = 2
    }

    /// A sheep the rat could run to and hide on top of: awake, free, on the same floor, not too far, and not past the cat.
    func refugeSheep(from cat: Pet) -> Pet? {
        guard world.playTogether, !inPlace else { return nil }
        return world.pets.filter { o in
            o.species == .sheep && o.freeToPlay && !o.inPlace && abs(o.y - y) < 40 && abs(o.x - x) < 150 * s
                && !((o.x - x) * (cat.x - x) > 0 && abs(cat.x - x) < abs(o.x - x))
        }.min { abs($0.x - x) < abs($1.x - x) }
    }

    /// The sheep the rat was just dropped onto (anywhere on its fleece), if it's free for a rider.
    func sheepUnder() -> Pet? {
        world.pets.first { o in
            // anywhere over its fleece or above its head, while it's standing about, walking, listening to music
            // or napping (a nap it chose; one you asked for from the menu isn't interrupted)
            o !== self && o.species == .sheep && !o.inAir && o.edge == 0 && o.pal == nil && o.visiting == nil
                && ([.idle, .walk, .listening, .watching, .petted].contains(o.mode) || (o.isAsleep && !o.forcedNap))
                && abs(o.x - x) < o.bodyHalf + 10 * s && y >= o.y - 8 * s && y <= o.y + 90 * o.s
        }
    }

    /// Dropped onto the sheep: no walking over and no boop, it lands in the fleece and scrambles the rest of the way
    /// up onto its head, then sits up there like on any other ride.
    func hopOnto(_ sheep: Pet) {
        vx = 0; vy = 0; umbrella = false; fleeFrom = nil; fleeing = false
        start(.ride, with: sheep, plot: 2)
        socialGoal = nil; sheep.socialGoal = nil
        stage = 2; stageT = 0.25                                     // already halfway up
        sheep.join(.carry, self); join(.ride, sheep)
        riding = sheep; rideStart = x; rideHop = 0.5
        facing = sheep.x > x ? 1 : -1
        panel.orderFrontRegardless()                                 // drawn in front of the sheep
        world.synth.play(species.cheer); say(["HUP!"], 0.8)
    }

    /// A busy cat still looks over when the rat squeaks at it.
    func noticeRat(_ r: Pet) {
        guard mode == .idle, !isAsleep else { return }
        if abs(r.x - x) > 2 { facing = r.x > x ? 1 : -1 }
        say([["?", "MRRP?", "!"].randomElement()!], 1.2)
        world.synth.play(mrrp)
    }

    /// Runs for it, away from the cat (or past it, back the other way, when there's no room left behind it).
    func bolt(from cat: Pet) {
        guard !inPlace else { fleeFrom = nil; fleeing = false; return }
        if let sheep = refugeSheep(from: cat) {                 // the sheep's right there: up onto its head to hide!
            fleeFrom = nil; fleeing = false
            start(.ride, with: sheep, plot: 1)
            socialSpeed = 160; socialRun = true
            nextCatCheck = t + 3
            return
        }
        var dir: CGFloat = x >= cat.x ? 1 : -1
        var gx = floorClamp(x + dir * CGFloat(rnd(260, 420)) * s / 4)
        if abs(gx - x) < 60 * s / 4 { dir = -dir; gx = floorClamp(x + dir * CGFloat(rnd(320, 480)) * s / 4) }
        walkTarget = wallMode ? perimeterP(nearX: gx, y: y) : gx
        fleeing = true; dashing = false
        nextCatCheck = t + 3
        setMode(.walk)
    }

    /// Music starting mid-nap makes it jump awake (a setting: off, it sleeps through music). It reacts the moment it can:
    /// right away, or once the menu you pressed play in closes (the pet holds still while it's open).
    func startledByMusic() -> Bool {
        guard world.startleOnMusic, world.musicPlaying, world.musicStartedAt > t - modeT else { return false }
        forcedNap = false
        spawnBang()
        say([family == .cat ? eek : species == .sheep ? "MEEEH!" : species == .giraffe ? "HMPF!!" : family == .dog ? "YIKES!" : isBird ? "AAAH!" : "EEK!"], 1.6)
        world.synth.play(species.alarm)
        hopV = 260 * s / 4                     // a jolt, then it shrinks down and trembles
        scaredUntil = t + 2.4
        for i in 0..<3 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35 + Double(i) * 0.45) { [weak self] in self?.spawnDrop() } }
        setMode(.idle)
        act = .stand; actT = 0; actDur = 2.4
        return true
    }

    func showAgenda(_ lines: [String], for dur: Double? = nil, prop: Prop = .calendar) {
        agendaProp = prop
        agendaUntil = t + (dur ?? max(5, 1.6 * Double(lines.count)))
        if !lines.isEmpty { say(lines, agendaUntil - t) }
        if inAir { return }
        begin(.agenda)
    }

    /// Water reminder: sits and holds up a glass.
    func offerWater(for dur: Double) { showAgenda([], for: dur, prop: .glass) }

    /// You had some water: it has a sip too, happily.
    func drink() {
        drinkUntil = t + 1.6
        showAgenda([], for: 2.6, prop: .glass)
        hearts(3)
        for i in 0..<3 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3 + Double(i) * 0.3) { [weak self] in self?.spawnDrop() } }
        happiness = min(100, happiness + 4)
    }

    func putAway() { if mode == .agenda { agendaUntil = t } }

    // MARK: Mouse

    func mouseDown() {
        world.lastPlay = t
        noticedUntil = t + 0.6
        let m = Pet.testMouse ?? NSEvent.mouseLocation
        poppedOne = popBalloon(at: m)
        if poppedOne { return }
        downAt = m
        dragging = false
        grab = CGPoint(x: m.x - x, y: m.y - y)
        samples = [(now(), m)]
    }

    /// A click on one of the tortoise's balloons, in the air or just after it's landed, pops it. With the last one gone in
    /// the air it drops, and from high up it comes down like a comet.
    func popBalloon(at m: CGPoint) -> Bool {
        guard species == .turtle, umbrella || balloons else { return false }
        let k = turtleKnot(cx: cx, g: g)
        let reach = balloonSpots(sway: sin(t * 2), big: floating?.art != nil).enumerated().filter { popAt.indices.contains($0.offset) && popAt[$0.offset] > t }.map { i, b -> (Int, CGFloat) in
            let c = cellToScreen(localX(k.x + b.dx) + 0.5, Double(k.y + b.dy) + 0.5)
            return (i, hypot(m.x - c.x, m.y - c.y))
        }
        guard let hit = reach.min(by: { $0.1 < $1.1 }), hit.1 < 7 * s else { return false }
        popAt[hit.0] = t - 0.001
        world.synth.play("pop")
        guard umbrella, !popAt.contains(where: { $0 > t }) else { return true }
        umbrella = false; tumbling = true
        let a = area(), high = y - world.floorY(x, y)
        if high > min(240 * s / 4, a.height * 0.35) {
            comet = true
            facing = x < a.midX ? 1 : -1                  // slanting down across the screen, towards the middle
            vx = CGFloat(facing) * 330 * s / 4
        }
        say([comet ? "AAAAH!" : "UH OH"], 1.2)
        return true
    }

    func mouseDragged() {
        guard let d = downAt else { return }
        let m = NSEvent.mouseLocation
        // Fullscreen: it stays up on the top edge; dragging only slides it along
        if ceilingMode && !isBird && family != .bat && (edge == 2 || sliding) {
            if !dragging && hypot(m.x - d.x, m.y - d.y) > 9 {
                dragging = true; sliding = true
                releaseFood()
                setMode(.idle); act = .stand; actT = 0; actDur = 2
                world.closePopover()
            }
            guard sliding else { return }
            let top = topSpan()
            p = clamp(perimeterP(nearX: m.x, y: area().maxY), top.lowerBound, top.upperBound)
            placeOnPerimeter()
            place()
            return
        }
        if !dragging && hypot(m.x - d.x, m.y - d.y) > 9 {     // a slightly wobbly click is still a click
            dragging = true
            hopY = 0; hopV = 0; leapV = 0; shake = 0; lastDir = 0
            forcedNap = false; afterLand = nil
            releaseFood()
            edge = 0
            inAir = false
            umbrella = false
            // held by the scruff, just above the head; the tortoise pulls into its shell, so it's held by the shell,
            // which sits behind where its head was
            grab = species == .turtle ? CGPoint(x: CGFloat(-8 * facing) * s, y: 11 * s) : CGPoint(x: 0, y: (isBird ? 14 : 22) * s)
            setMode(.held)
            if species == .giraffe { neckGrabbed(at: m) }
            world.synth.play(species == .goose ? "honk" : species.cheer)
            say([chance(0.5) ? "HEY!" : "WHEE!"], 1.2)
            world.closePopover()
        }
        guard dragging else { return }
        if species != .giraffe {                  // (held by the head: neckHeld)
            x = m.x - grab.x
            y = m.y - grab.y
        }
        let n = now()
        if let last = samples.last {
            let dx = m.x - last.1.x
            let dir = dx > 6 ? 1 : (dx < -6 ? -1 : 0)
            if dir != 0 && dir != lastDir {
                if lastDir != 0 { shake += 1 }
                lastDir = dir
            }
        }
        samples.append((n, m))
        samples.removeAll { n - $0.0 > 0.12 }
    }

    func mouseUp(clicks count: Int) {
        defer { downAt = nil }
        if poppedOne { poppedOne = false; return }
        if sliding { sliding = false; dragging = false; return }
        guard dragging else {
            // Wait a beat before reacting: if a second click comes it's a double-click (the calendar), and the pet
            // mustn't hop or move in between or the second click would miss it.
            let m = NSEvent.mouseLocation, n = now()
            if let last = lastClick, n - last.at < NSEvent.doubleClickInterval, hypot(m.x - last.pt.x, m.y - last.pt.y) < 24 {
                lastClick = nil
                pendingClick?.cancel(); pendingClick = nil
                world.petDoubleClicked()
            } else {
                lastClick = (n, m)
                pendingClick?.cancel()
                let job = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    if self.world.notice != nil { self.world.openNotice(); return }     // the bell is ringing: go there
                    self.clicked(); self.world.petClicked()
                }
                pendingClick = job
                DispatchQueue.main.asyncAfter(deadline: .now() + min(NSEvent.doubleClickInterval, 0.3), execute: job)
            }
            return
        }
        dragging = false
        let n = now()
        let recent = samples.filter { n - $0.0 < 0.1 }
        if let f = recent.first, let l = recent.last, l.0 - f.0 > 0.01 {
            vx = clamp((l.1.x - f.1.x) / CGFloat(l.0 - f.0), -2200, 2200)
            vy = clamp((l.1.y - f.1.y) / CGFloat(l.0 - f.0), -2200, 2200)
        } else {
            vx = 0; vy = 0
        }
        apexY = y
        if species == .rat, let sheep = sheepUnder() { hopOnto(sheep); return }      // dropped on the sheep: up it goes
        if isBird {
            inAir = true
            flyGoal = (world.gravity && !world.fullscreenUp) || afterLand != nil ? .land : .wander     // asked to nap or read while in your hand: it lands to
            if species == .shark { sharkThrown() }
            setMode(.fly)
        } else if !wallMode {
            umbrella = false
            if species == .giraffe { neckLetGo(CGVector(dx: vx, dy: vy)) }
            setMode(.glide)
        } else {
            setMode(.drift)
        }
    }

    func clicked() {
        clicks.append(t)
        clicks.removeAll { t - $0 > 2.5 }
        if mode == .idle && act == .press {                // its paw was up against the glass: a high five
            hearts(3); stars(4); say(["HIGH FIVE!"], 1.2); world.synth.play(species.cheer)
            highFiveAt = t
            happiness = min(100, happiness + 4); actDur = actT + 1.6
            return
        }
        switch mode {
        case .study where studyState == 2:
            startleStudying()
            return
        case .study:                                   // reading: a quiet happy answer, without leaving its book
            hearts(1); blushUntil = t + 1.5
            say([["♥", "HI!", "*SMILES*", "SHH... READING"].randomElement()!], 1.2)
            world.synth.play(purr)
            happiness = min(100, happiness + 1)
            return
        case .sleeping, .yawning, .catnap:
            forcedNap = false
            setMode(.waking)
            return
        case .held:
            return
        case .glide, .drift:
            say(["WHEE!"], 0.9); return
        case .eating:
            hearts(1); say(["NOM!"], 0.8); return
        case .cheer:
            hearts(2)
            return
        case .landing, .dizzy, .waking:
            spawnBang(); world.synth.play(species.vocal.sound); return
        default:
            break
        }
        if inAir {                                   // flying: answer without dropping out of the sky
            say([species.vocal.word + "!"], 0.9)
            world.synth.play(species.vocal.sound)
            return
        }
        if family == .bat && edge == 2 && clicks.count <= 2 && !inPlace && chance(0.6) {      // a hanging bat: off for a little loop
            say(["WHEE!"], 1); world.synth.play(species.cheer); swoop(home: false); return
        }
        if clicks.count >= 5 {
            clicks.removeAll()
            setMode(.angry)
            let hiss = family == .cat
            say([hiss ? "HISS!" : "\(species.vocal.word)!!"], 1.4)
            world.synth.play(species.alarm)
            happiness = max(0, happiness - 3)
            return
        }
        setMode(.vocal)
        modeT = 0
        say([species.vocal.word + "!"], 0.9)
        world.synth.play(species.vocal.sound)
        happiness = min(100, happiness + 1)
    }

    /// Lets clicks through everywhere except the pet itself; detects petting (stroking with the cursor).
    static var testMouse: CGPoint?                  // stands in for the cursor in --boop-test

    func updateMouse(_ dt: Double) {
        let m = Pet.testMouse ?? NSEvent.mouseLocation
        if hypot(m.x - lastMouse.x, m.y - lastMouse.y) > 1.5 { cursorMovedAt = t }
        defer { lastMouse = m }
        updateHover()
        petCooldown -= dt
        if mouseInside && !dragging && !umbrella && NSEvent.pressedMouseButtons == 0 {
            strokeDist += hypot(m.x - lastMouse.x, m.y - lastMouse.y)
            strokeIdle = 0
            if strokeDist > 280 * s / 4 && petCooldown <= 0 && world.popoverPet !== self {
                strokeDist = 0
                petCooldown = 1.5
                petted()
            }
        } else {
            strokeIdle += dt
            if strokeIdle > 0.7 { strokeDist = 0 }
        }
    }

    /// Catch clicks only over the pet itself; everywhere else they go to the app underneath.
    func updateHover() {
        guard panel != nil else { return }
        guard let r = hitRectScreen() else {              // out of sight (behind your call): nothing to click
            mouseInside = false
            if !panel.ignoresMouseEvents { panel.ignoresMouseEvents = true }
            return
        }
        // a little extra margin once inside, so the edge never flickers
        let inside = r.insetBy(dx: mouseInside ? -8 : -2, dy: mouseInside ? -8 : -2).contains(Pet.testMouse ?? NSEvent.mouseLocation)
            && seeThrough < 0.5             // faded in front of what you're typing: clicks go to the text
            && !booping                     // its nose is right by your cursor: your clicks still go where you're pointing
        mouseInside = inside
        let ignore = !(inside || dragging || downAt != nil || now() - (lastClick?.at ?? -10) < 0.7)
        if panel.ignoresMouseEvents != ignore { panel.ignoresMouseEvents = ignore }
    }

    // MARK: Drawing

    func makePose() -> Pose {
        var p = Pose()
        let blink = t < blinkUntil
        let flapFast = Int(mt / 0.125) % 2 == 0
        let wag = family == .dog && (mode == .petted || mode == .vocal || mode == .ball || mode == .eating || mode == .landing
                                     || (mode == .idle && happiness > 70 && (act == .stand || act == .sit)))
        p.outfit = outfit.today
        p.phones = world.musicPlaying
        p.eyes = blink ? .closed : .open
        p.tail = t * 1.6
        if wag && !species.hoofed {
            let k = mode == .idle ? idleWag : 1
            if k > 0 { p.wag(t, species, k) }
        }
        p.bob = isBird ? (mt.truncatingRemainder(dividingBy: 1.8) < 0.9 ? 0 : 1) : 0
        if family == .dog && !blink && (wag || mode == .walk) { p.mouth = .tongue }
        if moving {
            p.stance = .walk
            p.phase = walkT * (running ? 16 : 9)
            if species == .sheep { p.phase = walkT * (running ? 11 : 8) }        // its hops stay bouncy, not a jitter, when it runs
            p.running = running
            if isBird { p.bob = sin(p.phase * 2) > 0.3 ? 1 : 0; p.headDX = sin(p.phase * 2) > 0 ? 1 : 0 }
        }
        if inAir {
            p.stance = .fly
            p.arm = [Arm.raised, .rest, .down, .rest][Int(flapT / 0.08) % 4]
            p.bob = 0; p.headDX = 0
            if species == .shark {
                p.phase = mt * 3.2                                     // swimming: slow, strong strokes of its tail
                // one rule for which way the swimming shark points, whatever else turned it: seen from above, it simply
                // turns its whole body to point its nose the way it's moving, any way round, easing round smoothly.
                // It's never mirrored (see `render`), so it can't flip over or look warped
                if abs(vx) > 5 { facing = vx > 0 ? 1 : -1 }
                if hypot(vx, vy) > 12 {
                    var d = atan2(Double(vy), Double(vx)) - sharkPitch
                    while d > Double.pi { d -= 2 * Double.pi }
                    while d < -Double.pi { d += 2 * Double.pi }
                    sharkPitch += d * (1 - exp(-6 * max(0, t - sharkPitchAt)))
                    if sharkPitch > Double.pi { sharkPitch -= 2 * Double.pi } else if sharkPitch < -Double.pi { sharkPitch += 2 * Double.pi }
                }
                sharkPitchAt = t
                p.pitch = sharkPitch
            }
        }
        switch shuffleTo != nil && moving ? .walk : mode {           // stepping aside: it walks there, then settles again
        case .idle:
            if !inAir { idlePose(&p) }
        case .walk:
            if isAsleep { p.eyes = .half }
        case .fly:
            if inAir && world.musicPlaying { airDance(&p) }        // dancing on the wing
        case .typing:
            let tapping = t < world.tapUntil
            p.stance = .sit; p.prop = .laptop; p.bob = 0; p.tailUp = false
            p.arm = tapping ? .tap : .forward
            switch species {
            case .goose: p.headDX = 2; p.headDY = 7 + (tapping ? 1 : 0)
            default: p.headDY = tapping ? 1 : 0; if family == .dog { p.mouth = .closed }
            }
            if species == .parrot { p.blush = true; p.eyes = tapping ? .happy : .open }        // a happy little typist
            if family == .turtle { p.stance = .upright; p.phase = t; p.headDY = 0 }             // sits up with its laptop on its lap
            if t < celebrateUntil {
                if isBird { p.arm = flapFast ? .raised : .rest } else { p.headDX = Int(mt / 0.2) % 2 }   // a happy wiggle, paws stay down
                p.eyes = .happy; p.mouth = .open; p.headDY = 0
            }
        case .party: partyPose(&p, blink: blink)
        case .cheer: cheerPose(&p)
        case .snow: snowPose(&p, blink: blink)
        case .watching:
            if moving { break }
            if cozyMovie {
                p.stance = .sit; p.prop = .cocoa; p.bob = 0; p.tailUp = false
                p.sip = stillness == 2 ? 0 : Int((sipping * Double(sipSteps)).rounded()); p.ate = sipping < 1 && sipTurned
                p.steam = stillness == 2 ? 0 : Int(popT * 3)
                p.eyes = p.sip > sipSteps / 2 ? .happy : blink ? .closed : .up
                break
            }
            p.stance = .sit; p.prop = .popcorn; p.bob = 0; p.tailUp = false
            p.arm = isBird ? .forward : .rest
            if family == .dog { p.mouth = .closed }
            if outfit.drink != nil {                       // a drink: no munching, a sip now and then
                p.sip = stillness == 2 ? 0 : Int((sipping * Double(sipSteps)).rounded())
                p.steam = stillness == 2 ? 0 : Int(popT * 3)
                p.eyes = species == .goose && p.sip > 0 ? .open : p.sip > sipSteps / 2 ? .happy : blink ? .closed : .up
                break
            }
            let cyc = popT.truncatingRemainder(dividingBy: 3.4)
            if cyc < 2.05 {
                p.eyes = blink ? .closed : .up
                if species == .goose { p.headDY = -1 }
                if cyc < 1.0 { p.mouth = Int(cyc * 6) % 2 == 0 ? .open : .closed }
            } else if cyc < 2.45 {
                switch species {
                case .goose: p.headDX = 4; p.headDY = 11; p.eyes = .open; p.mouth = .open        // its open beak in it
                default: p.arm = .scoop
                }
                if species == .sheep { p.mouth = Int(cyc * 6) % 2 == 0 ? .open : .closed }
            } else if species == .sheep && cyc < 3.1 {
                p.arm = .scoop; p.mouth = Int(cyc * 6) % 2 == 0 ? .open : .closed        // its nose stays down, munching off the top
            } else {
                p.eyes = .up
                if !isBird { p.arm = .toMouth } else if species == .goose { p.headDY = -1 }
                p.mouth = Int(cyc * 6) % 2 == 0 ? .open : .closed
            }
        case .listening:
            if moving { break }
            if stoppedAt != nil {                   // a menu or card is open: sat (or stood) quietly, never stuck mid-jump
                p.stance = isBird || [.turtle, .bat].contains(family) || species == .shark || species == .giraffe ? .stand : .sit
                break
            }
            dance(&p, blink: blink)
        case .agenda:
            p.stance = .sit; p.prop = agendaProp; p.arm = isBird ? .forward : .hold; p.tailUp = false; p.bob = 0
            if family == .dog { p.mouth = .closed }
            if agendaProp == .glass && t < drinkUntil { p.arm = isBird ? .forward : .toMouth; p.eyes = .happy; p.headDY = isBird ? 1 : 0 }
            else if agendaProp == .glass { p.eyes = .open; p.tail = mt * 3; p.tailUp = true }
        case .yawning:
            if isBird {
                if modeT < 1.6 { p.mouth = .open; p.eyes = .closed; p.headDY = -2; p.arm = .raised }
                else { p.stance = .sit; p.bob = 0; p.eyes = Int(modeT * 2.5) % 2 == 0 ? .closed : .half; birdSleepHead(&p, k: min(1, (modeT - 1.6) / 1.8)) }
            } else {
                if modeT < 1.8 { p.stance = .sit; p.mouth = .open; p.eyes = .closed; p.tailUp = false }
                else if modeT < 3.0 { p.stance = .lie; p.eyes = Int(modeT * 2.5) % 2 == 0 ? .closed : .half }
                else { p.stance = .curl; p.eyes = .closed }
            }
            p.nightcap = world.isNight && modeT > 3.0
        case .sleeping, .catnap:
            p.eyes = .closed
            p.bob = mt.truncatingRemainder(dividingBy: 3.2) < 1.6 ? 0 : 1
            if isBird { p.stance = .sit; birdSleepHead(&p, k: 1) } else { p.stance = .curl }
            p.nightcap = mode == .sleeping && world.isNight
            p.blush = t < blushUntil
        case .waking:
            // every wake-up is one flowing move, with nothing jumping from one pose to the next
            func ease(_ a: Double, _ b: Double) -> Double { let k = clamp((modeT - a) / (b - a), 0, 1); return k * k * (3 - 2 * k) }
            if isBird || family == .bat {
                // its head comes up, then it stands up, reaches up tall with its wings out and a yawn, and settles again
                p.eyes = modeT < 0.15 ? .closed : modeT < 0.5 ? .half : .open
                if modeT < 1 && family != .bat {
                    p.stance = .sit; p.bob = 0; birdSleepHead(&p, k: 1 - ease(0.3, 0.95)); p.nightcap = wokeCapped && modeT < 0.4
                    if species == .goose && modeT > 0.3 { p.headDY = Int((12 * (1 - ease(0.3, 0.95))).rounded()) }
                } else {
                    let up = ease(1.2, 1.7) - ease(2.6, 3.1)
                    p.bob = family == .bat ? 0 : Int((2 * (1 - ease(1, 1.25))).rounded())
                    if family == .bat { p.nightcap = wokeCapped && modeT < 0.4; p.headDY = Int(up.rounded()); p.fan = min(1, up); p.wings = up > 0.15 ? 3 : 0 }      // hanging: both wings unwrapped
                    else { p.headDY = -Int((3 * up).rounded()); p.arm = modeT > 1.45 && modeT < 2.75 ? .raised : .rest }
                    p.mouth = modeT > 1.7 && modeT < 2.5 ? .open : .closed
                    if species == .shark { p.mouth = .open }                          // it grins all the way through
                    if up > 0.6 { p.eyes = .closed } else if species != .shark && modeT > 3.3 && modeT < 3.45 { p.eyes = .closed }
                }
            } else if family == .turtle {
                // slowly: its head comes up off the ground, then up on straight legs with its neck out, and down again
                let up = ease(1.1, 1.8) - ease(2.6, 3.3)
                p.bob = 0; p.stance = modeT < 0.4 ? .curl : .stand; p.nightcap = wokeCapped && modeT < 0.4
                p.eyes = modeT < 0.2 ? .closed : modeT < 0.5 ? .half : up > 0.6 ? .closed : .open
                p.headDY = Int((2 * (1 - ease(0.4, 1)) - 2 * up).rounded()); p.headDX = Int(up.rounded()); p.rise = Int((2 * up).rounded())
                p.mouth = modeT > 1.7 && modeT < 2.5 ? .open : .closed
            } else if family == .rodent || species.hoofed {
                // the same for the short-legged and the hoofed ones: up off the floor, a stretch, and down into a sit
                p.bob = 0; p.mouth = .closed
                if modeT < 0.45 { p.stance = .curl; p.eyes = modeT > 0.2 ? .half : .closed; p.nightcap = wokeCapped }
                else if modeT < 0.95 { p.stance = .lie; p.eyes = .open }
                else {
                    p.stance = .stretch; p.low = Int((3 * (1 - ease(0.95, 1.25) + ease(3.45, 3.8))).rounded())
                    p.bow = ease(1.25, 1.8) - ease(2.6, 3.1)
                    if family == .rodent { p.bob = min(2, p.low) }
                    p.eyes = p.bow > 0.4 ? .closed : modeT > 3.2 && modeT < 3.35 ? .closed : .open
                    p.mouth = modeT > 1.8 && modeT < 2.5 ? .open : .closed
                }
            } else {
                // eyes open, head up, onto its feet, down into a long stretch with a yawn, up again
                // and its rump sinks into a sit
                p.bob = 0; p.mouth = .closed; p.tailUp = modeT > 1.1 && modeT < 3.4
                if modeT < 0.4 { p.stance = .curl; p.eyes = modeT > 0.15 ? .half : .closed; p.nightcap = wokeCapped }
                else if modeT < 0.95 { p.stance = .lie; p.eyes = .wide }
                else {
                    p.stance = .stretch; p.low = Int((3 * (1 - ease(0.95, 1.25))).rounded())
                    p.bow = ease(1.25, 1.8) - ease(2.6, 3.1) - ease(3.4, 3.8)
                    p.eyes = p.bow > 0.4 ? .closed : modeT > 3.2 && modeT < 3.35 ? .closed : .open
                    p.mouth = modeT > 1.8 && modeT < 2.5 ? .open : .closed
                }
            }
        case .eating:
            if moving { p.eyes = .wide; break }
            if let f = food, world.gravity, !wallMode, !f.onGround || f.held {
                p.eyes = .up
                if species == .goose { p.headDY = -2 }
                if species == .giraffe { p.stretch = Int(clamp((f.y - y) / s - 24, 0, 14)) }      // up on its neck towards it
                break
            }
            let k = t - peckStart
            let chew: Mouth = k < 0.5 && Int(k * 12) % 2 == 0 ? .open : .closed
            switch species {
            case .goose:
                if k < 0.22 { p.headDX = 4; p.headDY = 24; p.eyes = .closed } else { p.headDX = 3; p.headDY = 12; p.eyes = .happy; p.mouth = chew }
            case .bat:                 // nibbles on the wing (or hanging)
                p.eyes = .happy; p.mouth = chew
            case .redPanda:            // sits up and eats from its paw, the way red pandas hold bamboo
                p.stance = .sit; p.tailUp = false; p.eyes = .happy; p.mouth = chew; p.arm = k < 0.3 ? .scoop : .toMouth
            default:
                p.stance = .eat; p.eyes = .happy; p.headDY = k < 0.22 ? 1 : 0; p.mouth = chew
            }
        case .refusing:
            p.eyes = .closed
            if !isBird { p.stance = .sit; p.tailUp = false; p.mouth = .closed } else if species == .goose { p.headDY = -1 }
        case .ball:
            if t < kickUntil {
                if !isBird { p.stance = .leap; p.eyes = .wide }
                else if !inAir { p.headDX = 3; p.headDY = species == .goose ? 5 : 2; p.mouth = .open; p.arm = .raised; p.eyes = .wide }
            } else if !moving {
                p.eyes = .wide
            }
        case .tired:
            p.stance = .sit; p.eyes = .closed; p.bob = 0; p.tailUp = false
            p.mouth = Int(mt / 0.22) % 2 == 0 ? (family == .dog ? .tongue : .open) : .closed
        case .butterfly:
            p.eyes = .up
            if !isBird { p.tail = mt * 4 } else if !inAir { if species == .goose { p.headDY = -3 }; if hopY > 0 { p.arm = flapFast ? .raised : .rest } }
        case .vocal:
            if isBird {
                p.mouth = Int(modeT / 0.15) % 2 == 0 ? .open : .closed
                if !inAir { p.arm = species == .shark || flapFast ? .raised : .rest; p.headDX = species == .goose ? 2 : 1; p.eyes = .wide }
            } else {
                p.stance = moving ? .walk : .sit; p.mouth = modeT < 0.6 ? .open : .closed; p.eyes = .happy; p.tailUp = true
            }
        case .angry:
            if !isBird {
                if modeT < 1.3 { p.stance = .crouch; p.earsFlat = true; p.mouth = .open; p.eyes = .angry }
                else { p.earsFlat = true; p.eyes = .angry; p.tailUp = false; p.mouth = .closed }
            } else {
                p.eyes = .angry; p.mouth = Int(mt / 0.16) % 2 == 0 ? .open : .closed
                if !inAir { p.headDX = species == .goose ? 6 : 2; p.headDY = species == .goose ? 8 : 2; p.arm = flapFast ? .raised : .rest }
            }
        case .petted:
            p.eyes = .happy; p.blush = true
            if isBird { p.headDY = 1; p.bob = Int(mt / 0.2) % 2; p.arm = Int(mt / 0.25) % 2 == 0 ? .raised : .rest }
            else {
                p.stance = family == .dog ? .upright : .sit; p.tailUp = true; p.headDX = Int(mt / 0.3) % 2
                switch species {
                case .fox: p.stance = .crouch; p.earsFlat = true; p.mouth = .open; p.headDX = 0     // low, ears back, tail sweeping: a fox's hello
                case .turtle: p.stance = .stretch; p.rise = 2; p.headDX = 0             // up tall, neck out, for more
                case .redPanda, .rat, .sheep, .bat, .dalmatian: break
                default: p.headDX = 0; p.knead = Int(mt / 0.7) % 2 + 1                  // cats tread with their paws
                }
            }
        case .beg:
            p.eyes = .sad
            if isBird { if species == .goose { p.headDY = 3; p.headDX = 1 }; if fullness < 10 { p.stance = .sit; p.bob = 0 } }
            else { p.stance = family == .dog ? .upright : .sit; p.tailUp = false; p.mouth = modeT < 0.8 ? .open : .closed }
        case .held:
            p.stance = .held; p.bob = 0; p.headDX = 0
            p.phase = mt * 6
            if isBird {
                p.arm = flapFast ? .raised : .rest; p.eyes = .wide
                p.mouth = Int(mt / 0.4) % 3 == 0 ? .open : .closed
            } else {
                p.eyes = modeT < 0.6 ? .wide : (Int(mt / 1.5) % 3 == 0 ? .closed : .happy)
                p.mouth = modeT < 0.6 ? .open : (family == .dog ? .tongue : .closed)
            }
        case .glide where species == .giraffe:                  // feet first; its head follows once they're down
            p.bob = 0; p.mouth = .closed
            p.stance = feetDown ? .stand : .held
            p.phase = t * 14
            p.eyes = feetDown && neck < 10 ? .happy : .wide
        case .glide where species == .sheep:
            // bounding down: tucked up just after it springs, hooves reaching down as it drops to the next ledge
            // on a ledge: knees bent as it lands, then standing to look down for the next one
            // (goats come down front hooves first, using their front legs as brakes: reaching down as it drops,
            // knees bending as it lands, a moment to steady itself, then it looks down for the next ledge)
            if onLedge && floating == .pillow {
                // it flops down into the cushion, legs and all, and gets up again as that pushes back
                let k = t - cloudLandT, left = perchUntil - t
                p.stance = k < 0.05 || left < 0.07 ? .crouch : .lie
                p.eyes = k < 0.05 ? .open : .happy
                p.bob = nestle > 0.8 ? 1 : 0; p.mouth = .closed
                break
            }
            if onLedge { p.stance = perchUntil - t > (floating?.isPad == true ? 0.1 : 0.2) ? .crouch : .stand; p.eyes = floating?.isPad == true ? .happy : .open }
            else {
                p.stance = .leap
                p.eyes = vy > -60 * s / 4 ? .happy : .open
                if vy < 0 { p.arm = .down }                        // past the top of the hop: front hooves reach down
            }
            p.bob = 0; p.mouth = .closed
        case .glide:
            p.stance = umbrella ? .umbrella : .held; p.bob = 0
            p.phase = t * (umbrella ? (family == .rodent && floating == nil ? 5 : 2) : 10)     // the rat's tail whirls
            p.eyes = umbrella ? .happy : .wide
            p.float = umbrella ? floating : nil
            if family == .dog && umbrella { p.mouth = .tongue }
            if species == .turtle && (umbrella || tumbling) {
                p.stance = .umbrella; p.phase = t * 2
                p.balloons = popAt.map { t - $0 }
                if tumbling || popAt.contains(where: { t >= $0 && t < $0 + 0.4 }) { p.eyes = .wide }
            }
        case .drift:
            p.stance = .leap; p.bob = 0
            p.eyes = .wide
        case .landing:
            p.stance = .squash; p.eyes = .closed; p.bob = 0
            if balloons {                              // peeking out of its shell, with a start at every pop
                p.balloons = popAt.map { t - $0 }; p.phase = t * 2; p.float = floating
                p.eyes = .open
                p.wiggle = popAt.contains { t >= $0 && t < $0 + 0.2 } ? 1 : 0
            }
        case .dizzy:
            p.eyes = .dizzy; p.bob = 0; p.headDX = Int(mt / 0.25) % 3 - 1
            if !isBird { p.stance = .sit; p.tailUp = false; p.headDX = 0 }
        case .zoomies:
            p.eyes = .wide; p.tailUp = false
            if family == .dog { p.mouth = .tongue }
        case .study:
            // a big book open on the floor: lying behind it reading, sitting up with a paw on the page to think,
            // head down on the pages to doze
            if inAir { break }                 // a bat on its way down
            p.prop = .book; p.bob = 0; p.tailUp = false
            let quad = !isBird && family != .bat && family != .turtle
            if family == .dog { p.mouth = .closed }
            if isBird { p.stance = .sit }
            switch studyState {
            case 1:                      // thinking very hard
                p.thinking = true; p.spin = mt * 10; p.eyes = blink ? .closed : .open; p.mouth = .closed
                if quad { p.stance = .sit; p.arm = .tap }
                if family == .turtle { p.stance = .upright }
            case 2:                      // dozed off over the book
                p.eyes = .closed; p.blush = true
                if quad { p.stance = .lie; p.headDY = 3; p.headDX = 2; p.onBook = true }
                else if family == .turtle { p.stance = .upright; p.onBook = true }   // nods off sitting up, in its nightcap
                else if isBird { p.stance = .sit; birdSleepHead(&p, k: 1) }    // head tucked in, like its own naps
                else if family == .bat { p.headDY = 1 }
            case 3:                      // jolted awake
                p.eyes = .wide; p.mouth = .open
                if quad { p.stance = hopY > 0 ? .leap : .sit }
            default:                     // reading, following the lines
                p.eyes = blink ? .closed : .open
                if quad { p.stance = .lie; p.headDY = 1 }
                if family == .turtle { p.stance = .upright }                     // sits up with the book on its lap
                if family == .bat { p.eyes = blink ? .closed : .half }          // eyes down on its book
                if isBird && species == .goose { p.headDY = 3; p.headDX = 2 }
                if t < pageUntil {
                    p.turn = 1 - (pageUntil - t) / 1.1
                    if p.turn > 0.15 && p.turn < 0.8 { p.headDX -= 1 }          // follows the page over with its eyes
                    if isBird { p.arm = .raised }                                  // birds flip it with a wing

                }
            }
        case .hunt:
            switch huntPhase {
            case 0: p.stance = .crouch; p.eyes = .wide
            case 1: p.stance = .crouch; p.eyes = .wide; p.wiggle = Int(mt / 0.13) % 2 == 0 ? 1 : -1
            case 2: p.stance = hopY > 0 ? .leap : .crouch; p.eyes = .wide
            default: p.stance = .sit; p.tailUp = true
            }
        case .social:
            socialPose(&p)
        }
        if (mode == .idle || mode == .walk) && fullness < 15 && p.eyes == .open { p.eyes = .sad }
        // frightened: eyes wide, ears back, mouth open, low to the ground and shaking
        if t < scaredUntil && mode == .idle {
            let shake = Int(mt / 0.05) % 2 == 0 ? 1 : -1
            p.eyes = .wide; p.earsFlat = true; p.mouth = .open; p.blush = false; p.bob = 0
            if isBird || family == .bat { p.arm = .raised; p.headDX = shake > 0 ? 1 : 0 }
            else if species == .redPanda { p.stance = .upright; p.arm = .raised; p.phase = mt * 9; p.earsFlat = false }   // up on its hind legs, arms high: "back off"
            else if hopY <= 0 { p.stance = .crouch; p.wiggle = shake; p.tailUp = true }
        }
        if world.partyClock.hats && !p.nightcap && !isAsleep { p.outfit.hat = .party }        // over whatever it wears; its own hat comes back after
        // the shark's jaws open and shut with its mouth while it chatters, gets cross, wriggles, munches popcorn or pants
        if species == .shark && [.vocal, .angry, .held, .watching, .tired, .party].contains(mode) { p.chomp = true }
        // the Siamese's yawn: its mouth parts, opens wide and closes again
        if species == .siamese && p.mouth == .open && p.eyes == .closed {
            let at = mode == .yawning ? (0.25, 1.5) : mode == .waking ? (1.95, 2.35) : (0, .infinity)
            p.gape = modeT < at.0 || modeT > at.1 ? 1 : 3
        }
        // the sheep pokes its tongue out now and then, a little "bleh" for a couple of seconds, not all the time like a dog
        if species == .sheep && p.mouth == .tongue && t.truncatingRemainder(dividingBy: 9) > 2 { p.mouth = .closed }
        // the giraffe's long tongue: only now and then too
        if species == .giraffe && p.mouth == .tongue && p.arm != .lick && t.truncatingRemainder(dividingBy: 11) > 1.4 { p.mouth = .closed }
        // and it never lifts a hoof to wave or swat (it read oddly): both hooves stay down and it gives a big open-mouthed baa instead
        if species.hoofed && p.arm == .raised { p.arm = .rest; p.mouth = .open; if p.eyes == .open { p.eyes = .happy } }
        // "completely still": the same frame every time (no blinking, swaying, tapping or dancing; props stay)
        if stillness == 2 && !(leavingBox && moving) && [.idle, .typing, .watching, .listening].contains(mode) {
            p.bob = 0; p.phase = 0; p.tail = 0; p.wag = 0; p.wiggle = 0; p.headDX = 0; p.headDY = 0
            p.lean = 0; p.hop = 0; p.slide = 0; p.twirl = 0; p.turned = nil; p.tilt = 0; p.foot = 0; p.knead = 0; p.wings = 0; p.rise = 0; p.chew = nil; p.graze = nil; p.stretch = 0
            if mode == .listening { p.stance = isBird || family == .turtle || family == .bat ? .stand : .sit }
            p.eyes = .open; p.mouth = family == .dog ? .tongue : .closed
            if p.arm == .tap { p.arm = .forward }
            if p.arm == .raised || p.arm == .scoop || p.arm == .toMouth || p.arm == .lick { p.arm = .rest }
        }
        return p
    }

    /// Birds tuck their head down to sleep (k = 0...1).
    /// The beat the pets dance to, and where we are in the four-bar routine that goes round.
    private func beatClock() -> (beatT: Double, b: Double, bar: Int, inBar: Double) {
        let bt = Pet.danceBeat, k = family == .bat || !dancingShow() ? mt : mt.truncatingRemainder(dividingBy: Pet.showEvery) - (Pet.showEvery - bt * 16)
        let beatT = k / bt
        return (beatT, beatT.truncatingRemainder(dividingBy: 1), Int(k / (bt * 4)) % 4, k.truncatingRemainder(dividingBy: bt * 4) / bt)
    }
    /// The beat of its own dance: slower than the head bob's 0.42 s, so every move of it can be seen.
    private static let danceBeat = 0.6
    private static let showEvery = 0.42 * 96

    /// Four bars about once every 40 seconds: the pet breaks into its own little dance,
    /// spin and all; the rest of the time it just bobs its head to the beat.
    private func dancingShow() -> Bool { mt.truncatingRemainder(dividingBy: Pet.showEvery) >= Pet.showEvery - Pet.danceBeat * 16 }

    /// The everyday groove: sat (or stood, for the birds) bobbing its head on the beat, a sway (or a flutter of wings) now and then.
    private func headBob(_ p: inout Pose, blink: Bool) {
        let beat = Int(mt / (halfTimeBob ? 0.84 : 0.42)) % 2
        let bar = Int(mt / 1.68) % 4
        p.eyes = bar % 2 == 0 ? .happy : (blink ? .closed : .open)
        switch species {
        case .goose:
            // geese bob on their necks: the head dips down and forward and comes back up, the body stays still
            p.stance = .stand; p.bob = 0
            p.headDY = beat * 3; p.headDX = beat
            if bar == 3 { p.headDX = beat == 0 ? 2 : -1; p.headDY = 1 }                     // weaving it side to side
        case .parrot:
            // bobbing from the neck, and marking time with a foot now and then
            p.stance = .stand; p.bob = 0
            p.headDY = beat * 2; p.headDX = beat
            if bar == 1 || bar == 3 { p.foot = beat == 0 ? 1 : 0 }
        case .shark:
            p.stance = .stand; p.bob = 0
            p.tilt = beat == 0 ? 0.05 : -0.07                                              // nodding its whole front end
            if bar == 3 { p.slide = beat == 0 ? 1 : -1; p.blush = true }
        case .turtle:
            // tortoises bob slowly: down, and up again, once every four beats
            p.stance = .stand; p.bob = 0
            p.headDY = Int((1.5 - 1.5 * cos(2 * Double.pi * mt / 1.68)).rounded())
        case .giraffe:
            // stood swaying its long neck side to side, nodding on the beat
            p.stance = .stand; p.headDY = beat; p.headDX = Int((2.4 * sin(Double.pi * mt / 0.84)).rounded())
            if bar == 3 { p.eyes = .happy; p.blush = true; p.stretch = beat * 3 }
        case .sheep:
            p.stance = .sit; p.bob = beat
            if bar == 3 { p.lean = Int((1.6 * sin(Double.pi * mt / 0.42)).rounded()); p.eyes = .happy; p.blush = true }
        default:
            p.stance = .sit; p.tailUp = true; p.tail = mt * 4
            p.headDY = beat
            if bar == 3 && family == .cat && species != .redPanda {
                // so happy it treads with its front paws, purring along
                p.headDY = 0; p.knead = Int(mt / 0.84) % 2 + 1; p.eyes = .happy; p.blush = true
            } else if bar == 3 {
                // swaying side to side, eyes shut, lost in the song (no paw in the air: a raised paw read badly)
                p.lean = Int((1.6 * sin(Double.pi * mt / 0.42)).rounded()); p.eyes = .happy; p.blush = true
                p.tail = mt * (species == .dalmatian ? 8 : 4)
            }
        }
    }

    /// Dancing to the music, each in its own way: four bars that go round, the third always the big move.
    /// Only now and then (see `dancingShow`); otherwise it's the head bob.
    /// Every move is one the real animal makes (from studies and field notes on each), set to the beat.
    private func dance(_ p: inout Pose, blink: Bool) {
        if !dancingShow() && species != .bat { headBob(&p, blink: blink); return }
        let (beatT, b, bar, inBar) = beatClock()
        let pi = Double.pi
        let sway = sin(pi * beatT)                               // -1...1, side to side once every two beats
        let nod = b < 0.35                                       // the first part of each beat
        let half = Int(b * 2)                                    // which half of the beat
        let flutter = Int(mt / 0.14) % 2 == 0                     // wings beating fast, never one held up
        p.eyes = nod ? .happy : (blink ? .closed : .open)
        p.bob = 0
        // how far through something that takes from beat `a` to beat `z` of the bar, 0...1
        func through(_ a: Double, _ z: Double) -> Double { min(1, max(0, (inBar - a) / (z - a))) }
        // a turn on the spot over two beats (1.2 s), easing in and out
        func spin(height: Double) {
            let k = through(0, 2)
            p.twirl = 2 * pi * k * k * (3 - 2 * k); p.hop = Int((sin(k * pi) * height).rounded()); p.eyes = .happy
        }
        // up and over: rising nose first, coming down nose first
        func arc(_ k: Double, height: Double, tilt: Double) {
            p.hop = Int((sin(k * pi) * height).rounded()); p.tilt = tilt * cos(k * pi)
        }
        switch species {
        case .parrot:
            // the moves Snowball the cockatoo made up: head-banging with a foot up, side to side, a body roll, a pose
            // held dead still, and big circles of the head
            p.stance = .stand
            switch bar {
            case 0: p.headDY = nod ? 3 : -2; p.headDX = nod ? 2 : 0; p.foot = Int(beatT) % 2 == 0 ? 1 : 0
            case 1: p.headDX = sway > 0 ? 3 : -2; p.lean = sway > 0 ? 1 : -1; p.foot = sway > 0 ? 1 : 0
            case 3:
                p.headDX = Int((2.6 * cos(pi * beatT)).rounded()); p.headDY = Int((2.6 * sin(pi * beatT)).rounded()); p.eyes = .happy
            default:
                if inBar < 2 {                                    // the roll: the head goes, then the body follows it
                    p.headDY = Int((3 * sin(pi * inBar)).rounded()); p.headDX = Int((2 * cos(pi * inBar)).rounded())
                    p.lean = Int((2 * sin(pi * (inBar - 0.4))).rounded())
                } else { p.headDY = -2; p.headDX = 1; p.foot = 1; p.eyes = .happy; p.blush = true }
            }
        case .shark:
            // a side-to-side swim, shaking its head like it does with a mouthful, a tight circle, and a breach
            p.stance = .stand; p.chomp = true
            switch bar {
            case 0: p.slide = Int((2 * sway).rounded()); p.arm = sway > 0 ? .raised : .rest; p.mouth = nod ? .closed : .open
            case 1: p.mouth = .closed; p.eyes = .closed; p.slide = Int(beatT * 4) % 2 == 0 ? 1 : -1
                if inBar >= 3 { p.mouth = .open; p.eyes = .happy; p.slide = 0 }
            case 3: p.tilt = 0.12 * sway; p.arm = nod ? .raised : .rest; p.mouth = .open
            default:
                p.mouth = .open
                if inBar < 2 { spin(height: 0) }
                else { arc(through(2, 3.4), height: 8, tilt: 0.32); p.eyes = .happy; p.blush = true }
            }
        case .giraffe:
            // all neck: big slow swings the way giraffes sway theirs side by side, pacing on the spot (both legs of one
            // side at a time), up as tall as it goes a bit more on every beat, and low sweeping swings down and round
            p.stance = .stand
            switch bar {
            case 0: p.headDX = Int((5 * sin(pi * beatT / 2)).rounded()); p.headDY = Int((2 * abs(sin(pi * beatT / 2))).rounded())
            case 1: p.stance = .walk; p.phase = pi * beatT; p.headDX = Int((1.6 * sway).rounded()); p.stretch = nod ? 2 : 0
            case 3:
                let k = sin(pi * inBar / 4)
                p.headDX = Int((9 * k).rounded()); p.headDY = Int((9 * k * k).rounded()); p.eyes = .happy
            default:
                let k = min(3, inBar.rounded(.down)) + min(1, b * 4) - 1
                p.stretch = inBar < 3 ? Int((4 * max(0, k + 1)).rounded()) : Int((12 * max(0, 1 - b * 3)).rounded())
                p.eyes = .happy; p.blush = true
            }
        case .sheep:
            // facing you all the way, so it stays one round puff: a bob, woolly hops from side to side, a springy jump
            // that takes it right round (each side its own drawing, never a squashed one), then its back to you and a
            // wiggle of its bum
            p.stance = .sit; p.eyes = .happy; p.turned = 0
            func face(_ way: Int) { p.turned = way; p.stance = way % 2 == 0 ? .sit : .stand; if way == 2 { p.outfit.glasses = .none; p.outfit.neck = .none } }
            switch bar {
            case 0: p.bob = nod ? 1 : 0; p.slide = Int((1.4 * sin(pi * beatT / 2)).rounded())
            case 1:
                // over in the first two thirds of each beat, then a soft landing
                let k = min(1, b / 0.7), e = k * k * (3 - 2 * k), to = Int(inBar) % 2 == 0 ? 1.0 : -1.0, from = inBar < 1 ? 0 : -to
                p.slide = Int((3 * (from + (to - from) * e) * (inBar >= 3 ? 1 - e : 1)).rounded())
                p.hop = Int((sin(k * pi) * 4).rounded()); p.bob = b > 0.7 && b < 0.9 ? 1 : 0
            case 3:
                if inBar < 0.25 { face(1) } else if inBar < 3 {
                    face(2)
                    let swing = min(1, (inBar - 0.25) / 0.3, (3 - inBar) / 0.3), s = Int((1.6 * swing * sin(2 * pi * inBar)).rounded())
                    p.slide = s; p.wiggle = Int((1.6 * swing * sin(2 * pi * inBar - 0.9)).rounded())      // its pom-pom a moment behind
                } else if inBar < 3.25 { face(3) } else { p.blush = true; p.mouth = .tongue }
            default:
                if inBar < 0.3 { p.bob = 1 }                                       // down to spring
                else if inBar < 2 {
                    let k = through(0.3, 2)
                    p.hop = Int((sin(k * pi) * 7).rounded()); face([0, 1, 2, 3, 0][min(4, Int(k * 5))])
                } else { p.bob = inBar < 2.25 ? 1 : nod && inBar >= 3 ? 1 : 0; p.blush = true; p.mouth = .tongue }
            }
        case .goose:
            // a goose's triumph ceremony: head pumping, neck stretched out low and cackling, then up tall with its
            // wings beating; a waddle on the spot in between
            p.stance = .stand
            switch bar {
            case 0: p.headDY = nod ? 7 : -1; p.headDX = nod ? 2 : 0
            case 1:
                p.stance = .walk; p.phase = Int(beatT) % 2 == 0 ? 1.2 : 4.3
                p.lean = Int(beatT) % 2 == 0 ? 1 : -1; p.headDX = Int(beatT) % 2 == 0 ? 1 : -1
            case 3: p.headDX = Int((2 * sway).rounded()); p.headDY = Int((2 * abs(sway)).rounded())
            default:
                if inBar < 2 {
                    p.headDX = 6; p.headDY = 11 + (half == 0 ? 0 : 1); p.mouth = half == 0 ? .open : .closed; p.eyes = .open
                } else { p.headDY = -3; p.arm = flutter ? .raised : .rest; p.mouth = half == 0 ? .open : .closed; p.eyes = .happy }
            }
        case .fox:
            // foxes don't wag along: a light trot on the spot, a play bow and a spring back, the mousing pounce (listen
            // dead still, then up and over, front paws first), and a grinning shake of the head
            p.stance = .stand; p.tailUp = true; p.tail = mt * 3; p.mouth = .closed
            switch bar {
            case 0: p.stance = .walk; p.phase = pi * beatT; p.hop = nod ? 0 : 1
            case 1:
                if inBar < 2.4 { p.stance = .stretch; p.eyes = .happy; p.mouth = .open }
                else { let k = through(2.4, 3.4); p.hop = Int((sin(k * pi) * 4).rounded()); p.slide = -Int((sin(k * pi) * 3).rounded()); p.eyes = .wide }
            case 3: p.mouth = .open; p.eyes = .happy; p.headDX = half == 0 ? 1 : -1
            default:
                p.tail = 0
                if inBar < 1.2 { p.eyes = .wide; p.headDX = inBar < 0.6 ? 1 : 0; p.headDY = inBar < 0.6 ? 1 : 0 }
                else if inBar < 1.5 { p.stance = .crouch; p.eyes = .wide }
                else if inBar < 3 {
                    let k = through(1.5, 3)
                    p.stance = .leap; p.eyes = .wide; arc(k, height: 11, tilt: 0.45); p.slide = Int((k * 3).rounded())
                } else { p.stance = .eat; p.eyes = .closed; p.slide = 3 - Int((through(3, 4) * 3).rounded()) }
            }
        case .dalmatian:
            // a dog having a great time: prancing, a proper play bow (chest down, rump up, tail going), chasing its tail,
            // and a wag so big its whole body goes with it
            p.stance = .stand; p.tailUp = true; p.wag(mt, species); p.mouth = .tongue
            switch bar {
            case 0: p.stance = .walk; p.phase = pi * beatT; p.hop = nod ? 0 : 1
            case 1:
                if inBar < 2.4 { p.stance = .stretch; p.eyes = .happy }
                else { let k = through(2.4, 3.4); p.hop = Int((sin(k * pi) * 4).rounded()); p.eyes = .happy }
            case 3: p.slide = half == 0 ? 1 : -1; p.headDX = half == 0 ? -1 : 1; p.eyes = .happy
            default: if inBar < 2 { spin(height: 0) } else { p.stance = .sit; p.eyes = .happy; p.blush = true }
            }
        case .redPanda:
            // sat bobbing, the head shake red pandas ask to play with, up on its hind legs to look big (both paws down
            // in front) and back down with a plop, then a bounding trot
            p.tailUp = true; p.tail = mt * 3
            switch bar {
            case 0: p.stance = .sit; p.headDY = nod ? 1 : 0; p.lean = Int((1.4 * sway).rounded())
            case 1: p.stance = .sit; p.headDX = half == 0 ? 1 : -1; p.eyes = .happy; if inBar >= 3 { p.headDX = 0; p.mouth = .open }
            case 3: p.stance = .walk; p.phase = pi * beatT; p.hop = Int((abs(sin(pi * beatT)) * 2).rounded())
            default:
                if inBar < 0.4 { p.stance = .crouch }
                else if inBar < 3 { p.stance = .upright; p.headDX = Int((1.4 * sin(pi * (inBar - 0.4) / 1.3)).rounded()); p.eyes = .wide }
                else { p.stance = .sit; p.eyes = .happy; p.blush = true }
            }
        case .rat:
            // rats really do bop their heads in time, best seen up on their hind legs; then quick darts to and fro and
            // the leaps they do when they're happy
            p.tailUp = true
            switch bar {
            case 0: p.stance = .upright; p.bob = nod ? 1 : 0
            case 1:
                p.stance = .walk; p.running = true; p.phase = mt * 14; p.eyes = .open
                p.slide = Int((4 * sin(pi * inBar / 2)).rounded())
            case 3: p.stance = .sit; p.headDY = nod ? 1 : 0; p.lean = Int((1.4 * sway).rounded())
            default:
                if inBar < 3 { p.stance = .leap; arc(b, height: 6, tilt: 0.3); p.eyes = .happy } else { p.stance = .sit; p.eyes = .happy; p.blush = true }
            }
        case .turtle:
            // slow and steady, all four feet on the ground: long slow bobs of the head, a shift of its weight, and up tall
            // on straight legs with its neck stretched right out, the way big tortoises do for the birds that tidy them
            p.stance = .stand; p.eyes = blink ? .closed : .happy
            switch bar {
            case 2:
                p.rise = inBar < 0.5 || inBar > 3.6 ? 1 : 2; p.stance = p.rise == 2 ? .stretch : .stand; p.blush = true
                if p.rise == 2 { p.headDX = Int(sin(pi * inBar / 2).rounded()) }
            case 3: p.lean = Int((1.2 * sin(pi * inBar / 2)).rounded()); p.headDX = Int(sin(pi * inBar / 2).rounded())
            default: p.headDY = Int((1.5 - 1.5 * cos(pi * inBar / 2)).rounded())
            }
        case .bat:
            // hanging on by its feet the whole time: swinging like a little pendulum, stretching one wing then the other,
            // and fanning both like bats do to keep cool
            switch bar {
            case 0: p.lean = Int((3 * sway).rounded())
            case 1: p.wings = inBar < 2 ? 1 : 2; p.fan = sin(pi * (inBar < 2 ? through(0, 2) : through(2, 4))); p.headDX = inBar < 2 ? 1 : -1
            case 3: p.lean = Int((3 * sin(pi * beatT / 2)).rounded()); p.eyes = .happy
            default: p.wings = 3; p.fan = 0.5 + 0.5 * sin(pi * beatT); p.eyes = .happy; p.blush = true
            }
        default:
            // the cats: a big tail swish, treading with their paws, then by turns the wiggle and pounce or a whirl after
            // their own tail, and rubbing up against the song, cheek first
            p.stance = .sit; p.tailUp = true; p.tail = mt * 6
            let whirl = Int(mt / (0.42 * 96)) % 2 == 1
            switch bar {
            case 0: p.lean = Int((2 * sway).rounded()); p.headDY = nod ? 1 : 0
            case 1: p.knead = Int(beatT) % 2 + 1; p.eyes = .happy; p.blush = true
            case 3: p.stance = .stand; p.eyes = .happy; p.headDX = Int((1.4 * sway).rounded()) + 1; p.headDY = sway > 0 ? 1 : 0; p.tail = mt * 3
            default:
                if whirl {
                    p.stance = .stand
                    if inBar < 2 { spin(height: 0) } else { p.stance = .sit; p.eyes = .happy; p.blush = true }
                } else if inBar < 1.6 { p.stance = .crouch; p.eyes = .wide; p.wiggle = Int(mt / 0.14) % 2 == 0 ? 1 : -1 }     // rump going
                else if inBar < 2.8 { p.stance = .leap; p.eyes = .wide; arc(through(1.6, 2.8), height: 7, tilt: 0.3) }
                else { p.stance = .crouch; p.eyes = .happy }
            }
        }
    }

    /// Dancing in the air: bobbing up and down to the beat with a flap on each one, a barrel roll as the big move.
    private func airDance(_ p: inout Pose) {
        let (beatT, b, bar, inBar) = beatClock()
        if species == .shark {                 // it swims to it: a stronger beat of the tail in time, a snap of its jaws
            p.phase = Double.pi * beatT; p.eyes = b < 0.35 ? .happy : .open
            return
        }
        p.hop = Int((sin(b * Double.pi) * 3).rounded())
        p.eyes = b < 0.35 ? .happy : .open
        if family != .bat { p.arm = b < 0.5 ? .raised : .down } else { p.phase = b * 2 * Double.pi }
        if bar == 1 { p.lean = Int((2 * sin(Double.pi * beatT)).rounded()) }
        if bar == 2 && inBar < 2 && dancingShow() {                  // the barrel roll only now and then
            let k = inBar / 2
            p.twirl = 2 * Double.pi * k * k * (3 - 2 * k); p.hop = 0; p.eyes = .happy
        }
    }

    func birdSleepHead(_ p: inout Pose, k: Double) {
        p.asleep = k >= 0.5                     // the shark lies down flat to sleep
        if species == .goose {
            p.headDX = Int((-1 * k).rounded()); p.headDY = 3 + Int(9 * k)
        } else {
            p.headDX = Int((-2 * k).rounded()); p.headDY = Int(3 * k)
        }
    }

    /// The goose's neck going down as it settles, and up again before it gets up.
    var settling: Double { max(0, min(1, actT / 0.7, (actDur - actT) / 0.5)) }

    func idlePose(_ p: inout Pose) {
        let blink = t < blinkUntil
        if act == .habit { habitPose(&p, blink: blink); return }
        switch family {
        case .bird:
            switch act {
            case .sit: p.stance = .sit; p.bob = 0; p.rest = gooseRest; if species == .goose { p.settle = settling }
            case .vocal where species == .goose && gooseRest == .sky: p.stance = .sit; p.bob = 0; p.rest = .sky      // honking at the sky
            case .pose: p.stance = .sit; p.rest = .loaf; p.settle = settling; p.bob = 0; p.eyes = blink ? .closed : .open
            case .preen:
                if species == .goose { p.headDX = -2; p.headDY = 11 + Int(mt / 0.3) % 2 } else { p.headDX = -3; p.headDY = 2 + Int(mt / 0.3) % 2 }
                p.eyes = .closed
            case .peck:
                let down = actT.truncatingRemainder(dividingBy: 1.1) < 0.35
                if species == .goose { p.headDX = 4; p.headDY = down ? 24 : 12 } else { p.headDX = 3; p.headDY = down ? 9 : 4 }
            case .vocal:
                p.mouth = Int(actT / 0.15) % 2 == 0 ? .open : .closed; p.headDX = 1; p.headDY = -1
                p.arm = species == .shark || Int(actT / 0.1) % 2 == 0 ? .raised : .rest          // a flutter, not a wing held up
            case .flap: p.arm = Int(actT / 0.14) % 2 == 0 ? .raised : .rest
            case .pump:                                       // greeting: the head goes right down and up again, calling at the top
                let k = actT.truncatingRemainder(dividingBy: 0.9) / 0.9
                p.headDY = Int((3.5 - 4.5 * cos(2 * Double.pi * k)).rounded()); p.headDX = p.headDY > 3 ? 2 : 1
                p.mouth = p.headDY < 1 ? .open : .closed
            case .shakeOff: shakePose(&p)
            case .scratch:                                    // head bent down to its foot, scratching in quick bursts
                let busy = actT.truncatingRemainder(dividingBy: 1.4) < 1.0
                p.foot = 2; p.eyes = .closed; p.headDX = 1; p.headDY = 1 + (busy && Int(actT / 0.13) % 2 == 0 ? 1 : 0)
            case .chafe:                                      // rubbing its belly on the ground, tipping one way and the other
                p.tilt = 0.14 * sin(actT * 9); p.slide = Int((1.4 * sin(actT * 4.5)).rounded()); p.eyes = .closed; p.mouth = .closed; p.chomp = true
            case .gape:                                       // jaws wide, shut, wide again: settling them back in place
                p.chomp = true; p.mouth = actT.truncatingRemainder(dividingBy: 0.9) < 0.5 ? .open : .closed
                p.tilt = p.mouth == .open ? 0.08 : 0
            case .drowsy: drowsyPose(&p, blink: blink)
            case .yawn: p.mouth = actT > 0.4 && actT < 2 ? .open : .closed; p.eyes = .closed; p.headDY = -2
            case .gaze: p.eyes = blink ? .closed : .up; if species == .goose { p.headDY = -2 }
            case .hop: if hopY > 0 { p.arm = Int(mt / 0.125) % 2 == 0 ? .raised : .rest; p.stance = .held; p.phase = mt * 6 }
            default: break
            }
        default:
            switch act {
            case .sit: p.stance = .sit; p.tailUp = false
            case .pose: p.stance = .sit; p.frontSit = true; p.eyes = blink ? .closed : .open
            case .peek: peekPose(&p, blink: blink)
            case .lie:
                p.stance = .lie
                p.eyes = actT.truncatingRemainder(dividingBy: 4) < 1.2 ? .closed : (blink ? .closed : .half)   // the slow blink
                if family == .dog { p.mouth = .closed }
            case .boop:                                       // its neck does the reaching (boopThink); shut eyes as it bumps
                p.stance = .stand; p.mouth = .closed
                p.eyes = boopStep == 0 ? (blink ? .closed : .open) : boopStep == 1 && t - boopT < 0.3 ? .closed : .happy
            case .browse:                                     // up among the leaves: neck out, tongue curling round one, chewing
                let k = min(1, actT / 0.9, max(0, actDur - actT) / 0.9), c = actT.truncatingRemainder(dividingBy: 2.4)
                p.stance = .stand; p.stretch = Int((11 * k * k * (3 - 2 * k)).rounded()); p.mouth = .closed
                p.eyes = blink ? .closed : k > 0.5 ? .up : .open
                if k >= 1 { if c < 0.7 { p.arm = .lick; p.mouth = .tongue } else { p.chew = [0, 1, 0, -1][Int(actT / 0.25) % 4]; p.eyes = blink ? .closed : .happy } }
            case .groom where species == .giraffe:            // its tongue is long enough to wash its own nose
                let lick = Int(actT / 0.35) % 3 != 2
                p.stance = .stand; p.eyes = .happy; p.arm = lick ? .lick : .rest; p.mouth = lick ? .tongue : .closed
            case .groom where family == .bat:                 // head turned to a wing held out, licking it clean
                let right = Int(actT / 2.4) % 2 == 0, lick = Int(actT / 0.35) % 2 == 0
                p.wings = right ? 1 : 2; p.fan = 0.25; p.headDX = right ? 2 : -2; p.headDY = lick ? 1 : 0
                p.eyes = .closed; p.mouth = lick ? .tongue : .closed
            case .groom:
                p.stance = .sit; p.tailUp = false; p.eyes = .closed
                if family == .rodent {
                    // a rat washes in order: quick little strokes round its nose, then big slow ones over its whole face
                    // and ears, then a breath
                    let k = actT.truncatingRemainder(dividingBy: 3.6)
                    if k < 1.2 { p.arm = Int(k / 0.2) % 2 == 0 ? .lick : .toMouth; p.mouth = .closed }
                    else if k < 3.1 { let up = Int((k - 1.2) / 0.38) % 2 == 0; p.arm = up ? .lick : .toMouth; p.mouth = up ? .tongue : .closed }
                    else { p.arm = .toMouth; p.eyes = .open }
                } else {
                    // a cat licks its paw a few times, then rubs its face against it a few times, over and over
                    let k = actT.truncatingRemainder(dividingBy: 4.2)
                    if k < 2.1 { p.arm = .lick; p.mouth = Int(k / 0.35) % 2 == 0 ? .tongue : .closed; p.headDY = p.mouth == .tongue ? 1 : 0 }
                    else { let wipe = Int((k - 2.1) / 0.42) % 2 == 0; p.arm = .toMouth; p.headDX = wipe ? 1 : -1; p.headDY = wipe ? 2 : 0 }
                }
            case .knead:
                p.stance = .sit; p.tailUp = true; p.tail = t * 1.2; p.blush = true
                p.knead = Int(actT / 0.8) % 2 + 1                          // a paw every second or so, unhurried
                p.eyes = actT.truncatingRemainder(dividingBy: 5) < 3.5 ? .happy : .half
            case .mousing: mousingPose(&p)
            case .shakeOff: shakePose(&p)
            case .graze: grazePose(&p, blink: blink)
            case .cud:                                        // round and round, a stop to swallow, then on with the next
                let k = actT.truncatingRemainder(dividingBy: 9)
                p.stance = .lie; p.mouth = .closed; p.eyes = blink ? .closed : .half
                if k < 7.6 { p.chew = [-1, 0, 1, 0][Int(actT / 0.25) % 4] } else { p.eyes = .closed }
            case .wing:                                       // one wing right out, held, folded away; then the other
                let k = actT.truncatingRemainder(dividingBy: 2) / 2, right = Int(actT / 2) % 2 == 0
                p.fan = min(1, 2.5 * sin(k * Double.pi)); p.wings = p.fan > 0.15 ? (right ? 1 : 2) : 0; p.eyes = .closed
            case .nod:
                p.stance = .stand; p.headDY = Int((1.5 - 1.5 * cos(2 * Double.pi * actT / 1.6)).rounded()); p.eyes = blink ? .closed : .open
            case .stretch where family == .turtle:            // up on straight legs, neck out as far as it goes
                p.rise = actT < 0.4 || actDur - actT < 0.4 ? 1 : 2
                p.stance = p.rise == 2 ? .stretch : .stand; p.eyes = blink ? .closed : .happy
            case .stretch:
                p.stance = .stretch; p.eyes = .closed
                let k: Double = clamp(min(actT, actDur - actT) / 0.5, 0, 1)
                p.bow = k * k * (3 - 2 * k)
                p.mouth = actT > 0.8 && actT < 2.2 ? .open : .closed
            case .drowsy: drowsyPose(&p, blink: blink)
            case .yawn: p.stance = .sit; p.mouth = actT > 0.4 && actT < 2 ? .open : .closed; p.eyes = .closed; p.tailUp = false
            case .gaze: p.stance = .sit; p.eyes = blink ? .closed : .up; p.tailUp = false
            case .vocal: p.stance = .sit; p.mouth = actT < 0.6 ? .open : .closed; p.tailUp = true
            case .hop:
                if hopY > 0 {
                    p.stance = .leap; p.eyes = .happy
                    // a lamb or a rat jumping for joy throws its front end up, then kicks out its heels
                    if species == .sheep || family == .rodent { p.tilt = hopV > 0 ? 0.2 : -0.22 }
                }
            case .beg: p.stance = .upright
            case .hide: p.stance = .squash
            case .press:
                if family == .turtle || species == .redPanda { p.eyes = .happy; p.blush = true }
                else if family == .bat { p.stance = .leap; p.phase = 1.2 + sin(mt * 3) * 0.6; p.eyes = .happy; p.blush = true; p.mouth = .open }   // opens its wings to say hi
                else {
                    p.stance = .front; p.bob = 0
                    p.glassT = actT
                    p.glassIn = min(1, actT / 0.4, max(0, actDur - actT) / 0.4)          // rises into view, sinks away at the end
                    p.highFive = t - highFiveAt < 0.9 ? t - highFiveAt : -1
                }
            case .rear: p.stance = .upright; p.tailUp = true; p.eyes = blink ? .closed : (Int(actT / 1.3) % 2 == 0 ? .open : .up)
            default: break
            }
        }
    }

    /// A whole-body shake: starts at the head, runs down to the tail and dies away.
    func shakePose(_ p: inout Pose) {
        let k = actDur > 0 ? actT / actDur : 1, side = Int(actT / 0.1) % 2 == 0 ? 1 : -1
        guard k > 0.08, k < 0.92 else { return }
        p.eyes = .closed; p.mouth = .closed; p.bob = 0
        p.headDX = k < 0.65 ? side : 0
        if k > 0.2 { p.slide = -side; if family == .dog || family == .cat { p.wag = 0.8; p.wagT = actT * 19 } }
        if isBird && k > 0.3 { p.arm = side > 0 ? .raised : .rest }
    }

    /// The fox mousing: stock still, ears forward, head moving a little to place the sound; it sinks down, springs up
    /// and comes down front paws first (`idleThink` does the jump), then noses about where it landed.
    func mousingPose(_ p: inout Pose) {
        p.mouth = .closed; p.tail = 0; p.tailUp = true; p.eyes = .wide
        if hopY == 0 && hopV > 0 { p.stance = .crouch; return }
        if hopY > 0 { p.stance = .leap; p.tilt = clamp(Double(hopV / s) / 200, -0.5, 0.5); return }
        switch actT {
        case ..<1.7: let k = Int(actT / 0.55); p.headDX = k == 1 ? 1 : 0; p.headDY = k == 2 ? 1 : 0
        case ..<Pet.mouseLeapAt: p.stance = .crouch
        case ..<4: p.stance = .eat; p.eyes = .closed; p.headDX = Int(actT / 0.25) % 2
        default: p.eyes = .open; p.mouth = .tongue
        }
    }
    static let mouseLeapAt = 2.2
    /// A yawn: mammals take about three and a half seconds over one, birds half that.
    static let yawnLength = 2.6

    func renderCanvas() {
        var pose = makePose()
        snowing.props = pose.prop != .none
        springLegs(&pose)
        // a quick in-between frame when sitting down or getting up, so it doesn't snap
        let low: Set<Stance> = [.sit, .lie, .curl, .upright], high: Set<Stance> = [.stand, .walk, .eat]
        if pose.stance != lastStance {
            if (low.contains(pose.stance) && high.contains(lastStance)) || (high.contains(pose.stance) && low.contains(lastStance)) {
                if stoppedAt == nil { transitionUntil = t + 0.2 }
            }
            lastStance = pose.stance
        }
        if t < transitionUntil && pose.habit < 0 && !pose.nest && pose.turned == nil && !isBird && family != .bat && family != .turtle && family != .rodent { pose.stance = .crouch }
        if family == .turtle {
            // tucking into its shell (or coming out) takes about a second, never a sudden blink
            let tucked = [.squash, .crouch, .held, .umbrella].contains(pose.stance)
            let dt = min(0.25, max(0, t - lastTuckT)); lastTuckT = t
            tuck += ((tucked ? 1 : 0) - tuck) * min(1, dt * 2.2)
            if abs(tuck - (tucked ? 1 : 0)) < 0.02 { tuck = tucked ? 1 : 0 }
            pose.tuck = tuck
            if tucked && tuck < 0.95 && pose.stance != .held && pose.stance != .umbrella { pose.stance = .stand }   // still pulling in
        }
        if family == .bat && !(mode == .idle && act == .press) { pose.phase = mt * 13 }      // wing beats (held open to say hi)
        // the shark swimming, seen from above, is turned to its heading instead of mirrored
        let topView = species == .shark && [.fly, .leap].contains(pose.stance)
        if topView && !inAir { pose.pitch = facing < 0 ? .pi : 0 }
        let mirrored = facing < 0 && !topView
        if species == .giraffe {
            // it nods off with its head up, then curls up in a ball once it's fast asleep
            if mode == .yawning { dozing = true } else if mode == .sleeping || mode == .catnap { dozing = modeT < 15 }
            else if mode == .waking { dozing = dozing || modeT > 0.35 }        // (woken with its head still up, it doesn't lie down first)
            pose.doze = dozing
            if dozing && pose.stance == .curl && modeT.truncatingRemainder(dividingBy: 5) > 3 { pose.headDY = 1 }        // its head sinks, then comes up again
            pose.stretch += Int((neck + aloft).rounded()) - Int(aloft.rounded());      // (its head holds still while its body goes down)
            pose.headDX += facing * Int(neckLean.rounded())
            moveJaw(&pose)
        }
        if let bed = bedPose { pose.bed = bed; pose.tucked = bedding.up ?? 0 }
        var c = Canvas(cw, chh)
        let a = drawPet(&c, species, pose, cx: cx)
        if let bed = bedding.cloth, let up = bedding.up, !pose.doze { drawBed(&c, species, bed, cx: cx, up: up, bob: pose.bob) }
        drawBlower(&c, species, a, length: pose.blower)
        let loose = drawHabit(&c, species, pose, a, cx: cx)
        noteHabit(pose, loose, a)
        climbOut(&c)                                                        // of the cup or box it was down in
        hideRobin(&c)
        danceFrame(&c, a, cx: cx, pose)                                     // dancing to the music
        if species == .sheep { drawHatInPlay(&c, pose, a, cx: cx) }
        if mirrored { c.mirror(around: cx) }
        if nestle > 0 {
            // sunk into the cushion: its front comes up over Puff's tummy, a bit further at the sides
            for xx in 0..<cw {
                let d = Double(abs(xx - cx)) / 12, up = Int((nestle * (2.6 + 1.6 * d * d)).rounded())
                for r in (g - up + 1)..<chh { c.set(xx, r, .clear) }
            }
        }
        clearHabit(&c)
        if underSnow { c = Canvas(cw, chh) }
        // hopping down onto clouds: the window reaches further down so the cloud under it fits, and the pet is
        // drawn that much higher up (sinking into the fluff as it lands)
        let room = cloudRoom, lift = room - cloudSink
        if lift > 0 {
            var up = Canvas(cw, chh)
            for r in 0..<(chh - lift) { for xx in 0..<cw { up.px[r * cw + xx] = c.px[(r + lift) * cw + xx] } }
            c = up
        }
        head = (mirrored ? 2 * cx - a.headX : a.headX, a.headTop - lift)
        if mode == .snow || snowing.cap > 0 { snowOver(&c) }
        hitCells = c.bounds()
        if species == .sheep && (room > 0 || !cloudsLeft.isEmpty) { drawHopClouds(&c, room: room) }
        if species == .sheep { drawGrass(&c, pose.graze, mirrored: mirrored) }
        if mode == .dizzy {
            for i in 0..<3 {
                let ang = mt * 5 + Double(i) * 2.1
                c.sprite(head.x + Int((cos(ang) * 5).rounded()) - 1, head.y - 4 + Int((sin(ang) * 1.5).rounded()), SPR_STAR, ["X": .star])
            }
        }
        for pt in particles where pt.kind == .dust || !(pt.life < 0.25 && Int(pt.life * 30) % 2 == 0) { drawParticle(&c, pt) }
        c.outline()
        c.finishLines()
        tuckIntoWool(&c)
        if comet && burning > 0 {                            // the glow goes behind it, with no border
            let k = turtleKnot(cx: cx, g: g), v = max(1, hypot(vx, vy))
            drawComet(&c, x: mirrored ? 2 * cx - k.x : k.x, y: k.y + 6 - lift, grow: burning, back: (Double(-vx / v), Double(vy / v)), t: t)
        }
        canvas = c
    }

    /// Rows of room under the feet for the clouds Puff hops down onto, or for the fire round the tortoise as a comet.
    var cloudRoom: Int { comet ? Int((10 * burning).rounded()) : species == .sheep && mode == .glide && !quickDrop && edge == 0 ? 14 : 0 }
    /// Sinking into the cloud as it lands on it (rows), then bobbing back up a little.
    var cloudSink: Int {
        guard cloudRoom > 0, onLedge else { return 0 }
        let k = t - cloudLandT
        if floating?.isPad == true { return 0 }                  // (the whole of Puff goes down with it)
        return k < 0.06 ? 1 : k < 0.18 ? 2 : k < 0.26 ? 1 : 0
    }

    /// How deep Puff is in its cushion: 0 on top of it, 1 right in.
    var nestle: Double {
        guard species == .sheep, onLedge, let pad = floating, pad == .pillow else { return 0 }
        return max(0, pad.padSag(t - cloudLandT)) / pad.spring.deep
    }

    func drawHopClouds(_ c: inout Canvas, room: Int) {
        if floating?.isPad == true { return }
        let feet = g - room                                  // the row its hooves are on when not sunk in
        func row(_ wy: CGFloat) -> Int { feet + Int(((y - wy) / s).rounded()) }
        func col(_ wx: CGFloat) -> Int { cx + Int(((wx - x) / s).rounded()) }
        if room > 0 {
            let drop = ledgeDrop, next = ledgeY - drop, fl = world.floorY(x, y)
            if onLedge {
                drawCloud(&c, x: col(cloudX), top: row(ledgeY) - 2, grow: 1, squish: cloudSink, front: row(ledgeY))
            } else if ledgeY != 0 && vy < 0 && next - fl > drop * 0.6 {
                // puffs into view below it as it comes down: small and growing, full size a moment before it lands
                let d = (y - next) / s
                let grow = Double(min(1, max(0, (11 - d) / 8)))
                if grow > 0 { drawCloud(&c, x: col(cloudX), top: row(next) - 2, grow: grow, squish: 0, front: nil) }
            }
        }
        for l in cloudsLeft {
            let age = t - l.t0
            if age < 0.7 { drawCloud(&c, x: col(l.x), top: row(l.y) - 2, grow: 1, squish: 0, front: nil, drift: age / 0.7) }
        }
        cloudsLeft.removeAll { t - $0.t0 >= 0.7 }
    }

    /// A little fluffy cloud, 35 wide and 10 tall, its top-centre at (x, top): cream with a white top and a soft grey
    /// underside. grow: puffing into view from small; squish: pressed down under its hooves; drift: breaking up
    /// into three little puffs that float apart and shrink away. It goes behind the pet, except the rows from
    /// `front` down, which come over its hooves so it stands in the fluff.
    func drawCloud(_ c: inout Canvas, x: Int, top: Int, grow: Double, squish: Int, front: Int?, drift: Double = 0) {
        // (part, centre x, centre y, radius x, radius y): the left, middle and right puffs
        let blobs: [(Int, Double, Double, Double, Double)] = [
            (0, -9, 5.6, 4.6, 3.9), (0, -14, 7, 3.2, 2.4), (1, 0, 4, 6.2, 5), (1, 0, 7.6, 15, 2.2),
            (2, 8.5, 5, 5, 4.3), (2, 14, 7, 3.2, 2.4)]
        let parts: [(dx: Double, dy: Double, cx: Double)] = [(-1, -0.6, -11), (0, -1, 0), (1, -0.6, 11)]
        let sy = 1 - 0.1 * Double(squish), sx = 1 + 0.04 * Double(squish), bottom = 9.0
        func inside(_ px: Double, _ py: Double) -> Bool {
            for b in blobs {
                let pt = parts[b.0]
                var u = px, v = py
                if drift > 0 {                                       // each puff floats off and shrinks
                    let k = 1 - drift * 0.85
                    u -= pt.dx * drift * 9; v -= pt.dy * drift * 5
                    u = pt.cx + (u - pt.cx) / k; v = 5 + (v - 5) / k
                }
                u = u / (grow * sx); v = 5 + (v - 5) / grow
                v = bottom - (bottom - v) / sy
                if v > bottom { continue }
                let du = (u - b.1) / b.3, dv = (v - b.2) / b.4
                if du * du + dv * dv <= 1 { return true }
            }
            return false
        }
        if drift > 0.6 && (Int(t * 30) % 2 == 0) { return }          // flickering out at the very end
        for yy in -10...12 {
            for xx in -24...24 {
                let ix = x + xx, iy = top + yy
                guard ix >= 0, iy >= 0, ix < c.w, iy < c.h, inside(Double(xx), Double(yy)) else { continue }
                let over = front.map { iy >= $0 } ?? false
                if c.get(ix, iy) != 0 && !over { continue }
                let col: Col = !inside(Double(xx), Double(yy + 2)) ? .milkShade
                    : !inside(Double(xx), Double(yy - 1)) ? .white : .milk
                c.set(ix, iy, col)
            }
        }
    }

    func currentBubble() -> [String]? {
        if t < celebrateUntil { return [celebrateText] }
        if t < bubbleUntil && !bubbleLines.isEmpty { return bubbleLines }
        return nil
    }

    func updateBubble() {
        // no speech while a menu or card is up: they'd sit on top of each other
        guard !world.hidden, !frozen, let lines = currentBubble(), !lines.isEmpty else { bubble.hide(); return }
        let (tip, below) = bubbleTip()
        let big: CGFloat = mode == .party && world.partyClock.count != nil ? 1 : 0.5         // the countdown's numbers, twice the size
        bubble.show(lines, tip: tip, below: below, px: max(2, (s * big).rounded()))
    }

    /// Where speech and cards come from, in screen space so they're never sideways or inside the pet:
    /// just above it, or just below it when it hangs from the top (or a wall leaves no room above).
    func bubbleTip() -> (CGPoint, Bool) {
        let (tip, below) = headTip(), lift = self === world.pet ? world.focus.lift : 0      // over the focus timer, when that's up
        return (CGPoint(x: tip.x, y: tip.y + (below ? -lift : lift)), below)
    }

    /// Right above its head (or under it), where the focus timer sits.
    func headTip() -> (CGPoint, Bool) {
        let h = cellToScreen(Double(head.x) + 0.5, Double(head.y))
        guard let r = hitRectScreen() else { return (h, false) }
        let x = clamp(h.x, r.minX + 6, max(r.minX + 6, r.maxX - 6))
        let roomAbove = area().maxY - r.maxY > 70
        if edge == 2 || (edge != 0 && !roomAbove) { return (CGPoint(x: x, y: r.minY - 2), true) }
        return (CGPoint(x: x, y: r.maxY + 2), false)
    }

    /// Its colours as the pixels macOS makes of them on this screen: each one is painted once and read back.
    private func mixInks(_ space: CGColorSpace) {
        guard let ctx = CGContext(data: nil, width: palette.count, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
              let data = ctx.data else { inks = []; return }
        ctx.setShouldAntialias(false)
        for (i, colour) in palette.enumerated() {
            ctx.setFillColor(colour)
            ctx.fill(CGRect(x: i, y: 0, width: 1, height: 1))
        }
        let pixels = data.bindMemory(to: UInt32.self, capacity: palette.count)
        inks = (0..<palette.count).map { pixels[$0] }
        inkSpace = space
    }
    private var inks: [UInt32] = [], inkSpace: CGColorSpace?

    /// A picture for the window, and which part of it to show.
    struct Picture { var image: CGImage, part: CGRect }
    private struct Setting: Equatable { var edge: Int, anchor: CGPoint, width: CGFloat, height: CGFloat, s: CGFloat, dense: Bool }
    private struct Recent { var setting: Setting?, space: CGColorSpace?, pictures: [UInt64: (px: [UInt8], picture: Picture)] = [:] }
    private var recent = Recent(), older = Recent()

    /// What the window shows. A pet comes back to the same few pictures all the time (steps, tail sways, blinks), so the
    /// last ones are kept: up to 48 of them, about 20 KB each.
    func picture() -> Picture? {
        let screen = panel?.screen, space = screen?.colorSpace?.cgColorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
        // one pixel per cell is enough where half a cell is a whole number of the screen's own pixels
        let half = s * (screen?.backingScaleFactor ?? 2) / 2
        let now = Setting(edge: edge, anchor: anchorView(), width: side, height: sideH, s: s, dense: half != half.rounded())
        if recent.setting != now || recent.space.map({ !CFEqual($0, space) }) ?? true {
            recent = Recent(setting: now, space: space); older = Recent()
        }
        // found by a fingerprint made once (Swift's own hashing goes byte by byte), then compared cell by cell to be sure
        let mark = canvas.fingerprint
        if let known = recent.pictures[mark], known.px == canvas.px { return known.picture }
        let kept = older.pictures[mark].flatMap { $0.px == canvas.px ? $0.picture : nil }
        let made = kept ?? (now.dense ? nil : smallPicture(space))
            ?? spriteImage().map { Picture(image: $0, part: CGRect(x: 0, y: 0, width: 1, height: 1)) }
        guard let made else { return nil }
        if recent.pictures.count >= 24 { older = recent; recent.pictures.removeAll(); recent.pictures.reserveCapacity(24) }
        recent.pictures[mark] = (canvas.px, made)
        return made
    }

    /// The window's picture at one pixel per cell. The pet stands half a cell off the window's grid, so the picture is one
    /// cell bigger that way and the window shows all of it but half a cell at each end.
    func smallPicture(_ space: CGColorSpace) -> Picture? {
        let av = anchorView(), ax = 2 * av.x / s, ay = 2 * av.y / s
        let wide = (side / s).rounded(), high = (sideH / s).rounded()
        guard abs(ax - ax.rounded()) < 0.001, abs(ay - ay.rounded()) < 0.001, abs(wide - side / s) < 0.001, abs(high - sideH / s) < 0.001 else { return nil }
        if inks.count != palette.count || inkSpace.map({ !CFEqual($0, space) }) ?? true { mixInks(space) }
        guard inks.count == palette.count else { return nil }
        let at = (Int(ax.rounded()), Int(ay.rounded())), off = Canvas.offGrid(at: at, turned: edge)
        let w = Int(wide) + off.0, h = Int(high) + off.1
        // in ordinary memory that the picture then keeps: a drawing context maps and unmaps its own for every frame
        var data = Data(count: w * h * 4)
        data.withUnsafeMutableBytes {
            canvas.writeSmall(to: $0.bindMemory(to: UInt32.self).baseAddress!, row: w, width: w, height: h, inks: inks, column: cx, at: at, turned: edge)
        }
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: space,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        return Picture(image: image, part: CGRect(x: CGFloat(off.0) / 2 / CGFloat(w), y: CGFloat(off.1) / 2 / CGFloat(h),
                                                  width: wide / CGFloat(w), height: high / CGFloat(h)))
    }

    /// The window's picture at 2 pixels per cell (half-cell offsets stay exact), top row first.
    func spriteImage() -> CGImage? {
        let n = Int((side / s).rounded()) * 2, high = Int((sideH / s).rounded()) * 2
        // drawn straight in the screen's color space and native pixel order, so macOS doesn't convert every frame
        let space = panel?.screen?.colorSpace?.cgColorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(data: nil, width: n, height: high, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        // written straight in, cell by cell: filling hundreds of little rectangles was most of what a frame cost
        let av = anchorView(), ax = 2 * av.x / s, ay = 2 * av.y / s
        if let data = ctx.data, abs(ax - ax.rounded()) < 0.001, abs(ay - ay.rounded()) < 0.001 {
            if inks.count != palette.count || inkSpace.map({ !CFEqual($0, space) }) ?? true { mixInks(space) }
            if inks.count == palette.count {
                let row = ctx.bytesPerRow / 4
                canvas.write(to: data.bindMemory(to: UInt32.self, capacity: row * high), row: row, width: n, height: high,
                             inks: inks, column: cx, at: (Int(ax.rounded()), Int(ay.rounded())), turned: edge)
                return ctx.makeImage()
            }
        }
        ctx.translateBy(x: 0, y: CGFloat(high))
        ctx.scaleBy(x: 2 / s, y: -2 / s)
        ctx.setShouldAntialias(false)
        draw(ctx)
        return ctx.makeImage()
    }

    func draw(_ ctx: CGContext) {
        let av = anchorView()
        ctx.saveGState()
        ctx.translateBy(x: av.x, y: av.y)
        ctx.rotate(by: edgeAngle[edge])
        ctx.translateBy(x: -(CGFloat(cx) + 0.5) * s, y: -CGFloat(chh - 1) * s)
        canvas.draw(ctx, 0, 0, s, palette)
        ctx.restoreGState()
    }

    /// A still portrait for the control panel.
    func portrait() -> NSImage {
        var c = Canvas(cw, chh)
        var pose = Pose()
        pose.outfit = outfit
        if !isBird { pose.stance = .sit; pose.tailUp = false }
        if family == .dog && species != .giraffe { pose.mouth = .tongue }
        drawPet(&c, species, pose, cx: cx)
        c.outline()
        c.finishLines()
        return c.trimmed(1).image(palette, scale: 6)
    }
}

/// A pet reading its book, as while you study: a still for the Mac widget, one pixel for each of the pet's own.
func readingPicture(_ sp: Species, _ outfit: Outfit, _ palette: [CGColor]) -> CGImage? {
    var c = Canvas(canvasW, canvasH), p = Pose()
    p.outfit = outfit; p.prop = .book; p.tailUp = false
    switch sp.family {
    case .bird: p.stance = .sit; if sp == .goose { p.headDY = 3; p.headDX = 2 }
    case .turtle: p.stance = .upright
    case .bat: p.eyes = .half
    default: p.stance = .lie; p.headDY = 1
    }
    drawPet(&c, sp, p, cx: canvasW / 2)
    c.outline()
    c.finishLines()
    return c.trimmed(0).image(palette).cgImage(forProposedRect: nil, context: nil, hints: nil)
}
