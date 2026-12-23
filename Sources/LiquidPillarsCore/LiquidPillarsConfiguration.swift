import Foundation

public enum LiquidPillarsPalette: String, Sendable, Equatable, Codable, CaseIterable {
    case mercury
    case chromeGold
    case obsidianViolet
    case cobaltSilk
    case thermal
    case pearl

    public var spokenName: String {
        switch self {
        case .mercury: "Mercury"
        case .chromeGold: "Chrome Gold"
        case .obsidianViolet: "Obsidian Violet"
        case .cobaltSilk: "Cobalt Silk"
        case .thermal: "Thermal"
        case .pearl: "Pearl"
        }
    }
}

public enum LiquidPillarsApertureProfile: String, Sendable, Equatable, Codable, CaseIterable {
    case uniform
    case arch
    case wave
    case cascade

    public var spokenName: String {
        switch self {
        case .uniform: "Uniform"
        case .arch: "Arch"
        case .wave: "Wave"
        case .cascade: "Cascade"
        }
    }
}

public enum LiquidPillarsCornerStyle: String, Sendable, Equatable, Codable, CaseIterable {
    case pill
    case softRect
}

public enum LiquidPillarsBackgroundTone: String, Sendable, Equatable, Codable, CaseIterable {
    case obsidian
    case midnight
    case graphite
}

public enum LiquidPillarsReducedMotion: String, Sendable, Equatable, Codable, CaseIterable {
    case breathe
    case still
}

/// Live look of the pillar stage. `LiquidPillarsStyle` is the same type.
public struct LiquidPillarsConfiguration: Sendable, Equatable, Codable {
    public var palette: LiquidPillarsPalette
    public var pillarCount: Int
    public var apertureProfile: LiquidPillarsApertureProfile
    public var pillarSpacing: Double
    public var cornerStyle: LiquidPillarsCornerStyle
    public var waveSpeed: Double
    public var viscosity: Double
    public var specularSharpness: Double
    public var iridescence: Double
    public var rippleStrength: Double
    public var backgroundTone: LiquidPillarsBackgroundTone
    public var reducedMotion: LiquidPillarsReducedMotion

    public init(
        palette: LiquidPillarsPalette = .mercury,
        pillarCount: Int = LiquidPillarsTuning.defaultPillars,
        apertureProfile: LiquidPillarsApertureProfile = .uniform,
        pillarSpacing: Double = LiquidPillarsTuning.defaultSpacing,
        cornerStyle: LiquidPillarsCornerStyle = .pill,
        waveSpeed: Double = LiquidPillarsTuning.defaultWaveSpeed,
        viscosity: Double = LiquidPillarsTuning.defaultViscosity,
        specularSharpness: Double = LiquidPillarsTuning.defaultSpecular,
        iridescence: Double = LiquidPillarsTuning.defaultIridescence,
        rippleStrength: Double = LiquidPillarsTuning.defaultRippleStrength,
        backgroundTone: LiquidPillarsBackgroundTone = .obsidian,
        reducedMotion: LiquidPillarsReducedMotion = .breathe
    ) {
        self.palette = palette
        self.pillarCount = pillarCount
        self.apertureProfile = apertureProfile
        self.pillarSpacing = pillarSpacing
        self.cornerStyle = cornerStyle
        self.waveSpeed = waveSpeed
        self.viscosity = viscosity
        self.specularSharpness = specularSharpness
        self.iridescence = iridescence
        self.rippleStrength = rippleStrength
        self.backgroundTone = backgroundTone
        self.reducedMotion = reducedMotion
        clamp()
    }

    public static let `default` = LiquidPillarsConfiguration()

    public mutating func clamp() {
        pillarCount = min(max(pillarCount, LiquidPillarsTuning.minPillars), LiquidPillarsTuning.maxPillars)
        pillarSpacing = clampFinite(pillarSpacing, LiquidPillarsTuning.minSpacing, LiquidPillarsTuning.maxSpacing, LiquidPillarsTuning.defaultSpacing)
        waveSpeed = clampFinite(waveSpeed, LiquidPillarsTuning.minWaveSpeed, LiquidPillarsTuning.maxWaveSpeed, LiquidPillarsTuning.defaultWaveSpeed)
        viscosity = clampFinite(viscosity, LiquidPillarsTuning.minViscosity, LiquidPillarsTuning.maxViscosity, LiquidPillarsTuning.defaultViscosity)
        specularSharpness = clampFinite(specularSharpness, LiquidPillarsTuning.minSpecular, LiquidPillarsTuning.maxSpecular, LiquidPillarsTuning.defaultSpecular)
        iridescence = clampFinite(iridescence, LiquidPillarsTuning.minIridescence, LiquidPillarsTuning.maxIridescence, LiquidPillarsTuning.defaultIridescence)
        rippleStrength = clampFinite(rippleStrength, LiquidPillarsTuning.minRippleStrength, LiquidPillarsTuning.maxRippleStrength, LiquidPillarsTuning.defaultRippleStrength)
    }

    public func clamped() -> LiquidPillarsConfiguration {
        var copy = self
        copy.clamp()
        return copy
    }

    public var accessibilityLabel: String {
        "\(LiquidPillarsTuning.accessibilityLabel), \(palette.spokenName) palette, \(pillarCount) pillars"
    }

    public var accessibilityValue: String {
        "\(apertureProfile.spokenName) apertures"
    }
}

public typealias LiquidPillarsStyle = LiquidPillarsConfiguration

private func clampFinite(_ value: Double, _ lo: Double, _ hi: Double, _ fallback: Double) -> Double {
    guard value.isFinite else { return fallback }
    return WhimsyMath.clamp(value, lo, hi)
}
