import Foundation
import Testing
@testable import ComicPowCore

@Suite("Squash") struct ComicPowSquashTests {
    @Test func anIdleButtonRestsAtFullSize() {
        let model = ComicPowModel()
        #expect(model.title == "PUNCH!")
        #expect(model.words == ["POW!", "BAM!", "ZAP!"])
        #expect(model.accessibilityLabel == "PUNCH!")
        #expect(model.scaleX == 1)
        #expect(model.scaleY == 1)
        #expect(model.scaleVelocity == 0)
        #expect(model.shake == .zero)
        #expect(model.burst == nil)
        #expect(model.debris.isEmpty)
        #expect(model.smoke.isEmpty)
        #expect(model.word == nil)
        #expect(!model.pressed)
        #expect(model.releaseCount == 0)
        #expect(!model.needsClock)
    }

    @Test func holdingItSquashesWithoutABurst() {
        var model = ComicPowModel()
        model.press()
        #expect(model.pressed)
        #expect(model.burst == nil)
        #expect(model.releaseCount == 0)
        for _ in 0..<45 {
            model.step(ComicPowReel.dt)
        }
        #expect(model.pressed)
        #expect(abs(model.scaleY - ComicPowTuning.squashY) < 0.02)
        #expect(model.scaleX > 1.25)
        #expect(model.burst == nil)
        #expect(model.debris.isEmpty)
        for _ in 0..<60 { model.step(ComicPowReel.dt) }
        #expect(!model.needsClock)
    }

    @Test func releasingOvershootsThenSettles() {
        var model = ComicPowModel()
        model.press()
        for _ in 0..<45 { model.step(ComicPowReel.dt) }
        #expect(model.punch() == [.fired])
        #expect(!model.pressed)
        #expect(model.releaseCount == 1)
        var peakY = model.scaleY
        var narrowX = model.scaleX
        for _ in 0..<24 {
            model.step(ComicPowReel.dt)
            peakY = max(peakY, model.scaleY)
            narrowX = min(narrowX, model.scaleX)
        }
        #expect(peakY > 1.05)
        #expect(narrowX < 0.96)
        for _ in 0..<80 { model.step(ComicPowReel.dt) }
        #expect(abs(model.scaleY - 1) < 0.01)
        #expect(abs(model.scaleX - 1) < 0.02)
        #expect(abs(model.scaleVelocity) < 0.05)
        #expect(model.burst == nil)
        #expect(model.debris.isEmpty)
        #expect(!model.needsClock)
    }

    @Test func liftLetsGoWithoutFiring() {
        var model = ComicPowModel()
        model.press()
        model.step(ComicPowReel.dt)
        model.lift()
        #expect(!model.pressed)
        #expect(model.releaseCount == 0)
        #expect(model.burst == nil)
        for _ in 0..<40 { model.step(ComicPowReel.dt) }
        #expect(model.burst == nil)
        #expect(abs(model.scaleY - 1) < 0.02)
    }
}

@Suite("Cast") struct ComicPowCastTests {
    @Test func aPunchCyclesTheWords() {
        var model = ComicPowModel()
        #expect(model.punch() == [.fired])
        model.step(ComicPowReel.dt)
        #expect(model.word?.text == "POW!")
        #expect(model.burst != nil)
        #expect(model.burst?.vertices.count == ComicPowTuning.burstSpikes * 2)
        #expect(model.burst?.rays.count == ComicPowTuning.rayCount)
        #expect(model.debris.count == ComicPowTuning.debrisCount)
        #expect(model.punch() == [.fired])
        model.step(ComicPowReel.dt)
        #expect(model.word?.text == "BAM!")
        #expect(model.punch() == [.fired])
        model.step(ComicPowReel.dt)
        #expect(model.word?.text == "ZAP!")
        #expect(model.punch() == [.fired])
        model.step(ComicPowReel.dt)
        #expect(model.word?.text == "POW!")
        #expect(model.releaseCount == 4)
    }

