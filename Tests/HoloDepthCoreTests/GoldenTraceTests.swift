import Foundation
import Testing
@testable import HoloDepthDissolveCore

/// Eight-decimal trace shared with `webports/holodepthdissolve-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum HoloDepthGolden {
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
            "dt \(fmt(HoloDepthReel.dt))",
            "card \(fmt(HoloDepthTuning.cardX)) \(fmt(HoloDepthTuning.cardY)) \(fmt(HoloDepthTuning.cardWidth)) \(fmt(HoloDepthTuning.cardHeight))",
            "depth \(fmt(HoloDepthTuning.radialInner)) \(fmt(HoloDepthTuning.radialOuter)) \(fmt(HoloDepthTuning.radialWeight)) \(fmt(HoloDepthTuning.noiseWeight))",
            "tent \(fmt(HoloDepthTuning.farHalf)) \(fmt(HoloDepthTuning.nearHalf)) \(fmt(HoloDepthTuning.filmPeak))",
            "curl \(fmt(HoloDepthTuning.curlFrequency)) \(fmt(HoloDepthTuning.curlEpsilon)) \(fmt(HoloDepthTuning.maxShift)) \(fmt(HoloDepthTuning.spin)) \(fmt(HoloDepthTuning.drift))",
            "sin \(fmt(HoloDepthMath.sin(0))) \(fmt(HoloDepthMath.sin(HoloDepthMath.halfPi))) \(fmt(HoloDepthMath.sin(HoloDepthMath.pi)))",
            "hash \(fmt(HoloDepthMath.hashCell(0, 0, seed: 55))) \(fmt(HoloDepthMath.hashCell(1, 2, seed: 55))) \(fmt(HoloDepthMath.hashCell(-1, 4, seed: 91)))",
            "reel \(HoloDepthReel.totalFrames) \(fmt(HoloDepthReel.duration))",
        ]
        lines += probes()
        lines += specks()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func probes() -> [String] {
        let points = [HoloDepthReel.probeCenter, HoloDepthReel.probeCorner, HoloDepthReel.probeEdge]
        let progresses = [0.0, 0.25, 0.5, 0.75, 1.0]
        let times = [0.0, 0.4]
        var lines: [String] = []
        for point in points {
            for progress in progresses {
                for time in times {
                    let sample = HoloDepthMath.sample(
                        u: point.x,
                        v: point.y,
                        progress: progress,
                        time: time,
                        seed: HoloDepthTuning.defaultSeed
                    )
                    lines.append("p \(body(point: point, progress: progress, time: time, sample: sample, reduce: false))")
                }
            }
            let reduced = HoloDepthMath.sample(
                u: point.x,
                v: point.y,
                progress: 0.5,
                time: 1,
                seed: HoloDepthTuning.defaultSeed,
                reduceMotion: true
            )
            lines.append("p \(body(point: point, progress: 0.5, time: 0, sample: reduced, reduce: true))")
        }
        let map = HoloDepthMap(width: 2, height: 2, samples: [0, 0.25, 0.75, 1])
        let custom = HoloDepthMath.sample(
            u: 0.5,
            v: 0.5,
            progress: 0.25,
            time: 0.2,
            seed: 55,
            depthMap: map
        )
        lines.append("c \(fmt(custom.depth)) \(fmt(custom.fluid)) \(fmt(custom.offset.x)) \(fmt(custom.offset.y)) \(fmt(custom.sourceB))")
        return lines
    }

    private static func specks() -> [String] {
        var lines: [String] = []
        for slot in [0, 1] {
            let tiles = HoloCollage.tiles(slot: slot)
            for tile in tiles {
                lines.append(
                    "t \(slot) \(tile.kind.rawValue) \(fmt(tile.x)) \(fmt(tile.y)) \(fmt(tile.w)) \(fmt(tile.h)) \(fmt(tile.color.red)) \(fmt(tile.color.green)) \(fmt(tile.color.blue))"
                )
            }
        }
        return lines
    }

    private static func reel() -> [String] {
        let frames = HoloDepthReel.stills.map(\.frame) + [0, HoloDepthReel.playStart, HoloDepthReel.arriveB, HoloDepthReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            let model = HoloDepthReel.model(atFrame: frame)
            let center = model.sample(u: HoloDepthReel.probeCenter.x, v: HoloDepthReel.probeCenter.y)
            let corner = model.sample(u: HoloDepthReel.probeCorner.x, v: HoloDepthReel.probeCorner.y)
            lines.append(
                "f \(frame) \(fmt(model.progress)) \(fmt(model.time)) \(fmt(center.fluid)) \(fmt(corner.fluid)) \(fmt(center.offset.x)) \(fmt(center.offset.y)) \(fmt(center.sourceB)) \(model.reduceMotion ? 1 : 0) \(model.scrubbing ? 1 : 0)"
            )
        }
        return lines
    }

    private static func body(point: Vec2, progress: Double, time: Double, sample: HoloDepthSample, reduce: Bool) -> String {
        [
            fmt(point.x),
            fmt(point.y),
            fmt(progress),
            fmt(time),
            fmt(sample.depth),
            fmt(sample.fluid),
            fmt(sample.offset.x),
            fmt(sample.offset.y),
            fmt(sample.film.red),
            fmt(sample.film.green),
            fmt(sample.film.blue),
            fmt(sample.filmMix),
            fmt(sample.sourceB),
            reduce ? "1" : "0",
        ].joined(separator: " ")
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct HoloDepthGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = HoloDepthGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: HoloDepthGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: HoloDepthGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: HoloDepthGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("\nf "))
        #expect(got.hasPrefix("v1\n"))
    }
}
