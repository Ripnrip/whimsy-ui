import Foundation

/// One drawn state of the indicator. `center` is the bulge's vertical middle.
/// `halfWidth` is how far the curve reaches above and below that middle.
/// `reach` is how far it bows to the right. `opacity` is 1, except during a
/// Reduce Motion crossfade, when the old and new brackets share the line.
public struct BendBracketPose: Equatable, Sendable {
    public var center: Double
    public var halfWidth: Double
    public var reach: Double
    public var opacity: Double

    public init(center: Double, halfWidth: Double, reach: Double, opacity: Double) {
        self.center = center
        self.halfWidth = halfWidth
        self.reach = reach
        self.opacity = opacity
    }
}

/// The bracket profile, the sampled stroke, and the scroll-to-row mapping.
/// No trigonometry: the curve is a smoothstep, so the web port can match it at
/// eight decimals. The shimmer is a seeded SplitMix value, one per sample.
public enum BendBracketMath {
    public static func rowCenter(_ index: Int) -> Double {
        BendBracketTuning.firstRowCenter + Double(index) * BendBracketTuning.rowPitch
    }

    public static func lineTop(count: Int) -> Double {
        guard count > 0 else { return rowCenter(0) }
        return rowCenter(0) - BendBracketTuning.rowPitch * BendBracketTuning.linePad
    }

    public static func lineBottom(count: Int) -> Double {
        let last = max(count, 1) - 1
        return rowCenter(last) + BendBracketTuning.rowPitch * BendBracketTuning.linePad
    }

    /// 1 on the flat of the bracket, 0 outside it, smooth across the shoulders.
    /// `u` is the signed distance from the center in units of the half-width.
    public static func bracket(_ u: Double, shoulder: Double = BendBracketTuning.shoulder) -> Double {
        guard u.isFinite else { return 0 }
        let au = abs(u)
        if au >= 1 { return 0 }
        let span = min(max(shoulder, 0.05), 0.95)
        let flat = 1 - span
        if au <= flat { return 1 }
        let t = (1 - au) / span
        return t * t * (3 - 2 * t)
    }

    /// Settled reach when `halfWidth` is the settled half. A stretched bracket
    /// pulls back in, the way a bead of tension thins as it lengthens.
    /// Below the settled width the reach stays put, so a short overshoot does
    /// not flare wider than the row.
    public static func reach(halfWidth: Double) -> Double {
        let width = max(halfWidth, BendBracketTuning.settledHalf)
        guard width > 0 else { return 0 }
        let pull = BendBracketTuning.settledHalf / width
        return BendBracketTuning.settledReach * pull.squareRoot()
    }

    /// One seeded shimmer sample in −1…1. The same seed and index always match.
    /// At rest the model multiplies this by an envelope of 0, so the idle line
    /// does not depend on the seed.
    public static func shimmer(seed: UInt64, index: Int) -> Double {
        let mixed = seed ^ (UInt64(index) &* 0x9E37_79B9_7F4A_7C15)
        var rng = SeededRandom(seed: mixed)
        return rng.uniform(-1...1)
    }

    /// The stroke, from the top of the spine to the bottom. `shimmer` is the
    /// 0…1 envelope. The points are in page coordinates, y down.
    public static func samples(
        pose: BendBracketPose,
        seed: UInt64,
        shimmer envelope: Double,
        count: Int = BendBracketTuning.sampleCount,
        lineTop: Double,
        lineBottom: Double
    ) -> [Vec2] {
        let n = max(count, 2)
        let span = lineBottom - lineTop
        guard span.isFinite, span > 0 else { return [] }
        let half = max(pose.halfWidth, 1)
        let amount = envelope.isFinite ? envelope : 0
        var points: [Vec2] = []
        points.reserveCapacity(n)
        for index in 0..<n {
            let t = Double(index) / Double(n - 1)
            let y = lineTop + span * t
            let u = (y - pose.center) / half
            let along = bracket(u)
            let wobble = amount * BendBracketTuning.shimmerAmplitude * shimmer(seed: seed, index: index)
            let x = BendBracketTuning.lineX + pose.reach * along + wobble
            points.append(Vec2(x, y))
        }
        return points
    }

    /// The last section whose top has reached the anchor. `visibleTops` are
    /// y positions in the viewport: a section at the top of the scroll view is 0,
    /// and scrolling up makes that number fall.
    public static func index(visibleTops tops: [Double], anchor: Double) -> Int {
        guard !tops.isEmpty else { return 0 }
        let mark = anchor.isFinite ? anchor : 0
        var chosen = 0
        for (index, top) in tops.enumerated() where top.isFinite && top <= mark {
            chosen = index
        }
        return chosen
    }

    /// `scrollOffset` is how far the article has moved up. A section turns on
    /// once its origin passes `scrollOffset + anchor`.
    public static func index(scrollOffset: Double, origins: [Double], anchor: Double) -> Int {
        guard !origins.isEmpty else { return 0 }
        let offset = scrollOffset.isFinite ? scrollOffset : 0
        let mark = offset + (anchor.isFinite ? anchor : 0)
        var chosen = 0
        for (index, origin) in origins.enumerated() where origin.isFinite && origin <= mark {
            chosen = index
        }
        return chosen
    }

    /// An offset that has just brought `index` across the anchor, and has not
    /// yet brought the next section across it.
    public static func offset(forSelection index: Int, origins: [Double], anchor: Double) -> Double {
        guard index > 0, index < origins.count else { return 0 }
        let mark = anchor.isFinite ? anchor : 0
        return max(0, origins[index] - mark + 1)
    }
}
