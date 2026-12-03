import Foundation

/// Sixteen monoline loops. `MonolineLoader.Style` in the SwiftUI layer is this enum.
public enum MonolineStyle: String, CaseIterable, Sendable, Equatable, Hashable {
    case cradle
    case orbit
    case polygon
    case equalizer
    case pendulum
    case star
    case cube
    case chase
    case helix
    case radar
    case comet
    case bounce
    case hourglass
    case breath
    case figure
    case spiral

    /// VoiceOver value for a single loader. The label stays "Loading".
    public var spokenName: String {
        switch self {
        case .cradle: "Newton's cradle"
        case .orbit: "Orbiting dot"
        case .polygon: "Morphing polygon"
        case .equalizer: "Equalizer"
        case .pendulum: "Pendulum"
        case .star: "Spinning star"
        case .cube: "Wireframe cube"
        case .chase: "Chasing dots"
        case .helix: "DNA helix"
        case .radar: "Radar ping"
        case .comet: "Comet"
        case .bounce: "Bouncing dots"
        case .hourglass: "Hourglass"
        case .breath: "Breathing ring"
        case .figure: "Figure eight"
        case .spiral: "Spiral"
        }
    }
}

/// A hairline path in unit space. The cell maps `-1...1` onto its side.
public struct MonolineStroke: Equatable, Sendable {
    public var points: [Vec2]
    public var closed: Bool
    /// 0...1. Radar rings fade with this. 1 is a solid hairline.
    public var weight: Double

    public init(points: [Vec2], closed: Bool = false, weight: Double = 1) {
        self.points = points
        self.closed = closed
        self.weight = weight
    }
}

/// A round dot in the same unit space.
public struct MonolineDot: Equatable, Sendable {
    public var center: Vec2
    /// Radius in unit space, where 1 is half the cell.
    public var radius: Double
    public var weight: Double
    /// 0...1. The lead element mixes toward coral even before the wave arrives.
    public var emphasis: Double

    public init(center: Vec2, radius: Double, weight: Double = 1, emphasis: Double = 0) {
        self.center = center
        self.radius = radius
        self.weight = weight
        self.emphasis = emphasis
    }
}

/// One pose of a loader. `geometry(t)` returns this.
public struct MonolineMark: Equatable, Sendable {
    public var strokes: [MonolineStroke]
    public var dots: [MonolineDot]
    /// 1 while the loop is moving. Reduce Motion pulses this and holds the strokes still.
    public var opacity: Double

    public init(strokes: [MonolineStroke], dots: [MonolineDot], opacity: Double) {
        self.strokes = strokes
        self.dots = dots
        self.opacity = opacity
    }
}

/// One cell of the 6×9 showcase.
public struct MonolineCell: Equatable, Sendable {
    public var column: Int
    public var row: Int
    public var index: Int
    public var style: MonolineStyle
    /// Top-left of the cell, in scene points.
    public var origin: Vec2
    public var side: Double
    /// 0...1 coral amount. 0 under Reduce Motion, so the glow does not travel.
    public var wave: Double
    public var mark: MonolineMark

    public init(column: Int, row: Int, index: Int, style: MonolineStyle, origin: Vec2, side: Double, wave: Double, mark: MonolineMark) {
        self.column = column
        self.row = row
        self.index = index
        self.style = style
        self.origin = origin
        self.side = side
        self.wave = wave
        self.mark = mark
    }
}

/// Deterministic strokes for every style, the diagonal wave, and the seeded grid.
public enum MonolineGeometry {
    /// Pose at time `t` seconds. The same `t + period` returns the same strokes.
    /// Reduce Motion returns the rest pose (`t` ignored for the points) and a slow opacity pulse.
    public static func geometry(style: MonolineStyle, t: Double, reduceMotion: Bool = false) -> MonolineMark {
        let period = MonolineTuning.period(of: style)
        let clock = t.isFinite ? t : 0
        let u = reduceMotion ? 0 : MonolineMath.fract(clock / period)
        var mark = shape(style, u: u)
        mark.opacity = reduceMotion ? pulse(clock) : 1
        return mark
    }

