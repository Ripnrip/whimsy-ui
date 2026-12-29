import Foundation

public enum LiquidBezelMath {
    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(x, lo), hi)
    }

    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }

    /// Ease-out cubic, matching a short UI tween. Never ease-in.
    public static func easeOut(_ t: Double) -> Double {
        let x = clamp01(t)
        return 1 - pow(1 - x, 3)
    }

    public static func easeInOut(_ t: Double) -> Double {
        let x = clamp01(t)
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }

    /// Momentum projection from the motion rules: (v/1000) * 0.998 / (1 - 0.998).
    public static func project(_ velocity: Double) -> Double {
        (velocity / 1000) * 0.998 / (1 - 0.998)
    }

    /// Rubber-band past an edge. c defaults to 0.55.
    public static func rubberband(_ overshoot: Double, dim: Double, c: Double = 0.55) -> Double {
        let d = max(dim, 1e-6)
        return (overshoot * d * c) / (d + c * abs(overshoot))
    }
}

/// Goo neck between the bezel blob and the emerging pill.
public enum LiquidBezelGoo {
    /// Progress at which the neck width reaches zero. Higher viscosity holds the neck longer.
    public static func snapProgress(liquid: Double) -> Double {
        let v = LiquidBezelMath.clamp01(liquid)
        return 0.58 + 0.26 * v
    }

    /// Neck width in points. Shrinks as the pill travels, and is 0 at snap.
    public static func neckWidth(progress: Double, liquid: Double, thickness: Double) -> Double {
        let snap = snapProgress(liquid: liquid)
        let p = LiquidBezelMath.clamp01(progress)
        if p >= snap { return 0 }
        let t = snap <= 0 ? 1 : p / snap
        let linger = 0.42 + 0.70 * LiquidBezelMath.clamp01(liquid)
        let thick = max(thickness, 0)
        return thick * pow(1 - t, linger)
    }

    /// True once the neck has pinched off.
    public static func isSnapped(progress: Double, liquid: Double) -> Bool {
        neckWidth(progress: progress, liquid: liquid, thickness: 1) <= 0
    }

    /// Button blob and pill blob used by the metaball field.
    public static func blobs(progress: Double, pill: LiquidBezelPillPose) -> (button: LiquidBezelCircle, pill: LiquidBezelCircle) {
        let p = LiquidBezelMath.clamp01(progress)
        let button = LiquidBezelCircle(
            center: LiquidBezelTuning.buttonCenter,
            radius: LiquidBezelTuning.buttonRadius + 4 * (1 - p)
        )
        let pillCircle = LiquidBezelCircle(
            center: Vec2(pill.x + pill.height / 2, pill.y + pill.height / 2),
            radius: LiquidBezelMath.lerp(LiquidBezelTuning.buttonRadius, LiquidBezelTuning.pillBlobRadius, p)
        )
        return (button, pillCircle)
    }

    /// Classic metaball sum. Used by tests and the canvas field.
    public static func metaball(at point: Vec2, circles: [LiquidBezelCircle]) -> Double {
        var sum = 0.0
        for circle in circles {
            let dx = point.x - circle.center.x
            let dy = point.y - circle.center.y
            sum += (circle.radius * circle.radius) / (dx * dx + dy * dy + 4)
        }
        return sum
    }
}

public struct LiquidBezelCircle: Equatable, Sendable {
    public var center: Vec2
    public var radius: Double
    public init(center: Vec2, radius: Double) {
        self.center = center
        self.radius = radius
    }
}

/// Pill rectangle in scene points. `anchor` is the unit point the scale is applied from.
public struct LiquidBezelPillPose: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var corner: Double
    public var scale: Double
    public var opacity: Double
    /// Leading-centre of the pill, as a unit point. The pill grows from the button, never from the centre.
    public var anchorX: Double
    public var anchorY: Double

    public init(
        x: Double, y: Double, width: Double, height: Double, corner: Double,
        scale: Double, opacity: Double, anchorX: Double, anchorY: Double
    ) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.corner = corner
        self.scale = scale
        self.opacity = opacity
        self.anchorX = anchorX
        self.anchorY = anchorY
    }

    public var center: Vec2 { Vec2(x + width / 2, y + height / 2) }
}

public enum LiquidBezelAnchor {
    /// Rest pose of the pill, leading edge toward the Action Button.
    public static func restRect(corner: Double) -> LiquidBezelPillPose {
        let w = LiquidBezelTuning.pillWidth
        let h = LiquidBezelTuning.pillHeight
        let c = LiquidBezelTuning.pillRestCenter
        return LiquidBezelPillPose(
            x: c.x - w / 2, y: c.y - h / 2, width: w, height: h,
            corner: corner, scale: 1, opacity: 1, anchorX: 0, anchorY: 0.5
        )
    }

    /// Pose at a pop progress. Scale stays in 0.94…1, anchored on the leading edge
    /// so the pill grows from the button rather than from its centre or from scale 0.
    public static func pose(
        progress: Double,
        pressScale: Double,
        corner: Double,
        reduceMotion: Bool
    ) -> LiquidBezelPillPose {
        let p = LiquidBezelMath.clamp01(progress)
        let rest = restRect(corner: corner)
        if reduceMotion {
            let scale = LiquidBezelMath.lerp(LiquidBezelTuning.reduceScale, 1, p)
            return LiquidBezelPillPose(
                x: rest.x, y: rest.y, width: rest.width, height: rest.height,
                corner: corner, scale: scale, opacity: p, anchorX: 0, anchorY: 0.5
            )
        }
        let scale = LiquidBezelMath.lerp(LiquidBezelTuning.pillEnterScale, 1, p) * pressScale
        let travel = LiquidBezelMath.lerp(0, 1, p)
        let collapsedX = LiquidBezelTuning.buttonCenter.x + 6
        let x = LiquidBezelMath.lerp(collapsedX, rest.x, travel)
        let height = rest.height
        let y = LiquidBezelTuning.buttonCenter.y - height / 2
        return LiquidBezelPillPose(
            x: x, y: y, width: rest.width, height: height,
            corner: corner, scale: scale, opacity: LiquidBezelMath.easeOut(min(1, p * 1.35)),
            anchorX: 0, anchorY: 0.5
        )
    }

    /// Scene point of the scale anchor (leading centre of the unscaled pill).
    public static func origin(of pose: LiquidBezelPillPose) -> Vec2 {
        Vec2(pose.x + pose.width * pose.anchorX, pose.y + pose.height * pose.anchorY)
    }
}

/// Dynamic Island glyph. Springs in from the island's trailing edge.
public enum LiquidBezelIsland {
    public static func glyphCenter(progress: Double) -> Vec2 {
        let island = LiquidBezelTuning.islandCenter
        let edge = island.x + LiquidBezelTuning.islandWidth / 2 - 10
        let rest = island.x + 22
        let p = LiquidBezelMath.clamp01(progress)
        return Vec2(LiquidBezelMath.lerp(edge, rest, p), island.y)
    }

    public static func showsGlyph(for mode: LiquidBezelMode) -> Bool {
        mode.id == "silent" || mode.id == "focus" || mode.id == "flashlight"
            || mode.id == "camera" || mode.id == "translate" || mode.id == "shortcut"
    }
}
