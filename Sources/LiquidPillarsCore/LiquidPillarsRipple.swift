import Foundation

public struct LiquidRipple: Equatable, Sendable, Codable {
    public var x: Double
    public var y: Double
    public var birth: Double
    public var amplitude: Double

    public init(x: Double, y: Double, birth: Double, amplitude: Double) {
        self.x = x
        self.y = y
        self.birth = birth
        self.amplitude = amplitude
    }
}

/// Ola-inspired live interpolator. Higher viscosity follows the target more slowly.
public struct DampedValue: Equatable, Sendable {
    public var value: Double
    public var target: Double
    public var viscosity: Double

    public init(value: Double = 0, target: Double = 0, viscosity: Double = LiquidPillarsTuning.defaultViscosity) {
        self.value = value
        self.target = target
        self.viscosity = WhimsyMath.clamp(
            viscosity.isFinite ? viscosity : LiquidPillarsTuning.defaultViscosity,
            LiquidPillarsTuning.minViscosity,
            LiquidPillarsTuning.maxViscosity
        )
    }

    public mutating func setTarget(_ next: Double) {
        guard next.isFinite else { return }
        target = next
    }

    public mutating func snap(to next: Double) {
        guard next.isFinite else { return }
        value = next
        target = next
    }

    public mutating func step(dt: Double) {
        guard dt.isFinite, dt > 0 else { return }
        let rate = 22.0 * (1.18 - viscosity)
        let clamped = min(dt, LiquidPillarsTuning.maxFrame)
        let alpha = 1 - exp(-rate * clamped)
        value += (target - value) * alpha
    }

    public func isSettled(tolerance: Double = 1e-4) -> Bool {
        abs(value - target) < tolerance
    }
}

/// Deterministic ripple queue. Propagation is radial in scene space, so a wave
/// launched on one pillar is still visible on the next.
public struct RippleField: Equatable, Sendable {
    public private(set) var ripples: [LiquidRipple]
    public private(set) var time: Double

    public init(ripples: [LiquidRipple] = [], time: Double = 0) {
        self.ripples = ripples
        self.time = time.isFinite ? time : 0
    }

    public mutating func inject(x: Double, y: Double, amplitude: Double = LiquidPillarsTuning.rippleImpulse, at time: Double? = nil) {
        guard x.isFinite, y.isFinite else { return }
        let birth = time ?? self.time
        let amp = amplitude.isFinite ? amplitude : LiquidPillarsTuning.rippleImpulse
        ripples.append(LiquidRipple(x: x, y: y, birth: birth, amplitude: amp))
        if ripples.count > LiquidPillarsTuning.maxRipples {
            ripples.removeFirst(ripples.count - LiquidPillarsTuning.maxRipples)
        }
    }

    public mutating func step(dt: Double, viscosity: Double) {
        guard dt.isFinite, dt > 0 else { return }
        time += min(dt, LiquidPillarsTuning.maxFrame)
        prune(viscosity: viscosity)
    }

    public mutating func prune(viscosity: Double) {
        let visc = WhimsyMath.clamp(
            viscosity.isFinite ? viscosity : LiquidPillarsTuning.defaultViscosity,
            LiquidPillarsTuning.minViscosity,
            LiquidPillarsTuning.maxViscosity
        )
        ripples.removeAll { ripple in
            let age = time - ripple.birth
            if age < 0 { return false }
            if age > LiquidPillarsTuning.rippleLife { return true }
            let decay = exp(-age * (0.55 + visc * 1.7))
            return abs(ripple.amplitude) * decay < LiquidPillarsTuning.ripplePrune
        }
    }
}

public enum LiquidPillarsRippleField {
    public static func displacement(
        x: Double,
        y: Double,
        time: Double,
        ripples: [LiquidRipple],
        config: LiquidPillarsConfiguration
    ) -> Double {
        let cfg = config.clamped()
        let now = time.isFinite ? time : 0
        var sum = 0.0
        for ripple in ripples {
            sum += sample(x: x, y: y, time: now, ripple: ripple, config: cfg)
        }
        return sum
    }

    public static func sample(
        x: Double,
        y: Double,
        time: Double,
        ripple: LiquidRipple,
        config: LiquidPillarsConfiguration
    ) -> Double {
        let age = time - ripple.birth
        guard age >= 0, age.isFinite else { return 0 }
        let dx = x - ripple.x
        let dy = y - ripple.y
        let radius = (dx * dx + dy * dy).squareRoot()
        let front = radius - LiquidPillarsTuning.rippleSpeed * age
        let width = LiquidPillarsTuning.rippleWidth * (0.75 + 0.5 * config.viscosity)
        let envelope = exp(-(front * front) / (2 * width * width))
        let decay = exp(-age * (0.55 + config.viscosity * 1.7))
        let wave = LiquidPillarsMath.sin(front * LiquidPillarsTuning.rippleWave)
        return ripple.amplitude * config.rippleStrength * envelope * decay * wave
    }

    /// Peak absolute displacement of one ripple at a scene point, used by tests.
    public static func influence(
        x: Double,
        y: Double,
        time: Double,
        ripple: LiquidRipple,
        config: LiquidPillarsConfiguration
    ) -> Double {
        abs(sample(x: x, y: y, time: time, ripple: ripple, config: config))
    }
}
