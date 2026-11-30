import Foundation

/// Shared numbers for the holographic depth dissolve. The SwiftUI view, the tests
/// and `webports/holodepthdissolve-core.mjs` all read these; the web port copies the values.
public enum HoloDepthTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let cardWidth = 300.0
    public static let cardHeight = 420.0
    public static let cardX = 45.0
    public static let cardY = 188.0
    public static let cardCorner = 22.0

    public static let wordmark = "HOLO"
    public static let caption = "DEPTH"
    public static let hint = "DRAG TO SCRUB"
    public static let wordmarkY = 96.0
    public static let captionY = 128.0
    public static let hintY = 668.0
    public static let readoutY = 708.0
    public static let trackY = 640.0
    public static let trackHeight = 3.0

    /// One way, collage A to collage B. 216 frames of 1/60 s land on the far end.
    public static let cycleDuration = 216.0 / 60.0
    public static let maxFrame = 0.05
    /// VoiceOver step, as a fraction of the dissolve.
    public static let scrubStep = 0.05

    public static let defaultSeed: UInt64 = 55
    public static let collageASeed: UInt64 = 55
    public static let collageBSeed: UInt64 = 91
    public static let speckCount = 6

    /// Radial falloff for the procedural depth map. The centre is near.
    public static let radialInner = 0.08
    public static let radialOuter = 0.62
    public static let radialWeight = 0.72
    public static let noiseWeight = 0.28
    public static let noiseFrequency = 3.4

    /// Half-width of the fluid tent. Far pixels only open near the middle.
    /// Near pixels open across the whole 0…1 range and still sit at 0 on the ends.
    public static let farHalf = 0.20
    public static let nearHalf = 0.50

    public static let curlFrequency = 2.6
    public static let curlEpsilon = 0.02
    public static let flowX = 0.17
    public static let flowY = 0.09
    /// Displacement in card units (0…1) at fluid 1.
    public static let maxShift = 0.075
    public static let depthShift = 0.035
    /// Extra push away from the centre, so a near region lifts as it swirls.
    public static let lift = 0.028
    /// Slow rotation, in card units at one radius from the centre, at fluid 1.
    public static let spin = 0.045
    /// A steady drift so a quiet curl sample still moves while the pixel is fluid.
    public static let drift = 0.012

    /// How much of a fully fluid pixel is thin-film. The rest keeps the displaced photo,
    /// so the collage is still visible as it liquifies.
    public static let filmPeak = 0.86
    public static let filmScroll = 0.23
    public static let filmFrequency = 2.3

    /// Where the photo commits from A to B. Near depth commits earlier.
    public static let mixCenter = 0.50
    public static let mixHalf = 0.09
    public static let mixDepth = 0.07

    /// Non-Metal fallback. Both peak at progress 0.5 and are zero at the ends.
    public static let maxBlur = 16.0
    public static let maxHue = 128.0

    public static let backgroundTop = HoloRGB(0.05, 0.05, 0.08)
    public static let backgroundBottom = HoloRGB(0.02, 0.02, 0.04)
    public static let paper = HoloRGB(0.91, 0.89, 0.84)
    public static let ink = HoloRGB(0.90, 0.91, 0.94)
    public static let captionColor = HoloRGB(0.62, 0.66, 0.74)
    public static let track = HoloRGB(1, 1, 1)
    public static let trackFill = HoloRGB(0.78, 0.86, 0.78)

    public static let accessibilityLabel = "Holographic depth dissolve"
    public static let accessibilityHint = "Drag sideways to scrub the dissolve."
    public static let showCollageA = "Show collage A"
    public static let showCollageB = "Show collage B"
    public static let playAction = "Play"

    public static var cardRect: HoloRect {
        HoloRect(x: cardX, y: cardY, width: cardWidth, height: cardHeight)
    }
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct HoloRGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// A rectangle in scene points, y down. The core stays off CoreGraphics.
public struct HoloRect: Equatable, Sendable {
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
        point.x >= x - slop && point.x <= x + width + slop
            && point.y >= y - slop && point.y <= y + height + slop
    }
}
