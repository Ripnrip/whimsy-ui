import Foundation

/// Layout, rubber-band, momentum projection, stagger and blob bounds.
/// The web port copies these formulas so a golden trace matches at eight decimals.
public enum LiquidTabMath {
    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }
    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }
    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    /// rubberband(overshoot, dim, c = 0.55) = (overshoot * dim * c) / (dim + c * |overshoot|)
    public static func rubberband(_ overshoot: Double, dim: Double, c: Double = LiquidTabTuning.rubberbandC) -> Double {
        guard overshoot.isFinite, dim.isFinite else { return 0 }
        let d = max(dim, 1e-6)
        let coeff = max(c, 0)
        return (overshoot * d * coeff) / (d + coeff * abs(overshoot))
    }

    /// project(v) = (v/1000) * 0.998 / (1 - 0.998). Velocity is points per second.
    public static func project(_ velocity: Double) -> Double {
        guard velocity.isFinite else { return 0 }
        let d = LiquidTabTuning.deceleration
        return (velocity / 1000) * d / (1 - d)
    }

    /// Ease-out for entering and exiting: cubic approximation of (0.23, 1, 0.32, 1).
    public static func easeOut(_ t: Double) -> Double {
        let x = clamp01(t)
        return 1 - pow(1 - x, 3)
    }

    /// Ease-in-out for on-screen moves and morphs: approximation of (0.77, 0, 0.175, 1).
    public static func easeInOut(_ t: Double) -> Double {
        let x = clamp01(t)
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }

    /// iOS sheet curve, approximated as a smoothstep-like ease over 0…1.
    public static func sheetEase(_ t: Double) -> Double {
        let x = clamp01(t)
        return x * x * (3 - 2 * x)
    }

    /// Non-uniform stagger in 30…80 ms. Index 0 is nearest the search side.
    public static func staggerDelay(order: Int, count: Int) -> Double {
        let n = max(count, 1)
        let i = clamp(Double(order), 0, Double(n - 1))
        if n == 1 { return LiquidTabTuning.staggerMin }
        let u = i / Double(n - 1)
        // Slight ease so neighbouring delays are not a flat step.
        let shaped = u * u * (3 - 2 * u)
        return lerp(LiquidTabTuning.staggerMin, LiquidTabTuning.staggerMax, shaped)
    }

    public static func tabSlotWidth(barWidth: Double, count: Int) -> Double {
        barWidth / Double(max(count, 1))
    }

    public static func tabCenterX(index: Int, barX: Double, barWidth: Double, count: Int) -> Double {
        let slot = tabSlotWidth(barWidth: barWidth, count: count)
        return barX + slot * (Double(index) + 0.5)
    }

    public static func blobWidth(barWidth: Double, count: Int) -> Double {
        max(28, tabSlotWidth(barWidth: barWidth, count: count) - LiquidTabTuning.blobPadX * 2)
    }

    public static func restEdges(index: Int, barX: Double, barWidth: Double, count: Int) -> (left: Double, right: Double) {
        let width = blobWidth(barWidth: barWidth, count: count)
        let center = tabCenterX(index: index, barX: barX, barWidth: barWidth, count: count)
        return (center - width / 2, center + width / 2)
    }

    public static func nearestTab(x: Double, barX: Double, barWidth: Double, count: Int) -> Int {
        let n = max(count, 1)
        var best = 0
        var bestDist = Double.infinity
        for i in 0..<n {
            let d = abs(x - tabCenterX(index: i, barX: barX, barWidth: barWidth, count: n))
            if d < bestDist {
                bestDist = d
                best = i
            }
        }
        return best
    }

    /// Finger x mapped onto the bar, rubber-banded past the first and last tab centres.
    public static func draggedCenter(
        fingerX: Double,
        barX: Double,
        barWidth: Double,
        count: Int
    ) -> Double {
        let n = max(count, 1)
        let first = tabCenterX(index: 0, barX: barX, barWidth: barWidth, count: n)
        let last = tabCenterX(index: n - 1, barX: barX, barWidth: barWidth, count: n)
        let dim = max(barWidth, 1)
        if fingerX < first {
            return first + rubberband(fingerX - first, dim: dim)
        }
        if fingerX > last {
            return last + rubberband(fingerX - last, dim: dim)
        }
        return fingerX
    }

    public static func leadingResponse(response: Double, stretch: Double) -> Double {
        let s = clamp(stretch, 0, LiquidTabTuning.maxBlobStretch)
        return max(LiquidTabTuning.minSpringResponse, response * (1 - 0.52 * s))
    }

    public static func trailingResponse(response: Double, stretch: Double) -> Double {
        let s = clamp(stretch, 0, LiquidTabTuning.maxBlobStretch)
        return min(LiquidTabTuning.maxSpringResponse, response * (1 + 0.85 * s))
    }

    public static func stretchBounds(restWidth: Double, stretch: Double) -> (min: Double, max: Double) {
        let rest = max(restWidth, 1)
        let s = clamp(stretch, 0, LiquidTabTuning.maxBlobStretch)
        return (rest * 0.86, rest * (1 + s))
    }

    /// Keep the blob from inverting or growing past the stretch cap.
    public static func constrainEdges(left: Double, right: Double, restWidth: Double, stretch: Double) -> (left: Double, right: Double) {
        let bounds = stretchBounds(restWidth: restWidth, stretch: stretch)
        var lo = left
        var hi = right
        if hi < lo { swap(&lo, &hi) }
        var width = hi - lo
        let mid = (lo + hi) / 2
        if width < bounds.min {
            width = bounds.min
        } else if width > bounds.max {
            width = bounds.max
        }
        return (mid - width / 2, mid + width / 2)
    }

    public static func accessibilityTabLabel(title: String, index: Int, count: Int, selected: Bool, badge: Int?) -> String {
        var parts = ["\(title), tab \(index + 1) of \(count)"]
        if selected { parts.append("selected") }
        if let badge, badge > 0 {
            parts.append(badge == 1 ? "1 alert" : "\(badge) alerts")
        }
        return parts.joined(separator: ", ")
    }
}
