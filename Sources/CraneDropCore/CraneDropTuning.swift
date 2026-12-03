import Foundation

/// Shared numbers for the crane hero. The SwiftUI view, the tests and
/// `webports/cranedrophero-core.mjs` all read these; the web port copies the values.
public enum CraneTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    /// SplitMix64 seed for the opening sway and the stone veins. A caller can pass another.
    public static let defaultSeed: UInt64 = 0xC7A11E

    public static let maxFrame = 0.1
    public static let substep = 1.0 / 240.0

    public static let mastX = 58.0
    public static let mastHalf = 15.0
    public static let mastTopY = 140.0
    public static let mastBaseY = 790.0
    public static let mastBays = 12
    public static let jibLength = 236.0
    public static let jibDepth = 22.0
    public static let jibBays = 8
    public static let counterLength = 36.0
    public static let counterBays = 2
    public static let peak = 28.0

    /// One cell per glyph. The stone fills the O cell.
    public static let cellWidth = 46.0
    public static let cellHeight = 86.0
    public static let wordTop = 400.0
    /// The word starts to the right of the mast, so the tower does not cover a letter.
    public static var wordClear: Double { mastX + mastHalf + 20 }
    public static let maxGlyphs = 8

    /// Matches the cap box of a 64-point bold O: 46 × 46, a 10-point ring, a 26-point hole.
    public static let blockWidth = 46.0
    public static let blockHeight = 46.0
    public static let holeRadius = 13.0
    public static let blockCorner = 12.0
    /// Cap ink sits this far above a middle-baseline draw point, so letters meet the stone.
    public static let capLift = 5.0

    public static let raisedLength = 62.0
    public static let hangLength = 168.0
    public static let minLength = 40.0
    /// How far a drag may pull the block sideways, in points.
    public static let maxSway = 130.0
    public static let maxAngle = 1.05
    public static let omegaCap = 6.0

    /// Points per second squared. The pendulum and the web port share this.
    public static let gravity = 2100.0
    /// Linear angular damping, 1/s. Energy leaves through this term.
    /// Light enough that the block still swings after the jib is home, strong enough to seat it.
    public static let damping = 1.35

    public static let jibStart = -0.78
    public static let jibDuration = 1.05
    /// The block sways at the hang until this time, then the cable eases into the slot.
    public static let swayUntil = 2.3
    /// Kept for a caller who shortens the cable before the drop. The reel starts at the hang.
    public static let jibLead = 0.42
    public static let lowerDuration = 0.95
    public static let dropDuration = 0.9
    public static let liftDuration = 0.4
    public static let scrollDuration = 1.35

    public static let settleAngle = 0.05
    public static let settleOmega = 0.22
    public static let seatAngle = 0.045
    public static let seatOmega = 0.18
    public static let lengthSlack = 1.25
    /// If the sway has not calmed by here, the cable drops anyway.
    public static let forceDrop = 4.2
    /// Seconds after the current drop starts. A later drag gets this whole window again.
    public static let forceSeat = 6.4

    public static let heroLift = 56.0
    public static let bandHeight = 250.0
    public static let marqueeSpeed = 42.0
    public static let veinCount = 4

    public static let tagline = "Quarried, cut, and finished."
    public static let marquee = ["MARBLE SLABS", "GRANITE", "LIMESTONE"]
    public static let ctaLabel = "See the stone"
    public static let dropAction = "Drop the stone"
    public static let accessibilityHint = "Drops the stone into the word."

    public static let wordmarkY = wordTop
    public static let taglineGap = 22.0
    public static let ctaWidth = 168.0
    public static let ctaHeight = 46.0

    public static let backgroundTop = CraneRGB(0.969, 0.953, 0.925)
    public static let backgroundBottom = CraneRGB(0.910, 0.882, 0.831)
    public static let orange = CraneRGB(0.886, 0.365, 0.094)
    public static let orangeDark = CraneRGB(0.620, 0.220, 0.055)
    public static let ink = CraneRGB(0.110, 0.098, 0.082)
    public static let stone = CraneRGB(0.780, 0.748, 0.700)
    public static let stoneLight = CraneRGB(0.910, 0.882, 0.835)
    public static let stoneVein = CraneRGB(0.545, 0.510, 0.460)
    public static let stoneEdge = CraneRGB(0.420, 0.388, 0.345)
    public static let muted = CraneRGB(0.420, 0.388, 0.345)
    public static let paper = CraneRGB(0.969, 0.953, 0.925)
    public static let band = CraneRGB(0.090, 0.082, 0.074)
    public static let bandInk = CraneRGB(0.953, 0.933, 0.894)
    public static let bandMuted = CraneRGB(0.640, 0.600, 0.545)
    public static let rule = CraneRGB(0.886, 0.365, 0.094)

    public static let fallbackWord = ["O", "N", "Y", "X"]
}

/// One stat in the dark band. `value` is the number the counter eases toward.
public struct CraneStat: Equatable, Hashable, Sendable, Identifiable {
    public var id: String
    public var label: String
    public var value: Int
    public var suffix: String

    public init(id: String? = nil, label: String, value: Int, suffix: String = "") {
        let name = label.isEmpty ? "Stat" : label
        self.id = id ?? name
        self.label = name
        self.value = min(max(value, 0), 99_999)
        self.suffix = suffix
    }

    public static let samples: [CraneStat] = [
        CraneStat(label: "Years", value: 86),
        CraneStat(label: "Quarries", value: 40),
        CraneStat(label: "Finishes", value: 12),
    ]
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct CraneRGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// A rectangle in scene points, y down.
public struct CraneRect: Equatable, Sendable {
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
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public var center: Vec2 { Vec2(midX, midY) }

    public func contains(_ point: Vec2) -> Bool {
        point.x >= x && point.x <= x + width && point.y >= y && point.y <= y + height
    }
}
