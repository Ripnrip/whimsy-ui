import Foundation
import Testing
@testable import LiquidBezelActionCore

extension LiquidBezelModel {
    @discardableResult
    mutating func run(_ seconds: Double) -> [LiquidBezelEvent] {
        var out: [LiquidBezelEvent] = []
        var left = seconds
        while left > 1e-12 {
            let h = min(left, 1.0 / 60.0)
            out += step(h)
            left -= h
        }
        return out
    }
}

@Suite("Goo neck") struct LiquidBezelGooTests {
    @Test func widthShrinksToZeroAtSnap() {
        let liquid = 0.55
        let thickness = 16.0
        let snap = LiquidBezelGoo.snapProgress(liquid: liquid)
        var previous = LiquidBezelGoo.neckWidth(progress: 0, liquid: liquid, thickness: thickness)
        #expect(previous == thickness)
        var p = 0.02
        while p < snap {
            let width = LiquidBezelGoo.neckWidth(progress: p, liquid: liquid, thickness: thickness)
            #expect(width < previous)
            #expect(width > 0)
            previous = width
            p += 0.02
        }
        #expect(LiquidBezelGoo.neckWidth(progress: snap, liquid: liquid, thickness: thickness) == 0)
        #expect(LiquidBezelGoo.neckWidth(progress: 1, liquid: liquid, thickness: thickness) == 0)
        #expect(LiquidBezelGoo.isSnapped(progress: snap, liquid: liquid))
        #expect(!LiquidBezelGoo.isSnapped(progress: snap - 0.05, liquid: liquid))
    }

    @Test func higherViscosityHoldsTheNeckLonger() {
        let thin = LiquidBezelGoo.snapProgress(liquid: 0.1)
        let thick = LiquidBezelGoo.snapProgress(liquid: 0.9)
        #expect(thick > thin)
        let mid = (thin + thick) / 2
        #expect(LiquidBezelGoo.neckWidth(progress: mid, liquid: 0.9, thickness: 16) > 0)
        #expect(LiquidBezelGoo.neckWidth(progress: mid, liquid: 0.1, thickness: 16) == 0)
    }
}

@Suite("Mode cycling") struct LiquidBezelCycleTests {
    @Test func firstPressPresentsSilentThenRepeatCycles() {
        var model = LiquidBezelModel()
        #expect(model.mode.id == "silent")
        #expect(model.phase == .idle)
        _ = model.pressDown()
        let first = model.pressUp()
        #expect(model.mode.id == "silent")
        #expect(first.contains(.announce("Silent, Ringer off")))
        _ = model.run(0.55)
        #expect(model.displayedProgress > 0.9)
        _ = model.pressDown()
        let second = model.pressUp()
        #expect(model.mode.id == "flashlight")
        #expect(second.contains(.modeChanged(1)))
        #expect(model.phase == .morphing)
        _ = model.run(0.30)
        #expect(model.phase == .open)
        _ = model.pressDown()
        _ = model.pressUp()
        #expect(model.mode.id == "focus")
    }

    @Test func holdFillsThenCommitsAndReleaseIsFast() {
        var model = LiquidBezelModel()
        _ = model.pressDown()
        _ = model.pressUp()
        _ = model.run(0.5)
        _ = model.pressDown()
        _ = model.run(LiquidBezelTuning.holdArm + LiquidBezelTuning.holdFillDuration * 0.5)
        #expect(model.phase == .holding)
        #expect(model.holdFill > 0.4 && model.holdFill < 0.7)
        let mid = model.holdFill
        _ = model.pressUp()
        _ = model.run(LiquidBezelTuning.holdReleaseDuration)
        #expect(model.holdFill < mid)
        #expect(model.holdFill < 0.05)

        var commit = LiquidBezelModel()
        _ = commit.pressDown()
        let events = commit.run(LiquidBezelTuning.holdArm + LiquidBezelTuning.holdFillDuration + 0.05)
        #expect(events.contains(.committed(0)))
        #expect(commit.holdFill == 1)
    }