    /// Opacity under Reduce Motion. Peaks at 1 and rests at 0.45. Motion drawing ignores this and stays at 1.
    public static func pulse(_ t: Double) -> Double {
        let u = t.isFinite ? MonolineMath.fract(t / MonolineTuning.pulsePeriod) : 0
        let raised = 0.5 + 0.5 * MonolineMath.sin(MonolineMath.twoPi * u)
        return 0.45 + 0.55 * raised
    }

    /// Crest of the diagonal glow, 0...1. `(0, 0)` peaks at `t = 0`, and the crest walks toward `(5, 8)`.
    public static func wave(column: Int, row: Int, time: Double) -> Double {
        guard time.isFinite else { return 0 }
        let steps = Double(MonolineTuning.columns + MonolineTuning.rows - 1)
        let diag = Double(column + row) / steps
        let travel = MonolineMath.fract(time / MonolineTuning.wavePeriod)
        var delta = MonolineMath.fract(travel - diag)
        if delta > 0.5 { delta -= 1 }
        let distance = abs(delta)
        if distance >= MonolineTuning.waveWidth { return 0 }
        let u = 1 - distance / MonolineTuning.waveWidth
        return u * u * (3 - 2 * u)
    }

    /// Warm white, pushed toward coral as the wave passes.
    public static func strokeColor(wave: Double) -> MonolineRGB {
        MonolineRGB.lerp(MonolineTuning.warm, MonolineTuning.coral, MonolineMath.clamp01(wave))
    }

    /// Peach halo that warms toward coral at the crest.
    public static func bloomColor(wave: Double) -> MonolineRGB {
        let w = MonolineMath.clamp01(wave)
        return MonolineRGB.lerp(MonolineTuning.peach, MonolineTuning.coral, w * 0.65)
    }

    /// The halo is quiet off the crest and full as the cell lights.
    public static func bloomOpacity(wave: Double) -> Double {
        let w = MonolineMath.clamp01(wave)
        return w * w * 0.78
    }

    /// Fraction of that cell's period, from `seed`. The same seed replays the same offsets.
    public static func phaseOffset(index: Int, seed: UInt64) -> Double {
        let mixed = seed &+ UInt64(index) &* 0x9E37_79B9_7F4A_7C15
        var rng = SeededRandom(seed: mixed)
        return rng.uniform(0...1)
    }

    /// 54 cells, row-major. Styles cycle through `styles`, or through every style when that list is empty.
    /// Reduce Motion freezes each cell on its seeded pose and shares one opacity pulse. The wave is then 0.
    public static func cells(
        time: Double,
        seed: UInt64 = MonolineTuning.defaultSeed,
        reduceMotion: Bool = false,
        styles: [MonolineStyle] = []
    ) -> [MonolineCell] {
        let palette = styles.isEmpty ? Array(MonolineStyle.allCases) : styles
        let clock = time.isFinite ? time : 0
        var out: [MonolineCell] = []
        out.reserveCapacity(MonolineTuning.columns * MonolineTuning.rows)
        for row in 0..<MonolineTuning.rows {
            for column in 0..<MonolineTuning.columns {
                let index = row * MonolineTuning.columns + column
                let style = palette[index % palette.count]
                let offset = phaseOffset(index: index, seed: seed)
                let period = MonolineTuning.period(of: style)
                let sample = reduceMotion ? offset * period : clock + offset * period
                var mark = geometry(style: style, t: sample, reduceMotion: false)
                if reduceMotion { mark.opacity = pulse(clock) }
                let glow = reduceMotion ? 0 : wave(column: column, row: row, time: clock)
                let origin = Vec2(
                    MonolineTuning.gridOriginX + Double(column) * (MonolineTuning.cell + MonolineTuning.gap),
                    MonolineTuning.gridOriginY + Double(row) * (MonolineTuning.cell + MonolineTuning.gap)
                )
                out.append(MonolineCell(
                    column: column,
                    row: row,
                    index: index,
                    style: style,
                    origin: origin,
                    side: MonolineTuning.cell,
                    wave: glow,
                    mark: mark
                ))
            }
        }
        return out
    }

