import Foundation

/// Shared numbers for YuletideKit. The SwiftUI view, the tests and
/// `webports/yuletidekit-core.mjs` all read these; the web port copies the values.
public enum YuletideTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let defaultSeed: UInt64 = 0x59_59_59_59
    public static let maxFrame = 0.1
    public static let substep = 1.0 / 240.0

    // Palette, Classic. Channels are 0…1.
    public static let pineNight = YuletideRGB(0x0B / 255, 0x14 / 255, 0x10 / 255)
    public static let cranberry = YuletideRGB(0xC8 / 255, 0x32 / 255, 0x3C / 255)
    public static let evergreen = YuletideRGB(0x1F / 255, 0x6B / 255, 0x45 / 255)
    public static let candleGold = YuletideRGB(0xF2 / 255, 0xC4 / 255, 0x6B / 255)
    public static let frostWhite = YuletideRGB(0xF4 / 255, 0xF7 / 255, 0xF6 / 255)
    public static let iceBlue = YuletideRGB(0xBF / 255, 0xE3 / 255, 0xF2 / 255)
    public static let ember = YuletideRGB(0.72, 0.38, 0.16)
    public static let brass = YuletideRGB(0.78, 0.62, 0.32)
    public static let wood = YuletideRGB(0.38, 0.22, 0.12)
    public static let woodDeep = YuletideRGB(0.22, 0.12, 0.07)

    // Snow
    public static let snowMaxFlakes = 96
    public static let snowMinFlakes = 8
    public static let snowGravity = 28.0
    public static let snowWindScale = 36.0
    public static let snowSettleBand = 18.0
    public static let snowDrag = 1.8
    public static let snowDefaultDensity = 0.55
    public static let snowDefaultWind = 0.18
    public static let snowDefaultFlake = 1.0

    // Globe
    public static let globeRadius = 92.0
    public static let globeFlakes = 42
    public static let globeGravity = 118.0
    public static let globeDrag = 0.42
    public static let globeShakeGain = 180.0
    public static let globeSettleSpeed = 8.0
    public static let globeFloor = 62.0

    // Lights
    public static let bulbCount = 18
    public static let twinkleDefaultSpeed = 1.0
    public static let bloomDefault = 0.72
    public static let allOnDuration = 0.55

    // Ornament
    public static let ornamentLength = 54.0
    public static let ornamentGravity = 980.0
    public static let ornamentDamping = 1.15
    public static let ornamentKick = 2.4

    // Gift
    public static let untieDuration = 0.72
    public static let lidStiffness = 140.0
    public static let lidDamping = 0.48
    public static let confettiDefault = 18
    public static let confettiLife = 1.2
    public static let confettiGravity = 640.0

    // Advent
    public static let adventDays = 24
    public static let adventColumns = 6
    public static let doorFlipDuration = 0.46
    public static let lockShakeDuration = 0.32

    // Candy
    public static let candyStripeWidth = 14.0
    public static let candyScroll = 22.0

    // Stars
    public static let starCount = 5
    public static let starTwinkleDuration = 0.55

    // Pillars
    public static let pillarCount = 7
    public static let pillarWidth = 36.0
    public static let pillarGap = 10.0
    public static let pillarHeight = 220.0
    public static let liquidSpeed = 0.55
    public static let rippleSpeed = 280.0
    public static let rippleLife = 0.85

    // Countdown tiles
    public static let tileWidth = 68.0
    public static let tileHeight = 78.0

    public static let glassShineDefault = 0.78

    public static let plaque = "Merry Christmas"
    public static let showcaseTitle = "Yuletide"

    public static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone(identifier: "GMT")!
        return calendar
    }()
}

/// One sRGB colour. Channels are 0…1.
public struct YuletideRGB: Equatable, Hashable, Sendable, Codable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public func mixed(with other: YuletideRGB, t: Double) -> YuletideRGB {
        let u = YuletideMath.clamp01(t)
        return YuletideRGB(
            YuletideMath.lerp(red, other.red, u),
            YuletideMath.lerp(green, other.green, u),
            YuletideMath.lerp(blue, other.blue, u)
        )
    }
}