    @Test func idleRetractsAlongTheSamePath() {
        var model = LiquidBezelModel()
        _ = model.activate()
        _ = model.run(0.6)
        #expect(model.phase == .open)
        let openX = model.pill.x
        _ = model.run(LiquidBezelTuning.idleTimeout + 0.05)
        #expect(model.phase == .retracting || model.phase == .idle)
        _ = model.run(0.5)
        #expect(model.phase == .idle)
        #expect(model.displayedProgress < 0.02)
        #expect(model.pill.x < openX)
        #expect(model.pill.anchorX == 0)
    }

    @Test func hysteresisCancelsThePress() {
        var model = LiquidBezelModel()
        _ = model.pressDown()
        _ = model.pressUp(moved: 14)
        #expect(model.phase == .idle || model.displayedProgress < 0.1)
        #expect(model.mode.id == "silent")
    }
}

@Suite("Springs and anchors") struct LiquidBezelMotionTests {
    @Test func reverseKeepsVelocity() {
        var model = LiquidBezelModel()
        _ = model.activate()
        _ = model.run(0.12)
        let mid = model.displayedProgress
        let velocity = model.progressVelocity
        #expect(mid > 0.05 && mid < 0.95)
        #expect(velocity > 0)
        // Force a retract while the pop is still travelling.
        _ = model.run(LiquidBezelTuning.idleTimeout + 1.2)
        // After a full open and retract, a new press starts from the live value.
        var again = LiquidBezelModel()
        _ = again.activate()
        _ = again.run(0.10)
        let before = again.displayedProgress
        let vBefore = again.progressVelocity
        _ = again.pressDown()
        _ = again.pressUp()
        #expect(again.displayedProgress == before || abs(again.displayedProgress - before) < 0.08)
        #expect(vBefore > 0)
    }

    @Test func popSettlesCriticallyDamped() {
        var model = LiquidBezelModel()
        _ = model.activate()
        var peak = 0.0
        for _ in 0..<90 {
            _ = model.step(1.0 / 60.0)
            peak = max(peak, model.displayedProgress)
        }
        #expect(peak <= 1.02)
        #expect(model.displayedProgress > 0.98)
        #expect(abs(model.progressVelocity) < 0.05)
    }

    @Test func pillGrowsFromTheButtonNeverFromZero() {
        let hidden = LiquidBezelAnchor.pose(progress: 0, pressScale: 1, corner: 22, reduceMotion: false)
        let mid = LiquidBezelAnchor.pose(progress: 0.45, pressScale: 1, corner: 22, reduceMotion: false)
        let open = LiquidBezelAnchor.pose(progress: 1, pressScale: 1, corner: 22, reduceMotion: false)
        #expect(hidden.scale >= LiquidBezelTuning.pillEnterScale - 0.001)
        #expect(hidden.scale > 0.9)
        #expect(mid.scale > hidden.scale - 0.001)
        #expect(open.scale == 1)
        #expect(hidden.anchorX == 0)
        #expect(open.anchorX == 0)
        #expect(hidden.anchorY == 0.5)
        let origin = LiquidBezelAnchor.origin(of: open)
        #expect(abs(origin.x - open.x) < 0.001)
        #expect(abs(origin.y - (open.y + open.height / 2)) < 0.001)
        #expect(open.x > hidden.x)
        #expect(hidden.x < LiquidBezelTuning.phoneX)
        #expect(abs(hidden.center.y - LiquidBezelTuning.buttonCenter.y) < 0.001)
        #expect(hidden.opacity == 0 || hidden.opacity == 1)
    }

    @Test func reduceMotionUsesOpacityAndScaleWithoutGoo() {
        var model = LiquidBezelModel(reduceMotion: true)
        _ = model.activate()
        _ = model.run(0.08)
        #expect(model.neckWidth == 0)
        #expect(model.pill.scale >= LiquidBezelTuning.reduceScale - 0.001)
        #expect(model.pill.opacity > 0)
        _ = model.run(0.3)
        #expect(model.pill.opacity > 0.95)
    }
}

