import Foundation

/// Colour, trig and the theme pose. The sine polynomial is the one the web port
/// copies, so a traced angle matches at eight decimals. Colour mixes go through
/// OKLab; `linearLerp` is the linear-light alternative.
public enum HatchlingMath {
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

    /// Cube root via `pow`, the same call the canvas port makes. OKLab's LMS values stay non-negative.
    public static func cubeRoot(_ x: Double) -> Double {
        guard x.isFinite else { return 0 }
        if x == 0 { return 0 }
        return x < 0 ? -pow(-x, 1.0 / 3.0) : pow(x, 1.0 / 3.0)
    }

    public static func linearize(_ channel: Double) -> Double {
        let c = clamp01(channel)
        if c <= 0.04045 { return c / 12.92 }
        return pow((c + 0.055) / 1.055, 2.4)
    }

    public static func encode(_ channel: Double) -> Double {
        let c = min(max(channel, 0), 1)
        if !c.isFinite { return 0 }
        if c <= 0.0031308 { return 12.92 * c }
        return clamp01(1.055 * pow(c, 1.0 / 2.4) - 0.055)
    }

    public static func oklab(_ color: HatchRGB) -> (l: Double, a: Double, b: Double) {
        let r = linearize(color.red)
        let g = linearize(color.green)
        let b = linearize(color.blue)
        let l = cubeRoot(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cubeRoot(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cubeRoot(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        return (
            0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        )
    }

    public static func fromOklab(l: Double, a: Double, b: Double) -> HatchRGB {
        let l_ = l + 0.3963377774 * a + 0.2158037573 * b
        let m_ = l - 0.1055613458 * a - 0.0638541728 * b
        let s_ = l - 0.0894841775 * a - 1.2914855480 * b
        let ll = l_ * l_ * l_
        let mm = m_ * m_ * m_
        let ss = s_ * s_ * s_
        let r = 4.0767416621 * ll - 3.3077115913 * mm + 0.2309699292 * ss
        let g = -1.2684380046 * ll + 2.6097574011 * mm - 0.3413193965 * ss
        let bLinear = -0.0041960863 * ll - 0.7034186147 * mm + 1.7076147010 * ss
        return HatchRGB(encode(r), encode(g), encode(bLinear))
    }

    /// Mix two sRGB colours in OKLab. `t` is clamped to 0…1.
    public static func oklabLerp(_ from: HatchRGB, _ to: HatchRGB, _ t: Double) -> HatchRGB {
        let t = clamp01(t)
        let a = oklab(from)
        let b = oklab(to)
        return fromOklab(
            l: lerp(a.l, b.l, t),
            a: lerp(a.a, b.a, t),
            b: lerp(a.b, b.b, t)
        )
    }

    /// Mix two sRGB colours in linear light, then encode. `t` is clamped to 0…1.
    public static func linearLerp(_ from: HatchRGB, _ to: HatchRGB, _ t: Double) -> HatchRGB {
        let t = clamp01(t)
        func mix(_ u: Double, _ v: Double) -> Double {
            let lu = linearize(u)
            let lv = linearize(v)
            return encode(lu + (lv - lu) * t)
        }
        return HatchRGB(mix(from.red, to.red), mix(from.green, to.green), mix(from.blue, to.blue))
    }

    public static func rotate(_ point: Vec2, by angle: Double) -> Vec2 {
        let c = cos(angle)
        let s = sin(angle)
        return Vec2(point.x * c - point.y * s, point.x * s + point.y * c)
    }

    /// How shut an eye reads. 0 is open. 1 is closed. Reduce Motion stays open.
    public static func blink(elapsed: Double, phase: Double, reduceMotion: Bool) -> Double {
        if reduceMotion { return 0 }
        let period = HatchlingTuning.blinkPeriod
        guard period > 0 else { return 0 }
        var cycle = (elapsed + phase).truncatingRemainder(dividingBy: period)
        if cycle < 0 { cycle += period }
        let shut = HatchlingTuning.blinkShut
        let closed = HatchlingTuning.blinkClosed
        let open = HatchlingTuning.blinkOpen
        if cycle >= period - shut {
            return clamp01((cycle - (period - shut)) / shut)
        }
        if cycle <= closed { return 1 }
        if cycle <= closed + open { return 1 - clamp01((cycle - closed) / open) }
        return 0
    }

    public static func wing(elapsed: Double, reduceMotion: Bool) -> Double {
        if reduceMotion { return 0 }
        return sin(elapsed * HatchlingTuning.wingOmega) * HatchlingTuning.wingAmplitude
    }

    /// Area-preserving scales from the squash spring. Rest is (1, 1).
    public static func scales(squash: Double) -> (x: Double, y: Double) {
        let y = clamp(1 + squash * HatchlingTuning.squashGain, HatchlingTuning.scaleMin, HatchlingTuning.scaleMax)
        let x = clamp(1 / y, HatchlingTuning.scaleMin, HatchlingTuning.scaleMax)
        return (x, y)
    }

    public static func wordOpacity(wipe: Double, incoming: Bool, reduceMotion: Bool) -> Double {
        let t = clamp01(wipe)
        let faded = reduceMotion
            ? t
            : smoothstep(HatchlingTuning.wordFadeStart, HatchlingTuning.wordFadeEnd, t)
        return incoming ? faded : 1 - faded
    }

    public static func wordOffset(wipe: Double, incoming: Bool, reduceMotion: Bool) -> Double {
        if reduceMotion { return 0 }
        let eased = smoothstep(0, 1, clamp01(wipe))
        let travel = HatchlingTuning.wordTravel
        return incoming ? (1 - eased) * travel : -eased * travel
    }
}

/// Where one floating piece sits before parallax and bob.
struct HatchPiece: Equatable, Sendable {
    var rest: Vec2
    var depth: Double
    var rotation: Double
    var size: Double
    var phase: Double
    var kind: Int

    static func ring(seed: UInt64) -> (phase: Double, pieces: [HatchPiece]) {
        var rng = SeededRandom(seed: seed == 0 ? 1 : seed)
        let phase = rng.uniform(0...HatchlingTuning.blinkPeriod)
        var pieces: [HatchPiece] = []
        for index in 0..<(HatchlingTuning.shardCount + HatchlingTuning.gemCount) {
            let gem = index >= HatchlingTuning.shardCount
            let angle = rng.uniform(0...HatchlingMath.twoPi)
            let radius = gem
                ? rng.uniform(HatchlingTuning.gemOrbitMin...HatchlingTuning.gemOrbitMax)
                : rng.uniform(HatchlingTuning.shardOrbitMin...HatchlingTuning.shardOrbitMax)
            var point = Vec2(
                HatchlingTuning.eggCenter.x + HatchlingMath.cos(angle) * radius,
                HatchlingTuning.eggCenter.y + HatchlingMath.sin(angle) * radius * 0.58
            )
            point.x = HatchlingMath.clamp(point.x, 32, HatchlingTuning.sceneWidth - 32)
            point.y = HatchlingMath.clamp(point.y, HatchlingTuning.pieceMinY, HatchlingTuning.pieceMaxY)
            let away = Vec2(point.x - HatchlingTuning.creatureCenter.x, point.y - HatchlingTuning.creatureCenter.y)
            let distance = HatchlingMath.hypot(away.x, away.y)
            if distance < HatchlingTuning.pushRadius {
                let nx = distance > 1e-6 ? away.x / distance : 1
                let ny = distance > 1e-6 ? away.y / distance : 0
                point = Vec2(
                    HatchlingTuning.creatureCenter.x + nx * HatchlingTuning.pushDistance,
                    HatchlingTuning.creatureCenter.y + ny * HatchlingTuning.pushDistance
                )
                point.x = HatchlingMath.clamp(point.x, 32, HatchlingTuning.sceneWidth - 32)
                point.y = HatchlingMath.clamp(point.y, HatchlingTuning.pieceMinY, HatchlingTuning.pieceMaxY)
            }
            pieces.append(HatchPiece(
                rest: point,
                depth: rng.uniform(0.28...1),
                rotation: rng.uniform(-0.9...0.9),
                size: gem
                    ? rng.uniform(HatchlingTuning.gemSizeMin...HatchlingTuning.gemSizeMax)
                    : rng.uniform(HatchlingTuning.shardSizeMin...HatchlingTuning.shardSizeMax),
                phase: rng.uniform(0...HatchlingMath.twoPi),
                kind: gem ? 1 : 0
            ))
        }
        return (phase, pieces)
    }
}

/// One shell chip, in scene points, after bob and parallax.
public struct HatchShardDraw: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var rotation: Double
    public var size: Double
    public var depth: Double
    public var color: HatchRGB

    public init(x: Double, y: Double, rotation: Double, size: Double, depth: Double, color: HatchRGB) {
        self.x = x
        self.y = y
        self.rotation = rotation
        self.size = size
        self.depth = depth
        self.color = color
    }
}

/// One gem. `crossfade` draws both shapes. Otherwise `shape` is the one on screen.
public struct HatchGemDraw: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var rotation: Double
    public var size: Double
    public var depth: Double
    public var shape: Int
    public var outgoingShape: Int
    public var incomingShape: Int
    public var scale: Double
    public var outgoingOpacity: Double
    public var incomingOpacity: Double
    public var tint: HatchRGB
    public var crossfade: Bool

    public init(
        x: Double,
        y: Double,
        rotation: Double,
        size: Double,
        depth: Double,
        shape: Int,
        outgoingShape: Int,
        incomingShape: Int,
        scale: Double,
        outgoingOpacity: Double,
        incomingOpacity: Double,
        tint: HatchRGB,
        crossfade: Bool
    ) {
        self.x = x
        self.y = y
        self.rotation = rotation
        self.size = size
        self.depth = depth
        self.shape = shape
        self.outgoingShape = outgoingShape
        self.incomingShape = incomingShape
        self.scale = scale
        self.outgoingOpacity = outgoingOpacity
        self.incomingOpacity = incomingOpacity
        self.tint = tint
        self.crossfade = crossfade
    }
}

/// The giant theme word. Two of these slide, or crossfade under Reduce Motion.
public struct HatchWordDraw: Equatable, Sendable {
    public var text: String
    public var center: Vec2
    public var opacity: Double
    public var color: HatchRGB

