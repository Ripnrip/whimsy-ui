import Foundation

public struct HaloPoint: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct HaloColorStop: Equatable, Sendable {
    public var position: Double
    public var color: HaloRGB
    public var opacity: Double

    public init(position: Double, color: HaloRGB, opacity: Double) {
        self.position = position
        self.color = color
        self.opacity = opacity
    }
}

public struct HaloArc: Equatable, Sendable {
    public var index: Int
    public var startAngle: Double
    public var sweep: Double
    public var intensity: Double
    public var stops: [HaloColorStop]

    public init(index: Int, startAngle: Double, sweep: Double, intensity: Double, stops: [HaloColorStop]) {
        self.index = index
        self.startAngle = startAngle
        self.sweep = sweep
        self.intensity = intensity
        self.stops = stops
    }
}

public enum HaloProfile: String, Sendable, Equatable {
    /// Soft at both ends. The light is brightest in the middle of the arc.
    case orbit
    /// Dim at the tail, full at the head.
    case comet
    /// Soft ends, used when the arc covers a filled run of stars or a segment.
    case sweep
}

public enum HaloPlacement: Equatable, Sendable {
    /// The lights travel with time.
    case orbit
    /// Light 0 is anchored. For a comet, the head sits on this angle.
    case anchored(Double)
}

public struct HaloPose: Equatable, Sendable {
    public var arcs: [HaloArc]
    public var lineWidth: Double
    public var bloomRadius: Double
    public var bloomOpacity: Double
    public var cornerRadius: Double
    public var continuous: Bool
    public var opacity: Double
    public var perimeter: Double
    public var background: HaloRGB

    public init(
        arcs: [HaloArc],
        lineWidth: Double,
        bloomRadius: Double,
        bloomOpacity: Double,
        cornerRadius: Double,
        continuous: Bool,
        opacity: Double,
        perimeter: Double,
        background: HaloRGB
    ) {
        self.arcs = arcs
        self.lineWidth = lineWidth
        self.bloomRadius = bloomRadius
        self.bloomOpacity = bloomOpacity
        self.cornerRadius = cornerRadius
        self.continuous = continuous
        self.opacity = opacity
        self.perimeter = perimeter
        self.background = background
    }
}

public struct HaloEdgeSample: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var angle: Double

    public init(x: Double, y: Double, angle: Double) {
        self.x = x
        self.y = y
        self.angle = angle
    }
}

public enum HaloStroke {
    /// One revolution when the halo is moving, otherwise the Reduce Motion pulse.
    /// Hue shift is frozen under Reduce Motion, so a pulse period brings the pose back.
    /// A moving pose repeats when `hueShiftPerSecond` times this period is a whole number of turns.
    public static func period(of configuration: HaloConfiguration, reduceMotion: Bool = false) -> Double {
        let config = configuration.clamped()
        if reduceMotion || abs(config.rotationSpeed) < 1e-6 {
            return config.reducedMotionPeriod
        }
        return 1 / abs(config.rotationSpeed)
    }

    public static func signedSpeed(_ configuration: HaloConfiguration) -> Double {
        let config = configuration.clamped()
        return config.direction.sign * config.rotationSpeed
    }

    /// Phase angle of light 0. Wrapped into `[0, 2π)` so a later revolution compares equal.
    public static func orbitAngle(configuration: HaloConfiguration, time: Double, reduceMotion: Bool) -> Double {
        if reduceMotion { return 0 }
        let speed = signedSpeed(configuration)
        if abs(speed) < 1e-9 { return 0 }
        let t = time.isFinite ? time : 0
        let turns = speed * t
        let base = turns.rounded(.down)
        let frac = turns - base
        let eased = HaloMath.unit(configuration.clamped().curve, frac)
        return HaloMath.wrap((base + eased) * HaloMath.twoPi)
    }

    public static func opacity(configuration: HaloConfiguration, time: Double, reduceMotion: Bool, active: Bool) -> Double {
        let config = configuration.clamped()
        let level = active ? config.activeIntensity : config.idleIntensity
        let t = time.isFinite ? time : 0
        if reduceMotion {
            let turns = t / config.reducedMotionPeriod
            return level * HaloMath.breath(turns)
        }
        if config.curve == .pulse && abs(config.rotationSpeed) >= 1e-9 {
            let turns = signedSpeed(config) * t
            return level * HaloMath.breath(turns)
        }
        return level
    }

