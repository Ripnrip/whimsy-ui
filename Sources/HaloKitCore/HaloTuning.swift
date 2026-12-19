import Foundation

/// Shared numbers for the halo kit. The SwiftUI views, the tests and
/// `webports/halokit-core.mjs` all read these; the web port copies the values.
public enum HaloTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let columns = 3
    public static let rows = 3
    public static let marginX = 18.0
    public static let gridTop = 78.0
    public static let gapX = 12.0
    public static let gapY = 14.0
    public static let cellWidth = 110.0
    public static let cellHeight = 214.0
    public static let controlHeight = 176.0
    public static let captionGap = 10.0

    public static let minLineWidth = 0.5
    public static let maxLineWidth = 4.0
    public static let defaultLineWidth = 1.5

    public static let minBloomRadius = 0.0
    public static let maxBloomRadius = 36.0
    public static let defaultBloomRadius = 12.0

    public static let minBloomOpacity = 0.0
    public static let maxBloomOpacity = 1.0
    public static let defaultBloomOpacity = 0.62

    public static let minHaloLength = 0.1
    public static let maxHaloLength = 1.0
    public static let defaultHaloLength = 0.34

    public static let minLights = 1
    public static let maxLights = 4
    public static let defaultLights = 1

    public static let minSpeed = -2.0
    public static let maxSpeed = 2.0
    /// One revolution every 4 seconds. The focus timer is 5 seconds and is not locked to this.
    public static let defaultSpeed = 0.25

    public static let minHueShift = -1.0
    public static let maxHueShift = 1.0
    public static let defaultHueShift = 0.0

    public static let minSaturation = 0.0
    public static let maxSaturation = 1.0
    public static let defaultSaturation = 1.0

    public static let minIntensity = 0.0
    public static let maxIntensity = 1.0
    public static let defaultIdle = 0.18
    public static let defaultActive = 1.0

    public static let minPulsePeriod = 0.5
    public static let maxPulsePeriod = 8.0
    /// Reduce Motion breathes the opacity on this period and does not rotate the stroke.
    public static let pulsePeriod = 2.4

    public static let defaultRadius = 22.0
    public static let timerDuration = 5.0
    public static let stepperFlip = 0.36
    public static let colorStopCount = 4
    public static let edgeSamples = 72
    public static let starCount = 5
    public static let segmentCount = 3
    public static let sliderMax = 100.0
    public static let thumbGlow = 0.2
    public static let randomSeed: UInt64 = 0x0A0A_0C59

    /// #0A0A0C
    public static let surface = HaloRGB(r: 10.0 / 255.0, g: 10.0 / 255.0, b: 12.0 / 255.0)
    /// #121216 raised card
    public static let raised = HaloRGB(r: 18.0 / 255.0, g: 18.0 / 255.0, b: 22.0 / 255.0)
    /// #F4F1EA
    public static let ink = HaloRGB(r: 244.0 / 255.0, g: 241.0 / 255.0, b: 234.0 / 255.0)
    /// #A1A1AA
    public static let mute = HaloRGB(r: 161.0 / 255.0, g: 161.0 / 255.0, b: 170.0 / 255.0)
    /// #16161A graphite
    public static let graphite = HaloRGB(r: 22.0 / 255.0, g: 22.0 / 255.0, b: 26.0 / 255.0)
    /// #0E1420 midnight
    public static let midnight = HaloRGB(r: 14.0 / 255.0, g: 20.0 / 255.0, b: 32.0 / 255.0)

    public static let switchTitle = "Airplane mode"
    public static let searchPrompt = "Search"
    public static let uploadFilename = "OneLight.mov"
    public static let cardTitle = "One Light"
    public static let cardChip = "Collected"
    public static let cardBarcode = "ONE LIGHT"
    public static let focusLabel = "Focus"
    public static let sliderLabel = "Glow"
    public static let ratingLabel = "Rating"
    public static let stepperLabel = "Count"
    public static let segmentLabel = "Schedule"
    public static let defaultSegments = ["Day", "Dusk", "Night"]

    /// Halo bounds for each control, in points. The card uses the cell. The ring is a circle.
    public static func box(_ id: HaloControlID) -> (width: Double, height: Double, radius: Double) {
        switch id {
        case .glowSwitch: (84, 32, 16)
        case .glowSearch: (96, 40, 14)
        case .glowUpload: (96, 36, 10)
        case .glowSlider: (96, 32, 16)
        case .holoPass: (cellWidth, controlHeight, 22)
        case .glowStepper: (96, 40, 20)
        case .glowRating: (96, 32, 8)
        case .glowSegmented: (96, 36, 12)
        case .glowFocus: (78, 78, 39)
        }
    }

    public static func byte(_ channel: Double) -> HaloRGB {
        let c = channel / 255.0
        return HaloRGB(r: c, g: c, b: c)
    }

    public static func rgb(_ r: Double, _ g: Double, _ b: Double) -> HaloRGB {
        HaloRGB(r: r / 255.0, g: g / 255.0, b: b / 255.0)
    }

    public static func stops(for palette: HaloPalette) -> [HaloRGB] {
        switch palette {
        case .spectrum:
            return []
        case .aurora:
            return [rgb(124, 255, 178), rgb(92, 225, 230), rgb(122, 162, 255), rgb(199, 125, 255)]
        case .sunset:
            return [rgb(255, 184, 107), rgb(255, 107, 107), rgb(255, 77, 141), rgb(122, 92, 255)]
        case .ocean:
            return [rgb(127, 219, 255), rgb(61, 139, 255), rgb(27, 77, 140), rgb(165, 243, 252)]
        case .monoWhite:
            return [rgb(255, 255, 255), rgb(244, 244, 245)]
        case .candy:
            return [rgb(255, 138, 212), rgb(255, 209, 102), rgb(124, 255, 178), rgb(138, 180, 255)]
        case .ember:
            return [rgb(255, 176, 32), rgb(255, 90, 31), rgb(225, 29, 72), rgb(251, 191, 36)]
        case .custom:
            return []
        }
    }

    public static let customFallback = [rgb(255, 80, 160), rgb(80, 200, 255)]
}