    // MARK: - Shapes

    private static func shape(_ style: MonolineStyle, u: Double) -> MonolineMark {
        switch style {
        case .cradle: cradle(u)
        case .orbit: orbit(u)
        case .polygon: polygon(u)
        case .equalizer: equalizer(u)
        case .pendulum: pendulum(u)
        case .star: star(u)
        case .cube: cube(u)
        case .chase: chase(u)
        case .helix: helix(u)
        case .radar: radar(u)
        case .comet: comet(u)
        case .bounce: bounce(u)
        case .hourglass: hourglass(u)
        case .breath: breath(u)
        case .figure: figure(u)
        case .spiral: spiral(u)
        }
    }

    /// Five beads. The left one lifts in the first half, the right one in the second. The middle three hang.
    private static func cradle(_ u: Double) -> MonolineMark {
        let count = 5
        let span = 1.04
        let topY = -0.58
        let length = 0.64
        let amp = 0.42
        let left = u < 0.5 ? -amp * MonolineMath.sin(u * MonolineMath.twoPi) : 0
        let right = u >= 0.5 ? amp * MonolineMath.sin((u - 0.5) * MonolineMath.twoPi) : 0
        var strokes = [stroke([Vec2(-0.64, topY), Vec2(0.64, topY)], weight: 0.85)]
        var dots: [MonolineDot] = []
        for i in 0..<count {
            let pivotX = -span / 2 + span * Double(i) / Double(count - 1)
            let angle = i == 0 ? left : (i == count - 1 ? right : 0)
            let bob = Vec2(
                pivotX + MonolineMath.sin(angle) * length,
                topY + MonolineMath.cos(angle) * length
            )
            strokes.append(stroke([Vec2(pivotX, topY), bob], weight: 0.9))
            let moving = i == 0 || i == count - 1
            dots.append(MonolineDot(
                center: bob,
                radius: 0.075,
                weight: 1,
                emphasis: moving ? min(1, abs(angle) / amp) : 0
            ))
        }
        return mark(strokes, dots)
    }

    /// A ring and one dot travelling it, starting at the top.
    private static func orbit(_ u: Double) -> MonolineMark {
        let radius = 0.62
        let angle = -MonolineMath.halfPi + MonolineMath.twoPi * u
        let head = polar(angle, radius)
        return mark(
            [stroke(circle(radius, segments: 28), closed: true, weight: 0.55)],
            [MonolineDot(center: head, radius: 0.078, emphasis: 1)]
        )
    }

    /// Triangle, square, pentagon, hexagon, then back. The radius at each sample blends the two polygons.
    private static func polygon(_ u: Double) -> MonolineMark {
        let sides = [3, 4, 5, 6]
        let scaled = u * 4
        let index = min(Int(scaled.rounded(.down)), 3)
        let local = scaled - Double(index)
        let eased = local * local * (3 - 2 * local)
        let from = sides[index]
        let to = sides[(index + 1) % sides.count]
        let samples = 36
        let points = (0..<samples).map { i -> Vec2 in
            let theta = -MonolineMath.halfPi + MonolineMath.twoPi * Double(i) / Double(samples)
            let radius = MonolineMath.lerp(polyRadius(from, theta), polyRadius(to, theta), eased) * 0.70
            return polar(theta, radius)
        }
        return mark([stroke(points, closed: true)], [])
    }

    /// Five hairlines. Integer harmonics so they share one period.
    private static func equalizer(_ u: Double) -> MonolineMark {
        let xs = [-0.64, -0.32, 0.0, 0.32, 0.64]
        let harmonics = [1.0, 2.0, 3.0, 2.0, 1.0]
        let phases = [0.0, 0.9, 1.7, 2.4, 0.4]
        let base = 0.58
        var strokes: [MonolineStroke] = []
        for i in 0..<xs.count {
            let raised = 0.5 + 0.5 * MonolineMath.sin(MonolineMath.twoPi * harmonics[i] * u + phases[i])
            let height = 0.16 + 0.78 * raised
            strokes.append(stroke([Vec2(xs[i], base), Vec2(xs[i], base - height)]))
        }
        return mark(strokes, [])
    }

