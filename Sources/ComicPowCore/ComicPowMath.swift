import Foundation

/// Burst shape, halftone dots, and the shared sine. The polynomial is the one
/// the web port copies, so a traced vertex matches at eight decimals.
public enum ComicPowMath {
    public static let pi = Double.pi
    public static let twoPi = 2 * Double.pi
    public static let halfPi = Double.pi / 2
    static let invTwoPi = 1 / (2 * Double.pi)

    /// sin(x), reduced to [-π/2, π/2], then a Taylor polynomial to x¹⁷.
    /// A library `sin` can differ in the last bit; this one does not.
    public static func sin(_ x: Double) -> Double {
        guard x.isFinite else { return 0 }
        let k = (x * invTwoPi + 0.5).rounded(.down)
        var r = x - k * twoPi
        if r > halfPi { r = Double.pi - r } else if r < -halfPi { r = -Double.pi - r }
        let r2 = r * r
        var p = 1.0 / 355_687_428_096_000.0
        p = -1.0 / 1_307_674_368_000.0 + r2 * p
        p = 1.0 / 6_227_020_800.0 + r2 * p
        p = -1.0 / 39_916_800.0 + r2 * p
        p = 1.0 / 362_880.0 + r2 * p
        p = -1.0 / 5040.0 + r2 * p
        p = 1.0 / 120.0 + r2 * p
        p = -1.0 / 6.0 + r2 * p
        p = 1.0 + r2 * p
        return r * p
    }

