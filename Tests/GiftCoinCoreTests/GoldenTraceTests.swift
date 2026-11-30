import Foundation
import Testing
@testable import GiftCoinCapsuleCore

/// Eight-decimal trace shared with `webports/giftcoincapsule-core.mjs`.
/// `fmt` rounds half away from zero on the absolute value, matching the JS port.
enum GiftCoinGolden {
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
            "dt \(fmt(GiftCoinReel.dt))",
            "gravity \(fmt(GiftCoinTuning.gravity)) bounce \(fmt(GiftCoinTuning.floorRestitution)) \(fmt(GiftCoinTuning.coinRestitution))",
            "capsule \(fmt(GiftCoinTuning.capsuleCenter.x)) \(fmt(GiftCoinTuning.capsuleCenter.y)) \(fmt(GiftCoinTuning.capsuleWidth)) \(fmt(GiftCoinTuning.capsuleHeight))",
            "floor \(fmt(GiftCoinTuning.floorY)) spawn \(fmt(GiftCoinTuning.spawnY)) pitch \(fmt(GiftCoinTuning.stackPitch))",
            "seal \(fmt(GiftCoinTuning.sealStiffness)) \(fmt(GiftCoinTuning.sealDamping)) flip \(fmt(GiftCoinTuning.flipDuration))",
            "sin \(fmt(GiftCoinMath.sin(0))) \(fmt(GiftCoinMath.sin(GiftCoinMath.halfPi))) \(fmt(GiftCoinMath.sin(GiftCoinMath.pi)))",
            "lid \(fmt(GiftCoinMath.lidWidth(seal: 0))) \(fmt(GiftCoinMath.lidWidth(seal: 1))) \(fmt(GiftCoinMath.lidWidth(seal: 1.2)))",
            "unlock \(GiftCoinTuning.unlockText(GiftCoinTuning.demoUnlockDate))",
            "reel \(GiftCoinReel.totalFrames) \(fmt(GiftCoinReel.duration))",
        ]
        lines += script()
        lines += reel()
        return lines.joined(separator: "\n") + "\n"
    }

    private static func script() -> [String] {
        var lines: [String] = []
        var model = GiftCoinModel(seed: GiftCoinTuning.defaultSeed, reduceMotion: false)
        func snap(_ tag: String, _ current: GiftCoinModel) { lines.append("\(tag) \(body(current))") }
        func note(_ tag: String, _ events: [GiftCoinEvent]) {
            if events.isEmpty {
                lines.append("\(tag) e")
            } else {
                lines.append("\(tag) e \(events.map(describe).joined(separator: " "))")
            }
        }
        snap("s", model)
        note("s", model.addCoin(GiftCoinCatalog.coin(index: 0)))
        snap("s", model)
        for _ in 0..<18 {
            note("s", model.step(GiftCoinReel.dt))
            snap("s", model)
        }
        note("s", model.addCoin(GiftCoinCatalog.coin(index: 1)))
        for _ in 0..<10 {
            note("s", model.step(GiftCoinReel.dt))
            snap("s", model)
        }
        var reduced = GiftCoinModel(seed: 7, reduceMotion: true)
        note("r", reduced.addCoin(GiftCoinCatalog.coin(index: 0)))
        snap("r", reduced)
        note("r", reduced.gift())
        for _ in 0..<8 {
            note("r", reduced.step(GiftCoinReel.dt))
            snap("r", reduced)
        }
        return lines
    }

    private static func reel() -> [String] {
        let frames = GiftCoinReel.stills.map(\.frame) + [0, 24, 25, 340, 341, GiftCoinReel.totalFrames - 1]
        var seen: [Int] = []
        var lines: [String] = []
        for frame in frames where !seen.contains(frame) {
            seen.append(frame)
            lines.append("f \(frame) \(body(GiftCoinReel.model(atFrame: frame)))")
        }
        return lines
    }

    private static func body(_ model: GiftCoinModel) -> String {
        let pose = model.pose
        let first = model.coins.isEmpty ? nil : model.draws.first { $0.id == model.coins[0].id }
        let second = model.coins.count > 1 ? model.draws.first { $0.id == model.coins[1].id } : nil
        let burst = model.confetti.first
        return [
            model.phase.name,
            "\(model.coins.count)",
            "\(model.settledCount)",
            "\(model.landedTotal)",
            fmt(model.shownTotal),
            fmt(model.seal),
            fmt(model.flip),
            fmt(pose.scaleX),
            fmt(pose.cardOpacity),
            fmt(pose.capsuleOpacity),
            fmt(pose.lidWidth),
            fmt(pose.width),
            fmt(pose.height),
            fmt(first?.x ?? 0),
            fmt(first?.y ?? 0),
            fmt(first?.rotation ?? 0),
            fmt(first?.foreshorten ?? 0),
            first?.settled == true ? "1" : "0",
            fmt(second?.x ?? 0),
            fmt(second?.y ?? 0),
            second?.settled == true ? "1" : "0",
            "\(model.confetti.count)",
            fmt(burst?.x ?? 0),
            fmt(burst?.y ?? 0),
            fmt(model.ribbon),
            model.reduceMotion ? "1" : "0",
        ].joined(separator: " ")
    }

    private static func describe(_ event: GiftCoinEvent) -> String {
        switch event {
        case .landed(let id): "landed:\(id)"
        case .sealed: "sealed"
        case .gifted: "gifted"
        }
    }

    static var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}

@Suite("Golden trace") struct GiftCoinGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = GiftCoinGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: GiftCoinGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: GiftCoinGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: GiftCoinGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("landed:"))
        #expect(got.contains("\nr "))
    }
}