    @Test func blankCopyFallsBackAndACustomWordStays() {
        let blank = ComicPowModel(title: "  ", words: ["", "  "])
        #expect(blank.title == "PUNCH!")
        #expect(blank.accessibilityLabel == "PUNCH!")
        #expect(blank.words == ComicPowTuning.defaultWords)
        var custom = ComicPowModel(title: " Hit ", words: ["BOOM!"])
        #expect(custom.title == "Hit")
        #expect(custom.punch() == [.fired])
        custom.step(ComicPowReel.dt)
        #expect(custom.word?.text == "BOOM!")
        #expect(custom.punch() == [.fired])
        custom.step(ComicPowReel.dt)
        #expect(custom.word?.text == "BOOM!")
        custom.setTitle("   ")
        custom.setWords([])
        #expect(custom.title == "PUNCH!")
        #expect(custom.words == ComicPowTuning.defaultWords)
    }

    @Test func theSameSeedDrawsTheSameCast() {
        var left = ComicPowModel(seed: 11)
        var right = ComicPowModel(seed: 11)
        #expect(left.punch() == right.punch())
        for _ in 0..<12 {
            left.step(ComicPowReel.dt)
            right.step(ComicPowReel.dt)
            #expect(left.burst?.vertices == right.burst?.vertices)
            #expect(left.debris == right.debris)
            #expect(left.smoke == right.smoke)
            #expect(left.word == right.word)
            #expect(left.shake == right.shake)
        }
        #expect(left == right)
        var other = ComicPowModel(seed: 12)
        _ = other.punch()
        other.step(ComicPowReel.dt)
        left.step(0)
        #expect(left.burst?.vertices.first != other.burst?.vertices.first)
    }

    @Test func debrisFallsAndSmokeRisesThenFades() {
        var model = ComicPowModel(seed: 4)
        _ = model.punch()
        let originY = ComicPowTuning.buttonCenter.y
        model.step(ComicPowReel.dt)
        #expect(model.debris.count == ComicPowTuning.debrisCount)
        for _ in 0..<24 { model.step(ComicPowReel.dt) }
        let meanY = model.debris.map(\.position.y).reduce(0, +) / Double(model.debris.count)
        #expect(meanY > originY + 20)
        #expect(model.smokeOpacity > 0.4)
        let smokeY = model.smoke.map(\.center.y).min() ?? originY
        #expect(smokeY < originY - 8)
        var faded = false
        for _ in 0..<22 {
            model.step(ComicPowReel.dt)
            if model.smokeOpacity > 0.02 && model.smokeOpacity < 0.35 { faded = true }
        }
        #expect(faded)
    }

    @Test func theWordPopsPastFullSize() {
        var model = ComicPowModel(seed: 3)
        _ = model.punch()
        var peak = 0.0
        var sawTilt = false
        for _ in 0..<30 {
            model.step(ComicPowReel.dt)
            if let word = model.word {
                peak = max(peak, word.scale)
                if word.rotation < -0.05 { sawTilt = true }
            }
        }
        #expect(peak > 1.08)
        #expect(sawTilt)
    }

    @Test func theButtonShakesThenSits() {
        var model = ComicPowModel(seed: 6)
        _ = model.punch()
        model.step(ComicPowReel.dt)
        #expect(abs(model.shake.x) > 0.2)
        for _ in 0..<24 { model.step(ComicPowReel.dt) }
        #expect(model.shake == .zero)
        #expect(model.burst != nil || model.debris.isEmpty == false || model.word != nil)
    }

    @Test func halftoneDotsStayInsideTheButton() {
        let dots = ComicPowMath.halftoneDots()
        #expect(dots.count > 80)
        let rect = ComicPowTuning.buttonRect
        for dot in dots {
            #expect(ComicPowMath.roundedContains(dot, rect: rect, radius: ComicPowTuning.corner))
        }
        #expect(dots == ComicPowMath.halftoneDots())
    }
}

