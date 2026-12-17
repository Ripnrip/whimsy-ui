import Foundation

public struct MotionDockItem: Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var symbol: String

    public init(id: String, title: String, symbol: String) {
        self.id = id
        self.title = title
        self.symbol = symbol
    }

    public static let samples: [MotionDockItem] = [
        MotionDockItem(id: "spark", title: "Spark", symbol: "sparkles"),
        MotionDockItem(id: "type", title: "Type", symbol: "textformat"),
        MotionDockItem(id: "count", title: "Count", symbol: "number"),
        MotionDockItem(id: "stack", title: "Stack", symbol: "square.on.square"),
        MotionDockItem(id: "orbit", title: "Orbit", symbol: "circle.dotted"),
    ]
}

public struct DockIconSlot: Equatable, Sendable {
    public var minX: Double
    public var width: Double
    public var scale: Double

    public init(minX: Double, width: Double, scale: Double) {
        self.minX = minX
        self.width = width
        self.scale = scale
    }

    public var center: Double { minX + width / 2 }
    public var maxX: Double { minX + width }
}

public enum MotionDockMath {
    /// Scale peaks at distance 0 and falls to 1 at `influence`, symmetric and clamped.
    public static func scale(
        distance: Double,
        peak: Double = MotionKitTuning.dockPeak,
        influence: Double = MotionKitTuning.dockInfluence
    ) -> Double {
        let limit = max(peak.isFinite ? peak : 1, 1)
        let reach = max(influence.isFinite ? influence : 1, 0.000_001)
        let d = abs(distance)
        if !d.isFinite || d >= reach { return 1 }
        let window = (cos(Double.pi * d / reach) + 1) * 0.5
        return motionClamp(1 + (limit - 1) * window, 1, limit)
    }

    /// Places each icon at its magnified width, with a fixed gap, then centers the row.
    /// Neighbors move apart so the icons never overlap. If the row would pass
    /// `containerWidth`, magnification eases back until it fits.
    public static func layout(
        pointer: Double?,
        count: Int,
        icon: Double = MotionKitTuning.dockIcon,
        gap: Double = 14,
        containerWidth: Double,
        peak: Double = MotionKitTuning.dockPeak,
        influence: Double = MotionKitTuning.dockInfluence
    ) -> [DockIconSlot] {
        let side = max(icon.isFinite ? icon : 0, 1)
        let spacing = max(gap.isFinite ? gap : 0, 0)
        let container = max(containerWidth.isFinite ? containerWidth : 0, 0)
        guard count > 0, container > 0 else { return [] }
        let restTotal = Double(count) * side + Double(max(count - 1, 0)) * spacing
        let restOrigin = (container - restTotal) / 2
        var scales = Array(repeating: 1.0, count: count)
        if let pointer, pointer.isFinite {
            for index in 0..<count {
                let restCenter = restOrigin + Double(index) * (side + spacing) + side / 2
                scales[index] = scale(distance: pointer - restCenter, peak: peak, influence: influence)
            }
        }
        func widths(factor: Double) -> [Double] {
            scales.map { side * (1 + ($0 - 1) * factor) }
        }
        func total(_ widths: [Double]) -> Double {
            widths.reduce(0, +) + Double(max(count - 1, 0)) * spacing
        }
        var factor = 1.0
        var sized = widths(factor: factor)
        if total(sized) > container {
            var low = 0.0
            var high = 1.0
            for _ in 0..<24 {
                let mid = (low + high) / 2
                if total(widths(factor: mid)) > container {
                    high = mid
                } else {
                    low = mid
                }
            }
            factor = low
            sized = widths(factor: factor)
        }
        if total(sized) > container {
            let room = max(container - Double(max(count - 1, 0)) * spacing, 0)
            let fitted = room / Double(count)
            sized = Array(repeating: fitted, count: count)
        }
        let origin = (container - total(sized)) / 2
        var cursor = origin
        var slots: [DockIconSlot] = []
        for width in sized {
            slots.append(DockIconSlot(minX: cursor, width: width, scale: width / side))
            cursor += width + spacing
        }
        return slots
    }
}

public struct TrailSample: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var angle: Double

    public init(x: Double, y: Double, angle: Double) {
        self.x = x
        self.y = y
        self.angle = angle
    }
}

public enum MotionTrail {
    public static func perimeter(width: Double, height: Double, radius: Double) -> Double {
        let size = box(width: width, height: height, radius: radius)
        let corner = Double.pi * size.radius / 2
        return 2 * size.top + 2 * size.side + 4 * corner
    }

