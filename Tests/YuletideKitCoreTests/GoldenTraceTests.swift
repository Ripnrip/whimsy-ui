import Foundation
import Testing
@testable import YuletideKitCore

/// Eight-decimal trace shared with `webports/yuletidekit-core.mjs`.
enum YuletideGolden {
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
        var lines = [
            "v1",
            "sin \(fmt(YuletideMath.sin(0))) \(fmt(YuletideMath.sin(YuletideMath.halfPi))) \(fmt(YuletideMath.sin(YuletideMath.pi)))",
            "snow \(YuletideTuning.snowMaxFlakes) gravity \(fmt(YuletideTuning.snowGravity))",
            "globe \(fmt(YuletideTuning.globeRadius)) flakes \(YuletideTuning.globeFlakes)",
            "candy \(fmt(YuletideCandy.phase(progress: 0.35, time: 1.2)))",
            "twinkle \(fmt(YuletideLights.intensity(bulb: 2, time: 0.4, pattern: .chase, speed: 1)))",
        ]
        var snow = YuletideSnowField(seed: YuletideTuning.defaultSeed, density: 0.5, wind: 0.2)
        lines.append("s0 \(fmt(snow.flakes[0].x)) \(fmt(snow.flakes[0].y)) \(snow.flakes.count)")
        for _ in 0..<12 { snow.step(1.0 / 60.0) }
        lines.append("s1 \(fmt(snow.flakes[0].x)) \(fmt(snow.flakes[0].y)) \(fmt(snow.meanSpeed))")

        var globe = YuletideGlobe(seed: YuletideTuning.defaultSeed)
        globe.shake(dx: 36, dy: -20)
        lines.append("g0 \(fmt(globe.meanSpeed)) \(fmt(globe.flakes[0].x)) \(fmt(globe.flakes[0].y))")
        for _ in 0..<20 { globe.step(1.0 / 60.0) }
        lines.append("g1 \(fmt(globe.meanSpeed)) \(fmt(globe.shakeEnergy))")

        var ornament = YuletideOrnament()
        ornament.toggle()
        for _ in 0..<15 { ornament.step(1.0 / 60.0) }
        lines.append("o \(fmt(ornament.pendulum.theta)) \(fmt(ornament.pendulum.omega)) \(ornament.isOn ? 1 : 0)")

        var gift = YuletideGift(seed: 4)
        _ = gift.beginUntie()
        for _ in 0..<50 { gift.step(1.0 / 60.0) }
        lines.append("u \(gift.phase.name) \(fmt(gift.untie)) \(fmt(gift.lid)) \(gift.confetti.count)")

        let eve = YuletideCountdown.snapshot(now: YuletideCountdown.date(year: 2026, month: 12, day: 24, hour: 18, minute: 30, second: 15))
        lines.append("c24 \(eve.days) \(eve.hours) \(eve.minutes) \(eve.seconds)")
        let day = YuletideCountdown.snapshot(now: YuletideCountdown.date(year: 2026, month: 12, day: 25, hour: 8))
        lines.append("c25 \(day.isChristmasDay ? 1 : 0)")
        let next = YuletideCountdown.snapshot(now: YuletideCountdown.date(year: 2026, month: 12, day: 26))
        lines.append("c26 \(next.days) \(next.targetYear)")

        var advent = YuletideAdvent(now: YuletideCountdown.date(year: 2026, month: 12, day: 12))
        lines.append("a \(advent.unlockedThrough()) \(advent.isLocked(13) ? 1 : 0)")
        _ = advent.tap(12)
        lines.append("a2 \(advent.state(of: 12).rawValue)")

        var stars = YuletideStars()
        stars.setRating(4)
        lines.append("r \(stars.rating) \(stars.accessibilityValue)")

        var pillars = YuletidePillars()
        pillars.step(0.5)
        pillars.drag(x: 48)
        lines.append("p \(fmt(pillars.sample(x: 48, y: 90)))")

        return lines.joined(separator: "\n") + "\n"
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct YuletideGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = YuletideGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: YuletideGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: YuletideGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: YuletideGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("c25 1"))
        #expect(got.contains("Day") == false)
    }
}