@Suite("Reduce Motion") struct ComicPowReduceTests {
    @Test func aPunchIsAStillCrossfade() {
        var model = ComicPowModel(reduceMotion: true)
        model.press()
        for _ in 0..<20 { model.step(ComicPowReel.dt) }
        #expect(model.scaleX == 1)
        #expect(model.scaleY == 1)
        #expect(model.punch() == [.fired])
        model.step(ComicPowReel.dt)
        #expect(model.debris.isEmpty)
        #expect(model.smoke.isEmpty)
        #expect(model.shake == .zero)
        #expect(model.scaleX == 1)
        #expect(model.burst != nil)
        #expect(model.burst?.rays.isEmpty == true)
        #expect(model.word?.text == "POW!")
        #expect(model.word?.scale == 1)
        var faded = ComicPowModel(reduceMotion: true)
        _ = faded.punch()
        for _ in 0..<11 { faded.step(ComicPowReel.dt) }
        #expect((faded.burst?.opacity ?? 0) > 0.9)
        #expect((faded.word?.opacity ?? 0) > 0.9)
        for _ in 0..<20 { faded.step(ComicPowReel.dt) }
        #expect(faded.burst == nil)
        #expect(faded.word == nil)
        #expect(!faded.needsClock)
    }

    @Test func switchingItOnDropsTheDebris() {
        var model = ComicPowModel()
        _ = model.punch()
        for _ in 0..<8 { model.step(ComicPowReel.dt) }
        #expect(!model.debris.isEmpty)
        model.setReduceMotion(true)
        #expect(model.debris.isEmpty)
        #expect(model.smoke.isEmpty)
        #expect(model.shake == .zero)
        #expect(model.scaleY == 1)
        model.step(ComicPowReel.dt)
        #expect(model.burst != nil)
        #expect(model.word != nil)
        model.setReduceMotion(true)
        #expect(model.burst != nil)
    }
}

@Suite("Clock") struct ComicPowClockTests {
    @Test func aBadStepDoesNothingAndALongStepClamps() {
        var model = ComicPowModel()
        #expect(model.punch() == [.fired])
        let spawned = model
        model.step(.nan)
        model.step(0)
        model.step(-0.4)
        #expect(model == spawned)
        model.step(2)
        #expect(abs(model.effectAge - WhimsySpring.maxFrame) < 1e-12)
        #expect(model.effectAge < ComicPowTuning.burstLife)
        #expect(model.burst != nil)
    }
}

@Suite("Reel") struct ComicPowReelTests {
    @Test func theStillsHitTheirPhases() {
        let idle = ComicPowReel.model(atFrame: 8)
        #expect(!idle.pressed)
        #expect(idle.scaleY == 1)
        #expect(idle.burst == nil)

        let held = ComicPowReel.model(atFrame: 46)
        #expect(held.pressed)
        #expect(held.scaleY < 0.78)
        #expect(held.scaleX > 1.2)
        #expect(held.burst == nil)

        let popped = ComicPowReel.model(atFrame: 64)
        #expect(!popped.pressed)
        #expect(popped.scaleY > 1.02)
        #expect(popped.burst != nil)
        #expect((popped.burst?.opacity ?? 0) > 0.5)
        #expect((popped.burst?.radiusScale ?? 0) > 0.7)
        #expect(popped.word?.text == "POW!")

        let debris = ComicPowReel.model(atFrame: 78)
        #expect(debris.debris.count == ComicPowTuning.debrisCount)
        let meanY = debris.debris.map(\.position.y).reduce(0, +) / Double(debris.debris.count)
        #expect(meanY > ComicPowTuning.buttonCenter.y + 12)

        let word = ComicPowReel.model(atFrame: 70)
        #expect((word.word?.scale ?? 0) > 1.04)
        #expect(word.word?.text == "POW!")

        let smoke = ComicPowReel.model(atFrame: 98)
        #expect(smoke.smokeOpacity > 0.02)
        #expect(smoke.smokeOpacity < 0.45)
        let high = smoke.smoke.map(\.center.y).min() ?? 0
        #expect(high < ComicPowTuning.buttonCenter.y - 4)

        let calm = ComicPowReel.model(atFrame: ComicPowReel.stills[6].frame)
        #expect(calm.reduceMotion)
        #expect(calm.debris.isEmpty)
        #expect(calm.scaleX == 1)
        #expect(calm.scaleY == 1)
        #expect(calm.burst != nil)
        #expect(calm.word != nil)
        #expect((calm.burst?.opacity ?? 0) > 0.8)
        #expect(ComicPowReel.model(atFrame: 40) == ComicPowReel.model(atFrame: 40))
    }
}
