import Foundation

/// Trig shared with `webports/halokit-core.mjs`.
/// The sine and arctangent polynomials are the ones the canvas port copies.
public enum HaloMath {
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

    /// atan(x). Three half-angle reductions, then the odd Taylor series through x²³.
    public static func atan(_ x: Double) -> Double {
        guard x.isFinite else {
            if x > 0 { return halfPi }
            if x < 0 { return -halfPi }
            return 0
        }
        let negative = x < 0
        var z = abs(x)
        var complement = false
        if z > 1 {
            z = 1 / z
            complement = true
        }
        for _ in 0..<3 {
            let denom = 1 + (1 + z * z).squareRoot()
            z /= denom
        }
        let z2 = z * z
        var p = -1.0 / 23.0
        p = 1.0 / 21.0 + z2 * p
        p = -1.0 / 19.0 + z2 * p
        p = 1.0 / 17.0 + z2 * p
        p = -1.0 / 15.0 + z2 * p
        p = 1.0 / 13.0 + z2 * p
        p = -1.0 / 11.0 + z2 * p
        p = 1.0 / 9.0 + z2 * p
        p = -1.0 / 7.0 + z2 * p
        p = 1.0 / 5.0 + z2 * p
        p = -1.0 / 3.0 + z2 * p
        p = 1 + z2 * p
        var angle = z * p * 8
        if complement { angle = halfPi - angle }
        return negative ? -angle : angle
    }

    /// atan2(y, x) in y-down space: 0 is east, positive is clockwise.
    public static func atan2(_ y: Double, _ x: Double) -> Double {
        guard x.isFinite, y.isFinite else { return 0 }
        if x == 0 && y == 0 { return 0 }
        if x > 0 { return atan(y / x) }
        if x < 0 && y >= 0 { return atan(y / x) + pi }
        if x < 0 && y < 0 { return atan(y / x) - pi }
        return y > 0 ? halfPi : -halfPi
    }

    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        let a = min(lo, hi)
        let b = max(lo, hi)
        guard x.isFinite else { return a }
        return min(max(x, a), b)
    }

    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    /// Fractional part in `[0, 1)`. Non-finite input is 0.
    public static func fract(_ x: Double) -> Double {
        guard x.isFinite else { return 0 }
        return x - x.rounded(.down)
    }

    /// Angle into `[0, 2π)`.
    public static func wrap(_ angle: Double) -> Double {
        fract(angle * invTwoPi) * twoPi
    }

    /// Angle into `(-π, π]`.
    public static func wrapSigned(_ angle: Double) -> Double {
        let w = wrap(angle)
        return w > pi ? w - twoPi : w
    }

    /// Unit easing on `[0, 1]`. Each curve is 0 at 0 and 1 at 1, and `unit(1 - x) == 1 - unit(x)`,
    /// so a reversed revolution is the mirror of the forward one.
    public static func unit(_ curve: HaloCurve, _ x: Double) -> Double {
        let t = clamp01(x)
        switch curve {
        case .linear:
            return t
        case .easeInOut:
            return 0.5 - 0.5 * cos(pi * t)
        case .pulse:
            return t * t * (3 - 2 * t)
        case .spring:
            let wobble = sin(4 * pi * (t - 0.5)) * 0.08 * sin(pi * t)
            return t + wobble
        }
    }

    /// Breathing weight in `[0.55, 1]`. It is 0.55 at whole turns and 1 halfway through.
    public static func breath(_ turns: Double) -> Double {
        let frac = fract(turns)
        return 0.55 + 0.45 * (0.5 - 0.5 * cos(twoPi * frac))
    }
}

/// A colour the canvas port can copy without SwiftUI.
public struct HaloRGB: Equatable, Sendable, Codable, Hashable {
    public var r: Double
    public var g: Double
    public var b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    public static func lerp(_ a: HaloRGB, _ b: HaloRGB, _ t: Double) -> HaloRGB {
        HaloRGB(
            r: HaloMath.lerp(a.r, b.r, t),
            g: HaloMath.lerp(a.g, b.g, t),
            b: HaloMath.lerp(a.b, b.b, t)
        )
    }

    public var hex: String {
        func byte(_ c: Double) -> Int {
            Int((HaloMath.clamp01(c) * 255).rounded(.toNearestOrAwayFromZero))
        }
        return String(format: "#%02X%02X%02X", byte(r), byte(g), byte(b))
    }
}
