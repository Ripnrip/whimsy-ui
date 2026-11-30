import Foundation

/// Depth, curl-noise displacement and the thin-film mix. The sine polynomial is the
/// one the web port copies, so a traced sample matches at eight decimals.
public enum HoloDepthMath {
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

    /// 32-bit mix, wrapped the way `Math.imul` wraps, then the low 24 bits as 0…1.
    /// `ix` and `iy` are lattice coordinates. `seed` is masked to 31 bits by ``seedInt(_:)``.
    public static func hashCell(_ ix: Int, _ iy: Int, seed: Int) -> Double {
        var n = Int32(truncatingIfNeeded: ix) &* Int32(374_761_393)
        n = n &+ (Int32(truncatingIfNeeded: iy) &* Int32(668_265_263))
        n = n &+ (Int32(truncatingIfNeeded: seed) &* Int32(1_442_695_041))
        n = (n ^ (n >> 13)) &* Int32(1_274_126_177)
        n = n ^ (n >> 16)
        let bits = UInt32(bitPattern: n) & 0x00FF_FFFF
        return Double(bits) / Double(0x00FF_FFFF)
    }

    public static func seedInt(_ seed: UInt64) -> Int {
        Int(seed & 0x7FFF_FFFF)
    }

    /// Value noise on the integer lattice. `x` and `y` are in noise cells, not card units.
    public static func noise(_ x: Double, _ y: Double, seed: Int) -> Double {
        guard x.isFinite, y.isFinite else { return 0 }
        let x0 = Int(x.rounded(.down))
        let y0 = Int(y.rounded(.down))
        let fx = x - Double(x0)
        let fy = y - Double(y0)
        let sx = fx * fx * (3 - 2 * fx)
        let sy = fy * fy * (3 - 2 * fy)
        let v00 = hashCell(x0, y0, seed: seed)
        let v10 = hashCell(x0 + 1, y0, seed: seed)
        let v01 = hashCell(x0, y0 + 1, seed: seed)
        let v11 = hashCell(x0 + 1, y0 + 1, seed: seed)
        let a = v00 + (v10 - v00) * sx
        let b = v01 + (v11 - v01) * sx
        return a + (b - a) * sy
    }

    /// Procedural depth, 0 far … 1 near. A radial bowl keeps the centre near, and
    /// value noise breaks the bowl so the front is not a perfect circle.
    public static func proceduralDepth(u: Double, v: Double, seed: UInt64) -> Double {
        let uu = u.isFinite ? WhimsyMath.clamp01(u) : 0.5
        let vv = v.isFinite ? WhimsyMath.clamp01(v) : 0.5
        let dx = uu - 0.5
        let dy = vv - 0.5
        let radius = (dx * dx + dy * dy).squareRoot()
        let radial = 1 - WhimsyMath.smoothstep(HoloDepthTuning.radialInner, HoloDepthTuning.radialOuter, radius)
        let n = noise(
            uu * HoloDepthTuning.noiseFrequency,
            vv * HoloDepthTuning.noiseFrequency,
            seed: seedInt(seed)
        )
        return WhimsyMath.clamp01(radial * HoloDepthTuning.radialWeight + n * HoloDepthTuning.noiseWeight)
    }

    /// 0 at the ends of the dissolve, 1 at progress 0.5. `depth` widens the tent, so a
    /// near pixel is already fluid at 0.25 while a far pixel is still the photograph.
    public static func fluid(progress: Double, depth: Double) -> Double {
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        let d = depth.isFinite ? WhimsyMath.clamp01(depth) : 0
        let half = WhimsyMath.lerp(HoloDepthTuning.farHalf, HoloDepthTuning.nearHalf, d)
        if half <= 1e-9 { return 0 }
        let raw = 1 - abs(p - 0.5) / half
        return WhimsyMath.smoothstep(0, 1, WhimsyMath.clamp01(raw))
    }

    /// 0 shows collage A, 1 shows collage B. Near depth commits a little earlier.
    /// Reduce Motion ignores this and uses `progress` itself.
    public static func sourceAmount(progress: Double, depth: Double) -> Double {
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        let d = depth.isFinite ? WhimsyMath.clamp01(depth) : 0
        let center = HoloDepthTuning.mixCenter - HoloDepthTuning.mixDepth * (d - 0.5) * 2
        return WhimsyMath.smoothstep(center - HoloDepthTuning.mixHalf, center + HoloDepthTuning.mixHalf, p)
    }

