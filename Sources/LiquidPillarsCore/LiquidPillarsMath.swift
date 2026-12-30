import Foundation

/// Heightfield, palette and specular math. The sine polynomial is the one the
/// web port copies, so a traced sample matches at eight decimals.
public enum LiquidPillarsMath {
    public static let pi = Double.pi
    public static let twoPi = 2 * Double.pi
    public static let halfPi = Double.pi / 2
    static let invTwoPi = 1 / (2 * Double.pi)

    /// sin(x), reduced to [-π/2, π/2], then a Taylor polynomial to x¹⁷.
    public static func sin(_ x: Double) -> Double {
        if x == 0 { return 0 }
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

    public static func cos(_ x: Double) -> Double {
        if x == 0 { return 1 }
        return sin(x + halfPi)
    }

    /// Hash of a lattice corner. SplitMix-style mixing, then the top 53 bits.
    public static func hash2(_ ix: Int, _ iy: Int) -> Double {
        var n = UInt64(bitPattern: Int64(ix)) &* 0x9E37_79B9_7F4A_7C15
        n ^= UInt64(bitPattern: Int64(iy)) &* 0xBF58_476D_1CE4_E5B9
        n ^= n >> 30
        n = n &* 0xBF58_476D_1CE4_E5B9
        n ^= n >> 27
        n = n &* 0x94D0_49BB_1331_11EB
        n ^= n >> 31
        return Double(n >> 11) / Double(UInt64(1) << 53)
    }

    public static func fade(_ t: Double) -> Double {
        t * t * t * (t * (t * 6 - 15) + 10)
    }

    public static func valueNoise(_ x: Double, _ y: Double) -> Double {
        guard x.isFinite, y.isFinite else { return 0 }
        let x0 = Int(x.rounded(.down))
        let y0 = Int(y.rounded(.down))
        let fx = fade(x - Double(x0))
        let fy = fade(y - Double(y0))
        let v00 = hash2(x0, y0)
        let v10 = hash2(x0 + 1, y0)
        let v01 = hash2(x0, y0 + 1)
        let v11 = hash2(x0 + 1, y0 + 1)
        let a = WhimsyMath.lerp(v00, v10, fx)
        let b = WhimsyMath.lerp(v01, v11, fx)
        return WhimsyMath.lerp(a, b, fy)
    }

    public static func fbm(_ x: Double, _ y: Double) -> Double {
        var sum = 0.0
        var amp = 0.5
        var freq = 1.0
        var norm = 0.0
        for _ in 0..<LiquidPillarsTuning.octaveCount {
            sum += amp * valueNoise(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2
        }
        return norm > 0 ? sum / norm : 0
    }

    /// Domain-warped liquid-metal height in roughly −1…1, plus ripple displacement.
    public static func height(
        x: Double,
        y: Double,
        time: Double,
        ripples: [LiquidRipple],
        config: LiquidPillarsConfiguration
    ) -> Double {
        let cfg = config.clamped()
        let t = (time.isFinite ? time : 0) * cfg.waveSpeed
        let sx = (x.isFinite ? x : 0) * LiquidPillarsTuning.noiseScale
        let sy = (y.isFinite ? y : 0) * LiquidPillarsTuning.noiseScale
        let qx = fbm(sx + t * 0.31, sy + t * 0.11)
        let qy = fbm(sx + 5.2 + t * 0.17, sy + 1.3 - t * 0.23)
        let warp = LiquidPillarsTuning.warpAmount
        let rx = fbm(sx + warp * qx + 1.7, sy + warp * qy + 9.2)
        let ry = fbm(sx + warp * qx + 8.3, sy + warp * qy + 2.8)
        var h = fbm(sx + warp * rx + t * 0.08, sy + warp * ry - t * 0.05)
        h = (h - 0.5) * 2
        h += LiquidPillarsRippleField.displacement(
            x: x, y: y, time: time, ripples: ripples, config: cfg
        )
        return h
    }

    public static func sampleField(
        x: Double,
        y: Double,
        time: Double,
        ripples: [LiquidRipple],
        config: LiquidPillarsConfiguration
    ) -> LiquidFieldSample {
        let cfg = config.clamped()
        let eps = LiquidPillarsTuning.normalEpsilon
        let h = height(x: x, y: y, time: time, ripples: ripples, config: cfg)
        let hL = height(x: x - eps, y: y, time: time, ripples: ripples, config: cfg)
        let hR = height(x: x + eps, y: y, time: time, ripples: ripples, config: cfg)
        let hD = height(x: x, y: y - eps, time: time, ripples: ripples, config: cfg)
        let hU = height(x: x, y: y + eps, time: time, ripples: ripples, config: cfg)
        return shade(height: h, left: hL, right: hR, down: hD, up: hU, config: cfg)
    }

    /// Colour a sample from a height and its four neighbours. Canvas uses this
    /// after one height evaluation per grid point, so a frame does not resample
    /// the field five times per cell.
    public static func shade(
        height h: Double,
        left hL: Double,
        right hR: Double,
        down hD: Double,
        up hU: Double,
        config: LiquidPillarsConfiguration
    ) -> LiquidFieldSample {
        let cfg = config.clamped()
        let scale = LiquidPillarsTuning.heightScale
        var nx = (hL - hR) * scale
        var ny = (hD - hU) * scale
        var nz = 1.0
        let length = (nx * nx + ny * ny + nz * nz).squareRoot()
        if length > 1e-12 {
            nx /= length
            ny /= length
            nz /= length
        } else {
            nx = 0
            ny = 0
            nz = 1
        }

        var lx = LiquidPillarsTuning.lightX
        var ly = LiquidPillarsTuning.lightY
        var lz = LiquidPillarsTuning.lightZ
        let llen = (lx * lx + ly * ly + lz * lz).squareRoot()
        lx /= llen
        ly /= llen
        lz /= llen
        let hx = lx
        let hy = ly
        let hz = lz + 1
        let hlen = (hx * hx + hy * hy + hz * hz).squareRoot()
        let ndoth = max(0, (nx * hx + ny * hy + nz * hz) / hlen)
        let shininess = 10 + cfg.specularSharpness * 86
        let tight = pow(ndoth, shininess)
        let broad = pow(ndoth, max(4, shininess * 0.28))
        let specular = WhimsyMath.clamp01(0.72 * tight + 0.38 * broad)

        let fresnel = pow(WhimsyMath.clamp01(1 - nz), 1.35)
        let palette = paletteStops(cfg.palette)
        let tone = WhimsyMath.clamp01(0.5 + 0.5 * h)
        var color = mixStops(palette, tone)
        let iri = cfg.iridescence * (0.35 + 0.65 * fresnel)
        let shift = LiquidPillarsRGB(
            WhimsyMath.clamp01(color.blue * 0.55 + palette[3].red * 0.45),
            WhimsyMath.clamp01(color.red * 0.35 + palette[2].green * 0.65),
            WhimsyMath.clamp01(color.green * 0.40 + palette[1].blue * 0.60)
        )
        color = LiquidPillarsRGB(
            WhimsyMath.lerp(color.red, shift.red, iri),
            WhimsyMath.lerp(color.green, shift.green, iri),
            WhimsyMath.lerp(color.blue, shift.blue, iri)
        )
        let specBoost = specular * (0.45 + 0.55 * cfg.specularSharpness)
        color = LiquidPillarsRGB(
            WhimsyMath.clamp01(color.red + specBoost * 0.92),
            WhimsyMath.clamp01(color.green + specBoost * 0.94),
            WhimsyMath.clamp01(color.blue + specBoost * 0.98)
        )

        return LiquidFieldSample(
            height: h,
            nx: nx,
            ny: ny,
            nz: nz,
            specular: specular,
            red: color.red,
            green: color.green,
            blue: color.blue
        )
    }

    public static func paletteStops(_ palette: LiquidPillarsPalette) -> [LiquidPillarsRGB] {
        switch palette {
        case .mercury:
            return [
                LiquidPillarsRGB(0.08, 0.09, 0.22),
                LiquidPillarsRGB(0.70, 0.73, 0.80),
                LiquidPillarsRGB(0.38, 0.30, 0.62),
                LiquidPillarsRGB(0.74, 0.50, 0.24),
                LiquidPillarsRGB(0.94, 0.95, 0.97),
            ]
        case .chromeGold:
            return [
                LiquidPillarsRGB(0.12, 0.12, 0.14),
                LiquidPillarsRGB(0.70, 0.72, 0.76),
                LiquidPillarsRGB(0.86, 0.68, 0.28),
                LiquidPillarsRGB(0.96, 0.82, 0.42),
                LiquidPillarsRGB(0.98, 0.96, 0.90),
            ]
        case .obsidianViolet:
            return [
                LiquidPillarsRGB(0.06, 0.05, 0.10),
                LiquidPillarsRGB(0.18, 0.16, 0.38),
                LiquidPillarsRGB(0.42, 0.24, 0.68),
                LiquidPillarsRGB(0.62, 0.42, 0.86),
                LiquidPillarsRGB(0.86, 0.78, 0.96),
            ]
        case .cobaltSilk:
            return [
                LiquidPillarsRGB(0.05, 0.10, 0.24),
                LiquidPillarsRGB(0.12, 0.32, 0.72),
                LiquidPillarsRGB(0.28, 0.58, 0.86),
                LiquidPillarsRGB(0.62, 0.78, 0.92),
                LiquidPillarsRGB(0.90, 0.94, 0.98),
            ]
        case .thermal:
            return [
                LiquidPillarsRGB(0.08, 0.10, 0.28),
                LiquidPillarsRGB(0.42, 0.12, 0.48),
                LiquidPillarsRGB(0.86, 0.32, 0.18),
                LiquidPillarsRGB(0.96, 0.68, 0.22),
                LiquidPillarsRGB(0.98, 0.92, 0.70),
            ]
        case .pearl:
            return [
                LiquidPillarsRGB(0.16, 0.16, 0.18),
                LiquidPillarsRGB(0.72, 0.70, 0.68),
                LiquidPillarsRGB(0.86, 0.78, 0.80),
                LiquidPillarsRGB(0.92, 0.88, 0.90),
                LiquidPillarsRGB(0.98, 0.97, 0.96),
            ]
        }
    }

    public static func mixStops(_ stops: [LiquidPillarsRGB], _ t: Double) -> LiquidPillarsRGB {
        guard stops.count >= 2 else { return stops.first ?? LiquidPillarsRGB(0, 0, 0) }
        let u = WhimsyMath.clamp01(t) * Double(stops.count - 1)
        let i = min(Int(u.rounded(.down)), stops.count - 2)
        let f = u - Double(i)
        let a = stops[i]
        let b = stops[i + 1]
        return LiquidPillarsRGB(
            WhimsyMath.lerp(a.red, b.red, f),
            WhimsyMath.lerp(a.green, b.green, f),
            WhimsyMath.lerp(a.blue, b.blue, f)
        )
    }
}

public struct LiquidFieldSample: Equatable, Sendable {
    public var height: Double
    public var nx: Double
    public var ny: Double
    public var nz: Double
    public var specular: Double
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(
        height: Double,
        nx: Double,
        ny: Double,
        nz: Double,
        specular: Double,
        red: Double,
        green: Double,
        blue: Double
    ) {
        self.height = height
        self.nx = nx
        self.ny = ny
        self.nz = nz
        self.specular = specular
        self.red = red
        self.green = green
        self.blue = blue
    }

    public var normalLength: Double {
        (nx * nx + ny * ny + nz * nz).squareRoot()
    }
}
