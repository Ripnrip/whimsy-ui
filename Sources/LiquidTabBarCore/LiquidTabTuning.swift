import Foundation

/// Shared numbers for the liquid tab bar. The SwiftUI view, the tests and
/// `webports/liquidtabbar-core.mjs` all read these; the web port copies the values.
///
/// Springs and curves live here so the view does not invent a second set.
/// Defaults follow the motion rules: critically damped move at response 0.4,
/// bounce only after a drag that carried momentum, rubber-band c = 0.55.
public enum LiquidTabTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let barInset = 15.6
    public static let barHeight = 64.0
    /// Home indicator sits near the bottom. The bar floats 16 pt above it.
    public static let homeIndicatorY = 826.0
    public static let barBottom = 34.0
    public static var barY: Double { sceneHeight - barBottom - barHeight }
    public static var tabsBarWidth: Double { sceneWidth * 0.92 }
    public static var searchBarWidth: Double { sceneWidth - 8 }
    public static var barRadius: Double { barHeight / 2 }

    public static let blobInsetY = 6.0
    public static var blobHeight: Double { barHeight - blobInsetY * 2 }
    public static let blobPadX = 4.0

    /// Critically damped reposition. `.spring(response: 0.4, dampingFraction: 1.0)`.
    public static let defaultSpringResponse = 0.4
    public static let defaultSpringDamping = 1.0
    /// Bounce after a drag release that carried momentum. Visible bounce stays in 0.1…0.3.
    public static let flickDamping = 0.8
    public static let sheetResponse = 0.3
    public static let sheetDamping = 0.8

    public static let defaultBlobStretch = 0.74
    public static let minBlobStretch = 0.0
    public static let maxBlobStretch = 0.85
    public static let minSpringResponse = 0.18
    public static let maxSpringResponse = 0.8
    public static let minSpringDamping = 0.7
    public static let maxSpringDamping = 1.2

    public static let defaultGlassThickness = 1.0
    public static let defaultGlassBlur = 18.0
    public static let defaultRefraction = 0.72
    public static let minGlassThickness = 0.4
    public static let maxGlassThickness = 1.8
    public static let minGlassBlur = 6.0
    public static let maxGlassBlur = 32.0
    public static let minRefraction = 0.0
    public static let maxRefraction = 1.4

    /// Reference timing for the edge-refraction highlight.
    public static let refractionDuration = 0.44

    public static let pressScale = 0.97
    public static let pressDuration = 0.12
    public static let pressHysteresis = 10.0
    public static let selectBounce = 1.06
    public static let enterScale = 0.94
    public static let crossfadeBlur = 2.0

    public static let staggerMin = 0.030
    public static let staggerMax = 0.080
    public static let morphDuration = 0.50
    public static let morphExitDuration = 0.28
    public static let searchFadeDuration = 0.28
    public static let sheetDuration = 0.42
    public static let typeInterval = 0.078
    public static let caretPeriod = 0.53
    public static let typedPlaceholder = "sunset"

    public static let rubberbandC = 0.55
    public static let deceleration = 0.998
    public static let dragSlop = 8.0

    public static let badgeSpringResponse = 0.32
    public static let badgeSpringDamping = 0.78
    public static let maxBadge = 99

    public static let defaultTint = LiquidTabRGB(0.12, 0.46, 0.96)
    public static let oceanDeep = LiquidTabRGB(0.05, 0.22, 0.38)
    public static let oceanMid = LiquidTabRGB(0.10, 0.42, 0.58)
    public static let oceanFoam = LiquidTabRGB(0.78, 0.90, 0.94)
    public static let glassFill = LiquidTabRGB(1.0, 1.0, 1.0)
    public static let glassFillDark = LiquidTabRGB(0.16, 0.18, 0.22)
    public static let ink = LiquidTabRGB(0.18, 0.22, 0.28)
    public static let inkMuted = LiquidTabRGB(0.42, 0.48, 0.54)
    public static let inkDark = LiquidTabRGB(0.92, 0.94, 0.96)
    public static let badgeFill = LiquidTabRGB(0.92, 0.22, 0.28)

    public static let accessibilityBar = "Tab bar"
    public static let searchFieldLabel = "Search"
    public static let searchPlaceholder = "Search"
    public static let backLabel = "Back"
    public static let defaultAlertCount = 3

    public static let suggestions: [String] = [
        "Sunset cliffs",
        "Sunset sail",
        "Sunset beach walk",
    ]

    public static var defaultTabs: [LiquidTabItem] {
        [
            LiquidTabItem(id: "home", symbol: "house.fill", title: "Home"),
            LiquidTabItem(id: "saved", symbol: "bookmark.fill", title: "Saved"),
            LiquidTabItem(id: "trips", symbol: "suitcase.fill", title: "Trips"),
            LiquidTabItem(id: "alerts", symbol: "bell.fill", title: "Alerts", badge: defaultAlertCount),
            LiquidTabItem(id: "search", symbol: "magnifyingglass", title: "Search", isSearch: true),
        ]
    }

    /// SwiftUI spring response → stiffness. ω = 2π / response, k = ω².
    public static func stiffness(response: Double) -> Double {
        let r = max(response, 0.05)
        let omega = 2 * Double.pi / r
        return omega * omega
    }
}

/// One sRGB colour. Channels are 0…1.
public struct LiquidTabRGB: Equatable, Sendable, Codable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public func clamped() -> LiquidTabRGB {
        LiquidTabRGB(
            LiquidTabMath.clamp01(red),
            LiquidTabMath.clamp01(green),
            LiquidTabMath.clamp01(blue)
        )
    }
}
