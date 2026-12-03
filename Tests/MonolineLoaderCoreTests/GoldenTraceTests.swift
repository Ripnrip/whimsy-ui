import Foundation
import Testing
@testable import MonolineLoaderCore

/// Eight-decimal trace shared with `webports/loaderkit-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum MonolineGolden {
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
            "scene \(fmt(MonolineTuning.sceneWidth)) \(fmt(MonolineTuning.sceneHeight))",
            "grid \(MonolineTuning.columns) \(MonolineTuning.rows) \(fmt(MonolineTuning.cell)) \(fmt(MonolineTuning.gap)) \(fmt(MonolineTuning.gridOriginX)) \(fmt(MonolineTuning.gridOriginY))",
            "wave \(fmt(MonolineTuning.wavePeriod)) \(fmt(MonolineTuning.waveWidth)) pulse \(fmt(MonolineTuning.pulsePeriod)) stroke \(fmt(MonolineTuning.stroke))",
            "paper \(rgb(MonolineTuning.paper)) warm \(rgb(MonolineTuning.warm))",
            "coral \(rgb(MonolineTuning.coral)) peach \(rgb(MonolineTuning.peach))",
            "sin \(fmt(MonolineMath.sin(0))) \(fmt(MonolineMath.sin(MonolineMath.halfPi))) \(fmt(MonolineMath.sin(MonolineMath.pi))) \(fmt(MonolineMath.cos(0)))",
        ]
        for style in MonolineStyle.allCases {
            let period = MonolineTuning.period(of: style)
            lines.append("style \(style.rawValue) \(fmt(period)) \(style.spokenName.replacingOccurrences(of: " ", with: "_"))")
            for t in [0.0, period * 0.37, period] {
                lines.append("g \(style.rawValue) \(fmt(t)) \(body(MonolineGeometry.geometry(style: style, t: t)))")
            }
            lines.append("r \(style.rawValue) \(body(MonolineGeometry.geometry(style: style, t: 0.5, reduceMotion: true)))")
        }
        for column in [0, 1, 3, 5] {
            for row in [0, 4, 8] {
                for time in [0.0, 0.4, 2.0, 4.0] {
                    lines.append("w \(column) \(row) \(fmt(time)) \(fmt(MonolineGeometry.wave(column: column, row: row, time: time)))")
                }
            }
        }
        lines.append("ink \(rgb(MonolineGeometry.strokeColor(wave: 0))) \(rgb(MonolineGeometry.strokeColor(wave: 0.5))) \(rgb(MonolineGeometry.strokeColor(wave: 1)))")
        lines.append("bloom \(fmt(MonolineGeometry.bloomOpacity(wave: 0))) \(fmt(MonolineGeometry.bloomOpacity(wave: 1))) \(rgb(MonolineGeometry.bloomColor(wave: 0.25)))")
        for index in [0, 1, 17, 53] {
            lines.append("phase \(index) \(fmt(MonolineGeometry.phaseOffset(index: index, seed: MonolineTuning.defaultSeed)))")
        }
        let grid = MonolineGeometry.cells(time: 0.8, seed: MonolineTuning.defaultSeed)
        for index in [0, 7, 23, 53] {
            let cell = grid[index]
            lines.append("cell \(cell.index) \(cell.style.rawValue) \(cell.column) \(cell.row) \(fmt(cell.origin.x)) \(fmt(cell.origin.y)) \(fmt(cell.wave)) \(body(cell.mark))")
        }
        let still = MonolineGeometry.cells(time: 0.8, seed: MonolineTuning.defaultSeed, reduceMotion: true)
        lines.append("still \(fmt(still[0].wave)) \(fmt(still[0].mark.opacity)) \(fmt(still[10].mark.opacity)) \(body(still[4].mark))")
        return lines.joined(separator: "\n") + "\n"
    }

    private static func rgb(_ c: MonolineRGB) -> String {
        "\(fmt(c.r)) \(fmt(c.g)) \(fmt(c.b))"
    }

    private static func body(_ mark: MonolineMark) -> String {
        let first = mark.strokes.first?.points.first ?? .zero
        let midStroke = mark.strokes.first
        let mid = midStroke.flatMap { stroke -> Vec2? in
            guard !stroke.points.isEmpty else { return nil }
            return stroke.points[stroke.points.count / 2]
        } ?? .zero
        let last = mark.strokes.last?.points.last ?? .zero
        let dot = mark.dots.first?.center ?? .zero
        let weight = mark.strokes.first?.weight ?? 0
        return [
            "\(mark.strokes.count)",
            "\(mark.dots.count)",
            fmt(mark.opacity),
            fmt(first.x),
            fmt(first.y),
            fmt(mid.x),
            fmt(mid.y),
            fmt(last.x),
            fmt(last.y),
            fmt(dot.x),
            fmt(dot.y),
            fmt(weight),
            fmt(mark.dots.first?.radius ?? 0),
            fmt(mark.dots.first?.emphasis ?? 0),
        ].joined(separator: " ")
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct MonolineGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = MonolineGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: MonolineGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: MonolineGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: MonolineGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("style cradle"))
        #expect(got.contains("\ncell "))
        #expect(got.contains("\nstill "))
    }
}
