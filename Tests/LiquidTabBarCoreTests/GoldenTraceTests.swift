import Foundation
import Testing
@testable import LiquidTabBarCore

/// Eight-decimal trace shared with `webports/liquidtabbar-core.mjs`.
enum LiquidTabGolden {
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
            "dt \(fmt(LiquidTabReel.dt))",
            "rubber \(fmt(LiquidTabMath.rubberband(40, dim: 358))) \(fmt(LiquidTabMath.rubberband(-24, dim: 358)))",
            "project \(fmt(LiquidTabMath.project(900))) \(fmt(LiquidTabMath.project(-420)))",
            "stagger \(fmt(LiquidTabMath.staggerDelay(order: 0, count: 5))) \(fmt(LiquidTabMath.staggerDelay(order: 4, count: 5)))",
            "spring \(fmt(LiquidTabTuning.stiffness(response: 0.4))) \(fmt(LiquidTabTuning.defaultSpringDamping))",
            "reel \(LiquidTabReel.totalFrames) \(fmt(LiquidTabReel.duration))",
        ]
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = LiquidTabModel()
        func snap(_ tag: String, _ current: LiquidTabModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [LiquidTabEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        note("s", model.select(1))
        snap("s", model)
        for _ in 0..<12 {
            note("s", model.step(LiquidTabReel.dt))
            snap("s", model)
        }
        note("s", model.select(3))
        for _ in 0..<8 {
            note("s", model.step(LiquidTabReel.dt))
            snap("s", model)
        }
        var reduced = LiquidTabModel(configuration: {
            var config = LiquidTabBarConfiguration.default
            config.reduceMotion = true
            return config
        }())
        note("r", reduced.select(1))
        snap("r", reduced)
        note("r", reduced.openSearch())
        for _ in 0..<8 {
            note("r", reduced.step(LiquidTabReel.dt))
            snap("r", reduced)
        }
        return lines
    }

    private static func reel() -> [String] {
        let frames = LiquidTabReel.stills.map(\.frame) + [0, 36, 37, 270, 271, LiquidTabReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            lines.append("f \(frame) \(body(LiquidTabReel.model(atFrame: frame)))")
        }
        return lines
    }

    private static func body(_ model: LiquidTabModel) -> String {
        let pose = model.pose
        return [
            model.phase.rawValue,
            "\(model.selectedIndex)",
            fmt(pose.barWidth),
            fmt(pose.blobLeft),
            fmt(pose.blobRight),
            fmt(pose.blobHeight),
            fmt(model.leftVelocity),
            fmt(model.rightVelocity),
            fmt(pose.searchProgress),
            fmt(pose.chevronOpacity),
            fmt(pose.suggestionsProgress),
            pose.typedPlaceholder,
            "\(pose.badgeCount)",
            fmt(pose.badgeOpacity),
            pose.reduceMotion ? "1" : "0",
            pose.dark ? "1" : "0",
        ].joined(separator: " ")
    }

    private static func describe(_ event: LiquidTabEvent) -> String {
        switch event {
        case .selected(let index): "selected:\(index)"
        case .searchOpened: "searchOpened"
        case .searchClosed: "searchClosed"
        case .badgeChanged(let count): "badge:\(count)"
        case .haptic: "haptic"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct LiquidTabGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = LiquidTabGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: LiquidTabGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: LiquidTabGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: LiquidTabGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("selected:"))
        #expect(got.contains("\nr "))
    }
}