    public static func hueShift(configuration: HaloConfiguration, time: Double, reduceMotion: Bool) -> Double {
        let config = configuration.clamped()
        if reduceMotion { return config.startHue }
        let t = time.isFinite ? time : 0
        return HaloMath.fract(config.startHue + config.hueShiftPerSecond * t)
    }

    public static func corner(style: HaloCornerStyle, width: Double, height: Double, requested: Double) -> (radius: Double, continuous: Bool) {
        let w = positive(width)
        let h = positive(height)
        let cap = min(w, h) / 2
        let ask = requested.isFinite ? requested : HaloTuning.defaultRadius
        switch style {
        case .sharp:
            return (0, false)
        case .rounded:
            return (HaloMath.clamp(ask, 0, cap), false)
        case .capsule:
            return (cap, false)
        case .continuous:
            return (HaloMath.clamp(ask, 0, cap), true)
        }
    }

    public static func perimeter(width: Double, height: Double, radius: Double) -> Double {
        let w = positive(width)
        let h = positive(height)
        let r = HaloMath.clamp(radius.isFinite ? radius : 0, 0, min(w, h) / 2)
        let straight = 2 * ((w - 2 * r) + (h - 2 * r))
        return straight + HaloMath.twoPi * r
    }

    public static func topPoint(fraction: Double, width: Double, height: Double, radius: Double) -> HaloPoint {
        let w = positive(width)
        let h = positive(height)
        let r = HaloMath.clamp(radius.isFinite ? radius : 0, 0, min(w, h) / 2)
        let u = HaloMath.clamp01(fraction.isFinite ? fraction : 0)
        let span = max(w - 2 * r, 0)
        return HaloPoint(x: r + u * span, y: 0)
    }

    public static func angle(of point: HaloPoint, width: Double, height: Double) -> Double {
        let w = positive(width)
        let h = positive(height)
        return HaloMath.atan2(point.y - h / 2, point.x - w / 2)
    }

    public static func pose(
        configuration: HaloConfiguration,
        time: Double,
        width: Double,
        height: Double,
        active: Bool = true,
        reduceMotion: Bool = false,
        placement: HaloPlacement = .orbit,
        profile: HaloProfile = .orbit,
        requestedRadius: Double = HaloTuning.defaultRadius,
        sweepOverride: Double? = nil
    ) -> HaloPose {
        let config = configuration.clamped()
        let resolved = corner(style: config.cornerStyle, width: width, height: height, requested: requestedRadius)
        let per = perimeter(width: width, height: height, radius: resolved.radius)
        let level = opacity(configuration: config, time: time, reduceMotion: reduceMotion, active: active)
        let shift = hueShift(configuration: config, time: time, reduceMotion: reduceMotion)
        let travel = orbitAngle(configuration: config, time: time, reduceMotion: reduceMotion)
        let full = HaloMath.twoPi * config.haloLength
        let sweep = sweepOverride ?? full
        let count = config.lightCount
        let step = HaloMath.twoPi / Double(count)
        var arcs: [HaloArc] = []
        for index in 0..<count {
            let center: Double
            let arcSweep: Double
            switch placement {
            case .orbit:
                center = travel + Double(index) * step
                arcSweep = sweep
            case .anchored(let anchor):
                let head = anchor.isFinite ? anchor : 0
                if profile == .comet {
                    arcSweep = sweep
                    center = head - sweep * 0.5 + Double(index) * step
                } else {
                    center = head + Double(index) * step
                    arcSweep = sweep
                }
            }
            let start = center - arcSweep * 0.5
            let stops = stopsAlong(
                start: start,
                sweep: arcSweep,
                profile: profile,
                intensity: level,
                palette: config.palette,
                hueShift: shift,
                saturation: config.saturation,
                custom: config.customColors
            )
            arcs.append(HaloArc(
                index: index,
                startAngle: HaloMath.wrap(start),
                sweep: arcSweep,
                intensity: level,
                stops: stops
            ))
        }
        let veil = reduceMotion ? HaloMath.breath((time.isFinite ? time : 0) / config.reducedMotionPeriod) : 1
        return HaloPose(
            arcs: arcs,
            lineWidth: config.lineWidth,
            bloomRadius: config.bloomRadius,
            bloomOpacity: config.bloomOpacity * level,
            cornerRadius: resolved.radius,
            continuous: resolved.continuous,
            opacity: veil,
            perimeter: per,
            background: config.background.tone
        )
    }

