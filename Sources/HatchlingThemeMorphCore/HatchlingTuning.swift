import Foundation

/// Shared numbers for the hatchling hero. The SwiftUI view, the tests and
/// `webports/hatchling-core.mjs` all read these; the web port copies the values.
public enum HatchlingTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    /// SplitMix64 seed for the shard ring and the blink phase. A caller can pass another.
    public static let defaultSeed: UInt64 = 0xE66
    public static let shardCount = 6
    public static let gemCount = 5

    public static let maxFrame = 0.1
    public static let springSubstep = 1.0 / 240.0
    public static let springMaxFrame = 0.1

    public static let wipeDuration = 0.64
    /// The word slides by a full screen, so a width-filling word can leave.
    public static let wordTravel = 390.0
    /// Side inset for the giant word. The view scales the type to `sceneWidth - 2 * wordMargin`.
    public static let wordMargin = 18.0
    /// Starting size before the view scales the word down to the margin.
    public static let wordBaseSize = 320.0
    public static let wordFadeStart = 0.15
    public static let wordFadeEnd = 0.85

    public static let squashStiffness = 220.0
    public static let squashDamping = 0.32
    public static let squashKick = 12.0
    public static let squashGain = 0.22
    public static let scaleMin = 0.72
    public static let scaleMax = 1.28

    public static let tiltStiffness = 140.0
    public static let tiltDamping = 0.62
    public static let tiltLimit = 64.0
    public static let parallaxGain = 0.55

    public static let bobOmega = 1.7
    public static let bobAmplitude = 7.0
    public static let wingOmega = 2.4
    public static let wingAmplitude = 0.22
    public static let blinkPeriod = 3.6
    public static let blinkClosed = 0.09
    public static let blinkOpen = 0.07
    public static let blinkShut = 0.06

    public static let creatureDepth = 0.22
    public static let eggDepth = 0.16
    public static let wordDepth = 0.08
    public static let farDepth = 0.65
    public static let pushRadius = 156.0
    public static let pushDistance = 176.0
    public static let pieceMinY = 160.0
    public static let pieceMaxY = 770.0
    public static let gemOrbitMin = 160.0
    public static let gemOrbitMax = 230.0
    public static let shardOrbitMin = 200.0
    public static let shardOrbitMax = 280.0
    public static let gemSizeMin = 24.0
    public static let gemSizeMax = 39.0
    public static let shardSizeMin = 21.0
    public static let shardSizeMax = 42.0

    public static let wordCenter = Vec2(195, 268)
    public static let eggCenter = Vec2(195, 468)
    public static let creatureCenter = Vec2(195, 348)
    public static let eggRadiusX = 144.0
    public static let eggRadiusY = 168.0
    public static let shadowOffsetY = 22.0
    public static let sheenX = -27.0
    public static let sheenY = -42.0

    public static let wordmark = "HATCHLING"
    public static let caption = "ONE EGG, FOUR TEMPERS"
    public static let wordmarkY = 42.0
    public static let captionY = 800.0
    public static let tabY = 72.0
    public static let tabHeight = 36.0
    public static let tabInset = 20.0
    public static let tabGap = 8.0
    public static let tabHitSlop = 3.0

    public static let bodyRX = 75.0
    public static let bodyRY = 66.0
    public static let bellyRX = 39.0
    public static let bellyRY = 27.0
    public static let bellyOffsetY = 21.0
    public static let eyeRadius = 15.0
    public static let pupilRadius = 6.75
    public static let eyeOffsetX = 27.0
    public static let eyeOffsetY = -24.0
    public static let pupilNudge = 3.3
    public static let cheekRadius = 9.0
    public static let cheekOffsetX = 45.0
    public static let cheekOffsetY = 6.0
    public static let wingRX = 39.0
    public static let wingRY = 22.5
    public static let wingOffsetX = 81.0
    public static let wingOffsetY = 3.0
    public static let wingRest = 0.45
    public static let blinkClosedScale = 0.08

    public static let creatureLight = 0.62
    public static let bellyLight = 0.84
    public static let wordInk = 0.42
    public static let shellMix = 0.25
    public static let shardMix = 0.22
    public static let gemDip = 0.85
    public static let sheenSlide = 0.15

    public static let accessibilityLabel = "Hatchling"
    public static let accessibilityHint = "Swipe up or down to change the theme."
    public static let emptyValue = "No themes"

    public static let backgroundInk = HatchRGB(0.18, 0.12, 0.14)
    public static let shell = HatchRGB(0.97, 0.94, 0.88)
    public static let shellShade = HatchRGB(0.86, 0.78, 0.68)
    public static let ink = HatchRGB(0.16, 0.12, 0.14)
    public static let eyeWhite = HatchRGB(0.98, 0.98, 0.99)
    public static let white = HatchRGB(1, 1, 1)
    public static let tabIdle = HatchRGB(1, 1, 1)

    public static let reelDragFrame = 24
    public static let reelReleaseFrame = 69
    public static let reelFrostFrame = 93
    public static let reelStormFrame = 189
    public static let reelGoldFrame = 285
    public static let reelDrag = Vec2(48, -36)
    public static let reelDT = 1.0 / 60.0
    public static let reelDuration = 6.4

    public static let crack: [Vec2] = [
        Vec2(-105, -54),
        Vec2(-69, -27),
        Vec2(-27, -63),
        Vec2(9, -24),
        Vec2(45, -60),
        Vec2(81, -33),
        Vec2(111, -51),
    ]

    public static let hornLeft: [Vec2] = [
        Vec2(-42, -51),
        Vec2(-18, -48),
        Vec2(-27, -90),
    ]

    public static let hornRight: [Vec2] = [
        Vec2(15, -45),
        Vec2(39, -48),
        Vec2(33, -96),
    ]

    public static let smileStart = Vec2(-18, 18)
    public static let smileControl = Vec2(0, 33)
    public static let smileEnd = Vec2(18, 18)

    public static let crystal: [Vec2] = [
        Vec2(0, -1.05),
        Vec2(0.62, 0),
        Vec2(0, 1.15),
        Vec2(-0.62, 0),
    ]

    public static let droplet: [Vec2] = [
        Vec2(0, -1.15),
        Vec2(0.62, -0.15),
        Vec2(0.42, 0.72),
        Vec2(0, 1.05),
        Vec2(-0.42, 0.72),
        Vec2(-0.62, -0.15),
    ]

    public static let spike: [Vec2] = [
        Vec2(0, -1.3),
        Vec2(0.28, -0.05),
        Vec2(0.16, 1.0),
        Vec2(-0.16, 1.0),
        Vec2(-0.28, -0.05),
    ]

    public static let shardLocal: [Vec2] = [
        Vec2(0, -1),
        Vec2(0.72, 0.15),
        Vec2(0.2, 0.95),
        Vec2(-0.55, 0.45),
    ]

    public static let sampleThemes: [HatchTheme] = [
        HatchTheme(name: "Ember", background: HatchRGB(0.98, 0.78, 0.66), accent: HatchRGB(0.90, 0.32, 0.22), gem: .crystal),
        HatchTheme(name: "Frost", background: HatchRGB(0.64, 0.84, 0.96), accent: HatchRGB(0.20, 0.48, 0.78), gem: .droplet),
        HatchTheme(name: "Storm", background: HatchRGB(0.78, 0.70, 0.92), accent: HatchRGB(0.42, 0.28, 0.72), gem: .spike),
        HatchTheme(name: "Gold", background: HatchRGB(0.98, 0.82, 0.42), accent: HatchRGB(0.78, 0.48, 0.08), gem: .round),
    ]

    public static func tabRect(index: Int, count: Int) -> HatchRect {
        let count = max(count, 1)
        let gaps = tabGap * Double(count - 1)
        let width = (sceneWidth - tabInset * 2 - gaps) / Double(count)
        let x = tabInset + Double(index) * (width + tabGap)
        return HatchRect(x: x, y: tabY, width: width, height: tabHeight)
    }

    public static func gemPolygon(_ shape: HatchGemShape) -> [Vec2] {
        switch shape {
        case .crystal: crystal
        case .droplet: droplet
        case .spike: spike
        case .round: []
        }
    }
}

