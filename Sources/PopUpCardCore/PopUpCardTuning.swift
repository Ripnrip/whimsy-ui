import Foundation

/// Shared numbers for the pop-up card. The SwiftUI view, the tests and
/// `webports/popupcard-core.mjs` all read these; the web port copies the values.
public enum PopUpCardTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    /// Each page, spine to fore-edge, and the page height.
    public static let pageWidth = 156.0
    public static let pageHeight = 228.0
    public static let paperThickness = 1.15
    public static let coverThickness = 2.4

    public static let defaultSeed: UInt64 = 0xC4A2_D00D
    public static let flickerSalt: UInt64 = 0x51F1_C4E2
    public static let snowSalt: UInt64 = 0x5A0F_11A4

    public static let maxFrame = 0.1
    public static let substep = 1.0 / 240.0

    /// Cover drag: horizontal points that sweep the cover from shut to flat.
    public static let dragSpan = 220.0
    public static let openSnap = 0.55
    public static let openDuration = 1.35
    public static let closeDuration = 1.15

    public static let pullStiffness = 86.0
    public static let pullDamping = 0.34
    public static let pullWobble = 0.085

    public static let inkSpeedDefault = 1.0
    public static let inkSpeedMin = 0.35
    public static let inkSpeedMax = 2.4
    /// Seconds to write the default message at speed 1.
    public static let inkDuration = 2.6

    public static let snowMax = 48
    public static let snowFall = 28.0
    public static let snowDrift = 7.0

    public static let windowCount = 7
    public static let flickerStart = 0.18
    public static let flickerGap = 0.22

    public static let lampAngleDefault = 0.72
    public static let lampAngleMin = 0.15
    public static let lampAngleMax = 1.35
    public static let shadowDefault = 0.72
    public static let snowDefault = 0.7

    public static let recipientDefault = "Gurinder"
    public static let christmasMessage = "Merry Christmas, Gurinder. Here's to a whimsical year."
    public static let genericMessage = "Hello, Gurinder. Here's to a whimsical year."
    public static let coverTitle = "Merry Christmas"
    public static let genericTitle = "For you"

    public static let closedLabel = "Pop-up Christmas card, closed. Double-tap to open."
    public static let openLabel = "Pop-up Christmas card, open."
    public static let pullLabel = "Sleigh pull tab"
    public static let openAction = "Open"
    public static let closeAction = "Close"

    public static let recipientLimit = 40
    public static let messageLimit = 160

    /// Desk and lamp, sRGB 0…1. The canvas port copies the same triples.
    public static let walnut = PopUpRGB(0.23, 0.14, 0.09)
    public static let walnutLight = PopUpRGB(0.38, 0.24, 0.15)
    public static let walnutDark = PopUpRGB(0.12, 0.07, 0.045)
    public static let cream = PopUpRGB(0.96, 0.93, 0.86)
    public static let creamShade = PopUpRGB(0.86, 0.80, 0.70)
    public static let foilGold = PopUpRGB(0.72, 0.58, 0.28)
    public static let ink = PopUpRGB(0.22, 0.16, 0.12)
    public static let pine = PopUpRGB(0.18, 0.32, 0.24)
    public static let ribbon = PopUpRGB(0.55, 0.16, 0.20)

    public static func clampLamp(_ angle: Double) -> Double {
        PopUpCardMath.clamp(angle.isFinite ? angle : lampAngleDefault, lampAngleMin, lampAngleMax)
    }

    public static func clampShadow(_ value: Double) -> Double {
        PopUpCardMath.clamp01(value.isFinite ? value : shadowDefault)
    }

    public static func clampSnow(_ value: Double) -> Double {
        PopUpCardMath.clamp01(value.isFinite ? value : snowDefault)
    }

    public static func clampInkSpeed(_ value: Double) -> Double {
        PopUpCardMath.clamp(value.isFinite ? value : inkSpeedDefault, inkSpeedMin, inkSpeedMax)
    }

    public static func clampName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return recipientDefault }
        return String(trimmed.prefix(recipientLimit))
    }

    public static func clampMessage(_ message: String, preset: PopUpCardPreset) -> String {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return preset.defaultMessage }
        return String(trimmed.prefix(messageLimit))
    }
}

/// One sRGB colour. Channels are 0…1.
public struct PopUpRGB: Equatable, Sendable, Codable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = PopUpCardMath.clamp01(red)
        self.green = PopUpCardMath.clamp01(green)
        self.blue = PopUpCardMath.clamp01(blue)
    }

    public static let cream = PopUpRGB(0.96, 0.93, 0.86)
    public static let ivory = PopUpRGB(0.95, 0.91, 0.82)
    public static let gold = PopUpRGB(0.72, 0.58, 0.28)
    public static let cranberry = PopUpRGB(0.55, 0.18, 0.22)
    public static let midnight = PopUpRGB(0.12, 0.16, 0.28)
}

/// Scene painted on the layers. Generic drops the Christmas title and greeting.
public enum PopUpCardPreset: String, Equatable, Sendable, Codable, CaseIterable {
    case villageNight
    case snowyForest
    case fireplace
    case generic

    public var title: String {
        switch self {
        case .villageNight: "Village Night"
        case .snowyForest: "Snowy Forest"
        case .fireplace: "Fireplace"
        case .generic: "Generic"
        }
    }

    public var coverTitle: String {
        self == .generic ? PopUpCardTuning.genericTitle : PopUpCardTuning.coverTitle
    }

    public var defaultMessage: String {
        self == .generic ? PopUpCardTuning.genericMessage : PopUpCardTuning.christmasMessage
    }

    public var showsChristmasCopy: Bool { self != .generic }
}

/// How Reduce Motion is chosen. `followSystem` reads the environment.
public enum PopUpCardReduceMotion: String, Equatable, Sendable, Codable, CaseIterable {
    case followSystem
    case always
    case never
}
