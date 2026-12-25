import Foundation

/// Snow inside the glass dome. A shake adds an impulse; drag and gravity settle the flakes.
public struct YuletideGlobe: Equatable, Sendable {
    public private(set) var flakes: [YuletideFlake]
    public private(set) var seed: UInt64
    public var radius: Double
    public var reduceMotion: Bool
    public private(set) var shakeEnergy: Double
    public private(set) var elapsed: Double

    public init(
        seed: UInt64 = YuletideTuning.defaultSeed,
        radius: Double = YuletideTuning.globeRadius,
        reduceMotion: Bool = false
    ) {
        self.seed = seed
        self.radius = max(radius, 8)
        self.reduceMotion = reduceMotion
        shakeEnergy = 0
        elapsed = 0
        flakes = []
        spawn()
        if reduceMotion { settleNow() }
    }

    public var meanSpeed: Double {
        guard !flakes.isEmpty else { return 0 }
        return flakes.reduce(0.0) { $0 + YuletideMath.hypot($1.vx, $1.vy) } / Double(flakes.count)
    }

    public var settled: Bool { meanSpeed < YuletideTuning.globeSettleSpeed && shakeEnergy < 0.04 }

    public mutating func spawn() {
        var rng = SeededRandom(seed: seed)
        flakes = (0..<YuletideTuning.globeFlakes).map { _ in
            let angle = rng.uniform(0...YuletideMath.twoPi)
            let dist = rng.uniform(0...(radius * 0.72))
            return YuletideFlake(
                x: YuletideMath.cos(angle) * dist,
                y: YuletideMath.sin(angle) * dist * 0.55 + radius * 0.28,
                vx: 0,
                vy: 0,
                size: rng.uniform(1.1...2.6),
                layer: 1,
                phase: rng.uniform(0...YuletideMath.twoPi),
                settled: true
            )
        }
    }

    /// `dx` and `dy` are a drag or tilt in points. Reduce Motion ignores the shake.
    public mutating func shake(dx: Double, dy: Double) {
        guard !reduceMotion else { return }
        let mag = YuletideMath.hypot(dx, dy)
        guard mag > 0.2 else { return }
        shakeEnergy = min(1, shakeEnergy + mag / 80)
        var rng = SeededRandom(seed: seed &+ UInt64(elapsed * 1000) &+ 17)
        for i in flakes.indices {
            flakes[i].settled = false
            flakes[i].vx += dx * 0.55 + rng.uniform(-1...1) * YuletideTuning.globeShakeGain * 0.12
            flakes[i].vy += dy * 0.7 - mag * 1.35 + rng.uniform(-1...1) * 18
        }
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        if reduceMotion {
            settleNow()
            return
        }
        var remaining = min(dt, YuletideTuning.maxFrame)
        while remaining > 1e-12 {
            let h = min(remaining, YuletideTuning.substep)
            integrate(h)
            remaining -= h
        }
    }

    private mutating func integrate(_ dt: Double) {
        elapsed += dt
        shakeEnergy *= max(0, 1 - 1.6 * dt)
        let floor = min(YuletideTuning.globeFloor, radius * 0.68)
        for i in flakes.indices {
            var flake = flakes[i]
            flake.phase += dt
            flake.vy += YuletideTuning.globeGravity * dt
            flake.vx *= max(0, 1 - YuletideTuning.globeDrag * dt)
            flake.vy *= max(0, 1 - YuletideTuning.globeDrag * 0.55 * dt)
            flake.x += flake.vx * dt
            flake.y += flake.vy * dt
            let dist = YuletideMath.hypot(flake.x, flake.y)
            let limit = radius - flake.size
            if dist > limit, dist > 0 {
                let nx = flake.x / dist
                let ny = flake.y / dist
                flake.x = nx * limit
                flake.y = ny * limit
                let vn = flake.vx * nx + flake.vy * ny
                if vn > 0 {
                    flake.vx -= 1.4 * vn * nx
                    flake.vy -= 1.4 * vn * ny
                }
            }
            if flake.y > floor {
                flake.y = floor
                if flake.vy > 0 { flake.vy *= -0.18 }
                flake.vx *= 0.72
                if abs(flake.vy) < YuletideTuning.globeSettleSpeed && abs(flake.vx) < YuletideTuning.globeSettleSpeed {
                    flake.vy = 0
                    flake.vx = 0
                    flake.settled = true
                }
            }
            flakes[i] = flake
        }
    }

    private mutating func settleNow() {
        shakeEnergy = 0
        let floor = min(YuletideTuning.globeFloor, radius * 0.68)
        for i in flakes.indices {
            flakes[i].vx = 0
            flakes[i].vy = 0
            flakes[i].y = min(flakes[i].y, floor)
            flakes[i].settled = true
        }
    }
}