    /// Curl of the value-noise field, plus a slow spin about the centre.
    /// The result is in card units (a fraction of the card). Zero when `fluid` is zero.
    public static func displacement(u: Double, v: Double, time: Double, depth: Double, fluid: Double, seed: UInt64) -> Vec2 {
        let amount = fluid.isFinite ? max(fluid, 0) : 0
        if amount == 0 { return .zero }
        let uu = u.isFinite ? WhimsyMath.clamp01(u) : 0.5
        let vv = v.isFinite ? WhimsyMath.clamp01(v) : 0.5
        let t = time.isFinite ? time : 0
        let cell = seedInt(seed)
        let x = uu * HoloDepthTuning.curlFrequency + t * HoloDepthTuning.flowX
        let y = vv * HoloDepthTuning.curlFrequency - t * HoloDepthTuning.flowY
        let e = HoloDepthTuning.curlEpsilon
        let dx = (noise(x + e, y, seed: cell) - noise(x - e, y, seed: cell)) / (2 * e)
        let dy = (noise(x, y + e, seed: cell) - noise(x, y - e, seed: cell)) / (2 * e)
        let curl = Vec2(dy, -dx).clamped(toRadius: 1)
        let d = depth.isFinite ? WhimsyMath.clamp01(depth) : 0
        let amp = amount * (HoloDepthTuning.maxShift + d * HoloDepthTuning.depthShift)
        var shift = curl * amp
        let ox = uu - 0.5
        let oy = vv - 0.5
        let reach = (ox * ox + oy * oy).squareRoot()
        if reach > 1e-6 {
            shift = shift + Vec2(ox / reach, oy / reach) * (HoloDepthTuning.lift * amount * d)
        }
        let spin = HoloDepthTuning.spin * amount
        shift = shift + Vec2(-(vv - 0.5) * spin, (uu - 0.5) * spin)
        shift = shift + Vec2(HoloDepthTuning.drift * amount, HoloDepthTuning.drift * 0.35 * amount)
        return shift
    }

    /// Oil-slick thin film. A cosine palette on a scrolling noise phase, not a rainbow
    /// band: the hue drifts with time and depth instead of tracking a tilt.
    public static func film(u: Double, v: Double, depth: Double, progress: Double, time: Double, seed: UInt64) -> HoloRGB {
        let uu = u.isFinite ? WhimsyMath.clamp01(u) : 0.5
        let vv = v.isFinite ? WhimsyMath.clamp01(v) : 0.5
        let t = time.isFinite ? time : 0
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        let d = depth.isFinite ? WhimsyMath.clamp01(depth) : 0
        let n = noise(
            uu * HoloDepthTuning.filmFrequency + t * HoloDepthTuning.filmScroll,
            vv * HoloDepthTuning.filmFrequency - t * (HoloDepthTuning.filmScroll * 0.8),
            seed: seedInt(seed) &+ 17
        )
        let phase = n * twoPi + d * 2.2 + p * 1.15 + t * 0.65
        return HoloRGB(
            WhimsyMath.clamp01(0.46 + 0.42 * cos(phase)),
            WhimsyMath.clamp01(0.40 + 0.36 * cos(phase + 2.15)),
            WhimsyMath.clamp01(0.52 + 0.40 * cos(phase + 4.05))
        )
    }

    /// One pixel of the reference field. `depthMap` replaces the procedural bowl.
    /// Reduce Motion keeps the photograph: no curl, no film, and a straight mix.
    public static func sample(
        u: Double,
        v: Double,
        progress: Double,
        time: Double,
        seed: UInt64,
        depthMap: HoloDepthMap? = nil,
        reduceMotion: Bool = false
    ) -> HoloDepthSample {
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        let depth = depthMap?.depth(u: u, v: v) ?? proceduralDepth(u: u, v: v, seed: seed)
        if reduceMotion {
            return HoloDepthSample(
                depth: depth,
                fluid: 0,
                offset: .zero,
                film: film(u: u, v: v, depth: depth, progress: p, time: 0, seed: seed),
                filmMix: 0,
                sourceB: p,
                photo: 1
            )
        }
        let opened = fluid(progress: p, depth: depth)
        let mix = opened * HoloDepthTuning.filmPeak
        return HoloDepthSample(
            depth: depth,
            fluid: opened,
            offset: displacement(u: u, v: v, time: time, depth: depth, fluid: opened, seed: seed),
            film: film(u: u, v: v, depth: depth, progress: p, time: time, seed: seed),
            filmMix: mix,
            sourceB: sourceAmount(progress: p, depth: depth),
            photo: 1 - mix
        )
    }

