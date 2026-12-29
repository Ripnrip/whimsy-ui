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

    /// Polynomial smooth minimum. `k` is the gooey blend radius.
    public static func smoothMin(_ a: Double, _ b: Double, _ k: Double) -> Double {
        if !(k > 0) { return min(a, b) }
        let h = max(k - abs(a - b), 0) / k
        return min(a, b) - h * h * k * 0.25
    }

    public static func sdRoundRect(at point: Vec2, x: Double, y: Double, w: Double, h: Double, r: Double) -> Double {
        let cx = x + w / 2
        let cy = y + h / 2
        let qx = abs(point.x - cx) - w / 2 + r
        let qy = abs(point.y - cy) - h / 2 + r
        let ox = max(qx, 0)
        let oy = max(qy, 0)
        return (ox * ox + oy * oy).squareRoot() + min(max(qx, qy), 0) - r
    }

    public static func sdCapsule(at point: Vec2, a: Vec2, b: Vec2, radius: Double) -> Double {
        point.distance(toSegment: a, b) - radius
    }

    /// One field for the left rail, the press bulge, the neck and the pill.
    public static func field(
        at point: Vec2,
        progress: Double,
        pill: LiquidBezelPillPose,
        bulge: Double,
        liquid: Double,
        thickness: Double
    ) -> Double {
        let p = LiquidBezelMath.clamp01(progress)
        let b = max(bulge, 0)
        let railX = LiquidBezelTuning.phoneX + 1
        let rail = sdRoundRect(
            at: point,
            x: railX - 5 - 7 * b,
            y: LiquidBezelTuning.buttonCenter.y - 46 - 10 * b,
            w: 14 + 10 * b,
            h: 92 + 20 * b,
            r: 7 + 3 * b
        )
        let neckR = max(neckWidth(progress: p, liquid: liquid, thickness: thickness) / 2, 0)
        let button = {
            let c = LiquidBezelTuning.buttonCenter
            let dx = point.x - (c.x - 4 * b)
            let dy = point.y - c.y
            let reach = neckR > 0.3 ? (15 + 8 * b + 3 * (1 - p)) : (11 + 7 * b)
            return (dx * dx + dy * dy).squareRoot() - reach
        }()
        let neck: Double
        if neckR > 0.3 {
            neck = sdCapsule(
                at: point,
                a: LiquidBezelTuning.buttonCenter,
                b: Vec2(pill.x + 8, LiquidBezelTuning.buttonCenter.y),
                radius: neckR
            )
        } else {
            neck = 1_000
        }
        let pillSDF = sdRoundRect(
            at: point,
            x: pill.x,
            y: pill.y,
            w: pill.width * pill.scale,
            h: pill.height * pill.scale,
            r: min(pill.corner, pill.height * pill.scale / 2)
        )
        let k = LiquidBezelTuning.sdfBlend + 14 * LiquidBezelMath.clamp01(liquid)
        var s = smoothMin(rail, button, k)
        s = smoothMin(s, neck, k)
        // Before the snap the pill is part of the bezel. After it, the pill is its own body.
        if neckR > 0.3, p > 0.02 {
            s = smoothMin(s, pillSDF, k * (0.35 + 0.65 * (1 - min(1, p / max(snapProgress(liquid: liquid), 0.01)))))
        }
        return s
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
        // Starts tucked under the bezel edge and slides out horizontally, still on the button's centre line.
        let collapsedX = LiquidBezelTuning.phoneX - 10
        let x = LiquidBezelMath.lerp(collapsedX, rest.x, p)
        let height = rest.height
        let y = LiquidBezelTuning.buttonCenter.y - height / 2
        return LiquidBezelPillPose(
            x: x, y: y, width: rest.width, height: height,
            corner: corner, scale: scale, opacity: p > 0.01 ? 1 : 0,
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
