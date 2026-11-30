import Foundation

/// Shared numbers for the bending bracket nav. The SwiftUI view, the tests and
/// `webports/bendbracket-core.mjs` all read these; the web port copies the values.
public enum BendBracketTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let navWidth = 172.0
    public static let articleX = 184.0
    public static let articleTop = 148.0
    public static let articleHeight = 656.0
    public static let articleInset = 14.0

    /// The spine of the indicator, in the page's coordinates.
    public static let lineX = 22.0
    public static let rowPitch = 74.0
    public static let firstRowCenter = 196.0
    /// How far the line runs past the first and last row, as a fraction of the pitch.
    public static let linePad = 0.78

    public static let titleRestX = 44.0
    public static let titleSlide = 9.0
    public static let contentsY = 150.0
    public static let wordmarkY = 58.0
    public static let deckY = 82.0

    public static let stroke = 2.25
    /// Half the settled bracket, in points. The flat of the curve wraps one title.
    public static let settledHalf = 22.0
    /// How far the settled bracket bows to the right of the spine.
    public static let settledReach = 18.0
    /// Outer fraction of the bracket that is shoulder rather than flat.
    public static let shoulder = 0.40
    /// The width spring is not allowed to pinch the curve into a spike.
    public static let minimumHalf = 8.0
    public static let sampleCount = 80

    /// SwiftUI spring bounce. ζ = 1 − bounce.
    public static let bounce = 0.36
    public static let dampingRatio = 1 - bounce
    public static let stiffness = 84.0
    public static let widthStiffness = 150.0
    public static let widthDamping = 0.76
    /// Points per second of center velocity become this many points of extra half-width.
    public static let stretchGain = 0.10
    public static let maxExtraHalf = 36.0
    /// Velocity added per point of travel when the selection changes, capped.
    public static let impulseGain = 1.05
    public static let maxImpulse = 240.0
    public static let maxVelocity = 520.0
    public static let settleTolerance = 0.08

    /// Lateral wobble, in points, at a full shimmer envelope. Kept small so the bracket stays smooth.
    public static let shimmerAmplitude = 0.35
    /// Center speed, in points per second, that drives the shimmer envelope to 1.
    public static let shimmerSpeed = 240.0
    public static let shimmerRise = 7.0
    public static let shimmerFall = 3.2

    /// Reduce Motion crossfades the old bracket into the new one. It does not travel.
    public static let crossfadeDuration = 0.34
    /// Emphasis falls off across this fraction of a row.
    public static let emphasisSpan = 0.70

    /// A section becomes the active one once its top passes this far into the viewport.
    public static let scrollAnchor = 72.0

    public static let defaultSeed: UInt64 = 54

    public static let wordmark = "FIELD BOOK"
    public static let deck = "A bending line along the coast"
    public static let contentsLabel = "CONTENTS"

    public static let paper = BendRGB(0.965, 0.949, 0.918)
    public static let rail = BendRGB(0.945, 0.925, 0.886)
    public static let ink = BendRGB(0.11, 0.12, 0.15)
    public static let titleDim = BendRGB(0.45, 0.42, 0.36)
    public static let titleActive = BendRGB(0.09, 0.18, 0.42)
    public static let line = BendRGB(0.17, 0.38, 0.82)
    public static let lineCore = BendRGB(0.10, 0.28, 0.70)
    public static let kicker = BendRGB(0.17, 0.38, 0.82)
    public static let body = BendRGB(0.22, 0.20, 0.17)
    public static let rule = BendRGB(0.76, 0.71, 0.62)
    public static let deckColor = BendRGB(0.40, 0.37, 0.32)

    public static let accessibilityLabel = "Table of contents"
    public static let accessibilityHint = "Shows the section in the article."
    public static let nextAction = "Next section"
    public static let previousAction = "Previous section"
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct BendRGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}
