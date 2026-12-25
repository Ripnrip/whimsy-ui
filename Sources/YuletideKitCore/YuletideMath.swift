import Foundation

/// Trig and easing shared with `webports/yuletidekit-core.mjs`.
/// The sine polynomial is the one the other kits copy, so a traced angle matches at eight decimals.
public enum YuletideMath {
    public static let pi = Double.pi
    public static let twoPi = 2 * Double.pi
    public static let halfPi = Double.pi / 2
    static let invTwoPi = 1 / (2 * Double.pi)

    /// sin(x), reduced to [-π/2, π/2], then a Taylor polynomial to x¹⁷.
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

    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }

    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let span = edge1 - edge0
        let t = span == 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span)
        return t * t * (3 - 2 * t)
    }

    public static func hypot(_ x: Double, _ y: Double) -> Double { (x * x + y * y).squareRoot() }

    public static func wrap(_ x: Double, _ span: Double) -> Double {
        guard span > 0, x.isFinite else { return 0 }
        var v = x.truncatingRemainder(dividingBy: span)
        if v < 0 { v += span }
        return v
    }

    /// Hash a bulb index into 0…1. Same SplitMix mix the web port uses.
    public static func hash01(_ index: Int, salt: UInt64) -> Double {
        var rng = SeededRandom(seed: salt &+ UInt64(bitPattern: Int64(index)) &* 0x9E37_79B9_7F4A_7C15)
        return rng.uniform(0...1)
    }
}
