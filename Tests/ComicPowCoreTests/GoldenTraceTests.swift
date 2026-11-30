import Foundation
import Testing
@testable import ComicPowCore

/// Eight-decimal trace shared with `webports/comicpow-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum ComicPowGolden {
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
        let dots = ComicPowMath.halftoneDots()
        let first = dots.first ?? .zero
        var lines = [
            "v1",
            "dt \(fmt(ComicPowReel.dt))",
            "squash \(fmt(ComicPowTuning.squashStiffness)) \(fmt(ComicPowTuning.squashDamping)) \(fmt(ComicPowTuning.squashY)) \(fmt(ComicPowTuning.wide))",
            "word \(fmt(ComicPowTuning.wordStiffness)) \(fmt(ComicPowTuning.wordDamping)) \(fmt(ComicPowTuning.wordStart)) \(fmt(ComicPowTuning.wordLife))",
            "spin \(fmt(ComicPowTuning.spinStiffness)) \(fmt(ComicPowTuning.spinDamping)) \(fmt(ComicPowTuning.wordRestRotation))",
            "burst \(fmt(ComicPowTuning.burstLife)) \(fmt(ComicPowTuning.burstGrow)) \(fmt(ComicPowTuning.burstOuter)) \(ComicPowTuning.burstSpikes)",
            "debris \(ComicPowTuning.debrisCount) \(fmt(ComicPowTuning.debrisGravity)) \(fmt(ComicPowTuning.debrisLife))",
            "smoke \(fmt(ComicPowTuning.smokeLife)) \(fmt(ComicPowTuning.smokeDrift.x)) \(fmt(ComicPowTuning.smokeDrift.y))",
            "shake \(fmt(ComicPowTuning.shakeDuration)) \(fmt(ComicPowTuning.shakeAmplitude)) \(fmt(ComicPowTuning.shakeOmega))",
            "reduce \(fmt(ComicPowTuning.reduceDuration))",
            "button \(fmt(ComicPowTuning.buttonCenter.x)) \(fmt(ComicPowTuning.buttonCenter.y)) \(fmt(ComicPowTuning.buttonWidth)) \(fmt(ComicPowTuning.buttonHeight))",
            "sin \(fmt(ComicPowMath.sin(0))) \(fmt(ComicPowMath.sin(ComicPowMath.halfPi))) \(fmt(ComicPowMath.sin(ComicPowMath.pi)))",
            "dots \(dots.count) \(fmt(first.x)) \(fmt(first.y))",
            "reel \(ComicPowReel.totalFrames) \(fmt(ComicPowReel.duration))",
        ]
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = ComicPowModel(title: "PUNCH!", seed: ComicPowTuning.defaultSeed, reduceMotion: false)
        func snap(_ tag: String, _ current: ComicPowModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [ComicPowEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        model.press()
        snap("s", model)
        for _ in 0..<8 {
            model.step(ComicPowReel.dt)
            snap("s", model)
        }
        model.lift()
        snap("s", model)
        note("s", model.punch())
        snap("s", model)
        for _ in 0..<16 {
            model.step(ComicPowReel.dt)
            snap("s", model)
        }
        note("s", model.punch())
        model.step(ComicPowReel.dt)
        snap("s", model)
        var reduced = ComicPowModel(title: "PUNCH!", seed: ComicPowTuning.defaultSeed, reduceMotion: true)
        note("r", reduced.activate())
        snap("r", reduced)
        for _ in 0..<8 {
            reduced.step(ComicPowReel.dt)
            snap("r", reduced)
        }
        reduced.setReduceMotion(true)
        snap("r", reduced)
        return lines
    }

    private static func reel() -> [String] {
        let frames = ComicPowReel.stills.map(\.frame) + [0, 20, 54, 55, ComicPowReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            lines.append("f \(frame) \(body(ComicPowReel.model(atFrame: frame)))")
        }
        return lines
    }

    private static func body(_ model: ComicPowModel) -> String {
        var parts = [
            model.pressed ? "1" : "0",
            model.reduceMotion ? "1" : "0",
            "\(model.releaseCount)",
            fmt(model.scaleX),
            fmt(model.scaleY),
            fmt(model.scaleVelocity),
            fmt(model.shake.x),
            fmt(model.shake.y),
        ]
        if let burst = model.burst, let vertex = burst.vertices.first {
            parts += [
                "burst",
                fmt(burst.age),
                fmt(burst.opacity),
                fmt(burst.radiusScale),
                fmt(vertex.x),
                fmt(vertex.y),
                "\(burst.vertices.count)",
                "\(burst.rays.count)",
            ]
        } else {
            parts += ["burst", "-"]
        }
        if let mote = model.debris.first {
            parts += ["debris", "\(model.debris.count)", fmt(mote.position.x), fmt(mote.position.y), fmt(mote.radius), fmt(mote.opacity)]
        } else {
            parts += ["debris", "0"]
        }
        if let puff = model.smoke.first {
            parts += ["smoke", fmt(model.smokeOpacity), fmt(puff.center.x), fmt(puff.center.y), fmt(puff.radius)]
        } else {
            parts += ["smoke", "-"]
        }
        if let word = model.word {
            parts += ["word", traceWord(word.text), fmt(word.scale), fmt(word.rotation), fmt(word.opacity)]
        } else {
            parts += ["word", "-"]
        }
        return parts.joined(separator: " ")
    }

    private static func traceWord(_ text: String) -> String {
        let folded = text.replacingOccurrences(of: " ", with: "_")
        return folded.isEmpty ? "_" : folded
    }

    private static func describe(_ event: ComicPowEvent) -> String {
        switch event {
        case .fired: "fired"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct ComicPowGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = ComicPowGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: ComicPowGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: ComicPowGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: ComicPowGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("s e fired"))
        #expect(got.contains(" word POW!"))
        #expect(got.contains(" word BAM!"))
        #expect(got.contains("r e fired"))
    }
}