    /// Whole percent, half away from zero. 0.005 is 1. 1 is 100.
    public static func percent(_ progress: Double) -> Int {
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        return Int((p * 100 + 0.5).rounded(.down))
    }

    /// Blur radius for the non-Metal crossfade. Zero at the ends and under Reduce Motion.
    public static func fallbackBlur(progress: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        return HoloDepthTuning.maxBlur * abs(sin(p * pi))
    }

    /// Hue rotation, in degrees, for the non-Metal crossfade.
    public static func fallbackHue(progress: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        let p = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        return HoloDepthTuning.maxHue * abs(sin(p * pi))
    }
}

/// What one sample of the field tells the view and the canvas port to draw.
public struct HoloDepthSample: Equatable, Sendable {
    /// 0 far, 1 near.
    public var depth: Double
    /// 0 photograph, 1 fully in the fluid. Peaks at progress 0.5.
    public var fluid: Double
    /// Curl displacement in card units. Subtract this from the sample uv.
    public var offset: Vec2
    public var film: HoloRGB
    /// How much of `film` replaces the photograph. `fluid * filmPeak`, or 0 under Reduce Motion.
    public var filmMix: Double
    /// 0 collage A, 1 collage B, under the fluid.
    public var sourceB: Double
    /// How much of the displaced photograph remains. `1 - filmMix`.
    public var photo: Double

    public init(
        depth: Double,
        fluid: Double,
        offset: Vec2,
        film: HoloRGB,
        filmMix: Double,
        sourceB: Double,
        photo: Double
    ) {
        self.depth = depth
        self.fluid = fluid
        self.offset = offset
        self.film = film
        self.filmMix = filmMix
        self.sourceB = sourceB
        self.photo = photo
    }
}

/// A depth image the caller can pass in. Samples are row-major, 0 far … 1 near.
/// A nil map means ``HoloDepthMath/proceduralDepth(u:v:seed:)``.
public struct HoloDepthMap: Equatable, Sendable {
    public var width: Int
    public var height: Int
    public var samples: [Double]

    public init(width: Int, height: Int, samples: [Double]) {
        let w = max(width, 1)
        let h = max(height, 1)
        self.width = w
        self.height = h
        var grid = samples.map { value in
            value.isFinite ? WhimsyMath.clamp01(value) : 0
        }
        let count = w * h
        if grid.count < count {
            grid.append(contentsOf: Array(repeating: 0.5, count: count - grid.count))
        } else if grid.count > count {
            grid = Array(grid.prefix(count))
        }
        self.samples = grid
    }

    /// The procedural bowl, stored so a view can pass it back in.
    public static func procedural(width: Int, height: Int, seed: UInt64) -> HoloDepthMap {
        let w = max(width, 1)
        let h = max(height, 1)
        var grid: [Double] = []
        grid.reserveCapacity(w * h)
        for y in 0..<h {
            let v = h == 1 ? 0.5 : Double(y) / Double(h - 1)
            for x in 0..<w {
                let u = w == 1 ? 0.5 : Double(x) / Double(w - 1)
                grid.append(HoloDepthMath.proceduralDepth(u: u, v: v, seed: seed))
            }
        }
        return HoloDepthMap(width: w, height: h, samples: grid)
    }

    /// Bilinear sample. `u` and `v` are 0…1 across the grid, y down.
    public func depth(u: Double, v: Double) -> Double {
        let uu = u.isFinite ? WhimsyMath.clamp01(u) : 0
        let vv = v.isFinite ? WhimsyMath.clamp01(v) : 0
        let x = uu * Double(width - 1)
        let y = vv * Double(height - 1)
        let x0 = min(max(Int(x.rounded(.down)), 0), width - 1)
        let y0 = min(max(Int(y.rounded(.down)), 0), height - 1)
        let x1 = min(x0 + 1, width - 1)
        let y1 = min(y0 + 1, height - 1)
        let fx = x - Double(x0)
        let fy = y - Double(y0)
        let v00 = samples[y0 * width + x0]
        let v10 = samples[y0 * width + x1]
        let v01 = samples[y1 * width + x0]
        let v11 = samples[y1 * width + x1]
        let a = v00 + (v10 - v00) * fx
        let b = v01 + (v11 - v01) * fx
        return a + (b - a) * fy
    }
}