extension Array where Element == HatchTheme {
    /// Ember, Frost, Storm and Gold. The default themes for ``HatchlingThemeMorph``.
    public static var samples: [HatchTheme] { HatchlingTuning.sampleThemes }
}

/// One temper of the hero. `gem` is the crystal the floating stones become.
public struct HatchTheme: Equatable, Hashable, Sendable, Identifiable {
    public var name: String
    public var background: HatchRGB
    public var accent: HatchRGB
    public var gem: HatchGemShape

    public var id: String { name }

    public init(name: String, background: HatchRGB, accent: HatchRGB, gem: HatchGemShape) {
        self.name = name
        self.background = background
        self.accent = accent
        self.gem = gem
    }

    public static let fallback = HatchTheme(
        name: "Ember",
        background: HatchRGB(0.98, 0.78, 0.66),
        accent: HatchRGB(0.90, 0.32, 0.22),
        gem: .crystal
    )
}

/// The stone the gems draw. The raw value is the drawing index.
public enum HatchGemShape: Int, CaseIterable, Equatable, Hashable, Sendable {
    case crystal = 0
    case droplet
    case spike
    case round

    public var name: String {
        switch self {
        case .crystal: "Crystal"
        case .droplet: "Droplet"
        case .spike: "Spike"
        case .round: "Round"
        }
    }
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct HatchRGB: Equatable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = Self.channel(red)
        self.green = Self.channel(green)
        self.blue = Self.channel(blue)
    }

    private static func channel(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}

/// A rectangle in scene points, y down.
public struct HatchRect: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }

    public func contains(_ point: Vec2, slop: Double = 0) -> Bool {
        point.x >= x - slop && point.x <= x + width + slop && point.y >= y - slop && point.y <= y + height + slop
    }
}
