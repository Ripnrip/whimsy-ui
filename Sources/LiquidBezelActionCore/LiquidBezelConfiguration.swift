import Foundation

/// Titanium finish of the phone bezel.
public enum LiquidBezelTone: String, Sendable, Equatable, Codable, CaseIterable {
    case blackTitanium
    case natural
    case white

    public var spokenName: String {
        switch self {
        case .blackTitanium: "Black Titanium"
        case .natural: "Natural"
        case .white: "White"
        }
    }
}

/// One Action Button mode. `symbol` is an SF Symbol name.
public struct LiquidBezelMode: Sendable, Equatable, Codable, Identifiable, Hashable {
    public var id: String
    public var symbol: String
    public var tint: LiquidBezelRGB
    public var title: String
    public var subtitle: String

    public init(id: String, symbol: String, tint: LiquidBezelRGB, title: String, subtitle: String) {
        self.id = id
        self.symbol = symbol
        self.tint = tint
        self.title = title
        self.subtitle = subtitle
    }

    public static let silent = LiquidBezelMode(
        id: "silent", symbol: "bell.slash.fill",
        tint: LiquidBezelRGB(0.92, 0.22, 0.24),
        title: "Silent", subtitle: "Ringer off"
    )
    public static let flashlight = LiquidBezelMode(
        id: "flashlight", symbol: "flashlight.on.fill",
        tint: LiquidBezelRGB(0.22, 0.52, 0.98),
        title: "Flashlight", subtitle: "On"
    )
    public static let focus = LiquidBezelMode(
        id: "focus", symbol: "moon.fill",
        tint: LiquidBezelRGB(0.62, 0.38, 0.96),
        title: "Focus", subtitle: "Do Not Disturb"
    )
    public static let camera = LiquidBezelMode(
        id: "camera", symbol: "camera.fill",
        tint: LiquidBezelRGB(0.98, 0.78, 0.18),
        title: "Camera", subtitle: "Open"
    )
    public static let translate = LiquidBezelMode(
        id: "translate", symbol: "translate",
        tint: LiquidBezelRGB(0.18, 0.74, 0.72),
        title: "Translate", subtitle: "Ready"
    )
    public static let shortcut = LiquidBezelMode(
        id: "shortcut", symbol: "square.grid.2x2.fill",
        tint: LiquidBezelRGB(0.98, 0.52, 0.22),
        title: "Shortcut", subtitle: "Run"
    )

    public static let defaults: [LiquidBezelMode] = [
        .silent, .flashlight, .focus, .camera, .translate, .shortcut,
    ]
}

/// sRGB channels in 0…1.
public struct LiquidBezelRGB: Sendable, Equatable, Codable, Hashable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public var clamped: LiquidBezelRGB {
        LiquidBezelRGB(
            LiquidBezelMath.clamp01(red),
            LiquidBezelMath.clamp01(green),
            LiquidBezelMath.clamp01(blue)
        )
    }
}

/// Live tuning for the liquid Action Button. Values clamp on init and on decode.
public struct LiquidBezelConfiguration: Sendable, Equatable, Codable {
    /// 0 is a short, thin neck. 1 is a long, viscous pull. Default 0.55.
    public var liquid: Double
    /// Resting neck thickness, in points.
    public var neckThickness: Double
    /// Pill corner radius, in points.
    public var pillCorner: Double
    /// Pop spring response, seconds. Default 0.4.
    public var popResponse: Double
    /// Pop spring damping fraction. Default 1.0 (critically damped).
    public var popDamping: Double
    /// Retract spring response, seconds. Exits a little faster than the pop.
    public var retractResponse: Double
    /// Retract spring damping fraction. Default 1.0.
    public var retractDamping: Double
    /// Seconds the pill stays open after the last press.
    public var idleTimeout: Double
    public var hapticsEnabled: Bool
    public var bezelTone: LiquidBezelTone
    /// When true, the view asks for Reduce Motion even if the environment is off.
    public var reduceMotion: Bool

