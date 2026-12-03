import Foundation
import Testing
@testable import CraneDropCore

private func run(_ model: inout CraneDropModel, seconds: Double) {
    var left = seconds
    while left > 1e-9 {
        let h = min(left, CraneDropReel.dt)
        _ = model.step(h)
        left -= h
    }
}

@Suite("Pendulum") struct CranePendulumTests {
    @Test func energyDecaysOnAFixedCable() {
        var body = CranePendulum(theta: 0.7, omega: 0, length: 200)
        let start = body.energy
        for _ in 0..<5 { body.step(0.1) }
        let mid = body.energy
        for _ in 0..<20 { body.step(0.1) }
        let later = body.energy
        #expect(mid < start)
        #expect(later < mid)
        #expect(later < start * 0.35)
        #expect(later > 0)
    }

    @Test func withoutDampingTheSwingKeepsItsEnergy() {
        var body = CranePendulum(theta: 0.45, omega: 0, length: 180, damping: 0)
        let start = body.energy
        for _ in 0..<20 { body.step(0.1) }
        let later = body.energy
        #expect(abs(later - start) / start < 0.08)
        #expect(abs(body.theta) > 0.05)
    }

    @Test func theCableEasesToTheRequestedLength() {
        var body = CranePendulum(theta: 0, omega: 0, length: 80)
        body.tweenLength(to: 200, duration: 1)
        for _ in 0..<5 { body.step(0.1) }
        let midClock = body.clock
        let u = CraneMath.clamp01(midClock / 1)
        let shaped = u * u * (3 - 2 * u)
        #expect(abs(body.length - (80 + 120 * shaped)) < 1e-6)
        for _ in 0..<6 { body.step(0.1) }
        #expect(abs(body.length - 200) < 1e-6)
        #expect(abs(body.theta) < 1e-9)
    }

    @Test func atanAndSinMatchTheSharedPolynomial() {
        #expect(abs(CraneMath.sin(0)) < 1e-12)
        #expect(abs(CraneMath.sin(CraneMath.halfPi) - 1) < 1e-12)
        #expect(abs(CraneMath.cos(0) - 1) < 1e-12)
        #expect(abs(CraneMath.atan(0)) < 1e-12)
        #expect(abs(CraneMath.atan(1) - CraneMath.halfPi / 2) < 1e-9)
        #expect(abs(CraneMath.atan(-1) + CraneMath.halfPi / 2) < 1e-9)
        #expect(CraneMath.easeOutCubic(0) == 0)
        #expect(abs(CraneMath.easeOutCubic(0.5) - 0.875) < 1e-12)
        #expect(CraneMath.easeOutCubic(1) == 1)
    }
}

@Suite("Drop") struct CraneDropTests {
    @Test func theBlockSettlesOnItsSlotWithinSixSeconds() {
        var model = CraneDropModel()
        var sawDrop = false
        for _ in 0..<420 {
            let events = model.step(CraneDropReel.dt)
            if model.phase == .drop { sawDrop = true }
            if events.contains(.seated) { break }
        }
        #expect(sawDrop)
        #expect(model.phase == .seated)
        #expect(model.dropAt > 0.5)
        #expect(model.dropAt < CraneTuning.forceDrop - 0.05)
        #expect(model.seatedAt > model.dropAt)
        #expect(model.seatedAt < 6)
        #expect(model.seatedAt < CraneTuning.forceSeat - 0.4)
        #expect(abs(model.blockCenter.x - model.slot.x) < 1e-9)
        #expect(abs(model.blockCenter.y - model.slot.y) < 1e-9)
        #expect(model.theta == 0)
        #expect(model.omega == 0)
        #expect(model.cableLength == model.seatLength)
        #expect(model.jibAngle == 0)
    }

    @Test func aDragSwingsTheBlockAndTheReleaseDropsItHome() {
        var model = CraneDropModel(seed: 5)
        run(&model, seconds: 0.3)
        let rest = model.theta
        model.beginDrag(at: model.pivot.x)
        model.drag(to: model.pivot.x + 110)
        run(&model, seconds: 0.35)
        #expect(model.dragging)
        #expect(model.theta > rest + 0.25)
        #expect(model.theta > 0.35)
        let events = model.endDrag()
        #expect(events.isEmpty)
        #expect(model.phase == .drop)
        #expect(!model.dragging)
        var landed = false
        for _ in 0..<500 {
            if model.step(CraneDropReel.dt).contains(.seated) {
                landed = true
                break
            }
        }
        #expect(landed)
        #expect(abs(model.blockCenter.x - model.slot.x) < 1e-9)
        #expect(abs(model.blockCenter.y - model.slot.y) < 1e-9)
        let before = model.energy
        run(&model, seconds: 0.4)
        #expect(model.phase == .seated)
        #expect(model.energy <= before + 1e-9)
    }

