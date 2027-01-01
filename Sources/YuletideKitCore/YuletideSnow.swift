import Foundation

/// One seeded flake. `layer` 0 is far and slow, 2 is near and large.
public struct YuletideFlake: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var size: Double
    public var layer: Int
    public var phase: Double
    public var settled: Bool

    public init(
        x: Double,
        y: Double,
        vx: Double,
        vy: Double,
        size: Double,
        layer: Int,
        phase: Double,
        settled: Bool = false
    ) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.size = size
        self.layer = layer
        self.phase = phase
        self.settled = settled
    }
}

/// Layered parallax snow. Spawn, wind, gravity, settle and wrap are deterministic from the seed.
public struct YuletideSnowField: Equatable, Sendable {
    public private(set) var flakes: [YuletideFlake]
    public private(set) var seed: UInt64
    public var width: Double
    public var height: Double
    public var density: Double
    public var wind: Double
    public var flakeSize: Double
    public var reduceMotion: Bool
    public private(set) var elapsed: Double
    public private(set) var burst: Double

    public init(
        seed: UInt64 = YuletideTuning.defaultSeed,
        width: Double = YuletideTuning.sceneWidth,
        height: Double = YuletideTuning.sceneHeight,
        density: Double = YuletideTuning.snowDefaultDensity,
        wind: Double = YuletideTuning.snowDefaultWind,
        flakeSize: Double = YuletideTuning.snowDefaultFlake,
        reduceMotion: Bool = false
    ) {
        self.seed = seed
        self.width = max(width, 1)
        self.height = max(height, 1)
        self.density = YuletideMath.clamp01(density)
        self.wind = YuletideMath.clamp(wind, -1, 1)
        self.flakeSize = YuletideMath.clamp(flakeSize, 0.4, 2.2)
        self.reduceMotion = reduceMotion
        elapsed = 0
        burst = 0
        flakes = []
        spawn()
    }

    public var meanSpeed: Double {
        guard !flakes.isEmpty else { return 0 }
        let sum = flakes.reduce(0.0) { $0 + YuletideMath.hypot($1.vx, $1.vy) }
        return sum / Double(flakes.count)
    }

    public mutating func apply(configuration: YuletideConfiguration, reduceMotion: Bool) {
        let next = configuration.clamped()
        let recount = next.flakeCount() != flakes.count
        let previousSize = flakeSize
        density = next.snowDensity
        wind = next.wind
        flakeSize = next.flakeSize
        self.reduceMotion = reduceMotion
        if recount {
            spawn()
        } else if previousSize > 0, previousSize != flakeSize {
            let scale = flakeSize / previousSize
            for i in flakes.indices {
                flakes[i].size *= scale
            }
        }
    }

    public mutating func letItSnow() {
        burst = 1
        for i in flakes.indices {
            flakes[i].settled = false
            flakes[i].vy = max(flakes[i].vy, 18 + Double(flakes[i].layer) * 8)
        }
    }

    public mutating func spawn() {
        var rng = SeededRandom(seed: seed)
        let count = YuletideConfiguration(snowDensity: density).flakeCount()
        flakes = (0..<count).map { _ in
            let layer = Int(rng.uniform(0...2.999).rounded(.down))
            let size = (1.1 + Double(layer) * 0.85 + rng.uniform(0...0.6)) * flakeSize
            return YuletideFlake(
                x: rng.uniform(0...width),
                y: rng.uniform(0...height),
                vx: rng.uniform(-6...6),
                vy: 10 + Double(layer) * 8 + rng.uniform(0...10),
                size: size,
                layer: layer,
                phase: rng.uniform(0...YuletideMath.twoPi)
            )
        }
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        var remaining = min(dt, YuletideTuning.maxFrame)
        while remaining > 1e-12 {
            let h = min(remaining, YuletideTuning.substep)
            integrate(h)
            remaining -= h
        }
    }

    private mutating func integrate(_ dt: Double) {
        elapsed += dt
        if burst > 0 { burst = max(0, burst - dt * 0.7) }
        let motion = reduceMotion ? 0.0 : 1.0
        let windForce = wind * YuletideTuning.snowWindScale * motion
        for i in flakes.indices {
            var flake = flakes[i]
            flake.phase += dt * (0.8 + Double(flake.layer) * 0.35)
            if reduceMotion {
                flake.vx = 0
                flake.vy = 0
                flakes[i] = flake
                continue
            }
            let sway = YuletideMath.sin(flake.phase) * (4 + Double(flake.layer) * 2)
            flake.vx += (windForce + sway - flake.vx) * min(1, YuletideTuning.snowDrag * dt)
            flake.vy += YuletideTuning.snowGravity * (0.55 + Double(flake.layer) * 0.25) * dt
            flake.vy *= max(0, 1 - 0.35 * dt)
            flake.x += flake.vx * dt
            flake.y += flake.vy * dt
            flake.x = YuletideMath.wrap(flake.x, width)
            let floor = height - YuletideTuning.snowSettleBand * (0.4 + Double(flake.layer) * 0.2)
            if flake.y >= floor && flake.vy < YuletideTuning.globeSettleSpeed * 2 {
                flake.y = floor
                flake.vy = 0
                flake.vx *= 0.4
                flake.settled = abs(flake.vx) < 1.2
            } else if flake.y > height + 8 {
                flake.y = -flake.size
                flake.settled = false
            }
            flakes[i] = flake
        }
    }
}
