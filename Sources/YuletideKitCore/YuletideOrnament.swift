import Foundation

/// Damped pendulum for the glass bauble. θ = 0 hangs straight down.
public struct YuletidePendulum: Equatable, Sendable {
    public private(set) var theta: Double
    public private(set) var omega: Double
    public var length: Double
    public var damping: Double
    public var reduceMotion: Bool

    public init(
        theta: Double = 0,
        omega: Double = 0,
        length: Double = YuletideTuning.ornamentLength,
        damping: Double = YuletideTuning.ornamentDamping,
        reduceMotion: Bool = false
    ) {
        self.theta = theta
        self.omega = omega
        self.length = max(length, 8)
        self.damping = max(damping, 0)
        self.reduceMotion = reduceMotion
    }

    public var energy: Double {
        let speed = length * omega
        let kinetic = 0.5 * speed * speed
        let potential = YuletideTuning.ornamentGravity * length * (1 - YuletideMath.cos(theta))
        return kinetic + potential
    }

    public mutating func kick(_ amount: Double = YuletideTuning.ornamentKick) {
        guard !reduceMotion else {
            theta = 0
            omega = 0
            return
        }
        omega += amount
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        if reduceMotion {
            theta = 0
            omega = 0
            return
        }
        var remaining = min(dt, YuletideTuning.maxFrame)
        while remaining > 1e-12 {
            let h = min(remaining, YuletideTuning.substep)
            let acc = -(YuletideTuning.ornamentGravity / length) * YuletideMath.sin(theta) - damping * omega
            omega += acc * h
            theta += omega * h
            remaining -= h
        }
    }
}

public struct YuletideOrnament: Equatable, Sendable {
    public private(set) var isOn: Bool
    public private(set) var pendulum: YuletidePendulum
    public private(set) var glow: Double

    public init(isOn: Bool = false, reduceMotion: Bool = false) {
        self.isOn = isOn
        pendulum = YuletidePendulum(reduceMotion: reduceMotion)
        glow = isOn ? 1 : 0
    }

    public mutating func setReduceMotion(_ on: Bool) {
        pendulum.reduceMotion = on
        if on {
            pendulum = YuletidePendulum(reduceMotion: true)
        }
    }

    public mutating func toggle() {
        isOn.toggle()
        pendulum.kick(isOn ? YuletideTuning.ornamentKick : -YuletideTuning.ornamentKick)
        glow = isOn ? 1 : 0
    }

    public mutating func step(_ dt: Double) {
        pendulum.step(dt)
        let target = isOn ? 1.0 : 0.0
        glow += (target - glow) * min(1, dt * 8)
    }

    public var accessibilityValue: String { isOn ? "On" : "Off" }
}