    public static func cos(_ x: Double) -> Double { sin(x + halfPi) }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        WhimsyMath.smoothstep(edge0, edge1, x)
    }

    /// 0 at and before `start`, 1 at and after `end`.
    public static func unit(_ age: Double, from start: Double, to end: Double) -> Double {
        smoothstep(start, end, age)
    }

    public static func burstOpacity(age: Double, reduced: Bool) -> Double {
        if reduced { return reduceOpacity(age: age) }
        if age <= 0 || age >= ComicPowTuning.burstLife { return 0 }
        let appear = unit(age, from: 0, to: ComicPowTuning.burstAppear)
        let fade = 1 - unit(age, from: ComicPowTuning.burstFade, to: ComicPowTuning.burstLife)
        return appear * fade
    }

    public static func burstScale(age: Double, reduced: Bool) -> Double {
        if reduced { return 1 }
        if age <= 0 { return 0 }
        if age >= ComicPowTuning.burstLife { return 1 }
        return unit(age, from: 0, to: ComicPowTuning.burstGrow)
    }

    public static func wordOpacity(age: Double, reduced: Bool) -> Double {
        if reduced { return reduceOpacity(age: age) }
        if age <= 0 || age >= ComicPowTuning.wordLife { return 0 }
        let appear = unit(age, from: 0, to: ComicPowTuning.wordAppear)
        let fade = 1 - unit(age, from: ComicPowTuning.wordFade, to: ComicPowTuning.wordLife)
        return appear * fade
    }

    public static func smokeOpacity(age: Double) -> Double {
        if age <= 0 || age >= ComicPowTuning.smokeLife { return 0 }
        let appear = unit(age, from: 0, to: ComicPowTuning.smokeAppear)
        let fade = 1 - unit(age, from: ComicPowTuning.smokeFade, to: ComicPowTuning.smokeLife)
        return appear * fade
    }

    public static func smokeSpread(age: Double) -> Double {
        unit(age, from: 0, to: ComicPowTuning.smokeGrow)
    }

    /// A triangle that peaks at 1 halfway through the Reduce Motion hold.
    public static func reduceOpacity(age: Double) -> Double {
        let duration = ComicPowTuning.reduceDuration
        if age <= 0 || age >= duration || duration <= 0 { return 0 }
        let half = duration / 2
        if age < half { return age / half }
        return (duration - age) / half
    }

    public static func moteOpacity(age: Double, life: Double) -> Double {
        guard life > 0, age >= 0, age < life else { return 0 }
        let start = life * ComicPowTuning.debrisFade
        if age <= start { return 1 }
        return 1 - (age - start) / (life - start)
    }

    /// Button offset. Zero under Reduce Motion, and zero once the shake window closes.
    /// The envelope is `(1 - u)²`, so the port does not need a library `exp`.
    public static func shake(at age: Double) -> Vec2 {
        let duration = ComicPowTuning.shakeDuration
        if age <= 0 || age >= duration { return .zero }
        let u = age / duration
        let envelope = (1 - u) * (1 - u)
        let x = ComicPowTuning.shakeAmplitude * envelope * sin(ComicPowTuning.shakeOmega * age)
        let y = ComicPowTuning.shakeAmplitude * ComicPowTuning.shakeY * envelope * sin(ComicPowTuning.shakeOmega * age + ComicPowTuning.shakePhase)
        return Vec2(x, y)
    }

    public static func roundedContains(_ point: Vec2, rect: ComicRect, radius: Double) -> Bool {
        let limit = min(rect.width, rect.height) / 2
        let r = min(max(radius, 0), max(limit, 0))
        let minX = rect.x
        let minY = rect.y
        let maxX = rect.maxX
        let maxY = rect.maxY
        if point.x < minX || point.x > maxX || point.y < minY || point.y > maxY { return false }
        if point.x >= minX + r && point.x <= maxX - r { return true }
        if point.y >= minY + r && point.y <= maxY - r { return true }
        let corners = [
            Vec2(minX + r, minY + r),
            Vec2(maxX - r, minY + r),
            Vec2(minX + r, maxY - r),
            Vec2(maxX - r, maxY - r),
        ]
        for corner in corners {
            let dx = point.x - corner.x
            let dy = point.y - corner.y
            if dx * dx + dy * dy <= r * r { return true }
        }
        return false
    }

    /// Halftone centres inside the button. Column-major is avoided: rows run left
    /// to right, top to bottom, and the step is an integer multiple of the spacing.
    public static func halftoneDots(
        in rect: ComicRect = ComicPowTuning.buttonRect,
        spacing: Double = ComicPowTuning.halftoneSpacing,
        corner: Double = ComicPowTuning.corner
    ) -> [Vec2] {
        guard spacing > 0, rect.width > 0, rect.height > 0 else { return [] }
        var dots: [Vec2] = []
        let x0 = rect.x + spacing * 0.5
        let y0 = rect.y + spacing * 0.5
        var row = 0
        while true {
            let y = y0 + Double(row) * spacing
            if y >= rect.maxY { break }
            var column = 0
            while true {
                let x = x0 + Double(column) * spacing
                if x >= rect.maxX { break }
                let point = Vec2(x, y)
                if roundedContains(point, rect: rect, radius: corner) {
                    dots.append(point)
                }
                column += 1
            }
            row += 1
        }
        return dots
    }

    /// Seeded cast for punch `index`. Random draws stay in this order so the
    /// canvas port can repeat them: turn, then each tooth's jitter, then each
    /// ray, each mote, each outer smoke lobe, then the word's starting rotation.
    public static func cast(seed: UInt64, index: Int) -> ComicCast {
        var rng = SeededRandom(seed: mixedSeed(seed, index: index))
        let spikes = ComicPowTuning.burstSpikes
        let count = spikes * 2
        let turn = rng.uniform(0...twoPi)
        var vertices: [Vec2] = []
        vertices.reserveCapacity(count)
        for tooth in 0..<count {
            let outer = tooth % 2 == 0
            let span = outer ? ComicPowTuning.outerJitter : ComicPowTuning.innerJitter
            let jitter = rng.uniform(span.low...span.high)
            let angle = turn + Double(tooth) * twoPi / Double(count)
            let radius = (outer ? ComicPowTuning.burstOuter : ComicPowTuning.burstOuter * ComicPowTuning.burstInnerRatio) * jitter
            vertices.append(Vec2(cos(angle) * radius, sin(angle) * radius))
        }

        var rays: [ComicRaySpec] = []
        rays.reserveCapacity(ComicPowTuning.rayCount)
        for index in 0..<ComicPowTuning.rayCount {
            let angle = turn + Double(index) * twoPi / Double(ComicPowTuning.rayCount) + rng.uniform(-ComicPowTuning.rayJitter...ComicPowTuning.rayJitter)
            let inner = rng.uniform(ComicPowTuning.rayInner.low...ComicPowTuning.rayInner.high)
            let outer = rng.uniform(ComicPowTuning.rayOuter.low...ComicPowTuning.rayOuter.high)
            let width = rng.uniform(ComicPowTuning.rayWidth.low...ComicPowTuning.rayWidth.high)
            rays.append(ComicRaySpec(angle: angle, inner: inner, outer: outer, width: width))
        }

        var motes: [ComicMoteSpec] = []
        motes.reserveCapacity(ComicPowTuning.debrisCount)
        for _ in 0..<ComicPowTuning.debrisCount {
            let angle = rng.uniform(0...twoPi)
            let speed = rng.uniform(ComicPowTuning.debrisSpeed.low...ComicPowTuning.debrisSpeed.high)
            let velocity = Vec2(cos(angle) * speed, sin(angle) * speed)
            let radius = rng.uniform(ComicPowTuning.debrisRadius.low...ComicPowTuning.debrisRadius.high)
            let life = ComicPowTuning.debrisLife * rng.uniform(ComicPowTuning.debrisLifeJitter.low...ComicPowTuning.debrisLifeJitter.high)
            motes.append(ComicMoteSpec(velocity: velocity, radius: radius, life: life))
        }

        var lobes: [ComicLobeSpec] = []
        lobes.append(ComicLobeSpec(offset: .zero, radius: ComicPowTuning.smokeCenterRadius))
        let orbit = max(ComicPowTuning.smokeLobes - 1, 1)
        for index in 0..<orbit {
            let angle = Double(index) * twoPi / Double(orbit) + rng.uniform(-0.35...0.35)
            let distance = rng.uniform(10...22)
            let radius = rng.uniform(9...16)
            lobes.append(ComicLobeSpec(offset: Vec2(cos(angle) * distance, sin(angle) * distance), radius: radius))
        }

        let spin = rng.uniform(-0.48 ... -0.04)
        return ComicCast(vertices: vertices, rays: rays, motes: motes, lobes: lobes, spin: spin)
    }

    /// `seed &+ index &* constant`, masked to 64 bits. Index 0 leaves the seed alone.
    public static func mixedSeed(_ seed: UInt64, index: Int) -> UInt64 {
        let step = UInt64(bitPattern: Int64(index))
        return seed &+ step &* 0x9E37_79B9_7F4A_7C15
    }
}

