import Foundation

public enum YuletideGiftPhase: String, Equatable, Sendable, Codable {
    case wrapped
    case untying
    case open

    public var name: String { rawValue }
}

public struct YuletideConfetti: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var rotation: Double
    public var spin: Double
    public var life: Double
    public var hue: Int
}

/// Wrapped → untying → open. The lid uses a spring. Confetti is seeded.
public struct YuletideGift: Equatable, Sendable {
    public private(set) var phase: YuletideGiftPhase
    public private(set) var untie: Double
    public private(set) var lid: Double
    public private(set) var lidVelocity: Double
    public private(set) var confetti: [YuletideConfetti]
    public private(set) var sparkle: Double
    public var reduceMotion: Bool
    public var confettiAmount: Double
    public private(set) var seed: UInt64
    public private(set) var elapsed: Double

    public init(
        seed: UInt64 = YuletideTuning.defaultSeed,
        confettiAmount: Double = 1,
        reduceMotion: Bool = false
    ) {
        phase = .wrapped
        untie = 0
        lid = 0
        lidVelocity = 0
        confetti = []
        sparkle = 0
        self.reduceMotion = reduceMotion
        self.confettiAmount = YuletideMath.clamp(confettiAmount, 0, 2)
        self.seed = seed
        elapsed = 0
    }

    public var accessibilityValue: String {
        switch phase {
        case .wrapped: "Wrapped"
        case .untying: "Untying"
        case .open: "Open"
        }
    }

    /// Begin untying. A second call while untying or open does nothing.
    @discardableResult
    public mutating func beginUntie() -> Bool {
        guard phase == .wrapped else { return false }
        if reduceMotion {
            phase = .open
            untie = 1
            lid = 1
            sparkle = 0
            return true
        }
        phase = .untying
        return true
    }

    public mutating func pull(_ amount: Double) {
        guard phase == .wrapped || phase == .untying else { return }
        if phase == .wrapped { _ = beginUntie() }
        guard phase == .untying else { return }
        untie = YuletideMath.clamp01(untie + max(amount, 0))
        if untie >= 1 { popLid() }
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        elapsed += dt
        if reduceMotion {
            if phase == .open { lid = 1 }
            return
        }
        if phase == .untying {
            untie = min(1, untie + dt / YuletideTuning.untieDuration)
            if untie >= 1 { popLid() }
        }
        if phase == .open {
            let target = 1.0
            var remaining = min(dt, YuletideTuning.maxFrame)
            while remaining > 1e-12 {
                let h = min(remaining, YuletideTuning.substep)
                let acc = -YuletideTuning.lidStiffness * (lid - target) - 2 * YuletideTuning.lidDamping * YuletideTuning.lidStiffness.squareRoot() * lidVelocity
                lidVelocity += acc * h
                lid += lidVelocity * h
                remaining -= h
            }
            sparkle = max(0, sparkle - dt * 1.4)
            stepConfetti(dt)
        }
    }

    private mutating func popLid() {
        phase = .open
        untie = 1
        lidVelocity = 2.4
        sparkle = 1
        spawnConfetti()
    }

    private mutating func spawnConfetti() {
        var rng = SeededRandom(seed: seed &+ 0xC0FFEE)
        let count = max(0, Int((Double(YuletideTuning.confettiDefault) * confettiAmount).rounded()))
        confetti = (0..<count).map { i in
            let angle = rng.uniform(-2.4 ... -0.7)
            let speed = rng.uniform(80...220)
            return YuletideConfetti(
                x: 0,
                y: 0,
                vx: YuletideMath.cos(angle) * speed,
                vy: YuletideMath.sin(angle) * speed,
                rotation: rng.uniform(0...YuletideMath.twoPi),
                spin: rng.uniform(-8...8),
                life: YuletideTuning.confettiLife * rng.uniform(0.7...1.1),
                hue: i % 4
            )
        }
    }

    private mutating func stepConfetti(_ dt: Double) {
        for i in confetti.indices {
            confetti[i].life -= dt
            confetti[i].vy += YuletideTuning.confettiGravity * dt
            confetti[i].x += confetti[i].vx * dt
            confetti[i].y += confetti[i].vy * dt
            confetti[i].rotation += confetti[i].spin * dt
        }
        confetti.removeAll { $0.life <= 0 }
    }
}
