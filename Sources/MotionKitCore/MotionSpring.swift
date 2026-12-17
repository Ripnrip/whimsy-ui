import Foundation
import WhimsyCore

/// A damped harmonic oscillator. `response` is the SwiftUI-style period (seconds) and
/// `damping` is the damping fraction (1 is critical, below 1 overshoots).
///
/// Integration matches `WhimsySpring`: semi-implicit Euler in substeps of at most 1/240 s.
/// A non-finite step is ignored, so a bad frame cannot poison the value.
public struct MotionSpring: Equatable, Sendable {
    public var value: Double
    public var velocity: Double
    public var response: Double
    public var damping: Double

    public init(
        value: Double = 0,
        velocity: Double = 0,
        response: Double = MotionKitTuning.smoothResponse,
        damping: Double = MotionKitTuning.smoothDamping
    ) {
        self.value = value.isFinite ? value : 0
        self.velocity = velocity.isFinite ? velocity : 0
        self.response = Self.sanitizeResponse(response)
        self.damping = Self.sanitizeDamping(damping)
    }

    public static func sanitizeResponse(_ response: Double) -> Double {
        max(response.isFinite ? response : MotionKitTuning.smoothResponse, MotionKitTuning.minResponse)
    }

    public static func sanitizeDamping(_ damping: Double) -> Double {
        max(damping.isFinite ? damping : 1, 0)
    }

    /// ω² for a response period. ω = 2π / response.
    public static func stiffness(response: Double) -> Double {
        let period = sanitizeResponse(response)
        let omega = (2 * Double.pi) / period
        return omega * omega
    }

    /// Advances toward `target`. `speed` scales the timestep (0 holds the value).
    public mutating func step(toward target: Double, dt: Double, speed: Double = 1) {
        let rate = speed.isFinite ? max(speed, 0) : 0
        let scaled = dt * rate
        guard scaled > 0, scaled.isFinite, target.isFinite else { return }
        var spring = WhimsySpring(
            value: value,
            velocity: velocity,
            stiffness: Self.stiffness(response: response),
            dampingRatio: damping
        )
        spring.step(toward: target, dt: scaled)
        guard spring.value.isFinite, spring.velocity.isFinite else { return }
        value = spring.value
        velocity = spring.velocity
    }

    public func isSettled(at target: Double, tolerance: Double = MotionKitTuning.settleTolerance) -> Bool {
        guard value.isFinite, velocity.isFinite, target.isFinite else { return false }
        return abs(value - target) < tolerance && abs(velocity) < tolerance * 10
    }

    public mutating func snap(to target: Double) {
        value = target.isFinite ? target : 0
        velocity = 0
    }

    /// The highest value seen while stepping from `start` to `target` at 1/240 s.
    public static func peak(
        from start: Double,
        to target: Double,
        response: Double,
        damping: Double,
        duration: Double = 2
    ) -> Double {
        var spring = MotionSpring(value: start, velocity: 0, response: response, damping: damping)
        var high = spring.value
        let steps = max(Int((duration / WhimsySpring.maxSubstep).rounded(.up)), 1)
        for _ in 0..<steps {
            spring.step(toward: target, dt: WhimsySpring.maxSubstep)
            if spring.value > high { high = spring.value }
        }
        return high
    }
}