    /// Point at arc length `distance`, wrapped so `d` and `d + perimeter` match.
    /// Travel starts at the left end of the top edge and runs clockwise, y down.
    public static func sample(width: Double, height: Double, radius: Double, distance: Double) -> TrailSample {
        let size = box(width: width, height: height, radius: radius)
        let length = perimeter(width: size.width, height: size.height, radius: size.radius)
        if length <= 0 || !distance.isFinite {
            return TrailSample(x: size.radius, y: 0, angle: 0)
        }
        var d = distance.truncatingRemainder(dividingBy: length)
        if d < 0 { d += length }
        if d >= length { d = 0 }
        let r = size.radius
        let w = size.width
        let h = size.height
        let corner = Double.pi * r / 2

        if d <= size.top {
            return TrailSample(x: r + d, y: 0, angle: 0)
        }
        d -= size.top
        if d <= corner {
            let u = corner == 0 ? 0 : d / corner
            let a = u * Double.pi / 2
            return TrailSample(x: w - r + r * sin(a), y: r - r * cos(a), angle: a)
        }
        d -= corner
        if d <= size.side {
            return TrailSample(x: w, y: r + d, angle: Double.pi / 2)
        }
        d -= size.side
        if d <= corner {
            let u = corner == 0 ? 0 : d / corner
            let a = u * Double.pi / 2
            return TrailSample(x: w - r + r * cos(a), y: h - r + r * sin(a), angle: Double.pi / 2 + a)
        }
        d -= corner
        if d <= size.top {
            return TrailSample(x: w - r - d, y: h, angle: Double.pi)
        }
        d -= size.top
        if d <= corner {
            let u = corner == 0 ? 0 : d / corner
            let a = u * Double.pi / 2
            return TrailSample(x: r - r * sin(a), y: h - r + r * cos(a), angle: Double.pi + a)
        }
        d -= corner
        if d <= size.side {
            return TrailSample(x: 0, y: h - r - d, angle: 3 * Double.pi / 2)
        }
        d -= size.side
        let u = corner == 0 ? 0 : min(max(d / corner, 0), 1)
        let a = u * Double.pi / 2
        var angle = 3 * Double.pi / 2 + a
        if angle >= 2 * Double.pi { angle -= 2 * Double.pi }
        return TrailSample(x: r - r * cos(a), y: r - r * sin(a), angle: angle)
    }

    public static func sample(
        width: Double,
        height: Double,
        radius: Double,
        time: Double,
        duration: Double
    ) -> TrailSample {
        let length = perimeter(width: width, height: height, radius: radius)
        let span = duration > 0 && duration.isFinite ? duration : 1
        let t = time.isFinite ? time : 0
        var turns = (t / span).truncatingRemainder(dividingBy: 1)
        if turns < 0 { turns += 1 }
        if turns >= 1 { turns = 0 }
        return sample(width: width, height: height, radius: radius, distance: turns * length)
    }

    private struct Box {
        var width: Double
        var height: Double
        var radius: Double
        var top: Double
        var side: Double
    }

    private static func box(width: Double, height: Double, radius: Double) -> Box {
        let w = max(width.isFinite ? width : 0, 0)
        let h = max(height.isFinite ? height : 0, 0)
        let r = min(max(radius.isFinite ? radius : 0, 0), min(w, h) / 2)
        return Box(width: w, height: h, radius: r, top: max(w - 2 * r, 0), side: max(h - 2 * r, 0))
    }
}

public struct MotionOffset: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = MotionOffset(x: 0, y: 0)

    public var length: Double { (x * x + y * y).squareRoot() }
}

public enum MotionMagnetic {
    /// 1 at the center, 0 at `radius` and beyond. Quadratic so the pull eases out.
    public static func falloff(distance: Double, radius: Double) -> Double {
        let reach = radius.isFinite ? radius : 0
        if reach <= 0 { return 0 }
        let d = distance.isFinite ? distance : reach
        if d <= 0 { return 1 }
        if d >= reach { return 0 }
        let t = 1 - d / reach
        return t * t
    }

    /// Pull toward a pointer measured from the view center. Zero at the center,
    /// zero outside the radius, and never longer than `maxPull`.
    public static func offset(
        pointerX: Double,
        pointerY: Double,
        radius: Double = MotionKitTuning.magneticRadius,
        strength: Double = MotionKitTuning.magneticStrength,
        maxPull: Double = MotionKitTuning.magneticMaxPull
    ) -> MotionOffset {
        guard pointerX.isFinite, pointerY.isFinite else { return .zero }
        let reach = max(radius.isFinite ? radius : 0, 0)
        let gain = max(strength.isFinite ? strength : 0, 0)
        let cap = max(maxPull.isFinite ? maxPull : 0, 0)
        let distance = (pointerX * pointerX + pointerY * pointerY).squareRoot()
        if distance == 0 || distance >= reach || reach == 0 { return .zero }
        let pull = min(cap, distance * gain) * falloff(distance: distance, radius: reach)
        let scale = pull / distance
        return MotionOffset(x: pointerX * scale, y: pointerY * scale)
    }
}

public struct TiltAngles: Equatable, Sendable {
    public var yaw: Double
    public var pitch: Double

    public init(yaw: Double, pitch: Double) {
        self.yaw = yaw
        self.pitch = pitch
    }
}