    public init(text: String, center: Vec2, opacity: Double, color: HatchRGB) {
        self.text = text
        self.center = center
        self.opacity = opacity
        self.color = color
    }
}

/// The baby, ready to draw. Scales are the squash and stretch.
public struct HatchCreaturePose: Equatable, Sendable {
    public var center: Vec2
    public var scaleX: Double
    public var scaleY: Double
    public var body: HatchRGB
    public var belly: HatchRGB
    public var accent: HatchRGB
    public var blink: Double
    public var wing: Double

    public init(center: Vec2, scaleX: Double, scaleY: Double, body: HatchRGB, belly: HatchRGB, accent: HatchRGB, blink: Double, wing: Double) {
        self.center = center
        self.scaleX = scaleX
        self.scaleY = scaleY
        self.body = body
        self.belly = belly
        self.accent = accent
        self.blink = blink
        self.wing = wing
    }
}

/// The cracked egg. `crack` is in scene points. `highlight` is the sheen offset.
public struct HatchEggPose: Equatable, Sendable {
    public var center: Vec2
    public var shell: HatchRGB
    public var shade: HatchRGB
    public var crack: [Vec2]
    public var highlight: Vec2

    public init(center: Vec2, shell: HatchRGB, shade: HatchRGB, crack: [Vec2], highlight: Vec2) {
        self.center = center
        self.shell = shell
        self.shade = shade
        self.crack = crack
        self.highlight = highlight
    }
}

/// One tab in the row.
public struct HatchTabDraw: Equatable, Sendable {
    public var index: Int
    public var name: String
    public var rect: HatchRect
    public var selected: Bool
    public var accent: HatchRGB