/// Five crafted palettes. Classic is the pine-night default.
public enum YuletidePalette: String, CaseIterable, Sendable, Codable, Equatable {
    case classic
    case nordicFrost
    case candlelight
    case sugarplum
    case evergreen

    public var name: String {
        switch self {
        case .classic: "Classic"
        case .nordicFrost: "Nordic Frost"
        case .candlelight: "Candlelight"
        case .sugarplum: "Sugarplum"
        case .evergreen: "Evergreen"
        }
    }

    public var night: YuletideRGB {
        switch self {
        case .classic: YuletideTuning.pineNight
        case .nordicFrost: YuletideRGB(0.06, 0.09, 0.12)
        case .candlelight: YuletideRGB(0.10, 0.07, 0.05)
        case .sugarplum: YuletideRGB(0.10, 0.06, 0.12)
        case .evergreen: YuletideRGB(0.04, 0.10, 0.07)
        }
    }

    public var accent: YuletideRGB {
        switch self {
        case .classic: YuletideTuning.cranberry
        case .nordicFrost: YuletideTuning.iceBlue
        case .candlelight: YuletideTuning.candleGold
        case .sugarplum: YuletideRGB(0.72, 0.42, 0.68)
        case .evergreen: YuletideTuning.evergreen
        }
    }

    public var glow: YuletideRGB {
        switch self {
        case .classic: YuletideTuning.candleGold
        case .nordicFrost: YuletideTuning.frostWhite
        case .candlelight: YuletideRGB(1.0, 0.78, 0.42)
        case .sugarplum: YuletideRGB(0.92, 0.70, 0.86)
        case .evergreen: YuletideRGB(0.55, 0.82, 0.48)
        }
    }

    public var frost: YuletideRGB {
        switch self {
        case .nordicFrost: YuletideTuning.iceBlue
        default: YuletideTuning.frostWhite
        }
    }

    public var pine: YuletideRGB {
        switch self {
        case .classic, .evergreen: YuletideTuning.evergreen
        case .nordicFrost: YuletideRGB(0.22, 0.42, 0.48)
        case .candlelight: YuletideRGB(0.28, 0.42, 0.22)
        case .sugarplum: YuletideRGB(0.32, 0.28, 0.42)
        }
    }
}

public enum YuletideTwinklePattern: String, CaseIterable, Sendable, Codable, Equatable {
    case chase
    case random
    case breathe

    public var name: String {
        switch self {
        case .chase: "Chase"
        case .random: "Random"
        case .breathe: "Breathe"
        }
    }
}

public enum YuletideReduceMotionBehavior: String, CaseIterable, Sendable, Codable, Equatable {
    case followSystem
    case forceOn
    case forceOff
}

public enum YuletidePillarPalette: String, CaseIterable, Sendable, Codable, Equatable {
    case cranberryGold
    case evergreenVelvet
    case frostSilver

    public var name: String {
        switch self {
        case .cranberryGold: "Cranberry & Gold"
        case .evergreenVelvet: "Evergreen Velvet"
        case .frostSilver: "Frost Silver"
        }
    }

    public var deep: YuletideRGB {
        switch self {
        case .cranberryGold: YuletideRGB(0.42, 0.08, 0.12)
        case .evergreenVelvet: YuletideRGB(0.06, 0.22, 0.14)
        case .frostSilver: YuletideRGB(0.28, 0.36, 0.42)
        }
    }

    public var mid: YuletideRGB {
        switch self {
        case .cranberryGold: YuletideTuning.cranberry
        case .evergreenVelvet: YuletideTuning.evergreen
        case .frostSilver: YuletideRGB(0.62, 0.70, 0.76)
        }
    }

    public var bright: YuletideRGB {
        switch self {
        case .cranberryGold: YuletideTuning.candleGold
        case .evergreenVelvet: YuletideRGB(0.55, 0.78, 0.42)
        case .frostSilver: YuletideTuning.frostWhite
        }
    }
}