    /// A rod and a bob. The angle is one sine, so the return matches the outward swing.
    private static func pendulum(_ u: Double) -> MonolineMark {
        let pivot = Vec2(0, -0.66)
        let length = 0.86
        let angle = 0.48 * MonolineMath.sin(MonolineMath.twoPi * u)
        let bob = Vec2(
            pivot.x + MonolineMath.sin(angle) * length,
            pivot.y + MonolineMath.cos(angle) * length
        )
        return mark(
            [stroke([pivot, bob])],
            [MonolineDot(center: bob, radius: 0.08, emphasis: 1)]
        )
    }

    /// A five-point star turning once per period.
    private static func star(_ u: Double) -> MonolineMark {
        let rotation = MonolineMath.twoPi * u
        let points = (0..<10).map { i -> Vec2 in
            let radius = i % 2 == 0 ? 0.70 : 0.30
            let angle = -MonolineMath.halfPi + rotation + Double(i) * (MonolineMath.pi / 5)
            return polar(angle, radius)
        }
        return mark([stroke(points, closed: true)], [])
    }

    /// A wireframe cube yawing once per period, with a fixed tilt so the top face reads.
    private static func cube(_ u: Double) -> MonolineMark {
        let half = 0.40
        let yaw = MonolineMath.twoPi * u
        let tilt = 0.62
        let corners: [(Double, Double, Double)] = [
            (-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
            (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1),
        ]
        let projected = corners.map { corner -> Vec2 in
            let x0 = corner.0 * half
            let y0 = corner.1 * half
            let z0 = corner.2 * half
            let c = MonolineMath.cos(yaw)
            let s = MonolineMath.sin(yaw)
            let x = x0 * c - z0 * s
            let z = x0 * s + z0 * c
            let y = y0 * MonolineMath.cos(tilt) - z * MonolineMath.sin(tilt)
            return Vec2(x * 1.15, y * 1.15)
        }
        let edges = [
            (0, 1), (1, 2), (2, 3), (3, 0),
            (4, 5), (5, 6), (6, 7), (7, 4),
            (0, 4), (1, 5), (2, 6), (3, 7),
        ]
        let strokes = edges.map { edge in
            stroke([projected[edge.0], projected[edge.1]])
        }
        return mark(strokes, [])
    }

    /// Eight dots on a ring. A bright head runs around them and the two behind it fade.
    private static func chase(_ u: Double) -> MonolineMark {
        let count = 8
        let radius = 0.58
        let head = u * Double(count)
        var dots: [MonolineDot] = []
        for i in 0..<count {
            // Steps around the ring, not the fractional part. Integer indices share a fraction, so that version lit every dot at once.
            var behind = head - Double(i)
            let n = Double(count)
            behind -= (behind / n).rounded(.down) * n
            if behind > n / 2 { behind = n - behind }
            let closeness = max(0, 1 - behind / 2.4)
            let weight = 0.28 + 0.72 * closeness
            let angle = -MonolineMath.halfPi + MonolineMath.twoPi * Double(i) / Double(count)
            dots.append(MonolineDot(
                center: polar(angle, radius),
                radius: 0.040 + 0.042 * closeness,
                weight: weight,
                emphasis: closeness
            ))
        }
        return mark(
            [stroke(circle(radius, segments: 28), closed: true, weight: 0.28)],
            dots
        )
    }

    /// Two sine strands and the rungs between them. One cycle of `u` advances the twist by a full turn.
    private static func helix(_ u: Double) -> MonolineMark {
        let count = 11
        var a: [Vec2] = []
        var b: [Vec2] = []
        var dots: [MonolineDot] = []
        var rungs: [MonolineStroke] = []
        for i in 0..<count {
            let f = Double(i) / Double(count - 1)
            let x = MonolineMath.lerp(-0.70, 0.70, f)
            let theta = MonolineMath.twoPi * (f * 1.5 + u)
            let y1 = MonolineMath.sin(theta) * 0.40
            let y2 = MonolineMath.sin(theta + MonolineMath.pi) * 0.40
            let p1 = Vec2(x, y1)
            let p2 = Vec2(x, y2)
            a.append(p1)
            b.append(p2)
            dots.append(MonolineDot(center: p1, radius: 0.048, emphasis: i == count / 2 ? 1 : 0))
            dots.append(MonolineDot(center: p2, radius: 0.048))
            rungs.append(stroke([p1, p2], weight: 0.32))
        }
        return mark([stroke(a), stroke(b)] + rungs, dots)
    }

    /// Three rings born at the centre and a sweep. A ring that has lived out its life is invisible, then restarts.
    private static func radar(_ u: Double) -> MonolineMark {
        var strokes: [MonolineStroke] = []
        for i in 0..<3 {
            let life = MonolineMath.fract(u + Double(i) / 3)
            let radius = 0.12 + 0.62 * life
            strokes.append(stroke(circle(radius, segments: 28), closed: true, weight: 1 - life))
        }
        let angle = -MonolineMath.halfPi + MonolineMath.twoPi * u
        let tip = polar(angle, 0.70)
        strokes.append(stroke([.zero, tip], weight: 0.9))
        return mark(strokes, [MonolineDot(center: tip, radius: 0.055, emphasis: 1), MonolineDot(center: .zero, radius: 0.035, weight: 0.7)])
    }

    /// A short arc with a bright head and a fading tail.
    private static func comet(_ u: Double) -> MonolineMark {
        let headAngle = -MonolineMath.halfPi + MonolineMath.twoPi * u
        let tail = 1.15
        let count = 12
        let radius = 0.60
        var points: [Vec2] = []
        var dots: [MonolineDot] = []
        for i in 0..<count {
            let f = Double(i) / Double(count - 1)
            let point = polar(headAngle - f * tail, radius)
            points.append(point)
            let fade = 1 - f
            dots.append(MonolineDot(
                center: point,
                radius: 0.030 + 0.048 * fade,
                weight: 0.15 + 0.85 * fade,
                emphasis: i == 0 ? 1 : 0
            ))
        }
        return mark(
            [stroke(circle(radius, segments: 28), closed: true, weight: 0.22), stroke(points, weight: 0.8)],
            dots
        )
    }

    /// Two dots on a floor, half a period apart, so one is up while the other meets the line.
    private static func bounce(_ u: Double) -> MonolineMark {
        let floorY = 0.60
        let height = 0.92
        func bob(_ phase: Double) -> Double {
            let s = abs(MonolineMath.sin(MonolineMath.pi * (u + phase)))
            return floorY - height * s
        }
        let left = Vec2(-0.30, bob(0))
        let right = Vec2(0.30, bob(0.5))
        return mark(
            [stroke([Vec2(-0.62, floorY), Vec2(0.62, floorY)], weight: 0.7)],
            [
                MonolineDot(center: left, radius: 0.072, emphasis: 1),
                MonolineDot(center: right, radius: 0.072, emphasis: 1),
            ]
        )
    }

    /// The glass is still. Sand dots fall through a waist, and a short line there twists once per period.
    private static func hourglass(_ u: Double) -> MonolineMark {
        let outline = [
            stroke([Vec2(-0.46, -0.66), Vec2(0.46, -0.66)], weight: 0.85),
            stroke([Vec2(-0.46, -0.66), Vec2(-0.045, 0), Vec2(-0.46, 0.66)]),
            stroke([Vec2(0.46, -0.66), Vec2(0.045, 0), Vec2(0.46, 0.66)]),
            stroke([Vec2(-0.46, 0.66), Vec2(0.46, 0.66)], weight: 0.85),
        ]
        let twist = MonolineMath.twoPi * u
        let arm = Vec2(MonolineMath.cos(twist) * 0.26, MonolineMath.sin(twist) * 0.07)
        var strokes = outline
        strokes.append(stroke([Vec2(-arm.x, -arm.y), Vec2(arm.x, arm.y)], weight: 0.95))
        var dots: [MonolineDot] = []
        let count = 8
        for i in 0..<count {
            let p = MonolineMath.fract(u + Double(i) / Double(count))
            let y = MonolineMath.lerp(-0.50, 0.50, p)
            let pinch = 1 - abs(p * 2 - 1)
            let width = MonolineMath.lerp(0.30, 0.035, pinch)
            let x = MonolineMath.sin(twist + Double(i) * 0.85) * width
            dots.append(MonolineDot(center: Vec2(x, y), radius: 0.040, weight: 0.55 + 0.45 * (1 - pinch), emphasis: i == 0 ? 1 : 0))
        }
        return mark(strokes, dots)
    }

    /// A ring whose radius breathes. The centre dot stays put.
    private static func breath(_ u: Double) -> MonolineMark {
        let raised = 0.5 + 0.5 * MonolineMath.sin(MonolineMath.twoPi * u)
        let radius = 0.36 + 0.28 * raised
        return mark(
            [stroke(circle(radius, segments: 32), closed: true)],
            [MonolineDot(center: .zero, radius: 0.045, weight: 0.85)]
        )
    }

    /// A fixed lemniscate. The dot walks it.
    private static func figure(_ u: Double) -> MonolineMark {
        let samples = 40
        let curve = (0..<samples).map { i -> Vec2 in
            let theta = MonolineMath.twoPi * Double(i) / Double(samples)
            return lemniscate(theta)
        }
        let theta = MonolineMath.twoPi * u
        return mark(
            [stroke(curve, closed: true, weight: 0.55)],
            [MonolineDot(center: lemniscate(theta), radius: 0.07, emphasis: 1)]
        )
    }

    /// Two turns of an Archimedean spiral, rotating once per period, with a head at the outside.
    private static func spiral(_ u: Double) -> MonolineMark {
        let count = 42
        let spin = MonolineMath.twoPi * u
        var points: [Vec2] = []
        for i in 0..<count {
            let f = Double(i) / Double(count - 1)
            let angle = f * 2 * MonolineMath.twoPi + spin
            let radius = 0.08 + 0.62 * f
            points.append(polar(angle, radius))
        }
        return mark(
            [stroke(points)],
            [MonolineDot(center: points[points.count - 1], radius: 0.062, emphasis: 1)]
        )
    }

    /// Circumradius of a regular polygon at `theta`, vertices on the unit circle, first vertex up.
    private static func polyRadius(_ sides: Int, _ theta: Double) -> Double {
        let sector = MonolineMath.twoPi / Double(sides)
        let shifted = theta + MonolineMath.halfPi
        var ang = MonolineMath.fract(shifted / sector) * sector
        ang -= sector / 2
        let half = MonolineMath.pi / Double(sides)
        return MonolineMath.cos(half) / max(MonolineMath.cos(ang), 0.15)
    }

    private static func lemniscate(_ theta: Double) -> Vec2 {
        let s = MonolineMath.sin(theta)
        let c = MonolineMath.cos(theta)
        return Vec2(0.70 * s, 0.40 * s * c)
    }

    private static func polar(_ angle: Double, _ radius: Double) -> Vec2 {
        Vec2(MonolineMath.cos(angle) * radius, MonolineMath.sin(angle) * radius)
    }

    private static func circle(_ radius: Double, segments: Int, phase: Double = 0) -> [Vec2] {
        (0..<segments).map { i in
            polar(phase + MonolineMath.twoPi * Double(i) / Double(segments), radius)
        }
    }

    private static func stroke(_ points: [Vec2], closed: Bool = false, weight: Double = 1) -> MonolineStroke {
        MonolineStroke(points: points, closed: closed, weight: weight)
    }

    private static func mark(_ strokes: [MonolineStroke], _ dots: [MonolineDot]) -> MonolineMark {
        MonolineMark(strokes: strokes, dots: dots, opacity: 1)
    }
}
