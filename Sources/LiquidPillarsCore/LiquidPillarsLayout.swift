import Foundation

public struct LiquidPillarFrame: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var cornerRadius: Double

    public init(x: Double, y: Double, width: Double, height: Double, cornerRadius: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
    }

    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }

    public func contains(x px: Double, y py: Double) -> Bool {
        px >= x && px <= maxX && py >= y && py <= maxY
    }
}

public enum LiquidPillarsLayout {
    /// Pill rects for `uniform`, `arch`, `wave` and `cascade` across 3…9 pillars.
    /// `size` is the canvas (width, height). Frames sit in the hero band.
    public static func pillarFrames(in size: Vec2, config: LiquidPillarsConfiguration) -> [LiquidPillarFrame] {
        let cfg = config.clamped()
        let width = size.x.isFinite && size.x > 1 ? size.x : LiquidPillarsTuning.sceneWidth
        let height = size.y.isFinite && size.y > 1 ? size.y : LiquidPillarsTuning.sceneHeight
        let count = cfg.pillarCount
        let spacing = cfg.pillarSpacing
        let inset = LiquidPillarsTuning.stageInsetX
        let available = max(width - inset * 2, Double(count) * 8)
        let pillarWidth = max((available - spacing * Double(count - 1)) / Double(count), 6)
        let bandTop = LiquidPillarsTuning.stageTop * (height / LiquidPillarsTuning.sceneHeight)
        let bandHeight = LiquidPillarsTuning.stageHeight * (height / LiquidPillarsTuning.sceneHeight)
        let bandBottom = bandTop + bandHeight
        var frames: [LiquidPillarFrame] = []
        frames.reserveCapacity(count)
        let mid = Double(count - 1) / 2
        for index in 0..<count {
            let t = count == 1 ? 0.5 : Double(index) / Double(count - 1)
            let metrics = profileMetrics(profile: cfg.apertureProfile, index: index, count: count, t: t, mid: mid)
            let pillarHeight = bandHeight * metrics.height
            let y = bandTop + (bandHeight - pillarHeight) * metrics.align + bandHeight * metrics.offset
            let clampedY = WhimsyMath.clamp(y, bandTop, max(bandTop, bandBottom - pillarHeight))
            let x = inset + Double(index) * (pillarWidth + spacing)
            let radius: Double
            switch cfg.cornerStyle {
            case .pill:
                radius = min(pillarWidth, pillarHeight) / 2
            case .softRect:
                radius = min(LiquidPillarsTuning.softRectRadius, pillarWidth / 2, pillarHeight / 2)
            }
            frames.append(LiquidPillarFrame(
                x: x,
                y: clampedY,
                width: pillarWidth,
                height: pillarHeight,
                cornerRadius: radius
            ))
        }
        return frames
    }

    private static func profileMetrics(
        profile: LiquidPillarsApertureProfile,
        index: Int,
        count: Int,
        t: Double,
        mid: Double
    ) -> (height: Double, align: Double, offset: Double) {
        switch profile {
        case .uniform:
            return (1.0, 0.5, 0)
        case .arch:
            let u = mid == 0 ? 0 : (Double(index) - mid) / mid
            let arch = 1 - u * u
            return (0.70 + 0.30 * arch, 0.5, 0)
        case .wave:
            let wave = 0.5 + 0.5 * LiquidPillarsMath.sin(t * LiquidPillarsMath.twoPi)
            return (0.72 + 0.28 * wave, 0.5, 0.04 * LiquidPillarsMath.sin(t * LiquidPillarsMath.pi))
        case .cascade:
            let drop = Double(index) / Double(max(count - 1, 1))
            return (0.96 - 0.28 * drop, 0, 0.22 * drop)
        }
    }
}

/// Free function matching the requested layout API.
public func pillarFrames(in size: Vec2, config: LiquidPillarsConfiguration) -> [LiquidPillarFrame] {
    LiquidPillarsLayout.pillarFrames(in: size, config: config)
}
