import Foundation

/// Trig and blending shared with `webports/loaderkit-core.mjs`.
/// The sine polynomial is the one the web port copies, so a traced angle matches at eight decimals.
public enum MonolineMath {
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

    /// Fractional part in `[0, 1)`. Non-finite input is 0, so a bad clock still draws a pose.
    public static func fract(_ x: Double) -> Double {
        guard x.isFinite else { return 0 }
        return x - x.rounded(.down)
    }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let span = edge1 - edge0
        let t = span == 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span)
        return t * t * (3 - 2 * t)
    }
}

/// A colour the canvas port can copy without SwiftUI.
public struct MonolineRGB: Equatable, Sendable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    public static func lerp(_ a: MonolineRGB, _ b: MonolineRGB, _ t: Double) -> MonolineRGB {
        MonolineRGB(
            r: MonolineMath.lerp(a.r, b.r, t),
            g: MonolineMath.lerp(a.g, b.g, t),
            b: MonolineMath.lerp(a.b, b.b, t)
        )
    }
}