    public init(index: Int, name: String, rect: HatchRect, selected: Bool, accent: HatchRGB) {
        self.index = index
        self.name = name
        self.rect = rect
        self.selected = selected
        self.accent = accent
    }
}

/// Everything the view and the canvas port draw for one instant.
public struct HatchlingFrame: Equatable, Sendable {
    public var backgroundFrom: HatchRGB
    public var backgroundTo: HatchRGB
    public var backgroundMix: HatchRGB
    public var wipe: Double
    public var wipes: Bool
    public var words: [HatchWordDraw]
    public var creature: HatchCreaturePose
    public var egg: HatchEggPose
    public var shards: [HatchShardDraw]
    public var gems: [HatchGemDraw]
    public var tabs: [HatchTabDraw]
    public var tilt: Vec2

    public init(
        backgroundFrom: HatchRGB,
        backgroundTo: HatchRGB,
        backgroundMix: HatchRGB,
        wipe: Double,
        wipes: Bool,
        words: [HatchWordDraw],
        creature: HatchCreaturePose,
        egg: HatchEggPose,
        shards: [HatchShardDraw],
        gems: [HatchGemDraw],
        tabs: [HatchTabDraw],
        tilt: Vec2
    ) {
        self.backgroundFrom = backgroundFrom
        self.backgroundTo = backgroundTo
        self.backgroundMix = backgroundMix
        self.wipe = wipe
        self.wipes = wipes
        self.words = words
        self.creature = creature
        self.egg = egg
        self.shards = shards
        self.gems = gems
        self.tabs = tabs
        self.tilt = tilt
    }
}
