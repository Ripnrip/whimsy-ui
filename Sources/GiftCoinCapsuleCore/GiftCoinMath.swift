import Foundation

/// Pose, trig and the capsule shape. The sine polynomial is the one the web port
/// copies, so a traced angle matches at eight decimals.
public enum GiftCoinMath {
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

    /// How closed the end caps read. 0 is an open mouth. 1 is shut. Overshoot past π/2 eases the lid back open a hair.
    public static func lidWidth(seal: Double) -> Double {
        let twist = max(seal, 0) * halfPi
        return abs(sin(twist)) * GiftCoinTuning.capsuleWidth
    }

    public static func capTwist(seal: Double) -> Double { max(seal, 0) * halfPi }

    /// The glass shape, then the card. `seal` may sit past 1 while the caps overshoot.
    /// Reduce Motion keeps `scaleX` at 1 and crossfades the two drawings.
    public static func pose(seal: Double, flip: Double, reduceMotion: Bool) -> GiftPose {
        let t = reduceMotion ? clamp01(flip) : smoothstep(0.12, 0.88, flip)
        let angle = reduceMotion ? 0 : sin(clamp01(flip) * pi) * GiftCoinTuning.flipAngle
        let scaleX = reduceMotion ? 1 : max(0.12, cos(angle))
        let cardOpacity = reduceMotion ? clamp01(flip) : smoothstep(0.46, 0.66, flip)
        let capsuleOpacity = reduceMotion ? 1 - clamp01(flip) : 1 - smoothstep(0.40, 0.72, flip)
        let width = lerp(GiftCoinTuning.capsuleWidth, GiftCoinTuning.cardWidth, t)
        let height = lerp(GiftCoinTuning.capsuleHeight, GiftCoinTuning.cardHeight, t)
        return GiftPose(
            center: Vec2(
                lerp(GiftCoinTuning.capsuleCenter.x, GiftCoinTuning.cardCenter.x, t),
                lerp(GiftCoinTuning.capsuleCenter.y, GiftCoinTuning.cardCenter.y, t)
            ),
            width: width,
            height: height,
            radius: lerp(GiftCoinTuning.capsuleWidth / 2, GiftCoinTuning.cardRadius, t),
            scaleX: scaleX,
            capsuleOpacity: capsuleOpacity,
            cardOpacity: cardOpacity,
            seal: seal,
            capTwist: capTwist(seal: seal),
            lidWidth: lidWidth(seal: seal)
        )
    }

    /// Coin foreshortening from its tumble. Never thinner than a sliver, so a spinning coin stays visible.
    public static func foreshorten(_ tumble: Double) -> Double {
        max(0.2, abs(cos(tumble)))
    }
}

/// Where the glass or the card is drawn this frame.
public struct GiftPose: Equatable, Sendable {
    public var center: Vec2
    public var width: Double
    public var height: Double
    public var radius: Double
    public var scaleX: Double
    public var capsuleOpacity: Double
    public var cardOpacity: Double
    public var seal: Double
    public var capTwist: Double
    public var lidWidth: Double

    public init(
        center: Vec2,
        width: Double,
        height: Double,
        radius: Double,
        scaleX: Double,
        capsuleOpacity: Double,
        cardOpacity: Double,
        seal: Double,
        capTwist: Double,
        lidWidth: Double
    ) {
        self.center = center
        self.width = width
        self.height = height
        self.radius = radius
        self.scaleX = scaleX
        self.capsuleOpacity = capsuleOpacity
        self.cardOpacity = cardOpacity
        self.seal = seal
        self.capTwist = capTwist
        self.lidWidth = lidWidth
    }

    public var originX: Double { center.x - width / 2 }
    public var originY: Double { center.y - height / 2 }
}

/// One coin, in scene points, ready to draw. `y` grows downward.
public struct GiftCoinDraw: Equatable, Sendable {
    public var id: Int
    public var x: Double
    public var y: Double
    public var vx: Double
    public var vy: Double
    public var rotation: Double
    public var foreshorten: Double
    public var face: Int
    public var value: Int
    public var settled: Bool
    public var slot: Int

    public init(
        id: Int,
        x: Double,
        y: Double,
        vx: Double,
        vy: Double,
        rotation: Double,
        foreshorten: Double,
        face: Int,
        value: Int,
        settled: Bool,
        slot: Int
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.rotation = rotation
        self.foreshorten = foreshorten
        self.face = face
        self.value = value
        self.settled = settled
        self.slot = slot
    }
}

/// One rectangle of the burst. `hue` is 0…4 and picks a palette colour. `life` falls from the tuning life to 0.
public struct GiftConfettiDraw: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var rotation: Double
    public var life: Double
    public var width: Double
    public var height: Double
    public var hue: Double

    public init(x: Double, y: Double, rotation: Double, life: Double, width: Double, height: Double, hue: Double) {
        self.x = x
        self.y = y
        self.rotation = rotation
        self.life = life
        self.width = width
        self.height = height
        self.hue = hue
    }
}
