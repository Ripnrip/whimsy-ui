import Foundation
import Testing
@testable import CraneDropCore

/// Eight-decimal trace shared with `webports/cranedrophero-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum CraneGolden {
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
        var pendulum = CranePendulum(theta: 0.7, omega: 0, length: 200)
        let e0 = pendulum.energy
        for _ in 0..<5 { pendulum.step(0.1) }
        let e1 = pendulum.energy
        for _ in 0..<20 { pendulum.step(0.1) }
        let e2 = pendulum.energy
        var cable = CranePendulum(theta: 0.2, omega: 0.1, length: 80)
        cable.tweenLength(to: 200, duration: 1)
        for _ in 0..<5 { cable.step(0.1) }
        let layout = CraneWord.layout(word: "ONYX")
        let seated = CraneDropModel(reduceMotion: true)
        let cableEnd = seated.segments.first { $0.role == .cable }
        var lines = [
            "v1",
            "dt \(fmt(CraneDropReel.dt))",
            "gravity \(fmt(CraneTuning.gravity)) damp \(fmt(CraneTuning.damping))",
            "jib \(fmt(CraneTuning.jibStart)) \(fmt(CraneTuning.jibDuration)) sway \(fmt(CraneTuning.swayUntil)) drop \(fmt(CraneTuning.dropDuration))",
            "slot \(fmt(layout.slot.x)) \(fmt(layout.slot.y)) trolley \(fmt(layout.slot.x - CraneTuning.mastX))",
            "sin \(fmt(CraneMath.sin(0))) \(fmt(CraneMath.sin(CraneMath.halfPi))) \(fmt(CraneMath.sin(CraneMath.pi)))",
            "atan \(fmt(CraneMath.atan(0))) \(fmt(CraneMath.atan(1))) \(fmt(CraneMath.atan(-0.5)))",
            "ease \(fmt(CraneMath.easeOutCubic(0))) \(fmt(CraneMath.easeOutCubic(0.5))) \(fmt(CraneMath.easeOutCubic(1)))",
            "energy \(fmt(e0)) \(fmt(e1)) \(fmt(e2))",
            "cable \(fmt(cable.length)) \(fmt(cable.theta)) \(fmt(cable.clock))",
            "lattice \(seated.segments.count) \(fmt(cableEnd?.x2 ?? 0)) \(fmt(cableEnd?.y2 ?? 0))",
            "vein \(fmt(seated.veins[0].x0)) \(fmt(seated.veins[0].y0)) \(fmt(seated.veins[0].x1))",
            "reel \(CraneDropReel.totalFrames) \(fmt(CraneDropReel.duration))",
            "word \(layout.text) \(layout.stoneIndex)",
        ]
        for frame in [0, 18, 48, 110, 160, 200, 310, CraneDropReel.motionFrames - 1, CraneDropReel.reduceStart] {
            lines.append("f \(frame) \(body(CraneDropReel.model(atFrame: frame)))")
        }
        lines.append(contentsOf: drag())
        return lines.joined(separator: "\n") + "\n"
    }

    private static func drag() -> [String] {
        var model = CraneDropModel(seed: 5)
        var lines = ["d 0 \(body(model))"]
        for _ in 0..<12 { _ = model.step(CraneDropReel.dt) }
        model.beginDrag(at: model.pivot.x + 100)
        for _ in 0..<8 { _ = model.step(CraneDropReel.dt) }
        lines.append("d held \(body(model))")
        _ = model.endDrag()
        for _ in 0..<20 { _ = model.step(CraneDropReel.dt) }
        lines.append("d drop \(body(model))")
        return lines
    }

    private static func body(_ model: CraneDropModel) -> String {
        [
            model.phase.name,
            fmt(model.theta),
            fmt(model.omega),
            fmt(model.cableLength),
            fmt(model.jibAngle),
            fmt(model.scroll),
            fmt(model.reveal),
            fmt(model.blockCenter.x),
            fmt(model.blockCenter.y),
            fmt(model.energy),
            fmt(model.marqueeOffset),
            fmt(model.shown(model.stats[0])),
            model.phase == .seated ? "1" : "0",
            fmt(model.dropAt),
            model.reduceMotion ? "1" : "0",
        ].joined(separator: " ")
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct CraneGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = CraneGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: CraneGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: CraneGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: CraneGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("seated"))
        #expect(got.contains("\nd held "))
    }
}