/// Relative geometry for one punch, at full size. Positions are offsets from the button centre.
public struct ComicCast: Equatable, Sendable {
    public var vertices: [Vec2]
    public var rays: [ComicRaySpec]
    public var motes: [ComicMoteSpec]
    public var lobes: [ComicLobeSpec]
    public var spin: Double

    public init(vertices: [Vec2], rays: [ComicRaySpec], motes: [ComicMoteSpec], lobes: [ComicLobeSpec], spin: Double) {
        self.vertices = vertices
        self.rays = rays
        self.motes = motes
        self.lobes = lobes
        self.spin = spin
    }
}

public struct ComicRaySpec: Equatable, Sendable {
    public var angle: Double
    public var inner: Double
    public var outer: Double
    public var width: Double

    public init(angle: Double, inner: Double, outer: Double, width: Double) {
        self.angle = angle
        self.inner = inner
        self.outer = outer
        self.width = width
    }
}

public struct ComicMoteSpec: Equatable, Sendable {
    public var velocity: Vec2
    public var radius: Double
    public var life: Double

    public init(velocity: Vec2, radius: Double, life: Double) {
        self.velocity = velocity
        self.radius = radius
        self.life = life
    }
}

public struct ComicLobeSpec: Equatable, Sendable {
    public var offset: Vec2
    public var radius: Double

    public init(offset: Vec2, radius: Double) {
        self.offset = offset
        self.radius = radius
    }
}
