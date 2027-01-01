import Foundation

/// Candy-cane stripe phase. The stripes scroll as the fill and the clock advance.
public enum YuletideCandy {
    public static func clampProgress(_ value: Double) -> Double {
        YuletideMath.clamp01(value.isFinite ? value : 0)
    }

    public static func phase(progress: Double, time: Double, reduceMotion: Bool = false) -> Double {
        let p = clampProgress(progress)
        if reduceMotion { return YuletideMath.wrap(p, 1) }
        let t = time.isFinite ? time : 0
        return YuletideMath.wrap(p * 2 + t * YuletideTuning.candyScroll / 60, 1)
    }

    public static func stripeOffset(progress: Double, time: Double, reduceMotion: Bool = false) -> Double {
        phase(progress: progress, time: time, reduceMotion: reduceMotion) * YuletideTuning.candyStripeWidth * 2
    }
}