    @Test func theSameSeedReplaysAndAnotherSeedDoesNot() {
        var left = CraneDropModel(seed: 42)
        var right = CraneDropModel(seed: 42)
        let other = CraneDropModel(seed: 99)
        #expect(left.theta == right.theta)
        #expect(left.theta != other.theta || left.veins != other.veins)
        for _ in 0..<90 {
            _ = left.step(CraneDropReel.dt)
            _ = right.step(CraneDropReel.dt)
            #expect(left.blockCenter.x == right.blockCenter.x)
            #expect(left.blockCenter.y == right.blockCenter.y)
            #expect(left.cableLength == right.cableLength)
            #expect(left.theta == right.theta)
        }
        #expect(left == right)
        #expect(CraneDropReel.model(atFrame: 78) == CraneDropReel.model(atFrame: 78))
    }

    @Test func onyxPutsTheStoneOnTheFirstO() {
        let model = CraneDropModel(word: "onyx")
        #expect(model.word == "ONYX")
        #expect(model.stoneIndex == 0)
        #expect(model.letters.map(\.glyph) == ["O", "N", "Y", "X"])
        #expect(model.letters[0].isStone)
        #expect(!model.letters[1].isStone)
        #expect(model.slot == model.letters[0].rect.center)
        #expect(model.trolley == model.slot.x - CraneTuning.mastX)
    }

    @Test func aWordWithNoOUsesTheMiddleGlyph() {
        let model = CraneDropModel(word: "slab")
        #expect(model.word == "SLAB")
        #expect(model.stoneIndex == 2)
        #expect(model.letters[2].glyph == "A")
        #expect(model.letters[2].isStone)
        let blank = CraneDropModel(word: "   ")
        #expect(blank.word == "ONYX")
        let long = CraneDropModel(word: "limestone quarry")
        #expect(long.word.count <= CraneTuning.maxGlyphs)
        #expect(long.letters.contains { $0.isStone })
    }

    @Test func longWordsStayInsideTheScene() {
        let right = CraneTuning.sceneWidth - 16
        let minStone = CraneTuning.mastX + 64
        for word in ["ONYX", "SLAB", "O", "ONYXSTONE", "LIMESTONE"] {
            let layout = CraneWord.layout(word: word)
            #expect(layout.letters.allSatisfy { $0.rect.x >= CraneTuning.wordClear - 1e-6 })
            #expect(layout.letters.allSatisfy { $0.rect.maxX <= right + 1e-6 })
            #expect(layout.slot.x >= minStone - 1e-6)
            #expect(layout.slot.x <= right + 1e-6)
        }
        let onyx = CraneWord.layout(word: "ONYX")
        #expect(onyx.letters[0].rect.width == CraneTuning.cellWidth)
        #expect(abs(onyx.slot.x - 126) < 1e-9)
        #expect(CraneDropModel(word: "ONYX").letterScale == 1)
        let wide = CraneWord.layout(word: "ONYXSTONE")
        #expect(wide.letters[0].rect.width < CraneTuning.cellWidth)
        #expect(wide.letters.last!.rect.maxX <= right + 1e-6)
        #expect(abs(wide.slot.x - minStone) < 1e-6)
    }

    @Test func marqueeTrackingStaysInsideWords() {
        let granite = "GRANITE"
        #expect(CraneWord.marqueeSpan(granite) == granite.reduce(0) { $0 + CraneWord.marqueeAdvance($1) })
        #expect(CraneWord.marqueeAdvance("I") < 5)
        #expect(CraneWord.marqueeAdvance("I") < CraneWord.marqueeAdvance("N") / 2)
        let itemGap = CraneWord.marqueeSpan(" o ")
        #expect(itemGap > CraneWord.marqueeAdvance("I") * 3)
        let line = CraneWord.marqueeLine(CraneTuning.marquee)
        #expect(line.contains("GRANITE"))
        #expect(!line.split(separator: "o").contains { $0.contains("GRANI TE") || $0.contains("LI ME") })
    }

    @Test func aLateReleaseStillDropsInsteadOfSnapping() {
        var model = CraneDropModel(seed: 1)
        model.beginDrag(at: model.slot.x + 80)
        run(&model, seconds: CraneTuning.forceSeat + 0.5)
        #expect(model.dragging)
        #expect(model.phase != .seated)
        #expect(model.elapsed > CraneTuning.forceSeat)
        let hung = model.cableLength
        _ = model.endDrag()
        #expect(model.phase == .drop)
        #expect(abs(model.dropAt - model.elapsed) < 1e-9)
        _ = model.step(CraneDropReel.dt)
        #expect(model.phase == .drop)
        #expect(abs(model.cableLength - model.seatLength) > 40)
        #expect(abs(model.cableLength - hung) < 20)
        var seated = false
        for _ in 0..<500 {
            if model.step(CraneDropReel.dt).contains(.seated) { seated = true; break }
        }
        #expect(seated)
        #expect(abs(model.blockCenter.x - model.slot.x) < 1e-6)
        #expect(abs(model.blockCenter.y - model.slot.y) < 1e-6)
        model.beginDrag(at: model.slot.x + 70)
        #expect(model.phase != .seated)
        run(&model, seconds: 0.2)
        _ = model.endDrag()
        #expect(model.phase == .drop)
        _ = model.step(CraneDropReel.dt)
        #expect(model.phase == .drop)
        #expect(abs(model.blockCenter.y - model.slot.y) > 20)
    }

