import Foundation

/// The golden trace shared with `webports/motionkit-core.mjs`.
public enum MotionKitTrace {
    public static func golden() -> String {
        var lines = [
            "v1",
            "preset snappy \(MotionFormat.fixed(MotionKitTuning.snappyResponse)) \(MotionFormat.fixed(MotionKitTuning.snappyDamping))",
            "preset smooth \(MotionFormat.fixed(MotionKitTuning.smoothResponse)) \(MotionFormat.fixed(MotionKitTuning.smoothDamping))",
            "preset bouncy \(MotionFormat.fixed(MotionKitTuning.bouncyResponse)) \(MotionFormat.fixed(MotionKitTuning.bouncyDamping))",
            "dock \(MotionFormat.fixed(MotionKitTuning.dockPeak)) \(MotionFormat.fixed(MotionKitTuning.dockInfluence))",
            "trail \(MotionFormat.fixed(MotionKitTuning.trailWidth)) \(MotionFormat.fixed(MotionKitTuning.trailHeight)) \(MotionFormat.fixed(MotionKitTuning.trailRadius)) \(MotionFormat.fixed(MotionKitTuning.trailDuration))",
            springLine("bouncy", response: MotionKitTuning.bouncyResponse, damping: MotionKitTuning.bouncyDamping),
            springLine("smooth", response: MotionKitTuning.smoothResponse, damping: MotionKitTuning.smoothDamping),
            dockLine(),
            trailLine(),
            scrambleLine(),
        ]
        lines.append(contentsOf: rollLines())
        return lines.joined(separator: "\n") + "\n"
    }

    private static func springLine(_ name: String, response: Double, damping: Double) -> String {
        var spring = MotionSpring(value: 0, velocity: 0, response: response, damping: damping)
        var parts = ["spring", name, MotionFormat.fixed(spring.value)]
        for _ in 0..<18 {
            spring.step(toward: 1, dt: 1.0 / 60)
            parts.append(MotionFormat.fixed(spring.value))
        }
        return parts.joined(separator: " ")
    }

    private static func dockLine() -> String {
        let distances = [-160.0, -140.0, -70.0, 0.0, 70.0, 140.0, 160.0]
        let scales = distances.map { MotionFormat.fixed(MotionDockMath.scale(distance: $0)) }
        return "dockcurve " + scales.joined(separator: " ")
    }

    private static func trailLine() -> String {
        let times = [0.0, 0.6, 1.2, 1.8, 2.4, 4.8]
        var parts = ["trailpos"]
        for time in times {
            let sample = MotionTrail.sample(
                width: MotionKitTuning.trailWidth,
                height: MotionKitTuning.trailHeight,
                radius: MotionKitTuning.trailRadius,
                time: time,
                duration: MotionKitTuning.trailDuration
            )
            parts.append(MotionFormat.fixed(sample.x))
            parts.append(MotionFormat.fixed(sample.y))
        }
        return parts.joined(separator: " ")
    }

    private static func scrambleLine() -> String {
        let frames = MotionScramble.sequence(target: "LUMEN", steps: 6, seed: MotionKitTuning.scrambleSeed)
        return "scramble \(String(MotionKitTuning.scrambleSeed, radix: 16)) LUMEN " + frames.joined(separator: "|")
    }

    private static func rollLines() -> [String] {
        [
            roll("decimal", from: 99, to: 100),
            roll("decimal", from: -99, to: -100),
            roll("decimal", from: 5, to: -12),
            roll("currency", from: 99, to: 100),
            roll("percent", from: 99, to: 100),
        ]
    }

    private static func roll(_ style: String, from: Double, to: Double) -> String {
        let format = MotionNumberFormat(rawValue: style) ?? .decimal
        let plan = MotionNumber.plan(from: from, to: to, style: format)
        let pairs = plan.columns.map { token($0.from) + token($0.to) }.joined(separator: " ")
        return "roll \(style) \(trim(from)) \(trim(to)) \(pairs)"
    }

    private static func token(_ glyph: String) -> String {
        glyph == " " ? "_" : glyph
    }

    private static func trim(_ value: Double) -> String {
        String(Int(value.rounded()))
    }
}