public enum HaloCurve: String, CaseIterable, Sendable, Equatable, Codable {
    case linear
    case easeInOut
    case pulse
    case spring

    public var spokenName: String {
        switch self {
        case .linear: "Linear"
        case .easeInOut: "Ease in out"
        case .pulse: "Pulse"
        case .spring: "Spring"
        }
    }
}

public enum HaloDirection: String, CaseIterable, Sendable, Equatable, Codable {
    case clockwise
    case counterClockwise

    public var sign: Double { self == .clockwise ? 1 : -1 }

    public var spokenName: String {
        switch self {
        case .clockwise: "Clockwise"
        case .counterClockwise: "Counter-clockwise"
        }
    }
}

public enum HaloCornerStyle: String, CaseIterable, Sendable, Equatable, Codable {
    case sharp
    case rounded
    case capsule
    case continuous

    public var spokenName: String {
        switch self {
        case .sharp: "Sharp"
        case .rounded: "Rounded"
        case .capsule: "Capsule"
        case .continuous: "Continuous"
        }
    }
}

public enum HaloBackground: String, CaseIterable, Sendable, Equatable, Codable {
    case oled
    case graphite
    case midnight

    public var tone: HaloRGB {
        switch self {
        case .oled: HaloTuning.surface
        case .graphite: HaloTuning.graphite
        case .midnight: HaloTuning.midnight
        }
    }

    public var spokenName: String {
        switch self {
        case .oled: "OLED black"
        case .graphite: "Graphite"
        case .midnight: "Midnight"
        }
    }
}

public enum HaloPalette: String, CaseIterable, Sendable, Equatable, Codable {
    case spectrum
    case aurora
    case sunset
    case ocean
    case monoWhite
    case candy
    case ember
    case custom

    public var spokenName: String {
        switch self {
        case .spectrum: "Spectrum"
        case .aurora: "Aurora"
        case .sunset: "Sunset"
        case .ocean: "Ocean"
        case .monoWhite: "Mono White"
        case .candy: "Candy"
        case .ember: "Ember"
        case .custom: "Custom"
        }
    }
}
