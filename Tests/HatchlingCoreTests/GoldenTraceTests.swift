import Foundation
import Testing
@testable import HatchlingThemeMorphCore

/// Eight-decimal trace shared with `webports/hatchling-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum HatchlingGolden {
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

    static func rgb(_ color: HatchRGB) -> String {
        "\(fmt(color.red)) \(fmt(color.green)) \(fmt(color.blue))"
    }

    static func make() -> String {
        let ember = HatchlingTuning.sampleThemes[0].background
        let frost = HatchlingTuning.sampleThemes[1].background
        var lines = [
            "v1",
            "scene \(fmt(HatchlingTuning.sceneWidth)) \(fmt(HatchlingTuning.sceneHeight))",
            "wipe \(fmt(HatchlingTuning.wipeDuration)) travel \(fmt(HatchlingTuning.wordTravel))",
            "squash \(fmt(HatchlingTuning.squashStiffness)) \(fmt(HatchlingTuning.squashDamping)) \(fmt(HatchlingTuning.squashKick)) \(fmt(HatchlingTuning.squashGain))",
            "tilt \(fmt(HatchlingTuning.tiltStiffness)) \(fmt(HatchlingTuning.tiltDamping)) \(fmt(HatchlingTuning.parallaxGain))",
            "sin \(fmt(HatchlingMath.sin(0))) \(fmt(HatchlingMath.sin(HatchlingMath.halfPi))) \(fmt(HatchlingMath.sin(HatchlingMath.pi)))",
            "oklab \(rgb(HatchlingMath.oklabLerp(ember, frost, 0.5)))",
            "linear \(rgb(HatchlingMath.linearLerp(ember, frost, 0.5)))",
            "reel \(HatchlingReel.totalFrames) \(fmt(HatchlingReel.duration))",
        ]
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = HatchlingModel(seed: HatchlingTuning.defaultSeed)
        func snap(_ tag: String, _ current: HatchlingModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [HatchlingEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        note("s", model.select(1))
        snap("s", model)
        for _ in 0..<8 {
            note("s", model.step(HatchlingReel.dt))
            snap("s", model)
        }
        model.setDrag(Vec2(48, -20))
        for _ in 0..<6 {
            note("s", model.step(HatchlingReel.dt))
            snap("s", model)
        }
        model.setDrag(nil)
        note("s", model.step(HatchlingReel.dt))
        snap("s", model)
        var reduced = HatchlingModel(seed: 7, reduceMotion: true)
        note("r", reduced.select(3))
        snap("r", reduced)
        for _ in 0..<6 {
            note("r", reduced.step(HatchlingReel.dt))
            snap("r", reduced)
        }
        reduced.setDrag(Vec2(30, 30))
        note("r", reduced.step(HatchlingReel.dt))
        snap("r", reduced)
        return lines
    }

    private static func reel() -> [String] {
        let frames = [0, 24, 40, 93, 110, 189, 285, 320]
        return frames.map { frame in
            let model = HatchlingReel.model(at: Double(frame) * HatchlingReel.dt)
            return "f \(frame) \(body(model))"
        }
    }

    private static func body(_ model: HatchlingModel) -> String {
        let frame = model.frame
        let shard = frame.shards.first
        let gem = frame.gems.first
        return [
            "\(model.fromIndex)",
            "\(model.toIndex)",
            fmt(frame.wipe),
            rgb(frame.backgroundMix),
            fmt(frame.words[0].center.x),
            fmt(frame.words[0].opacity),
            fmt(frame.words[1].center.x),
            fmt(frame.words[1].opacity),
            fmt(frame.creature.scaleX),
            fmt(frame.creature.scaleY),
            fmt(frame.creature.blink),
            fmt(frame.tilt.x),
            fmt(frame.tilt.y),
            fmt(shard?.x ?? 0),
            fmt(shard?.y ?? 0),
            "\(gem?.shape ?? -1)",
            fmt(gem?.scale ?? 0),
            rgb(gem?.tint ?? HatchRGB(0, 0, 0)),
            frame.wipes ? "1" : "0",
            model.reduceMotion ? "1" : "0",
        ].joined(separator: " ")
    }

    private static func describe(_ event: HatchlingEvent) -> String {
        switch event {
        case .selected(let name): "selected \(name)"
        case .settled: "settled"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct HatchlingGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = HatchlingGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: HatchlingGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: HatchlingGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: HatchlingGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
    }
}
