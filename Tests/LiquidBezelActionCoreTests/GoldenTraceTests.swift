import Foundation
import Testing
@testable import LiquidBezelActionCore

/// Eight-decimal trace shared with `webports/liquidbezel-core.mjs`.
enum LiquidBezelGolden {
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
            "dt \(fmt(LiquidBezelReel.dt))",
            "liquid \(fmt(LiquidBezelTuning.defaultLiquid))",
            "neck \(fmt(LiquidBezelTuning.defaultNeckThickness)) snap \(fmt(LiquidBezelGoo.snapProgress(liquid: 0.55)))",
            "spring \(fmt(LiquidBezelTuning.popResponse)) \(fmt(LiquidBezelTuning.popDamping)) \(fmt(LiquidBezelTuning.retractResponse)) \(fmt(LiquidBezelTuning.retractDamping))",
            "stiffness \(fmt(LiquidBezelTuning.stiffness(response: 0.4))) \(fmt(LiquidBezelTuning.stiffness(response: 0.32)))",
            "hold \(fmt(LiquidBezelTuning.holdArm)) \(fmt(LiquidBezelTuning.holdFillDuration)) \(fmt(LiquidBezelTuning.holdReleaseDuration))",
            "idle \(fmt(LiquidBezelTuning.idleTimeout))",
            "phone \(fmt(LiquidBezelTuning.phoneX)) \(fmt(LiquidBezelTuning.phoneY)) \(fmt(LiquidBezelTuning.phoneWidth)) \(fmt(LiquidBezelTuning.phoneHeight))",
            "button \(fmt(LiquidBezelTuning.buttonCenter.x)) \(fmt(LiquidBezelTuning.buttonCenter.y))",
            "reel \(LiquidBezelReel.totalFrames) \(fmt(LiquidBezelReel.duration))",
        ]
        lines += neckSamples()
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func neckSamples() -> [String] {
        var lines: [String] = []
        for p in [0.0, 0.2, 0.4, 0.55, 0.7, 0.85, 1.0] {
            let w = LiquidBezelGoo.neckWidth(progress: p, liquid: 0.55, thickness: 16)
            lines.append("n \(fmt(p)) \(fmt(w))")
        }
        return lines
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = LiquidBezelModel()
        func snap(_ tag: String, _ current: LiquidBezelModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [LiquidBezelEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        note("s", model.pressDown())
        snap("s", model)
        note("s", model.pressUp())
        snap("s", model)
        for _ in 0..<18 {
            note("s", model.step(LiquidBezelReel.dt))
            snap("s", model)
        }
        note("s", model.pressDown())
        note("s", model.pressUp())
        snap("s", model)
        for _ in 0..<10 {
            _ = model.step(LiquidBezelReel.dt)
            snap("s", model)
        }
        var reduced = LiquidBezelModel(reduceMotion: true)
        note("r", reduced.activate())
        snap("r", reduced)
        for _ in 0..<8 {
            _ = reduced.step(LiquidBezelReel.dt)
            snap("r", reduced)
        }
        return lines
    }

    private static func reel() -> [String] {
        let frames = LiquidBezelReel.stills.map(\.frame) + [0, 24, 28, 36, 78, 122, 192, 330, 468, LiquidBezelReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            lines.append("f \(frame) \(body(LiquidBezelReel.model(atFrame: frame)))")
        }
        return lines
    }

    static func body(_ model: LiquidBezelModel) -> String {
        let pill = model.pill
        return [
            model.phase.rawValue,
            "\(model.modeIndex)",
            fmt(model.displayedProgress),
            fmt(model.progressVelocity),
            fmt(model.neckWidth),
            fmt(model.holdFill),
            fmt(model.morph),
            fmt(model.islandProgress),
            fmt(model.pressScale),
            fmt(model.bezelBulge),
            fmt(pill.x),
            fmt(pill.y),
            fmt(pill.scale),
            fmt(pill.opacity),
            fmt(model.islandGlyph.x),
            fmt(model.elapsed),
            model.reduceMotion ? "1" : "0",
        ].joined(separator: " ")
    }

    private static func describe(_ event: LiquidBezelEvent) -> String {
        switch event {
        case .pressHaptic: "press"
        case .modeHaptic: "modehaptic"
        case .commitHaptic: "commit"
        case .modeChanged(let i): "mode\(i)"
        case .popped: "popped"
        case .retracted: "retracted"
        case .committed(let i): "committed\(i)"
        case .announce: "announce"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct LiquidBezelGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = LiquidBezelGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: LiquidBezelGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: LiquidBezelGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: LiquidBezelGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("n 1.00000000 0.00000000"))
    }
}