    /// Comet along the top of a bar. The head is `headFraction` across the straight top edge.
    /// The tail sits `haloLength` of the track behind it, clipped at the left end, unless `tailFraction` is set.
    public static func trackPose(
        configuration: HaloConfiguration,
        time: Double,
        width: Double,
        height: Double,
        headFraction: Double,
        tailFraction: Double? = nil,
        active: Bool = true,
        reduceMotion: Bool = false,
        profile: HaloProfile = .comet,
        requestedRadius: Double = HaloTuning.defaultRadius
    ) -> HaloPose {
        let config = configuration.clamped()
        let resolved = corner(style: config.cornerStyle, width: width, height: height, requested: requestedRadius)
        let headU = HaloMath.clamp01(headFraction.isFinite ? headFraction : 0)
        let explicit = tailFraction ?? max(0, headU - config.haloLength)
        let tailU = HaloMath.clamp(explicit.isFinite ? explicit : 0, 0, headU)
        let head = angle(of: topPoint(fraction: headU, width: width, height: height, radius: resolved.radius), width: width, height: height)
        let tail = angle(of: topPoint(fraction: tailU, width: width, height: height, radius: resolved.radius), width: width, height: height)
        var sweep = HaloMath.wrapSigned(head - tail)
        if abs(sweep) < HaloTuning.thumbGlow {
            sweep = HaloTuning.thumbGlow
        }
        // A comet ends on the head. A sweep covers the span, so its centre is the midpoint.
        let anchor = profile == .comet ? head : tail + sweep / 2
        return pose(
            configuration: config,
            time: time,
            width: width,
            height: height,
            active: active,
            reduceMotion: reduceMotion,
            placement: .anchored(anchor),
            profile: profile,
            requestedRadius: requestedRadius,
            sweepOverride: abs(sweep)
        )
    }

    public static func stopsAlong(
        start: Double,
        sweep: Double,
        profile: HaloProfile,
        intensity: Double,
        palette: HaloPalette,
        hueShift: Double,
        saturation: Double,
        custom: [HaloRGB]
    ) -> [HaloColorStop] {
        let n = HaloTuning.colorStopCount
        var stops: [HaloColorStop] = []
        stops.reserveCapacity(n)
        let full = abs(sweep) >= HaloMath.twoPi - 1e-6
        for i in 0..<n {
            let s = n == 1 ? 0 : Double(i) / Double(n - 1)
            let turn = HaloMath.fract((start + sweep * s) / HaloMath.twoPi)
            let color = HaloColor.sample(
                palette: palette,
                position: turn,
                hueShift: hueShift,
                saturation: saturation,
                custom: custom
            )
            let edge: Double
            if full {
                edge = 1
            } else if profile == .comet {
                edge = s
            } else {
                edge = HaloMath.sin(HaloMath.pi * s)
            }
            stops.append(HaloColorStop(position: s, color: color, opacity: edge * intensity))
        }
        return stops
    }

    /// 0...1 along `sweep` if `angle` lies on the arc, otherwise nil.
    /// A negative sweep is read backwards so the head stays at `start`.
    public static func arcPosition(angle: Double, start: Double, sweep: Double) -> Double? {
        var origin = start
        var span = sweep
        if span < 0 {
            origin = start + span
            span = -span
        }
        if span <= 1e-9 { return nil }
        let d = HaloMath.wrap(angle - origin)
        if span >= HaloMath.twoPi - 1e-6 {
            return HaloMath.wrap(angle - start) / HaloMath.twoPi
        }
        if d > span + 1e-9 { return nil }
        return d / span
    }

    public static func sample(angle: Double, arcs: [HaloArc]) -> HaloColorStop {
        var best: HaloColorStop?
        for arc in arcs {
            guard let s = arcPosition(angle: angle, start: arc.startAngle, sweep: arc.sweep) else { continue }
            let stop = interpolate(arc.stops, s)
            if best == nil || stop.opacity > best!.opacity {
                best = stop
            }
        }
        return best ?? HaloColorStop(position: 0, color: HaloRGB(r: 0, g: 0, b: 0), opacity: 0)
    }