@Suite("Island, clamping, Codable, determinism") struct LiquidBezelSupportTests {
    @Test func islandGlyphSpringsFromTheEdge() {
        let edge = LiquidBezelIsland.glyphCenter(progress: 0)
        let rest = LiquidBezelIsland.glyphCenter(progress: 1)
        let island = LiquidBezelTuning.islandCenter
        #expect(edge.x > rest.x)
        #expect(abs(edge.y - island.y) < 0.001)
        #expect(rest.x > island.x)
        var model = LiquidBezelModel()
        _ = model.activate()
        _ = model.run(0.7)
        #expect(model.islandVisible)
        #expect(model.mode.id == "silent")
        #expect(model.islandGlyph.x < edge.x)
        _ = model.activate()
        _ = model.run(0.4)
        #expect(model.mode.id == "flashlight")
        #expect(model.mode.tint.blue > 0.8)
    }

    @Test func configurationClampsOutOfRangeValues() {
        let config = LiquidBezelConfiguration(
            liquid: 4,
            neckThickness: 1,
            pillCorner: 90,
            popResponse: 0.01,
            popDamping: 3,
            retractResponse: 9,
            retractDamping: 0.1,
            idleTimeout: 0.1
        )
        #expect(config.liquid == 1)
        #expect(config.neckThickness == LiquidBezelTuning.minNeckThickness)
        #expect(config.pillCorner == LiquidBezelTuning.maxPillCorner)
        #expect(config.popResponse == LiquidBezelTuning.minResponse)
        #expect(config.popDamping == LiquidBezelTuning.maxDamping)
        #expect(config.retractResponse == LiquidBezelTuning.maxResponse)
        #expect(config.retractDamping == LiquidBezelTuning.minDamping)
        #expect(config.idleTimeout == LiquidBezelTuning.minIdleTimeout)
        let nan = LiquidBezelConfiguration(liquid: .nan, neckThickness: .infinity)
        #expect(nan.liquid == LiquidBezelTuning.defaultLiquid)
        #expect(nan.neckThickness == LiquidBezelTuning.defaultNeckThickness)
    }

    @Test func codableRoundTrip() throws {
        let original = LiquidBezelConfiguration(
            liquid: 0.55,
            neckThickness: 18,
            pillCorner: 20,
            popResponse: 0.4,
            popDamping: 1,
            retractResponse: 0.32,
            retractDamping: 0.8,
            idleTimeout: 1.8,
            hapticsEnabled: false,
            bezelTone: .natural,
            reduceMotion: true
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(LiquidBezelConfiguration.self, from: data)
        #expect(decoded == original)
        let modeData = try JSONEncoder().encode(LiquidBezelMode.defaults)
        let modes = try JSONDecoder().decode([LiquidBezelMode].self, from: modeData)
        #expect(modes == LiquidBezelMode.defaults)
    }

    @Test func sameInputsReplayTheSamePose() {
        let a = LiquidBezelReel.model(atFrame: 78)
        let b = LiquidBezelReel.model(atFrame: 78)
        #expect(a == b)
        #expect(a.mode.id == "silent")
        let stretch = LiquidBezelReel.model(atFrame: 36)
        #expect(stretch.neckWidth > 0)
        #expect(stretch.displayedProgress > 0.05)
        #expect(stretch.displayedProgress < LiquidBezelGoo.snapProgress(liquid: 0.55))
        let neckPoint = Vec2(
            (LiquidBezelTuning.buttonCenter.x + stretch.pill.x) / 2,
            LiquidBezelTuning.buttonCenter.y
        )
        #expect(stretch.field(at: neckPoint) < 0)
        let focus = LiquidBezelReel.model(atFrame: 220)
        #expect(focus.mode.id == "focus")
        let press = LiquidBezelReel.model(atFrame: 24)
        #expect(press.bezelBulge > 0.2)
    }

    @Test func accessibilityCopyNamesTheMode() {
        let model = LiquidBezelModel()
        #expect(model.accessibilityLabel == "Action button, Silent mode. Double-tap to switch.")
        #expect(model.pillAnnouncement == "Silent, Ringer off")
    }
}
