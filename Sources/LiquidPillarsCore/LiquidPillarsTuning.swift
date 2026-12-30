import Foundation

/// Shared numbers for the liquid pillars. The SwiftUI view, the tests and
/// `webports/liquidpillars-core.mjs` all read these; the web port copies the values.
public enum LiquidPillarsTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let maxFrame = 0.1
    public static let substep = 1.0 / 240.0

    public static let stageInsetX = 24.0
    public static let stageTop = 248.0
    public static let stageHeight = 420.0
    public static let headerY = 118.0
    public static let captionY = 152.0
    public static let paletteY = 704.0

    public static let minPillars = 3
    public static let maxPillars = 9
    public static let defaultPillars = 7
    public static let minSpacing = 4.0
    public static let maxSpacing = 18.0
    public static let defaultSpacing = 10.0
    public static let softRectRadius = 14.0

    public static let minWaveSpeed = 0.0
    public static let maxWaveSpeed = 2.5
    public static let defaultWaveSpeed = 0.65
    public static let minViscosity = 0.1
    public static let maxViscosity = 1.0
    public static let defaultViscosity = 0.45
    public static let minSpecular = 0.2
    public static let maxSpecular = 1.0
    public static let defaultSpecular = 0.72
    public static let minIridescence = 0.0
    public static let maxIridescence = 1.0
    public static let defaultIridescence = 0.65
    public static let minRippleStrength = 0.0
    public static let maxRippleStrength = 1.5
    public static let defaultRippleStrength = 0.85

    public static let noiseScale = 0.009
    public static let warpAmount = 1.55
    public static let octaveCount = 4
    public static let normalEpsilon = 1.6
    public static let heightScale = 11.0

    public static let rippleSpeed = 148.0
    public static let rippleWidth = 22.0
    public static let rippleWave = 0.092
    public static let rippleLife = 2.8
    public static let ripplePrune = 0.018
    public static let maxRipples = 12
    public static let rippleImpulse = 1.0

    public static let lightX = -0.35
    public static let lightY = -0.55
    public static let lightZ = 0.76

    public static let hairline = 0.7
    public static let shadowLift = 10.0
    public static let cellSize = 2.0

    public static let breatheScale = 0.12
    public static let stillTime = 0.0

    public static let wordmark = "LIQUID"
    public static let caption = "PILLARS"
    public static let accessibilityLabel = "Liquid metal pillars"
    public static let accessibilityHint = "Double-tap to send a ripple."
    public static let sendRippleAction = "Send ripple"

    public static let obsidian = LiquidPillarsRGB(0x07 / 255.0, 0x08 / 255.0, 0x0B / 255.0)
    public static let midnight = LiquidPillarsRGB(0.04, 0.06, 0.12)
    public static let graphite = LiquidPillarsRGB(0.10, 0.11, 0.13)
    public static let glow = LiquidPillarsRGB(0.28, 0.32, 0.48)

    public static func background(_ tone: LiquidPillarsBackgroundTone) -> LiquidPillarsRGB {
        switch tone {
        case .obsidian: obsidian
        case .midnight: midnight
        case .graphite: graphite
        }
    }
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct LiquidPillarsRGB: Equatable, Sendable, Codable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public func clamped() -> LiquidPillarsRGB {
        LiquidPillarsRGB(
            WhimsyMath.clamp01(red),
            WhimsyMath.clamp01(green),
            WhimsyMath.clamp01(blue)
        )
    }
}
