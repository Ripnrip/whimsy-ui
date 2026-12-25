import Foundation
import Testing
@testable import PopUpCardCore

enum PopUpGolden {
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
        var lines = ["v1"]
        for deg in [0.0, 30, 45, 90, 135, 180] {
            let theta = deg * .pi / 180
            let tip = PopUpCardGeometry.vFoldRibTip(cardAngle: theta, rib: 40)
            lines.append("rib \(Int(deg)) \(fmt(tip.x)) \(fmt(tip.y)) \(fmt(tip.z)) \(fmt(PopUpCardGeometry.vFoldAngle(cardAngle: theta)))")
            let sky = PopUpCardGeometry.villageLayers[0]
            lines.append("par \(Int(deg)) \(fmt(PopUpCardGeometry.parallelAngle(cardAngle: theta, distance: sky.distance, height: sky.height)))")
        }
        let posed = PopUpCardGeometry.pose(
            spec: PopUpCardGeometry.villageLayers[2],
            cardAngle: .pi / 2,
            lampAngle: 0.72,
            shadowStrength: 0.72
        )
        lines.append("pose \(fmt(posed.angle)) \(fmt(posed.corners[2].x)) \(fmt(posed.corners[2].z)) \(fmt(posed.shadowOpacity))")
        let cues = PopUpCardModel.flickerSchedule(seed: PopUpCardTuning.defaultSeed, count: 7)
        let flick = cues.map { "\($0.index):\(fmt($0.at))" }.joined(separator: " ")
        lines.append("flick \(flick)")
        lines.append("ink \(fmt(PopUpCardModel.inkProgress(elapsed: 1.3, speed: 1, open: true))) \(fmt(PopUpCardModel.inkProgress(elapsed: 9, speed: 1, open: true))) \(fmt(PopUpCardModel.inkProgress(elapsed: 1, speed: 1, open: false)))")
        let flake = PopUpCardModel.snowParticles(seed: PopUpCardTuning.defaultSeed, time: 1.25, amount: 1)[0]
        lines.append("snow \(fmt(flake.x)) \(fmt(flake.y)) \(fmt(flake.z))")
        let model = PopUpCardReel.model(at: 5.5)
        lines.append("reel \(fmt(model.cardAngle)) \(fmt(model.pull)) \(fmt(model.inkElapsed)) \(model.phase.rawValue)")
        let arc = PopUpCardModel.arcPoint(pull: model.pull, cardAngle: model.cardAngle, wobble: model.wobble)
        lines.append("arc \(fmt(arc.x)) \(fmt(arc.y)) \(fmt(arc.z))")
        return lines.joined(separator: "\n") + "\n"
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct PopUpGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = PopUpGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: PopUpGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: PopUpGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: PopUpGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("rib 90"))
    }
}