    public init(
        liquid: Double = LiquidBezelTuning.defaultLiquid,
        neckThickness: Double = LiquidBezelTuning.defaultNeckThickness,
        pillCorner: Double = LiquidBezelTuning.defaultPillCorner,
        popResponse: Double = LiquidBezelTuning.popResponse,
        popDamping: Double = LiquidBezelTuning.popDamping,
        retractResponse: Double = LiquidBezelTuning.retractResponse,
        retractDamping: Double = LiquidBezelTuning.retractDamping,
        idleTimeout: Double = LiquidBezelTuning.idleTimeout,
        hapticsEnabled: Bool = true,
        bezelTone: LiquidBezelTone = .blackTitanium,
        reduceMotion: Bool = false
    ) {
        self.liquid = liquid
        self.neckThickness = neckThickness
        self.pillCorner = pillCorner
        self.popResponse = popResponse
        self.popDamping = popDamping
        self.retractResponse = retractResponse
        self.retractDamping = retractDamping
        self.idleTimeout = idleTimeout
        self.hapticsEnabled = hapticsEnabled
        self.bezelTone = bezelTone
        self.reduceMotion = reduceMotion
        clamp()
    }

    public static let `default` = LiquidBezelConfiguration()

    public mutating func clamp() {
        liquid = LiquidBezelMath.clamp(liquid.isFinite ? liquid : LiquidBezelTuning.defaultLiquid, 0, 1)
        neckThickness = LiquidBezelMath.clamp(
            neckThickness.isFinite ? neckThickness : LiquidBezelTuning.defaultNeckThickness,
            LiquidBezelTuning.minNeckThickness,
            LiquidBezelTuning.maxNeckThickness
        )
        pillCorner = LiquidBezelMath.clamp(
            pillCorner.isFinite ? pillCorner : LiquidBezelTuning.defaultPillCorner,
            LiquidBezelTuning.minPillCorner,
            LiquidBezelTuning.maxPillCorner
        )
        popResponse = LiquidBezelMath.clamp(
            popResponse.isFinite ? popResponse : LiquidBezelTuning.popResponse,
            LiquidBezelTuning.minResponse,
            LiquidBezelTuning.maxResponse
        )
        popDamping = LiquidBezelMath.clamp(
            popDamping.isFinite ? popDamping : LiquidBezelTuning.popDamping,
            LiquidBezelTuning.minDamping,
            LiquidBezelTuning.maxDamping
        )
        retractResponse = LiquidBezelMath.clamp(
            retractResponse.isFinite ? retractResponse : LiquidBezelTuning.retractResponse,
            LiquidBezelTuning.minResponse,
            LiquidBezelTuning.maxResponse
        )
        retractDamping = LiquidBezelMath.clamp(
            retractDamping.isFinite ? retractDamping : LiquidBezelTuning.retractDamping,
            LiquidBezelTuning.minDamping,
            LiquidBezelTuning.maxDamping
        )
        idleTimeout = LiquidBezelMath.clamp(
            idleTimeout.isFinite ? idleTimeout : LiquidBezelTuning.idleTimeout,
            LiquidBezelTuning.minIdleTimeout,
            LiquidBezelTuning.maxIdleTimeout
        )
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            liquid: try c.decodeIfPresent(Double.self, forKey: .liquid) ?? LiquidBezelTuning.defaultLiquid,
            neckThickness: try c.decodeIfPresent(Double.self, forKey: .neckThickness) ?? LiquidBezelTuning.defaultNeckThickness,
            pillCorner: try c.decodeIfPresent(Double.self, forKey: .pillCorner) ?? LiquidBezelTuning.defaultPillCorner,
            popResponse: try c.decodeIfPresent(Double.self, forKey: .popResponse) ?? LiquidBezelTuning.popResponse,
            popDamping: try c.decodeIfPresent(Double.self, forKey: .popDamping) ?? LiquidBezelTuning.popDamping,
            retractResponse: try c.decodeIfPresent(Double.self, forKey: .retractResponse) ?? LiquidBezelTuning.retractResponse,
            retractDamping: try c.decodeIfPresent(Double.self, forKey: .retractDamping) ?? LiquidBezelTuning.retractDamping,
            idleTimeout: try c.decodeIfPresent(Double.self, forKey: .idleTimeout) ?? LiquidBezelTuning.idleTimeout,
            hapticsEnabled: try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true,
            bezelTone: try c.decodeIfPresent(LiquidBezelTone.self, forKey: .bezelTone) ?? .blackTitanium,
            reduceMotion: try c.decodeIfPresent(Bool.self, forKey: .reduceMotion) ?? false
        )
    }
}