    public static func interpolate(_ stops: [HaloColorStop], _ position: Double) -> HaloColorStop {
        guard let first = stops.first else {
            return HaloColorStop(position: 0, color: HaloRGB(r: 0, g: 0, b: 0), opacity: 0)
        }
        if stops.count == 1 || position <= first.position { return first }
        let p = position
        for index in 1..<stops.count {
            let b = stops[index]
            let a = stops[index - 1]
            if p <= b.position {
                let span = b.position - a.position
                let t = span == 0 ? 0 : (p - a.position) / span
                return HaloColorStop(
                    position: p,
                    color: HaloRGB.lerp(a.color, b.color, t),
                    opacity: HaloMath.lerp(a.opacity, b.opacity, t)
                )
            }
        }
        return stops[stops.count - 1]
    }

    /// Even samples around the rounded rectangle, clockwise from the left end of the top edge.
    public static func edgeSamples(width: Double, height: Double, radius: Double, count: Int = HaloTuning.edgeSamples) -> [HaloEdgeSample] {
        let w = positive(width)
        let h = positive(height)
        let r = HaloMath.clamp(radius.isFinite ? radius : 0, 0, min(w, h) / 2)
        let n = max(count, 4)
        let per = perimeter(width: w, height: h, radius: r)
        var samples: [HaloEdgeSample] = []
        samples.reserveCapacity(n)
        for i in 0..<n {
            let distance = per * Double(i) / Double(n)
            let point = point(at: distance, width: w, height: h, radius: r)
            let ang = HaloMath.atan2(point.y - h / 2, point.x - w / 2)
            samples.append(HaloEdgeSample(x: point.x, y: point.y, angle: ang))
        }
        return samples
    }

    public static func point(at distance: Double, width: Double, height: Double, radius: Double) -> HaloPoint {
        let w = positive(width)
        let h = positive(height)
        let r = HaloMath.clamp(radius.isFinite ? radius : 0, 0, min(w, h) / 2)
        let top = max(w - 2 * r, 0)
        let side = max(h - 2 * r, 0)
        let corner = HaloMath.halfPi * r
        let lengths = [top, corner, side, corner, top, corner, side, corner]
        let total = lengths.reduce(0, +)
        var remaining = total <= 0 ? 0 : HaloMath.fract(distance / total) * total
        for (index, length) in lengths.enumerated() {
            if remaining <= length || index == lengths.count - 1 {
                let u = length <= 0 ? 0 : remaining / length
                return section(index, u: HaloMath.clamp01(u), width: w, height: h, radius: r)
            }
            remaining -= length
        }
        return HaloPoint(x: r, y: 0)
    }

    private static func section(_ index: Int, u: Double, width: Double, height: Double, radius: Double) -> HaloPoint {
        let w = width
        let h = height
        let r = radius
        switch index {
        case 0:
            return HaloPoint(x: r + u * max(w - 2 * r, 0), y: 0)
        case 1:
            return arcPoint(cx: w - r, cy: r, radius: r, from: -HaloMath.halfPi, u: u)
        case 2:
            return HaloPoint(x: w, y: r + u * max(h - 2 * r, 0))
        case 3:
            return arcPoint(cx: w - r, cy: h - r, radius: r, from: 0, u: u)
        case 4:
            return HaloPoint(x: w - r - u * max(w - 2 * r, 0), y: h)
        case 5:
            return arcPoint(cx: r, cy: h - r, radius: r, from: HaloMath.halfPi, u: u)
        case 6:
            return HaloPoint(x: 0, y: h - r - u * max(h - 2 * r, 0))
        default:
            return arcPoint(cx: r, cy: r, radius: r, from: HaloMath.pi, u: u)
        }
    }

    private static func arcPoint(cx: Double, cy: Double, radius: Double, from: Double, u: Double) -> HaloPoint {
        let a = from + u * HaloMath.halfPi
        return HaloPoint(x: cx + radius * HaloMath.cos(a), y: cy + radius * HaloMath.sin(a))
    }

    private static func positive(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return 1 }
        return value
    }
}