    @Test func theLatticeReachesTheBlock() {
        let model = CraneDropModel(reduceMotion: true)
        let segments = model.segments
        let mast = segments.filter { $0.role == .mast }
        let cables = segments.filter { $0.role == .cable }
        #expect(mast.count > 10)
        #expect(cables.count == 2)
        #expect(mast.contains { abs($0.x1 - (CraneTuning.mastX - CraneTuning.mastHalf)) < 1e-9 })
        let hookY = model.blockCenter.y - CraneTuning.blockHeight / 2 - 8
        #expect(cables.allSatisfy { abs($0.y2 - hookY) < 1e-9 && abs($0.x2 - model.blockCenter.x) < 1e-9 })
        let again = CraneLattice.segments(jibAngle: 0, trolley: model.trolley, reach: model.jibReach, block: model.blockCenter)
        #expect(again == segments)
        #expect(model.jibReach > CraneTuning.jibLength)
    }

    @Test func countersEaseAndTheMarqueeWraps() {
        var model = CraneDropModel()
        #expect(model.reveal == 0)
        #expect(model.shown(model.stats[0]) == 0)
        #expect(model.marqueeLine == "MARBLE SLABS o GRANITE o LIMESTONE")
        model.setScroll(0.5)
        #expect(abs(model.reveal - 0.875) < 1e-12)
        #expect(abs(model.shown(CraneStat(label: "Years", value: 86)) - 75.25) < 1e-9)
        model.setScroll(1)
        #expect(model.shown(model.stats[0]) == 86)
        #expect(model.bandTop == CraneTuning.sceneHeight - CraneTuning.bandHeight)
        let period = model.marqueePeriod
        #expect(period == CraneWord.marqueeSpan(model.marqueeLine + " o "))
        run(&model, seconds: 0.5)
        let moved = model.marqueeOffset
        #expect(moved > 0)
        #expect(moved < period)
        model.setScroll(8)
        #expect(model.scroll == 1)
        model.setScroll(.nan)
        #expect(model.scroll == 1)
    }

    @Test func reduceMotionSeatsTheBlockAndShowsTheFinalCounts() {
        let model = CraneDropModel(reduceMotion: true)
        #expect(model.phase == .seated)
        #expect(model.theta == 0)
        #expect(model.omega == 0)
        #expect(model.jibAngle == 0)
        #expect(model.blockCenter.x == model.slot.x)
        #expect(model.blockCenter.y == model.slot.y)
        #expect(model.marqueeOffset == 0)
        #expect(model.heroLift == 0)
        #expect(model.reveal == 1)
        #expect(model.shown(model.stats[2]) == 12)
        #expect(!model.canDrop)
        #expect(!model.needsClock)
        #expect(model.accessibilityLabel == "ONYX. Quarried, cut, and finished.")
        #expect(model.accessibilityValue == "Stone seated. 86 Years. 40 Quarries. 12 Finishes.")
        var moving = model
        let pose = moving.blockCenter
        run(&moving, seconds: 1.2)
        #expect(moving.blockCenter == pose)
        #expect(moving.marqueeOffset == 0)
        #expect(moving.theta == 0)
    }

    @Test func droppingAnnouncesTheWordAndTheStats() {
        var model = CraneDropModel()
        #expect(model.accessibilityLabel == "ONYX. Quarried, cut, and finished.")
        #expect(model.accessibilityValue == "Stone swinging. 0 Years. 0 Quarries. 0 Finishes.")
        #expect(model.canDrop)
        _ = model.dropStone()
        #expect(model.phase == .drop)
        #expect(model.jibAngle == 0)
        #expect(model.accessibilityValue.hasPrefix("Stone dropping."))
        var seated = false
        for _ in 0..<400 {
            if model.step(CraneDropReel.dt).contains(.seated) { seated = true; break }
        }
        #expect(seated)
        #expect(model.dropStone().isEmpty)
        #expect(!model.canDrop)
        model.setScroll(1)
        #expect(model.accessibilityValue == "Stone seated. 86 Years. 40 Quarries. 12 Finishes.")
    }

    @Test func aBadFrameDoesNothing() {
        var model = CraneDropModel()
        let before = model
        _ = model.step(.nan)
        _ = model.step(0)
        _ = model.step(-0.2)
        #expect(model == before)
        _ = model.step(2)
        #expect(model.elapsed <= CraneTuning.maxFrame + 1e-9)
    }

    @Test func reduceMotionMidSwingSeatsImmediately() {
        var model = CraneDropModel()
        run(&model, seconds: 0.8)
        #expect(model.phase != .seated)
        let events = model.setReduceMotion(true)
        #expect(events == [.seated])
        #expect(model.phase == .seated)
        #expect(model.blockCenter == model.slot)
        #expect(model.shown(model.stats[1]) == 40)
        #expect(model.setReduceMotion(true).isEmpty)
    }
}
