import Foundation
import Testing
@testable import BendBracketCore

/// Eight-decimal trace shared with `webports/bendbracket-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum BendBracketGolden {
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
            "dt \(fmt(BendBracketReel.dt))",
            "spring \(fmt(BendBracketTuning.stiffness)) \(fmt(BendBracketTuning.dampingRatio)) \(fmt(BendBracketTuning.widthStiffness)) \(fmt(BendBracketTuning.widthDamping))",
            "kick \(fmt(BendBracketTuning.impulseGain)) \(fmt(BendBracketTuning.maxImpulse)) \(fmt(BendBracketTuning.stretchGain))",
            "bracket \(fmt(BendBracketTuning.lineX)) \(fmt(BendBracketTuning.settledHalf)) \(fmt(BendBracketTuning.settledReach)) \(fmt(BendBracketTuning.shoulder))",
            "rows \(fmt(BendBracketTuning.firstRowCenter)) \(fmt(BendBracketTuning.rowPitch)) \(BendBracketTuning.sampleCount)",
            "fade \(fmt(BendBracketTuning.crossfadeDuration))",
            "shimmer \(fmt(BendBracketMath.shimmer(seed: 54, index: 0))) \(fmt(BendBracketMath.shimmer(seed: 54, index: 40)))",
            "bracketShape \(fmt(BendBracketMath.bracket(0))) \(fmt(BendBracketMath.bracket(0.85))) \(fmt(BendBracketMath.bracket(1.2)))",
            "reel \(BendBracketReel.totalFrames) \(fmt(BendBracketReel.duration))",
        ]
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = BendBracketModel(seed: 54)
        func snap(_ tag: String, _ current: BendBracketModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [BendBracketEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        note("s", model.select(3))
        snap("s", model)
        for _ in 0..<14 {
            model.step(BendBracketReel.dt)
            snap("s", model)
        }
        note("s", model.setScroll(BendBracketMath.offset(
            forSelection: 5,
            origins: BendBracketArticle.origins,
            anchor: BendBracketTuning.scrollAnchor
        )))
        snap("s", model)
        var reduced = BendBracketModel(seed: 54, reduceMotion: true)
        note("r", reduced.select(3))
        snap("r", reduced)
        for _ in 0..<8 {
            reduced.step(BendBracketReel.dt)
            snap("r", reduced)
        }
        reduced.setReduceMotion(true)
        snap("r", reduced)
        return lines
    }

    private static func reel() -> [String] {
        let frames = BendBracketReel.stills.map(\.frame) + [0, 28, 29, 168, BendBracketReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            lines.append("f \(frame) \(body(BendBracketReel.model(atFrame: frame)))")
        }
        return lines
    }

    private static func body(_ model: BendBracketModel) -> String {
        let points = model.strokes.first.map { model.samples(for: $0) } ?? []
        func sample(_ index: Int) -> String {
            guard index >= 0, index < points.count else { return "\(fmt(0)) \(fmt(0))" }
            return "\(fmt(points[index].x)) \(fmt(points[index].y))"
        }
        let second = model.strokes.count > 1 ? model.strokes[1] : nil
        return [
            "\(model.selection)",
            fmt(model.center),
            fmt(model.centerVelocity),
            fmt(model.halfWidth),
            fmt(model.reach),
            fmt(model.shimmerEnvelope),
            fmt(model.emphasis(at: 0)),
            fmt(model.emphasis(at: 3)),
            fmt(model.scrollOffset),
            fmt(model.fadeProgress),
            model.reduceMotion ? "1" : "0",
            "\(model.strokes.count)",
            fmt(model.strokes.first?.opacity ?? 0),
            fmt(model.strokes.first?.center ?? 0),
            fmt(second?.opacity ?? 0),
            fmt(second?.center ?? 0),
            sample(0),
            sample(40),
            sample(points.count - 1),
        ].joined(separator: " ")
    }

    private static func describe(_ event: BendBracketEvent) -> String {
        switch event {
        case .tick: "tick"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct BendBracketGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = BendBracketGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: BendBracketGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: BendBracketGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: BendBracketGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("s e tick"))
        #expect(got.contains("r e tick"))
        #expect(got.contains(" f ") == false)
    }
}