public enum MotionTilt {
    /// Drag is relative to the view center, y down. Angles are degrees, clamped to ±max.
    public static func angles(
        dragX: Double,
        dragY: Double,
        width: Double,
        height: Double,
        maxDegrees: Double = MotionKitTuning.tiltMaxDegrees
    ) -> TiltAngles {
        let limit = abs(maxDegrees.isFinite ? maxDegrees : 0)
        let halfW = max((width.isFinite ? width : 0) / 2, 0.000_1)
        let halfH = max((height.isFinite ? height : 0) / 2, 0.000_1)
        let x = dragX.isFinite ? dragX : 0
        let y = dragY.isFinite ? dragY : 0
        let yaw = motionClamp(x / halfW * limit, -limit, limit)
        let pitch = motionClamp(-y / halfH * limit, -limit, limit)
        return TiltAngles(yaw: yaw, pitch: pitch)
    }
}

public enum MotionBlurEdge: String, Equatable, Sendable {
    case top, bottom
}

public struct BlurStop: Equatable, Sendable {
    public var location: Double
    public var radius: Double

    public init(location: Double, radius: Double) {
        self.location = location
        self.radius = radius
    }
}

public enum MotionBlur {
    public static func stops(edge: MotionBlurEdge, maxRadius: Double = MotionKitTuning.blurMax) -> [BlurStop] {
        let cap = max(maxRadius.isFinite ? maxRadius : 0, 0)
        let weights = edge == .top ? MotionKitTuning.blurWeights : Array(MotionKitTuning.blurWeights.reversed())
        return zip(MotionKitTuning.blurLocations, weights).map { location, weight in
            BlurStop(location: location, radius: cap * weight)
        }
    }
}

public enum MotionMarquee {
    /// Offset in `[0, distance)`, slowed while hovering or pressed.
    public static func offset(
        time: Double,
        distance: Double,
        speed: Double = MotionKitTuning.marqueeSpeed,
        hovering: Bool = false,
        hoverFactor: Double = MotionKitTuning.marqueeHover,
        speedMultiplier: Double = 1
    ) -> Double {
        let span = distance.isFinite ? distance : 0
        if span <= 0 { return 0 }
        let cruise = speed.isFinite ? max(speed, 0) : 0
        let hover = hoverFactor.isFinite ? max(hoverFactor, 0) : 0
        let multiplier = speedMultiplier.isFinite ? max(speedMultiplier, 0) : 0
        let velocity = cruise * (hovering ? hover : 1) * multiplier
        let t = time.isFinite ? time : 0
        var wrapped = (t * velocity).truncatingRemainder(dividingBy: span)
        if wrapped < 0 { wrapped += span }
        if wrapped >= span { wrapped = 0 }
        return wrapped
    }
}

public enum GlowMode: String, Equatable, Sendable, CaseIterable {
    case rotate, pulse, breathe, colorShift
    /// A still glow. The raw value stays `static` so the ports share a name.
    case steady = "static"

    public var spokenName: String {
        switch self {
        case .rotate: "Rotate"
        case .pulse: "Pulse"
        case .breathe: "Breathe"
        case .colorShift: "Color shift"
        case .steady: "Static"
        }
    }
}

public struct GlowSample: Equatable, Sendable {
    public var angle: Double
    public var opacity: Double
    public var hue: Double

    public init(angle: Double, opacity: Double, hue: Double) {
        self.angle = angle
        self.opacity = opacity
        self.hue = hue
    }
}

public enum MotionShimmer {
    /// Highlight center moving across  -0.2...1.2 so the band enters and leaves the text.
    public static func phase(time: Double, speed: Double) -> Double {
        let rate = speed.isFinite ? max(speed, 0) : 0
        let t = time.isFinite ? time : 0
        var cycle = (t * rate).truncatingRemainder(dividingBy: 1)
        if cycle < 0 { cycle += 1 }
        return -0.2 + 1.4 * cycle
    }
}

public enum MotionGlow {
    public static func sample(mode: GlowMode, time: Double, reduceMotion: Bool) -> GlowSample {
        if reduceMotion || mode == .steady {
            return GlowSample(angle: 0, opacity: 0.55, hue: 0.62)
        }
        let t = time.isFinite ? time : 0
        switch mode {
        case .rotate:
            return GlowSample(angle: wrap(t * 0.9, period: 2 * Double.pi), opacity: 0.7, hue: 0.62)
        case .pulse:
            let wave = 0.5 + 0.5 * sin(t * 3.2)
            return GlowSample(angle: 0, opacity: 0.45 + 0.35 * wave, hue: 0.62)
        case .breathe:
            let wave = 0.5 + 0.5 * sin(t * 1.4)
            return GlowSample(angle: 0, opacity: 0.35 + 0.4 * wave, hue: 0.62)
        case .colorShift:
            let hue = 0.62 + 0.08 * sin(t * 0.7)
            return GlowSample(angle: 0, opacity: 0.65, hue: hue)
        case .steady:
            return GlowSample(angle: 0, opacity: 0.55, hue: 0.62)
        }
    }

    private static func wrap(_ value: Double, period: Double) -> Double {
        guard period > 0 else { return 0 }
        var wrapped = value.truncatingRemainder(dividingBy: period)
        if wrapped < 0 { wrapped += period }
        return wrapped
    }
}
