import Foundation

/// Shared numbers for MotionKit. The web port copies these exactly.
public enum MotionKitTuning {
    public static let canvasWidth = 390.0
    public static let canvasHeight = 844.0

    public static let snappyResponse = 0.32
    public static let snappyDamping = 0.86
    public static let smoothResponse = 0.55
    public static let smoothDamping = 1.0
    public static let bouncyResponse = 0.50
    public static let bouncyDamping = 0.55

    public static let settleTolerance = 0.001
    public static let minResponse = 0.05
    public static let revealDuration = 0.45
    public static let defaultStagger = 0.045
    public static let defaultSpeed = 1.0

    public static let dockPeak = 1.72
    public static let dockInfluence = 140.0
    public static let dockIcon = 48.0

    public static let trailWidth = 280.0
    public static let trailHeight = 72.0
    public static let trailRadius = 22.0
    public static let trailDuration = 2.4

    public static let magneticRadius = 120.0
    public static let magneticStrength = 0.35
    public static let magneticMaxPull = 28.0

    public static let tiltMaxDegrees = 12.0

    public static let blurMax = 28.0
    public static let blurLocations: [Double] = [0, 0.35, 0.70, 1]
    public static let blurWeights: [Double] = [1, 0.55, 0.18, 0]

    public static let marqueeSpeed = 48.0
    public static let marqueeDistance = 520.0
    public static let marqueeHover = 0.22

    public static let dismissDistance = 120.0
    public static let dismissVelocity = 900.0

    public static let scrambleAlphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    public static let scrambleSteps = 8
    public static let scrambleSeed: UInt64 = 0x4D07_10A7_C0FE_E111

    public static let shimmerSpread = 0.34
    public static let shimmerSpeed = 0.85

    public static let catalogTitle = "EB27"
    public static let catalogSubtitle = "Desk lamp"
}

public func motionClamp(_ value: Double, _ lo: Double, _ hi: Double) -> Double {
    min(max(value, lo), hi)
}

public enum MotionSpringPreset: String, Equatable, Sendable, CaseIterable {
    case snappy, smooth, bouncy, custom

    public var spokenName: String {
        switch self {
        case .snappy: "Snappy"
        case .smooth: "Smooth"
        case .bouncy: "Bouncy"
        case .custom: "Custom"
        }
    }

    public var response: Double {
        switch self {
        case .snappy: MotionKitTuning.snappyResponse
        case .smooth: MotionKitTuning.smoothResponse
        case .bouncy: MotionKitTuning.bouncyResponse
        case .custom: MotionKitTuning.smoothResponse
        }
    }

    public var damping: Double {
        switch self {
        case .snappy: MotionKitTuning.snappyDamping
        case .smooth: MotionKitTuning.smoothDamping
        case .bouncy: MotionKitTuning.bouncyDamping
        case .custom: MotionKitTuning.smoothDamping
        }
    }
}

public enum MotionColorScheme: String, Equatable, Sendable, CaseIterable {
    case light, dark

    public var spokenName: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

/// Spring, speed, stagger and color scheme. Views read this through `.motionKitStyle(_:)`.
public struct MotionSettings: Equatable, Sendable {
    public var preset: MotionSpringPreset
    public var customResponse: Double
    public var customDamping: Double
    public var speed: Double
    public var stagger: Double
    public var scheme: MotionColorScheme

    public init(
        preset: MotionSpringPreset = .smooth,
        customResponse: Double = 0.5,
        customDamping: Double = 0.8,
        speed: Double = MotionKitTuning.defaultSpeed,
        stagger: Double = MotionKitTuning.defaultStagger,
        scheme: MotionColorScheme = .light
    ) {
        self.preset = preset
        self.customResponse = customResponse
        self.customDamping = customDamping
        self.speed = speed
        self.stagger = stagger
        self.scheme = scheme
    }

    public var response: Double {
        let raw = preset == .custom ? customResponse : preset.response
        return motionClamp(raw.isFinite ? raw : MotionKitTuning.smoothResponse, 0.15, 1.4)
    }

    public var damping: Double {
        let raw = preset == .custom ? customDamping : preset.damping
        return motionClamp(raw.isFinite ? raw : 1, 0.2, 1.4)
    }

    public var resolvedSpeed: Double {
        motionClamp(speed.isFinite ? speed : 1, 0.25, 2.5)
    }

    public var resolvedStagger: Double {
        motionClamp(stagger.isFinite ? stagger : 0, 0, 0.2)
    }
}

public struct MotionRGB: Equatable, Sendable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    public init(hex: UInt32) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
    }
}

public struct MotionPalette: Equatable, Sendable {
    public var paper: MotionRGB
    public var card: MotionRGB
    public var ink: MotionRGB
    public var secondary: MotionRGB
    public var hairline: MotionRGB
    public var accent: MotionRGB
    public var shade: MotionRGB
    public var brass: MotionRGB

    public static func resolve(_ scheme: MotionColorScheme) -> MotionPalette {
        switch scheme {
        case .light:
            MotionPalette(
                paper: MotionRGB(hex: 0xF2F2F4),
                card: MotionRGB(hex: 0xFFFFFF),
                ink: MotionRGB(hex: 0x1C1C1E),
                secondary: MotionRGB(hex: 0x6E6E73),
                hairline: MotionRGB(hex: 0xE4E4E7),
                accent: MotionRGB(hex: 0x5C6BFF),
                shade: MotionRGB(hex: 0xF3E6D4),
                brass: MotionRGB(hex: 0xC6A15B)
            )
        case .dark:
            MotionPalette(
                paper: MotionRGB(hex: 0x141416),
                card: MotionRGB(hex: 0x232326),
                ink: MotionRGB(hex: 0xF4F4F5),
                secondary: MotionRGB(hex: 0xA1A1A6),
                hairline: MotionRGB(hex: 0x3A3A3E),
                accent: MotionRGB(hex: 0xA8B2FF),
                shade: MotionRGB(hex: 0x3A342C),
                brass: MotionRGB(hex: 0xE0C48A)
            )
        }
    }
}

public enum MotionFormat {
    /// Six decimal places, half away from zero. Matches `fixed()` in the web port.
    public static func fixed(_ value: Double) -> String {
        guard value.isFinite else { return "nan" }
        let negative = value < 0
        let rounded = (abs(value) * 1_000_000 + 0.5).rounded(.down)
        var whole = (rounded / 1_000_000).rounded(.down)
        var frac = (rounded - whole * 1_000_000).rounded(.toNearestOrAwayFromZero)
        if frac >= 1_000_000 {
            frac -= 1_000_000
            whole += 1
        }
        return "\(negative ? "-" : "")\(Int(whole)).\(String(format: "%06d", Int(frac)))"
    }
}
