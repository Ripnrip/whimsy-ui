import Foundation
import Testing
@testable import LiquidPillarsCore

/// Eight-decimal trace shared with `webports/liquidpillars-core.mjs`.
enum LiquidPillarsGolden {
    static func fmt(_ x: Double) -> String {
        guard x.isFinite else { return "nan" }
        let negative = x < 0
        let rounded = (abs(x) * 100_000_000 + 0.5).rounded(.down)
        let whole = (rounded / 100_000_000).rounded(.down)
        var frac = (rounded - whole * 100_000_000).rounded(.toNearestOrAwayFromZero)
        var wholeOut = whole
        if frac >= 100_000_000 {
            frac -= 100_000_000
            wholeOut += 1
        }
        let digits = String(format: "%08d", Int(frac))
        return "\(negative ? "-" : "")\(Int(wholeOut)).\(digits)"
    }

    static func make() -> String {
        let size = Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight)
        var lines = [
            "v1",
            "sin \(fmt(LiquidPillarsMath.sin(0))) \(fmt(LiquidPillarsMath.sin(LiquidPillarsMath.halfPi))) \(fmt(LiquidPillarsMath.sin(LiquidPillarsMath.pi)))",
            "hash \(fmt(LiquidPillarsMath.hash2(3, 7))) \(fmt(LiquidPillarsMath.hash2(-2, 11)))",
            "noise \(fmt(LiquidPillarsMath.valueNoise(1.25, 4.5))) \(fmt(LiquidPillarsMath.fbm(0.4, 1.1)))",
        ]
        for palette in LiquidPillarsPalette.allCases {
            var config = LiquidPillarsConfiguration.default
            config.palette = palette
            let sample = LiquidPillarsMath.sampleField(x: 96, y: 360, time: 1.25, ripples: [], config: config)
            lines.append(
                "p \(palette.rawValue) \(fmt(sample.height)) \(fmt(sample.nx)) \(fmt(sample.ny)) \(fmt(sample.nz)) \(fmt(sample.specular)) \(fmt(sample.red)) \(fmt(sample.green)) \(fmt(sample.blue))"
            )
        }
        for profile in LiquidPillarsApertureProfile.allCases {
            for count in [3, 7, 9] {
                var config = LiquidPillarsConfiguration.default
                config.apertureProfile = profile
                config.pillarCount = count
                let frames = pillarFrames(in: size, config: config)
                let first = frames[0]
                let last = frames[frames.count - 1]
                lines.append(
                    "l \(profile.rawValue) \(count) \(fmt(first.x)) \(fmt(first.y)) \(fmt(first.width)) \(fmt(first.height)) \(fmt(first.cornerRadius)) \(fmt(last.x)) \(fmt(last.y)) \(fmt(last.height))"
                )
            }
        }
        var field = RippleField()
        field.inject(x: 110, y: 420, amplitude: 1, at: 0)
        var config = LiquidPillarsConfiguration.default
        let early = LiquidPillarsMath.sampleField(x: 180, y: 420, time: 0.45, ripples: field.ripples, config: config)
        field.step(dt: 0.1, viscosity: config.viscosity)
        let later = LiquidPillarsRippleField.influence(
            x: 180, y: 420, time: 0.9, ripple: LiquidRipple(x: 110, y: 420, birth: 0, amplitude: 1), config: config
        )
        lines.append("r \(fmt(early.height)) \(fmt(early.specular)) \(fmt(later)) \(field.ripples.count)")
        var damped = DampedValue(value: 0, target: 1, viscosity: 0.45)
        for _ in 0..<30 { damped.step(dt: 1.0 / 60.0) }
        lines.append("d \(fmt(damped.value)) \(fmt(damped.target))")
        config.pillarCount = 40
        config.clamp()
        lines.append("c \(config.pillarCount) \(fmt(config.waveSpeed))")
        return lines.joined(separator: "\n") + "\n"
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}
