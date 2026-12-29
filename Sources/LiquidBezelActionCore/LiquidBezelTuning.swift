import Foundation

/// Shared numbers for the liquid Action Button. The SwiftUI view, the tests and
/// `webports/liquidbezel-core.mjs` all read these; the web port copies the values.
public enum LiquidBezelTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let defaultLiquid = 0.55
    public static let defaultNeckThickness = 16.0
    public static let minNeckThickness = 6.0
    public static let maxNeckThickness = 28.0
    public static let defaultPillCorner = 22.0
    public static let minPillCorner = 10.0
    public static let maxPillCorner = 28.0

    /// SwiftUI `.spring(response:dampingFraction:)`. Critically damped: a tap carries no momentum.
    public static let popResponse = 0.40
    public static let popDamping = 1.0
    /// Exits run slightly faster than entrances. Retract carries momentum, so damping 0.8.
    public static let retractResponse = 0.32
    public static let retractDamping = 0.8
    public static let minResponse = 0.18
    public static let maxResponse = 0.80
    public static let minDamping = 0.70
    public static let maxDamping = 1.20

    public static let idleTimeout = 1.80
    public static let minIdleTimeout = 0.80
    public static let maxIdleTimeout = 8.0

    /// Press feedback: scale 0.97 on touch-down, 100–160 ms.
    public static let pressScale = 0.97
    public static let pressDuration = 0.12
    public static let pressHysteresis = 10.0

    /// Hold arms after this, then the ring fills linearly. Slow where the user is deciding.
    public static let holdArm = 0.38
    public static let holdFillDuration = 1.20
    /// Release of an unfinished hold. Fast where the system responds.
    public static let holdReleaseDuration = 0.16

    public static let morphDuration = 0.22
    public static let morphBlur = 2.0
    public static let labelStagger = 0.045
    public static let reduceFadeDuration = 0.18
    public static let reduceScale = 0.97

    public static let settleTolerance = 0.0015
    public static let maxFrame = 0.1
    public static let maxSubstep = 1.0 / 240.0

    public static let phoneX = 52.0
    public static let phoneY = 86.0
    public static let phoneWidth = 286.0
    public static let phoneHeight = 620.0
    public static let phoneCorner = 52.0
    public static let bezel = 12.0

    public static let islandWidth = 108.0
    public static let islandHeight = 32.0
    public static let islandTop = 18.0

    public static let buttonWidth = 7.0
    public static let buttonHeight = 54.0
    /// Distance from the phone top to the Action Button centre.
    public static let buttonOffsetY = 168.0

    public static let pillWidth = 176.0
    public static let pillHeight = 54.0
    public static let pillGap = 28.0
    /// Enter scale. Never 0.
    public static let pillEnterScale = 0.94

    public static let buttonRadius = 16.0
    public static let pillBlobRadius = 22.0

    public static let islandGlyphSize = 18.0
    public static let islandGlow = 10.0
    /// Stage crop. The left rail and the island fill the 390 pt frame.
    public static let cropScale = 1.58
    public static let cropX = 22.0
    public static let cropY = 52.0
    public static let sdfBlend = 16.0
    public static let islandEnterResponse = 0.36
    public static let islandEnterDamping = 1.0

    public static let accessibilityHint = "Double-tap to switch."
    public static let holdHint = "Press and hold to confirm."

    public static var phoneCenterX: Double { phoneX + phoneWidth / 2 }
    public static var screenX: Double { phoneX + bezel }
    public static var screenY: Double { phoneY + bezel }
    public static var screenWidth: Double { phoneWidth - bezel * 2 }
    public static var screenHeight: Double { phoneHeight - bezel * 2 }
    public static var screenCorner: Double { phoneCorner - 6 }

    public static var buttonCenter: Vec2 {
        Vec2(phoneX + 1.5, phoneY + buttonOffsetY)
    }

    public static var islandCenter: Vec2 {
        Vec2(phoneCenterX, phoneY + bezel + islandTop + islandHeight / 2)
    }

    public static var pillRestCenter: Vec2 {
        Vec2(phoneX + bezel + pillGap + pillWidth / 2, buttonCenter.y)
    }

    /// Convert a SwiftUI spring response into WhimsySpring stiffness (ω = 2π / response).
    public static func stiffness(response: Double) -> Double {
        let r = max(response, 0.05)
        let omega = (2 * Double.pi) / r
        return omega * omega
    }
}

/// Motion tokens shared by the core, the view and the web port. No near-duplicate values.
public enum LiquidBezelTokens {
    public static let easeOut = (0.23, 1.0, 0.32, 1.0)
    public static let easeInOut = (0.77, 0.0, 0.175, 1.0)
    public static let sheet = (0.32, 0.72, 0.0, 1.0)
    public static let popResponse = LiquidBezelTuning.popResponse
    public static let popDamping = LiquidBezelTuning.popDamping
    public static let retractResponse = LiquidBezelTuning.retractResponse
    public static let retractDamping = LiquidBezelTuning.retractDamping
}
