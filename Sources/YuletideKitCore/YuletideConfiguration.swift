import Foundation

/// Style and motion for every Yuletide piece. `YuletideStyle` is this type.
public struct YuletideConfiguration: Sendable, Equatable, Codable {
    public var palette: YuletidePalette
    public var snowDensity: Double
    public var wind: Double
    public var flakeSize: Double
    public var twinklePattern: YuletideTwinklePattern
    public var twinkleSpeed: Double
    public var bloomStrength: Double
    public var glassShine: Double
    public var confettiAmount: Double
    public var hapticsEnabled: Bool
    public var reduceMotionBehavior: YuletideReduceMotionBehavior

    public init(
        palette: YuletidePalette = .classic,
        snowDensity: Double = YuletideTuning.snowDefaultDensity,
        wind: Double = YuletideTuning.snowDefaultWind,
        flakeSize: Double = YuletideTuning.snowDefaultFlake,
        twinklePattern: YuletideTwinklePattern = .chase,
        twinkleSpeed: Double = YuletideTuning.twinkleDefaultSpeed,
        bloomStrength: Double = YuletideTuning.bloomDefault,
        glassShine: Double = YuletideTuning.glassShineDefault,
        confettiAmount: Double = 1,
        hapticsEnabled: Bool = true,
        reduceMotionBehavior: YuletideReduceMotionBehavior = .followSystem
    ) {
        self.palette = palette
        self.snowDensity = snowDensity
        self.wind = wind
        self.flakeSize = flakeSize
        self.twinklePattern = twinklePattern
        self.twinkleSpeed = twinkleSpeed
        self.bloomStrength = bloomStrength
        self.glassShine = glassShine
        self.confettiAmount = confettiAmount
        self.hapticsEnabled = hapticsEnabled
        self.reduceMotionBehavior = reduceMotionBehavior
        clampInPlace()
    }

    public static let `default` = YuletideConfiguration()

    public mutating func clampInPlace() {
        snowDensity = YuletideMath.clamp01(snowDensity.isFinite ? snowDensity : YuletideTuning.snowDefaultDensity)
        wind = YuletideMath.clamp(wind.isFinite ? wind : 0, -1, 1)
        flakeSize = YuletideMath.clamp(flakeSize.isFinite ? flakeSize : 1, 0.4, 2.2)
        twinkleSpeed = YuletideMath.clamp(twinkleSpeed.isFinite ? twinkleSpeed : 1, 0.15, 3)
        bloomStrength = YuletideMath.clamp01(bloomStrength.isFinite ? bloomStrength : YuletideTuning.bloomDefault)
        glassShine = YuletideMath.clamp01(glassShine.isFinite ? glassShine : YuletideTuning.glassShineDefault)
        confettiAmount = YuletideMath.clamp(confettiAmount.isFinite ? confettiAmount : 1, 0, 2)
    }

    public func clamped() -> YuletideConfiguration {
        var copy = self
        copy.clampInPlace()
        return copy
    }

    public func flakeCount() -> Int {
        let span = Double(YuletideTuning.snowMaxFlakes - YuletideTuning.snowMinFlakes)
        return YuletideTuning.snowMinFlakes + Int((snowDensity * span).rounded())
    }

    public func confettiCount() -> Int {
        max(0, Int((Double(YuletideTuning.confettiDefault) * confettiAmount).rounded()))
    }

    /// Whether motion should be reduced, given the system flag.
    public func reducesMotion(system: Bool) -> Bool {
        switch reduceMotionBehavior {
        case .followSystem: system
        case .forceOn: true
        case .forceOff: false
        }
    }

    public static func randomized(seed: UInt64) -> YuletideConfiguration {
        var rng = SeededRandom(seed: seed)
        let palettes = YuletidePalette.allCases
        let patterns = YuletideTwinklePattern.allCases
        let palette = palettes[Int(rng.uniform(0...Double(palettes.count - 1)).rounded(.down)) % palettes.count]
        let pattern = patterns[Int(rng.uniform(0...Double(patterns.count - 1)).rounded(.down)) % patterns.count]
        return YuletideConfiguration(
            palette: palette,
            snowDensity: rng.uniform(0.2...0.95),
            wind: rng.uniform(-0.6...0.6),
            flakeSize: rng.uniform(0.6...1.8),
            twinklePattern: pattern,
            twinkleSpeed: rng.uniform(0.4...2.2),
            bloomStrength: rng.uniform(0.35...1),
            glassShine: rng.uniform(0.4...1),
            confettiAmount: rng.uniform(0.4...1.6),
            hapticsEnabled: rng.uniform(0...1) > 0.2,
            reduceMotionBehavior: .followSystem
        )
    }
}

/// Alias used by the SwiftUI environment.
public typealias YuletideStyle = YuletideConfiguration
