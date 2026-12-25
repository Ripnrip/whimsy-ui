import Foundation

/// Trig, clamps and projections shared with `webports/popupcard-core.mjs`.
/// The sine and arctangent are the same polynomials the other cores use, so a
/// golden trace matches at eight decimals.
public enum PopUpCardMath {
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

    public static func tan(_ x: Double) -> Double {
        let c = cos(x)
        if abs(c) < 1e-15 { return c >= 0 ? 1e15 : -1e15 }
        return sin(x) / c
    }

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

    public static func atan2(_ y: Double, _ x: Double) -> Double {
        if !y.isFinite || !x.isFinite { return 0 }
        if x > 0 { return atan(y / x) }
        if x < 0 {
            let base = atan(y / x)
            return y >= 0 ? base + pi : base - pi
        }
        if y > 0 { return halfPi }
        if y < 0 { return -halfPi }
        return 0
    }

    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }

    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    public static func hypot(_ x: Double, _ y: Double) -> Double { (x * x + y * y).squareRoot() }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let span = edge1 - edge0
        let t = span == 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span)
        return t * t * (3 - 2 * t)
    }
}

/// A point in card space. Spine is the y axis, the back page is z = 0 and x ≥ 0,
/// and +z rises out of the back page.
public struct PopUpVec3: Equatable, Sendable, Codable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public static let zero = PopUpVec3(0, 0, 0)

    public static func + (a: PopUpVec3, b: PopUpVec3) -> PopUpVec3 {
        PopUpVec3(a.x + b.x, a.y + b.y, a.z + b.z)
    }

    public static func - (a: PopUpVec3, b: PopUpVec3) -> PopUpVec3 {
        PopUpVec3(a.x - b.x, a.y - b.y, a.z - b.z)
    }

    public static func * (a: PopUpVec3, s: Double) -> PopUpVec3 {
        PopUpVec3(a.x * s, a.y * s, a.z * s)
    }

    public var length: Double { (x * x + y * y + z * z).squareRoot() }

    public func dot(_ other: PopUpVec3) -> Double { x * other.x + y * other.y + z * other.z }

    public func cross(_ other: PopUpVec3) -> PopUpVec3 {
        PopUpVec3(
            y * other.z - z * other.y,
            z * other.x - x * other.z,
            x * other.y - y * other.x
        )
    }
}
