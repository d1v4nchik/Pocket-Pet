// The pets themselves: species, coats, and how each one is drawn in every pose.
// Style: slim silhouettes, flat colors and crisp outlines (like the original cats).

import Cocoa

// MARK: - Poses

enum Stance {
    case stand, walk, sit, lie, curl, stretch, crouch, leap, upright, eat, squash,
         fly,                                    // birds in the air
         umbrella, held,                         // seen from the front (gliding down, held up)
         front                                   // facing you, a paw pressed against the screen
}
enum Eyes { case open, closed, happy, wide, angry, dizzy, sad, up, half }
enum Mouth { case closed, open, tongue }
/// Wing (birds) or front paw (four-legged pets).
enum Arm { case rest, raised, forward, tap, down, scoop, toMouth, lick, hold }
enum Prop { case none, laptop, popcorn, calendar, glass, book,
                 cocoa }                             // its snack under a blanket (Cozy.swift)

enum Hat: String, Codable, CaseIterable {
    case none, bow, flower, crown, topHat, party, witch, cowboy, santa, beret, blueBeret = "blackBeret", ballcap, chef, garland, straw, sunflower, pinkCowboy
    /// Hats that were retired (the beanie) come off instead of losing the whole outfit.
    init(from decoder: Decoder) throws { self = Hat(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none }
    /// Wide hats sit on top of the head, so ears tip out to the sides underneath them.
    var wide: Bool { [.topHat, .witch, .cowboy, .santa, .beret, .blueBeret, .ballcap, .chef, .garland, .straw, .pinkCowboy].contains(self) }
}
enum Glasses: String, Codable, CaseIterable {
    case none, shades, hearts, round, gold, violet, threeD
    init(from decoder: Decoder) throws { self = Glasses(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none }
}
enum Neckwear: String, Codable, CaseIterable {
    case none, scarf, blueScarf, yellowScarf, orangeScarf, candyScarf, bandana, bowtie, bell, spiked, locket, tie, medal, sailor
    /// What the Closet offers. The tie is out for now (its drawings are still here): put it back in this list to bring it back.
    static let allCases: [Neckwear] = [.none, .scarf, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf, .bandana, .bowtie, .bell, .spiked, .locket, .medal, .sailor]
    init(from decoder: Decoder) throws {
        let saved = Neckwear(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none
        self = Neckwear.allCases.contains(saved) ? saved : .none          // a pet saved with one that's out wears nothing there
    }
}

struct Outfit: Codable, Equatable {
    var hat = Hat.none
    var glasses = Glasses.none
    var neck = Neckwear.none
    var cozy: Cozy? = nil           // its blanket and cup for movie nights (Cozy.swift); nil, also in anything saved before: the usual ones
    var festive: Festive? = nil     // what you picked for it during a holiday (Festive.swift)
    var float: String? = nil        // what it floats down with every day (FloatDown.swift); nil: the usual
    var gear: Gear? = nil           // its headphones, laptop, movie snack and nightcap (Gear.swift); nil: the usual ones
}

struct Pose {
    var stance = Stance.stand
    var phase = 0.0          // walk / flap cycle
    var bob = 0
    var headDX = 0
    var headDY = 0
    var eyes = Eyes.open
    var mouth = Mouth.closed
    var arm = Arm.rest
    var tail = 0.0           // tail sway phase
    var wag = 0.0            // how hard it's wagging (0 not at all, 1 all out), on top of the lazy sway
    var wagT = 0.0           // and where in the wag it is
    var tailUp = true
    var earsFlat = false
    var prop = Prop.none
    var blush = false
    var nightcap = false
    var phones = false
    var wiggle = 0
    var outfit = Outfit()
    var dyed = false         // the plain one's being drawn, `dye` comes after
    var thinking = false     // study mode, thinking very hard: a loading spinner over the head
    var spin = 0.0
    var glassT = 0.0, glassIn = 1.0, highFive = -1.0     // paw on the glass: how long it's been there, how far in view, a high five
    var tuck = 0.0           // the turtle: how far it has pulled into its shell (0 out, 1 in)
    var onBook = false       // study mode: dozing with its head on the book (otherwise the book is in front of it)
    var frontSit = false     // the fox: sitting facing you (its picture pose)
    var rest: GooseRest? = nil     // the goose: how it's resting (GooseRest.swift)
    var settle = 1.0               // ... and how far down into that its neck is (0 still up)
    var peek: Int? = nil     // the fox: peeking round the side of the screen, how far out it is (FoxPeek.swift)
    var twirl = 0.0          // dancing: how far round it has spun on the spot (radians, 0 facing the usual way)
    var bow = 1.0            // stretching: how far into it, 0 stood up, 1 chest on the floor; below 0 its rump goes down instead (-1: about to sit)
    var low = 0              // ... and how far its legs are still folded (rows), getting up off the floor
    var turned: Int? = nil   // Puff dancing: facing you (0), side on to the right (1), its back to you (2), side on to the left (3)
    var pitch = 0.0          // the shark swimming: how far its nose points up (+) or down (-) the screen, radians
    var chomp = false        // the shark: its jaws follow `mouth` (chattering, cross, wriggling, munching), not just asleep
    var asleep = false       // settled down to sleep (the shark lies flat on its belly for it)
    var lean = 0, hop = 0, slide = 0     // dancing: sway (cells the top leans over), bounce up, step sideways
    var running = false      // walking fast: the rat bounds instead of trotting
    var turn = -1.0          // study mode: a page turning over, 0 (lifting on the right) to 1 (landed on the left); -1 none
    var sip = 0              // a drink at the movies: how far into a sip it is, 0 to `sipSteps` (drinking)
    var steam = 0            // ... and which way its steam curls
    var ate = false          // ... or a bite from its paw: it's gone, the paw goes back empty
    var balloons: [Double]? = nil        // the tortoise's: how long ago each popped, below zero while it's up (Balloons.swift)
    var float: Floater? = nil      // what it floats down with, if not the usual (FloatDown.swift)
    var blower = 0           // New Year's: its party blower, rolled up (1) or this many cells out
    var hatPlay: HatPlay? = nil     // Puff with Pip up on its head: its hat shoved off, then put back on (PuffDress.swift)
    var tilt = 0.0           // the whole body tipped: nose up (+) or down (-), cells of rise per cell along (a pounce, a kick of the heels)
    var planted = false      // tipped with its feet still flat on the ground (Puff picking its hat up)
    var nest = false         // a cat on Puff's back: loafed down into the wool (Pet.tuckIntoWool hides its lower half in it)
    var knead = 0            // the cats: treading with their front paws, the near one (1) or the far one (2) pushed out
    var foot = 0             // the parrot: a foot lifted off the ground (1), or right up to scratch its head (2)
    var wings = 0            // the bat, hanging on by its feet: one wing stretched out (1 or 2) or both (3)
    var fan = 0.0            // ... and how far up they're held, 0...1
    var gape: Int? = nil     // the giraffe: how far its jaw is down: shut (0), lips parted (1), open (2), half a yawn (3), a yawn (4); the Siamese: its mouth just parting (1), or a yawn (3)
    var doze = false         // the giraffe: only nodding off, its head still up
    var rise = 0             // the tortoise: up high on straight legs (rows)
    var chew: Int? = nil     // the sheep and the giraffe chewing the cud: the jaw goes round, left (-1), middle, right (1)
    var bed: Blanket? = nil  // asleep under this one (Asleep.swift)
    var tucked = 1.0         // ... and how far it has floated down onto it: 0 in the air, 1 settled; below 0 it's slipping off
    var graze: Graze? = nil  // Puff: its head down in the grass (Grass.swift)
    var habitNo = 0          // which of its habits (above 0: MoreHabits.swift)
    var habit = -1.0         // seconds into its own little habit (Habits.swift); -1: not now
    var stretch = 0          // the giraffe: how many rows longer its neck is than usual (squashed shorter below 0)

    /// Wags: about twice a second, like a real dog's (a fox's is slower and lower). Everyone else has no wag to speak of.
    mutating func wag(_ t: Double, _ sp: Species, _ hard: Double = 1) {
        guard sp == .dalmatian || sp == .fox else { return }
        wag = hard; wagT = t * (sp == .fox ? 10 : 12.6)
    }
}

/// Where the head ended up, so outfits, bubbles and particles can follow it.
struct Anchors {
    var headX: Int
    var headTop: Int
    var headW: Int
    var eyes: [(Int, Int)]     // top-left cell of each eye
    var profile: Bool          // side-view bird head: one eye, beak to the right
    var neck: (Int, Int)
    var hatDX = 0              // hats sit further forward (the goose's head-down poses)
    var hatFit = true          // slide the hat to sit centred on the head under it (the rat's would slide back onto its ear)
    var upright = true         // false: the head pokes forward off the body, so a collar is an upright band round its neck
    var backFace: Col? = nil   // spun round so its back is to you, what its eyes and mouth turn into (the fur by default)
    var evenNeck = false       // an even number of cells wide, its middle half a cell left of `neck` (the bat, Pip facing you)
    var ratHead = 0            // Pip: it wears its own little hats, pulled this many rows down over its head
    var hatDrop = 0            // hats pulled down this much further (Pip facing you: down between its ears)
    var woolly = false         // Puff's big woolly head: it wears its own fitted outfits (PuffDress.swift)
    var throat: (x: Double, y: Double, dx: Double, dy: Double, r: Double)? = nil     // the goose: a spot about halfway up its neck, which way the neck runs there, how thick it is
    var wideHead = false       // Maple's big round head with its ears on top: hats, flowers and headphones sized to it
    var ownEars = true         // its ears stand up over its headphones' band
    var browCrown = false      // a cat or the fox: the flower crown goes round its brow, its ears standing up behind it
    var orangeFur = false      // daisies and a blue flower in its crown: pink and yellow don't show on orange
}

// MARK: - Species

enum Family { case bird, cat, dog, bat, turtle, rodent }
enum Ears { case cat, flop }
enum Tail { case cat, fluffy, thin, brush, ringed }  // brush: a fox's big tail with a white tip; ringed: a red panda's
enum Coat { case tabby, points, tabbyWhite, calico, spots, fox, redPanda }

struct QuadSpec {
    var ears: Ears
    var tail: Tail
    var coat: Coat
    var half: Int = 9      // body half-length
    var legH: Int = 4
    var bodyH: Int = 7
}

enum Species: String, CaseIterable, Identifiable, Codable {
    case goose, parrot, ginger, siamese, tuxedo, calico, dalmatian, fox, turtle, redPanda, bat, shark, rat, sheep, giraffe
    /// The pets you can pick.
    static var lineup: [Species] { allCases }
    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        switch raw {
        case "duck", "mallard", "whiteDuck": self = .goose
        case "corgi", "collie", "aussie": self = .dalmatian
        case "weasel": self = .ginger
        case "midnight": self = .tuxedo
        case "smokey": self = .siamese
        default: self = Species(rawValue: raw) ?? .goose
        }
    }

    var family: Family {
        switch self {
        case .goose, .parrot, .shark: return .bird          // the shark swims where birds fly
        case .dalmatian, .fox, .sheep, .giraffe: return .dog          // the sheep hops about with its tongue out, like a puppy
        case .bat: return .bat
        case .turtle: return .turtle
        case .rat: return .rodent
        default: return .cat
        }
    }
    var isBird: Bool { family == .bird }
    /// Hooves, not paws: they never put one up on the glass, wave or swat with it.
    var hoofed: Bool { self == .sheep || self == .giraffe }

    var title: String {
        switch self {
        case .goose: return "Goose"
        case .parrot: return "Parrot"
        case .ginger: return "Ginger cat"
        case .siamese: return "Siamese"
        case .tuxedo: return "Tabby cat"        // the case keeps its old name so saved pets carry over
        case .calico: return "Calico"
        case .dalmatian: return "Dalmatian"
        case .fox: return "Fox"
        case .redPanda: return "Red panda"
        case .turtle: return "Tortoise"            // (the case keeps its first name so saved pets carry over)
        case .bat: return "Bat"
        case .shark: return "Shark"
        case .rat: return "Rat"
        case .sheep: return "Sheep"
        case .giraffe: return "Giraffe"
        }
    }

    /// How big it's drawn next to the others (a rat is a little thing: clearly smaller than a cat).
    var bodySize: CGFloat { self == .rat ? 0.7 : 1 }

    var defaultName: String {
        switch self {
        case .goose: return "Honk"
        case .parrot: return "Kiwi"
        case .ginger: return "Mango"
        case .siamese: return "Mochi"
        case .tuxedo: return "Pebble"
        case .calico: return "Patches"
        case .dalmatian: return "Domino"
        case .fox: return "Ember"
        case .redPanda: return "Maple"
        case .turtle: return "Mossy"
        case .bat: return "Luna"
        case .shark: return "Bubbles"
        case .rat: return "Pip"
        case .sheep: return "Puff"
        case .giraffe: return "Noodle"
        }
    }

    var vocal: (word: String, sound: String) {
        if self == .parrot { return (["HELLO!", "SQUAWK!", "HI THERE", "PRETTY BIRD"].randomElement()!, "whistle") }
        if self == .fox { return ("YIP", "yip") }
        if self == .sheep { return (["BAA!", "MEEH", "BAA BAA"].randomElement()!, "baa") }
        if self == .giraffe { return (["HUMMM", "HMM?", "MMMM"].randomElement()!, "hum") }     // giraffes hum, very low
        if self == .shark { return (["CHOMP!", "BLUB", "NOM NOM"].randomElement()!, "blub") }
        if self == .redPanda { return ("EEP", "twitter") }        // a red panda's twitter
        switch family {
        case .bird: return ("HONK", "honk")
        case .dog: return ("WOOF", "woof")
        case .cat: return ("MEOW", "meow")
        case .bat: return ("SQUEAK", "chitter")
        case .turtle: return ("HMM", "mm")
        case .rodent: return (["SQUEAK!", "EEP", "SQUEAK SQUEAK"].randomElement()!, "squeak")
        }
    }

    /// Its small happy sound: a snack, a pat, picked up, hello.
    var cheer: String {
        switch self {
        case .goose: return "quack"
        case .sheep: return "meh"
        case .redPanda: return "twitter"
        default: return family == .cat ? "mrrp" : vocal.sound
        }
    }

    /// Cross, or startled into the air.
    var alarm: String {
        switch self {
        case .goose: return "honk2"
        case .redPanda: return "huff"
        case .turtle: return "sigh"             // a tortoise pulling into its shell pushes its breath out
        default: return family == .cat ? "hiss" : vocal.sound
        }
    }

    /// The three food buttons in its menu, picked for the animal it is. The first is its favourite.
    var foods: [(ItemKind, String)] {
        switch self {
        case .ginger: return [(.fish, "Fish"), (.drumstick, "Chicken"), (.egg, "Egg")]
        case .siamese: return [(.sushi, "Sushi"), (.shrimp, "Shrimp"), (.fish, "Fish")]
        case .tuxedo: return [(.drumstick, "Chicken"), (.steak, "Beef"), (.shrimp, "Shrimp")]
        case .calico: return [(.shrimp, "Shrimp"), (.egg, "Egg"), (.fish, "Fish")]
        case .dalmatian: return [(.bone, "Bone"), (.sausage, "Sausage"), (.steak, "Steak")]
        case .fox: return [(.berry, "Berries"), (.egg, "Egg"), (.drumstick, "Chicken")]
        case .goose: return [(.bread, "Bread"), (.peas, "Peas"), (.lettuce, "Lettuce")]
        case .parrot: return [(.nut, "Nut"), (.banana, "Banana"), (.apple, "Apple")]
        case .bat: return [(.mango, "Mango"), (.watermelon, "Watermelon"), (.banana, "Banana")]      // a fruit bat
        case .redPanda: return [(.bamboo, "Bamboo"), (.grapes, "Grapes"), (.apple, "Apple")]         // bamboo is nearly all they eat
        case .turtle: return [(.carrot, "Carrot"), (.dandelion, "Dandelion"), (.lettuce, "Lettuce")]   // tortoises eat plants
        case .shark: return [(.fish, "Fish"), (.squid, "Squid"), (.crab, "Crab")]
        case .rat: return [(.cheese, "Cheese"), (.peanut, "Peanut"), (.cookie, "Cookie")]
        case .sheep: return [(.clover, "Clover"), (.apple, "Apple"), (.carrot, "Carrot")]
        case .giraffe: return [(.leaves, "Leaves"), (.carrot, "Carrot"), (.lettuce, "Lettuce")]      // acacia leaves, mostly
        }
    }

    /// Eats meat or fish, so it gets the savoury one of a holiday's two foods.
    var eatsMeat: Bool { family == .cat && self != .redPanda || [.dalmatian, .fox, .shark].contains(self) }


    /// The menu's food buttons: on a holiday, the last one makes room for that holiday's food.
    func menu(_ holiday: Season?) -> [(ItemKind, String)] {
        guard let treat = holiday?.food(meat: eatsMeat) else { return foods }
        return [foods[0], foods[1], treat]
    }

    /// How long a full belly lasts, awake, in hours. The order follows how often the real animal eats; the hours
    /// are squeezed to fit a day at the computer (a shark can really go for weeks).
    var hungerHours: Double {
        switch self {
        case .rat: return 4                                       // about ten meals a day
        case .ginger: return 4.5                                  // cats: 12 to 20 small ones
        case .siamese, .tuxedo: return 5
        case .calico: return 5.5
        case .giraffe, .redPanda, .bat: return 5                  // eats 16 to 20 hours a day; up to 13; on and off all night
        case .parrot, .goose: return 6                            // 4 to 8 hours a day; 4 to 6
        case .fox: return 8                                       // small meals, and it buries the rest for later
        case .dalmatian: return 10                                // two meals a day
        case .sheep: return 10                                    // grazes 7 hours a day, so it tops itself up (World.updateStats)
        case .turtle: return 14                                   // a grown one is fine with a meal every two or three days
        case .shark: return 16
        }
    }

    /// How long the real animal sleeps in a day (faculty.washington.edu/chudler/chasleep.html, or its nearest relative
    /// there). It sets how soon this pet gets tired, and how long a nap takes to put that right.
    var sleepHours: Double {
        switch self {
        case .bat: return 19.9
        case .turtle: return 18
        case .redPanda: return 15
        case .rat: return 12.6
        case .ginger, .siamese, .tuxedo, .calico: return 12.1
        case .parrot: return 11.7
        case .goose: return 10.8
        case .dalmatian: return 10.6
        case .fox: return 9.8
        case .shark: return 7
        case .sheep: return 5.9
        case .giraffe: return 4.5
        }
    }
    /// Hours awake from full of energy to worn out, and the minutes of sleep that make up for it: 10 and 15 for a cat.
    var tiredHours: Double { 120 / sleepHours }
    var napMinutes: Double { 15 * sleepHours / 12 }

    var quad: QuadSpec {
        switch self {
        case .siamese: return QuadSpec(ears: .cat, tail: .fluffy, coat: .points)
        case .tuxedo: return QuadSpec(ears: .cat, tail: .cat, coat: .tabbyWhite)
        case .fox: return QuadSpec(ears: .cat, tail: .brush, coat: .fox, half: 9, legH: 4, bodyH: 6)
        case .redPanda: return QuadSpec(ears: .cat, tail: .ringed, coat: .redPanda, half: 9, legH: 4, bodyH: 7)
        case .calico: return QuadSpec(ears: .cat, tail: .cat, coat: .calico)
        case .dalmatian: return QuadSpec(ears: .flop, tail: .thin, coat: .spots, half: 9, legH: 5, bodyH: 6)
        default: return QuadSpec(ears: .cat, tail: .cat, coat: .tabby)
        }
    }

    /// Its own colours. The line round it is a deep shade of its coat (whiskers too), like the giraffe's (a warm brown for the white goose); clothes and
    /// things keep the usual dark line (Canvas.finishLines).
    var colors: [Col: UInt32] {
        switch self {
        case .goose:
            return [.body: 0xffffff, .bodyShade: 0xf0e6da, .wing: 0xfaf5ee, .wingDark: 0xcebeb0, .outline: 0x4a3230, .whisker: 0x4a3230]
        case .ginger:
            return [.body: 0xffa04a, .bodyShade: 0xe0823a, .mark: 0xdd7a2c, .belly: 0xfff1d8, .nose: 0xff9db4, .inner: 0xff9db4,
                    .outline: 0x80330c, .whisker: 0x80330c]
        case .siamese:
            return [.body: 0xf6eee2, .bodyShade: 0xe0d4c4, .mark: 0x6f5c58, .markShade: 0x7d5546, .mark2: 0x9c7d6e, .belly: 0xfffaf2, .eye: 0x3a2620,
                    .nose: 0x4a3029, .inner: 0xf6b9cb, .blush: 0xf6b9cb, .mouth: 0x7c2f3a, .tongue: 0xe8909c, .ring: 0x2b2738, .outline: 0x5a3324, .whisker: 0x5a3324]
        case .tuxedo:       // a grey tabby with a cream blaze, chest and toes
            return [.body: 0x7e7168, .bodyShade: 0x6c6058, .mark: 0x5d5047, .belly: 0xd8d1b5, .eye: 0x392c24,
                    .nose: 0xe0889a, .inner: 0xd8d1b5, .mouth: 0xc9677a, .tongue: 0xe0889a, .outline: 0x3d2413, .whisker: 0x3d2413]
        case .fox:
            return [.body: 0xfd921e, .bodyShade: 0xe27c12, .mark: 0xfd921e, .mark2: 0x5b5257, .belly: 0xffffff,
                    .markShade: 0x8e6768, .eye: 0x2b2738, .nose: 0x2b2738, .inner: 0xffffff, .ring: 0x8a4f2c,
                    .outline: 0x7a2606, .whisker: 0x7a2606]
        case .redPanda:     // cute Pinterest red pandas: soft salmon fur, white face markings, chocolate legs, arms and tummy, dark red ear insides
            return [.body: 0xd68468, .bodyShade: 0xbf6e55, .bodyLight: 0xe29a80, .belly: 0xfaf6f0, .bellyShade: 0xe8ddd2,
                    .mark: 0x5c2f24, .markShade: 0x47231b, .mark2: 0xa8442e, .accent: 0x6e2418,
                    .eye: 0x1a1010, .eyeHi: 0xffffff, .nose: 0x1a1010, .inner: 0x852e1e, .mouth: 0x852e1e, .tongue: 0xe58a95,
                    .blush: 0xf4a0a0, .outline: 0x4e120e, .whisker: 0x4e120e]
        case .turtle:       // the reference picture's colours: olive skin, brown shell, a blue nightcap with yellow dots
            return [.body: 0xa8a848, .bodyShade: 0x607818, .bodyLight: 0xb4b456, .mark: 0xa87830, .markShade: 0xa86030,
                    .mark2: 0xc0a860, .accent: 0x784800, .inner: 0xc07848, .belly: 0xc0a848, .bellyShade: 0xa89038,
                    .wing: 0x4878f0, .wingDark: 0x3a62cc, .ring: 0xf0d848, .tongue: 0x900000, .mouth: 0x161616,
                    .eye: 0x161616, .eyeHi: 0xffffff, .outline: 0x3c420a, .blush: 0xf09090, .whisker: 0x3c420a]
        case .parrot:       // a scarlet macaw, the reference's colours: red, a pale face, yellow and blue wings, a blue-edged tail
            return [.body: 0xe15635, .bodyShade: 0x9c3435, .mark: 0xd42e30, .markShade: 0x783c44, .belly: 0xdac7b9,
                    .accent: 0xffdd3d, .mark2: 0xffc10c, .wing: 0x378ada, .wingDark: 0x275fac, .speculum: 0x67b1d8,
                    .ring: 0x23b14b, .beak: 0xfaf6ed, .beakDark: 0x434a52, .nose: 0xf0dcaa, .inner: 0xd2a665,
                    .feet: 0x525d7d, .eye: 0x434a52, .outline: 0x6b0f1e, .whisker: 0x6b0f1e]
        case .shark:        // the reference's soft blues, cream lips, a rosy mouth and a peachy belly
            return [.body: 0x6496b8, .bodyShade: 0x4a74a0, .bodyLight: 0x8ab8d6, .belly: 0xf0ece2, .mouth: 0x9a5a64, .tongue: 0xe07a68,
                    .mark: 0xe8c4b4, .blush: 0xf4a0a8, .outline: 0x1c3c6c, .eye: 0x3a4560, .whisker: 0x1c3c6c]
        case .rat:          // a white rat: snowy fur, pink ears, nose, paws and tail, dark shiny eyes
            return [.body: 0xfbf8f4, .bodyShade: 0xe6ddd8, .mark: 0xf7d9dc, .inner: 0xf3a3b0, .nose: 0xf07f95, .feet: 0xf4aab6,
                    .accent: 0xf2b3bc, .eye: 0x2e2230, .blush: 0xffc4cb, .tongue: 0xff98aa, .whisker: 0xb4a8b2, .outline: 0x7a3a50]
        case .sheep:        // a Valais Blacknose: creamy white wool with a warm shadow underneath, a black face, tan horns
            return [.body: 0xfffbf2, .bodyShade: 0xf1e2c8, .bodyLight: 0xffffff, .belly: 0xfffbf2, .bellyShade: 0xe2c89e,
                    .mark2: 0x4a3c40, .markShade: 0x3a2f33, .eye: 0x17111a, .eyeHi: 0xffffff, .inner: 0xb8a8b0,
                    .blush: 0xec8ea6, .mouth: 0x8a3b52, .tongue: 0xff8fa6, .accent: 0xe8d2a8, .feet: 0xc4a274,
                    .outline: 0x533322, .whisker: 0x533322]
        case .giraffe:      // the reference picture's colours: pale yellow with an orange-cream shade, orange patches, a dark red line
            return [.body: 0xfef492, .bodyShade: 0xffc965, .mark: 0xef762d, .belly: 0xffffff, .blush: 0xfc8e73, .eye: 0x720b0e,
                    .outline: 0x720b0e, .whisker: 0x720b0e, .mouth: 0x9c3a4a, .tongue: 0x8a6aa8]
        case .calico:
            return [.body: 0xffffff, .bodyShade: 0xdfe0e8, .mark: 0xf4a24a, .mark2: 0x3b3645, .belly: 0xffffff,
                    .outline: 0x5e2a0e, .whisker: 0x5e2a0e]
        case .dalmatian:
            return [.body: 0xffffff, .bodyShade: 0xe6e3ee, .mark: 0x3a3440, .belly: 0xffffff, .nose: 0x3a3440,
                    .outline: 0x3a305c, .whisker: 0x3a305c]
        case .bat:
            return [.body: 0x4f4166, .bodyShade: 0x3d3252, .wing: 0x6a5785, .wingDark: 0x392e4e, .belly: 0x6f5f88,
                    .witch: 0x2a2533, .witchDark: 0x1c1824, .witchLight: 0x4a4160,   // a dark witch hat, so it doesn't melt into the purple bat
                    .inner: 0xf08aac, .mark: 0x241f2e, .eye: 0x241f2e, .eyeHi: 0xffffff, .nose: 0x241f2e, .outline: 0x26104e, .whisker: 0x26104e]
        }
    }
}

// MARK: - Props

func drawLaptop(_ c: inout Canvas, lx: Int, g: Int) {
    c.thick(lx + 9, g - 2, lx + 11, g - 11, 1, .lapGlow)
    c.thick(lx + 10, g - 1, lx + 12, g - 11, 2, .lapLid)
    c.hline(lx, lx + 10, g, .lapLid)
    c.hline(lx, lx + 9, g - 1, .lapKeys)
}

/// The same laptop from the front, for the pets that sit facing you: the back of its lid towards you, a light edge along the
/// top and a little logo in the middle, the keyboard below. 17 wide; `bottom`: the keyboard's last row.
func drawLaptopFront(_ c: inout Canvas, cx: Int, bottom: Int) {
    c.rect(cx - 6, bottom - 7, 13, 6, .lapLid)
    c.hline(cx - 6, cx + 6, bottom - 8, .lapEdge); c.set(cx, bottom - 4, .lapLogo)
    c.rect(cx - 8, bottom - 1, 17, 2, .lapKeys)
}

func drawPopcorn(_ c: inout Canvas, bx: Int, g: Int) {
    let bt = g - 7
    popcornAt = (bx, bt - 3)
    let rows: [(Int, Int)] = [(0, 6), (0, 6), (0, 6), (1, 5), (1, 5), (1, 5), (1, 5), (1, 5)]
    for (i, sp) in rows.enumerated() {
        for xx in sp.0...sp.1 { c.set(bx + xx, bt + i, i == 0 || xx % 2 == 0 ? .popRed : .popCream) }
    }
    let corn: [(Int, Int, Col)] = [(0, -1, .popCream), (1, -1, .popYellow), (2, -1, .popCream), (3, -1, .popCream),
                                   (4, -1, .popYellow), (5, -1, .popCream), (6, -1, .popCream), (1, -2, .popCream),
                                   (2, -2, .popYellow), (4, -2, .popCream), (5, -2, .popCream), (3, -3, .popCream)]
    for (dx, dy, col) in corn { c.set(bx + dx, bt + dy, col) }
}

/// A big open book lying on the floor, pages curling up at the ends, navy cover underneath; now and then a page lifts,
/// arcs over the spine and settles on the other side (study mode).
/// x, y: its top-left; it's 17 wide and 6 tall, so y = the floor row - 5.
/// (lastBook: where it went, so its edge can be lined where it meets the pet: white fur and white pages would merge.)
var lastBook: (x: Int, y: Int, w: Int, h: Int)?
/// Puff's neckwear was put on already, under whatever it holds in front of it (drawSheep), so drawPet leaves it off.
var puffNeckDrawn = false

func drawBook(_ c: inout Canvas, x: Int, y: Int, turn: Double = -1, rise: Double = 6) {
    lastBook = (x, y - 6, 17, 12)            // the turning page reaches up above it
    c.sprite(x, y, ["PP.............PP", ".PPP.........PPP.", ".PPPPPPPKPPPPPPP.", "PPLLLPPPKPPPLLLPP", "NNNNNNNNNNNNNNNNN", ".NNNNNNNNNNNNNNN."],
             ["P": .page, "K": .lapLight, "L": .lapLight, "N": .bookCover])
    if turn >= 0 {
        let a = Double.pi * min(1, turn), sx = x + 8, sy = y + 2
        let ex = sx + Int((7 * cos(a)).rounded()), ey = sy - Int((rise * sin(a)).rounded())
        let mx = sx + Int((4 * cos(a)).rounded()), my = sy - Int(((rise - 1) * sin(a)).rounded()) - 1     // the page bows as it goes over
        c.thick(sx, sy, mx, my, 1, .page); c.thick(mx, my, ex, ey, 1, .page)
    }
}

/// Pip's book: the big open book with longer pages, so with its head down on it both ends still curl up either side
/// of its chin. 21 wide: y = the floor row - 5.
func drawRatBook(_ c: inout Canvas, x: Int, y: Int, turn: Double = -1) {
    lastBook = (x, y - 6, 21, 12)            // the turning page reaches up above it
    c.sprite(x, y, ["PP.................PP", ".PPP.............PPP.", ".PPPPPPPPPKPPPPPPPPP.", "PPLLLLPPPPKPPPPLLLLPP",
                    "NNNNNNNNNNNNNNNNNNNNN", ".NNNNNNNNNNNNNNNNNNN."],
             ["P": .page, "K": .lapLight, "L": .lapLight, "N": .bookCover])
    if turn >= 0 {
        let a = Double.pi * min(1, turn), sx = x + 10, sy = y + 2
        let ex = sx + Int((9 * cos(a)).rounded()), ey = sy - Int((6 * sin(a)).rounded())
        let mx = sx + Int((5 * cos(a)).rounded()), my = sy - Int((5 * sin(a)).rounded()) - 1     // the page bows as it goes over
        c.thick(sx, sy, mx, my, 1, .page); c.thick(mx, my, ex, ey, 1, .page)
    }
}

/// A book standing open on the floor in front of the turtle, both pages showing, a spine down the middle.
/// 9 wide and 9 tall: y = the floor row - 8.
func drawUprightBook(_ c: inout Canvas, x: Int, y: Int) {
    lastBook = (x, y, 9, 9)
    c.sprite(x, y, [".NNNNNNN.", "NPPPKPPPN", "NPLLKLLPN", "NPPPKPPPN", "NPLLKLLPN", "NPPPKPPPN", "NPLLKLLPN", "NPPPKPPPN", "NNNNNNNNN"],
             ["P": .page, "L": .lapLight, "K": .lapLight, "N": .bookCover])
}

func drawCalendar(_ c: inout Canvas, x: Int, y: Int) {
    c.rect(x, y, 7, 7, .page)
    c.rect(x, y, 7, 2, .pageRed)
    c.set(x + 1, y - 1, .lapDark); c.set(x + 5, y - 1, .lapDark)
    c.hline(x + 1, x + 5, y + 3, .lapLight)
    c.hline(x + 1, x + 4, y + 5, .lapLight)
}

/// A glass of water, held up for the water reminder.
func drawGlass(_ c: inout Canvas, x: Int, y: Int) {
    c.sprite(x, y, ["G...G", "GLLLG", "GWwWG", "GWwWG", "GWWWG", ".GGG."], ["G": .glassEdge, "L": .waterLight, "W": .water, "w": .white])
}

func drawUmbrella(_ c: inout Canvas, ux: Int, top: Int, handleTo: (Int, Int)) {
    c.thick(ux, top + 5, handleTo.0, handleTo.1, 1, .handle)
    c.set(ux, top, .handle)
    let rows: [(Int, Int)] = [(-2, 2), (-4, 4), (-6, 6), (-7, 7)]
    for (i, sp) in rows.enumerated() {
        for x in sp.0...sp.1 { c.set(ux + x, top + 1 + i, ((x + 8) / 3) % 2 == 0 ? .umbA : .umbB) }
    }
    for x in [-7, -6, -5, -1, 0, 1, 5, 6, 7] { c.set(ux + x, top + 5, ((x + 8) / 3) % 2 == 0 ? .umbA : .umbB) }
}

// MARK: - Goose

private func profileEye(_ c: inout Canvas, _ e: Eyes, _ ex: Int, _ ey: Int) {
    switch e {
    case .open, .half: c.set(ex, ey, .eye)
    case .up: c.set(ex + 1, ey, .eye)          // looking up and ahead (a row higher, the outline would swallow it)
    case .closed: c.hline(ex - 1, ex, ey + 1, .eye)
    case .happy: c.set(ex - 1, ey + 1, .eye); c.set(ex, ey, .eye); c.set(ex + 1, ey + 1, .eye)
    case .wide: c.rect(ex, ey, 2, 2, .eye); c.set(ex, ey, .eyeHi)
    case .angry: c.set(ex, ey + 1, .eye); c.set(ex, ey, .eye); c.set(ex - 1, ey - 1, .eye)
    case .sad: c.set(ex, ey + 1, .eye); c.set(ex, ey, .eye); c.set(ex + 1, ey - 1, .eye)
    case .dizzy: for (dx, dy) in [(-1, 0), (1, 0), (0, 1), (-1, 2), (1, 2)] { c.set(ex + dx, ey + dy, .eye) }
    }
}

private func gooseWing(_ c: inout Canvas, _ arm: Arm, cx: Int, r0: Int) {
    switch arm {
    case .raised:
        c.region(cx, r0 - 6, [(-11, -10), (-12, -8), (-12, -6), (-11, -4), (-10, -2), (-9, 0), (-8, 1), (-7, 1), (-5, 0)], fill: .wing, edge: .wingDark)
    case .forward, .scoop, .toMouth, .hold:
        c.region(cx, r0 + 3, [(-6, 3), (-7, 8), (-7, 10), (-6, 9), (-4, 5)], fill: .wing, edge: .wingDark)
    case .tap:
        c.region(cx, r0 + 3, [(-6, 3), (-7, 7), (-7, 8), (-6, 9), (-4, 10), (7, 11), (9, 11)], fill: .wing, edge: .wingDark)
    case .down:                                            // beating down: the leaf swings below its belly line
        c.region(cx, r0 + 3, [(-7, 1), (-10, 2), (-12, 1), (-13, 0), (-13, -2), (-13, -4), (-12, -6), (-11, -8)], fill: .wing, edge: .wingDark)
    default: break
    }
}

/// The goose's body, row by row from its tail down (columns from its tail): deep and round at the chest, the back running
/// level to a small tail. It's the same in everything it does; only its legs and its neck move.
private let gooseStanding = [(0, 1), (0, 3), (1, 19), (2, 20), (3, 21), (4, 21), (5, 21), (6, 21), (7, 20), (9, 19), (11, 17)]
/// Asleep: round behind, down to the floor, the wing folded inside, with a small tail tipped up. Its blanket covers that.
private let gooseAsleep = [(-4, -4), (-4, -2), (-3, 18), (-2, 20), (-1, 20), (-1, 20), (-1, 20), (0, 20), (1, 20), (3, 19)]
private let gooseInBed = [(1, 0), (1, 0), (2, 18), (0, 20), (-1, 20), (-1, 20), (-1, 20), (0, 20), (1, 20), (3, 19)]
private let gooseSitting = [(0, 1), (0, 3), (1, 19), (2, 20), (3, 21), (3, 21), (4, 21), (4, 21), (5, 21), (6, 20)]
private let gooseHead = [(2, 4), (1, 5), (0, 6), (0, 6), (1, 5)]

/// Where its neck goes from its chest: two points it bends round, and where it meets the head.
private struct GooseNeck {
    var a: (Double, Double), b: (Double, Double), end: (Double, Double)
    static let up = GooseNeck(a: (3.4, -5), b: (-2.6, -7), end: (2.4, -12.2))
    static let grazing = GooseNeck(a: (4.5, -2.6), b: (9, -0.6), end: (10.2, 8.6))
    static let folded = GooseNeck(a: (3, -1), b: (0.5, -3), end: (0.6, -5))
    static let overCup = GooseNeck(a: (2.5, -8), b: (7.5, -8), end: (6.4, -4.2))

    func toward(_ o: GooseNeck, _ k: Double) -> GooseNeck {
        func mix(_ p: (Double, Double), _ q: (Double, Double)) -> (Double, Double) { (p.0 + (q.0 - p.0) * k, p.1 + (q.1 - p.1) * k) }
        return GooseNeck(a: mix(a, o.a), b: mix(b, o.b), end: mix(end, o.end))
    }
}

/// Long-necked goose, side view facing right.
private func drawGoose(_ c: inout Canvas, _ pose: Pose, cx: Int) -> Anchors {
    var p = pose
    let g = c.h - 2
    let st = p.stance
    let sitting = st == .sit || st == .lie || st == .curl
    let airborne = st == .fly || st == .held || st == .umbrella || st == .leap
    var skyward = false
    if let r = p.rest, st == .sit, p.prop == .none {
        switch r {
        case .plump: p.headDY += Int((3 * p.settle).rounded())
        case .loaf: p.headDY += Int((8 * p.settle).rounded())
        case .chin: p.headDX -= p.settle > 0.5 ? 1 : 0; p.headDY += Int((12 * p.settle).rounded()); if p.settle >= 1 { p.eyes = .closed }
        case .sky: skyward = true; p.mouth = .open
        }
    }
    let tucked = sitting && p.rest == nil && p.prop == .none && [.closed, .half].contains(p.eyes) && p.headDX <= 0 && p.headDY >= 10       // asleep
    let body = tucked ? (p.bed != nil && p.tucked > 0.75 ? gooseInBed : gooseAsleep) : sitting ? gooseSitting : gooseStanding
    let legLen = sitting ? 0 : st == .squash ? 1 : 3
    let bb = airborne ? g - 5 : g - legLen
    let ox = cx - 14, top = min(bb + (sitting ? 0 : p.bob), g) - body.count + 1

    // legs, the far one darker; tucked away under it when it's down
    if st == .fly {
        c.hline(cx - 9, cx - 6, bb, .beakDark); c.hline(cx - 6, cx - 3, bb + 1, .feet)
    } else if !sitting {
        for (i, lx) in [cx - 5, cx].enumerated() {
            let col: Col = i == 0 ? .beakDark : .feet
            if airborne {
                let len = Int(p.phase) % 2 == i ? 4 : 3
                for y in (bb + 1)...(bb + len) { c.set(lx, y, col) }
                c.set(lx + 1, bb + len, col)
            } else {
                var dx = 0, lift = 0
                if st == .walk {
                    let turn = p.phase / (2 * Double.pi) + (i == 0 ? 0 : 0.5), at = turn - turn.rounded(.down)
                    dx = Int((at < 0.5 ? 2 - 8 * at : 8 * at - 6).rounded()); lift = at > 0.55 && at < 0.95 ? 1 : 0
                }
                let foot = g - lift, from = min(foot, top + body.count)
                for y in from...foot { c.set(lx + Int((Double(dx) * Double(y - from + 1) / Double(foot - from + 1)).rounded()), y, col) }
                c.hline(lx + dx, lx + dx + 2, foot, col)
            }
        }
    }

    for (i, r) in body.enumerated() where r.0 <= r.1 {
        c.hline(ox + r.0, ox + r.1, top + i, i >= body.count - 2 ? .bodyShade : .body)
        if i > 3 && i < body.count - 2 { c.set(ox + r.0, top + i, .bodyShade) }
    }

    if p.prop == .laptop { drawLaptop(&c, lx: cx + 9, g: g) }
    if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 9, g: g) }
    if p.prop == .calendar { drawCalendar(&c, x: cx + 8, y: top) }
    if p.prop == .book { drawBook(&c, x: cx + 1, y: c.h - 7, turn: p.turn) }
    if p.prop == .glass { drawGlass(&c, x: cx + 9, y: top + 1) }

    // its neck: a soft S, wide where it grows out of its chest and back. The further down its head goes the more it bends,
    // forward to the ground or folded back over its chest.
    let down = p.headDY <= 0 ? Double(p.headDY) : Double(p.headDY) - 5 * min(1, Double(p.headDY) / 12)
    let out = min(1, max(0, Double(p.headDX + 1) / 4)), deep = min(1, max(0, down) / 19)
    var slim = 0.0
    var neck = GooseNeck.up.toward(.folded, min(1, max(0, down) / 7.2)).toward(GooseNeck.up.toward(.grazing, deep), out)
    if sitting && out > 0.5 {                              // eating or drinking from what's in front of it: arched over it
        let bend = min(1, max(0, down) / 7)
        neck = GooseNeck.up.toward(.overCup, bend); slim = 0.8 * bend
    }
    neck.end = (GooseNeck.up.end.0 + Double(p.headDX) + 4 * deep * deep * out, GooseNeck.up.end.1 + down)
    if down <= 0 { neck.b.1 += down * 0.7; neck.b.0 += Double(p.headDX) * 0.6 }
    neck.end.1 += sitting ? Double(p.bob) : 0
    let jx = Double(ox) + 17.2, jy = Double(top) + 4.6
    let hx = Int((jx + neck.end.0 - 2.7).rounded()), ht = min(g - 4, Int((jy + neck.end.1 - 3.2).rounded()))
    let ex = Double(hx) + 2.7, ey = Double(ht) + 3.2
    var throat = (x: 0.0, y: 0.0, dx: 0.0, dy: 0.0, r: 0.0), was = (x: jx, y: jy)
    for i in 0...40 {
        let t = Double(i) / 40, u = 1 - t, w0 = u * u * u, w1 = 3 * u * u * t, w2 = 3 * u * t * t, w3 = t * t * t
        let x = w0 * jx + w1 * (jx + neck.a.0) + w2 * (jx + neck.b.0) + w3 * ex
        let y = w0 * jy + w1 * (jy + neck.a.1) + w2 * (jy + neck.b.1) + w3 * ey
        let r = 4 - 1.95 * min(1, t * (1.5 + 1.7 * slim))
        if i <= 25, i <= 8 || hypot(x - ex, y - ey) > 5.4 {           // halfway up, or lower when its head comes down near it
            let n = max(0.01, hypot(x - was.x, y - was.y))
            throat = (x, y, i == 0 ? 0 : (x - was.x) / n, i == 0 ? -1 : (y - was.y) / n, r)
        }
        was = (x, y)
        for yy in Int((y - r).rounded(.up))...Int((y + r).rounded(.down)) where yy <= g {
            let half = max(0, r * r - (Double(yy) - y) * (Double(yy) - y)).squareRoot()
            let l = Int((x - half).rounded(.up)), rr = Int((x + half).rounded(.down))
            if l <= rr { c.hline(l, rr, yy, sitting && yy == g ? .bodyShade : .body) }
        }
    }
    if sitting && down > 5.5 && out < 0.5 { throat = (Double(hx) + 2.7, Double(ht) + 6.4, 0, -1, 3.3) }        // tucked in: straight round it under its chin
    if down < 3, let l = ((ox + 10)...(ox + 20)).first(where: { c.get($0, top) != 0 }) {      // rounded off where it meets its back
        c.hline(l - 2, l - 1, top + 1, .body); c.set(l - 1, top, .body)
    }

    // the wing: a long leaf from its shoulder, coming to a point by its tail
    if p.arm == .rest {
        let wing = tucked ? [(8, 14), (6, 16), (4, 17), (4, 17), (6, 16), (9, 14)] : [(8, 14), (4, 16), (1, 17), (3, 17), (6, 16), (9, 14)]
        for (i, r) in wing.enumerated() {
            for x in r.0...r.1 {
                let edge = i > 0 && (i == wing.count - 1 || x < wing[i + 1].0 || x > wing[i + 1].1 || x == r.1 && i > 1)
                c.set(ox + x, top + 2 + i, edge ? .wingDark : .wing)
            }
        }
    } else { gooseWing(&c, p.arm, cx: cx, r0: top - 1) }

    // its head, always the same one
    c.spans(hx, ht, gooseHead, .body)
    if sitting && down > 5.5 && out < 0.5 && ht + 5 <= g { c.hline(hx + 1, hx + 5, ht + 5, .bodyShade) }        // chin on its chest
    if skyward {
        for (x, y) in [(5, -1), (6, -1), (6, -2), (7, -2), (7, -3)] { c.set(hx + x, ht + y, .beak) }
        c.set(hx + 7, ht, .mouth)
        for (x, y) in [(7, 1), (8, 0), (8, 1), (9, 0)] { c.set(hx + x, ht + y, .beakDark) }
    } else if p.mouth != .closed {
        c.hline(hx + 7, hx + 9, ht + 1, .beak); c.hline(hx + 7, hx + 8, ht + 2, .mouth); c.hline(hx + 7, hx + 8, ht + 3, .beakDark)
    } else {
        c.hline(hx + 7, hx + 9, ht + 2, .beak); c.hline(hx + 7, hx + 8, ht + 3, .beakDark)
    }
    if !p.phones { c.hline(hx + 3, hx + 4, ht + 3, .blush) }
    switch p.eyes {
    case .open, .up: c.set(hx + 4, ht + 1, .eye); c.set(hx + 4, ht + 2, .eye)       // looking up too: further over, the line round it swallows its eye
    case .half: c.set(hx + 4, ht + 2, .eye)
    case .closed, .angry: profileEye(&c, p.eyes, hx + 4, ht + 1)
    default: profileEye(&c, p.eyes, hx + 3, ht + 1)                                    // the wider ones: clear of the line too
    }
    return Anchors(headX: hx + 3, headTop: ht, headW: 7, eyes: [(hx + 4, ht + 1)], profile: true, neck: (hx + 2, ht + 5),
                   hatDX: p.headDY >= 9 ? 1 : 0, throat: throat)
}

// MARK: - Cats and the dalmatian

private func sock(_ q: QuadSpec) -> Col {
    switch q.coat {
    case .tabbyWhite: return .belly
    case .points: return .mark
    case .fox: return .mark2
    case .redPanda: return .mark
    default: return .body
    }
}

/// Legs: a red panda's are black all the way up.
private func legCol(_ q: QuadSpec, far: Bool) -> Col {
    q.coat == .redPanda ? (far ? .markShade : .mark) : (far ? .bodyShade : .body)
}

/// A red panda's tail: thick and bushy, in red and buff rings, with a dark brown tip. A smooth curve runs through the
/// points; every cell near enough to it is tail, bushiest in the middle and rounding off to the tip, and each cell is
/// coloured by how far along the curve it sits, so the rings go straight across it whichever way it bends.
private func ringedTail(_ c: inout Canvas, _ pts: [(Int, Int)], _ w: Int, edge: Bool = false) {
    ringedTail(&c, pts.map { (Double($0.0), Double($0.1)) }, w, edge: edge)
}

private func ringedTail(_ c: inout Canvas, _ pts: [(Double, Double)], _ w: Int, edge: Bool = false) {
    // the points are where a w-thick stroke's top-left corner runs, so the curve itself runs through their middles
    let off = Double(w - 1) / 2
    let P = pts.map { ($0.0 + off, $0.1 + off) }
    var curve: [(x: Double, y: Double)] = []
    for i in 0..<(P.count - 1) {                          // Catmull-Rom, ends doubled
        let p0 = P[max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[min(P.count - 1, i + 2)]
        for k in 0..<24 {
            let t = Double(k) / 24, t2 = t * t, t3 = t2 * t
            func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
                0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3)
            }
            curve.append((f(p0.0, p1.0, p2.0, p3.0), f(p0.1, p1.1, p2.1, p3.1)))
        }
    }
    curve.append((P.last!.0, P.last!.1))
    var along = [0.0]
    for i in 1..<curve.count { along.append(along[i - 1] + hypot(curve[i].x - curve[i - 1].x, curve[i].y - curve[i - 1].y)) }
    let total = max(0.001, along.last!)
    let R = Double(w) / 2 * 1.3 + 1
    let x0 = max(0, Int((curve.map(\.x).min()! - R).rounded(.down))), x1 = min(c.w - 1, Int((curve.map(\.x).max()! + R).rounded(.up)))
    let y0 = max(0, Int((curve.map(\.y).min()! - R).rounded(.down))), y1 = min(c.h - 2, Int((curve.map(\.y).max()! + R).rounded(.up)))   // never below the ground row
    guard x0 <= x1, y0 <= y1 else { return }
    let mw = x1 - x0 + 1
    var mask = [Bool](repeating: false, count: mw * (y1 - y0 + 1))
    var dist = [Double](repeating: 0, count: mask.count)
    for y in y0...y1 {
        for x in x0...x1 {
            var best = Double.infinity, bi = 0
            for (i, q) in curve.enumerated() {
                let d = (Double(x) - q.x) * (Double(x) - q.x) + (Double(y) - q.y) * (Double(y) - q.y)
                if d < best { best = d; bi = i }
            }
            let f = along[bi] / total
            var r = Double(w) / 2 * (0.85 + 0.45 * sin(Double.pi * f))
            if f > 0.85 { r *= max(0.55, 1 - (f - 0.85) * 3) }
            if best.squareRoot() <= r { mask[(y - y0) * mw + x - x0] = true; dist[(y - y0) * mw + x - x0] = along[bi] }
        }
    }
    func on(_ x: Int, _ y: Int) -> Bool { x >= x0 && x <= x1 && y >= y0 && y <= y1 && mask[(y - y0) * mw + x - x0] }
    for _ in 0..<2 {                                      // no single-cell spurs
        var drop: [Int] = []
        for y in y0...y1 { for x in x0...x1 where on(x, y) {
            let n = [on(x - 1, y), on(x + 1, y), on(x, y - 1), on(x, y + 1)].filter { $0 }.count
            if n <= 1 { drop.append((y - y0) * mw + x - x0) }
        } }
        for i in drop { mask[i] = false }
    }
    if edge {
        // lying in front of the body: a dark line along its top, so it reads as a tail and not more body
        for y in max(1, y0)...y1 { for x in x0...x1 where on(x, y) && !on(x, y - 1) {
            let above = c.get(x, y - 1)
            if above == Col.body.rawValue || above == Col.mark.rawValue || above == Col.markShade.rawValue { c.set(x, y - 1, .outline) }
        } }
    }
    for y in y0...y1 { for x in x0...x1 where on(x, y) {
        let a = dist[(y - y0) * mw + x - x0]
        c.set(x, y, a > total - 2.2 ? .accent : (a.truncatingRemainder(dividingBy: 4.5) >= 2.5 ? .mark2 : .body))
    } }
}

/// The Siamese's face: a round brown patch between two small dark eyes, pink cheeks and fluffy sides. The grid starts two
/// cells left of the head and three above it (its ears).
private let siameseFace = [
    "..MM.....MM.",
    "..MPM...MPM.",
    "..MPPM.MPPM.",
    ".#WWWWWWWWW#",
    "#WWWWTTTWWWW#",
    ".#WWTTTTTWW#.",
    "#WWWTTNTTWWW#",
    "#WWWTTTTTWWW#",
    "#PPWTTTTTWPP#",
    ".#WWWTTTWWW#.",
]

private func siameseHead(_ c: inout Canvas, _ hx: Int, _ ht: Int, _ p: Pose, ears: Bool) {
    for (r, row) in siameseFace.enumerated() where ears || r > 2 {
        for (i, ch) in row.enumerated() {
            let col: Col
            switch ch {
            case "#":                                  // only over its body: out in the open the outline comes by itself
                if c.get(hx - 2 + i, ht - 3 + r) != 0 { c.set(hx - 2 + i, ht - 3 + r, .outline) }
                continue
            case "M": col = .mark
            case "W": col = .body
            case "T": col = .mark2
            case "N": col = .nose
            case "P": col = r < 3 ? .inner : .blush
            default: continue
            }
            c.set(hx - 2 + i, ht - 3 + r, col)
        }
    }
    // opening its mouth, its nose goes up to make room (its glasses too); munching, only its jaw moves
    let open = p.mouth == .open, munch = siameseMunching(p), round = p.outfit.glasses == .round
    let yawn = open && p.gape == 3, specs = siameseSpecsUp(p)
    if open && !munch { c.set(hx + 4, ht + 3, .mark2); c.set(hx + 4, ht + 2, .nose) }
    let y = ht + 3 - (specs || yawn && p.outfit.glasses == .none ? 1 : 0)
    /// The patch steps back beside a wider eye, so it sits on cream fur.
    func clear(_ rows: ClosedRange<Int>) { for yy in rows { for x in [hx + 2, hx + 6] { c.set(x, yy, .body) } } }
    func both(_ cells: [(Int, Int)]) { for (dx, dy) in cells { c.set(hx + dx, y + dy, .eye); c.set(hx + 8 - dx, y + dy, .eye) } }
    switch p.eyes {
    case .open: both([(1, 0), (1, 1)])
    case .half: clear(y...(y + 1)); both([(1, 0), (2, 0), (1, 1)])      // its lid on the row it shuts to, the eye still peeking out under it
    case .up: both([(1, -1), (1, 0)])
    case .wide: both([(1, -1), (1, 0), (1, 1)])
    case .closed, .happy: clear(y...(y + 1)); both([(1, 0), (2, 0)])
    case .angry: clear(y...(y + 1)); both([(1, 0), (2, 1)])
    case .sad: clear(y...(y + 1)); both([(2, 0), (1, 1)])
    case .dizzy: clear((y - 1)...(y + 1)); both([(0, -1), (2, -1), (1, 0), (0, 1), (2, 1)])
    }
    let shape: [String]                                    // from the row under its nose
    switch p.mouth {
    case .closed: return
    case .tongue: shape = ["", ".MOM.", "..O.."]
    case .open where munch && round: shape = ["", "", ".MMM."]
    case .open where specs && p.gape != 1: shape = ["", ".MMM.", yawn ? "MOOOM" : ".OOO."]      // under the bridge
    case .open where yawn: shape = ["MMMMM", "MOOOM", ".OOO."]
    case .open where p.gape == 1: shape = ["", ".MMM."]
    case .open where p.eyes == .angry: shape = [".FMF.", ".MOM."]           // hissing: its little fangs
    case .open: shape = [".MMM.", ".OOO."]
    }
    c.sprite(hx + 2, ht + 4, shape, ["M": .mouth, "O": .tongue, "F": .belly])
}

/// The Siamese's round glasses ride up a row with its nose when it opens its mouth, so its mouth shows under them.
private func siameseSpecsUp(_ p: Pose) -> Bool { p.outfit.glasses == .round && p.mouth == .open && !siameseMunching(p) }
private func siameseMunching(_ p: Pose) -> Bool { p.stance == .eat || p.prop == .popcorn || p.arm == .toMouth }

/// Fast asleep, melted flat: its wide head sunk down on the floor between its front paws, its back a low round hill behind it,
/// one hind paw and the tip of its tail out.
private func drawSleepingCat(_ c: inout Canvas, _ q: QuadSpec, _ p: Pose, cx: Int, g: Int) -> Anchors {
    // B fur, D tail rings, F paws and tail tip, l the line of its haunch, m where one part lies on another
    var hill = [
        "..............BBBBBB.................",
        "...........BBBBBBBBBBB...............",
        ".........BBBBBBBBBBBBBB..............",
        ".........BBBllllBBBBBBB..............",
    ]
    let floor = [
        "....FF..BBBlBBBBlBBBBBB..............",
        "....FBBmBBBBBBmmmBBBBmmm.............",
        ".....BBBDBBBBmFFFmBBmFFFm........mBFF",
        "......BDBBBBmFFFFmBmFFFFmmmmmmmmmBFFF",
    ]
    if p.bob > 0 { hill.remove(at: 2) }                                     // breathing: its back sinks a row
    let x0 = cx - 24, y0 = g - 7 + (p.bob > 0 ? 1 : 0), points = q.coat == .points
    let striped = q.coat == .tabby || q.coat == .tabbyWhite
    for (r, row) in (hill + floor).enumerated() {
        for (i, ch) in row.enumerated() where ch != "." {
            let tail = i < 9 && r >= hill.count && (i < 8 || r == hill.count + 2)
            let col: Col
            switch ch {
            case "F": col = points ? .mark : .belly
            case "D": col = striped || points ? .mark : .body
            case "l": col = striped ? .mark : .bodyShade
            case "m": col = .seam
            default: col = points && tail ? .mark : .body
            }
            c.set(x0 + i, y0 + r, col)
        }
    }
    let at = { (x: Int, y: Int) in (x0 + x, y0 + y) }
    if striped {
        for (x, y, n) in [(11, 2, 2), (14, 0, 2), (13, 2, 1), (17, 0, 2), (17, 2, 1), (20, 1, 2)] {
            for k in 0..<n { let (a, b) = at(x, y + k); if c.get(a, b) != 0 { c.set(a, b, .mark) } }
        }
    } else if q.coat == .calico {
        func patch(_ mx: Int, _ my: Int, _ rx: Double, _ ry: Double, _ col: Col) {
            c.paint(.body, col) { x, y in
                let ex = Double(x - x0 - mx) / rx, ey = Double(y - y0 - my) / ry
                return ex * ex + ey * ey < 1
            }
        }
        patch(12, 1, 3.4, 2.4, .mark)
        patch(19, 1, 3, 2.2, .mark2)
        for (x, y) in [(5, hill.count), (4, hill.count), (4, hill.count + 1)] { let (a, b) = at(x, y); c.set(a, b, .mark2) }
    }

    let hx = cx - 1 + p.headDX, top = g - 9 + p.headDY, ears = !p.outfit.hat.wide || p.outfit.hat == .garland
    if points {
        siameseHead(&c, hx + 1, top + 2, p, ears: ears)
    } else {
        let head = [
            ".B.......B.",
            ".BB.....BB.",
            ".BPBDBDBPB.",
            "BBBBDBDBBBB",
            "BBBBBDBBBBB",
            "BBBBBBBBBBB",
            "DBBBFNFBBBD",
            "BBBFFFFFBBB",
            ".BBBFFFBBB.",
        ]
        var on = Set<Int>()
        for (r, row) in head.enumerated() where ears || r > 1 { for (i, ch) in row.enumerated() where ch != "." { on.insert((top + r) * c.w + hx + i) } }
        for k in on { for d in [-1, 1, -c.w, c.w] where !on.contains(k + d) && c.px.indices.contains(k + d) && c.px[k + d] != 0 { c.px[k + d] = Col.seam.rawValue } }
        for (r, row) in head.enumerated() where ears || r > 1 {
            for (i, ch) in row.enumerated() where ch != "." {
                var fur = Col.body
                if q.coat == .calico { if i <= 3 && r <= 3 || i == 0 && r == 4 { fur = .mark2 } else if i >= 7 && r <= 3 { fur = .mark } }
                let col: Col
                switch ch {
                case "P": col = ears ? .inner : fur
                case "D": col = striped ? .mark : fur
                case "F": col = .belly
                case "N": col = .nose
                default: col = fur
                }
                c.set(hx + i, top + r, col)
            }
        }
        if q.coat == .tabbyWhite { c.set(hx + 5, top + 4, .belly); c.set(hx + 5, top + 5, .belly) }          // the blaze down its nose
        if p.eyes == .closed { c.hline(hx + 1, hx + 3, top + 5, .eye); c.hline(hx + 7, hx + 9, top + 5, .eye) }
        else { c.hline(hx + 2, hx + 3, top + 5, .eye); c.hline(hx + 7, hx + 8, top + 5, .eye) }              // just waking up
        if p.eyes == .open || p.eyes == .wide { c.hline(hx + 2, hx + 3, top + 4, .eye); c.hline(hx + 7, hx + 8, top + 4, .eye) }
        c.set(hx + 1, top + 7, .blush); c.set(hx + 9, top + 7, .blush)
        if p.mouth != .closed { c.hline(hx + 4, hx + 6, top + 8, .mouth) }
    }
    if p.outfit.neck == .spiked {                  // the strap goes round behind its cheek, its studs along it
        for (r, x) in [-2, -2, -3, -3, -3, -2, -2].enumerated() {
            for i in (r == 0 || r == 6 ? x : x - 1)...(-1) where c.get(hx + i, top + 1 + r) != 0 { c.set(hx + i, top + 1 + r, i == x && r % 2 == 1 ? .page : .lens) }
        }
    }
    return Anchors(headX: hx + 5, headTop: top + 2, headW: 11, eyes: [(hx + 2, top + 4), (hx + 7, top + 4)], profile: false, neck: (hx + 5, g + 2), browCrown: true, orangeFur: q.coat == .tabby)
}

/// How a cat eats off the floor: crouched on folded back legs with a round back and its tail on the ground, its head down
/// over its front paws. `hx` is its head's; the floor is row `g`.
private func siameseEating(_ c: inout Canvas, hx: Int, g: Int) {
    let tail = [
        ".MM......",
        "MMMM.....",
        "MMMMMM...",
        ".MMMMMMM.",
        "..MMMMMMM",
    ]
    let body = [
        "....WWWWWWW.............",
        "..WWWWWWWWWWW...........",
        ".WWWWWWWWWWWWWW.........",
        ".WWWWWWWWWWWWWWWW.......",
        "WWWWWWWWWWWWWWWWWWW.....",
        "WWWSSSSWWWWWWWWWWWWWWWW.",
        "WWSWWWWSWWWWWWWWWWWWWWW.",
        "WWWWWWWWSWWWWWWWWWWWWWW.",
        "WWWWWWWWSWWWWWWWWWWWWWWW",
        "WWWWWWWWSWWWWWWWWWSSWWWW",
        ".WWMMMMM.....MMMMM..MMMM",
    ]
    func each(_ rows: [String], _ x: Int, _ y: Int, _ f: (Int, Int, Character) -> Void) {
        for (r, row) in rows.enumerated() { for (i, ch) in row.enumerated() where ch != "." { f(x + i, y + r, ch) } }
    }
    each(tail, hx - 23, g - 4) { x, y, _ in c.set(x, y, .mark) }
    each(body, hx - 16, g - 10) { x, y, _ in for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] where c.get(x + dx, y + dy) != 0 { c.set(x + dx, y + dy, .outline) } }
    each(body, hx - 16, g - 10) { x, y, ch in c.set(x, y, ch == "M" ? .mark : ch == "S" ? .bodyShade : .body) }
}

/// Front-facing head, 9 wide. hx/ht = top-left of the head itself; ears sit above, floppy ears at the sides.
private func quadHead(_ c: inout Canvas, _ sp: Species, _ hx: Int, _ ht: Int, _ p: Pose) {
    let q = sp.quad
    let dog = sp.family == .dog, flat = p.earsFlat && sp.family == .cat && q.coat != .redPanda
    let earCol: Col = q.coat == .points ? .mark : .body
    let leftEar: Col = q.coat == .calico ? .mark2 : earCol
    let rightEar: Col = q.coat == .calico ? .mark : earCol
    if q.ears == .cat {
        if p.outfit.hat.wide && (p.outfit.hat != .garland || q.coat == .redPanda) && !p.earsFlat {
            // under a wide hat the ears tip out to the sides, so the hat sits on the head instead of on the ears
            c.hline(hx - 1, hx, ht, leftEar); c.set(hx - 2, ht - 1, leftEar); c.set(hx - 1, ht - 1, leftEar)
            c.hline(hx + 8, hx + 9, ht, rightEar); c.set(hx + 10, ht - 1, rightEar); c.set(hx + 9, ht - 1, rightEar)
            c.set(hx - 1, ht, .inner); c.set(hx + 9, ht, .inner)
        } else if flat {
            // as on a real cat: still short pointed triangles, on the corners of its head and turned out, the tips a
            // little up and never below its eyes, with a broad, softly rounded head between them
            for (y, a, b) in [(-1, -3, 0), (0, -2, 1), (1, -1, 0)] {
                c.hline(hx + a, hx + b, ht + y, leftEar); c.hline(hx + 8 - b, hx + 8 - a, ht + y, rightEar)
            }
            for (x, y) in [(-2, -1), (-1, 0)] { c.set(hx + x, ht + y, .inner); c.set(hx + 8 - x, ht + y, .inner) }
            c.hline(hx + 2, hx + 6, ht - 1, .body)
        } else if p.earsFlat {
            c.hline(hx - 2, hx + 1, ht + 1, leftEar); c.set(hx - 2, ht + 2, leftEar)
            c.hline(hx + 7, hx + 10, ht + 1, rightEar); c.set(hx + 10, ht + 2, rightEar)
        } else if q.coat == .redPanda {
            // big pointed ears with white rims and dark insides
            c.set(hx, ht - 4, .belly); c.hline(hx, hx + 1, ht - 3, .belly); c.hline(hx, hx + 2, ht - 2, .belly); c.hline(hx + 1, hx + 3, ht - 1, .body)
            c.set(hx + 1, ht - 2, .inner); c.set(hx + 1, ht - 1, .inner); c.set(hx + 2, ht - 1, .inner)
            c.set(hx + 8, ht - 4, .belly); c.hline(hx + 7, hx + 8, ht - 3, .belly); c.hline(hx + 6, hx + 8, ht - 2, .belly); c.hline(hx + 5, hx + 7, ht - 1, .body)
            c.set(hx + 7, ht - 2, .inner); c.set(hx + 7, ht - 1, .inner); c.set(hx + 6, ht - 1, .inner)
        } else {
            c.set(hx + 1, ht - 3, leftEar); c.hline(hx + 1, hx + 2, ht - 2, leftEar); c.hline(hx + 1, hx + 3, ht - 1, leftEar)
            c.set(hx + 7, ht - 3, rightEar); c.hline(hx + 6, hx + 7, ht - 2, rightEar); c.hline(hx + 5, hx + 7, ht - 1, rightEar)
            c.set(hx + 2, ht - 1, .inner); c.set(hx + 6, ht - 1, .inner)
            if q.coat == .fox {        // dark ear tips
                c.set(hx + 1, ht - 3, .mark2); c.hline(hx + 1, hx + 2, ht - 2, .mark2)
                c.set(hx + 7, ht - 3, .mark2); c.hline(hx + 6, hx + 7, ht - 2, .mark2)
            }
        }
    }
    if q.coat == .points { return siameseHead(&c, hx, ht, p, ears: !p.earsFlat && (!p.outfit.hat.wide || p.outfit.hat == .garland)) }
    let shape: [(Int, Int)] = dog || q.coat == .redPanda        // a red panda's big round head
        ? [(1, 7), (0, 8), (0, 8), (0, 8), (0, 8), (0, 8), (1, 7), (2, 6)]
        : [(1, 7), (0, 8), (0, 8), (0, 8), (0, 8), (1, 7), (2, 6)]
    c.spans(hx, ht, shape, .body)

    switch q.coat {
    case .tabby:
        for x in [hx + 3, hx + 5] { c.set(x, ht, .mark); c.set(x, ht + 1, .mark) }
        c.set(hx, ht + 3, .mark); c.set(hx + 8, ht + 3, .mark)
    case .points: break                                       // siameseHead
    case .tabbyWhite:
        // like the reference cat: forehead stripes, a cream blaze down the nose, whiskers out to the sides
        for x in [hx + 3, hx + 5] { c.set(x, ht, .mark); c.set(x, ht + 1, .mark) }
        c.set(hx, ht + 3, .mark); c.set(hx + 8, ht + 3, .mark)
        c.set(hx + 4, ht + 2, .belly); c.set(hx + 4, ht + 3, .belly)
        for y in flat ? [ht + 4] : [ht + 2, ht + 4] { c.hline(hx - 2, hx - 1, y, .whisker); c.hline(hx + 9, hx + 10, y, .whisker) }
    case .fox:
        // white cheeks that flare out past the face, dark backs to the ears
        c.hline(hx - 1, hx + 1, ht + 4, .belly); c.hline(hx + 7, hx + 9, ht + 4, .belly)
        c.set(hx - 1, ht + 5, .belly); c.set(hx + 9, ht + 5, .belly); c.hline(hx, hx + 1, ht + 5, .belly); c.hline(hx + 7, hx + 8, ht + 5, .belly)
    case .redPanda:
        // white brows, cheeks and muzzle (no tear marks: the mouth never touches the eyes)
        c.set(hx + 2, ht + 1, .belly); c.set(hx + 6, ht + 1, .belly)
        c.hline(hx, hx + 1, ht + 4, .belly); c.hline(hx + 7, hx + 8, ht + 4, .belly)
        c.set(hx, ht + 5, .belly); c.set(hx + 8, ht + 5, .belly)
        c.rect(hx + 2, ht + 4, 5, 4, .belly)
    case .calico:
        c.rect(hx, ht, 3, 2, .mark2); c.set(hx, ht + 2, .mark2)
        c.hline(hx + 6, hx + 8, ht, .mark)
    case .spots:
        c.set(hx + 6, ht + 1, .mark); c.set(hx + 2, ht, .mark)
    }
    if q.ears == .flop {
        let lift = p.earsFlat ? 1 : 0
        c.spans(hx, ht + lift, [(-1, 0), (-3, -1), (-3, -1), (-3, -1), (-3, -1), (-2, -1)], .mark)
        c.spans(hx, ht + lift, [(8, 9), (9, 11), (9, 11), (9, 11), (9, 11), (9, 10)], .mark)
    }

    // face
    let L = hx + 1, R = hx + 6, ey = ht + 2
    switch p.eyes {
    case .open where q.coat == .tabbyWhite:
        c.rect(L + 1, ey, 1, 2, .eye); c.rect(R, ey, 1, 2, .eye)       // narrow, like the reference
    case .open:
        c.rect(L, ey, 2, 2, .eye); c.rect(R, ey, 2, 2, .eye)
        c.set(L, ey, .eyeHi); c.set(R, ey, .eyeHi)
    case .half:
        c.hline(L, L + 1, ey + 1, .eye); c.hline(R, R + 1, ey + 1, .eye)
    case .up:
        c.rect(L, ey - 1, 2, 2, .eye); c.rect(R, ey - 1, 2, 2, .eye)
        c.set(L + 1, ey - 1, .eyeHi); c.set(R + 1, ey - 1, .eyeHi)
    case .wide:
        c.rect(L, ey - 1, 2, 3, .eye); c.rect(R, ey - 1, 2, 3, .eye)
        c.set(L, ey - 1, .eyeHi); c.set(R, ey - 1, .eyeHi)
    case .closed:
        c.hline(L, L + 1, ey + 1, .eye); c.hline(R, R + 1, ey + 1, .eye)
    case .happy:
        c.set(L - 1, ey + 1, .eye); c.set(L, ey, .eye); c.set(L + 1, ey + 1, .eye)
        c.set(R, ey + 1, .eye); c.set(R + 1, ey, .eye); c.set(R + 2, ey + 1, .eye)
    case .angry:
        c.hline(L, L + 1, ey + 1, .eye); c.hline(R, R + 1, ey + 1, .eye)
        c.set(L, ey, .eye); c.set(R + 1, ey, .eye)
    case .sad:
        c.hline(L, L + 1, ey + 1, .eye); c.hline(R, R + 1, ey + 1, .eye)
        c.set(L + 1, ey, .eye); c.set(R, ey, .eye)
    case .dizzy:
        for (dx, dy) in [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)] { c.set(L - 1 + dx, ey - 1 + dy, .eye); c.set(R - 1 + dx, ey - 1 + dy, .eye) }
    }
    let fox = q.coat == .fox
    if q.coat != .redPanda { c.rect(hx + 2, ht + 4, 5, fox ? 3 : 2, .belly) }
    c.set(hx + 4, ht + 4, .nose)
    if dog && !fox { c.set(hx + 3, ht + 4, .nose); c.set(hx + 5, ht + 4, .nose) }
    let my = ht + 5
    switch p.mouth {
    case .closed:
        if !fox && q.coat != .redPanda { c.set(hx + 3, my, .bodyShade); c.set(hx + 5, my, .bodyShade) }
    case .open where flat && p.eyes == .wide:              // a tiny open mouth: excited, not cross
        c.set(hx + 3, my, .bodyShade); c.set(hx + 5, my, .bodyShade); c.set(hx + 4, my, .mouth); c.set(hx + 4, my + 1, .tongue)
    case .open:
        c.hline(hx + 3, hx + 5, my, .mouth); c.set(hx + 4, my + 1, .mouth)
    case .tongue:
        if dog { c.hline(hx + 3, hx + 5, my, .mouth); c.rect(hx + 4, my + 1, 1, 2, .tongue) }
        else { c.set(hx + 3, my, .mouth); c.set(hx + 5, my, .mouth); c.set(hx + 4, my + 1, .tongue) }
    }
    if p.blush || (flat && p.eyes == .wide) { c.set(hx + 1, ht + 4, .blush); c.set(hx + 7, ht + 4, .blush) }
}

private func quadAnchors(_ hx: Int, _ ht: Int, eyes: Int = 2, brow: Bool = false, orange: Bool = false) -> Anchors {
    Anchors(headX: hx + 4, headTop: ht, headW: 9, eyes: [(hx + 1, ht + eyes), (hx + 6, ht + eyes)], profile: false, neck: (hx + 4, ht + 7), browCrown: brow, orangeFur: orange)
}

/// Coat markings on a side-view body spanning x0...x1, rows r0...rb.
private func sideCoat(_ c: inout Canvas, _ q: QuadSpec, _ x0: Int, _ x1: Int, _ r0: Int, _ rb: Int, lying: Bool = false) {
    let inBody = { (x: Int, y: Int) -> Bool in x >= x0 - 1 && x <= x1 + 1 && y >= r0 && y <= rb }
    switch q.coat {
    case .tabby:
        for x in stride(from: x0 + 3, through: x1 - 3, by: 3) { c.paint(.body, .mark) { xx, y in xx == x && y >= r0 && y <= r0 + 2 } }
    case .calico:
        c.patch(.mark) { x, y in inBody(x, y) && x <= x0 + 5 && y <= r0 + 3 }
        c.patch(.mark2) { x, y in inBody(x, y) && x >= x0 + 9 && x <= x0 + 13 && y <= r0 + 2 }
    case .redPanda:
        // black belly and chest under the red back
        c.paint(.body, .mark) { x, y in inBody(x, y) && ((y == rb && x >= x0 + 1) || (y == rb - 1 && x >= x0 + 4 && x <= x1 - 3) || (x >= x1 - 1 && y >= r0 + 3)) }
    case .spots:
        for (dx, dy) in [(2, 1), (6, 3), (9, 1), (12, 3), (4, 4), (15, 1)] where x0 + dx < x1 {
            c.paint(.body, .mark) { x, y in (x == x0 + dx || x == x0 + dx + 1) && y == r0 + dy }
        }
    default:
        break
    }
    if q.coat == .redPanda { return }
    if q.coat == .tabbyWhite || q.coat == .fox {
        if q.coat == .tabbyWhite { for x in stride(from: x0 + 3, through: x1 - 4, by: 3) { c.paint(.body, .mark) { xx, y in xx == x && y >= r0 && y <= r0 + 2 } } }
        // white chest and belly (a fox lying down is lying on its belly: only the chest shows)
        let belly = !(lying && q.coat == .fox)
        c.patch(.belly) { x, y in inBody(x, y) && ((belly && y == rb && x >= x0 + 2 && x <= x1 - 1) || (x >= x1 - 2 && y >= r0 + 2)) }
    } else {
        c.paint(.body, .belly) { x, y in (y == rb && x >= x0 + 3 && x <= x1 - 3) || (y == rb - 1 && x >= x0 + 5 && x <= x1 - 5) }
    }
}

/// A tail as it really moves: always the same length, swinging round its root, the rest of it following a moment later,
/// so it bends into a soft S as it goes over and slows down at each end. `from` and `to` are the way it points at the
/// root and at the tip (degrees: 180 straight out behind, 90 straight up, 270 straight down), `sway` how far it drifts by
/// itself and `wag` how far a real wag takes it. A point every half a cell.
func tailLine(_ p: Pose, _ x: Double, _ y: Double, _ length: Double, from a0: Double, to a1: Double, sway: Double, wag: Double = 34,
                      floor: Double = .infinity) -> [(Double, Double)] {
    var at = (x, y), pts = [at]
    let n = Int(length * 2), w = min(1, max(0, p.wag))
    for i in 1...n {
        let f = Double(i) / Double(n)
        let swing = sway * (1 - w) * (0.15 + 0.85 * f) * sin(p.tail - 0.9 * f) + wag * w * (0.75 + 0.35 * f) * sin(p.wagT - 1.1 * f)
        let a = (a0 + (a1 - a0) * f + swing) * Double.pi / 180
        at = (at.0 + cos(a) / 2, min(floor, at.1 - sin(a) / 2))
        pts.append(at)
    }
    return pts
}

/// Paints a tail along its line: the same thickness all the way, however it bends, rounding off at the tip. `col` gets
/// how far along it is (0 root, 1 tip) and how many cells that is.
private func tailStroke(_ c: inout Canvas, _ pts: [(Double, Double)], _ width: Double, _ col: (Double, Double) -> Col) {
    let r = width / 2, last = Double(pts.count - 1)
    let x0 = Int(pts.map(\.0).min()! - r) - 1, x1 = Int(pts.map(\.0).max()! + r) + 1
    let y0 = Int(pts.map(\.1).min()! - r) - 1, y1 = min(c.h - 2, Int(pts.map(\.1).max()! + r) + 1)      // never below the ground row
    guard x0 <= x1, y0 <= y1 else { return }
    let mw = x1 - x0 + 3
    var along = [Int](repeating: -1, count: mw * (y1 - y0 + 3))            // where along the line each cell of it is; a cell of margin
    for y in y0...y1 { for x in x0...x1 {
        var best = Double.infinity, bi = 0
        for (i, q) in pts.enumerated() {
            let dx = Double(x) - q.0, dy = Double(y) - q.1, d = dx * dx + dy * dy
            if d < best { best = d; bi = i }
        }
        if best <= r * r { along[(y - y0 + 1) * mw + x - x0 + 1] = bi }
    } }
    let was = along
    for y in y0...y1 { for x in x0...x1 {
        let i = (y - y0 + 1) * mw + x - x0 + 1
        guard was[i] >= 0, [i - 1, i + 1, i - mw, i + mw].filter({ was[$0] >= 0 }).count > 1 else { continue }     // no single cells sticking out
        c.set(x, y, col(Double(was[i]) / last, Double(was[i]) / 2))
    } }
}

/// The points a ringed tail's curve goes through, off the same swinging line.
private func ringedLine(_ pts: [(Double, Double)]) -> [(Double, Double)] { [0, 1, 2, 3].map { pts[(pts.count - 1) * $0 / 3] } }

private func sideTail(_ c: inout Canvas, _ q: QuadSpec, bx: Int, by: Int, _ p: Pose) {
    let x = Double(bx), y = Double(by)
    switch q.tail {
    case .cat:
        // up it's a greeting, the tip curling over; down, it hangs low and only the end of it moves
        let pts = p.tailUp ? tailLine(p, x + 0.5, y + 0.5, 11.5, from: 145, to: 72, sway: 22) : tailLine(p, x + 0.5, y + 1.5, 8.5, from: 212, to: 200, sway: 18)
        tailStroke(&c, pts, 2.1) { _, n in q.coat == .tabby && p.tailUp && n > 4 && Int(n) % 3 == 0 ? .mark : .body }
    case .fluffy:
        tailStroke(&c, tailLine(p, x + 1, y + 1, 11.5, from: 145, to: 72, sway: 20), 3.1) { _, _ in .mark }
    case .thin:
        // a dog's: held up and out behind, and the whole of it goes when it wags
        tailStroke(&c, tailLine(p, x + 0.5, y + 0.5, 8.5, from: 160, to: 122, sway: 9), 2.1) { _, _ in .body }
    case .brush:
        let pts = p.tailUp ? tailLine(p, x + 1, y + 1, 11, from: 165, to: 85, sway: 18, wag: 28) : tailLine(p, x + 1, y + 2, 9.5, from: 208, to: 186, sway: 12, wag: 24)
        tailStroke(&c, pts, 3.3) { f, _ in f > 0.72 ? .belly : .body }
    case .ringed:
        // carried out behind, a little raised, a lazy sway
        let pts = p.tailUp ? tailLine(p, x, y + 1, 11.8, from: 172, to: 150, sway: 16) : tailLine(p, x, y + 1, 11.4, from: 208, to: 178, sway: 8)
        ringedTail(&c, ringedLine(pts), 4)
    }
}

/// Puff wiggling its bum (its habit, Habits.swift): hardly any tail, a woolly pom-pom like a grown sheep's, and its whole
/// round behind going from side to side with it, in two goes with a breather in between.
func drawPuffWiggle(_ c: inout Canvas, cx: Int, g: Int, _ k: Double) {
    guard k > 0.1, k < 7.1 else { return }
    let hard = max(0, min(1, (k - 0.5) / 0.3, (3.4 - k) / 0.4), min(1, (k - 3.9) / 0.3, (6.8 - k) / 0.4)), at = k * 19
    let s = Int((1.4 * hard * sin(at)).rounded()), was = c
    if s != 0 {
        for y in (g - 17)...(g - 3) { for x in 0..<(cx - 6) {
            let from = min(cx - 6, x - s)
            c.px[y * c.w + x] = from >= 0 ? was.px[y * c.w + from] : 0
        } }
    }
    // rounder behind, with the pom-pom bobbing a moment later
    c.spans(cx - 8 + s, g - 14, [(-3, 0), (-5, 0), (-6, 0), (-6, 0), (-6, 0), (-6, 0), (-6, 0), (-5, 0), (-4, 0)], .body)
    c.hline(cx - 13 + s, cx - 11 + s, g - 6, .bodyShade)
    let t = Int((1.3 * hard * sin(at - 0.9)).rounded())
    c.spans(cx - 15 + s, g - 13 + t, [(-1, 0), (-2, 1), (-2, 1), (-1, 0)], .body)
    c.set(cx - 13 + s, g - 13 + t, .bodyShade); c.set(cx - 13 + s, g - 10 + t, .bodyShade); c.set(cx - 12 + s, g - 12 + t, .bodyShade); c.set(cx - 12 + s, g - 11 + t, .bodyShade)
}

/// The white tip of a fox's tail, around the last point of its line (drawn 3 cells thick to the right and down).
private func whiteTip(_ c: inout Canvas, _ end: (Int, Int)) {
    c.paint(.body, .belly) { x, y in x >= end.0 - 1 && x <= end.0 + 3 && y >= end.1 - 1 && y <= end.1 + 2 }
}

private func drawQuad(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    let q = sp.quad
    let g = c.h - 2
    let sk = sock(q)
    var hx = cx, ht = 0
    var shoulder: (Int, Int)?

    switch p.stance {
    case .eat where q.coat == .points:
        hx = cx + q.half - 3 + p.headDX
        ht = g - 9 + 2 * p.headDY                               // down for a bite, its paws tucked under its chin
        siameseEating(&c, hx: hx - p.headDX, g: g)
        if p.outfit.neck != .none {
            ht -= 1                                             // its chin a little off the floor, so there's room for it
            drawEatingNeck(&c, p.outfit.neck, hx, ht, wide: false, flop: false)
        } else if p.headDY < 1 { c.hline(hx, hx + 7, ht + 7, .bodyShade) }      // its chin's shadow on its front legs

    case .stand, .walk, .crouch, .squash, .eat:
        let crouch = p.stance == .crouch
        let legH = crouch ? 1 : (p.stance == .squash ? max(1, q.legH - 2) : q.legH)
        let rb = g - legH                      // bottom row of the body
        let r0 = rb - q.bodyH + 1 + p.bob
        let x0 = cx - q.half + (crouch ? p.wiggle : 0), x1 = cx + q.half - 1
        sideTail(&c, q, bx: x0 + 1, by: r0 + 1, p)
        let legX = [x0 + 1, x0 + 3, x1 - 4, x1 - 2]
        let offs: [Double] = [0, .pi, 0, .pi]
        for i in [1, 2, 0, 3] {
            let sv = p.stance == .walk ? sin(p.phase + offs[i]) : 0
            let lift = p.stance == .walk && cos(p.phase + offs[i]) > 0.35 ? 1 : 0
            let lx = legX[i] + Int((sv * 1.3).rounded())
            let far = i == 1 || i == 2
            c.rect(lx, rb, 2, g - lift - rb + 1, legCol(q, far: far))
            c.hline(lx, lx + 1, g - lift, far && sk == .body ? .bodyShade : sk)
            if q.coat == .fox { c.rect(lx, g - lift - 2, 2, 2, .mark2) }
        }
        var rows: [(Int, Int)] = [(2, -3), (1, -1)]
        for _ in 0..<(q.bodyH - 3) { rows.append((0, 0)) }
        rows.append((1, -1))
        for (i, s) in rows.enumerated() { c.hline(x0 + s.0, x1 + s.1, r0 + i, .body) }
        sideCoat(&c, q, x0, x1, r0, rb)
        hx = x1 - 4 + p.headDX
        ht = r0 - 6 + p.headDY
        if crouch { hx += 2; ht += 2 }
        if p.stance == .eat { hx = x1 - 2 + p.headDX; ht = g - 7 + p.headDY }
        if p.stance == .eat && p.outfit.neck != .none {
            ht -= 3                                             // its chin a little off the floor, so there's room for it
            drawEatingNeck(&c, p.outfit.neck, hx, ht, wide: q.coat == .redPanda, flop: sp.quad.ears == .flop)
        }

    case .sit where p.peek != nil && q.coat == .fox:
        return drawPeekingFox(&c, p, cx: cx, out: p.peek ?? 0)

    case .sit where p.frontSit && q.coat == .fox:
        return drawFrontSitFox(&c, p, cx: cx)

    case .sit:
        let top = g - 13 + p.bob
        if q.coat == .redPanda {
            sittingRedPanda(&c, p, cx: cx, g: g)
            hx = cx - 3 + p.headDX
            ht = top - 7 + p.headDY
            // a paw reaching out to the side comes from its shoulder; one brought up to its mouth from its chest
            shoulder = [.tap, .forward, .scoop, .hold].contains(p.arm) ? (cx + 6, top + 5) : (cx + 3, top + 6)
            if p.prop == .laptop { drawLaptop(&c, lx: cx + 8, g: g) }
            if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 9, g: g) }
            break
        }
        let wrap = (q.tail == .cat || q.tail == .fluffy || q.tail == .brush || q.tail == .ringed) && !p.tailUp
        if !wrap {
            switch q.tail {
            case .ringed:
                ringedTail(&c, ringedLine(tailLine(p, Double(cx - 6), Double(g - 2), 15, from: 165, to: 75, sway: 14)), 4)
            case .cat, .fluffy:
                let thick = q.tail == .fluffy
                tailStroke(&c, tailLine(p, Double(cx - 7) + (thick ? 1 : 0.5), Double(g - 3) + (thick ? 1 : 0.5), 12.5, from: 140, to: 72, sway: 20), thick ? 3.1 : 2.1) { _, _ in thick ? .mark : .body }
            case .brush:
                tailStroke(&c, tailLine(p, Double(cx - 6), Double(g - 2), 12.5, from: 155, to: 72, sway: 16, wag: 24), 3.3) { f, _ in f > 0.74 ? .belly : .body }
            case .thin:
                // sat on its rump with its tail out along the floor; wagging, it sweeps up off it and back down
                tailStroke(&c, tailLine(p, Double(cx) - 6.5, Double(g) - 1.5, 9, from: 180, to: 166, sway: 5, wag: 26, floor: Double(g) - 0.5), 2.1) { _, _ in .body }
            }
        }
        let torso: [(Int, Int)] = q.coat == .redPanda        // plump and round, like the reference
            ? [(-3, 2), (-5, 3), (-6, 4), (-7, 4), (-8, 5), (-8, 5), (-9, 5), (-9, 5), (-9, 5), (-9, 5), (-9, 5), (-9, 5), (-8, 4)]
            : [(-2, 2), (-3, 3), (-4, 3), (-5, 4), (-6, 4), (-6, 4), (-7, 4), (-7, 4), (-8, 4), (-8, 4), (-8, 4), (-8, 4), (-7, 4)]
        c.spans(cx, top, torso, .body)
        c.hline(cx - 8, cx - 1, g, .body)
        if p.knead == 0 {
            c.rect(cx + 1, g - 5, 2, 6, legCol(q, far: false))
            c.rect(cx + 3, g - 5, 2, 6, legCol(q, far: false))
            c.set(cx + 2, g - 4, legCol(q, far: true)); c.set(cx + 2, g - 2, legCol(q, far: true))
            c.hline(cx + 1, cx + 4, g, sk)
        } else {
            // treading: one paw pushed out flat in front of it while the other lifts a little, then the other way round
            let near = p.knead == 1
            c.thick(cx + 3, g - 5, near ? cx + 4 : cx + 6, near ? g - 3 : g - 1, 2, legCol(q, far: true))
            if !near { c.hline(cx + 6, cx + 8, g, sk == .body ? .belly : sk) }
            c.thick(cx + 1, g - 5, near ? cx + 5 : cx + 2, near ? g - 1 : g - 3, 2, legCol(q, far: false))
            if near { c.hline(cx + 5, cx + 7, g, sk == .body ? .belly : sk) }
        }
        c.hline(cx - 8, cx - 5, g, sk)
        switch q.coat {
        case .fox:
            c.rect(cx + 1, top + 2, 3, 6, .belly)
            if !wrap && p.knead == 0 {       // round dark paws, not flat strips along the floor
                c.hline(cx - 8, cx + 4, g, .body); c.hline(cx + 2, cx + 4, g - 1, sk); c.hline(cx + 1, cx + 4, g, sk)
                c.hline(cx - 7, cx - 5, g - 1, sk); c.hline(cx - 8, cx - 4, g, sk)
            }
        case .redPanda:
            // black chest down to the front legs, rounded at the top
            c.paint(.body, .mark) { x, y in x >= cx + 1 && x <= cx + 5 && y >= top + (x <= cx + 1 ? 6 : 4) && y <= g - 5 }
            c.hline(cx - 8, cx - 4, g, .mark)                              // hind foot
        case .tabby, .tabbyWhite: c.rect(cx + 1, top + 3, 2, q.coat == .tabbyWhite ? 6 : 4, .belly)
        case .calico:
            c.patch(.mark) { x, y in x <= cx - 4 && y >= g - 7 && y <= g - 3 }
            c.patch(.mark2) { x, y in x >= cx - 3 && x <= cx && y >= top + 1 && y <= top + 3 }
        case .spots:
            for (dx, dy) in [(-6, 8), (-2, 3), (-4, 11), (1, 6)] { c.set(cx + dx, top + dy, .mark); c.set(cx + dx + 1, top + dy, .mark) }
        case .points:
            break
        }
        if q.coat == .tabby || q.coat == .tabbyWhite { for y in [top + 4, top + 7] { c.hline(cx - 4, cx - 2, y, .mark) } }
        if wrap && q.tail == .ringed {
            // like the reference: the big ringed tail wraps round the front, over the paws, dark tip last
            ringedTail(&c, [(cx - 9, g - 4), (cx - 11, g - 2), (cx - 5, g - 1), (cx + 6, g - 1)], 4, edge: true)
        } else if wrap && q.tail == .brush {
            // the big tail curls round the front paws, white tip last
            c.thick(cx - 10, g - 1, cx + 4, g - 1, 2, .body)
            whiteTip(&c, (cx + 3, g - 1))
        } else if wrap {
            c.thick(cx - 9, g, cx + 5, g, 1, q.tail == .fluffy ? .mark : .body)
            c.rect(cx + 5, g - (sin(p.tail) > 0 ? 2 : 1), 1, 2, q.tail == .fluffy ? .mark : .body)
        }
        hx = cx - 3 + p.headDX
        ht = top - 7 + p.headDY
        shoulder = (cx + 2, top + 3)
        if p.prop == .laptop { drawLaptop(&c, lx: cx + 6, g: g) }
        if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 6, g: g) }

    case .upright where q.coat == .redPanda:
        return drawStandingRedPanda(&c, sp, p, cx: cx)

    case .upright:
        tailStroke(&c, tailLine(p, Double(cx) - 1.5, Double(g) - 0.5, 10.5, from: 182, to: 168, sway: 16, wag: 20, floor: Double(g) - 0.5),
                   q.tail == .thin || q.tail == .cat ? 2.1 : 2.6) { f, _ in q.tail == .brush && f > 0.75 ? .belly : q.tail == .fluffy ? .mark : .body }
        c.spans(cx, g - 14, [(-2, 2), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-3, 3), (-4, 3), (-4, 4), (-4, 4), (-4, 4), (-3, 3)], .body)
        c.spans(cx, g - 12, [(1, 2), (0, 2), (0, 2), (0, 2), (0, 2), (0, 2), (0, 2), (0, 2)], .belly)
        c.rect(cx + 3, g - 12, 2, 2, .body); c.rect(cx + 3, g - 9, 2, 2, .body)
        c.hline(cx - 3, cx + 3, g, sk)
        hx = cx - 4 + p.headDX
        ht = g - 21 + p.headDY
        shoulder = (cx + 2, g - 11)

    case .lie where p.nest && sp.family == .cat:
        // sat in the wool on Puff's back: round and low, its tail curling up behind it, its paws tucked under its
        // chest or, treading, pushing down into the wool one after the other
        let x0 = cx - 9, x1 = cx + 5, top = g - 9
        let thick = q.tail == .fluffy
        tailStroke(&c, tailLine(p, Double(cx) - 7, Double(g) - 4, 13, from: 165, to: 58, sway: 14), thick ? 3.1 : 2.1) { f, _ in
            thick || ((q.coat == .tabby || q.coat == .tabbyWhite) && Int(f * 13) % 4 == 3) ? .mark : .body
        }
        c.spans(cx, top, [(-5, 0), (-7, 2), (-8, 4), (-8, 5), (-9, 5), (-9, 5), (-9, 5), (-8, 5), (-8, 5), (-8, 5)], .body)
        sideCoat(&c, q, x0, x1, top, g + 2, lying: true)
        c.hline(cx - 3, cx - 2, top + 4, .bodyShade); c.set(cx - 1, top + 5, .bodyShade); c.set(cx - 1, top + 6, .bodyShade)   // its haunch
        if p.knead != 0 {
            let near = p.knead == 1
            c.rect(cx + 6, near ? g - 6 : g - 4, 2, near ? 3 : 5, legCol(q, far: true))
            c.rect(cx + 4, near ? g - 4 : g - 6, 2, near ? 5 : 3, legCol(q, far: false))
            c.hline(cx + 4, cx + 5, near ? g - 3 : g - 4, sk == .body ? .belly : sk)
        }
        hx = cx + p.headDX; ht = g - 15 + p.headDY

    case .lie:
        let x0 = cx - q.half, x1 = cx + 5
        if q.tail == .ringed {
            ringedTail(&c, [(x0 + 3, g - 3), (x0 - 4, g - 2), (x0 - 10, g - 2)], 4)
        } else if q.tail == .brush {
            c.thick(x0 - 6, g - 1, x0 + 3, g - 1, 2, .body)
            whiteTip(&c, (x0 - 7, g - 1))
        } else if q.tail == .cat || q.tail == .fluffy {
            // flat along the floor, the tip lifting and settling
            let col: Col = q.tail == .fluffy ? .mark : .body, up = 0.5 + 0.5 * sin(p.tail)
            c.hline(x0 - 2, x0 + 4, g, col)
            c.set(x0 - 3, g - (up > 0.3 ? 1 : 0), col); if up <= 0.7 { c.set(x0 - 4, g - (up > 0.3 ? 1 : 0), col) } else { c.rect(x0 - 4, g - 2, 1, 2, col) }
            c.set(x0 - 3, g, col)
        } else if q.tail == .thin && !p.tailUp {
            tailStroke(&c, tailLine(p, Double(x0) + 1.5, Double(g) - 1.5, 8.5, from: 188, to: 174, sway: 6, wag: 20, floor: Double(g) - 0.5), 2.1) { _, _ in .body }   // lying along the floor
        } else {
            sideTail(&c, q, bx: x0 + 1, by: g - 4, p)
        }
        c.spans(x0, g - 6, [(3, x1 - x0 - 3), (1, x1 - x0 - 1), (0, x1 - x0), (0, x1 - x0), (0, x1 - x0), (0, x1 - x0), (1, x1 - x0 - 1)], .body)
        sideCoat(&c, q, x0, x1, g - 6, g, lying: true)
        if sp.family == .cat {
            if q.coat == .redPanda { c.rect(cx + 3, g - 1, 3, 2, .mark) }      // black front paws
            c.hline(cx + 3, cx + 5, g, sk == .body ? .belly : sk)
            hx = cx - 1 + p.headDX; ht = g - 11 + p.headDY
            if p.prop == .book {                                    // its chin clear of the pages
                ht -= !p.onBook && q.coat == .redPanda ? 3 : 2
                if !p.onBook {
                    // chest up on its elbows: its back slopes up to its neck behind the head, its chest down to the book
                    hx += 2
                    for (i, s) in [(-1, 6), (-3, 7), (-5, 7), (-6, 7)].enumerated() { c.hline(cx + s.0, cx + s.1, g - 10 + i, .body) }
                    c.rect(cx + 2, g - 6, 6, 3, .body)
                    if q.coat == .tabby || q.coat == .tabbyWhite {          // its stripes go up with it
                        c.paint(.body, .mark) { x, y in x < cx + 2 && x > x0 && (x - x0) % 3 == 0 && y >= g - 9 && y < g - 6 }
                    } else if q.coat == .calico {
                        c.paint(.body, .mark) { x, y in x <= x0 + 5 && y >= g - 8 && y < g - 6 }
                    }
                    let edge = q.coat == .redPanda ? hx - 2 : hx - 1        // the line round its cheek, over its neck
                    for y in (ht + 3)...(ht + 5) { c.set(edge, y, .outline) }
                    c.set(edge + 1, ht + 6, .outline)
                }
            }
        } else {
            c.rect(cx + 3, g - 1, 7, 2, .body)
            c.hline(cx + 8, cx + 9, g, sk)
            c.set(cx + 6, g - 1, .bodyShade)
            hx = cx + p.headDX; ht = g - 12 + p.headDY
            if q.coat == .fox && p.prop == .book { ht -= 1 }        // its whole muzzle over the pages
        }

    case .curl where q.coat == .fox:
        return drawSleepingFox(&c, p, cx: cx)

    case .curl where q.coat == .redPanda:
        return drawSleepingRedPanda(&c, p, cx: cx)

    case .curl where sp.family == .cat:
        return drawSleepingCat(&c, q, p, cx: cx, g: g)

    case .curl:
        c.spans(cx, g - 6, [(-6, 4), (-8, 6), (-9, 7), (-9, 7), (-9, 7), (-9, 7), (-8, 6)], .body)
        sideCoat(&c, q, cx - 9, cx + 7, g - 6, g)
        hx = cx - 2 + p.headDX
        ht = g - 8 + p.headDY
        c.thick(cx - 9, g, cx + 7, g, 1, q.tail == .fluffy ? .mark : .body)          // its tail, round the front of it
        c.rect(cx + 7, g - 2, 2, 2, q.tail == .fluffy ? .mark : .body)
        if p.outfit.neck != .none {
            ht -= q.ears == .flop ? 4 : 3                       // its chin rests on it, a little off its paws
            drawCurledNeck(&c, p.outfit.neck, hx, ht, chin: q.ears == .flop ? 7 : 6)
        }

    case .stretch:
        // the standing body bent into a smooth curve, coat and all, so it can ease into the stretch and out again
        let into = max(0, p.bow), sit = max(0, -p.bow), low = Double(p.low)
        let x0 = cx - q.half, flat = cx + q.half - 1, x1 = flat - Int((4 * sit).rounded())
        let rb = g - q.legH, r0 = rb - q.bodyH + 1, legs = Double(q.legH)
        var coat = Canvas(c.w, c.h)
        coat.rect(x0, r0, flat - x0 + 1, q.bodyH, .body)
        sideCoat(&coat, q, x0, flat, r0, rb)
        func along(_ x: Int) -> Double { let k = min(1, max(0, (Double(x - x0) / Double(x1 - x0) - 0.15) / 0.7)); return k * k * (3 - 2 * k) }
        func top(_ x: Int) -> Double { let k = along(x); return Double(r0) + low + (1 - k) * (3 * sit - 2 * into) + k * (4 * into - 2 * sit) }
        func bottom(_ x: Int) -> Double { let k = along(x); return min(Double(g), Double(rb) + low + (1 - k) * (legs * sit - into) + k * ((legs - 1) * into - sit)) }
        sideTail(&c, q, bx: x0 + 1, by: Int(top(x0).rounded()) + 1, p)
        let hind = Int(bottom(x0 + 2).rounded())
        c.rect(x0 + 3, hind, 2, g - hind + 1, legCol(q, far: true)); c.rect(x0 + 1, hind, 2, g - hind + 1, legCol(q, far: false))
        c.hline(x0 + 1, x0 + 2, g, sk)
        // front legs: under it, sliding out in front as its chest goes down
        let elbow = min(g - 1, Int(bottom(x1 - 3).rounded())), out = Int((5 * into).rounded())
        c.thick(x1 - 2, elbow, x1 - 2 + out, g - 1, 2, legCol(q, far: true))
        c.thick(x1 - 4, elbow, x1 - 4 + out, g - 1, 2, legCol(q, far: false))
        if into > 0.7 && sp.family == .cat { c.rect(x1 - 4 + out, g - 2, 3, 1, legCol(q, far: false)) }       // chest and leg meet, with no dark gap under its chin
        c.rect(x1 - 4 + out, g - 1, 2, 2, legCol(q, far: false)); c.hline(x1 - 4 + out, x1 - 1 + out, g, sk)
        for x in x0...x1 {
            let edge = x == x0 ? 2 : x == x0 + 1 || x == x1 ? 1 : 0
            let t = Int(top(x).rounded()) + edge, b = max(t + 2, Int(bottom(x).rounded()) - (edge > 0 ? 1 : 0))
            for y in t...min(g, b) {
                let from = r0 + min(q.bodyH - 1, Int((Double(y - t) / Double(max(1, b - t)) * Double(q.bodyH - 1)).rounded()))
                let sx = x0 + (x - x0) * (flat - x0) / (x1 - x0)
                c.px[y * c.w + x] = coat.get(sx, from)
            }
        }
        hx = flat - 4 - Int((7 * sit).rounded()) - (low > 0 ? p.low / 2 : 0) + Int(into.rounded()) + p.headDX
        ht = r0 - 6 + Int((6 * into - 4 * sit).rounded()) + p.low * 2 / 3 + p.headDY

    case .leap, .fly:
        let r0 = g - 13 + p.bob
        sideTail(&c, q, bx: cx - 9, by: r0 + 2, p)
        c.thick(cx - 8, r0 + 4, cx - 13, r0 + 8, 2, legCol(q, far: true))
        c.thick(cx - 7, r0 + 4, cx - 12, r0 + 9, 2, legCol(q, far: false))
        c.spans(cx, r0, [(-7, 5), (-9, 8), (-10, 9), (-10, 9), (-9, 8), (-7, 5)], .body)
        c.hline(cx - 6, cx + 4, r0 + 5, q.coat == .redPanda ? .mark : .belly)
        if q.coat == .tabby { for x in [cx - 6, cx - 3, cx, cx + 3] { c.paint(.body, .mark) { xx, y in xx == x && y >= r0 && y <= r0 + 1 } } }
        if q.coat == .spots { for (dx, dy) in [(-6, 1), (-2, 3), (2, 1)] { c.set(cx + dx, r0 + dy, .mark) } }
        if q.coat == .calico {                                             // its patches come along
            c.patch(.mark) { x, y in x >= cx - 10 && x <= cx - 4 && y >= r0 && y <= r0 + 3 }
            c.patch(.mark2) { x, y in x >= cx - 1 && x <= cx + 3 && y >= r0 && y <= r0 + 2 }
        }
        if q.coat == .tabbyWhite { for x in [cx - 6, cx - 3, cx, cx + 3] { c.paint(.body, .mark) { xx, y in xx == x && y >= r0 && y <= r0 + 2 } } }
        c.thick(cx + 6, r0 + 4, cx + 11, r0 + 7, 2, legCol(q, far: true))
        c.thick(cx + 7, r0 + 4, cx + 13, r0 + 8, 2, legCol(q, far: false))
        hx = cx + 6 + p.headDX
        ht = r0 - 6 + p.headDY

    case .front:
        return drawGlassPress(&c, sp, p, cx: cx)

    case .umbrella, .held:
        return drawQuadFront(&c, sp, q, p, cx: cx)
    }

    // the book on the floor in front: under the head when it's dozing on it, in front of its chin while it reads
    if p.prop == .book && p.onBook { drawBook(&c, x: cx - 2, y: g - 5, turn: p.turn) }
    if q.coat == .redPanda { redPandaHead(&c, hx, ht, p) } else { quadHead(&c, sp, hx, ht, p) }
    if p.prop == .book && !p.onBook { drawBook(&c, x: cx - 2, y: g - 5, turn: p.turn, rise: 3) }
    if p.prop == .book && p.turn >= 0 && p.turn < 0.7 && p.stance == .lie {
        // turning the page: a front paw reaches out, catches the page and sweeps it over the spine
        let a = Double.pi * min(1, p.turn), sx = cx + 6, sy = g - 3
        let tx = sx + Int((7 * cos(a)).rounded()), ty = sy - Int((3 * sin(a)).rounded())       // low, so it stays out of its face
        c.thick(cx + 3, g - 4, tx, ty, 2, legCol(q, far: false))
        c.set(tx, ty, sk == .body ? .belly : q.coat == .redPanda ? .markShade : sk)
    }

    if let sh = shoulder {
        var to: (Int, Int)?
        let wide = q.coat == .redPanda && p.stance == .sit ? 2 : 0     // Maple sits facing you, so its paw reaches round its round body
        switch p.arm {
        case .tap: to = (cx + 7 + wide, g - 2)
        case .forward: to = (cx + 6 + wide, g - 4)
        case .scoop: to = (cx + 8 + wide, g - 8)
        case .toMouth, .lick: to = (hx + 5, ht + 6)
        case .raised: to = (cx + 5, ht + 1)
        case .hold: to = (cx + 5, g - 10)
        default: break
        }
        if p.prop == .calendar { drawCalendar(&c, x: cx + 3, y: g - 14) }
        if p.prop == .glass { drawGlass(&c, x: p.arm == .toMouth ? hx + 5 : cx + 4, y: p.arm == .toMouth ? ht + 4 : g - 13) }
        if q.coat == .fox, p.stance == .sit, p.prop == .laptop, p.arm == .tap || p.arm == .forward {
            // typing: a slim front leg reaching out from its side, its white chest whole, its dark paw on the keys or just over them
            let paw = g - (p.arm == .tap ? 2 : 3)
            for (i, x) in [5, 5, 6, 7, 8].enumerated() where g - 7 + i < paw { c.hline(cx + x, cx + [6, 7, 8, 9, 9][i], g - 7 + i, .body) }
            c.hline(cx + 8, cx + 10, paw, sk)
            if p.arm == .tap { c.set(cx + 6, g - 3, .outline) }       // no speck of daylight under it
        } else if let to {
            c.thick(sh.0, sh.1, to.0, to.1, 2, legCol(q, far: false))
            c.set(to.0, to.1, sk == .body ? .belly : q.coat == .redPanda ? .markShade : sk)
        }
    }
    return q.coat == .redPanda ? redPandaAnchors(hx, ht) : quadAnchors(hx, ht, eyes: q.coat == .points ? 3 : 2, brow: q.ears == .cat, orange: q.coat == .tabby || q.coat == .fox)
}

/// Seen from the front: gliding down with an umbrella, or held up.
private func drawQuadFront(_ c: inout Canvas, _ sp: Species, _ q: QuadSpec, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let ht = g - 18
    let hx = cx - 4
    let s = sin(p.phase)
    let sk = sock(q)
    let bb = ht + 16

    // out to the side: the angles run the other way round (0 straight out)
    let tx = Double(cx + 2), ty = Double(bb - 2)
    switch q.tail {
    case .cat: tailStroke(&c, tailLine(p, tx + 0.5, ty + 0.5, 9.5, from: 20, to: 88, sway: 20), 2.1) { _, _ in .body }
    case .fluffy: tailStroke(&c, tailLine(p, tx + 1, ty + 1, 9.5, from: 20, to: 88, sway: 18), 3.1) { _, _ in .mark }
    case .thin: tailStroke(&c, tailLine(p, tx + 0.5, ty + 1.5, 8, from: -20, to: 25, sway: 14), 2.1) { _, _ in .body }
    case .brush: tailStroke(&c, tailLine(p, tx + 1, ty + 1, 9.5, from: 20, to: 88, sway: 16), 3.3) { f, _ in f > 0.7 ? .belly : .body }
    case .ringed: ringedTail(&c, ringedLine(tailLine(p, tx, ty + 1, 11.5, from: 15, to: 88, sway: 14)), 4)
    }
    let k = s > 0 ? 1 : 0
    c.rect(cx - 3, bb, 2, 2 + k, legCol(q, far: false)); c.hline(cx - 3, cx - 2, bb + 1 + k, sk)
    c.rect(cx + 1, bb, 2, 3 - k, legCol(q, far: false)); c.hline(cx + 1, cx + 2, bb + 2 - k, sk)
    c.spans(cx, ht + 7, [(-3, 2), (-4, 3), (-4, 3), (-4, 3), (-4, 3), (-4, 3), (-4, 3), (-4, 3), (-3, 2), (-2, 1)], .body)
    switch q.coat {
    case .spots: for (dx, dy) in [(-3, 9), (2, 10), (-1, 13)] { c.set(cx + dx, ht + dy, .mark) }
    case .calico: c.patch(.mark) { x, y in y > ht + 7 && y < ht + 11 && x < cx - 1 }
    case .redPanda:
        c.spans(cx, ht + 8, [(-2, 1), (-3, 2), (-3, 2), (-3, 2), (-3, 2), (-3, 2), (-3, 2), (-2, 1)], .mark)
    default: c.spans(cx, ht + 8, [(-1, 0), (-2, 1), (-2, 1), (-2, 1), (-2, 1), (-2, 1), (-1, 0)], .belly)
    }
    var lp = (cx - 5, ht + 13 + k), rp = (cx + 4, ht + 14 - k)
    if p.stance == .front { lp = (cx - 5, ht + 15); rp = (cx + 8, ht + 4) }       // one paw up against the glass
    if p.stance == .umbrella {
        lp = (cx - 6, ht + 14)
        rp = (cx + 6, ht - 2)
        p.drawFloat(&c, ux: cx + 6, top: ht - 11, handleTo: (cx + 6, ht - 2))
    }
    c.thick(cx - 4, ht + 9, lp.0, lp.1, 2, legCol(q, far: false))
    c.thick(cx + 3, ht + 9, rp.0, rp.1, 2, legCol(q, far: false))
    c.hline(lp.0, lp.0 + 1, lp.1, sk == .body ? .belly : sk)
    c.hline(rp.0, rp.0 + 1, rp.1, sk == .body ? .belly : sk)
    let anchors: Anchors
    if q.coat == .redPanda { redPandaHead(&c, hx, ht, p); anchors = redPandaAnchors(hx, ht) }
    else { quadHead(&c, sp, hx, ht, p); anchors = quadAnchors(hx, ht, eyes: q.coat == .points ? 3 : 2, brow: q.ears == .cat, orange: q.coat == .tabby || q.coat == .fox) }
    if p.stance == .front {
        // the paw flat against the screen, in front of everything, pink toe beans showing
        let fur: Col = q.coat == .redPanda ? .mark : (sk == .body ? .belly : sk)
        c.sprite(rp.0 - 2, rp.1 - 4, [".F.F.F.", "FPFPFPF", "FFFFFFF", "FFPPPFF", "FPPPPPF", "FFPPPFF", ".FFFFF."], ["F": fur, "P": .blush])
    }
    return anchors
}

// MARK: - Fox asleep

/// The fox asleep, drawn from its reference picture at the pets' pixel size: head down on the left with closed
/// eyes and a white muzzle, body behind it, the big tail curled round with its white tip, grey paws tucked under.
/// O fur, W white, G grey, K the lines inside the outline (the outline itself is added like every pet's).
private let foxAsleep = [
    "..G.....G...OOOO.....",
    ".WG.....GWKOOOOOOOKO.",
    ".WOOOOOOOWKOOOOOOOKO.",
    ".OOOOOOOOOKOOOOOOOKOO",
    ".OKKOWOKKOKOOOOOOOKOW",
    "OOOOWKWOOOKOOOOOOGKWW",
    "OOOOWWWOOOKOOG.......",
]

private func drawSleepingFox(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let ox = cx - 10, oy = c.h - 2 - (foxAsleep.count - 1)
    c.sprite(ox, oy, foxAsleep, ["O": .body, "W": .belly, "G": .mark2, "K": .outline])
    if ![.closed, .half, .happy].contains(p.eyes) {          // waking up: eyes open
        for ex in [ox + 2, ox + 7] { c.rect(ex, oy + 3, 2, 2, .eye); c.set(ex, oy + 3, .eyeHi) }
    }
    if p.blush { c.set(ox + 1, oy + 5, .blush); c.set(ox + 9, oy + 5, .blush) }
    return Anchors(headX: ox + 5, headTop: oy + 2, headW: 9, eyes: [(ox + 2, oy + 4), (ox + 7, oy + 4)], profile: false, neck: (ox + 5, oy + 6), browCrown: true, orangeFur: true)
}

/// Sitting facing you, after the reference picture: head tipped, both eyes open with a shine, a big white bib down to a
/// point between the dark front legs, a haunch to one side and the tail curled up on the other with its white tip.
/// O fur, W white, M legs and ear edges, K lines, E eyes and nose, H the shine.
private let foxFrontSit = [
    ".........W...........",
    ".........WW..........",
    ".MM.....MWW..........",
    ".WWM....MWWO.........",
    ".WWWM...OWWO.........",
    "..WWWMOOOOWO.........",
    "..WWWOOOOOOO.........",
    "..WWOOOOOHEO.........",
    "..WWOOOOOEEOO........",
    "...OHEOOOOOWO........",
    "...OEEOOOOWWW........",
    "...OWWWEEWWWO........",
    "....WWWWWWWWO........",
    "....OWWWWWWWO...WW...",
    "....OWWWWWWWO...WWW..",
    "....OWWWWWWWWO.WWWWW.",
    "...OOKWWWWWWKO.WWWWWW",
    "..OOOOKWWWWKOO.WWWWWO",
    ".OOOOKMMWWWKMKOOKKKOO",
    "OOOKOMMMMWMMMKOOOOOOO",
    "OOOOKMMMMKMMMKOOOOOOO",
    "OOOOKMMMMKMMMKOOOOOO.",
    "OOOOKMKMMKMKMKOOOOO..",
    ".OOOKMKMMKMKMKOOOO...",
]

private func drawFrontSitFox(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let ox = cx - 10, oy = c.h - 2 - (foxFrontSit.count - 1)
    c.sprite(ox, oy, foxFrontSit, ["O": .body, "W": .belly, "M": .markShade, "K": .outline, "E": .eye, "H": .eyeHi])
    if [.closed, .half, .happy].contains(p.eyes) {                       // a blink: just the lower lids
        c.hline(ox + 4, ox + 5, oy + 9, .body); c.hline(ox + 9, ox + 10, oy + 7, .body)
    }
    if p.blush { c.set(ox + 3, oy + 10, .blush); c.set(ox + 12, oy + 10, .blush) }
    // its glasses, made for this face: the head is tipped, so the right lens sits two rows higher than the left, each
    // lens right over its eye (left eye cols 4-6 rows 9-10, right eye cols 9-10 rows 7-8), joined by a one-cell bridge
    // (`drawPet` then leaves the generic ones off)
    let o = p.outfit.glasses
    if o != .none { c.hline(ox + 6, ox + 7, oy + 8, .frame) }
    switch o {
    case .none, .gold, .violet, .threeD: break
    case .shades:
        c.rect(ox + 4, oy + 9, 3, 2, .lens); c.rect(ox + 8, oy + 7, 3, 3, .lens)   // the right eye is three rows tall
    case .hearts:
        c.rect(ox + 4, oy + 9, 3, 2, .lensPink); c.set(ox + 5, oy + 11, .lensPink)
        c.rect(ox + 8, oy + 7, 3, 2, .lensPink); c.set(ox + 9, oy + 9, .lensPink)
        c.set(ox + 10, oy + 9, .body)                                           // the bottom of the eye, beside the tip
    case .round:
        // two small round frames of clear glass, a dark pupil in each looking in towards its nose (shut in a blink)
        let shut = [.closed, .half, .happy].contains(p.eyes)
        for (gx, gy, px) in [(4, 9, 5), (9, 7, 9)] {
            let x = ox + gx, y = oy + gy
            c.hline(x, x + 1, y - 1, .frame); c.hline(x, x + 1, y + 2, .frame)
            for r in y...(y + 1) { c.set(x - 1, r, .frame); c.set(x + 2, r, .frame) }
            c.rect(x, y, 2, 2, .page)
            if shut { c.hline(x, x + 1, y + 1, .eye) } else { c.set(ox + px, y + 1, .eye) }
        }
    }
    return Anchors(headX: ox + 7, headTop: oy + 4, headW: 10, eyes: [(ox + 5, oy + 9), (ox + 9, oy + 7)], profile: false, neck: (ox + 8, oy + 12))
}

/// Thinking very hard: round yellow ring eyes, and a loading spinner going round above the head.
private func drawThinking(_ c: inout Canvas, _ p: Pose, _ a: Anchors) {
    // a loading spinner: eight short rays going round, the newest dark and the rest fading (thin, no outline)
    let sx = a.headX, sy = a.headTop - (p.outfit.hat == .none ? 7 : 12)
    // a little round ring of dots: the newest a deep lavender, the ones behind it fading
    let ring = [(0, -3), (2, -2), (3, 0), (2, 2), (0, 3), (-2, 2), (-3, 0), (-2, -2)]
    let lead = Int(p.spin) % ring.count
    for (i, d) in ring.enumerated() {
        let behind = (lead - i + ring.count) % ring.count
        c.set(sx + d.0, sy + d.1, behind == 0 ? .spin1 : behind < 3 ? .spin2 : .spin3)
    }
}

/// A dark line along the book's edge wherever it touches the pet, so a white face never runs into white pages.
/// While it reads, the book is in front and stays whole: the line goes on the pet's side. Dozing with its head on the
/// book, the line goes on the book's side, under the head.
private func lineBook(_ c: inout Canvas, _ b: (x: Int, y: Int, w: Int, h: Int), inFront: Bool) {
    let book: Set<UInt8> = [Col.page.rawValue, Col.lapLight.rawValue, Col.bookCover.rawValue]
    var edge: [(Int, Int)] = []
    for y in max(0, b.y)..<min(c.h, b.y + b.h) {
        for x in max(0, b.x)..<min(c.w, b.x + b.w) where book.contains(c.get(x, y)) {
            for (dx, dy) in [(0, -1), (-1, 0), (1, 0), (0, 1)] {
                let v = c.get(x + dx, y + dy)
                if v != 0 && !book.contains(v) && v != Col.outline.rawValue { edge.append(inFront ? (x + dx, y + dy) : (x, y)); if !inFront { break } }
            }
        }
    }
    for (x, y) in edge { c.set(x, y, .outline) }
}

// MARK: - Paw on the glass

/// Right up against your screen, after the reference picture: a big close-up of the face, one eye squeezed shut, a
/// little "w" mouth, both front paws pressed on the glass with their pink toe beans. W fur, V patches, P pink, K lines,
/// H the shine in the eyes. Recoloured for each pet (its fur, its markings).
private let glassPress = [
    ".........................WWW............",
    "......................WPPPPP............",
    "....................WPPPPPP.............",
    "..................WWPPPPPPP.............",
    ".................WWPPPPPPPW.............",
    "................WWWWPPPPPWW.............",
    "..............WWWWWWWWWWWWW.............",
    ".............WWWWWWWWWWWWWWW............",
    "............WWWWWWWWWWWWWWWWW...........",
    "...........WWWWWWWWWWWWWWWWWWWW.........",
    "..........WWWWWWWWWWWWWWWWWWWWWWW.......",
    "........WWWWKKWWWKWWWWWWWWWWWWWWW.......",
    ".......WWWWWWWKKWWKWWWWWWWWWWWWWWW......",
    ".......WWWWVVVVWKWKKKKWWWWWWWWWWWWW.....",
    "......WWWWVVVKKVWWWKHKKWWWWWWWWWWWW.....",
    "......WWWVVVVVVKVWWKKKKWWWWWWWWWWWWW....",
    "......WWWVVVKKKVVVWKKKKWWWWWWWWWWWWWWWW.",
    "......WWVVKKVVVKKVWWKKKWWWWWWWWWWWWWPPPW",
    "......WWVVVVVVVVVVWWKKWWWWWWWWWWWWWWPPPW",
    ".....KWWWVVVVVVVVVWWKWWWWWWWWWWWWWWWPPP.",
    "...WWWKWWVVVVVVVVVWWKWWWWWWWWWVKVWWWPP..",
    "..WWPPWPWVVVVVVVVVWWWWWWWWWWWWKKKWWWP...",
    ".WPWPPWWWVVVVVVVVVWWWKWWWWWWWWHHKWWW....",
    ".PPWWWWPPVVVVVVVVWWWWKWWWWWWWWKKKWW.....",
    ".PWPPPWPKVWWVVVVWWWWWWKWKKWWWWKKKWW.....",
    ".WPPPPPWKVWWWWWWWWWWWWWKWWKWKWWKWW......",
    ".WPPPPPWKWWWWWWWWWWWWWWWWWWKWWWWWK......",
    ".WPPPPPWKWWWWWWWWWWWWWWWWWWWWWWWWWK.....",
    "WWWPPPWWKWWWWVVVVWWWWWWWWWWWWWKKKKK.....",
    "WWWWWWWWKWWWVVVVVVWWWWWWWWWWWKWWPWWK....",
    "WWWWWWWWKWWVVVVVVVWWWWWWWWWWKWWWWWWWK...",
    "WWWVWWWWKVVVVVVVVVVVWWWWWWWWKPWWWWWPK...",
    "WWVVVWWWKVVVVVVVVVVVWWWWWWWWKWWPPPWWK...",
    "WVVVVVWWKPVVVVVVVVVVVWWWWWWWKWPPPPPWK...",
    "WVVVVVVWKPVVVVVVVVVVVWWWWWWWKWPPPPPWK..."
]

/// The close-up at 60%, about the size of the pet itself: drawn full size in the pet's colours, then shrunk, each new
/// pixel keeping the lines and the eye's shine where they fall.
private func drawGlassPress(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    let w = glassPress[0].count, h = glassPress.count
    var big = Canvas(w, h + 2)
    _ = drawGlassPressFull(&big, sp, cx: w / 2)
    let f = 0.6, nw = Int(Double(w) * f + 0.5), nh = Int(Double(h) * f + 0.5)
    var small = Canvas(nw, nh)
    let line = Col.outline.rawValue, shine = Col.eyeHi.rawValue
    for y in 0..<nh {
        for x in 0..<nw {
            let y0 = Int(Double(y) / f), y1 = max(y0 + 1, Int(Double(y + 1) / f)), x0 = Int(Double(x) / f), x1 = max(x0 + 1, Int(Double(x + 1) / f))
            var count: [UInt8: Int] = [:], n = 0
            for yy in y0..<min(h, y1) { for xx in x0..<min(w, x1) { count[big.get(xx, yy + 1), default: 0] += 1; n += 1 } }
            let pick: UInt8
            if count[shine] != nil { pick = shine }
            else if (count[line] ?? 0) >= 2 || ((count[line] ?? 0) >= 1 && n <= 2) { pick = line }
            else { pick = count.max { a, b in a.value != b.value ? a.value < b.value : a.key < b.key }!.key }
            small.px[y * nw + x] = pick
        }
    }
    // the eyes, redrawn crisp after shrinking. Round the near eye the shrunk lines turn to mush, so they're wiped
    // (back to the patch or the fur) first
    let patch = small.get(7, 12), fur = small.get(15, 6)
    for y in 7...12 { for x in 6...13 where [line, shine, Col.eye.rawValue].contains(small.get(x, y)) {
        small.px[y * nw + x] = x <= 10 && y >= 8 ? patch : fur
    } }
    if sp.quad.coat == .redPanda { redPandaGlassFace(&small, open: p.mouth == .open) }
    // both eyes open: dark ovals with a white shine (the near one a touch higher, the head being tipped); now and
    // then they blink together
    let oval = [(0, 0), (-1, 1), (0, 1), (1, 1), (-1, 2), (0, 2), (1, 2), (0, 3)]
    let settled = p.glassIn >= 1
    let blink = settled && p.glassT.truncatingRemainder(dividingBy: 2.6) > 2.42
    for (ex, ey) in sp.quad.coat == .points ? [] : [(11, 8), (18, 11)] {
        if blink {
            for (dx, dy) in oval { small.px[(ey + dy) * nw + ex + dx] = ex < 15 && ex + dx <= 10 ? patch : fur }
            for y in ey...(ey + 3) { for x in (ex - 1)...(ex + 2) where [line, shine, Col.eye.rawValue].contains(small.get(x, y)) {
                small.px[y * nw + x] = ex < 15 && x <= 10 ? patch : fur
            } }
            small.hline(ex - 1, ex + 1, ey + 2, .eye)
        } else {
            for (dx, dy) in oval { small.set(ex + dx, ey + dy, .eye) }
            small.set(ex, ey + 1, .eyeHi)             // the shine inside the eye, so it shows on white fur too
        }
    }
    if sp.quad.coat == .points { siameseGlassFace(&small, blink: blink) }
    // it moves: rises into view (and sinks away at the end), breathes, presses one paw then the other on the glass;
    // a high five pushes the right paw up to meet you with a little squish
    let g = c.h - 2
    let ox = cx - nw / 2, oy = g - (nh - 1)
    let drop = Int(((1 - max(0, min(1, p.glassIn))) * Double(nh + 1)).rounded())
    let hf = p.highFive
    let breathe = settled && hf < 0 && Int(p.glassT / 0.7) % 2 == 1 ? 1 : 0
    let squish = hf >= 0 && hf < 0.18 ? 1 : 0
    let turn = Int(p.glassT / 0.5) % 2
    let rightLift = hf >= 0 ? (hf < 0.4 ? 3 : hf < 0.65 ? 2 : 1) : (settled && turn == 0 ? 1 : 0)
    let leftLift = hf >= 0 ? 0 : (settled && turn == 1 ? 1 : 0)
    for y in 0..<nh {
        for x in 0..<nw {
            let v = small.px[y * nw + x]
            guard v != 0 else { continue }
            // (Maple's chin and mouth reach into the corner, so only its paw itself lifts)
            let rightPaw = sp.quad.coat == .redPanda ? x >= 18 && y >= 16 : sp.quad.coat == .points ? x >= 16 && y >= 16 : x >= 15 && y >= 15, leftPaw = x <= 6 && y >= 11
            if sp.quad.coat == .points && rightPaw && rightLift > 1 && v == Col.body.rawValue && y - rightLift < 16 { continue }      // its paw comes up in front of its face, the fur beside it doesn't
            let ty = oy + y + drop + breathe + squish - (rightPaw ? rightLift : leftPaw ? leftLift : 0)
            if ty <= g && ty >= 0 { c.px[ty * c.w + ox + x] = v }
        }
    }
    return Anchors(headX: ox + 12, headTop: oy + 4 + drop, headW: 11, eyes: [(ox + 11, oy + 9 + drop), (ox + 18, oy + 12 + drop)], profile: false, neck: (ox + 12, oy + 18 + drop))
}

/// The Siamese up against the glass: the same face as when it's small, a round brown patch between two even dark eyes, with
/// its head tipped.
private func siameseGlassFace(_ s: inout Canvas, blink: Bool) {
    let old = [Col.outline, .eyeHi, .eye].map(\.rawValue)
    for y in 7...15 { for x in 8...20 where old.contains(s.get(x, y)) && (y < 14 || x < 20) { s.set(x, y, .body) } }
    s.sprite(12, 10, [".TTTT.", "TTTTTT", "TTNNTT", "TTTTTT", ".TTTT."], ["T": .mark2, "N": .nose])
    for (x, y) in [(10, 8), (18, 11)] { s.rect(x, blink ? y + 2 : y, 2, blink ? 1 : 3, .eye) }
    s.rect(8, 12, 2, 2, .blush)
    for (x, y) in [(18, 15), (19, 15), (19, 14)] where s.get(x, y) == Col.body.rawValue { s.set(x, y, .blush) }
}

/// Maple up against the glass, painted on the shrunk picture so every cell stays crisp: dark legs and paws with dark
/// pads, rounded ears with cream rims and dark insides, cream brows over its eyes and white cheeks, a white muzzle with
/// a dark nose, and the red-brown tear marks running from its eyes down to its mouth.
private func redPandaGlassFace(_ s: inout Canvas, open: Bool) {
    let body = Col.body.rawValue, pink = Col.blush.rawValue
    for y in 0..<s.h { for x in 0..<s.w {
        let leg = (x <= 4 && y >= 12) || (x >= 18 && y >= 17)
        guard leg else { continue }
        let v = s.get(x, y)
        if v == body { s.set(x, y, .mark) } else if v == pink { s.set(x, y, .markShade) }
    } }
    // the top ear, rounded
    for (x, y) in [(12, 0), (16, 0), (17, 0), (11, 1), (17, 1), (10, 2)] { s.set(x, y, .clear) }
    s.sprite(11, 0, ["..KKK..", ".KWWWK.", "KWIIIWK", ".WWIWW."], ["K": .outline, "W": .belly, "I": .inner])
    // the other ear, at the side of its tipped head
    s.sprite(21, 9, [".KK", "WWK", "WIK", "WIK", ".K."], ["K": .outline, "W": .belly, "I": .inner])
    s.set(23, 13, .clear)
    let W: Col = .belly
    for (x, y) in [(10, 5), (11, 5), (12, 5), (10, 6), (11, 6), (12, 6),          // brows
                   (18, 8), (19, 8), (20, 8), (18, 9), (19, 9), (20, 9),
                   (7, 10), (8, 10), (7, 11), (8, 11), (8, 12),                     // cheeks
                   (20, 12), (20, 13), (21, 13),
                   (13, 12), (14, 12), (15, 12), (16, 12), (13, 13), (16, 13), (13, 14), (16, 14), (13, 15), (14, 15), (15, 15), (16, 15)] { s.set(x, y, W) }   // muzzle
    s.set(14, 13, .nose); s.set(15, 13, .nose); s.set(17, 15, .body)
    s.set(14, 14, open ? .mouth : .accent); s.set(15, 14, open ? .mouth : .accent)
}

private func drawGlassPressFull(_ c: inout Canvas, _ sp: Species, cx: Int) -> Anchors {
    let g = c.h - 2
    let w = glassPress[0].count, h = glassPress.count
    let ox = cx - w / 2, oy = g - (h - 1)
    // each coat keeps its own look up close
    let coat = sp.quad.coat
    func eyePatch(_ x: Int, _ y: Int) -> Bool { y >= 13 && y <= 27 && x >= 8 && x <= 18 }
    func corner(_ x: Int, _ y: Int) -> Bool { x <= 8 && y >= 27 }
    func paw(_ x: Int, _ y: Int) -> Bool { (x <= 8 && y >= 19 && y <= 27) || (x >= 28 && y >= 28) }
    func ear(_ x: Int, _ y: Int) -> Bool { (y <= 5 && x >= 16) || (y >= 15 && y <= 20 && x >= 35) }
    let stripes: Set<Int> = [9 * 100 + 17, 10 * 100 + 17, 9 * 100 + 20, 10 * 100 + 20, 11 * 100 + 20, 9 * 100 + 23, 10 * 100 + 23,
                             12 * 100 + 7, 13 * 100 + 7, 15 * 100 + 33, 16 * 100 + 33]
    let spots: Set<Int> = [8 * 100 + 22, 8 * 100 + 23, 11 * 100 + 27, 12 * 100 + 27, 29 * 100 + 23, 30 * 100 + 23, 31 * 100 + 4, 26 * 100 + 30]
    for (y, row) in glassPress.enumerated() {
        for (x, ch) in row.enumerated() where ch != "." {
            let col: Col
            switch ch {
            case "K": col = .outline
            case "H": col = .eyeHi
            case "P": col = .blush
            case "V":
                switch coat {
                case .calico: col = eyePatch(x, y) || corner(x, y) ? .mark2 : .mark       // black and orange patches
                case .points: col = .body                                                 // its brown patch is drawn on later
                case .tabby, .tabbyWhite, .fox: col = eyePatch(x, y) ? .body : .belly       // a cream or white chest
                default: col = eyePatch(x, y) ? .body : .mark                              // dalmatian spots (not over the eye)
                }
            default:
                switch coat {
                case .points where paw(x, y) || ear(x, y): col = .mark                     // dark points: ears and paws
                case .fox where paw(x, y) || (ear(x, y) && (y <= 3 || x >= 37)): col = .mark2      // dark socks and ear tips
                case .fox where pow(Double(x - 26) / 7.5, 2) + pow(Double(y - 27) / 5.5, 2) <= 1: col = .belly   // a soft white muzzle
                case .tabby, .tabbyWhite where stripes.contains(y * 100 + x): col = .mark   // forehead stripes
                case .spots where spots.contains(y * 100 + x): col = .mark
                default: col = .body
                }
            }
            c.set(ox + x, oy + y, col)
        }
    }
    if sp.family == .dog && coat == .spots {
        // a dog, not a cat: no pointy ears; soft floppy ears hanging down the sides, a dog's nose and a little tongue
        for (y, row) in glassPress.enumerated() { for (x, ch) in row.enumerated() where ch != "." && (ear(x, y) || (y <= 22 && x >= 35 && ch == "P")) && !(y >= 15 && x < 37 && ch == "W") {
            c.set(ox + x, oy + y, .clear)
        } }
        let leftEar: [(Int, Int, Int)] = [(6, 13, 16), (7, 12, 16), (8, 11, 16), (9, 10, 15), (10, 9, 15), (11, 8, 14), (12, 8, 13), (13, 8, 12), (14, 9, 11)]
        let rightEar: [(Int, Int, Int)] = [(13, 33, 36), (14, 33, 37), (15, 33, 37), (16, 34, 37), (17, 34, 37), (18, 34, 37), (19, 34, 36), (20, 35, 36)]
        for (y, a, b) in leftEar + rightEar { for x in a...b { c.set(ox + x, oy + y, .mark) } }
        c.rect(ox + 24, oy + 23, 2, 2, .nose); c.set(ox + 23, oy + 23, .nose)
        c.set(ox + 25, oy + 26, .tongue); c.set(ox + 25, oy + 27, .tongue); c.set(ox + 26, oy + 26, .tongue)
    }
    if coat == .fox { c.rect(ox + 24, oy + 23, 2, 2, .nose) }                       // a fox's little black nose
    return Anchors(headX: ox + 20, headTop: oy + 6, headW: 18, eyes: [(ox + 20, oy + 14), (ox + 30, oy + 21)], profile: false, neck: (ox + 20, oy + 30))
}

// MARK: - Turtle

/// The turtle asleep, exactly like the reference picture: head down in a blue nightcap with yellow dots, a white brim
/// and pompom, eye shut, mouth open with a little tongue; the domed brown shell with its plates and orange rim; chunky
/// green legs. Head on the left as in the picture; flipped when drawn so the head is at the front.
/// G skin, D dark skin, M/S/L/E shell (mid, dark, light, lines), R rim, P belly, B/Y/W nightcap, T tongue, K lines.
private let turtleAsleep = [
    ".....................SMMM.........",
    "...................LLLMELLL.......",
    "..................MMELLLLEMM......",
    ".....BYYBBB......MMELLMELLEMM.....",
    "...YYBYYBBYY....MMMELMMMELEMMM....",
    "..BBBBBBBWWW....MMMELMMMELEMMM....",
    "..BYYBBWWWGGG..SMMEELMMMELEEEEM...",
    ".BBYYBWWGGGGGGKLLLLLLMMMELLLLLE...",
    ".BBBWWWGGKKGGGGRRRRLLLLLLRRRRLLL..",
    ".YBWWGGGGGGGGGGKKKRRRLLRRRRRRRRL..",
    ".YKWGGGGGGGGGGGKGGKKRRRRKKRKKKRKK.",
    "WWKKGGKGGGGGGGKGGGGGKRRKGGKGGGKGKG",
    "WW..DGKGGGKTGKGGGGGGKKKKGGGGGGKGGD",
    ".....DGGGGKTGKGGGGGKPPPKGGGGGGKDD.",
    "......DGGGGGDKDGGGGKLLPKGGGGGDD...",
    ".......DDDDD..DDDDD.....DDDDDD...."
]

/// Awake: the same shell and legs, with the head drawn on its own so it can look about, eat, and pull in.
private let turtleBody = [
    ".....................SMMM.........",
    "...................LLLMELLL.......",
    "..................MMELLLLEMM......",
    ".................MMELLMELLEMM.....",
    "................MMMELMMMELEMMM....",
    "................MMMELMMMELEMMM....",
    "...............SMMEELMMMELEEEEM...",
    "..............KLLLLLLMMMELLLLLE...",
    "..............GRRRRLLLLLLRRRRLLL..",
    "..............GKKKRRRLLRRRRRRRRL..",
    "..............GKGGKKRRRRKKRKKKRKK.",
    "..............KGGGGGKRRKGGKGGGKGKG",
    "..............GGGGGGKKKKGGGGGGKGGD",
    "..............GGGGGKPPPKGGGGGGKDD.",
    "..............DGGGGKLLPKGGGGGDD...",
    "..............DDDDD.....DDDDDD...."
]

/// The awake head: small, round and low by the shell like the sleepy one; the same columns as the body (the neck
/// meets the shell at column 14).
private let turtleHead = [
    "......GGGG.....",
    ".....GGGGGG....",
    "....GGGGGGGG...",
    "....GGGGGGGGGG.",
    "....GGGGGGGGGGG",
    "....GGGGGGGGGGG",
    ".....GGGGGGGGG.",
    "......DDDDDD...",
]

/// Sitting up facing you to read, copied bead for bead from the bead turtle: a dark green shade down the left of its
/// head, big eyes with a shine, a yellow collar with a little white bow, the shell's stripes down both sides, green
/// hands and feet. G/D greens, Y yellow, C cream, B/T shell, K lines, W shine. The big book goes on its lap.
private let turtleSitting = [
    "...................",
    ".......DDDGG.......",
    "......DDGGGGG......",
    ".....DDGGGGGGG.....",
    "....DDGGGGGGGGG....",
    "....DDGGGGGGGGGG...",
    "....DKWGGGGGKWGG...",
    "....DKKGGGGGKKGG...",
    "....DKKGGGGGKKGG...",
    "...BDDGGGGGGGGGGB..",
    "..BTKDDGGGGGGGGKTB.",
    ".BTBKKDDGGGGGGKBTB.",
    ".BTKGGKKKKKKKGGKTB.",
    ".TBKGGKYYYYYKGGKBT.",
    ".BTKGGGKYYYKDGGKTB.",
    ".TBKDGGGKCKDDGGKBT.",
    ".BTKDDGGGKGDDGGKTB.",
    ".TBKKDDGGKGGDDKKBT.",
    ".KKGGKKDDKDDKKGGKK.",
    ".DGGGGKKGGGGKGGGGD.",
    ".DGGGDKGGGGGKDGGGD.",
    ".DDGGDKGGGGGKDGGDD.",
    ".KDDDD.......DDDDK.",
    "..................."
]

private func drawSittingTurtle(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let w = turtleSitting[0].count, h = turtleSitting.count
    let ox = cx - w / 2, oy = g - (h - 1)
    let map: [Character: Col] = ["G": .body, "D": .bodyShade, "Y": .ring, "C": .white, "B": .inner, "T": .mark2, "K": .outline, "W": .white]
    let dozing = p.onBook                    // asleep over its book: head sunk a little, sleepy face, nightcap
    let hy = oy + (dozing || (p.prop == .laptop && p.headDY != 99) ? 1 : 0)     // typing: head bent to the screen
    c.sprite(ox, oy + 11, Array(turtleSitting.dropFirst(11)), map)
    c.sprite(ox, hy, Array(turtleSitting.prefix(11)), map)
    // eyes other than wide open: covered with skin, then drawn as lines
    if dozing || ![.open, .up, .wide].contains(p.eyes) {
        for ex in [ox + 5, ox + 12] {
            c.rect(ex, hy + 6, 2, 3, .body)
            switch p.eyes {
            case .happy where !dozing: c.set(ex, hy + 8, .eye); c.set(ex + 1, hy + 7, .eye); c.set(ex + 2, hy + 8, .eye)
            default: c.hline(ex, ex + 1, hy + 8, .eye)
            }
        }
    }
    if dozing {
        // the sleepy face: a little open mouth with its tongue
        c.set(cx, hy + 9, .outline); c.set(cx, hy + 10, .tongue)
        let own = (p.outfit.gear?.cap ?? .classic) != .classic
        // the blue polka-dot nightcap, fitted to the top of its head: white brim just above the eyes, the tip flopping
        // over to one side with its pompom
        for (y, row) in turtleSitting.prefix(5).enumerated() {
            for (x, ch) in row.enumerated() where ch != "." && y >= 1 {
                c.set(ox + x, hy + y, own ? .cap : (x * 3 + y * 5) % 7 == 0 ? .dotCapSpot : .dotCap)
            }
        }
        c.hline(ox + 8, ox + 10, hy, own ? .cap : .dotCap)                                             // the cap's rounded crown
        for x in 4...15 { c.set(ox + x, hy + 5, own ? .capTrim : .white) }                               // the brim
        c.set(ox + 16, hy + 5, own ? .cap : .dotCap); c.set(ox + 16, hy + 6, own ? .cap : .dotCap); c.set(ox + 17, hy + 6, own ? .cap : .dotCap)
        c.rect(ox + 16, hy + 7, 2, 2, own ? .capTrim : .white)                                           // the pompom
    }
    if p.blush { c.set(ox + 4, oy + 9, .blush); c.set(ox + 14, oy + 9, .blush) }
    // headphones, sized to its big round head: cups over the sides of its head level with its eyes, the band hugging
    // the dome (left out under a hat or nightcap, where only the cups show)
    if p.phones {
        if p.outfit.hat == .none && !dozing {
            for (x, y) in [(3, 4), (4, 3), (5, 2), (6, 1), (12, 1), (13, 2), (14, 3), (15, 4), (16, 4)] { c.set(ox + x, hy + y, .phones) }
            c.hline(ox + 7, ox + 11, hy, .phones)
            c.set(ox + 3, hy + 5, .phones); c.set(ox + 16, hy + 5, .phones)
        }
        c.rect(ox + 2, hy + 6, 2, 4, .phonesPad); c.rect(ox + 16, hy + 6, 2, 4, .phonesPad)
    }
    // typing: a laptop on its lap, the back of its screen towards you; it peeks over and taps with both hands
    // (headDY 99: just the face, for the Pets tab's picture)
    if p.prop == .laptop && p.headDY != 99 {
        let tap = p.arm == .tap
        drawLaptopFront(&c, cx: cx, bottom: g - 1)
        let up = Int(p.phase * 10) % 2 == 0
        c.rect(cx - 9, g - 4 - (tap && up ? 1 : 0), 3, 2, .body); c.rect(cx + 7, g - 4 - (tap && !up ? 1 : 0), 3, 2, .body)
    }
    // its snack in its lap, a hand on either side; one reaches in and brings a bit up to its mouth
    if p.prop == .popcorn {
        let bit = (p.outfit.gear?.snack ?? .cocoa).bit.0
        drawPuffSnack(&c, p.outfit, cx: cx, g: g, down: false)
        c.rect(cx - 7, g - 4, 2, 3, .body); c.hline(cx - 7, cx - 6, g - 1, .bodyShade)
        switch p.arm {
        case .scoop: c.rect(cx + 2, g - 11, 3, 2, .body); c.hline(cx + 2, cx + 4, g - 9, .outline)
        case .toMouth: c.rect(cx + 2, hy + 10, 3, 2, .body); c.hline(cx + 2, cx + 4, hy + 12, .outline); c.set(cx + 1, hy + 10, bit)
        default: c.rect(cx + 6, g - 4, 2, 3, .body); c.hline(cx + 6, cx + 7, g - 1, .bodyShade)
        }
        if p.mouth == .open { c.hline(cx - 1, cx, hy + 9, .outline) }
    }
    // the big book on its lap, the hands at its sides; one hand lifts to turn the page
    if p.prop == .book {
        drawBook(&c, x: cx - 8, y: g - 5, turn: p.turn)
        if p.turn >= 0 && p.turn < 0.7 {
            let a = Double.pi * min(1, p.turn), tx = cx + Int((7 * cos(a)).rounded()), ty = g - 3 - Int((6 * sin(a)).rounded())
            c.thick(ox + 15, oy + 18, tx, ty, 2, .body)
        }
    }
    // its head is a narrow dome: hats sit snug on top, the flower tucked on its edge
    return Anchors(headX: cx, headTop: hy + 2, headW: 7, eyes: [(ox + 5, hy + 6), (ox + 12, hy + 6)], profile: false, neck: (cx, oy + 12))
}

/// ... asleep in a nightcap of its own choosing, which gets its look afterwards.
private let turtleOwnCap = turtleColors.merging(["B": .cap, "Y": .cap, "W": .capTrim]) { $1 }

private let turtleColors: [Character: Col] = ["G": .body, "D": .bodyShade, "M": .mark, "S": .markShade, "L": .mark2, "E": .accent,
    "R": .inner, "P": .belly, "B": .dotCap, "Y": .dotCapSpot, "W": .white, "T": .tongue, "K": .outline]

/// Where its balloons are tied, on top of its shell.
func turtleKnot(cx: Int, g: Int) -> (x: Int, y: Int) {
    let w = turtleBody[0].count
    return (cx - w / 2 + (w - 1 - 24), g - (turtleBody.count - 1) + 5)
}

/// Every pose of the turtle. It's slow, it pulls into its shell when startled or picked up, and it always sleeps in
/// its nightcap.
private func drawTurtle(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let w = turtleBody[0].count, h = turtleBody.count
    let ox = cx - w / 2, oy = g - (h - 1)
    func blit(_ grid: [[Character]], dy: Int = 0) {
        c.sprite(ox, oy + dy, grid.map { String($0.reversed()) }, turtleColors)
    }
    func at(_ col: Int) -> Int { ox + (w - 1 - col) }          // a column of the head-left drawings, on the canvas
    let headAnchors = { (dx: Int, dy: Int) -> Anchors in
        Anchors(headX: at(8) + dx, headTop: oy + 4 + dy, headW: 9, eyes: [(at(7) + dx, oy + 6 + dy)], profile: true, neck: (at(12) + dx, oy + 7 + dy))   // the top of its neck, where it leaves the shell
    }
    switch p.stance {
    case .upright where p.prop == .book || p.prop == .laptop, .sit where p.prop == .popcorn, .upright where p.prop == .popcorn:
        return drawSittingTurtle(&c, p, cx: cx)
    case .curl:
        if p.prop == .book { drawBook(&c, x: at(10), y: g - 5) }                  // dozed off over its book, in its nightcap
        c.sprite(ox, oy, turtleAsleep.map { String($0.reversed()) }, p.outfit.gear.map { $0.cap == .classic } ?? true ? turtleColors : turtleOwnCap)
        if p.blush { c.set(at(6), oy + 11, .blush) }
        return headAnchors(0, 6)
    case .squash, .crouch, .held, .umbrella:
        if p.stance == .umbrella, p.float == .propeller, let art = p.float?.art {         // sat up in its cap, the propeller turning
            art.draw(&c, x: cx, y: g)
            art.draw(&c, 1 + Int(max(0, p.phase) * 7) % 4, x: cx, y: g)
            return headAnchors(0, 6)
        }
        // tucked into its shell: just the shell on the ground, two eyes peeking out of the front
        var shell = turtleBody.prefix(11).map { Array($0) }
        for r in 0..<shell.count { for x in 0..<15 where x < shell[r].count { shell[r][x] = "." } }
        blit(shell, dy: 5 - (p.stance == .held ? 3 : 0))
        if ![.closed, .happy].contains(p.eyes) { c.set(at(15), oy + 13 + p.wiggle - (p.stance == .held ? 3 : 0), .eye); c.set(at(15), oy + 12 - (p.stance == .held ? 3 : 0), .eye) }
        if p.stance == .umbrella, p.float == .parachute { let k = turtleKnot(cx: cx, g: g); c.hold = k; return headAnchors(0, 6) }
        if let since = p.balloons ?? (p.stance == .umbrella ? [-1, -1, -1] : nil) { let k = turtleKnot(cx: cx, g: g); drawBalloons(&c, x: k.x, y: k.y, sway: sin(p.phase), since: since, art: p.float?.art) }
        return headAnchors(0, 6)
    default:
        break
    }
    var grid = turtleBody.map { Array($0) }
    // part-way into its shell: legs drawn in (the lowest rows go first), the shell settling lower
    let k = p.tuck
    if k > 0.3 { for x in 0..<w where grid[h - 1][x] != "." { grid[h - 1][x] = "." } }
    if k > 0.65 { for x in 0..<w where grid[h - 2][x] != "." && x != 0 { grid[h - 2][x] = "." } }
    if p.stance == .walk {
        // one foot up, then the other; slow and steady
        let front = sin(p.phase) > 0
        for x in (front ? 14...19 : 24...30) where x < w { grid[h - 1][x] = "." }
    }
    // the head: up and looking, down to eat or rest, stretched up high
    var hdx = -p.headDX + Int((k * 7).rounded()), hdy = p.headDY + Int((k * 2).rounded())   // the head draws back in
    switch p.stance {
    case .eat: hdx -= 2; hdy += 3
    case .lie: hdy += 2
    case .stretch, .upright: hdy -= 2; hdx -= 1
    default: break
    }
    let top = 4 + hdy
    for (r, row) in turtleHead.enumerated() {
        let y = top + r
        guard y >= 0 && y < h else { continue }
        for (x, ch) in row.enumerated() where ch != "." {
            let gx = x + hdx
            if gx >= 0 && gx < w { grid[y][gx] = ch }
        }
    }
    // eye, nostril and mouth (head-left: the face is at column 0)
    func put(_ x: Int, _ y: Int, _ ch: Character) { let gx = x + hdx, gy = y + top; if gx >= 0 && gx < w && gy >= 0 && gy < h { grid[gy][gx] = ch } }
    switch p.mouth {
    case .closed: put(5, 5, "K"); put(6, 5, "K")
    case .open, .tongue: put(5, 5, "K"); put(6, 5, "T"); put(6, 6, "T")
    }
    // up high on straight legs: the shell and head lifted, the legs drawn longer under them
    let high = k > 0 ? 0 : p.rise
    if high > 0 {
        var legs = grid
        for r in 0..<(h - 3) { legs[r] = [Character](repeating: ".", count: w) }
        for x in 20...23 { for r in (h - 3)..<h { legs[r][x] = "." } }            // no tummy down between its feet
        for d in 0...high { blit(legs, dy: -d) }
        blit(legs)
    }
    blit(high > 0 ? Array(grid.dropLast(2)) : grid, dy: p.bob + Int((k * 4).rounded()) - high)
    let sink = Int((k * 4).rounded()) - high
    let ex = at(6 + hdx), ey = oy + top + 2 + p.bob + sink
    switch p.eyes {
    case .open, .up: c.rect(ex - 1, ey + (p.eyes == .up ? -1 : 0), 2, 2, .eye); c.set(ex - 1, ey + (p.eyes == .up ? -1 : 0), .eyeHi)
    case .wide: c.rect(ex - 1, ey - 1, 2, 3, .eye); c.set(ex - 1, ey - 1, .eyeHi)
    case .closed, .half, .sad: c.hline(ex - 1, ex, ey + 1, .eye)
    case .happy: c.set(ex - 1, ey + 1, .eye); c.set(ex, ey, .eye); c.set(ex + 1, ey + 1, .eye)
    case .angry: c.hline(ex - 1, ex, ey + 1, .eye); c.set(ex, ey, .eye)
    case .dizzy: for (dx, dy) in [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)] { c.set(ex + dx, ey + dy, .eye) }
    }
    if p.blush { c.set(at(8 + hdx), oy + top + 5 + sink, .blush) }
    // props, out in front of the face
    let front = at(4 + hdx) + 1
    if p.prop == .laptop { drawLaptop(&c, lx: front - 1, g: g) }
    if p.prop == .popcorn { drawPopcorn(&c, bx: front, g: g) }
    if p.prop == .calendar { drawCalendar(&c, x: front, y: g - 15) }
    if p.prop == .glass { drawGlass(&c, x: p.arm == .toMouth ? front - 2 : front, y: oy + top + (p.arm == .toMouth ? 1 : 3)) }
    return headAnchors(-hdx, hdy + p.bob + sink)                                   // outfits follow the head as it tucks in
}

// MARK: - Red panda

/// Sitting up facing you, like the pictures: a chocolate chest and tummy from under its chin down, like its dark chest
/// standing up, two front legs split down the middle, round hind feet at the sides with toe marks, salmon fur round
/// the edges, and the ringed tail standing up beside it, dark tip on top. Column 13 is the middle of its head; the
/// last row is the ground.
/// A outline, D fur, H chocolate, I dark chocolate, G rings, F the tail's dark tip.
private let redPandaSitting = [
    ".........ADDDDDDDA......",
    "........ADDHHHHHDDA.....",
    ".AAAA..ADDHHHHHHHDDA....",
    "AFFFFA.ADDHHHHHHHDDA....",
    "AFFFFAADDHHHHHHHHHDDA...",
    "ADDDDAADDHHHHHHHHHDDA...",
    "AGGGGAADDHHHHHHHHHDDA...",
    "ADDDDAADDHHHHIHHHHDDA...",
    "ADDDDAADDHHHHIHHHHDDA...",
    "AGGGGAADHHHHHIHHHHHDA...",
    "ADDDDAAAHHHHHIHHHHHAA...",
    "ADDDDDAHAHHHHIHHHHAHA...",
    ".AGGGGAHHAHHHIHHHAHHA...",
    "..ADDDAHHAIHIAIHIAHHA...",
    "...AAAAAAAAAAAAAAAAA....",
]

/// Draws the sitting body (the head goes on afterwards). Only the outlines between the tail and the body are drawn
/// here; the outline round the outside comes from the canvas's own outline pass.
private func sittingRedPanda(_ c: inout Canvas, _ p: Pose, cx: Int, g: Int) {
    var rows = redPandaSitting.map { Array($0) }
    for r in 2...5 {                                       // the top of the tail sways a little, its tip a moment behind
        let sway = Int(sin(p.tail - (r < 4 ? 0.7 : 0)).rounded())
        if sway != 0 {
            let tail = Array(rows[r][0...5])
            for i in 0...5 { rows[r][i] = "." }
            for i in 0...5 where tail[i] != "." { let j = i + sway; if j >= 0 && j <= 6 && (j < 6 || rows[r][6] == ".") { rows[r][j] = tail[i] } }
            if sway > 0 { rows[r][0] = "." }
        }
    }
    let ox = cx + 1 - 13, oy = g - 13
    let map: [Character: Col] = ["D": .body, "H": .mark, "I": .markShade, "G": .mark2, "F": .accent, "A": .outline]
    func cell(_ r: Int, _ i: Int) -> Character { r >= 0 && r < rows.count && i >= 0 && i < rows[r].count ? rows[r][i] : "." }
    for (r, row) in rows.enumerated() {
        for (i, ch) in row.enumerated() where ch != "." {
            if ch == "A" {
                // only the inner lines: an outline cell with nothing but drawn cells round it
                let inner = r > 0 && [cell(r - 1, i), cell(r + 1, i), cell(r, i - 1), cell(r, i + 1)].allSatisfy { $0 != "." }
                if !inner || r == rows.count - 1 { continue }
            }
            c.set(ox + i, oy + r, map[ch]!)
        }
    }
}

/// Standing up on its hind legs, like the first reference picture: black chest and legs, the ringed tail out to one side.
/// Arms raised is the red panda's "look how big I am" stance (startled, or squaring up to play); otherwise its front
/// paws hang in front of its chest.
private func drawStandingRedPanda(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    let q = sp.quad
    let g = c.h - 2
    ringedTail(&c, ringedLine(tailLine(p, Double(cx - 2), Double(g - 2), 16, from: 188, to: 72, sway: 12)), 4)
    c.spans(cx, g - 14, [(-3, 3), (-4, 4), (-5, 4), (-5, 5), (-5, 5), (-5, 5), (-5, 5), (-5, 5), (-5, 5), (-5, 5), (-5, 5), (-4, 4), (-4, 4), (-3, 3), (-3, 3)], .mark)
    c.paint(.mark, .body) { x, y in (x <= cx - 5 || x >= cx + 5) && y < g - 6 }        // red fur down the sides
    c.hline(cx - 5, cx - 1, g, .markShade); c.hline(cx + 1, cx + 5, g, .markShade)    // feet
    let hx = cx - 4 + p.headDX, ht = g - 22 + p.headDY
    if p.arm == .raised {
        let up = Int(sin(p.phase * 0.5) > 0 ? 0 : 1)
        // always the pair of them, elbows bent and paws curled in by its cheeks: never a straight arm
        c.thick(cx - 4, g - 11, cx - 8, g - 11, 2, .mark); c.thick(cx - 8, g - 11, cx - 8, g - 14 - up, 2, .mark); c.set(cx - 7, g - 15 - up, .markShade)
        c.thick(cx + 4, g - 11, cx + 8, g - 11, 2, .mark); c.thick(cx + 8, g - 11, cx + 8, g - 14 - up, 2, .mark); c.set(cx + 7, g - 15 - up, .markShade)
    } else {
        c.thick(cx - 3, g - 12, cx - 2, g - 8, 2, .markShade)
        c.thick(cx + 2, g - 12, cx + 3, g - 8, 2, .markShade)
    }
    redPandaHead(&c, hx, ht, p)
    return redPandaAnchors(hx, ht)
}

/// A red panda's head, after the references: big, round and wide, rounded ears with cream rims and dark insides,
/// big white brow patches, dark eyes in the rust with short rust stripes under them, white cheeks and muzzle, a small
/// dark nose and a tiny w mouth.
/// hx/ht are where a cat's 9-wide head would go; this one is 11 wide, one cell wider each side and one taller. Its big
/// fluffy-rimmed ears stand two rows above that and a cell out past each cheek, wide dark insides with white fluff at
/// the base, so they still peek out beside a hat.
private let redPandaFace = [
    "WW.........WW",
    "WIW.......WIW",
    "WIIW.....WIIW",
    "WIIWW...WWIIW",
    ".WWIOOOOOIWW.",
    ".OOWWOOOWWOO.",
    ".OOOOOOOOOOO.",
    ".OOOOOOOOOOO.",
    ".WOOOOWOOOOW.",
    ".WWOOWWWOOWW.",
    "..WWWWNWWWW..",
    "...WWWWWWW...",
    "....WWWWW....",
]

private func redPandaHead(_ c: inout Canvas, _ hx: Int, _ ht: Int, _ p: Pose) {
    let L = hx - 1, T = ht - 3
    var rows = redPandaFace
    if p.earsFlat {
        // ears back: just their white rims at the sides
        for r in 0...3 { rows[r] = "............." }
        rows[4] = ".WOOOOOOOOOW."
    }
    c.sprite(L - 1, T - 2, rows, ["O": .body, "W": .belly, "I": .inner, "N": .nose])
    // dark eyes set in the rust under the white brows, a white sparkle top-left
    let l = L + 2, r = L + 7, ey = ht + 2
    switch p.eyes {
    case .open, .wide:
        c.rect(l, ey, 2, 2, .eye); c.rect(r, ey, 2, 2, .eye); c.set(l, ey, .eyeHi); c.set(r, ey, .eyeHi)
    case .up:
        c.rect(l, ey - 1, 2, 2, .eye); c.rect(r, ey - 1, 2, 2, .eye); c.set(l, ey - 1, .eyeHi); c.set(r, ey - 1, .eyeHi)
    case .half, .closed:
        c.hline(l, l + 1, ey + 1, .eye); c.hline(r, r + 1, ey + 1, .eye)
    case .happy:                                            // ^ ^
        c.set(l - 1, ey + 1, .eye); c.hline(l, l + 1, ey, .eye); c.set(l + 2, ey + 1, .eye)
        c.set(r - 1, ey + 1, .eye); c.hline(r, r + 1, ey, .eye); c.set(r + 2, ey + 1, .eye)
    case .angry:
        c.hline(l, l + 1, ey + 1, .eye); c.hline(r, r + 1, ey + 1, .eye); c.set(l, ey, .eye); c.set(r + 1, ey, .eye)
    case .sad:
        c.hline(l, l + 1, ey + 1, .eye); c.hline(r, r + 1, ey + 1, .eye); c.set(l + 1, ey, .eye); c.set(r, ey, .eye)
    case .dizzy:
        for (dx, dy) in [(0, -1), (2, -1), (1, 0), (0, 1), (2, 1)] { c.set(l - 1 + dx, ey + dy, .eye); c.set(r - 1 + dx, ey + dy, .eye) }
    default:
        c.rect(l, ey, 2, 2, .eye); c.rect(r, ey, 2, 2, .eye); c.set(l, ey, .eyeHi); c.set(r, ey, .eyeHi)
    }
    // nothing under the nose day to day; a little open mouth or a tongue for happy moments
    let my = ht + 6
    switch p.mouth {
    case .closed: break                                   // just the nose, like the pictures
    case .open: c.hline(L + 4, L + 6, my, .mouth)
    case .tongue: c.set(L + 4, my, .mouth); c.set(L + 6, my, .mouth); c.set(L + 5, my + 1, .tongue)
    }
    if p.blush { c.set(L, ht + 4, .blush); c.set(L + 10, ht + 4, .blush) }
}

private func redPandaAnchors(_ hx: Int, _ ht: Int) -> Anchors {
    Anchors(headX: hx + 4, headTop: ht - 1, headW: 11, eyes: [(hx + 1, ht + 2), (hx + 6, ht + 2)], profile: false, neck: (hx + 4, ht + 8), wideHead: true)
}

/// Asleep the way red pandas sleep in the cold: curled up, its big head down on the ringed tail that comes round the front,
/// the dark tip under its chin. O fur, W white, I ear insides, E lids, N nose, m a line on its fur, R rings, T the tail's tip.
private let redPandaAsleep = [
    "WW.........WW..............",
    "WIIW.....WIIW..............",
    "WIIWW...WWIIW...OOOOOO.....",
    ".WWOOOOOOOWW#.OOOOOOOOOO...",
    ".OOWWOOOWWOOmOOOOOOOOOOOO..",
    ".OOOOOOOOOOOmOOOOOOOOOOOOO.",
    ".OEEEOOOEEEOmOOOOOOOOOOOOO.",
    ".WOOOOWOOOOWmOOOOOOOOOOOOOO",
    ".WWOWWNWWOWWmOOOOOOOOOOOOOO",
    "..WWWWWWWWWmmmmmmmmOOOOOOOO",
    ".TTTRRROOORRROOORRRmOOOOOOO",
    ".TTTRRROOORRROOORRROmOOOOO.",
    "..TTRRROOORRROOORRROmOOOO..",
]

private func drawSleepingRedPanda(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let ox = cx - 13 + p.headDX, oy = c.h - 2 - (redPandaAsleep.count - 1)
    var art = redPandaAsleep
    if p.bob > 0 { for r in 2...4 { art[r] = String(art[r].prefix(13)) + String((r == 2 ? String(repeating: ".", count: 14) : String(redPandaAsleep[r - 1].dropFirst(13)))) } }      // breathing
    let lids: Col = [.closed, .half, .happy].contains(p.eyes) ? .eye : .body
    c.sprite(ox, oy, art, ["O": .body, "W": .belly, "I": .inner, "E": lids, "m": .seam, "#": .outline, "R": .mark2, "T": .accent, "N": .nose])
    if lids == .body {          // waking up: eyes open
        for ex in [ox + 3, ox + 8] { c.rect(ex, oy + 5, 2, 2, .eye); c.set(ex, oy + 5, .eyeHi) }
    }
    if p.blush { c.set(ox + 1, oy + 7, .blush); c.set(ox + 11, oy + 7, .blush) }
    return Anchors(headX: ox + 6, headTop: oy + 3, headW: 11, eyes: [(ox + 3, oy + 5), (ox + 8, oy + 5)], profile: false, neck: (ox + 6, oy + 11), wideHead: true)
}

// MARK: - Parrot

// A scarlet macaw facing right, copied cell for cell from the reference picture. O red, R bright red, D dark red,
// M plum, F pale face, W/c/T beak (white, cream, tan), G lower beak, Y/y yellow coverts, B/N/L blues, V the green
// feather, S legs, K lines. Rows 0-9 are the head (it nods as one piece), the body hangs under it.
private let macawHead = [
    "........RO.....",
    ".....DROOOO....",
    "....DROOOOOD...",
    "....RROFFOOD...",
    "....ROFFFFOTT..",
    "....DOFFFFcWWT.",
    "....MOFFFFOWWW.",
    "....DRRFFDGcWW.",
    "....DODDDDGGGc.",
    "...DOOODDGGG...",
]

private let macawCap = [
    "......CCCC...",
    "....CCCCCCC..",
    "..CCCCCCCCCC.",
    ".CCCCCCCCCCC.",
    ".CCWWWWWWWWWW",
    "WWW..........",
    "WWW..........",
]

/// Rows 10-16: the body with its wing folded along the side.
private let macawBody = [
    "..DOOBBVDMN....",
    "..yYOYBVDDDN...",
    "..yYYYYBDODB...",
    "..yYBYBBRORB...",
    "..yBLBLROORB...",
    ".LNLLNBRRRB....",
    "LLNLLDRRRK.....",
]

/// The same rows with the near wing lifted off the side.
private let macawBodyBare = [
    "..DOORRODMN....",
    "..DOOORODDDN...",
    "..DDOORRDODB...",
    "..DDOOORRORB...",
    "..DDDOROORRB...",
    "..DDDDDRRRB....",
    "...DDDRRRK.....",
]

/// Rows 17-27: the long tail hanging straight down, as in the picture (flying, held up).
private let macawTailHanging = [
    "..KSDDDK.......",
    "...SDDS........",
    "..BDDDS........",
    "..BDDDB........",
    ".BBRDDB........",
    ".LBRDK.........",
    "..RRD..........",
    "..ROD..........",
    "..ROD..........",
    "..ROD..........",
    "..DR...........",
]

/// Standing or sitting: the tail laid back along the ground (from 10 cells left of the body, its last 4 rows).
private let macawTailGround = [
    "........BBBDDD",
    ".....BBLRRRDDD",
    "..BBLRROOODD..",
    "LLRRROOODD....",
]

/// The near wing raised (from 2 cells left of the body, rows 1-9): red shoulder, yellow coverts, blue flight feathers.
private let macawWingUp = [
    "L.......",
    "LB......",
    "LBN.....",
    ".LBN....",
    ".LBBY...",
    "..LBYY..",
    "..LBYYO.",
    "...BYYOO",
    "....YOOO",
]

private let macawMap: [Character: Col] = ["O": .body, "D": .bodyShade, "R": .mark, "M": .markShade, "F": .belly, "G": .beakDark,
    "W": .beak, "c": .nose, "T": .inner, "B": .wing, "N": .wingDark, "L": .speculum, "Y": .accent, "y": .mark2,
    "V": .ring, "S": .feet, "K": .outline]

/// What the parrot wears round its neck, awake and asleep: round its throat in a curve, clear of its wing, with whatever
/// hangs from it on its chest right under its beak. `hx`, `hy`: the top left of its head's picture, which is drawn over
/// this afterwards. Each has a line of its own to stand out from all those feathers.
private func drawParrotNeck(_ c: inout Canvas, _ n: Neckwear, _ hx: Int, _ hy: Int) {
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        pinOn(&c, hx + 2, hy + 9, ["CC.......C", ".CCCCCCCCC"], ["C": k.strap])
        pinOn(&c, hx + 10 - k.small[0].count / 2, hy + 11, k.small, k.map, strap: k.strap)
    case .scarf:
        pinOn(&c, hx + 2, hy + 9, ["RR.......R", "RRRRRRRRRR", ".DRRRRRRRD"], ["R": .scarf, "D": .berryDark])
        pinOn(&c, hx + 8, hy + 11, ["RRR", "SSS", "RRR", "SSS"], ["R": .scarf, "S": .scarfStripe], strap: .scarf)
    case .bowtie:
        pinOn(&c, hx + 5, hy + 10, ["XX...XX", "XXXDXXX", "XX...XX"], bowMap)
    case .bell:
        pinOn(&c, hx + 2, hy + 9, ["CC.......C", ".CCCCCCCCC"], ["C": .collar])
        pinOn(&c, hx + 8, hy + 11, Array(sideBell.dropLast()), bellMap, strap: .collar)
    case .bandana:
        pinOn(&c, hx + 2, hy + 9, ["BB.......B", ".BBBBBBBBB", "...BBBWBBB", "....BBBBB.", "......BB.."], ["B": .bandana, "W": .white])
    }
}

private func drawParrot(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let st = p.stance
    let sitting = st == .sit || st == .lie || st == .curl
    let airborne = st == .fly || st == .held || st == .umbrella || st == .leap
    let ox = cx - 8
    // the body's bottom row: on its feet, sat on the ground, or in the air with the tail hanging down to the ground row
    let bottom = (sitting ? g : (airborne ? g - 11 : g - 3)) + (st == .squash ? 1 : 0)
    let oy = bottom - 16 + p.bob

    if airborne {
        c.sprite(ox, oy + 17, macawTailHanging, macawMap)
    } else {
        c.sprite(ox - 10, g - 3, macawTailGround, macawMap)
        if !sitting {
            let step = st == .walk ? (sin(p.phase) > 0 ? 1 : 0) : 0
            for (i, fx) in [ox + 5, ox + 8].enumerated() where !(i == 1 && p.foot > 0) {
                let lift = i == step && st == .walk ? 1 : 0
                c.rect(fx + 1, g - 2, 1, 2 - lift, .feet); c.hline(fx, fx + 2, g - lift, .feet)
            }
        }
    }
    let wingUp = p.arm == .raised
    c.sprite(ox, oy + 10, wingUp ? macawBodyBare : macawBody, macawMap)
    let bare = c

    if p.prop == .laptop { drawLaptop(&c, lx: cx + 9, g: g) }
    if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 9, g: g) }
    if p.prop == .calendar { drawCalendar(&c, x: cx + 9, y: oy + 10) }
    if p.prop == .book { drawBook(&c, x: cx + 3, y: c.h - 7, turn: p.turn) }
    if p.prop == .glass { drawGlass(&c, x: cx + 9, y: oy + 11) }

    let held = c

    // the head: nods and pecks move it a few cells, its bottom rows drawn along the way so the neck stays joined
    var dx = max(-2, min(3, p.headDX)), dy = max(-3, min(3, p.headDY))
    if st == .eat { dx = 2; dy = 3 }
    let n = max(abs(dx), abs(dy)), neck = Array(macawHead.suffix(3))
    for k in 0..<n {
        let sx = Int((Double(dx * k) / Double(n)).rounded()), sy = Int((Double(dy * k) / Double(n)).rounded())
        c.sprite(ox + sx, oy + 7 + sy, neck, macawMap)
    }
    // under a hat its little crest tuft is tucked away, so the hat sits down on its crown instead of perching on the tuft
    if p.outfit.neck != .none {
        drawParrotNeck(&c, p.outfit.neck, ox + dx, oy + dy)
        for i in c.px.indices where held.px[i] != bare.px[i] { c.px[i] = held.px[i] }      // what it's holding or reading stays in front
    }
    let tucked = p.outfit.hat != .none && p.outfit.hat != .bow && p.outfit.hat != .flower && !p.nightcap
    c.sprite(ox + dx, oy + dy, tucked ? [String(repeating: ".", count: macawHead[0].count)] + Array(macawHead.dropFirst()) : macawHead, macawMap)
    let hx = ox + dx, hy = oy + dy
    profileEye(&c, p.eyes, hx + 8, hy + 5)
    if p.mouth != .closed {
        c.hline(hx + 10, hx + 12, hy + 8, .mouth)                     // the lower beak drops open
        c.hline(hx + 10, hx + 12, hy + 9, .beakDark); c.hline(hx + 10, hx + 11, hy + 10, .beakDark)
    }
    if p.blush { c.hline(hx + 7, hx + 8, hy + 7, .blush) }
    if p.phones {
        // headphones fitted to its head: the pad over its ear behind the eye, the band up round the back of its crown
        if p.outfit.hat == .none || p.nightcap {
            for (x, y) in [(4, 3), (4, 2), (5, 1), (6, 0), (7, 0), (8, -1), (9, -1), (10, 0)] { c.set(hx + x, hy + y, .phones) }
        }
        c.rect(hx + 4, hy + 4, 2, 3, .phonesPad)
        c.set(hx + 3, hy + 5, .phones)
    }
    if p.nightcap {
        // its own nightcap, pulled down over its crown to its brow, the tip flopping down behind its head
        c.sprite(hx, hy - 2, macawCap, ["C": .cap, "W": .capTrim])
    }

    // a foot up: held out in front of its tummy, toes curled, or reaching up to scratch the side of its head
    if p.foot == 1 {
        c.thick(ox + 9, oy + 16, ox + 11, oy + 14, 1, .feet); c.hline(ox + 11, ox + 13, oy + 13, .feet); c.set(ox + 13, oy + 14, .feet)
    } else if p.foot == 2 {
        // its knee out in front, the toes up against its cheek below the beak
        c.polyline([(ox + 10, oy + 16), (ox + 14, oy + 15), (ox + 14, oy + 13), (hx + 11, hy + 11)], 1, .feet)
        c.hline(hx + 9, hx + 11, hy + 10, .feet); c.set(hx + 9, hy + 9, .feet); c.set(hx + 11, hy + 9, .feet)
    }

    switch p.arm {
    case .raised:
        c.sprite(ox - 2, oy + 1, macawWingUp, macawMap)
    case .forward, .tap, .hold, .scoop, .toMouth:
        // reaching forward (typing, holding): the wing stretches out in front, blue tips last
        let tip = p.prop == .laptop ? (cx + 10, g - (p.arm == .tap ? 2 : 3)) : (ox + 12, oy + 14)
        c.thick(ox + 5, oy + 11, tip.0 - 1, tip.1, 2, .wing)
        c.hline(tip.0 - 1, tip.0 + 1, tip.1 + 1, .wingDark)
    default:
        break
    }
    return Anchors(headX: hx + 8, headTop: hy, headW: 8, eyes: [(hx + 8, hy + 5)], profile: true, neck: (hx + 7, hy + 10))
}

// MARK: - Shark

/// A little shark facing right, leaping with its mouth open in a big happy gape, copied cell for cell from the reference
/// picture: its dorsal fin swept back, the cream face plate with a row of teeth top and bottom, the tail behind.
/// B blue, D deep blue, W cream, R inside its mouth, O tongue, P peachy belly, K lines.
private let sharkArt = [
    "......................BBBBBB..",
    "....................BBBBBBBB..",
    "..................BBBBBBWWWW..",
    "................BBBBBBWWWWWWW.",
    "........BBBBBB.BBBBBBWWWWWWWW.",
    "......BBBBBBBKBBKWKBWWKKKKKKW.",
    "......DBBBBBKBBBKKKWWKWWWWWKW.",
    ".......DDDBBKBBBKKKWKWRWRRWKW.",
    "........DDDKBBBBBBWKRWRRRRRKW.",
    ".........DKBBBBBBWWKRRRRRRKWW.",
    "..B......DKBBBBBBWKRRRRRRRKW..",
    "..DD......BBBBBBWWKOROOORKKW..",
    "...DD....KBBBBBBWWKWOWOWOKWW..",
    "...DDD..DDBBBBBBBWWKWWOWWKW...",
    "....DDKDDDDBBBBBBWWWKKWWKWW...",
    "....DDDDDDDKDDDBBWWWWWKKWW....",
    ".....DDDDDKDDDDDKWWWWWWWWW....",
    ".....DKDDDKDDDDDKPWWWWWPWK....",
    "....KDKKPPKDDDDDKPWWWWPPKK....",
    "....DD.KPPKDDDDKPPPPPPPKDDD...",
    "...DD....KKDDDDKPPPPPPKKDDK...",
    "...D......DDDDKPPPPPP..KKDD...",
    "..........DD.............KK...",
]

/// The same with its mouth shut in a smile (asleep, or chewing).
private let sharkArtShut = [
    "......................BBBBBB..",
    "....................BBBBBBBB..",
    "..................BBBBBBWWWW..",
    "................BBBBBBWWWWWWW.",
    "........BBBBBB.BBBBBBWWWWWWWW.",
    "......BBBBBBBKBBKWKBWWWWWWWWW.",
    "......DBBBBBKBBBKKKWWWWWWWWWW.",
    ".......DDDBBKBBBKKKWWWWWWWWWW.",
    "........DDDKBBBBBBWWWWWWWWWWW.",
    ".........DKBBBBBBWWKWWWWWWKWW.",
    "..B......DKBBBBBBWWWKKKKKKWW..",
    "..DD......BBBBBBWWWWWWWWWWWW..",
    "...DD....KBBBBBBWWWWWWWWWWWW..",
    "...DDD..DDBBBBBBBWWWWWWWWWW...",
    "....DDKDDDDBBBBBBWWWWWWWWWW...",
    "....DDDDDDDKDDDBBWWWWWWWWW....",
    ".....DDDDDKDDDDDKWWWWWWWWW....",
    ".....DKDDDKDDDDDKPWWWWWPWK....",
    "....KDKKPPKDDDDDKPWWWWPPKK....",
    "....DD.KPPKDDDDKPPPPPPPKDDD...",
    "...DD....KKDDDDKPPPPPPKKDDK...",
    "...D......DDDDKPPPPPP..KKDD...",
    "..........DD.............KK...",
]

/// Swimming (gravity off), seen from above like a real shark in the water, heading right: a pointed snout with an eye
/// either side, big pectoral fins swept back, little pelvic fins, a long tapering tail ending in a slim crescent, and the
/// dark ridge of its back with its dorsal fin. Lit from above: its upper side and leading fin edges light, its lower
/// side and trailing edges in shade, so it looks round. D shade, L light, E eyes.
private let sharkTopArt = [
    "...............DL....................",
    "................DBBL.................",
    ".................DBBBBL..............",
    "...................DBBBBBL...........",
    "D....................DBBBBBBL........",
    "D...........DB......LLLLLLLLLLLL.....",
    "DD...........BB.LLLLBBBBBBBBBBBBLE...",
    ".BD........LLLLLBBBBBBBBBBBBBBBBBBL..",
    ".BBLLLLLLLLBBBBBBBBDDDDDDBBBBBLLLLLL.",
    ".DDDDDDDDDDDDDDDDDDDDDDDDDDDBBBBBBBBB",
    ".BBDDDDDDDDBBBBBBBBBBBBBBBBBBBBBBBBD.",
    ".BD........DDDDDBBBBBBBBBBBBBBBBBBD..",
    "DD...........BB.DDDDDDDDDDDDDDDDDE...",
    "D...........DB......DDDDDDDDDDDD.....",
    "D....................DBBBBBBB........",
    "...................DBBBBBB...........",
    ".................DBBBBB..............",
    "................DBBB.................",
    "...............DB....................",
]

// where things are on the swimming shark (art coordinates): the line down its middle, its head, its eyes either side
// and its neck just behind the head; its body is `topH` either side of the middle there
private let topCY = 9, topHead = 29, topEyeX = 33, topEyeOff = 3, topNeck = 24, topH = 4

private func drawSharkTop(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    // drawn level first, then turned to point the way it's swimming (nose up when it swims up the screen)
    var f = Canvas(c.w, c.h)
    let ox = cx - 18, oy = c.h - 2 - 28 + p.bob
    let px = ox + 18, py = oy + topCY                 // the middle of its body, what it turns about
    // it swims the way real sharks do (measured from above, in body lengths): the head barely moves (about 0.03), the
    // sideways sweep grows mostly behind the middle of its body to about 0.18 at the tail, and about one wave fits along
    // it, running from nose to tail, in slow steady strokes with no glide
    func dy(_ x: Int) -> Int {
        let s = Double(36 - x) / 36, a = 0.8 + 4.8 * pow(s, 2.2)
        return Int((a * sin(p.phase - 2 * Double.pi * s)).rounded())
    }
    func put(_ x: Int, _ y: Int, _ col: Col) { f.set(ox + x, oy + y + dy(x), col) }
    // its fins are stiff: each one is carried along with the bit of body it grows from instead of bending
    func fin(_ x: Int, _ y: Int) -> Int? {
        if y <= topCY - topH - 1 || y >= topCY + topH + 1 { return x >= 15 ? 25 : nil }               // the pectoral fins
        if (12...14).contains(x) && abs(y - topCY) >= 3 { return 13 }                                  // the pelvic fins
        return nil
    }
    let map: [Character: Col] = ["B": .body, "D": .bodyShade, "F": .bodyShade, "L": .bodyLight, "E": .eye]
    for (y, row) in sharkTopArt.enumerated() {
        for (x, ch) in row.enumerated() {
            guard let col = map[ch] else { continue }
            if let root = fin(x, y) { f.set(ox + x, oy + y + dy(root), col) } else { put(x, y, col) }
        }
    }
    let eyeRows = [topCY - topEyeOff, topCY + topEyeOff]
    if [.closed, .half, .happy].contains(p.eyes) { for ey in eyeRows { put(topEyeX - 1, ey, .outline); put(topEyeX, ey, .outline) } }
    if p.blush { put(topEyeX - 2, eyeRows[0] + 1, .blush); put(topEyeX - 2, eyeRows[1] - 1, .blush) }
    sharkTopOutfit(p.outfit, put)
    if p.phones {
        // from above: the band across the top of its head, a pad on each side
        for y in (topCY - topH)...(topCY + topH) { put(topHead, y, .phones) }
        for x in (topHead - 1)...(topHead + 1) {
            for y in [topCY - topH - 2, topCY - topH - 1, topCY + topH + 1, topCY + topH + 2] { put(x, y, .phonesPad) }
        }
    }
    // turn it: each cell looks back to where it came from, so it stays crisp pixels with no holes
    let a = p.pitch, co = cos(a), si = sin(a)
    if abs(a) < 0.05 {
        for i in f.px.indices where f.px[i] != 0 { c.px[i] = f.px[i] }
    } else {
        for y in 0..<c.h {
            for x in 0..<c.w {
                let rx = Double(x - px), ry = Double(y - py)
                let sx = px + Int((rx * co - ry * si).rounded()), sy = py + Int((rx * si + ry * co).rounded())
                let v = f.get(sx, sy)
                if v != 0 { c.px[y * c.w + x] = v }
            }
        }
    }
    func turned(_ x: Int, _ y: Int) -> (Int, Int) {
        let rx = Double(ox + x - px), ry = Double(oy + y - py)
        return (px + Int((rx * co + ry * si).rounded()), py + Int((-rx * si + ry * co).rounded()))
    }
    let h = turned(topEyeX - 1, topCY - topH), e = turned(topEyeX, eyeRows[0]), n = turned(topNeck + 1, topCY)
    return Anchors(headX: h.0, headTop: h.1, headW: 9, eyes: [e], profile: true, neck: n)
}

/// What it's wearing, seen from above on its head and neck: hats as rings from the top, glasses across its eyes,
/// a collar round its middle.
private func sharkTopOutfit(_ o: Outfit, _ put: (Int, Int, Col) -> Void) {
    let cy = topCY, hx = topHead, ex = topEyeX, nx = topNeck, top = topCY - topH, bot = topCY + topH
    let eyes = [cy - topEyeOff, cy + topEyeOff]
    func disc(_ r: Int, _ cols: [Col]) {       // rings out from the middle of its head (cols: middle first)
        for y in -r...r {
            for x in -r...r {
                let d = Int((Double(x * x + y * y)).squareRoot().rounded())
                if d <= r { put(hx + x, cy + y, cols[min(cols.count - 1, d * cols.count / (r + 1))]) }
            }
        }
    }
    switch o.hat {
    case .none, .sunflower, .pinkCowboy, .blueBeret: break
    case .topHat: disc(3, [.hatBlack, .hatBand, .hatBlack])
    case .crown: disc(2, [.ruby, .gold, .gold])
    case .party: disc(2, [.star, .partyBlue, .partyPink])
    case .witch: disc(3, [.witch, .witchBand, .witch])
    case .cowboy: disc(3, [.cowboyDark, .cowboy, .cowboy])
    case .santa: disc(2, [.white, .hatBand, .white])
    case .beret: disc(3, [.berryDark, .berry, .berry])
    case .ballcap: disc(2, [.snowClothLight, .snowCloth, .snowCloth]); for y in -1...1 { put(hx + 3, cy + y, .snowClothDark); put(hx + 4, cy + y, .snowClothDark) }
    case .chef: disc(3, [.hemShade, .white, .white])
    case .straw: disc(3, [.bread, .heart, .bread])
    case .garland:
        for y in -2...2 { for x in -2...2 where max(abs(x), abs(y)) == 2 && abs(x) + abs(y) < 4 { put(hx + x, cy + y, [.leaf, .bowPink, .popYellow][(x + 2 * y + 9) % 3]) } }
    case .bow:
        for (i, row) in ["PP.", "PDP", ".D.", "PDP", "PP."].enumerated() {
            for (x, ch) in row.enumerated() where ch != "." { put(hx - 1 + x, cy - 2 + i, ch == "D" ? .bowDark : .bowPink) }
        }
    case .flower:
        for (dx, dy) in [(0, -1), (-1, 0), (1, 0), (0, 1)] { put(hx + dx, cy + dy, .petal) }
        put(hx, cy, .popYellow)
    }
    switch o.glasses {
    case .none, .gold, .violet, .threeD: break
    case .shades: for y in (top + 1)...(bot - 1) { put(ex + 1, y, eyes.contains(y) ? .lens : .frame) }; for y in eyes { put(ex, y, .lens) }
    case .hearts: for y in (top + 1)...(bot - 1) { put(ex + 1, y, .frame) }; for y in eyes { put(ex, y, .lensPink); put(ex + 1, y, .lensPink) }
    case .round: for y in (top + 1)...(bot - 1) { put(ex + 1, y, .frame) }; for y in eyes { put(ex, y - 1, .frame); put(ex, y + 1, .frame) }
    }
    switch o.neck {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        for y in top...bot { put(nx, y, .scarf); put(nx + 1, y, y % 2 == 0 ? .scarfStripe : .scarf) }
        for x in (nx - 4)...(nx - 1) { put(x, bot + 1, .scarf) }                    // the end trailing behind
    case .bowtie: for (x, y) in [(0, -1), (0, 1), (1, 0), (2, -1), (2, 1), (1, -1), (1, 1)] { put(nx + x, cy + y, .ruby) }
    case .bell, .locket, .tie, .medal, .sailor, .spiked:
        let k = o.neck.pendant
        for y in top...bot { put(nx + 1, y, k.strap) }; put(nx + 1, bot + 1, k.main); put(nx + 1, top - 1, k.main)
    case .bandana: for y in top...bot { put(nx, y, .bandana); put(nx + 1, y, .bandana) }; put(nx - 1, cy, .white)
    }
}

/// The shark sitting facing you, for studying: its book lies open on the floor right in front of it, the way the turtle
/// reads. Fin on top, a round blue head with gill marks, shiny eyes set wide, rosy cheeks, a tiny open chomp with its
/// tongue in a cream face, fins out to the sides, peachy belly.
private let sharkFront = [
    "..........B..........",
    ".........BBB.........",
    ".......BBBBBBB.......",
    ".....BBBBBBBBBBB.....",
    "....BBBBBBBBBBBBB....",
    "...BBBBBBBBBBBBBBB...",
    "...BBBBBBBBBBBBBBB...",
    "..BBBWKBBBBBBBWKBBB..",
    "..BDBKKBBBBBBBKKBDB..",
    "..BDBKKWWWWWWWKKBDB..",
    ".DBBWWWWKKKKKWWWWBBD.",
    "DDBWWWWKWRRRWKWWWWBDD",
    "DDBWWWWWKRORKWWWWWBDD",
    "D.BWWWWWWKKKWWWWWWB.D",
    "...BWWWWWWWWWWWWWB...",
    "...DBWWWWWWWWWWWBD...",
    "...DPPPPPPPPPPPPPD...",
    "...DDPPPPPPPPPPPDD...",
    "...DD.DDD...DDD.DD...",
]

/// The same with its mouth shut in a smile (dozed off over its book).
private let sharkFrontShut = [
    "..........B..........",
    ".........BBB.........",
    ".......BBBBBBB.......",
    ".....BBBBBBBBBBB.....",
    "....BBBBBBBBBBBBB....",
    "...BBBBBBBBBBBBBBB...",
    "...BBBBBBBBBBBBBBB...",
    "..BBBWKBBBBBBBWKBBB..",
    "..BDBKKBBBBBBBKKBDB..",
    "..BDBKKWWWWWWWKKBDB..",
    ".DBBWWWWWWWWWWWWWBBD.",
    "DDBWWWWKWWWWWKWWWWBDD",
    "DDBWWWWWKKKKKWWWWWBDD",
    "D.BWWWWWWWWWWWWWWWB.D",
    "...BWWWWWWWWWWWWWB...",
    "...DBWWWWWWWWWWWBD...",
    "...DPPPPPPPPPPPPPD...",
    "...DDPPPPPPPPPPPDD...",
    "...DD.DDD...DDD.DD...",
]

private func drawSharkFront(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let ox = cx - 10, oy = g - (sharkFront.count - 1)
    // behind its laptop its mouth is out of sight: just its smiling face shows over the lid
    let shut = (p.prop == .laptop && p.headDY != 99) || (p.mouth == .closed && [.closed, .half].contains(p.eyes))
    let map: [Character: Col] = ["B": .body, "D": .bodyShade, "W": .belly, "R": .mouth, "O": .tongue, "P": .mark, "K": .outline]
    c.sprite(ox, oy, shut ? sharkFrontShut : sharkFront, map)
    // a tall dorsal fin on top (a hat sits in its place)
    if p.outfit.hat == .none && !p.nightcap && p.headDY != 99 { c.sprite(ox + 7, oy - 3, ["...B...", "..BBD..", "..BBD..", ".BBBDD.", ".BBBBD."], ["B": .body, "D": .bodyShade]) }
    let eyes = [(ox + 5, oy + 7), (ox + 14, oy + 7)]
    for (ex, ey) in eyes {
        switch p.eyes {
        case .closed, .half:                                              // sleepy, curved down
            c.rect(ex, ey, 2, 3, .body); c.set(ex - 1, ey + 1, .outline); c.hline(ex, ex + 1, ey + 2, .outline); c.set(ex + 2, ey + 1, .outline)
        case .happy:                                                      // ^ ^
            c.rect(ex, ey, 2, 3, .body); c.set(ex - 1, ey + 2, .outline); c.hline(ex, ex + 1, ey + 1, .outline); c.set(ex + 2, ey + 2, .outline)
        case .angry, .sad, .dizzy:
            c.set(ex, ey, .outline)                                       // no shine
        default:
            break
        }
    }
    c.hline(ox + 4, ox + 5, oy + 10, .blush); c.hline(ox + 15, ox + 16, oy + 10, .blush)   // rosy cheeks
    sharkFrontOutfit(&c, p, ox: ox, oy: oy)
    if p.phones {
        // the band hugging its round head, the cups over the sides level with its eyes
        if p.outfit.hat == .none || p.nightcap {
            for (x, y) in [(2, 4), (3, 3), (4, 2), (5, 1), (6, 1), (14, 1), (15, 1), (16, 2), (17, 3), (18, 4)] { c.set(ox + x, oy + y, .phones) }
            c.hline(ox + 7, ox + 13, oy, .phones)
        }
        c.rect(ox + 1, oy + 5, 2, 4, .phonesPad); c.rect(ox + 18, oy + 5, 2, 4, .phonesPad)
    }
    // (headDY 99: just its face, for the pet picker)
    if p.headDY == 99 { return Anchors(headX: cx, headTop: oy + 2, headW: 13, eyes: eyes, profile: false, neck: (cx, oy + 16)) }
    if p.prop == .laptop {
        // typing, like the turtle: the laptop in front of it, the back of its screen towards you; its face peeks over
        // the lid and its fins rest on the keyboard either side, tapping away
        let tap = p.arm == .tap
        drawLaptopFront(&c, cx: cx, bottom: g)
        let up = Int(p.phase * 10) % 2 == 0
        let fin: [Character: Col] = ["B": .body, "D": .bodyShade]
        c.sprite(ox, g - 4 - (tap && up ? 1 : 0), [".BB", "BBB", "DBB"], fin)
        c.sprite(ox + 18, g - 4 - (tap && !up ? 1 : 0), ["BB.", "BBB", "BBD"], fin)
    } else {
        // the big book open on the floor right in front of it; a fin reaches over to turn the page
        drawBook(&c, x: cx - 8, y: g - 5, turn: p.turn)
        if p.turn >= 0 && p.turn < 0.7 {
            let a = Double.pi * min(1, p.turn), tx = cx + Int((7 * cos(a)).rounded()), ty = g - 3 - Int((6 * sin(a)).rounded())
            c.thick(ox + 18, oy + 13, tx, ty, 2, .body)
        }
    }
    return Anchors(headX: cx, headTop: oy + 2, headW: 13, eyes: eyes, profile: false, neck: (cx, oy + 16))
}

/// Glasses and hats made for the shark facing you (`drawPet` then leaves them off): the glasses sit right over its
/// wide-set eyes with a bridge between, the hat sits snug on its crown in place of the tip of its fin.
private func sharkFrontOutfit(_ c: inout Canvas, _ p: Pose, ox: Int, oy: Int) {
    let o = p.outfit
    func put(_ x: Int, _ y: Int, _ col: Col) { c.set(ox + x, oy + y, col) }
    func mirror(_ x: Int) -> Int { 20 - x }
    switch o.glasses {
    case .none: break
    case .shades:
        // two dark rounded lenses with a glint, a bar across the top
        for x in 3...17 { put(x, 6, .frame) }
        for x0 in [4, 13] {
            for y in 7...8 { for x in x0..<(x0 + 4) { put(x, y, .lens) } }
            for x in (x0 + 1)..<(x0 + 3) { put(x, 9, .lens) }
            put(x0 + 1, 7, .white)
        }
    case .hearts:
        for (x, y) in [(3, 6), (4, 6), (6, 6), (7, 6), (3, 7), (4, 7), (5, 7), (6, 7), (7, 7), (4, 8), (5, 8), (6, 8), (5, 9)] {
            put(x, y, .lensPink); put(mirror(x), y, .lensPink)
        }
        put(4, 6, .white); put(mirror(7), 6, .white)
        for x in 8...12 { put(x, 7, .frame) }
    case .round:
        // big round lenses held flat in front of its face, frosted glass filling them, sat up on its head clear of its
        // mouth; a bridge straight across between them and the arms going back at the sides. Its eyes show through,
        // a little higher than without them, with a gap all round so they never run into the frame.
        for y in 3...9 {
            for x in 2...9 where !((x <= 3 || x >= 8) && (y <= 4 || y >= 8)) && !((x == 2 || x == 9) && (y == 3 || y == 4 || y == 8 || y == 9)) {
                put(x, y, .glass); put(mirror(x), y, .glass)
            }
        }
        for (x, y) in [(4, 3), (5, 3), (6, 3), (7, 3), (3, 4), (8, 4), (2, 5), (9, 5), (2, 6), (9, 6), (2, 7), (9, 7),
                       (3, 8), (8, 8), (4, 9), (5, 9), (6, 9), (7, 9), (1, 5)] {
            put(x, y, .frame); put(mirror(x), y, .frame)
        }
        put(10, 5, .frame)                                                // the bridge
        switch p.eyes {
        case .closed, .half: for (x, y) in [(4, 6), (5, 7), (6, 7), (7, 6)] { put(x, y, .outline); put(mirror(x), y, .outline) }
        case .happy: for (x, y) in [(4, 7), (5, 6), (6, 6), (7, 7)] { put(x, y, .outline); put(mirror(x), y, .outline) }
        default:
            for y in 5...7 { for x in [5, 6] { put(x, y, .outline); put(mirror(x), y, .outline) } }
            if ![.angry, .sad, .dizzy].contains(p.eyes) { put(5, 5, .white); put(14, 5, .white) }
        }
    case .gold, .violet, .threeD: break
    }
    if o.hat != .none && !p.nightcap { sharkHat(&c, o.hat, x: ox + 10, bottom: oy + 2, facing: true) }
}

/// Asleep, drawn exactly after the user's picture: lying flat out on the floor, its tail resting low on the left,
/// a big rounded back rising to its dorsal fin, its front fin swept back along its side, its white belly along the
/// floor, gill marks and a little mouth at its snout. B body, W belly, K lines.
private let sharkSleeping = [
    ".......................BBB................",
    "......................BBBBB...............",
    ".....................BBBBBBBB.............",
    ".....................BBBBBBBBB............",
    "....................BBBBBBBBBBB...........",
    "..................BBBBBBBBBBBBBB..........",
    "...............BBBBBBBBBBBBBBBBBBBB.......",
    ".BBBBB.......BBBBBBBBBBBBBBBBBBBBBBBBB....",
    ".BBBBBBB....BBBBBBBBBBBBBBBBBBBBBBBBBBBB..",
    ".BBBBBBBBBKBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB.",
    ".BBBBBBBBKBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB.",
    ".BBBBBBBKBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
    ".BBBBBBKBBBBBBBBBBBBBBBBBKBBBBBBBBBBBBBBBB",
    ".BBBBBKBBBBBBBBBBBBBBBBKKBBBBBBBBBBBBBBBBB",
    ".BBBBKBBBBBBBBBBBBBBBKKBBBBBBBBBBBBBBBBBBB",
    "BBBBBKBBBBBBBBBBBBBBKBBBBBBBBBBBBBBBBBWWWW",
    "BBBBBKWWWWWWWWWWWWWKBBBBBBBBBKBKBBWWWWWWKK",
    "BBBBBKWWWWWWWWWWWWWKBBBBBBBBBKBKWWWWWWWWK.",
]

/// The sleeping shark's own nightcap, sat on the slope of its head (C cap, W white).
let sharkSleepingCap = [
    ".....CCCC......",
    "...CCCCCCCC....",
    "..CCCCCCCCCCCC.",
    ".CCCCCCCCCCCCCC",
    "WWWWWWCCCC...WW",
    "......WWWW...WW",
]

/// The shark fast asleep: its eye a sleepy little dash, popping open when something wakes it.
private func drawSleepingShark(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let ox = cx - 21, oy = g - (sharkSleeping.count - 1)
    c.sprite(ox, oy, sharkSleeping, ["B": .body, "W": .belly, "K": .outline])
    if p.eyes == .wide {
        c.rect(ox + 35, oy + 13, 2, 2, .outline); c.set(ox + 35, oy + 13, .belly)       // its eye pops open
    } else {
        for (x, y) in [(34, 13), (35, 14), (36, 14), (37, 13)] { c.set(ox + x, oy + y, .outline) }   // shut, a sleepy curve
    }
    if p.nightcap {
        // its nightcap pulled on over its head, the tip flopping down in front of its nose
        c.sprite(ox + 31, oy + 2, sharkSleepingCap, ["C": .cap, "W": .capTrim])
    }
    if p.outfit.hat != .none && !p.nightcap { sharkHat(&c, p.outfit.hat, x: ox + 35, bottom: oy + 6) }
    let o = p.outfit
    // glasses over its shut eye, the arm running back along its head
    switch o.glasses {
    case .none, .gold, .violet, .threeD: break
    case .shades:
        for y in 12...14 { for x in 34...37 where !(y == 14 && (x == 34 || x == 37)) { c.set(ox + x, oy + y, .lens) } }
        c.set(ox + 35, oy + 12, .white)
        c.hline(ox + 30, ox + 33, oy + 12, .frame)
    case .hearts:
        for (x, y) in [(34, 12), (35, 12), (37, 12), (38, 12), (34, 13), (35, 13), (36, 13), (37, 13), (38, 13), (35, 14), (36, 14), (37, 14), (36, 15)] {
            c.set(ox + x, oy + y, .lensPink)
        }
        c.set(ox + 35, oy + 12, .white)
        c.hline(ox + 30, ox + 33, oy + 12, .frame)
    case .round:
        // seen side on, like glasses on a face in profile: the lens an upright oval just in front of its eye, with a
        // glint, and the arm running back along its head over its eye
        for (x, y) in [(38, 11), (39, 11), (37, 12), (40, 12), (37, 13), (40, 13), (37, 14), (40, 14), (38, 15), (39, 15)] {
            c.set(ox + x, oy + y, .frame)
        }
        c.set(ox + 38, oy + 12, .glass)
        for x in 30...36 { c.set(ox + x, oy + (x > 32 ? 12 : 11), .frame) }
    }
    // its collar wraps round it behind its head, the bow tie, bell or bandana knot low down at its throat
    if o.neck != .none && o.neck != .bowtie {
        let grid = sharkSleeping.map { Array($0) }
        let wide = o.neck == .scarf ? 3 : 2
        for y in 0..<16 {
            for x in 31..<(31 + wide) where grid[y][x] != "." {
                let col: Col
                switch o.neck {
                case .scarf: col = y % 3 == 0 ? .scarfStripe : .scarf
                case .bandana: col = y % 3 == 1 ? .white : .hatBand
                default: col = x == 31 ? o.neck.pendant.strap : o.neck.pendant.shade
                }
                c.set(ox + x, oy + y, col)
            }
        }
    }
    let knot: ([String], [Character: Col], Int, Int)?
    switch o.neck {
    case .bowtie: knot = (["RR.RR", "RRKRR", "RR.RR"], ["R": .ruby, "K": .outline], 30, 11)
    case .bell: knot = ([".G.", "GWG", "GGG", ".K."], ["G": .gold, "W": .white, "K": .outline], 31, 12)
    case .bandana: knot = (["BBBB", "BWB.", "BB.."], ["B": .hatBand, "W": .white], 28, 13)
    case .scarf: knot = (["SSS", "SWS", "S.S"], ["S": .scarf, "W": .scarfStripe], 28, 14)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = o.neck.pendant
        pinOn(&c, ox + 32 - k.small[0].count / 2, oy + 13, k.small, k.map, strap: k.strap); knot = nil
    default: knot = nil
    }
    if let (rows, map, kx, ky) = knot { c.sprite(ox + kx, oy + ky, rows, map) }
    return Anchors(headX: ox + 34, headTop: oy + 7, headW: 8, eyes: [(ox + 35, oy + 14)], profile: true, neck: (ox + 30, oy + 10))
}

/// Lying asleep on the floor (drawn with `drawSleepingShark`).
private func sharkSleeps(_ p: Pose) -> Bool {
    (p.asleep || (p.nightcap && p.eyes == .closed)) && ![.fly, .held, .umbrella, .leap, .walk].contains(p.stance)
}

private func drawShark(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let st = p.stance
    if st == .fly || st == .leap { return drawSharkTop(&c, p, cx: cx) }      // swimming about: seen from above
    let airborne = [.fly, .held, .umbrella, .leap].contains(st)
    if (p.prop == .book || p.prop == .laptop) && !airborne { return drawSharkFront(&c, p, cx: cx) }   // studying or typing: sat facing you
    if sharkSleeps(p) { return drawSleepingShark(&c, p, cx: cx) }
    let ox = cx - 15
    let oy = g - (sharkArt.count - 1) + p.bob - (airborne ? 3 : 0) + (st == .squash ? 1 : 0)
    // always grinning, mouth wide open, except when it's asleep, chomping (eyes squeezed shut) or chewing
    // crawling, it snaps its jaws shut every few strides; it chomps along with its mouth when chattering or cross
    let snap = st == .walk && sin(p.phase * 0.25) > 0.85
    let shut = snap || (p.mouth == .closed && ([.closed, .half].contains(p.eyes) || st == .eat || p.chomp))
    // swimming and flopping: the tail swishes and the whole body tips nose up and nose down
    var tilt = 0.0, tailDY = 0
    switch st {
    case .walk:                                     // out of the water (gravity on): crawls along on its belly, see crawl below
        break
    case .fly, .leap:                               // swimming: a steady stroke of the tail
        let s = sin(p.phase * 0.5)
        tailDY = Int((s * 1.4).rounded()); tilt = s * 0.06
    case .held, .umbrella:                          // held up: a wriggle
        tilt = sin(p.phase * 1.6) * 0.3
    case .eat:
        tilt = -0.2                                 // nose down to its snack
    case .sit, .stand:
        tailDY = Int((sin(p.tail) * 1.2).rounded())  // sat about, its tail sways lazily up and down
    default:
        break
    }
    if p.arm == .raised && ![.walk, .fly, .leap].contains(st) { tailDY = -2 }        // a flick of the tail
    if st == .umbrella { p.drawFloat(&c, ux: cx + 2, top: oy - 10, handleTo: (cx + 2, oy + 6)) }   // the handle tucked behind it
    // crawling like a real shark out of water, in four clean beats: its tail (moved as one piece, so no pixels tear) sweeps
    // side to side, swinging towards you and away so it looks shorter, and up and down; the body slides forward on its belly
    let crawl = st == .walk
    let beat = Int(floor(p.phase / (Double.pi / 2))) & 3
    let tailBeat = [(0, 0), (1, -1), (0, 0), (1, 1)][beat], surge = crawl ? [0, 0, 1, 1][beat] : 0
    func at(_ x: Int, _ y: Int) -> (Int, Int) {
        if crawl { return x < 10 ? (ox + x + surge + tailBeat.0, oy + y + tailBeat.1) : (ox + x + surge, oy + y) }
        return (ox + x, oy + y - Int((tilt * Double(x - 15)).rounded()) + (x < 10 ? tailDY : 0))
    }
    let map: [Character: Col] = ["B": .body, "D": .bodyShade, "W": .belly, "R": .mouth, "O": .tongue, "P": .mark, "K": .outline]
    for tail in [true, false] {                                     // the tail first, so the body covers the seam
        for (y, row) in (shut ? sharkArtShut : sharkArt).enumerated() {
            for (x, ch) in row.enumerated() where (x < 10) == tail {
                guard let col = map[ch] else { continue }
                let q = at(x, y)
                c.set(q.0, q.1, col)
            }
        }
    }
    if p.prop == .laptop { drawLaptop(&c, lx: cx + 15, g: g) }
    if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 16, g: g) }
    if p.prop == .calendar { drawCalendar(&c, x: cx + 16, y: oy + 4) }
    if p.prop == .glass { drawGlass(&c, x: cx + 16, y: oy + 5) }

    // its eye: a dark square with a shine at the top, like the picture; a curve when shut or smiling
    let e = at(17, 6)
    func lid(_ cells: [(Int, Int)]) {
        for dy in -1...1 { for dx in -1...1 { c.set(e.0 + dx, e.1 + dy, .body) } }
        for (dx, dy) in cells { c.set(e.0 + dx, e.1 + dy, .outline) }
    }
    switch p.eyes {
    case .closed, .half: lid([(-1, -1), (-1, 0), (0, 1), (1, 0), (1, -1)])                   // sleepy, curved down
    case .happy: lid([(-1, 1), (-1, 0), (0, -1), (1, 0), (1, 1)])                          // ^
    case .angry:                                                          // narrowed, under a cross brow
        c.set(e.0 - 1, e.1 - 1, .body); c.set(e.0, e.1 - 1, .outline)
        for (dx, dy) in [(-2, -3), (-1, -3), (0, -2), (1, -2)] { c.set(e.0 + dx, e.1 + dy, .outline) }
    case .sad:                                                            // a worried brow, no shine
        c.set(e.0, e.1 - 1, .outline)
        for (dx, dy) in [(-2, -2), (-1, -3), (0, -3)] { c.set(e.0 + dx, e.1 + dy, .outline) }
    case .dizzy:                                                          // x
        lid([(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)])
    case .wide:                                                           // startled: the white of its eye round a tiny pupil
        for dy in -1...1 { for dx in -1...1 { c.set(e.0 + dx, e.1 + dy, .belly) } }
        c.set(e.0, e.1, .outline)
    default: break
    }
    if p.blush { let b = at(15, 9); c.hline(b.0, b.0 + 1, b.1, .blush) }
    if p.phones {
        // headphones: the cup behind its eye, the band arching up from it over the top of its head (not lying along it)
        if p.outfit.hat == .none || p.nightcap {
            for (x, y) in [(13, 3), (13, 2), (14, 1), (15, 1), (16, 1), (17, 2)] {
                let q = at(x, y); c.set(q.0, q.1, .phones)
            }
        }
        let pad = at(13, 4)
        c.rect(pad.0, pad.1, 2, 3, .phonesPad)
    }
    sharkSideOutfit(&c, p.outfit, shut ? sharkArtShut : sharkArt, at)
    if p.outfit.hat != .none && !p.nightcap { let h = at(22, 0); sharkHat(&c, p.outfit.hat, x: h.0, bottom: h.1) }
    // hats sit on top of its head, above its eye, well back from its nose
    let top = at(20, 2), neck = at(13, 10)
    return Anchors(headX: top.0, headTop: top.1, headW: 8, eyes: [e], profile: true, neck: neck)
}

/// Glasses and neckwear made for the shark's side view (`drawPet` then leaves them off): the glasses sit over its eye
/// with the arm running back along its head; a shark has no neck, so the collar wraps round it just under its jaw,
/// with the bow tie, bell or bandana knot at its throat.
private func sharkSideOutfit(_ c: inout Canvas, _ o: Outfit, _ art: [String], _ at: (Int, Int) -> (Int, Int)) {
    func put(_ x: Int, _ y: Int, _ col: Col) { let q = at(x, y); c.set(q.0, q.1, col) }
    let grid = art.map { Array($0) }
    func solid(_ x: Int, _ y: Int) -> Bool { y >= 0 && y < grid.count && x >= 0 && x < grid[y].count && grid[y][x] != "." }
    switch o.glasses {
    case .none, .gold, .violet, .threeD: break
    case .shades:
        // a bar across the top, a rounded dark lens with a glint, the arm running back
        for x in 11...20 { put(x, 5, .frame) }
        for y in 6...7 { for x in 15...19 { put(x, y, .lens) } }
        for x in 16...18 { put(x, 8, .lens) }
        put(16, 6, .white)
    case .hearts:
        for (x, y) in [(15, 5), (16, 5), (18, 5), (19, 5), (15, 6), (16, 6), (17, 6), (18, 6), (19, 6), (16, 7), (17, 7), (18, 7), (17, 8)] { put(x, y, .lensPink) }
        put(16, 5, .white); for x in 11...14 { put(x, 5, .frame) }
    case .round:
        // a big round frame with clear glass, its eye showing through
        for x in 16...18 { put(x, 3, .frame); put(x, 9, .frame) }
        for y in [4, 8] { put(15, y, .frame); put(19, y, .frame) }
        for y in 5...7 { put(14, y, .frame); put(20, y, .frame) }
        for y in 4...8 { for x in 15...19 where !((x == 15 || x == 19) && (y == 4 || y == 8)) { put(x, y, .page) } }
        for (x, y) in [(17, 5), (18, 5), (17, 6), (18, 6), (17, 7), (18, 7)] { put(x, y, .outline) }
        put(17, 5, .white)
        for x in 11...13 { put(x, 5, .frame) }
    }
    if o.neck == .none { return }
    // the collar hugs its throat just under its jaw, curving down round the front of it like a necklace
    let curve = [(15, 15), (16, 16), (17, 16), (18, 17), (19, 17), (20, 17), (21, 17), (22, 17), (23, 16), (24, 16), (25, 15)]
    func band(_ rows: Int, _ col: (Int, Int) -> Col) {
        for (x, y) in curve { for k in 0..<rows { put(x, y + k - (rows - 2), col(x, k)) } }
    }
    func stamp(_ rows: [String], _ x0: Int, _ y0: Int, _ map: [Character: Col]) {
        for (j, row) in rows.enumerated() { for (i, ch) in row.enumerated() { if let col = map[ch] { put(x0 + i, y0 + j, col) } } }
    }
    switch o.neck {
    case .scarf:
        // a chunky striped scarf wrapped round its throat, its end hanging down its front
        band(3) { x, k in k == 1 && x % 3 == 0 ? .scarfStripe : .scarf }
        stamp(["SS", "WW", "SS", "S.S"], 19, 19, ["S": .scarf, "W": .scarfStripe])
    case .bowtie:
        stamp(["RR.RR", "RRKRR", "RR.RR"], 18, 16, ["R": .ruby, "K": .outline])  // just the bow, at its throat
    case .bell:
        band(2) { _, k in k == 0 ? .collar : .hatBand }
        stamp([".G.", "GWG", "GGG", ".K."], 19, 19, ["G": .gold, "W": .white, "K": .outline])
    case .bandana:
        // red with white spots, so it shows up on its blue
        band(2) { x, k in k == 0 && x % 3 == 1 ? .white : .hatBand }
        stamp(["RRRRR", "RWRWR", ".RRR.", "..R.."], 18, 19, ["R": .hatBand, "W": .white])
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = o.neck.pendant, x0 = 20 - k.small[0].count / 2
        band(2) { _, i in i == 0 ? k.strap : k.shade }
        for (j, row) in k.small.enumerated() {                              // its own line first
            for (i, ch) in row.enumerated() where ch != "." {
                for (x, y) in [(x0 + i - 1, 19 + j), (x0 + i + 1, 19 + j), (x0 + i, 20 + j)] where solid(x, y) { put(x, y, .outline) }
            }
        }
        stamp(k.small, x0, 19, k.map)
    default: break
    }
}

/// A hat sat snug on the shark's head: centred on `x`, its bottom row on `bottom`, with the gap under its brim
/// filled in so it never floats over the slope of its head.
private func sharkHat(_ c: inout Canvas, _ hat: Hat, x: Int, bottom: Int, facing: Bool = false) {
    guard var (rows, map) = hatArt[hat] else { return }
    // side on it's the full-size hat too, pulled down over the top of its head so there's no gap where that slopes away
    if !facing && hat == .santa { rows = rows.map { String($0.reversed()) } }           // the tip flops backwards
    let w = rows.map { $0.count }.max() ?? 0, small = hat == .bow || hat == .flower
    let x0 = x - w / 2 + (facing || small ? 0 : 1), y0 = bottom - rows.count + (facing || small ? 1 : 2)
    if !facing && !small {
        for i in w..<(w + 6) { for y in 0..<(y0 + rows.count) { c.set(x0 + i, y, .clear) } }           // or beside it, over its nose
        for (i, ch) in rows[rows.count - 1].enumerated() where ch != "." {
            for y in 0..<(y0 + rows.count) { c.set(x0 + i, y, .clear) }                  // nothing of its head above the brim
            var y = y0 + rows.count
            while y < y0 + rows.count + 3 && c.get(x0 + i, y) == 0 { c.set(x0 + i, y, .body); y += 1 }
        }
    }
    c.sprite(x0, y0, rows, map)
}

// MARK: - Rat

/// A little white rat, drawn from sprite rows like the shark: side view facing right (the hanging one faces you).
/// B white fur, S the shaded underside, E the rim of its big round ears, I pink inside them, N its nose, P pink paws,
/// O its eye, R blush, K lines, C/c a nibble of cheese held up in both paws. Its long pink tail is drawn as a line.
private let ratStand = [
    "................KKK......",
    "...............KEEEK.....",
    "..............KEIIIEK....",
    "..............KEIIIEK....",
    "........BBB...KEIIEKB....",
    ".....BBBBBBBB.BKEEKBBB...",
    "...BBBBBBBBBBBBBKKBBBBB..",
    "..BBBBBBBBBBBBBBBBBBBBBB.",
    ".BBBBBBBBBBBBBBBBBBBOOBBB",
    ".BBBBBBBBBBBBBBBBBBBOOBBN",
    ".BBBBBBBBBBBBBBBBBRRBBBB.",
    ".BBBBBBBBBBBBBBBBBSSSS...",
    "..SSSSSSSSSSSSSSSS.......",
]
/// Standing under a hat: its ear laid back along its neck, the hat on the top of its head (h).
private let ratStandHat = [
    ".........................",
    ".........................",
    ".........................",
    ".........................",
    "........BBB...KKK........",
    ".....BBBBBBBBKEIIKBhBB...",
    "...BBBBBBBBBKEIIIEBBBBB..",
    "..BBBBBBBBBBBKEIEKBBBBBB.",
    ".BBBBBBBBBBBBBKKKBBBOOBBB",
    ".BBBBBBBBBBBBBBBBBBBOOBBN",
    ".BBBBBBBBBBBBBBBBBRRBBBB.",
    ".BBBBBBBBBBBBBBBBBSSSS...",
    "..SSSSSSSSSSSSSSSS.......",
]
private let ratSit = [
    "......KKK..........",
    ".....KEEEK.........",
    "....KEIIIEK........",
    "....KEIIIEK........",
    "....KEIIEKBBBB.....",
    ".....KEEKBBBBBBB...",
    "......KKBBBBBBBBB..",
    ".......BBBBBBBBBBB.",
    "......BBBBBBBOOBBBB",
    "......BBBBBBBOOBBBN",
    "......BBBBBBBBRRBB.",
    "......BBBBBBBBBSS..",
    ".....BBBBBBBBBPP...",
    ".....BBBBBBBBBPP...",
    "....BBBBBBBBBBB....",
    "....BBBBBBBBBBB....",
    "....BBBBBBBBBBB....",
    ".....SSSSSSSSS.....",
    "......PPP.PPP......",
]
private let ratRear = [
    ".....KKK.........",
    "....KEEEK..BBB...",
    "...KEIIIEKBBBBB..",
    "...KEIIIEBBBBBBB.",
    "...KEIIEKBBBOOBBN",
    "....KEEKBBBBOOBB.",
    ".....KKBBBBBBBB..",
    "......BBBBBBBB...",
    "......BBBBBBBBP..",
    "......BBBBBBBPP..",
    ".....BBBBBBBB....",
    ".....BBBBBBBB....",
    ".....BBBBBBBB....",
    "....BBBBBBBBB....",
    "....BBBBBBBBB....",
    "....BBBBBBBBB....",
    ".....SSSSSSS.....",
    ".....PPP..PPP....",
]
private let ratGroom = [
    "......KKK...........",
    ".....KEEEK..........",
    "....KEIIIEK.........",
    "....KEIIIEK.........",
    "....KEIIEKBBBB......",
    ".....KEEKBBBBBBB....",
    "......KKBBBBBBBBB...",
    ".......BBBBBBBBBBB..",
    "......BBBBBBBKKBBPP.",
    "......BBBBBBBBBBBPPN",
    "......BBBBBBBBBRBBB.",
    "......BBBBBBBBBBB...",
    ".....BBBBBBBBBBB....",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratGroom2 = [
    "......KKK...........",
    ".....KEEEK..........",
    "....KEIIIEK.........",
    "....KEIIIEK.........",
    "....KEIIEKBBBB......",
    ".....KEEKBBBBBBB....",
    "......KKBBBBBBBBB...",
    ".......BBBBBBBBBBB..",
    "......BBBBBBBKKBBBB.",
    "......BBBBBBBBBBBBBN",
    "......BBBBBBBBBRBPP.",
    "......BBBBBBBBBBBPP.",
    ".....BBBBBBBBBBB....",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratEat = [
    "......KKK...........",
    ".....KEEEK..........",
    "....KEIIIEK.........",
    "....KEIIIEK.........",
    "....KEIIEKBBBB......",
    ".....KEEKBBBBBBB....",
    "......KKBBBBBBBBB...",
    ".......BBBBBBBBBBB..",
    "......BBBBBBBOOBBBB.",
    "......BBBBBBBOOBBBN.",
    "......BBBBBBBBBBBB..",
    "......BBBBBBBBBBKCC.",
    ".....BBBBBBBBBBKPCc.",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratEat2 = [
    "......KKK...........",
    ".....KEEEK..........",
    "....KEIIIEK.........",
    "....KEIIIEK.........",
    "....KEIIEKBBBB......",
    ".....KEEKBBBBBBB....",
    "......KKBBBBBBBBB...",
    ".......BBBBBBBBBBB..",
    "......BBBBBBBOOBBBB.",
    "......BBBBBBBOOBBBN.",
    "......BBBBBBBBBBBCC.",
    "......BBBBBBBBBBKPc.",
    ".....BBBBBBBBBBBK...",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
/// Under a hat (h: the top of its head, where the hat sits) its ear lies back behind its head, out from under the brim.
private let ratSitHat = [
    "...................",
    "...................",
    "...................",
    "..........BhBB.....",
    "....KKK.BBBBBBB....",
    "...KEIIKBBBBBBBB...",
    "..KEIIIIEBBBBBBBB..",
    "...KEIEKBBBBBBBBBB.",
    "....KKKBBBBBBOOBBBB",
    "......BBBBBBBOOBBBN",
    "......BBBBBBBBRRBB.",
    "......BBBBBBBBBSS..",
    ".....BBBBBBBBBPP...",
    ".....BBBBBBBBBPP...",
    "....BBBBBBBBBBB....",
    "....BBBBBBBBBBB....",
    "....BBBBBBBBBBB....",
    ".....SSSSSSSSS.....",
    "......PPP.PPP......",
]
private let ratEatHat = [
    "....................",
    "....................",
    "....................",
    "..........BhBB......",
    "....KKK.BBBBBBB.....",
    "...KEIIKBBBBBBBB....",
    "..KEIIIIEBBBBBBBB...",
    "...KEIEKBBBBBBBBBB..",
    "....KKKBBBBBBOOBBBB.",
    "......BBBBBBBOOBBBN.",
    "......BBBBBBBBBBBB..",
    "......BBBBBBBBBBKCC.",
    ".....BBBBBBBBBBKPCc.",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratEat2Hat = [
    "....................",
    "....................",
    "....................",
    "..........BhBB......",
    "....KKK.BBBBBBB.....",
    "...KEIIKBBBBBBBB....",
    "..KEIIIIEBBBBBBBB...",
    "...KEIEKBBBBBBBBBB..",
    "....KKKBBBBBBOOBBBB.",
    "......BBBBBBBOOBBBN.",
    "......BBBBBBBBBBBCC.",
    "......BBBBBBBBBBKPc.",
    ".....BBBBBBBBBBBK...",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratGroomHat = [
    "....................",
    "....................",
    "....................",
    "..........BhBB......",
    "....KKK.BBBBBBB.....",
    "...KEIIKBBBBBBBB....",
    "..KEIIIIEBBBBBBBB...",
    "...KEIEKBBBBBBBBBB..",
    "....KKKBBBBBBKKBBPP.",
    "......BBBBBBBBBBBPPN",
    "......BBBBBBBBBRBBB.",
    "......BBBBBBBBBBB...",
    ".....BBBBBBBBBBB....",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratGroom2Hat = [
    "....................",
    "....................",
    "....................",
    "..........BhBB......",
    "....KKK.BBBBBBB.....",
    "...KEIIKBBBBBBBB....",
    "..KEIIIIEBBBBBBBB...",
    "...KEIEKBBBBBBBBBB..",
    "....KKKBBBBBBKKBBBB.",
    "......BBBBBBBBBBBBBN",
    "......BBBBBBBBBRBPP.",
    "......BBBBBBBBBBBPP.",
    ".....BBBBBBBBBBB....",
    ".....BBBBBBBBBBB....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    "....BBBBBBBBBBB.....",
    ".....SSSSSSSSS......",
    "......PPP.PPP.......",
]
private let ratRearHat = [
    ".................",
    "..........BhBB...",
    "....KKK..BBBBBB..",
    "...KEIIKBBBBBBBB.",
    "..KEIIIIEBBBOOBBN",
    "...KEIEKBBBBOOBB.",
    "....KKKBBBBBBBB..",
    "......BBBBBBBB...",
    "......BBBBBBBBP..",
    "......BBBBBBBPP..",
    ".....BBBBBBBB....",
    ".....BBBBBBBB....",
    ".....BBBBBBBB....",
    "....BBBBBBBBB....",
    "....BBBBBBBBB....",
    "....BBBBBBBBB....",
    ".....SSSSSSS.....",
    ".....PPP..PPP....",
]
private let ratCrouch = [
    ".......BBBBBB..........",
    ".....BBBBKKKKKB........",
    "....BBBBKEIIIEKBBB.....",
    "...BBBBBBKEEEKBBBhB....",
    "..BBBBBBBBKKKBBBBBBB...",
    "..BBBBBBBBBBBBBBBBOOBB.",
    ".BBBBBBBBBBBBBBBBBOOBBB",
    ".BBBBBBBBBBBBBBBBBBBBBN",
    ".BBBBBBBBBBBBBBBBRRBBB.",
    ".SBBBBBBBBBBBBBBBBPPB..",
    "..SBBBBBBBBBBBBBBPPS...",
    "...SSSSSSSSSSSSSSS.....",
    "....PP........PP.......",
]
/// Asleep, curled up in a round little ball: its head tucked down at the front, nose to its chest, a crease where its
/// head meets its back, its ear still up and its paws folded under its chin. The tail is drawn wrapped round in front.
private let ratCurl = [
    "..............KKK.....",
    "......BBBBB..KEEEK....",
    "....BBBBBBBBKEIIIEK...",
    "...BBBBBBBBBKEIIIEK...",
    "..BBBBBBBBBBSKEIIEKB..",
    ".BBBBBBBBBBBSBKEEKBBB.",
    ".BBBBBBBBBBBSBBKKBBBBB",
    "BBBBBBBBBBBBSBBBBBBBBB",
    "BBBBBBBBBBBBSBBBBOOBBB",
    "BBBBBBBBBBBBBSBBBOOBRB",
    "SBBBBBBBBBBBBBSBBBBBBN",
    ".SSSSSSSSSSSSSSSSSPPS.",
]
private let ratHang = [
    "......T.......",
    "......T.......",
    "..KK..T...KK..",
    ".KEEK.T..KEEK.",
    "KEIIEKBBKEIIEK",
    "KEIIIBBBBIIIEK",
    "KEIIBBBBBBIIEK",
    ".KEBBBBBBBBEK.",
    "..BBBBBBBBBB..",
    "..BOOBBBBOOB..",
    "..BOOBBBBOOB..",
    "..RBBBNNBBBR..",
    "...BBBBBBBB...",
    "..KPPBBBBPPK..",
    "..KPPBBBBPPK..",
    "..BBBBBBBBBB..",
    "..BBBBBBBBBB..",
    "..BBBBBBBBBB..",
    "...BBBBBBBB...",
    "...PP....PP...",
]
private let ratLegs: [[String]] = [
    ["....PS.......SPP.........", "....PP.......PP..........", "...PPP......PP..........."],   // bunched up, back arched
    ["...PPS.........SPP.......", "..PP............PP.......", "PP................PP....."],   // pushing off with its back feet
    ["..PPS...........SPP......", "PPP................PPP...", "........................."],   // in the air, stretched out long, paws out
    ["...PPS.........SPP.......", "....PP...........PP......", ".....PP...........PPP...."],   // landing on its front paws
]
/// Trotting along at an easy pace: quick little steps, its feet always on the ground.
private let ratTrotLegs: [[String]] = [
    ["..PPS..........SPP.......", ".PP..............PP......", "PP.................PP...."],   // stretched out
    ["...PPS.........SPP.......", "....PP.........PP........", "....PPP.......PP........."],   // gathering
    ["....PS.......SPP.........", "....PP.......PP..........", "...PPP......PP..........."],   // bunched up, back arched
    ["...PPS........SPP........", "..PP...........PP........", ".PP..............PP......"],   // pushing off
]
/// Standing still: all four little feet flat under it.
private let ratStandLegs = ["....PS.........SP........", "....PP.........PP........", "...PPP........PPP........"]
private let ratMap: [Character: Col] = ["B": .body, "S": .bodyShade, "E": .mark, "I": .inner, "N": .nose, "P": .feet,
                                        "O": .eye, "R": .blush, "K": .outline, "C": .cheese, "c": .cheeseDark, "T": .accent, "h": .body]

/// Asleep, breathing in: its back rises a pixel between columns x0 and x1 (the head stays down).
private func ratBreathe(_ c: inout Canvas, _ x0: Int, _ x1: Int) {
    for x in x0...x1 {
        guard let top = (0..<c.h).first(where: { c.get(x, $0) != 0 }) else { continue }
        c.set(x, top - 1, .body)
    }
}

/// Top-left cell of the first `ch` in a sprite.
private func ratFind(_ art: [String], _ ch: Character) -> (Int, Int)? {
    for (y, row) in art.enumerated() {
        if let i = row.firstIndex(of: ch) { return (row.distance(from: row.startIndex, to: i), y) }
    }
    return nil
}

/// Its eye from the side: a round dark 2x2 when open (the sprites draw that), otherwise drawn over it.
private func ratEye(_ c: inout Canvas, _ x: Int, _ y: Int, _ e: Eyes) {
    guard e != .open else { return }
    for dy in 0...1 { for dx in 0...1 { c.set(x + dx, y + dy, .body) } }
    func k(_ dx: Int, _ dy: Int) { c.set(x + dx, y + dy, .eye) }
    switch e {
    case .closed, .half: k(-1, 0); k(0, 1); k(1, 1)                              // shut, curved down
    case .happy: k(-1, 1); k(0, 0); k(1, 0); k(2, 1)                            // ^
    case .wide: for dy in 0...2 { k(0, dy); k(1, dy) }; c.set(x, y, .white)    // startled: big and round, with a shine
    case .up: k(0, -1); k(1, -1); k(0, 0); k(1, 0)
    case .angry: k(0, 1); k(1, 1); k(1, 0); k(-1, -1); k(0, -1)                  // narrowed under a cross brow
    case .sad: for dy in 0...1 { k(0, dy); k(1, dy) }; k(0, -1); k(1, -2)       // a worried brow
    case .dizzy: k(-1, -1); k(1, -1); k(0, 0); k(-1, 1); k(1, 1)
    default: break
    }
}

/// A big round frame with clear glass over its eye (top-left of the 2x2 eye at x, y), the eye magnified behind it
/// with a shine, like the shark's. Shut or squinting eyes keep their look, just behind the glass.
private func ratRoundGlass(_ c: inout Canvas, _ x: Int, _ y: Int, _ e: Eyes) {
    let ring: [(Int, Int)] = [(-1, -2), (0, -2), (1, -2), (2, -2), (-2, -1), (3, -1), (-2, 0), (3, 0), (-2, 1), (3, 1), (-2, 2), (3, 2),
                              (-1, 3), (0, 3), (1, 3), (2, 3)]
    for dy in -1...2 { for dx in -1...2 where c.get(x + dx, y + dy) != Col.eye.rawValue { c.set(x + dx, y + dy, .glassEdge) } }
    if e == .open || e == .wide {
        for dy in -1...1 { c.set(x, y + dy, .eye); c.set(x + 1, y + dy, .eye) }
        c.set(x + 1, y + 2, .eye)
        c.set(x, y - 1, .white)
    }
    for (dx, dy) in ring { c.set(x + dx, y + dy, .frame) }
}

/// Side on: the shark's big round glasses, frame for frame, over its eye (top-left of the 2x2 eye at x, y): a round
/// rim seven cells across, clear glass, and its eye big and shiny behind it.
private func ratBigGlass(_ c: inout Canvas, _ x: Int, _ y: Int, _ e: Eyes) {
    func put(_ dx: Int, _ dy: Int, _ col: Col) { c.set(x + dx, y + dy, col) }
    let shut = !(e == .open || e == .wide)
    let saved = (-1...2).flatMap { dy in (-1...2).map { dx in (dx, dy, c.get(x + dx, y + dy)) } }
    for dy in -1...3 { for dx in -2...2 where !((dx == -2 || dx == 2) && (dy == -1 || dy == 3)) { put(dx, dy, .glassEdge) } }
    if shut { for (dx, dy, v) in saved where v == Col.eye.rawValue { put(dx, dy, .eye) } }   // a shut eye stays shut
    else {
        for dy in 0...2 { for dx in -1...1 { put(dx, dy, .eye) } }
        put(-1, 0, .white)
        put(1, -1, .white)
    }
    for dx in -1...1 { put(dx, -2, .frame); put(dx, 4, .frame) }
    for dy in [-1, 3] { put(-2, dy, .frame); put(2, dy, .frame) }
    for dy in 0...2 { put(-3, dy, .frame); put(3, dy, .frame) }
}

/// On all fours (running about), a smaller round lens sized to its little head: six cells across with rounded
/// corners, blue-tinted glass, its eye dark with a shine behind it.
private func ratMidGlass(_ c: inout Canvas, _ x: Int, _ y: Int, _ e: Eyes) {
    func put(_ dx: Int, _ dy: Int, _ col: Col) { c.set(x + dx, y + dy, col) }
    let shut = !(e == .open || e == .wide)
    let saved = (-1...2).flatMap { dy in (-1...2).map { dx in (dx, dy, c.get(x + dx, y + dy)) } }
    for dy in -1...2 { for dx in -1...2 where !((dx == -1 || dx == 2) && (dy == -1 || dy == 2)) { put(dx, dy, .glassEdge) } }
    if shut { for (dx, dy, v) in saved where v == Col.eye.rawValue { put(dx, dy, .eye) } }
    else { for dy in 0...1 { put(0, dy, .eye); put(1, dy, .eye) }; put(0, 0, .white) }
    for dx in 0...1 { put(dx, -2, .frame); put(dx, 3, .frame) }
    for dy in 0...1 { put(-2, dy, .frame); put(3, dy, .frame) }
    for (dx, dy) in [(-1, -1), (2, -1), (-1, 2), (2, 2)] { put(dx, dy, .frame) }
}

/// Its eyes facing you (hanging under the rotor, or held up).
private func ratFrontEye(_ c: inout Canvas, _ x: Int, _ y: Int, _ e: Eyes) {
    guard e != .open else { return }
    for dy in 0...1 { for dx in 0...1 { c.set(x + dx, y + dy, .body) } }
    switch e {
    case .closed, .half: c.hline(x, x + 1, y + 1, .eye)
    case .happy: c.hline(x, x + 1, y, .eye); c.set(x - 1, y + 1, .eye); c.set(x + 2, y + 1, .eye)      // ^ ^
    case .wide: c.rect(x, y - 1, 2, 3, .eye)
    default: c.rect(x, y, 2, 2, .eye)
    }
}

/// Gravity on, it floats down on its own tail, spun round over its head like a helicopter's: the tail runs up from
/// behind it, round its side and over its head to where its paws hold on, then whirls round at the top (four frames,
/// the tip curled, faint whoosh lines where it's been). `x` is the stem's column, (ox, oy) the hanging sprite's corner.
private func drawTailProp(_ c: inout Canvas, x: Int, ox: Int, oy: Int, frame: Int) {
    // short and sweet: just a little stalk between its ears and small blades whirling right over its head
    let (half, curl) = [(6, 1), (4, 1), (1, 0), (4, -1)][frame & 3]
    let by = oy - 3
    c.set(x, oy - 1, .accent); c.set(x, oy - 2, .accent)            // a little stalk up from between its ears
    c.hline(x - half, x + half, by, .accent)
    if half > 2 { c.set(x + half * curl, by - 1, .accent); c.set(x - half * curl, by + 1, .accent) }
    for dx in -7...7 where abs(dx) > half + 1 && (dx + frame) % 3 != 0 { c.set(x + dx, by - 1, .whisker) }
}

private func drawRat(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    // reading or dozing over its book, it sits up behind it (lying flat it would vanish behind the pages); dozing off,
    // its head drops down onto the pages, like the cat's
    let dozing = p.prop == .book && p.onBook
    let st = p.prop == .book && p.stance == .lie ? .sit : p.stance
    // dozing: its head (the top 12 rows of its sitting sprite) sunk forward and down onto the book
    let bopping = st == .sit && p.prop == .none && p.arm == .rest && p.headDY == 1
    let nod = dozing ? (2, 3) : bopping ? (0, 1) : (0, 0)
    let hatted = (p.outfit.hat != .none && p.outfit.hat != .bow && p.outfit.hat != .flower) || p.nightcap
        || (p.phones && st != .curl)        // headphones on: its ear lies back too, out of the way of the band
    // its long tail, from the rump: trailing along behind (drooping, lifted, swaying gently) or hanging straight down
    func tail(_ x: Int, _ y: Int, n: Int = 10, droop: Double = 0.25, amp: Double = 1, lift: Double = 0, down: Bool = false) {
        var pts: [(Int, Int)] = []
        for i in stride(from: 0, through: n, by: 2) {
            let d = Double(i), w = amp * sin(d / 4 - p.tail * 2.2) * min(1, d / 6)
            pts.append(down ? (x + Int(w.rounded()), y + i) : (x - i, y + Int((d * droop - lift * d * d / 30 + w).rounded())))
        }
        c.polyline(pts, 1, .accent)
    }
    func put(_ art: [String], _ ox: Int, _ oy: Int) { c.sprite(ox, oy, art, ratMap) }
    if p.headDY == 99 {                       // just its face from the front, for the pet picker
        let ox = cx - 7, oy = g - 20
        put([".KEEK....KEEK."] + Array(ratHang[4...12]), ox, oy)
        return Anchors(headX: ox + 7, headTop: oy + 1, headW: 10, eyes: [(ox + 2, oy + 6), (ox + 9, oy + 6)], profile: false,
                       neck: (ox + 7, oy + 9))
    }

    let art: [String]
    var ox: Int, oy: Int
    switch st {
    case .umbrella, .held:
        // facing you, paws up: holding on to its spinning tail, or held up by you (little feet kicking)
        art = ratHang
        ox = cx - 7; oy = g - art.count - 14 + p.bob
        if st != .umbrella { tail(ox + 7, oy + art.count, n: 8, amp: 1.2, down: true) }
        put(art, ox, oy)
        if st == .umbrella && p.float != nil {
            // both paws on what it's holding, its tail hanging
            for yy in 0...2 { c.set(ox + 6, oy + yy, .clear) }
            tail(ox + 7, oy + art.count, n: 8, amp: 1.2, down: true)
            p.drawFloat(&c, ux: ox + 6, top: oy - 6, handleTo: (ox + 6, oy + 1))
        } else if st == .umbrella { drawTailProp(&c, x: ox + 6, ox: ox, oy: oy, frame: Int(p.phase * 3)) }
        if st == .held {
            for yy in 0...2 { c.set(ox + 6, oy + yy, .clear) }        // its tail hangs down, not up between its paws
            let k = Int(p.phase) & 1, b = oy + art.count - 1
            c.hline(ox, ox + 13, b, .clear)
            c.hline(ox + 3, ox + 4, b + k, .feet); c.hline(ox + 9, ox + 10, b + 1 - k, .feet)
        }
        for (ex, ey) in [(2, 9), (9, 9)] { ratFrontEye(&c, ox + ex, oy + ey, p.eyes) }
        if p.outfit.glasses == .round {                     // big round glasses, its eyes magnified behind them
            for (ex, ey) in [(2, 9), (9, 9)] { ratRoundGlass(&c, ox + ex, oy + ey, p.eyes) }
            c.hline(ox + 6, ox + 7, oy + 9, .frame)
        }
        if p.blush { c.paint(.blush, .tongue) { _, _ in true } }
        return Anchors(headX: ox + 7, headTop: oy + 4, headW: 10, eyes: [(ox + 2, oy + 9), (ox + 9, oy + 9)], profile: false,
                       neck: (ox + 7, oy + 12), evenNeck: true, hatDrop: 2)
    case .stand, .walk, .leap, .fly, .stretch, .lie:
        // on all fours: scurrying in quick little steps, stretched out mid-jump, or lying flat with its legs tucked under
        art = hatted ? ratStandHat : ratStand
        ox = cx - 13
        let walking = st == .walk
        let frame = walking ? Int(floor(p.phase / (Double.pi / 2))) & 3 : 0
        let lie = st == .lie
        // running, it bounds like a real little rat: bunched up with its back arched, pushing off with its back feet
        // (a puff of dust), all four paws off the ground stretched out long, then landing on its front paws
        let bounding = walking && p.running
        let bound = bounding ? [0, 1, 2, 1][frame] : 0
        oy = g - art.count - 2 + p.bob + (lie ? 3 : 0) - bound
        tail(ox + 1, oy + 10, droop: lie ? 0.12 : 0.25, amp: walking ? 1.4 : 0.8,
             lift: st == .leap || st == .fly ? 0.6 : bounding ? [0.2, 0.4, 0.9, 0.5][frame] : walking ? 0.15 : 0)
        put(art, ox, oy)
        if bounding && frame == 1 { c.set(ox - 1, g - 1, .whisker); c.set(ox - 3, g - 2, .whisker); c.set(ox - 2, g, .whisker) }
        if walking {                            // its back arches up as its feet bunch together under it
            let hump = bounding ? [2, 1, 0, 1][frame] : [0, 1, 1, 0][frame]   // trotting: just a little bob
            for x in (ox + 3)...(ox + 13) {
                let up = min(hump, (min(x - ox - 3, ox + 13 - x) + 1) / 2)
                guard up > 0, let top = (0..<c.h).first(where: { c.get(x, $0) != 0 }) else { continue }
                for d in 1...up { c.set(x, top - d, .body) }
            }
        }
        if lie { c.sprite(ox, oy + art.count - 1, ["...PP........PP"], ratMap) }
        else { put(bounding ? ratLegs[frame] : walking ? ratTrotLegs[frame] : st == .stand ? ratStandLegs : ratLegs[2], ox, oy + art.count) }
    case .crouch, .squash:
        // scared stiff: hunched up into a little ball, ears pressed back, paws tucked under its chin, trembling
        art = ratCrouch
        ox = cx - 11 + p.wiggle; oy = g - art.count + 1
        tail(ox + 2, g - 1, n: 8, droop: 0, amp: 0.2)
        put(art, ox, oy)
    case .curl:
        // asleep, curled up in a round ball with its tail wrapped round in front; it breathes slowly, its back rising
        // and settling, while its tummy stays on the ground
        art = ratCurl
        ox = cx - 11; oy = g - art.count + 1 + min(0, p.bob)
        put(art, ox, oy)
        if p.bob == 0 { ratBreathe(&c, ox + 3, ox + 10) }
        // its long tail out from its rump, trailing behind it along the floor, the tip turned up
        c.polyline([(ox + 1, g - 3), (ox - 2, g - 2), (ox - 4, g), (ox - 7, g), (ox - 8, g - 1)], 1, .accent)
        let santa = p.outfit.hat == .santa
        if p.nightcap || santa {
            // its nightcap pulled down snug over its head in front of its ear, the tip flopping down past its nose
            // (its Santa hat is worn the same way, day or night, instead of the blue one)
            c.sprite(ox + 14, oy + 2, ["...CCC.....", "...CCCCC...", "...CCCCCC..", "..WWWWWWCC.", "...gggg..WW", ".........WW"],
                     ["C": santa ? .hatBand : .cap, "W": santa ? .white : .capTrim, "g": .santaCuff])
        }
    default:
        // sitting up on its haunches: up on tiptoe for a sniff, scrubbing its face, nibbling something held in both paws
        if st == .upright { art = hatted ? ratRearHat : ratRear }
        else if st == .eat || (p.prop == .popcorn && (p.arm == .toMouth || p.arm == .scoop)) {
            art = p.mouth == .open ? (hatted ? ratEat2Hat : ratEat2) : (hatted ? ratEatHat : ratEat)
        } else if p.arm == .lick || (p.arm == .toMouth && st == .sit && p.prop == .none) {
            // washing: both paws scrubbing up over its nose, then down at its chin, never out of sight
            art = p.arm == .lick && p.mouth == .tongue ? (hatted ? ratGroomHat : ratGroom) : (hatted ? ratGroom2Hat : ratGroom2)
        }
        else { art = hatted ? ratSitHat : ratSit }
        ox = cx - 9; oy = g - art.count + 1 + p.bob
        tail(ox + 4, g, n: 8, droop: 0, amp: 0.5)
        if dozing {
            // its body sat behind the book, the book, then its head sunk down on the pages
            put(art.enumerated().map { $0.0 < 12 ? String(repeating: ".", count: $0.1.count) : $0.1 }, ox, oy)
            drawRatBook(&c, x: cx - 6, y: g - 5, turn: p.turn)
            if let b = lastBook { lineBook(&c, b, inFront: true) }        // the book stands in front of its body
            put(Array(art.prefix(12)), ox + nod.0, oy + nod.1)
            if let b = lastBook { lineBook(&c, b, inFront: false) }       // and its head rests on the pages
            lastBook = nil
        } else if bopping {                                         // its head dips on the beat, its body stays put
            put(art, ox, oy)
            put(Array(art.prefix(12)), ox, oy + 1)
        } else {
            put(art, ox, oy)
        }
        if p.prop == .popcorn {                                     // a piece of popcorn instead of cheese
            c.paint(.cheese, .popCream) { _, _ in true }; c.paint(.cheeseDark, .popYellow) { _, _ in true }
        }
        if p.prop == .laptop && (p.arm == .tap || p.arm == .forward), let (px, py) = ratFind(ratSit, "P") {
            // its little arm reaching down onto the keys, the paw tapping
            let up = p.arm == .tap && p.headDY > 0 ? 1 : 0
            let pawY = g - 2 - up
            c.set(ox + px, oy + py + 1, .body)                     // the paw is up on the keys, not on its chest
            for (i, yy) in ((oy + py)...(pawY - 1)).enumerated() {
                let x = ox + px + min(i, 3)
                c.set(x, yy, .body); c.set(x + 1, yy, .body)
            }
            c.hline(ox + px + 3, ox + px + 4, pawY, .feet)
        }
    }
    // where a cell of the sprite ended up (its head sunk onto the book while it dozes)
    func rf(_ ch: Character) -> (Int, Int)? {
        ratFind(art, ch).map { $0.1 < 12 ? ($0.0 + nod.0, $0.1 + nod.1) : $0 }
    }
    // its eye, and its nose: always twitching, sniffing the air, whiskers going
    let e = rf("O").map { (ox + $0.0, oy + $0.1) } ?? (ox + 13 + nod.0, oy + 8 + nod.1)       // (shut while it washes)
    if rf("O") != nil { ratEye(&c, e.0, e.1, p.eyes) }
    let curled = art == ratCurl
    if !curled, let (nx0, ny0) = rf("N") {
        let nx = ox + nx0, ny = oy + ny0
        let twitch = Int(p.tail * 7) % 3 == 1 && p.eyes != .closed
        if twitch && c.get(nx, ny + 1) == 0 { c.set(nx, ny, .body); c.set(nx, ny + 1, .nose) }
        let d = twitch ? 1 : 0
        for (dx, dy) in [(1, -1 - d), (2, -1 - d), (1, 1), (2, 2 - d)] where c.get(nx + dx, ny + dy) == 0 {
            c.set(nx + dx, ny + dy, .whisker)
        }
    }
    if p.blush { c.paint(.blush, .tongue) { _, _ in true } }
    if !curled { ratNeckwear(&c, p.outfit.neck, art, ox, oy, lie: st == .lie || st == .stretch) }     // (sitting: none, so no nod to follow)
    if p.prop == .laptop {                      // pulled in close, the keyboard under its paws
        var lap = Canvas(c.w, c.h); drawLaptop(&lap, lx: cx + 6, g: g)
        for y in 0..<c.h { for x in 0..<c.w where lap.get(x, y) != 0 && (c.get(x, y) == 0 || y >= g - 1) { c.set(x, y, Col(rawValue: lap.get(x, y))!) } }
    }
    if p.prop == .popcorn { drawPopcorn(&c, bx: cx + 12, g: g) }
    if p.prop == .calendar { drawCalendar(&c, x: cx + 11, y: oy + 6) }
    if p.prop == .glass { drawGlass(&c, x: cx + 11, y: oy + 7) }
    if p.prop == .book && !dozing { drawRatBook(&c, x: cx - 6, y: g - 5, turn: p.turn) }     // dozing: drawn under its head
    if !curled && p.outfit.glasses != .none {
        let (ex, ey) = e
        let onFours = art == ratStand || art == ratStandHat || art == ratCrouch
        switch p.outfit.glasses {
        case .round: if onFours { ratMidGlass(&c, ex, ey, p.eyes) } else { ratBigGlass(&c, ex, ey, p.eyes) }
        case .shades: let b = lensBox(c, ex, ey); c.rect(ex - 1, b.y, max(4, b.w), b.h, .lens); c.set(ex, b.y, .white)
        case .hearts:
            let b = lensBox(c, ex, ey); c.rect(b.x, b.y, b.w, b.h, .lensPink)
            c.sprite(ex - 1, ey - 1, ["XX.XX", "XXXXX", ".XXX.", "..X.."], ["X": .lensPink])
        case .none, .gold, .violet, .threeD: break
        }
        if p.outfit.glasses == .round { if onFours { c.hline(ex - 5, ex - 3, ey, .frame) } else { c.hline(ex - 6, ex - 4, ey, .frame) } }
        else { c.hline(ex - 4, ex - 2, ey, .frame) }                                                        // the arm back to its ear
    }
    if p.phones, !curled {
        // headphones, seen side on: its ear is under them, a small cup sits on the side of its head behind its eye, and the
        // band goes up from it and over its crown (with a hat on, only the cup shows)
        for (r, row) in art.enumerated() where r < 12 {
            let cells = Array(row), at = (ox + nod.0, oy + r + nod.1)
            for (i, ch) in cells.enumerated() where ch == "K" || ch == "E" || ch == "I" {
                let inside = cells[..<i].contains("B") && cells[i...].contains("B")
                c.set(at.0 + i, at.1, inside ? .body : .clear)
            }
        }
        if let (hx, hy) = rf("h") {
            let x = ox + hx, y = oy + hy
            let hat = (p.outfit.hat != .none && p.outfit.hat != .bow && p.outfit.hat != .flower) || p.nightcap
            if !hat { for i in (x - 2)...(x + 2) { if let top = (max(0, y - 2)...(y + 3)).first(where: { c.get(i, $0) != 0 }) { c.set(i, top, .phones) } } }
            c.sprite(min(x - 3, e.0 - 5), y + 1, [".KK.", "KPPK", "KPPK", "KPPK", ".KK."], ["K": .phones, "P": .phonesPad])
        }
    }
    // hats sit on top of its head, between its ear and its nose
    let lowHead = [.stand, .walk, .leap, .fly, .stretch, .lie, .crouch, .squash].contains(st)
    let crown = curled ? (ox + 19, oy + 4)                    // curled up: on its head, just in front of its ear
        : rf("h").map { (ox + $0.0 + 1, oy + $0.1) } ?? (e.0 + 2, e.1 - 3)     // where a hat sits
    return Anchors(headX: crown.0, headTop: crown.1, headW: 8, eyes: [e], profile: true,
                   neck: curled ? (-1, -1) : lowHead ? (e.0 - (art == ratCrouch || art == ratStandHat ? 2 : 5), e.1 - 2)
                       : rf("O") == nil ? rf("R").map { (ox + $0.0 - 2, oy + $0.1 + 1) } ?? (e.0 - 1, e.1 + 3)  // eyes shut grooming
                       : (e.0 - 1, e.1 + 3),
                   hatFit: false, upright: !lowHead, ratHead: st == .sit || art.count == 19 ? 2 : 1)
}

// MARK: - Sheep

// Puff, a Valais Blacknose lamb, drawn like a plush toy: a round cloud of creamy wool (plain inside, a soft shadow along
// the bottom), a big round black face with large shiny eyes set low and wide, pink cheeks, ears out to the sides, curly
// bangs over its forehead and little curled horns. W wool, c its shadow and the bangs' curl tips, K the black face,
// H/n horns, B cheeks, O the line where its head's wool meets its body's. Eyes and tongue are drawn on top per pose.

/// Sat facing you (also held up, under the umbrella, holding things): one round puff. Face at (5, 6). 23 wide.
private let sheepSit = [
    "..........WWWW.........",
    "......WWWWWWWWWWW......",
    "....WWWWWWWWWWWWWWW....",
    "....WWWWWWWWWWWWWWW....",
    "..WHHWWWWWWWWWWWWWHH...",
    ".WWnWWWWWWWWWWWWWWWnWW.",
    ".WWWWKWWWKWWWKWWWKWWWW.",
    ".WWWWKKcKKKcKKKcKKWWWWW",
    ".WKKKKKKKKKKKKKKKKKKKW.",
    "WKKKWKKKKKKKKKKKKKWKKK.",
    "WWWWWKKKKKKKKKKKKKWWWWW",
    "WWWWWKKKKKKKKKKKKKWWWWW",
    "WWWWWKBBKKKKKKKBBKWWWWW",
    ".WWWWWKKKKKKKKKKKWWWWWW",
    ".WWWWWWKKKKKKKKKWWWWWW.",
    "cWWWWWWWWKKKKKWWWWWWWW.",
    ".WWWWWWWWWWWWWWWWWWWWW.",
    ".ccWWWWWWWWWWWWWWWWWWc.",
    "...cWWWWWWWWWWWWWWWcc..",
    "....WWWWWWWWWWWWWWW....",
    "....ccWWWWWWWWWWWcc....",
    "......cccWWWWcccc......",
    ".........cccc..........",
]

/// The same from behind: no face, just wool and the backs of its ears.
private let sheepBack = [
    "..........WWWW.........",
    "......WWWWWWWWWWW......",
    "....WWWWWWWWWWWWWWW....",
    "....WWWWWWWWWWWWWWW....",
    "..WHHWWWWWWWWWWWWWHH...",
    ".WWnWWWWWWWWWWWWWWWnWW.",
    ".WWWWWWWWWWWWWWWWWWWWW.",
    ".WWWWWWWWWWWWWWWWWWWWWW",
    ".WKKWWWWWWWWWWWWWWWKKW.",
    "WKKKWWWWWWWWWWWWWWWKKK.",
    "WWWWWWWWWWWWWWWWWWWWWWW",
    "WWWWWWWWWWWWWWWWWWWWWWW",
    "WWWWWWWWWWWWWWWWWWWWWWW",
    ".WWWWWWWWWWWWWWWWWWWWWW",
    ".WWWWWWWWWWWWWWWWWWWWW.",
    "cWWWWWWWWWWWWWWWWWWWWW.",
    ".WWWWWWWWWWWWWWWWWWWWW.",
    ".ccWWWWWWWWWWWWWWWWWWc.",
    "...cWWWWWWWWWWWWWWWcc..",
    "....WWWWWWWWWWWWWWW....",
    "....ccWWWWWWWWWWWcc....",
    "......cccWWWWcccc......",
    ".........cccc..........",
]

/// Standing side on, facing right, its head turned to you: the fleece and the head's own puff. Face at (14, 5).
private let sheepStand = [
    "..................WWWWW........",
    "...............WWWWWWWWWWW.....",
    "..............WWWWWWWWWWWWWW...",
    "............HHWWWWWWWWWWWWWHH..",
    "............nWWWWWWWWWWWWWWWn..",
    "............WWKWWWKWWWKWWWKWW..",
    ".......WWWW.WWKKcKKKcKKKcKKWW..",
    "......WWWWWKKKKKKKKKKKKKKKKKKK.",
    "...WWWWWWWKKKWKKKKKKKKKKKKKWKKK",
    "..WWWWWWWWWOWWKKKKKKKKKKKKKWW..",
    ".WWWWWWWWWWWOWKKKKKKKKKKKKKW...",
    "..WWWWWWWWWWOWKBBKKKKKKKBBKW...",
    "WWWWWWWWWWWWOWWKKKKKKKKKKKW....",
    "WWWWWWWWWWWWWOOWKKKKKKKKKW.....",
    "WWWWWWWWWWWWWWWOOOKKKKK........",
    "..WWWWWWWWWWWWWWWWOOO..........",
    ".cWWWWWWWWWWWWWWWWWWWc.........",
    "..cWWWWWWWWWWWWWWWWWc..........",
    "...cccWWWWWWWWWWWccc...........",
    "......cWWWWcWWWWc..............",
    ".......cccc.cccc...............",
]

/// Grazing: the same fleece and head apart, so the head can go down to the grass. The fleece hangs from row 6 of
/// `sheepStand`; the head's columns start 10 along, its face at (4, 5).
private let sheepGrazeBody = [
    "........WWWWW.......",
    "......WWWWWWWWWW....",
    "...WWWWWWWWWWWWWWW..",
    "..WWWWWWWWWWWWWWWWW.",
    ".WWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWW",
    "WWWWWWWWWWWWWWWWWWWW",
    "WWWWWWWWWWWWWWWWWWWW",
    "WWWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWW",
    ".cWWWWWWWWWWWWWWWWWc",
    "..cWWWWWWWWWWWWWWWc.",
    "...cccWWWWWWWWWccc..",
    "......cWWWWcWWWWc...",
    ".......cccc.cccc....",
]
private let sheepGrazeHead = [
    "........WWWWW.........",
    ".....WWWWWWWWWWW......",
    "....WWWWWWWWWWWWWW....",
    "..HHWWWWWWWWWWWWWHH...",
    "..nWWWWWWWWWWWWWWWn...",
    "..WWKWWWKWWWKWWWKWW...",
    "..WWKKcKKKcKKKcKKWW...",
    ".KKKKKKKKKKKKKKKKKKK..",
    "KKKWKKKKKKKKKKKKKWKKK.",
    "..WWKKKKKKKKKKKKKWW...",
    "...WKKKKKKKKKKKKKW....",
    "...WKBBKKKKKKKBBKW....",
    "...WWKKKKKKKKKKKW.....",
    ".....WKKKKKKKKKW......",
    "........KKKKK.........",
]

/// Lying down, legs tucked away, its head resting at the front. Face at (15, 5).
private let sheepLie = [
    "...................WWWWW........",
    "................WWWWWWWWWWW.....",
    "...............WWWWWWWWWWWWWW...",
    "......WWWWWWWHHWWWWWWWWWWWWWHH..",
    ".....WWWWWWWWnWWWWWWWWWWWWWWWn..",
    "..WWWWWWWWWWOWWKWWWKWWWKWWWKWW..",
    ".WWWWWWWWWWWOWWKKcKKKcKKKcKKWW..",
    ".WWWWWWWWWWWKKKKKKKKKKKKKKKKKKK.",
    ".WWWWWWWWWWKKKWKKKKKKKKKKKKKWKKK",
    "WWWWWWWWWWWWOWWKKKKKKKKKKKKKWc..",
    "WWWWWWWWWWWWWOWKKKKKKKKKKKKKW...",
    "WWWWWWWWWWWWWOWKBBKKKKKKKBBKc...",
    ".WWWWWWWWWWWWOWWKKKKKKKKKKKc....",
    ".WWWWWWWWWWWWWOOWKKKKKKKKKc.....",
    ".cWWWWWWWWWWWWWWOOOKKKKK........",
    "..cccWWWWWWWWWWWWWcOO...........",
    ".....cWWWWWWWWWWWc..............",
    "......ccccccccccc...............",
]

/// Its body lying down behind its head when it sleeps: a soft loaf of wool, shadow underneath.
private let sheepSleepBody = [
    "........WWWWWWWW......",
    "......WWWWWWWWWWWW....",
    "....WWWWWWWWWWWWWWWW..",
    "...WWWWWWWWWWWWWWWWWW.",
    "..WWWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWWWW",
    "..WWWWWWWWWWWWWWWWWWWW",
    "..cccccccccccccccccccc",
    "...cccccccccccccccccc.",
]

private let sheepMap: [Character: Col] = ["W": .body, "c": .bodyShade, "K": .mark2, "k": .markShade, "H": .accent, "n": .feet,
                                          "B": .blush, "O": .outline]

/// Eyes, tongue and headphones on the face whose top-left is (fx, fy).
private func sheepFace(_ c: inout Canvas, _ p: Pose, _ fx: Int, _ fy: Int) {
    for (i, x) in [fx + 2, fx + 9].enumerated() {
        let y = fy + 3, inner = i == 0 ? x + 1 : x
        switch p.eyes {
        case .open: c.rect(x, y, 2, 3, .eye); c.set(x, y, .eyeHi)
        case .wide: c.rect(x, y - 1, 2, 4, .eye); c.set(x, y - 1, .eyeHi)
        case .up: c.rect(x, y - 1, 2, 3, .eye); c.set(x + 1, y - 1, .eyeHi)
        case .half: c.rect(x, y + 1, 2, 2, .eye); c.hline(x, x + 1, y + 1, .inner)
        case .closed: c.hline(x, x + 1, y + 2, .inner)
        case .happy: c.set(x - 1, y + 2, .inner); c.hline(x, x + 1, y + 1, .inner); c.set(x + 2, y + 2, .inner)
        case .angry: c.rect(x, y, 2, 3, .eye); c.set(inner, y, .mark2); c.set(x + 1 - (inner - x), y, .eyeHi)
        case .sad: c.rect(x, y, 2, 3, .eye); c.set(x + 1 - (inner - x), y, .mark2); c.set(inner, y, .eyeHi)
        case .dizzy: for (dx, dy) in [(-1, 0), (1, 0), (0, 1), (-1, 2), (1, 2)] { c.set(x + dx + 1, y + dy, .inner) }
        }
    }
    if p.blush { c.set(fx, fy + 6, .blush); c.set(fx + 12, fy + 6, .blush) }      // rosier still
    // the mouth stays shut (nothing shows); a little "bleh" of tongue now and then; a small open mouth to bleat
    switch p.mouth {
    case .closed: break
    case .tongue: c.set(fx + 6, fy + 9, .tongue); c.set(fx + 6, fy + 10, .tongue)
    case .open: c.hline(fx + 5, fx + 7, fy + 8, .mouth); c.set(fx + 6, fy + 9, .mouth)
    }
    // chewing the cud: its lips slide over to one side and round to the other
    if let j = p.chew { c.hline(fx + 5 + j, fx + 7 + j, fy + (j == 0 ? 9 : 8), .inner) }
    sheepPhones(&c, p, fx, fy)
}

/// Its own headphones: the band lies across the front of its wool like a headband, halfway between its face and the top, a
/// pad on each ear. The cups cover its ears completely (nothing black pokes out beside them).
private func sheepPhones(_ c: inout Canvas, _ p: Pose, _ fx: Int, _ fy: Int) {
    guard p.phones else { return }
    for y in (fy + 2)...(fy + 3) { for x in [fx - 2, fx - 1, fx + 13, fx + 14] {          // its ears tucked right under the cups
        let v = c.get(x, y); if v == Col.mark2.rawValue || v == Col.markShade.rawValue { c.set(x, y, .body) } } }
    for (d, y) in [(-3, 0), (-3, -1), (-2, -2), (-1, -3), (0, -3)] { c.set(fx + d, fy + y, .phones); c.set(fx + 12 - d, fy + y, .phones) }
    c.hline(fx + 1, fx + 11, fy - 4, .phones)
    c.rect(fx - 4, fy + 1, 2, 3, .phonesPad); c.rect(fx + 15, fy + 1, 2, 3, .phonesPad)
}

private func drawSheep(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    let st = p.stance
    let restingProp = p.prop == .book
    var fx = 0, fy = 0, top = 0
    var side = false, asleep = false       // neckwear: side on (standing, lying) it sits under its chin; asleep it's hidden
    func anchors() -> Anchors {
        Anchors(headX: fx + 6, headTop: top, headW: 17, eyes: [(fx + 2, fy + 3), (fx + 9, fy + 3)],
                profile: false, neck: asleep ? (-1, -1) : (fx + (side ? 3 : 6), fy + 10), upright: !side, backFace: .mark2,
                woolly: true)
    }
    // its neckwear goes on before anything it holds or uses in front of it (popcorn, laptop, book, calendar, glass, a
    // hoof reaching out), so those sit in front of the scarf; drawPet leaves it off afterwards
    func neckNow() {
        guard p.outfit.neck != .none && !puffNeckDrawn else { return }
        drawPuffNeck(&c, p.outfit.neck, anchors()); puffNeckDrawn = true
    }

    if ([.sit, .held, .umbrella, .front, .upright].contains(st) && !restingProp) || p.prop == .laptop || p.prop == .popcorn {
        // facing you: sat for its picture, held up, gliding down under the umbrella, up against the glass, holding
        // the calendar or a glass of water
        let ox = cx - 11
        let lifted = st == .held || st == .umbrella
        // popcorn: the tub stands on the floor right in front of it (no hoof reaching out, like the tortoise). It sits up
        // tall behind it, dips its head to munch what's at the top, then looks back up at the screen
        let popcorn = p.prop == .popcorn, dip = popcorn && p.arm == .scoop
        var p = p
        if dip { p.eyes = .happy }
        let tall = popcorn ? (dip ? 1 : 3) : p.headDY == 99 ? 3 : 0       // (99: as tall, for a drink)
        let oy = g - 23 - tall + p.bob - (lifted ? 3 : 0)
        if lifted {                                                // its little legs dangle
            let k = sin(p.phase) > 0 ? 1 : 0
            c.rect(ox + 6, oy + 20, 2, 5 + k, .mark2); c.rect(ox + 15, oy + 20, 2, 6 - k, .mark2)
        } else {
            c.rect(ox + 5, g - 1, 3, 2, .mark2); c.rect(ox + 14, g - 1, 3, 2, .mark2)
        }
        if st == .umbrella { p.drawFloat(&c, ux: cx + 12, top: oy - 9, handleTo: (cx + 12, oy + 14)) }
        fx = ox + 5; fy = oy + 6; top = oy
        if p.turned == 2 {
            // from behind: wool all over, the backs of its ears, and its pom-pom (swinging with `wiggle`)
            c.sprite(ox, oy, sheepBack, sheepMap)
            c.sprite(ox + 7 + p.wiggle, oy + 13, ["..cc.cc..", ".cWWcWWc.", "cWWWWWWWc", "oWWWWWWWo", "ocWWWWWco", ".occWcco.", "..oo.oo.."], ["W": .body, "c": .bodyShade, "o": .accent])
            sheepPhones(&c, p, fx, fy)
        } else {
            c.sprite(ox, oy, Array(sheepSit.prefix(17)) + Array(repeating: sheepSit[16], count: tall) + Array(sheepSit.suffix(from: 17)), sheepMap)
            sheepFace(&c, p, fx, fy)
        }
        neckNow()
        if popcorn {
            let snack = p.outfit.gear?.snack ?? .cocoa
            drawPuffSnack(&c, p.outfit, cx: cx, g: g, down: dip)
            if p.mouth == .open { c.set(fx + 6, fy + 8, snack.bit.0) }        // a mouthful
        }
        // a front leg: up against the glass, holding the umbrella, the calendar or a glass of water, or waving
        var hoof: (Int, Int)?
        if st == .front { hoof = (ox + 19, oy + 9) }
        if st == .umbrella { hoof = (cx + 11, oy + 13) }
        if p.prop == .calendar { drawCalendar(&c, x: ox + 15, y: oy + 13); hoof = (ox + 15, oy + 17) }
        if p.prop == .glass {
            let up = p.arm == .toMouth
            drawGlass(&c, x: up ? fx + 8 : ox + 16, y: up ? fy + 6 : oy + 13)
            hoof = up ? (fx + 8, fy + 11) : (ox + 16, oy + 18)
        }
        if p.arm == .raised && hoof == nil { hoof = (ox + 20, oy + 9) }       // a wave (typing: hooray, done!)
        if p.prop == .laptop {
            // the same laptop everyone has, from the front, the keyboard on its lap; its hooves
            // rest on its two ends, tapping in turn
            let tap = p.arm == .tap, up = Int(p.phase * 10) % 2 == 0
            drawLaptopFront(&c, cx: cx, bottom: g - 1)
            for (hx, lift) in [(cx - 10, tap && up ? 1 : 0), (cx + 8, tap && !up ? 1 : 0)] where !(hoof != nil && hx > cx) {
                c.rect(hx, g - 4 - lift, 3, 2, .mark2); c.hline(hx, hx + 2, g - 4 - lift, .markShade)
            }
        }
        if let h = hoof {
            c.thick(ox + 16, oy + 19, h.0, h.1 + 1, 2, .mark2)
            c.hline(h.0, h.0 + 1, h.1, .markShade)
        }
    } else if st == .curl && !restingProp {
        // asleep like a lamb: lying on its tummy with its legs tucked under and its head laid down in front, chin on
        // the ground, facing you with its eyes shut; its back rises and falls as it breathes
        let ox = cx - 16, oy = g - 15
        c.sprite(ox, oy + 5, sheepSleepBody, sheepMap)
        if p.bob == 0 { c.hline(ox + 7, ox + 10, oy + 4, .body) }            // breathing in: its back swells
        c.sprite(ox + 10, oy, Array(sheepSit.prefix(16)), sheepMap)           // its head, resting on the ground
        fx = ox + 15; fy = oy + 6; top = oy; asleep = true
        drawPuffAsleepNeck(&c, p.outfit.neck, fx, fy)
        if p.eyes == .closed || p.eyes == .half {
            for x in [fx + 2, fx + 9] {                                        // shut eyes: soft little curves
                c.set(x - 1, fy + 3, .eyeHi); c.hline(x, x + 1, fy + 4, .eyeHi); c.set(x + 2, fy + 3, .eyeHi)
            }
            sheepPhones(&c, p, fx, fy)                                // asleep with its headphones still on
        } else { sheepFace(&c, p, fx, fy) }                          // waking up: eyes open
    } else if st == .lie || st == .curl || restingProp {
        // lying down (asleep, reading, typing, watching): its head resting at the front
        let ox = cx - 15, oy = g - 18 + (p.bob > 0 ? 1 : 0)
        c.sprite(ox, oy, sheepLie, sheepMap)
        fx = ox + 15; fy = oy + 5; top = oy; side = true
        sheepFace(&c, p, fx, fy)
        neckNow()
        if p.prop == .book { drawBook(&c, x: fx - 2, y: g - 5, turn: p.turn) }        // open in front of its chin
    } else {
        // standing, walking (hopping: every step a little bounce, landing squashed), crouched, leaping, eating
        var up = 0, squash = 0, tuck = false, low = 0
        switch st {
        case .walk:
            let s = abs(sin(p.phase * 0.55))
            up = Int((4 * s).rounded()); tuck = up >= 2; squash = s < 0.2 ? 1 : 0
        case .leap, .fly: up = 5; tuck = true
        case .crouch: low = 2
        case .squash: low = 2; squash = 1
        case .eat: low = 1
        case .stretch: low = p.low
        default: break
        }
        let ox = cx - 14 + (st == .crouch ? p.wiggle : 0)
        let oy = g - 23 - up + low + squash + p.bob
        let legTop = oy + 17, len = g - legTop + 1 - (tuck ? 1 : 0) - up
        for x in [cx - 10, cx + 1] { c.rect(x + 2, legTop, 1, len, .markShade) }          // the far legs
        // dropping to the next ledge (arm .down): goats brake with their front legs, so they reach long and
        // straight down for the landing while the back legs stay folded up under it
        let reach = p.arm == .down && up > 0
        for (i, x) in [cx - 10, cx + 1].enumerated() {
            let dx = tuck ? (i == 0 ? -1 : 1) : 0              // in the air: back legs kick back, front legs reach forward
            let l = reach ? (i == 1 ? len + 3 : max(2, len - 1)) : len
            c.rect(x + dx, legTop, 2, l, .mark2)
            if reach && i == 1 { c.hline(x + dx, x + dx + 1, legTop + l - 1, .markShade) }    // hooves first
        }
        if squash > 0 {
            c.sprite(ox, oy, Array(sheepStand.prefix(12)), sheepMap)
            c.sprite(ox, oy + 12, Array(sheepStand.suffix(from: 13)), sheepMap)
        } else {
            c.sprite(ox, oy, p.graze == nil ? sheepStand : [], sheepMap)
        }
        fx = ox + 14; fy = oy + 5; top = oy; side = true
        if let z = p.graze {
            // its head comes down in front of its fleece, a line round it where they meet
            c.sprite(ox, oy + 6, sheepGrazeBody, sheepMap)
            fx += z.along; fy += z.down; top += z.down
            let hx = fx - 4
            if z.down > 3 && p.outfit.neck != .none {
                drawPuffGrazeNeck(&c, p.outfit.neck, hx, top, down: z.down); puffNeckDrawn = true      // its head goes in front
            }
            for (r, row) in sheepGrazeHead.enumerated() {
                for (i, ch) in row.enumerated() where ch != "." {
                    for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] where c.get(hx + i + dx, top + r + dy) != 0 { c.set(hx + i + dx, top + r + dy, .outline) }
                }
            }
            c.sprite(hx, top, sheepGrazeHead, sheepMap)
        }
        sheepFace(&c, p, fx, fy)
    }
    return anchors()
}

// MARK: - Outfits & extras

private let hatArt: [Hat: ([String], [Character: Col])] = [
    .topHat: ([".KKKKH.", ".KKKKH.", ".KKKKH.", ".RRRRR.", "HKKKKKH"], ["K": .hatBlack, "H": .hatShine, "R": .hatBand]),
    .crown: (["Y.Y.Y", "YYRYY", "YYYYY"], ["Y": .gold, "R": .ruby]),
    .party: (["..S..", ".SSS.", "..P..", ".PBP.", ".BPB.", "PBPBP"], ["S": .star, "P": .partyPink, "B": .partyBlue]),
    .witch: (["K.......", "hK......", ".hK.....", ".hKk....", ".hKKk...", ".PYPP...", "hKKKKKKk"], ["K": .witch, "k": .witchDark, "h": .witchLight, "P": .witchBand, "Y": .popYellow]),
    .cowboy: (["...CCC...", "..CCCCC..", "..DDDDD..", "C.CCCCC.C", ".CCCCCCC."], ["C": .cowboy, "D": .cowboyDark]),
    .bow: (["PP.PP", "PPDPP", "PP.PP"], ["P": .bowPink, "D": .bowDark]),
    .flower: ([".W.", "WYW", ".W."], ["W": .petal, "Y": .popYellow]),
    .santa: (["......RWW", ".....RRWW", "....RRR..", "...RRRR..", "..RRRRRR.", "WWWWWWWWW"], ["R": .hatBand, "W": .white]),
    .beret: ([".....R...", "..RRRRRR.", ".RlRRRRRR", "RlRRRRRRR", ".ddddddd."], ["R": .berry, "l": .berryLight, "d": .berryDark]),
    .ballcap: (["...BBB....", "..BlBBBB..", ".BlBWWBB..", ".BBBWWBB..", ".ddddddddd"], ["B": .snowCloth, "l": .snowClothLight, "W": .page, "d": .snowClothDark]),
    .chef: ([".WW.W.WW.", "WWWWWWWWW", "WWWSWSWWW", ".WWSWSWW.", ".WWWWWWW.", ".SSSSSSS."], ["W": .white, "S": .hemShade]),
    .garland: ([".P..Y..P.", "PyPYoYPyP", "GPGGYGGPG"], ["P": .bowPink, "y": .popYellow, "Y": .popYellow, "o": .witchBand, "G": .leaf]),
    .straw: (["...SSS...", "..SSsSS..", "..SsSSs..", "..RRRRR..", "SsSSsSSsS"], ["S": .bread, "s": .crust, "R": .heart]),
]

/// Maple's head is wide and round: a cowboy hat with a brim reaching past it either side, and a bigger pink flower that
/// shows against its cream ear rims.
private let hatArtWide: [Hat: ([String], [Character: Col])] = [
    .cowboy: ([".....CCCCC.....", "....CCCCCCC....", "....DDDDDDD....", "CC..CCCCCCC..CC", ".CCCCCCCCCCCCC."], ["C": .cowboy, "D": .cowboyDark]),
    .flower: ([".P.P.", "PPYPP", ".P.P."], ["P": .bowPink, "Y": .popYellow]),
    .chef: (["..WW.WW..", ".WWWWWWW.", ".WWSWSWW.", "..WSWSW..", "..WWWWW..", "..SSSSS.."], ["W": .white, "S": .hemShade]),
    .straw: ([".....SSsSS.....", "....SsSSSsS....", "....RRRRRRR....", "SS..RRRRRRR..SS", ".SsSSsSSSsSSsS."], ["S": .bread, "s": .crust, "R": .heart]),
]

/// Narrower side views of the wide hats, for the goose's small profile head (tips flop backwards).
private let hatArtProfile: [Hat: ([String], [Character: Col])] = [
    .santa: (["WW....", "WRR...", ".RRRR.", ".RRRRR", "WWWWWW"], ["R": .hatBand, "W": .white]),
    .witch: (["K.....", "hK....", ".hK...", ".hKk..", ".PYPP.", "hKKKKk"], ["K": .witch, "k": .witchDark, "h": .witchLight, "P": .witchBand, "Y": .popYellow]),
    .cowboy: (["..CCC..", ".CCCCC.", ".DDDDD.", "CCCCCCC"], ["C": .cowboy, "D": .cowboyDark]),
    .topHat: ([".KKH.", ".KKH.", ".KKH.", ".RRR.", "HKKKH"], ["K": .hatBlack, "H": .hatShine, "R": .hatBand]),
    .beret: (["...R..", ".RRRR.", "RRlRRR", "ddddd."], ["R": .berry, "l": .berryLight, "d": .berryDark]),
    .ballcap: ([".BBB...", "BBlBB..", "BBBBB..", "ddddddd"], ["B": .snowCloth, "l": .snowClothLight, "W": .page, "d": .snowClothDark]),
    .chef: (["WW.WW.", "WWWWWW", ".WSWS.", ".WWWW.", ".SSSS."], ["W": .white, "S": .hemShade]),
    .garland: ([".P.Y.P", "PyPoPy", "GPGYGP"], ["P": .bowPink, "y": .popYellow, "Y": .popYellow, "o": .witchBand, "G": .leaf]),
    .straw: (["..SSs..", ".SsSSS.", ".RRRRR.", "SsSSsSS"], ["S": .bread, "s": .crust, "R": .heart]),
]

/// Pip's own hats, side on, cut to its little head: pulled down over the top of it, with the brim sloping down its brow
/// or running from its ear to its brow, so there's never bare head showing above or a gap under. Each is (rows, colours,
/// the column that goes over the middle of its head).
private let ratHats: [Hat: ([String], [Character: Col], Int)] = [
    .santa: (["...RRRR...", "WWRRRRRR..", "WWRRRRRRR.", "..RRRRRRRR", "..WWWWWWWW", "..gggggggg"],
             ["R": .hatBand, "W": .white, "g": .santaCuff], 6),
    .topHat: ([".KKKKH.", ".KKKKH.", ".KKKKH.", ".RRRRR.", "HKKKKKH"], ["K": .hatBlack, "H": .hatShine, "R": .hatBand], 3),
    .crown: (["Y..Y..Y", "YY.Y.YY", "YYYYYYY", "YRYYYRY"], ["Y": .gold, "R": .ruby], 3),
    .party: (["...S...", "..SSS..", "...P...", "..PBP..", "..BPB..", ".PBPBP.", ".BPBPB."], ["S": .star, "P": .partyPink, "B": .partyBlue], 3),
    .witch: (["hK.......", ".hK......", ".hKk.....", "..hKKk...", "..PYPPP..", "hKKKKKKKk"], ["K": .witch, "k": .witchDark, "h": .witchLight, "P": .witchBand, "Y": .popYellow], 4),
    .cowboy: (["..CC.CC..", "..CCCCC..", "..DDDDD..", "CCCCCCCCC"], ["C": .cowboy, "D": .cowboyDark], 4),
    .bow: (["PP.PP", "PPDPP", "PP.PP"], ["P": .bowPink, "D": .bowDark], 2),
    .flower: ([".P.", "PYP", ".P."], ["P": .bowPink, "Y": .popYellow], 1),
    .beret: (["....R....", "..RRRRRR.", ".RRlRRRRR", "RRlRRRRRR", ".ddddddd."], ["R": .berry, "l": .berryLight, "d": .berryDark], 4),
    .ballcap: (["..BBBB....", ".BBlBBB...", ".BlBBBBB..", ".BBBBBBB..", ".ddddddddd"], ["B": .snowCloth, "l": .snowClothLight, "W": .page, "d": .snowClothDark], 4),
    .chef: (["WW.WW.WW", "WWWWWWWW", ".WWSWSW.", ".WWSWSW.", ".WWWWWW.", ".SSSSSS."], ["W": .white, "S": .hemShade], 4),
    .garland: ([".P..Y..P.", "PyPYoYPyP", "GPGGYGGPG"], ["P": .bowPink, "y": .popYellow, "Y": .popYellow, "o": .witchBand, "G": .leaf], 4),
    .straw: (["...SsS...", "..SSSsS..", "..RRRRR..", "SsSSsSSsS"], ["S": .bread, "s": .crust, "R": .heart], 4),
]

private func drawRatHat(_ c: inout Canvas, _ h: Hat, _ a: Anchors, nightcap: Bool) {
    guard var (rows, map, mid) = ratHats[nightcap ? .santa : h] else { return }
    if nightcap { map["R"] = .cap; map["W"] = .capTrim }
    // nothing of its head sticking up beside the hat, above the brim
    if nightcap || (h != .bow && h != .flower) {
        for y in (a.headTop - 1)..<(a.headTop + a.ratHead) { for x in (a.headX - 4)...(a.headX + 5) where c.get(x, y) == Col.body.rawValue { c.set(x, y, .clear) } }
    }
    let small = !nightcap && (h == .bow || h == .flower)                  // tucked in just in front of its ear
    c.sprite(a.headX - mid - (small ? a.ratHead : 0), a.headTop + (small ? 1 : a.ratHead) - rows.count + 1, rows, map)
}

/// Round nerdy glasses the way the shark wears them: a small round frame of clear glass hugging the eye, the pupil
/// big and dark behind it with a shine, so each lens reads as one big googly eye and the face still shows round it.
/// `x0` is the glass's left column, `px` the pupil's.
private func roundLens(_ c: inout Canvas, _ x0: Int, _ px: Int, _ ey: Int) {
    c.hline(x0, x0 + 2, ey - 3, .frame); c.hline(x0, x0 + 2, ey + 2, .frame)
    for y in (ey - 2)...(ey + 1) { c.set(x0 - 1, y, .frame); c.set(x0 + 3, y, .frame) }
    c.rect(x0, ey - 2, 3, 4, .page)
    c.rect(px, ey - 1, 2, 2, .eye); c.set(px, ey - 1, .white)
}

/// What hangs from a collar side on: a little bell with a shine and its clapper, and a bow with a dark knot.
/// What hangs from a collar: the collar itself and its shaded side, the thing, a shorter one for where there's little room, and its main colour.
struct Pendant {
    let strap: Col, shade: Col, main: Col, rows: [String], small: [String], map: [Character: Col]
    func art(_ room: Int) -> [String] { room > rows.count + 1 ? rows : small }
}

extension Neckwear {
    var pendant: Pendant {
        switch self {
        case .locket: return Pendant(strap: .gold, shade: .cheeseDark, main: .heart, rows: [".G.", "H.H", "HHH", ".H."], small: ["H.H", "HHH", ".H."], map: ["G": .gold, "H": .heart])
        case .tie: return Pendant(strap: .page, shade: .hemShade, main: .snowCloth, rows: ["bBb", ".B.", "BBY", "BYB", "YBB", ".B."], small: ["bBb", "BBY", "YBB", ".B."],
                                  map: ["B": .snowCloth, "b": .snowClothDark, "Y": .popYellow])
        case .medal: return Pendant(strap: .heart, shade: .berryDark, main: .gold, rows: ["HPH", "GGG", "GWG", "GGG"], small: ["GGG", "GWG", "GGG"], map: ["H": .heart, "P": .page, "G": .gold, "W": .page])
        case .sailor: return Pendant(strap: .snowCloth, shade: .snowClothDark, main: .snowCloth, rows: ["BWBWB", "BRBRB", ".RRR.", ".R.R."], small: ["BRBRB", ".RRR.", ".R.R."],
                                     map: ["B": .snowCloth, "W": .page, "R": .heart])
        case .spiked: return Pendant(strap: .collar, shade: .collar, main: .collar, rows: ["."], small: ["."], map: [:])
        default: return Pendant(strap: .collar, shade: .hatBand, main: .gold, rows: sideBell, small: Array(sideBell.dropFirst()), map: bellMap)
        }
    }
    /// The usual one it's drawn as, before `dye`.
    var plain: Neckwear { [.blueScarf, .yellowScarf, .orangeScarf, .candyScarf].contains(self) ? .scarf : self }
}

extension Hat { var plain: Hat { self == .sunflower ? .flower : self == .pinkCowboy ? .cowboy : self == .blueBeret ? .beret : self } }
extension Glasses { var plain: Glasses { switch self { case .gold: return .round; case .violet: return .hearts; case .threeD: return .shades; default: return self } } }

/// The candy scarf: pale stripes, across the way it lies.
private func candy(_ c: inout Canvas, _ was: Canvas, _ main: Col) {
    let red = Col.scarf.rawValue, cream = Col.scarfStripe.rawValue
    func wool(_ x: Int, _ y: Int) -> Bool { let v = was.get(x, y); return v == red || v == cream }
    var left = c.w, top = c.h, last: (x: Int, y: Int)?
    for y in 0..<c.h { for x in 0..<c.w where wool(x, y) {
        left = min(left, x); top = min(top, y)
        if was.get(x, y) == cream && last?.y != y { last = (x, y) }
    } }
    // the end: the columns of its lowest stripe, from just over its first one down
    var end: (l: Int, r: Int, top: Int)?
    if let s = last {
        var r = s.x, y = s.y
        while was.get(r + 1, s.y) == cream { r += 1 }
        for yy in stride(from: s.y, through: top, by: -1) {
            if (s.x...r).allSatisfy({ was.get($0, yy) == cream }) { y = yy } else if !(s.x...r).allSatisfy({ wool($0, yy) }) { break }
        }
        if r - s.x < 4 { end = (s.x, r, y - 1) }
    }
    func hangs(_ x: Int, _ y: Int) -> Bool { end.map { x >= $0.l && x <= $0.r && y >= $0.top } ?? false }
    for y in top..<c.h { for x in left..<c.w where wool(x, y) {
        c.set(x, y, (hangs(x, y) ? (y - top) % 2 == 1 : (x - left) / 2 % 2 == 1) ? .petal : main)
    } }
}

/// Things that are another one in other colours: drawn as the usual one, then dyed.
private func dye(_ c: inout Canvas, _ sp: Species, _ o: Outfit, _ a: Anchors) {
    func swap(_ m: [Col: Col], rows: ClosedRange<Int>? = nil) {
        let to = Dictionary(uniqueKeysWithValues: m.map { ($0.key.rawValue, $0.value.rawValue) })
        for i in c.px.indices where rows?.contains(i / c.w) ?? true { if let v = to[c.px[i]] { c.px[i] = v } }
    }
    let was = c
    func near(_ x: Int, _ y: Int, _ col: Col, _ d: Int) -> Int {
        var n = 0
        for j in -d...d { for i in -d...d where was.get(x + i, y + j) == col.rawValue { n += 1 } }
        return n
    }
    switch o.neck {
    case .blueScarf, .yellowScarf, .orangeScarf, .candyScarf:
        let (main, dark): (Col, Col) = o.neck == .blueScarf ? (.bandana, .snowClothDark) : o.neck == .yellowScarf ? (.popYellow, .cheeseDark) : o.neck == .orangeScarf ? (.bfA, .beakDark) : (.partyPink, .yarnDark)
        for y in 0..<c.h { for x in 0..<c.w where c.get(x, y) == Col.berryDark.rawValue && near(x, y, .scarf, 2) > 0 { c.set(x, y, dark) } }
        if o.neck == .orangeScarf {                 // one plain colour, a little lighter along the top
            for y in 0..<c.h { for x in 0..<c.w where [Col.scarf.rawValue, Col.scarfStripe.rawValue].contains(was.get(x, y)) {
                c.set(x, y, was.get(x, y - 1) == Col.scarf.rawValue || was.get(x, y - 1) == Col.scarfStripe.rawValue ? main : .witchBand)
            } }
        } else if o.neck == .candyScarf { candy(&c, was, main) }
        swap([.scarf: main])
    case .spiked:                                  // a black leather strap going round its neck, steel spikes along it and one in profile at each side
        let line = Col.outline.rawValue, leather = Col.lens
        func room(_ x: Int, _ y: Int) -> Bool {              // on the pet, not on the line round it
            let v = was.get(x, y)
            return v != 0 && (v != line || ![(1, 0), (-1, 0), (0, 1), (0, -1)].contains { was.get(x + $0.0, y + $0.1) == 0 })
        }
        func paint(_ x: Int, _ y: Int, _ col: Col) { if room(x, y) { c.set(x, y, col) } }
        var cells: [(x: Int, y: Int)] = []
        for x in 0..<c.w { for y in 0..<c.h where was.get(x, y) == Col.collar.rawValue { cells.append((x, y)) } }
        let tall = sp == .goose || sp == .giraffe
        guard let l = cells.first?.x, let r = cells.last?.x, let t = cells.map(\.y).min(), let b = cells.map(\.y).max() else { break }
        swap([.collar: leather])
        let back = cells.filter { $0.x == l }.map(\.y)
        if [.ginger, .siamese, .tuxedo, .calico].contains(sp) {      // a slim neck: one even row of studs with leather above and below
            if back.count > 3 {                    // head down: round behind its cheek and under its chin, the spikes out behind it
                for y in back[0]...back[back.count - 1] { paint(l - 1, y, leather) }
                for y in stride(from: back[0] + 1, through: back[back.count - 1] - 1, by: 4) { steelSpike(&c, l - 2, y, -1, 0) }
                break
            }
            func top(_ x: Int) -> Int { cells.first { $0.x >= max(x, l) }?.y ?? cells[cells.count - 1].y }
            var from = l, to = r
            while to - r < 4, room(to + 1, top(to) + 1) { to += 1 }              // out to the edge of its neck
            if b == t { while l - from < 4, room(from - 1, t + 1) { from -= 1 } }
            let flat = (b == t ? from : (from...to).first { top($0) == b } ?? from), loose = room((flat + to) / 2, b + 4)
            var low: [Int: Int] = [:]
            for x in from...to {                   // it hangs in a soft curve: lower in the middle than at the sides
                let side = top(x) < b ? 0 : min(x - flat, to - x)
                let sag = loose && top(x) == b && side > (to - flat < 5 ? 0 : 1) ? 1 : 0, y = top(x) + sag
                if sag > 0 { c.set(x, y - 1, .body) }
                for k in 0...1 { paint(x, y + k, leather) }
                low[x] = y + 2
            }
            // steel spikes standing off it all the way along: down in the middle, out to the sides at its ends
            let mid = (flat + to) / 2, out = b == t ? 0 : 1
            for x in to - flat > 8 ? [mid - 2, mid + 2] : [mid] { steelSpike(&c, x, low[x]!, 0, 1) }
            steelSpike(&c, to + 1 - out, low[to]! - 1, 1, out)
            steelSpike(&c, from - 1 + out, low[from]! - 1, -1, out)
            break
        }
        if sp != .turtle, back.count > 3 {         // head down: the spikes stand out behind it, and the strap goes round a fluffy cheek
            for y in back[0]...back[back.count - 1] {
                if !back.contains(y) { paint(l - 1, y, leather) } else if (y - t) % 3 == 1 { paint(l - 1, y, .page) }
            }
        }
        if b - t > r - l {                         // its neck points forward: the strap stands upright, with a spike up and one down
            if sp == .turtle || back.count < 4 { for y in t...b where (y - t) % 2 == 1 { paint(l, y, .page) } }
            for (y, d) in sp == .turtle ? [(t - 1, -1), (b + 1, 1)] : [] {
                let y = was.get(l, y) == line ? y : y + d
                if was.get(l, y + d) == 0 { c.set(l, y, .lapLight); c.set(l, y + d, .page) }
            }
            break
        }
        let level = b - t < 2, wide = r - l + 1, first = level || sp == .shark ? l : l + 1, studs = max(2, (r - first + 2) / 3)
        let at = Set((0..<studs).map { first + ((r - first + 1) * (2 * $0 + 1)) / (2 * studs) })        // evenly spaced, the same on both sides
        var ends: [(Int, Int)] = []
        for x in l...r {
            guard let top = cells.first(where: { $0.x >= x })?.y else { continue }          // (no gap where its cheek comes down over it)
            let drop = tall && level ? (3 * (x - l) + wide - 1) / (3 * (wide - 1)) : 0      // up on a long neck: lower at its throat than at the back
            if drop > 0 { c.set(x, top, .body) }
            for k in 0...2 where k < 2 || (x > l && x < r) { paint(x, top + drop + k, leather) }
            if x == l || x == r { ends.append((x, top + drop + 1)) }
            if at.contains(x) { paint(x, top + drop + 1, .page); paint(x, top + drop + 2, .lapLight) }
        }
        if !tall {                                 // all the way to the edge of its neck, where its shoulders and chest get wider
            for (e, d) in zip(ends, [-1, 1]) where d > 0 || level { for y in [e.1 - 1, e.1] {
                guard let n = (1...4).first(where: { !room(e.0 + d * $0, y) }), [0, line].contains(was.get(e.0 + d * n, y)) else { continue }
                for i in 1..<max(n, 1) { c.set(e.0 + d * i, y, leather) }
            } }
        }
        guard level, sp != .rat, sp != .parrot, ends.count == 2 else { break }       // the two in profile, straight out at each side
        let out = zip(ends, [-1, 1]).map { e, d in (x: was.get(e.0 + d, e.1) == line ? e.0 + 2 * d : e.0 + d, y: e.1, d: d) }
        guard out.allSatisfy({ q in (0...2).allSatisfy { was.get(q.x + $0 * q.d, q.y) == 0 } }) else { break }
        for q in out { c.set(q.x, q.y, .lapLight); c.set(q.x + q.d, q.y, .page) }
    default: break
    }
    let eyes = a.eyes.map(\.1), rows = max(0, (eyes.min() ?? 0) - 5)...max(0, (eyes.max() ?? 0) + 6)
    switch o.glasses {
    case .gold: swap(sp == .siamese || sp == .fox ? [.frame: .gold, .ring: .gold] : [.frame: .gold])
    case .violet: swap([.lensPink: .note], rows: rows)
    case .threeD where a.eyes.count == 1:          // side on: the card runs back over its cheek, the far lens peeks out in front
        var t = c.h, b = -1
        for y in rows where y < c.h { for x in 0..<c.w where was.get(x, y) == Col.lens.rawValue { t = min(t, y); b = max(b, y) } }
        guard b >= 0 else { break }
        if b - t > 4 {                             // from above: a lens on each side of its head
            for y in t...b { for x in 0..<c.w where was.get(x, y) == Col.lens.rawValue { c.set(x, y, 2 * y < t + b ? .popRed : .partyBlue) } }
            swap([.frame: .page])
            break
        }
        let dark = [.goose, .rat, .parrot].contains(sp), card: Col = dark ? .lens : .page       // (white wouldn't show on white, nor by the parrot's beak; the goose's head has no room for its top edge)
        func solid(_ x: Int, _ y: Int) -> Bool { let v = was.get(x, y); return v != 0 && v != Col.outline.rawValue }
        swap([.frame: .body])
        // seen side on there's only the near lens, over its eye (the far one is hidden behind its face), and the arm runs back to
        // its ear: level, or up from its nose (the mouse, a grazing giraffe)
        let ex = a.eyes[0].0 - (sp == .shark ? 1 : 0), ey = a.eyes[0].1, up = sp == .rat || sp == .giraffe && a.neck.1 < ey ? 1 : 0
        let rows = sp == .shark ? ["CCCCC", "RRRRC", "RRRRC", "CCCCC"] : sp == .goose ? ["....", ".RRC", "CRRC", ".CCC"] : ["CCCC", "RRRC", "RRRC", "CCCC"]
        for (j, row) in rows.enumerated() { for (i, ch) in row.enumerated() where ch != "." && (solid(ex - 1 + i, ey - 1 + j) || dark && was.get(ex - 1 + i, ey - 1 + j) != 0) {
            c.set(ex - 1 + i, ey - 1 + j, ch == "R" ? .popRed : card)
        } }
        for i in 1...4 {
            let y = ey - up * ((i + 1) / 2)
            guard solid(ex - 1 - i, y) else { break }         // no further than the edge of its head
            c.set(ex - 1 - i, y, card)
        }
    case .threeD:                                  // white card, one lens red, the other blue
        let mid = a.eyes.count == 2 ? (a.eyes[0].0 + a.eyes[1].0 + 1) / 2 : c.w
        for y in rows where y < c.h { for x in 0..<c.w where was.get(x, y) == Col.lens.rawValue {
            c.set(x, y, x > mid ? .partyBlue : .popRed)
            let up = was.get(x, y - 1)
            if up != 0 && up != Col.lens.rawValue && up != Col.outline.rawValue { c.set(x, y - 1, .page) }
        } }
        swap([.frame: .page])
    default: break
    }
    switch o.hat {
    case .sunflower:
        for y in 0..<min(c.h, max(0, a.headTop + 6)) { for x in 0..<c.w {       // (its petals are pink on white pets and big heads)
            let v = was.get(x, y)
            if v == Col.popYellow.rawValue && near(x, y, .petal, 1) + near(x, y, .bowPink, 1) > 1 { c.set(x, y, .cookieDark) }
            if v == Col.petal.rawValue || v == Col.bowPink.rawValue && near(x, y, .popYellow, 3) > 0 { c.set(x, y, .popYellow) }
        } }
    case .blueBeret: swap([.berry: .partyBlue, .berryLight: .page, .berryDark: .bandana], rows: 0...(sp == .shark ? c.h : max(0, a.eyes.map(\.1).min() ?? 0)))     // (not a scarf's shade further down)
    case .pinkCowboy: swap([.cowboy: .bowPink, .cowboyDark: .bowDark])
    default: break
    }
}

let sideBell = [".G.", "WGG", "GGG", ".K."], sideBow = ["XX.XX", "XXDXX", "XX.XX"]
let bellMap: [Character: Col] = ["G": .gold, "W": .white, "K": .outline], bowMap: [Character: Col] = ["X": .ruby, "D": .berryDark]

/// One steel spike on a leather collar, its base at (x, y) against the strap, pointing the way (dx, dy) goes.
func steelSpike(_ c: inout Canvas, _ x: Int, _ y: Int, _ dx: Int, _ dy: Int) {
    let art: [String], at: (Int, Int)
    switch (dx, dy) {
    case (0, _): art = ["sss", ".W."]; at = (x - 1, y)
    case (-1, 0): art = [".s", "Ws", ".s"]; at = (x - 1, y - 1)
    case (1, 0): art = ["s.", "sW", "s."]; at = (x, y - 1)
    case (-1, _): art = ["s.", "Ws"]; at = (x - 1, y)
    default: art = [".s", "sW"]; at = (x, y)
    }
    pinOn(&c, at.0, at.1, art, ["W": .page, "s": .lapLight], strap: .lens)
}

/// Draws a small thing worn over the coat with a line round it wherever it lies on the pet, so it stays clear on a coat
/// of its own colour (a gold bell on the giraffe, a red bow on the parrot). Past the pet, the usual line goes on later.
/// `strap`: the colour of what it hangs from, which it joins on to.
func pinOn(_ c: inout Canvas, _ x: Int, _ y: Int, _ rows: [String], _ map: [Character: Col], strap: Col? = nil) {
    let art = rows.map(Array.init), last = c.h - 2
    func has(_ i: Int, _ j: Int) -> Bool { j >= 0 && j < art.count && i >= 0 && i < art[j].count && map[art[j][i]] != nil }
    for j in -1...art.count where y + j <= last {
        for i in -1...(art.map(\.count).max() ?? 0) {
            if has(i, j) { c.set(x + i, y + j, map[art[j][i]]!); continue }
            let under = c.get(x + i, y + j)
            guard under != 0, has(i - 1, j) || has(i + 1, j) || has(i, j - 1) || has(i, j + 1) else { continue }
            if under == strap?.rawValue { continue }
            c.set(x + i, y + j, .outline)
        }
    }
}

/// Neckwear on a cat, a dog, the fox or the red panda stood or lying side on. Its face is towards you but its body runs
/// off to the left, so what it wears goes round that neck: from the nape behind its head, down and forward to its
/// chest, and stops there, with the bow, the bell or the bandana's point at the front of its chest.
private func drawSideNeck(_ c: inout Canvas, _ n: Neckwear, _ a: Anchors) {
    let (nx, ny) = a.neck, floor = c.h - 2
    func fur(_ x: Int, _ y: Int) -> Bool { let v = c.get(x, y); return v != 0 && v != Col.outline.rawValue }
    var chest = nx - 3
    while chest < nx + 1 && !fur(chest + 1, min(floor, ny + 1)) { chest += 1 }          // sitting down, its back drops away behind its head
    while chest < nx + 4 && fur(chest + 1, min(floor, ny + 1)) { chest += 1 }
    let nape = nx - 6
    func lift(_ x: Int) -> Int { x <= nx - 5 ? -1 : 0 }
    func band(_ k: Int, from: Int, to: Int, _ col: Col, loose: Bool = false) {
        guard from <= to else { return }
        for x in from...to where ny + lift(x) + k <= floor && (loose || fur(x, ny + lift(x) + k)) { c.set(x, ny + lift(x) + k, col) }
    }
    let room = floor - ny
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        // wound round, fuller than its neck at the nape and the chest, one end hanging down over its shoulder
        band(0, from: nape, to: chest, .scarf); band(1, from: nape, to: chest + 1, .scarf, loose: true)
        band(2, from: nape + 1, to: chest, .berryDark, loose: true)
        if room >= 5 { pinOn(&c, nx - 4, ny + 2, ["RR", "RR", "SS", "RR"], ["R": .scarf, "S": .scarfStripe], strap: .scarf) }
    case .bowtie:
        band(0, from: nape, to: chest, .ruby)
        pinOn(&c, chest - 3, ny + (room >= 3 ? 1 : 0), sideBow, bowMap)
    case .bell:
        band(0, from: nape, to: chest, .collar)
        pinOn(&c, chest - 2, ny + 1, room >= 5 ? sideBell : Array(sideBell.dropFirst()), bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant, art = k.art(room)
        band(0, from: nape, to: chest, k.strap)
        pinOn(&c, (room < 6 ? min(chest, nx) : chest) - 1 - art[0].count / 2, ny + 1, art, k.map, strap: k.strap)
    case .bandana:
        band(0, from: nape, to: chest, .bandana); band(1, from: nape, to: chest, .bandana)
        pinOn(&c, chest - 4, ny + 2, room >= 4 ? ["BBWBB", ".BBB.", "..B.."] : ["BBWBB", ".BBB."], ["B": .bandana, "W": .white], strap: .bandana)
    }
}

/// Neckwear on a cat, a dog, the fox or the red panda with its head down at its food, the way it sits on real ones: snug
/// behind the ears and cheek, round under the jaw, and whatever hangs from it straight down from the throat, in front
/// of the front legs. `hx`, `ht`: the top left of its head, which is drawn over this afterwards.
private func drawEatingNeck(_ c: inout Canvas, _ n: Neckwear, _ hx: Int, _ ht: Int, wide: Bool, flop: Bool) {
    let x0 = hx - (wide ? 1 : 0) - (flop ? 1 : 0), y0 = ht + (wide ? 1 : 0)
    let floor = c.h - 2
    // from the nape down behind the cheek and under the jaw: `thick` cells out from the head
    func wrap(_ thick: Int, _ col: Col, _ under: Col) {
        for k in 0..<thick {
            let shade = k == thick - 1 ? under : col
            for y in (y0 + k / 2)...(y0 + 5) { c.set(x0 - 1 - k, y, shade) }
            c.set(x0 - k, y0 + 6, shade)
            for x in (x0 + 1 - k)...(hx + 6 - k) where y0 + 7 + k <= floor { c.set(x, y0 + 7 + k, shade) }
        }
    }
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        wrap(3, .scarf, .berryDark); c.rect(x0 - 2, y0 + 5, 3, 3, .scarf)
        pinOn(&c, x0 - 2, y0 + 7, ["RRR", "SSS", "RRR"], ["R": .scarf, "S": .scarfStripe], strap: .scarf)
    case .bowtie:
        wrap(1, .ruby, .ruby)
        pinOn(&c, hx, y0 + 7, sideBow, bowMap)
    case .bell:
        wrap(1, .collar, .collar)
        pinOn(&c, hx + 1, y0 + 7, sideBell, bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        wrap(1, k.strap, k.strap)
        pinOn(&c, hx + 2 - k.small[0].count / 2, y0 + 7, k.small, k.map, strap: k.strap)
    case .bandana:
        wrap(2, .bandana, .bandana); c.rect(x0 - 2, y0 + 4, 3, 3, .bandana)
        pinOn(&c, x0 - 1, y0 + 7, ["BBBWBBB", ".BWBBB.", "..BBB.."], ["B": .bandana, "W": .white], strap: .bandana)
    }
}

/// Neckwear on a cat or a dog curled up asleep, its chin resting on it: from the nape behind its cheek, round under the
/// jaw and up the other side, with whatever hangs from it under its chin, on its paws. `hx`, `ht`: the top left of its
/// head, which is drawn over this afterwards; `chin`: the head's last row.
private func drawCurledNeck(_ c: inout Canvas, _ n: Neckwear, _ hx: Int, _ ht: Int, chin: Int) {
    let floor = c.h - 3, y = ht + chin                                       // (what hangs from it may lie over its tail, the row below)
    // hugging the jaw, `thick` cells out from it
    func wrap(_ thick: Int, _ col: Col, _ under: Col) {
        for k in 0..<thick {
            let shade = k == thick - 1 ? under : col
            for (a, b, dy) in [(-1, -1, -3), (-1, -1, -2), (0, 0, -1), (1, 1, 0), (2, 6, 1), (7, 7, 0), (8, 8, -1)] {
                for x in a...b where y + dy + k <= floor && c.get(hx + x, y + dy + k) != 0 { c.set(hx + x, y + dy + k, shade) }
            }
        }
    }
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        wrap(1, k.strap, k.strap)
        pinOn(&c, hx + 4 - k.small[0].count / 2, y + 1, Array(k.small.prefix(3)), k.map, strap: k.strap)
    case .scarf:
        wrap(3, .scarf, .berryDark)
        pinOn(&c, hx - 1, y + 1, ["RRR", "SSS", "RRR"], ["R": .scarf, "S": .scarfStripe], strap: .scarf)
    case .bowtie:
        wrap(1, .ruby, .ruby)
        pinOn(&c, hx + 2, y + 1, sideBow, bowMap); c.set(hx + 4, y + 1, .outline)      // (the gap between its loops)
    case .bell:
        wrap(1, .collar, .collar)
        pinOn(&c, hx + 3, y + 1, Array(sideBell.dropLast()), bellMap, strap: .collar)
    case .bandana:
        wrap(2, .bandana, .bandana)
        pinOn(&c, hx + 1, y + 1, ["BBBBBBB", ".BWBBB.", "..BBB.."], ["B": .bandana, "W": .white], strap: .bandana)
    }
}

/// Neckwear on a pet whose face is towards you: always a band that goes right round the neck, from one edge of it to the
/// other, with whatever hangs from it in the middle, under the chin.
private func drawFrontNeck(_ c: inout Canvas, _ n: Neckwear, _ a: Anchors, prop: Prop) {
    guard n != .none, a.neck.0 >= 0 else { return }
    let ny = a.neck.1, floor = c.h - 2
    if prop == .book && floor - ny < 6 { return }                          // head down over its book: the pages hide its neck
    let L = a.neck.0 - (a.evenNeck ? 5 : 4), R = a.neck.0 + 4             // as wide as its head
    func fur(_ x: Int, _ y: Int) -> Bool { let v = c.get(x, y); return v != 0 && v != Col.outline.rawValue }
    // whatever it's holding or reading stays in front
    var held: Set<Col> = [.lapDark, .lapLight, .popRed, .popCream, .popYellow, .handle]
    if prop == .book { held.formUnion([.page, .pageRed, .bookCover, .ink2, .outline]) }
    let inFront = prop == .none ? [] : Set(held.map { $0.rawValue })
    func put(_ x: Int, _ y: Int, _ col: Col) { if y <= floor && !inFront.contains(c.get(x, y)) { c.set(x, y, col) } }
    func stamp(_ rows: [String], _ x: Int, _ y: Int, _ map: [Character: Col]) {
        for (j, row) in rows.enumerated() { for (i, ch) in row.enumerated() { if let col = map[ch] { put(x + i, y + j, col) } } }
    }
    // the strap of a collar, bow tie or bandana: along the neck as far as it goes, the ends in shade where they turn
    func strap(_ y: Int, _ col: Col, _ dark: Col) {
        var l = a.neck.0 - 1, r = a.neck.0 + 1
        while l > L && fur(l - 1, y) { l -= 1 }
        while r < R && fur(r + 1, y) { r += 1 }
        for x in l...r { put(x, y, x == l || x == r ? dark : col) }
    }
    let mid = a.neck.0 - (a.evenNeck ? 1 : 0), even = a.evenNeck
    let room = floor - ny                                                 // lying with its chin on the floor: just the strap
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        // wound round, a little fuller than the neck, darker underneath where it tucks under, one end hanging down
        for x in L...R { put(x, ny, .scarf); put(x, ny + 1, x == L || x == R ? .berryDark : .scarf) }
        for x in (L + 1)...(R - 1) { put(x, ny + 2, .berryDark) }
        if room >= 5 { stamp(["RR", "RR", "SS", "RR", "dd"], L + 1, ny + 2, ["R": .scarf, "S": .scarfStripe, "d": .berryDark]) }
    case .bowtie:
        strap(room >= 2 ? ny + 1 : ny, .ruby, .bowDark)
        if room >= 2 { stamp(even ? ["XX..XX", "XXDDXX", "XX..XX"] : ["XX.XX", "XXDXX", "XX.XX"], mid - 2, ny, ["X": .ruby, "D": .bowDark]) }
    case .bell:
        strap(ny, .collar, .hatBand)
        if room >= 4 && !even && prop == .none { pinOn(&c, mid - 1, ny + 1, sideBell, bellMap, strap: .collar) }
        else if room >= 2 { stamp(even ? ["GGGG", "GGGG", ".KK."] : ["GGG", "GGG", ".K."], mid - 1, ny + 1, ["G": .gold, "K": .outline]) }
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant, art = k.art(prop == .none ? room : min(room, 5))
        strap(ny, k.strap, k.shade)
        if prop == .none { pinOn(&c, mid - art[0].count / 2, ny + 1, art, k.map, strap: k.strap) } else { stamp(art, mid - art[0].count / 2, ny + 1, k.map) }
    case .bandana:
        strap(ny, .bandana, .bandana)
        if room >= 1 { strap(ny + 1, .bandana, .bandana); put(mid - 2, ny + 1, .white) }
        if room >= 3 { stamp(even ? ["BBBBBB", ".BBWB.", "..BB.."] : ["BBBBB", ".BBW.", "..B.."], mid - 2, ny + 2, ["B": .bandana, "W": .white]) }
    }
}

/// Neckwear on the goose: a band straight across its long neck whichever way it bends, and whatever hangs from it at its throat.
private func drawGooseNeck(_ c: inout Canvas, _ n: Neckwear, _ t: (x: Double, y: Double, dx: Double, dy: Double, r: Double)) {
    let floor = c.h - 2
    /// `from`, `to`: along the neck, toward its head; `wide`: past its sides.
    func band(_ from: Double, _ to: Double, _ col: Col, wide: Double = 0) {
        for y in max(0, Int(t.y) - 7)...min(floor, Int(t.y) + 7) { for x in max(0, Int(t.x) - 7)...min(c.w - 1, Int(t.x) + 7) {
            let px = Double(x) - t.x, py = Double(y) - t.y, along = px * t.dx + py * t.dy, across = abs(px * t.dy - py * t.dx)
            if along >= from && along < to && across <= t.r + 0.3 + wide { c.set(x, y, col) }
        } }
    }
    let fx = Int((t.x - t.dy * t.r).rounded()), fy = Int((t.y + t.dx * t.r).rounded())          // its throat
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        band(-1.6, -0.5, .berryDark); band(-0.5, 1.6, .scarf, wide: 0.6)
        let x = Int((t.x - t.dy * 0.8).rounded()) - 1, y = Int((t.y + t.dx * 0.8).rounded()) + 1
        pinOn(&c, x, y, Array(["RRR", "RRR", "SSS", "RRR", "R.R"].prefix(max(0, floor - y + 1))), ["R": .scarf, "S": .scarfStripe], strap: .scarf)
    case .bowtie: band(-0.5, 0.5, .ruby); pinOn(&c, fx - 1, fy - 1, sideBow, bowMap)
    case .bell: band(-0.5, 0.5, .collar); pinOn(&c, fx - 1, fy + 1, sideBell, bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant, art = k.art(floor - fy)
        band(-0.5, 0.5, k.strap); pinOn(&c, fx - art[0].count / 2, fy + 1, art, k.map, strap: k.strap)
    case .bandana: band(-1, 1, .bandana); pinOn(&c, fx - 2, fy + 1, ["BBWB", "BBB.", ".B.."], ["B": .bandana, "W": .white], strap: .bandana)
    }
}

/// A dark or heart lens over an eye: as wide and as tall as the eye drawn there needs, so none of it peeks out.
func lensBox(_ c: Canvas, _ ex: Int, _ ey: Int) -> (x: Int, y: Int, w: Int, h: Int) {
    let ink = [Col.eye.rawValue, Col.eyeHi.rawValue]
    var x0 = ex - 1, x1 = ex + 1, y0 = ey, y1 = ey + 1
    for y in (ey - 2)...(ey + 3) { for x in (ex - 2)...(ex + 2) where ink.contains(c.get(x, y)) {
        x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
    } }
    return (x0, y0, x1 - x0 + 1, y1 - y0 + 1)
}

func drawExtras(_ c: inout Canvas, _ p: Pose, _ a: Anchors) {
    defer { if p.thinking { drawThinking(&c, p, a) } }
    let o = p.outfit
    let hx = a.headX, top = a.headTop
    let half = a.headW / 2
    let (nx, ny) = a.neck
    // side on (facing right), the neck is narrow: fit the neckwear to it, wrapped round from outline to outline, with the
    // bow, bell or bandana's point at the throat
    var l = nx, r = nx
    func inside(_ x: Int) -> Bool { let v = c.get(x, ny); return v != 0 && v != Col.outline.rawValue }
    if a.profile {
        while l > nx - 4 && inside(l - 1) { l -= 1 }
        while r < nx + 4 && inside(r + 1) { r += 1 }
    }
    var neck = o.neck
    if a.woolly && neck != .none { drawPuffNeck(&c, neck, a); neck = .none }
    if let t = a.throat {
        let bare = c
        drawGooseNeck(&c, neck, t); neck = .none
        for (i, s) in gooseHead.enumerated() { for x in (hx - 3 + s.0)...(hx + 6) where bare.get(x, top + i) != 0 {       // never over its face
            c.set(x, top + i, Col(rawValue: bare.get(x, top + i))!)
        } }
    }
    if !a.profile { drawFrontNeck(&c, neck, a, prop: p.prop); neck = .none }
    switch neck {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        // wound right round it, a little fuller than the neck, darker where it turns under, one end down its back
        c.hline(l, r, ny, .scarf)
        c.hline(l - 1, r + 1, ny + 1, .scarf)
        c.hline(l, r, ny + 2, .berryDark)
        c.rect(l - 2, ny + 2, 2, 3, .scarf); c.hline(l - 2, l - 1, ny + 3, .scarfStripe); c.hline(l - 2, l - 1, ny + 5, .berryDark)
    case .bowtie:
        c.hline(l, r, ny + 1, .ruby)
        pinOn(&c, r - 1, ny, sideBow, bowMap)
    case .bell:
        c.hline(l, r, ny, .collar)
        pinOn(&c, r, ny + 1, sideBell, bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = neck.pendant, art = k.art(c.h - 2 - ny)
        c.hline(l, r, ny, k.strap)
        pinOn(&c, r - art[0].count / 2, ny + 1, art, k.map, strap: k.strap)
    case .bandana:
        // folded round the whole neck, its point hanging at the throat
        c.rect(l, ny, r - l + 1, 2, .bandana)
        c.set(r - 1, ny + 1, .white)
        c.hline(r - 2, r + 1, ny + 2, .bandana); c.hline(r - 1, r + 1, ny + 3, .bandana); c.set(r, ny + 4, .bandana)
    }
    let lenses = a.eyes.map { lensBox(c, $0.0, $0.1) }
    for ((ex, ey), b) in zip(a.eyes, lenses) {
        if a.profile {
            switch o.glasses {
            case .none, .gold, .violet, .threeD: break
            case .shades: c.rect(b.x, b.y, b.w, b.h, .lens); c.hline(ex - 3, b.x - 1, ey, .frame)
            case .hearts: c.rect(b.x, b.y, b.w, b.h, .lensPink); c.set(ex, b.y + b.h, .lensPink); c.hline(ex - 3, b.x - 1, ey, .frame)
            case .round: roundLens(&c, ex, ex + 1, ey + 1); c.hline(ex - 4, ex - 2, ey, .frame)
            }
        } else {
            switch o.glasses {
            case .none, .gold, .violet, .threeD: break
            case .shades: c.rect(b.x, b.y, b.w, b.h, .lens)
            case .hearts: c.rect(b.x, b.y, b.w, b.h, .lensPink); c.hline(b.x + 1, b.x + b.w - 2, b.y + b.h, .lensPink)
            case .round:
                // the left lens's glass starts at its eye, the right one's a cell before, so they meet in the middle,
                // and both pupils look in towards its nose
                if (a.eyes.first?.0 ?? ex) == ex { roundLens(&c, ex, ex + 1, ey) } else { roundLens(&c, ex - 1, ex - 1, ey) }
            }
        }
    }
    if !a.profile && o.glasses != .none, a.eyes.count == 2 {
        let round = o.glasses == .round, l = round ? a.eyes[0].0 + 4 : lenses[0].x + lenses[0].w, r = round ? a.eyes[1].0 - 3 : lenses[1].x - 1
        if l <= r { c.hline(l, r, a.eyes[0].1, .frame) }                    // the bridge, when there's a gap for one
    }
    if p.phones {
        let band = o.hat == .none || p.nightcap        // with a hat on, the band goes under it: only the pads show
        if a.profile {
            if band { c.hline(hx - 2, hx + 2, top - 1, .phones) }
            c.rect(hx - 2, top + 1, 2, 3, .phonesPad)
            c.set(hx - 2, top, .phones)
        } else if a.wideHead {
            // an alice band behind its big ears: it shows between them, the ears in front, and the cups sit on the
            // outsides of the ear bases
            if band {
                for x in (hx - half + 1)...(hx + half - 1) where [0, Col.body.rawValue].contains(c.get(x, top - 1)) { c.set(x, top - 1, .phones) }
            }
            c.rect(hx - half - 2, top - 1, 2, 3, .phonesPad); c.rect(hx + half + 1, top - 1, 2, 3, .phonesPad)
        } else {
            // a cat's or the fox's ears stand up behind the band (the bat's big ones stay as they are), which lies close on its head and is round at the corners
            func own(_ x: Int, _ y: Int) -> Bool { let v = c.get(x, y); return v != 0 && v != Col.outline.rawValue }
            let eared = a.ownEars && (1...half).contains { own(hx - $0, top - 2) } && (1...half).contains { own(hx + $0, top - 2) }
            if eared {
                if band {                              // its ears a cell higher, so all of them shows over the band
                    for y in (top - 4)...(top - 2) { for x in (hx - half)...(hx + half) where own(x, y + 1) || own(x, y) { c.set(x, y, Col(rawValue: c.get(x, y + 1)) ?? .clear) } }
                    c.hline(hx - half, hx + half, top - 1, .phones)
                }
                c.set(hx - half - 1, top, .phones); c.set(hx + half + 1, top, .phones)
            } else {
                // (down on its head where no ears of its own lift it)
                let low = band && !(hx - half...hx).contains { c.get($0, top - 1) != 0 && c.get($0, top - 1) != Col.outline.rawValue }
                if band { c.hline(hx - half - 1, hx + half + 1, top - (low ? 1 : 2), .phones) }
                c.rect(hx - half - 1, top - (band ? 1 : 0), 1, band ? 2 : 1, .phones); c.rect(hx + half + 1, top - (band ? 1 : 0), 1, band ? 2 : 1, .phones)
            }
            c.rect(hx - half - 2, top + 1, 2, 3, .phonesPad); c.rect(hx + half + 1, top + 1, 2, 3, .phonesPad)
        }
    }
    if p.nightcap && a.woolly { drawPuffNightcap(&c, a); return }
    if a.ratHead > 0 && (p.nightcap || o.hat != .none) { drawRatHat(&c, o.hat, a, nightcap: p.nightcap); return }
    if p.nightcap {
        let l = a.profile ? hx - 2 : hx - half + 1
        // pulled down snug: no gap between the brim and the head
        var gap = 99
        for x in l...(l + (a.profile ? 5 : 7)) where gap > 0 {
            var d = 0
            while d < 6 && c.get(x, top + d) == 0 { d += 1 }
            gap = min(gap, d)
        }
        let small = a.profile && a.headW == 7                     // the goose: down over its crown, no wider than its head
        let top = (gap > 0 && gap < 6 ? top + gap : top) + a.hatDrop + (small ? 1 : 0)
        c.hline(l, l + (small ? 4 : a.profile ? 5 : 7), top - 1, .capTrim)
        c.hline(l, l + (small ? 3 : a.profile ? 4 : 6), top - 2, .cap)
        c.hline(l - 1, l + 3, top - 3, .cap)
        c.hline(l - 2, l + 1, top - 4, .cap)
        c.rect(l - 4, top - 4, 2, 2, .capTrim)
        return
    }
    if a.profile && a.headW == 7 && o.hat == .santa {
        // the goose's: pulled down over its crown, a shaded cuff so the white doesn't run into its white head, the tip flopping back
        c.sprite(hx - 6, top - 5, ["....RRR...", "..RRRRRR..", "WWDRRRRRR.", "WWDDRRRRR.", "...WWWWWW.", "...CCCCCC."],
                 ["R": .hatBand, "D": .santaDark, "W": .white, "C": .santaCuff])
        return
    }
    if a.woolly && o.hat != .none { if p.hatPlay == nil { drawPuffHat(&c, o.hat, a) }; return }        // in play: drawHatInPlay
    if o.hat == .garland && a.browCrown {
        let on = [Col.eye, .eyeHi, .frame, .ring, .page, .white, .lens, .lensPink].map(\.rawValue)      // wide eyes and glasses reach up to it: they stay in front
        let y0 = top - (c.get(hx - 3, top) == Col.frame.rawValue ? 2 : 1)      // big round ones: it sits a row higher
        let map: [Character: Col] = a.orangeFur ? ["P": .page, "y": .popYellow, "Y": .partyBlue, "o": .page, "G": .leafDark] : hatArt[.garland]!.1
        for (y, row) in [".P...Y...P.", "PyPGYoYGPyP", ".PGGGYGGGP."].enumerated() { for (x, ch) in row.enumerated() {
            if let col = map[ch], !on.contains(c.get(hx - 5 + x, y0 + y)) { c.set(hx - 5 + x, y0 + y, col) }
        } }
        return
    }
    guard o.hat != .none, let (rows, map) = (a.profile ? hatArtProfile[o.hat] : nil) ?? (a.wideHead ? hatArtWide[o.hat] : nil) ?? hatArt[o.hat] else { return }
    let w = rows.map { $0.count }.max() ?? 0
    var x0: Int, y0: Int
    switch o.hat {
    case .bow: x0 = a.profile ? hx - 4 : hx + 1; y0 = a.profile ? top - 1 : top - 3
    case .flower where a.wideHead: x0 = hx - half - 1; y0 = top - 4                  // on its left ear
    case .flower: x0 = a.profile ? hx - 1 : hx - half - 1; y0 = a.profile ? top - 2 : top - 3
    default:
        x0 = (a.profile ? hx - 1 : hx) - w / 2
        y0 = top - rows.count
    }
    // seat it: no gap under the hat, and (bows and flowers aside, which sit to one side) centred on the head beneath
    x0 += a.hatDX
    let art = rows.map(Array.init)
    func seat() {
        var gap = 99
        for col in 0..<w {
            guard let r = art.indices.last(where: { col < art[$0].count && art[$0][col] != "." }) else { continue }
            var d = 0
            while d < 6 && c.get(x0 + col, y0 + r + 1 + d) == 0 { d += 1 }
            gap = min(gap, d)
        }
        if gap > 0 && gap < 6 { y0 += gap }
    }
    seat()
    if o.hat != .bow && o.hat != .flower {
        let yb = y0 + art.count, mid = x0 + w / 2
        if a.hatFit && c.get(mid, yb) != 0 {
            var l = mid, r = mid
            while l > mid - 12 && c.get(l - 1, yb) != 0 { l -= 1 }
            while r < mid + 12 && c.get(r + 1, yb) != 0 { r += 1 }
            let shift = Int((Double(l + r - (2 * x0 + w - 1)) / 2).rounded())
            if shift != 0 && abs(shift) <= 3 { x0 += shift; seat() }
        }
    }
    if a.profile && a.headW == 7 && ![.bow, .flower].contains(o.hat) { y0 += 1 }       // the goose: down snug on its small round head
    if a.hatDrop > 0 && o.hat == .flower { c.sprite(x0, y0 + 1, rows, ["W": .bowPink, "Y": .popYellow]); return }   // (white on white fur wouldn't show)
    c.sprite(x0, y0 + (o.hat == .bow ? 0 : a.hatDrop), rows, map)
}

// MARK: - Bat

/// Drawn standing on its feet; on the top edge the whole picture is turned over, so it hangs head-down.
/// Wings wrap the body at rest and spread (flapping with `phase`) when it flies, is thrown or is held.
private func drawBat(_ c: inout Canvas, _ p: Pose, cx: Int) -> Anchors {
    let g = c.h - 2
    var cx = cx
    let flying = [.leap, .held, .fly, .umbrella, .squash].contains(p.stance)
    let wig = p.stance == .walk ? (sin(p.phase) > 0 ? 1 : 0) : 0
    let bodyTop: Int; var ht: Int
    if flying {
        bodyTop = g - 14
        ht = bodyTop - 7
        // wings: from the shoulders out to the tips, with a scalloped trailing edge and finger bones
        let lift = 0.15 + 0.5 * sin(p.phase)
        let sy = bodyTop + 1
        for dx in 0...14 {
            let top = sy - Int((Double(dx) * lift).rounded())
            let depth = max(1, 9 - dx / 2 - (dx % 5 == 4 ? 3 : 0))
            for y in top...(top + depth) {
                let col: Col = y == top || (dx % 5 == 0 && dx > 0) ? .wingDark : .wing
                c.set(cx + 4 + dx, y, col)
                c.set(cx - 5 - dx, y, col)
            }
        }
        c.spans(cx, bodyTop, [(-4, 3), (-4, 3), (-5, 4), (-5, 4), (-5, 4), (-5, 4), (-4, 3), (-4, 3), (-3, 2), (-2, 1)], .body)
        c.spans(cx, bodyTop + 1, [(-2, 1), (-3, 2), (-3, 2), (-3, 2), (-2, 1)], .belly)
        c.set(cx - 2, bodyTop + 10, .mark); c.set(cx + 1, bodyTop + 10, .mark)
    } else {
        // hanging: a round bundle of wings wrapped like a cloak, feet gripping
        bodyTop = g - 13 + wig
        ht = bodyTop - 7
        c.spans(cx, bodyTop, [(-5, 4), (-6, 5), (-6, 5), (-6, 5), (-6, 5), (-6, 5), (-6, 5), (-6, 5), (-5, 4), (-5, 4), (-4, 3), (-2, 1)], .wing)
        for y in (bodyTop + 1)...(bodyTop + 9) { c.set(cx - 4, y, .wingDark); c.set(cx + 3, y, .wingDark) }
        c.spans(cx, bodyTop, [(-2, 1), (-3, 2), (-3, 2), (-2, 1), (-1, 0)], .belly)
        c.set(cx - 2, g, .mark); c.set(cx - 2, g - 1, .mark); c.set(cx + 1, g, .mark); c.set(cx + 1, g - 1, .mark)
        // still hanging on by its feet, a wing (or both) unwrapped and stretched out to the side
        for (side, bit) in [(1, 1), (-1, 2)] where p.wings & bit != 0 {
            let x0 = side > 0 ? cx + 5 : cx - 6
            for dx in 0...13 {
                let top = bodyTop + 1 - Int((Double(dx) * (0.75 * p.fan - 0.2)).rounded())
                let depth = max(1, 9 - dx / 2 - (dx % 5 == 4 ? 3 : 0))
                for y in top...(top + depth) { c.set(x0 + side * dx, y, y == top || (dx % 5 == 0 && dx > 0) ? .wingDark : .wing) }
            }
        }
    }
    if !flying && p.prop == .none { cx += p.headDX; ht += p.headDY }          // looking round, or bent to a wing it's licking
    // head (flowing into the body) and big ears; under a hat the ears tip out to the sides so the hat sits on the head
    c.spans(cx, ht, [(-3, 2), (-4, 3), (-5, 4), (-5, 4), (-5, 4), (-5, 4), (-5, 4)], .body)
    let hatted = p.outfit.hat != .none || p.nightcap
    let ears: [(Int, Int)] = hatted ? [(-8, -7), (-7, -5), (-6, -4), (-5, -4)] : [(-4, -4), (-5, -4), (-5, -3), (-5, -3), (-5, -2), (-5, -2)]
    let earTop = hatted ? ht - 1 : ht - 6
    for (i, row) in ears.enumerated() {
        let y = earTop + i
        c.hline(cx + row.0, cx + row.1, y, .body)
        c.hline(cx - 1 - row.1, cx - 1 - row.0, y, .body)
    }
    if hatted { for (dx, dy) in [(-6, 0), (-5, 1)] { c.set(cx + dx, ht + dy, .inner); c.set(cx - 1 - dx, ht + dy, .inner) } }
    else { for y in (ht - 4)...(ht - 2) { c.set(cx - 4, y, .inner); c.set(cx + 3, y, .inner) } }
    // face
    let ey = ht + 2
    // big round eyes, three wide, pupils in the middle
    let eyes = [(cx - 4, ey), (cx + 1, ey)]
    for (n, (ex, _)) in eyes.enumerated() {
        switch p.eyes {
        case .closed: c.hline(ex, ex + 2, ey + 1, .eye)
        case .happy: c.set(ex, ey + 1, .eye); c.set(ex + 1, ey, .eye); c.set(ex + 2, ey + 1, .eye)
        case .half: c.hline(ex, ex + 2, ey, .bodyShade); c.hline(ex, ex + 2, ey + 1, .eyeHi); c.set(ex + 1, ey + 1, .eye)
        case .dizzy, .angry, .sad: c.set(ex, ey, .eye); c.set(ex + 1, ey + 1, .eye); c.set(ex + 2, ey, .eye)
        case .up: c.rect(ex, ey, 3, 2, .eyeHi); c.set(ex + 1, ey, .eye)
        default: c.rect(ex, ey, 3, 2, .eyeHi); c.set(ex + 1, ey + 1, .eye)
        }
        if p.blush { c.set(n == 0 ? ex - 1 : ex + 3, ey + 2, .blush) }
    }
    c.set(cx - 1, ey + 2, .nose); c.set(cx, ey + 2, .nose)
    if p.mouth == .open || p.mouth == .tongue { c.hline(cx - 1, cx, ey + 3, .mouth) }
    c.set(cx - 2, ey + 4, .white); c.set(cx + 1, ey + 4, .white)          // little fangs
    if p.prop == .book && !flying { drawBook(&c, x: cx - 8, y: g - 5, turn: p.turn) }     // studying on the floor, its big book in front
    return Anchors(headX: cx, headTop: ht, headW: 9, eyes: eyes, profile: false, neck: (cx, ht + 7), evenNeck: true)
}

/// One accessory alone, on an invisible stand-in head so it sits the way it does on a pet.
func drawAccessory(_ c: inout Canvas, _ o: Outfit) {
    let cx = c.w / 2, ht = 12
    var p = Pose()
    p.outfit = o
    drawExtras(&c, p, Anchors(headX: cx, headTop: ht, headW: 11, eyes: [(cx - 4, ht + 4), (cx + 2, ht + 4)], profile: false, neck: (cx, ht + 10)))
}

/// Draws any pet with its extras.
@discardableResult
func drawPet(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    var p = p
    let o = p.outfit
    if o.hat != o.hat.plain || o.neck != o.neck.plain || o.neck == .spiked && !p.dyed || o.glasses != o.glasses.plain {
        p.outfit.hat = o.hat.plain; p.outfit.neck = o.neck.plain; p.outfit.glasses = o.glasses.plain; p.dyed = true
        let a = drawPet(&c, sp, p, cx: cx)
        dye(&c, sp, o, a)
        return a
    }
    guard let own = p.outfit.gear ?? (p.prop == .popcorn ? Gear() : nil) else { return drawUsual(&c, sp, p, cx: cx) }
    popcornAt = nil
    if p.prop == .popcorn, p.outfit.drink != nil, p.sip > 0 || sp == .parrot || !sipsOffTheFloor.contains(sp) {
        if !sipsOffTheFloor.contains(sp) { return drawCozy(&c, sp, p, cx: cx, bare: true) }          // sat facing you, the cup in its paws
        let pet = { (c: inout Canvas, q: Pose) -> Anchors in
            let a = drawUsual(&c, sp, q, cx: cx)
            dressGear(&c, sp, q, own, popcorn: nil)
            return a
        }
        return drawSip(&c, sp, p, cx: cx, pet)
    }
    let a = drawUsual(&c, sp, p, cx: cx)
    if sp == .bat && p.prop == .popcorn { drawPuffSnack(&c, p.outfit, cx: cx - 1, g: c.h - 2, down: p.arm == .scoop) }       // in front of its folded wings
    dressGear(&c, sp, p, own, popcorn: popcornAt)
    return a
}

/// The usual headphones on the tortoise's olive skin, side on: a dark ring round the cup and a stronger pink make them stand out.
private func turtleUsualPhones(_ c: inout Canvas) {
    let pads = (0..<c.px.count).filter { c.px[$0] == Col.phonesPad.rawValue }
    let keep: Set<UInt8> = [0, Col.phonesPad.rawValue, Col.eye.rawValue, Col.eyeHi.rawValue]
    for i in pads { for j in [i - 1, i + 1, i - c.w, i + c.w] where c.px.indices.contains(j) && !keep.contains(c.px[j]) { c.px[j] = Col.phones.rawValue } }
    for i in pads { c.px[i] = Col.lensPink.rawValue }
}

/// The pet with its extras, its headphones, snack and nightcap in their usual looks.
private func drawUsual(_ c: inout Canvas, _ sp: Species, _ p: Pose, cx: Int) -> Anchors {
    if p.prop == .cocoa { return drawCozy(&c, sp, p, cx: cx) }
    var p = p
    // the tortoise: nothing on while it's tucked in its shell (or on its way in), or asleep in its own nightcap;
    // that goes for the headphones too, or they'd float on the shell where its head was
    if sp == .turtle && ([.curl, .squash, .crouch, .held, .umbrella].contains(p.stance) || p.onBook || p.tuck > 0.6) {
        p.nightcap = false; p.outfit = Outfit(gear: p.outfit.gear); p.phones = false
    }
    if sp == .turtle && p.tuck > 0.3 { p.outfit.neck = .none }      // its neck is drawing in: the collar goes first
    lastBook = nil; puffNeckDrawn = false
    // Maple in round glasses: startled or looking up, its eyes stay the usual size, so they sit in the lenses the way they
    // do when it sits (big eyes filled the lenses and read as two dark slabs)
    if sp == .redPanda && p.outfit.glasses == .round && [.wide, .up, .dizzy].contains(p.eyes) { p.eyes = .open }
    if p.stance == .front { p.outfit = Outfit(); p.nightcap = false; p.phones = false }   // the close-up: just the face
    let a: Anchors
    switch sp {
    case .goose:
        a = drawGoose(&c, p, cx: cx)
        if p.rest == .chin && p.outfit.glasses == .round { p.outfit.glasses = .none }   // dozing: round ones come off
    case .parrot: a = drawParrot(&c, p, cx: cx); p.phones = false          // it wears its own, fitted round its head
        if p.nightcap { p.nightcap = false; p.outfit.hat = .none }                 // the nightcap too
    case .shark:
        a = drawShark(&c, p, cx: cx); p.phones = false
        if sharkSleeps(p) { p.nightcap = false; p.outfit = Outfit() }              // drawn to fit already
        else if a.profile { p.outfit = Outfit() }                                   // drawn to fit already
        else if p.prop == .laptop { p.outfit = Outfit() }                           // drawn to fit already; the collar is behind the laptop
        else if p.prop == .book { p.outfit.hat = .none; p.outfit.glasses = .none }  // drawn to fit already
        if p.stance == .fly || p.stance == .leap { p.outfit = Outfit(); p.nightcap = false }   // drawn from above already
    case .bat: a = drawBat(&c, p, cx: cx)
    case .rat:
        var r = drawRat(&c, p, cx: cx)
        if p.stance == .stretch && p.bow > 0 { r = bowDown(&c, r, from: cx - 8, to: cx + 3, rows: 3 * p.bow) }
        a = r
        if a.profile { p.phones = false }       // side on, it wears its own over its ear
        if p.stance == .curl {
            // curled up asleep, it wears its own nightcap or Santa hat: no second hat on top of it
            if p.nightcap || p.outfit.hat == .santa { p.outfit.hat = .none }
            p.nightcap = false
        }
    case .sheep:
        var s = drawSheep(&c, p, cx: cx)
        if p.stance == .stretch && p.bow > 0 { s = bowDown(&c, s, from: cx - 9, to: cx + 1, rows: 3 * p.bow) }
        a = s; p.phones = false          // it wears its own, on its ears
        if puffNeckDrawn { p.outfit.neck = .none }               // drawn already, behind what it's holding
        if p.stance == .curl && p.outfit.glasses == .round { p.outfit.glasses = .none }   // asleep: round ones come off, shades stay on
    case .turtle: a = drawTurtle(&c, p, cx: cx)
    case .giraffe:
        let music = p.phones
        a = drawGiraffe(&c, p, cx: cx); p.phones = false        // it wears its own, over its ear
        if p.outfit.glasses == .round { p.outfit.glasses = .none }   // drawn round its eye already
        if !p.nightcap && ![.none, .bow].contains(p.outfit.hat) { giraffeHat(&c, p.outfit.hat, a, phones: music, asleep: p.stance == .curl && !p.doze); p.outfit.hat = .none }
        if p.stance == .curl {
            // curled up asleep: drawn facing its tail, nightcap and all, then turned round
            p.outfit.neck = .none; p.outfit.glasses = .none
            if p.doze || p.bed != nil { drawExtras(&c, p, a); return a }          // only dozing, or flat out under its blanket: it faces the usual way
            let bare = c.px
            drawExtras(&c, p, a)
            if p.nightcap {
                // it lies against its back here, so it needs a line of its own round it
                let worn = c
                func hat(_ x: Int, _ y: Int) -> Bool { x >= 0 && x < c.w && y >= 0 && y < c.h && worn.px[y * c.w + x] != bare[y * c.w + x] }
                for y in 0..<a.headTop { for x in 0..<c.w where !hat(x, y) && worn.get(x, y) != 0 {
                    if hat(x - 1, y) || hat(x + 1, y) || hat(x, y - 1) || hat(x, y + 1) { c.set(x, y, .outline) }
                } }
            }
            c.mirror(around: cx)
            var b = a
            b.headX = 2 * cx - a.headX; b.eyes = a.eyes.map { (2 * cx - $0.0, $0.1) }
            return b
        }
    case .redPanda where p.headDY == 99:                  // just its face, for the pet picker
        let hx = cx - 4, ht = c.h - 14
        redPandaHead(&c, hx, ht, p); a = redPandaAnchors(hx, ht)
    default: a = drawQuad(&c, sp, p, cx: cx)
    }
    if let b = lastBook { lineBook(&c, b, inFront: !p.onBook) }
    if sp == .turtle && !a.profile { p.phones = false }          // sitting up, it wears its own big headphones
    if sp == .fox && (p.frontSit || p.peek != nil) && p.stance == .sit { p.outfit.glasses = .none }   // drawn to fit its tipped head already
    let quad = ![.goose, .parrot, .shark, .bat, .rat, .turtle, .giraffe].contains(sp) && !sp.isBird
    if (sp == .fox || sp.family == .cat && sp != .redPanda) && p.stance == .curl { p.outfit.neck = .none }        // curled up with its chin on its paws: no neck to see
    if quad && p.stance == .curl && p.outfit.glasses == .round { p.outfit.glasses = .none }   // curled up asleep: taken off
    if quad && sp != .sheep && (p.stance == .eat || p.stance == .curl) { p.outfit.neck = .none }      // drawn already, behind its head
    if quad && sp != .sheep && [.stand, .walk, .crouch, .squash, .lie, .stretch, .leap, .fly].contains(p.stance) && p.prop == .none && p.outfit.neck != .none {
        drawSideNeck(&c, p.outfit.neck, a); p.outfit.neck = .none   // its body runs off to the side: round that neck
    }
    var specs = false          // the fox has its round glasses on
    if quad && !a.profile && a.eyes.count == 2 && a.eyes[1].0 - a.eyes[0].0 == 5 && p.outfit.glasses != .none {   // made for its narrow face
        if sp.quad.coat == .points && p.outfit.glasses == .round { siameseGlasses(&c, p, a) } else if sp == .fox && p.outfit.glasses == .round && p.stance != .curl { foxGlasses(&c, p, a); specs = true } else { quadGlasses(&c, p, a) }
        p.outfit.glasses = .none
    }
    if sp == .rat && (a.profile || p.outfit.glasses == .round) { p.outfit.glasses = .none }    // drawn round its eye already
    if sp == .rat && a.profile { p.outfit.neck = .none }           // drawn to fit already
    if sp == .parrot { p.outfit.neck = .none }                     // drawn already, under its head
    if sp == .redPanda && p.stance == .curl { p.outfit.neck = .none }   // curled up asleep: its face is where the collar would go
    if sp == .turtle && a.profile && p.outfit.neck != .none {
        drawTortoiseNeck(&c, p.outfit.neck, a.neck)               // its neck sticks out sideways: wrap it round
        p.outfit.neck = .none
    }
    var worn = a
    worn.ownEars = sp != .bat
    drawExtras(&c, p, worn)
    if specs && p.phones { for x in [a.eyes[0].0 - 2, a.eyes[1].0 + 3] { c.rect(x, a.eyes[0].1, 1, 2, .ring) } }       // its rims, in front of the cups
    if sp == .turtle && p.phones && (p.outfit.gear?.phones ?? .classic) == .classic { turtleUsualPhones(&c) }
    if p.peek != nil { finishPeekingFox(&c, cx: cx) }
    return a
}

/// Puff and Pip stretching: the front of them goes down to the floor, their rump stays up. Everything already drawn is
/// lowered a little more the nearer it is to their head, the feet stay on the ground.
private func bowDown(_ c: inout Canvas, _ a: Anchors, from x0: Int, to x1: Int, rows: Double) -> Anchors {
    let g = c.h - 2, was = c.px
    func down(_ x: Int) -> Int { let k = min(1, max(0, Double(x - x0) / Double(x1 - x0))); return Int((rows * k * k * (3 - 2 * k)).rounded()) }
    for x in max(0, x0)..<c.w {
        let d = down(x)
        guard d > 0 else { continue }
        for y in 0..<g { c.px[y * c.w + x] = y >= d ? was[(y - d) * c.w + x] : 0 }
    }
    func top(_ x: Int) -> Int { (0..<g).first { c.px[$0 * c.w + x] != 0 } ?? g }
    for x in max(1, x0)...x1 where top(x) < min(top(x - 1), top(x + 1)) { c.px[top(x) * c.w + x] = 0 }       // no lone cell sticking up from its back
    var b = a
    b.headTop += down(a.headX); b.eyes = a.eyes.map { ($0.0, $0.1 + down(a.headX)) }
    if a.neck.0 >= 0 { b.neck.1 += down(a.neck.0) }
    return b
}

/// The Siamese's glasses: a tall oval round each of its eyes, with its nose peeking out under the bridge. The frame is
/// drawn in a colour of its own (`ring`), not a prop's, so the line round its head stays brown beside it.
private func siameseGlasses(_ c: inout Canvas, _ p: Pose, _ a: Anchors) {
    let hx = a.eyes[0].0 - 1, y0 = a.eyes[0].1 - 1 - (siameseSpecsUp(p) ? 1 : 0)
    for (r, row) in [".FFF..", "FgggF.", "FgggF.", "FgggF.", ".FFF.."].enumerated() {
        for (i, ch) in row.enumerated() where ch != "." {
            for x in [hx - 1 + i, hx + 9 - i] {
                if ch == "F" { c.set(x, y0 + r, .ring) } else if c.get(x, y0 + r) != Col.eye.rawValue { c.set(x, y0 + r, .glass) }
            }
        }
    }
    switch p.eyes {
    case .closed, .happy, .half:                       // (half shut too: an eye peeking out under its lid looks like teeth in there)
        // shut: fur behind the whole lens, and its lid a soft brown line across the middle, clear of the frame
        for x in [hx, hx + 6] { c.rect(x, y0 + 1, 3, 3, .body); c.hline(x, x + 2, y0 + 2, .markShade) }
    case .up:
        for x in [hx, hx + 6] { c.rect(x, y0 + 1, 3, 3, .glass) }
        c.hline(hx + 1, hx + 2, y0 + 1, .eye); c.hline(hx + 6, hx + 7, y0 + 1, .eye)
    case .open:
        for x in [hx + 1, hx + 7] { c.set(x, y0 + 3, .eye) }       // down to the frame: with clear glass under it, it looks up
    case .wide:
        for x in [hx + 1, hx + 6] { c.rect(x, y0 + 1, 2, 3, .eye) }
    default: break
    }
}

/// The fox's round glasses: a whole brown rim (`ring`, so its dark eyes stand out) round each of its own round eyes with
/// clear glass beside it, a bridge between them, and its nose and white cheeks free under them.
private func foxGlasses(_ c: inout Canvas, _ p: Pose, _ a: Anchors) {
    let l = a.eyes[0].0 - 2, y = a.eyes[0].1
    c.rect(l + 1, y - 1, 9, 3, .body)                                       // (looking up or wide, its eyes reach higher)
    for x in [l, l + 6] {
        c.rect(x, y, 5, 2, .ring); c.hline(x + 1, x + 3, y - 1, .ring); c.hline(x + 1, x + 3, y + 2, .ring)
        c.rect(x + 1, y, 3, 2, .glass)
        switch p.eyes {
        case .closed, .happy, .half, .sad, .angry: c.hline(x + 1, x + 2, y + 1, .eye)
        case .up: c.hline(x + 1, x + 2, y, .eye)
        default: c.rect(x + 1, y, 2, 2, .eye); c.set(x + 1, y, .white)
        }
    }
    c.set(l + 5, y, .ring)
}

/// Cats', dogs' and the fox's glasses on their face-on head (`quadHead`): each lens mirrors the other round the middle of the face and
/// covers the eye whatever shape it is in (looking up sits a row higher, wide eyes are three rows tall). Round ones
/// are small rings hugging each eye with no glass drawn in, so its own eyes (shut, happy, wide) still show through and
/// the frames stay inside its narrow head; curled up asleep it takes them off.
private func quadGlasses(_ c: inout Canvas, _ p: Pose, _ a: Anchors) {
    let (L, ey) = a.eyes[0], R = a.eyes[1].0
    let tall = p.eyes == .wide || p.eyes == .dizzy
    let top = ey - (tall || p.eyes == .up ? 1 : 0), h = tall ? 3 : 2
    switch p.outfit.glasses {
    case .none: break
    case .shades, .hearts:
        let col: Col = p.outfit.glasses == .shades ? .lens : .lensPink
        c.rect(L - 1, top, 3, h, col); c.rect(R, top, 3, h, col)
        if p.outfit.glasses == .hearts { c.set(L, top + h, .lensPink); c.set(R + 1, top + h, .lensPink) }
        for (ex, ey) in a.eyes { let b = lensBox(c, ex, ey); for y in b.y..<(b.y + b.h) { for x in b.x..<(b.x + b.w) where c.get(x, y) == Col.eye.rawValue { c.set(x, y, col) } } }
        c.hline(L + 2, R - 1, top, .frame)                                   // the bridge
    case .round:
        if p.stance == .curl { break }                       // curled up asleep it's taken them off
        // big clear nerdy lenses: a 4-wide window of light glass over each eye, the two meeting on one shared bar over
        // its nose, the head's own outline closing them at the sides, and its eye drawn big and dark inside each with a
        // shine, so they read as glasses, never shades
        // the glass rows: one above the eye (none when the eyes are tall or looking up: there's no room under the ears),
        // and the foot of each frame stops short of the middle, so its nose and mouth still show
        let gt = tall || p.eyes == .up ? top : top - 1, gb = top + h - 1
        for (i, x0) in [L - 1, R - 1].enumerated() {
            c.rect(x0, gt, 4, gb - gt + 1, .glass)
            c.hline(i == 0 ? x0 + 1 : x0, i == 0 ? x0 + 3 : x0 + 2, gt - 1, .frame)   // top, a cell short at the head's edge
            c.hline(i == 0 ? x0 : x0 + 1, i == 0 ? x0 + 2 : x0 + 3, gb + 1, .frame)   // foot, stopping short of its nose
            let ex = x0 + 1
            switch p.eyes {
            case .closed, .half, .sad, .angry: c.hline(ex, ex + 1, top + 1, .eye)
            case .happy: c.set(ex - 1, top + 1, .eye); c.set(ex, top, .eye); c.set(ex + 1, top, .eye); c.set(ex + 2, top + 1, .eye)
            default:
                c.rect(ex, top, 2, h, .eye); c.set(ex, top, .white)
            }
        }
        for y in (gt - 1)...gb { c.set(L + 3, y, .frame) }     // the shared middle bar, stopping above its nose
    case .gold, .violet, .threeD: break
    }
}

/// Neckwear on the tortoise's side view. Its neck runs sideways out of the shell, so a collar is an upright band round
/// it (two columns wide, four rows tall from `top`), with whatever hangs from it dangling under the throat.
private func drawTortoiseNeck(_ c: inout Canvas, _ n: Neckwear, _ top: (Int, Int)) {
    let (x, y) = top
    switch n {
    case .none, .blueScarf, .yellowScarf, .orangeScarf, .candyScarf: break
    case .scarf:
        // wound twice round, with its end hanging down in front
        c.rect(x - 1, y, 4, 4, .scarf)
        for k in 0..<4 { c.set(x - 1, y + k, .berryDark) }
        c.hline(x, x + 2, y + 1, .scarfStripe)
        pinOn(&c, x + 1, y + 4, ["RR", "SS", "RR"], ["R": .scarf, "S": .scarfStripe], strap: .scarf)
    case .bowtie:
        c.rect(x, y, 2, 4, .ruby)
        pinOn(&c, x - 1, y + 3, sideBow, bowMap)                               // tied under its chin
    case .bell:
        c.rect(x, y, 2, 4, .collar)
        pinOn(&c, x, y + 3, sideBell, bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        c.rect(x, y, 2, 4, k.strap)
        pinOn(&c, x + 1 - k.small[0].count / 2, y + 3, k.small, k.map, strap: k.strap)
    case .bandana:
        c.rect(x, y, 2, 4, .bandana)
        pinOn(&c, x - 1, y + 3, ["BBBBB", ".BWB.", "..B.."], ["B": .bandana, "W": .white], strap: .bandana)
    }
}

/// Neckwear on the rat side on. Sitting up, a short collar under its chin from `n` (the front of its throat) back four
/// cells; on all fours, an upright band behind its cheek from `n` down to its throat. The bow, bell or knot at the front.
/// What it wears round its neck, cut to the shape of its fur so nothing sticks out in odd bits. On all fours: a band
/// slanting from behind its ear down to its throat (a chunky knitted scarf with its ends hanging under its chin, or a
/// slim collar with a bow, a bell or a knotted bandana under its chin). Sat up: right round its neck, the whole width
/// of it, the scarf's ends fluttering out behind and the bow, bell or bandana's point at its front.
private func ratNeckwear(_ c: inout Canvas, _ n: Neckwear, _ art: [String], _ ox: Int, _ oy: Int, lie: Bool) {
    guard n != .none else { return }
    let rows = art.map { Array($0) }
    func fur(_ x: Int, _ y: Int) -> Bool { y >= 0 && y < rows.count && x >= 0 && x < rows[y].count && "BSRh".contains(rows[y][x]) }
    func put(_ x: Int, _ y: Int, _ col: Col) { c.set(ox + x, oy + y, col) }
    let bow = ["XX.XX", "XXDXX", "XX.XX"]
    // on all fours: the cells of a band running from the back of its neck, behind its ear, round to its throat: the first
    // row, then its left edge on each row going down; and where whatever hangs from it goes
    let path: (Int, [Int], (Int, Int))?
    if art == ratStandHat { path = (4, [8, 9, 9, 10, 11, 12, 13, 14], (15, 12)) }
    else if art == ratStand { path = (5, [10, 11, 11, 12, 12, 13, 14], (15, 12)) }
    else if art == ratCrouch { path = (5, [12, 12, 13, 14, 15], (15, 10)) }
    else { path = nil }
    if let (top, xs, end) = path {
        let (ex, ey) = end
        let hang = !lie && art != ratCrouch                          // room under its chin for the ends to hang
        func band(_ k: ClosedRange<Int>, _ col: (Int, Int) -> Col) {
            for (i, x0) in xs.enumerated() { for d in k where fur(x0 + d, top + i) { put(x0 + d, top + i, col(d, i)) } }
        }
        switch n {
        case .scarf:
            // a snug knitted band, its back edge shaded
            band(0...2) { d, _ in d == 0 ? .berryDark : .scarf }
            if hang {                                                // the knot under its chin and two short ends
                for (x, y, col) in [(15, 12, Col.scarf), (16, 12, .berryDark), (15, 13, .berryDark), (17, 13, .berryDark)] { put(x, y, col) }
            }
        case .bandana:
            band(0...1) { _, _ in .bandana }
            if hang { pinOn(&c, ox + ex - 2, oy + ey - 1, ["BBBBB", ".BWB.", "..B.."], ["B": .bandana, "W": .white], strap: .bandana) }
            else { pinOn(&c, ox + xs[xs.count - 1] - 1, oy + top + xs.count - 2, ["BBWB", ".BB."], ["B": .bandana, "W": .white], strap: .bandana) }
        case .bowtie, .bell:
            band(1...1) { _, _ in n == .bowtie ? .ruby : .collar }
            let (bx, by) = hang ? (ex, ey) : (xs[xs.count - 1] + 1, top + xs.count - 1)
            if n == .bowtie { c.sprite(ox + bx - 2, oy + by - 1, bow, ["X": .ruby, "D": .bowDark]) }
            else { pinOn(&c, ox + bx - 1, oy + by - (hang ? 0 : 2), Array(sideBell.dropFirst()), bellMap, strap: .collar) }
        case .locket, .tie, .medal, .sailor, .spiked:
            let k = n.pendant, (bx, by) = hang ? (ex, ey) : (xs[xs.count - 1] + 1, top + xs.count - 1)
            band(1...1) { _, _ in k.strap }
            pinOn(&c, ox + bx - k.small[0].count / 2, oy + by - (hang ? 0 : 2), k.small, k.map, strap: k.strap)
        default: break
        }
        return
    }
    // sat up: from the nape of its neck, just under its ear, dipping round to its throat under its chin
    guard let ny = ratFind(art, "O").map({ $0.1 + 3 }) ?? ratFind(art, "R").map({ $0.1 + 1 }), ny + 1 < rows.count,
          let l = (0..<rows[ny].count).first(where: { fur($0, ny) }) else { return }
    var r = l
    while fur(r + 1, ny) { r += 1 }
    func dip(_ x: Int) -> Int { x <= l + 1 ? -2 : x <= l + 4 ? -1 : 0 }
    func band(_ k: Int, _ col: (Int) -> Col) { for x in l...r where fur(x, ny + dip(x) + k) { put(x, ny + dip(x) + k, col(x)) } }
    switch n {
    case .scarf:
        band(0) { _ in .scarf }; band(1) { _ in .scarf }; band(2) { _ in .berryDark }
        // its ends fluttering out behind from the nape of its neck
        for (dx, dy, col) in [(-1, -2, Col.scarf), (-1, -1, .scarf), (-2, -1, .scarf), (-2, 0, .scarfStripe), (-3, 0, .scarfStripe),
                              (-3, 1, .scarf), (-4, 1, .berryDark)] { put(l + dx, ny + dy, col) }
    case .bandana:
        band(0) { _ in .bandana }; band(1) { _ in .bandana }
        for x in (r - 4)...(r - 1) { put(x, ny + 2, .bandana) }           // its point down its chest
        put(r - 3, ny + 3, .bandana); put(r - 2, ny + 3, .bandana)
    case .bowtie:
        band(0) { _ in .ruby }
        c.sprite(ox + r - 4, oy + ny - 1, bow, ["X": .ruby, "D": .bowDark])
    case .bell:
        band(0) { _ in .collar }
        pinOn(&c, ox + r - 3, oy + ny + 1, Array(sideBell.dropFirst()), bellMap, strap: .collar)
    case .locket, .tie, .medal, .sailor, .spiked:
        let k = n.pendant
        band(0) { _ in k.strap }
        pinOn(&c, ox + r - 2 - k.small[0].count / 2, oy + ny + 1, k.small, k.map, strap: k.strap)
    default: break
    }
}

/// One frame of a pet spinning round on the spot (the music dance), drawn to feel solid rather than a flat card turning:
/// eight held frames a turn like hand-drawn ones, squeezed to its width at that angle but never thinner than its body
/// is deep, the far side in shadow, its back (no face) when it faces away, a little hop, and a see-through motion blur
/// of where it just was trailing behind it while it whips round.
func turnFrame(_ c: inout Canvas, _ a: Anchors, cx: Int, angle: Double, hop: Int) {
    let step = Double.pi / 4
    let base = c
    let shade: [UInt8: Col] = [Col.body.rawValue: .bodyShade, Col.bodyLight.rawValue: .body, Col.mark.rawValue: .markShade,
                               Col.belly.rawValue: .bellyShade, Col.wing.rawValue: .wingDark]
    let half = a.headW / 2 + 2
    let inFace = { (x: Int, y: Int) -> Bool in abs(x - a.headX) <= half && y >= a.headTop && y <= a.headTop + 13 }

    func frame(_ angle: Double) -> Canvas {
        var f = base
        let q = (angle / step).rounded() * step
        let co = cos(q), si = sin(q)
        // a side-view bird shows its back a quarter of the way round; a pet that sits facing you, halfway round
        let back = a.profile ? si < -0.1 : co < -0.1
        let edgeOn = abs(co) < 0.1
        var hide: Set<UInt8> = []
        if back {
            hide = Set([Col.eye, .eyeHi, .nose, .mouth, .tongue, .blush].map { $0.rawValue })
            if a.profile && edgeOn { hide.formUnion([Col.beak, .beakDark, .inner].map { $0.rawValue }) }   // beak behind the head
        }
        for y in 0..<f.h {
            for x in 0..<f.w {
                var v = f.px[y * f.w + x]
                guard v != 0 else { continue }
                if hide.contains(v) { v = (a.backFace ?? .body).rawValue }
                // from behind, the white face and chest are fur too (a white tail tip and paws stay)
                if back && (!a.profile || edgeOn) && v == Col.belly.rawValue && inFace(x, y) { v = Col.body.rawValue }
                // the side turned away from you is in shadow
                if abs(si) > 0.3, Double(x - cx) * si >= 2, let d = shade[v] { v = d.rawValue }
                f.px[y * f.w + x] = v
            }
        }
        f.squashX(around: cx, co < 0 ? min(-0.45, co) : max(0.45, co))
        return f
    }

    var now = frame(angle)
    if angle > step && angle < 2 * .pi - step {
        // motion blur: the two frames it just turned through, fading out behind it
        let was = frame(angle - step), before = frame(angle - 2 * step)
        for i in now.px.indices where now.px[i] == 0 {
            if was.px[i] != 0 { now.px[i] = Col.smear.rawValue }
            else if before.px[i] != 0 { now.px[i] = Col.smearFaint.rawValue }
        }
    }
    if hop > 0 {
        // up off the ground for a moment on the way round
        now.px = Array(now.px[(hop * now.w)...]) + [UInt8](repeating: 0, count: hop * now.w)
    }
    c = now
}

/// The music dance on top of a drawn pet: the spin, leaning into the sway (its top further over than its feet),
/// stepping side to side, bouncing up off the ground and tipping nose up or down.
func danceFrame(_ c: inout Canvas, _ a: Anchors, cx: Int, _ p: Pose) {
    if p.twirl != 0 { turnFrame(&c, a, cx: cx, angle: p.twirl, hop: 0) }
    if p.turned == 3 { c.mirror(around: cx) }
    guard p.lean != 0 || p.hop != 0 || p.slide != 0 || p.tilt != 0 else { return }
    let g = c.h - 2
    // tipped nose up or down: each column rises with how far along the body it is; the head moves as one piece, so
    // the face never skews
    var rise = [Int](repeating: 0, count: c.w)
    if p.tilt != 0 {
        let half = a.headW / 2 + 1
        for x in 0..<c.w {
            let at = abs(x - a.headX) <= half || x > a.headX ? a.headX : x
            rise[x] = Int((p.tilt * Double(at - cx)).rounded())
        }
    }
    // tipped over, whatever ends up lowest touches the ground instead of sinking into it
    var lift = p.hop
    if p.tilt != 0 && !p.planted {
        for x in 0..<c.w { if let low = (0..<c.h).last(where: { c.px[$0 * c.w + x] != 0 }) { lift = max(lift, low - rise[x] - g) } }
    }
    let feet = p.planted ? g - 2 : c.h                  // from this row down, planted feet stay where they are
    var out = [UInt8](repeating: 0, count: c.w * c.h)
    for y in 0..<c.h {
        let dx = p.slide + Int((Double(p.lean * max(0, g - y)) / 16).rounded())
        for x in 0..<c.w {
            let v = c.px[y * c.w + x], nx = x + dx, up = y >= feet ? 0 : rise[x], ny = y - lift - up
            guard v != 0, nx >= 0, nx < c.w, ny >= 0, ny < c.h, !(ny >= feet && y < feet && c.px[ny * c.w + x] != 0) else { continue }
            out[ny * c.w + nx] = v
            if p.planted && y == feet - 1 && up > 0 && c.px[feet * c.w + x] != 0 { for yy in ny...y { out[yy * c.w + nx] = v } }   // its back legs reach up
        }
    }
    c.px = out
}

// MARK: - Particles

enum PKind { case heart, z, star, bang, question, kernel, crumb, drop, puff, dust, note, bubble, softHeart, confetti, paper }

struct Particle {
    var kind: PKind
    var x: Double, y: Double
    var vx: Double, vy: Double
    var life: Double
    var gravity: Double
    var size: Int
}

let SPR_STAR = [".X.", "XXX", ".X."]

func drawParticle(_ c: inout Canvas, _ p: Particle) {
    let ix = Int(p.x.rounded()), iy = Int(p.y.rounded())
    switch p.kind {
    case .heart: c.sprite(ix - 2, iy - 2, ["XX.XX", "XXXXX", ".XXX.", "..X.."], ["X": .heart])
    case .softHeart: c.sprite(ix, iy, [".X", "XX"], ["X": .heartSoft])      // the resting goose's, as sonik drew it: no outline
    case .confetti: c.set(ix, iy, [.confGold, .confPink, .confBlue, .confGreen][p.size & 3])
    case .paper:                    // a page of notes, turning over as it flutters down behind the pet
        let page = [["XXXXX", "XGGGX", "XXXXX", "XGGXX", "XXXXX"], [".XXXX", ".XGGX", "XXXX."], ["XXXXX"], ["XXXX.", "XGGX.", ".XXXX"]][(Int(p.life * 5) + p.size) & 3]
        for (r, line) in page.enumerated() {
            for (i, dot) in line.enumerated() where dot != "." && c.get(ix - 2 + i, iy - page.count / 2 + r) == 0 {
                c.set(ix - 2 + i, iy - page.count / 2 + r, dot == "G" ? .zzz : .page)
            }
        }
    case .z: c.sprite(ix - 2, iy - 2, p.size > 0 ? ["XXXXX", "...X.", "..X..", ".X...", "XXXXX"] : ["XXXX", "..X.", ".X..", "XXXX"], ["X": .zzz])
    case .star: c.sprite(ix - 1, iy - 1, SPR_STAR, ["X": .star])
    case .bang: c.sprite(ix, iy - 2, ["X", "X", "X", ".", "X"], ["X": .heart])
    case .question: c.sprite(ix - 1, iy - 2, ["XX.", "..X", ".X.", "...", ".X."], ["X": .zzz])
    case .kernel:                                              // a bit of whatever it's snacking on (`size`: which)
        let bit = Snack.allCases[min(max(p.size, 0), Snack.allCases.count - 1)].bit
        c.rect(ix, iy, 2, 2, bit.0); c.set(ix + 1, iy, bit.1)
    case .crumb: c.set(ix, iy, .crust)
    case .drop: c.sprite(ix, iy, [".X", "XX"], ["X": .sweat])
    case .puff: c.sprite(ix - 2, iy - 1, [".XX.", "XXXX", ".XX."], ["X": .white])
    case .dust:                     // kicked up by a landing, rolling away along the floor: it shrinks to nothing in half a second
        let big = min(p.size, Int(p.life * 6))
        c.sprite(ix - [1, 3, 5][big], iy - [1, 3, 5][big], [
            [".X.", "XGX"],
            ["..XX...", ".XXXXX.", "XXXXXXX", "GXXGXXG"],
            ["...XXX.....", "..XXXXXX...", ".XXXXXXXXX.", "XXXXXXXXXXX", "XXGXXXXGXXX", ".GGGXXGGGG."],
        ][big], ["X": .white, "G": .bodyShade])
    case .note: c.sprite(ix - 2, iy - 2, [".XXX", ".X.X", ".X..", "XX..", "XX.."], ["X": .note])
    case .bubble:                   // the shark's: a little round bubble with a shine
        if p.size > 0 { c.sprite(ix - 1, iy - 1, [".X.", "XWX", ".X."], ["X": .waterLight, "W": .white]) }
        else { c.set(ix, iy, .waterLight) }
    }
}
