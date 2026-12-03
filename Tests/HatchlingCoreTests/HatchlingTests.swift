import Foundation
import Testing
@testable import HatchlingThemeMorphCore

private func run(_ model: inout HatchlingModel, seconds: Double) {
    var left = seconds
    while left > 1e-9 {
        let dt = min(left, HatchlingTuning.maxFrame)
        _ = model.step(dt)
        left -= dt
    }
}

@Suite("Themes") struct HatchlingThemeTests {
    @Test func samplesAreTheFourTempers() {
        let themes = [HatchTheme].samples
        #expect(themes.map(\.name) == ["Ember", "Frost", "Storm", "Gold"])
        #expect(themes.map(\.gem) == [.crystal, .droplet, .spike, .round])
        #expect(themes[0].background.red > themes[0].background.blue)
        #expect(themes[1].background.blue > themes[1].background.red)
        #expect(themes[2].background.blue > themes[2].background.green)
        #expect(themes[3].background.red > themes[3].background.blue)
        let model = HatchlingModel()
        #expect(model.selection == 0)
        #expect(model.accessibilityLabel == "Hatchling")
        #expect(model.accessibilityValue == "Ember, 1 of 4")
        #expect(model.frame.wipes)
        #expect(model.frame.wipe == 1)
        #expect(model.frame.creature.scaleX == 1)
        #expect(model.frame.creature.scaleY == 1)
        #expect(model.frame.words[1].text == "Ember")
        #expect(model.frame.words[1].opacity == 1)
        #expect(model.frame.words[0].opacity == 0)
        #expect(model.frame.gems.count == HatchlingTuning.gemCount)
        #expect(model.frame.shards.count == HatchlingTuning.shardCount)
        #expect(model.frame.gems.allSatisfy { $0.shape == HatchGemShape.crystal.rawValue })
    }

    @Test func colourMixesRoundTripAndDiverge() {
        let ember = HatchlingTuning.sampleThemes[0].background
        let frost = HatchlingTuning.sampleThemes[1].background
        let same = HatchlingMath.oklabLerp(ember, frost, 0)
        #expect(abs(same.red - ember.red) < 1e-6)
        #expect(abs(same.green - ember.green) < 1e-6)
        #expect(abs(same.blue - ember.blue) < 1e-6)
        let end = HatchlingMath.oklabLerp(ember, frost, 1)
        #expect(abs(end.blue - frost.blue) < 1e-6)
        let oklab = HatchlingMath.oklabLerp(ember, frost, 0.5)
        let linear = HatchlingMath.linearLerp(ember, frost, 0.5)
        #expect(abs(oklab.red - linear.red) + abs(oklab.green - linear.green) + abs(oklab.blue - linear.blue) > 1e-3)
        let gray = HatchlingMath.linearLerp(HatchRGB(0, 0, 0), HatchRGB(1, 1, 1), 0.5)
        #expect(gray.red > 0.7)
        #expect(gray.red < 0.8)
        #expect(HatchRGB(.nan, 2, -1) == HatchRGB(0, 1, 0))
    }

    @Test func shorteningTheThemeListClampsAndStaysThere() {
        var model = HatchlingModel(selection: 3)
        #expect(model.selection == 3)
        #expect(model.accessibilityValue == "Gold, 4 of 4")
        model.setThemes(Array([HatchTheme].samples.prefix(2)))
        #expect(model.selection == 1)
        #expect(model.theme.name == "Frost")
        #expect(model.accessibilityValue == "Frost, 2 of 2")
        #expect(model.frame.tabs.map(\.name) == ["Ember", "Frost"])
        model.setThemes([HatchTheme].samples)
        #expect(model.selection == 1)
        #expect(model.accessibilityValue == "Frost, 2 of 4")
        model.setThemes([])
        #expect(model.selection == 0)
        #expect(model.accessibilityValue == "No themes")
    }

    @Test func anEmptyListStaysQuiet() {
        var model = HatchlingModel(themes: [])
        #expect(model.select(1).isEmpty)
        #expect(model.accessibilityValue == "No themes")
        #expect(model.tabIndex(at: Vec2(40, 120)) == nil)
        #expect(model.frame.tabs.isEmpty)
        #expect(model.frame.words[1].text == "Ember")
        _ = model.step(.nan)
        #expect(model.elapsed == 0)
    }
}

@Suite("Morph") struct HatchlingMorphTests {
    @Test func aTabWipesTheWordAndBouncesTheCreature() {
        var model = HatchlingModel(seed: 4)
        #expect(model.select(0).isEmpty)
        let events = model.select(1)
        #expect(events == [.selected("Frost")])
        #expect(model.accessibilityValue == "Frost, 2 of 4")
        #expect(model.wipe == 0)
        #expect(model.fromIndex == 0)
        #expect(model.frame.words[0].text == "Ember")
        #expect(model.frame.words[0].opacity == 1)
        #expect(model.frame.words[1].text == "Frost")
        #expect(model.frame.words[1].opacity == 0)
        #expect(model.frame.words[1].center.x > HatchlingTuning.wordCenter.x + 200)
        #expect(model.frame.wipes)
        #expect(model.frame.backgroundMix.blue < model.frame.backgroundTo.blue)
        var sawTall = false
        var sawSquash = false
        var settled = false
        for _ in 0..<40 {
            let step = model.step(HatchlingTuning.maxFrame)
            let pose = model.frame.creature
            if pose.scaleY > 1.04 { sawTall = true }
            if pose.scaleY < 0.98 { sawSquash = true }
            #expect((pose.scaleY - 1) * (pose.scaleX - 1) <= 1e-9)
            if step.contains(.settled) { settled = true }
        }
        #expect(sawTall)
        #expect(sawSquash)
        #expect(settled)
        #expect(model.wipe == 1)
        #expect(model.fromIndex == 1)
        #expect(model.frame.words[1].opacity == 1)
        #expect(abs(model.frame.words[1].center.x - HatchlingTuning.wordCenter.x) < 1e-9)
        #expect(model.frame.words[0].opacity == 0)
        #expect(model.frame.gems.allSatisfy { $0.shape == HatchGemShape.droplet.rawValue })
        #expect(abs(model.frame.creature.scaleX - 1) < 0.02)
        #expect(abs(model.frame.creature.scaleY - 1) < 0.02)
    }

    @Test func theMiddleOfAWipeSlidesBothWordsAndDipsTheGems() {
        var model = HatchlingModel()
        _ = model.select(2)
        run(&model, seconds: HatchlingTuning.wipeDuration * 0.5)
        let frame = model.frame
        #expect(frame.wipe > 0.45 && frame.wipe < 0.55)
        #expect(frame.words[0].center.x < HatchlingTuning.wordCenter.x - 40)
        #expect(frame.words[1].center.x > HatchlingTuning.wordCenter.x + 40)
        #expect(frame.words[0].opacity > 0.2 && frame.words[0].opacity < 0.8)
        #expect(frame.words[1].opacity > 0.2 && frame.words[1].opacity < 0.8)
        #expect(frame.gems.allSatisfy { $0.scale < 0.4 })
        #expect(frame.backgroundMix.red != frame.backgroundFrom.red)
        #expect(frame.wipes)
        let edge = frame.wipe * HatchlingTuning.sceneWidth
        #expect(edge > 150 && edge < 240)
    }

    @Test func aRetargetRestartsFromTheThemeInFlight() {
        var model = HatchlingModel()
        _ = model.select(1)
        _ = model.step(0.1)
        #expect(model.wipe > 0 && model.wipe < 1)
        let events = model.select(3)
        #expect(events == [.selected("Gold")])
        #expect(model.fromIndex == 1)
        #expect(model.toIndex == 3)
        #expect(model.wipe == 0)
        #expect(model.select(9) == [])
        #expect(model.toIndex == 3)
        #expect(model.adjust(by: 1).isEmpty)
        #expect(model.adjust(by: -1) == [.selected("Storm")])
        #expect(model.selection == 2)
    }

    @Test func aLongFrameOnlyAdvancesByTheCap() {
        var model = HatchlingModel()
        _ = model.select(1)
        _ = model.step(2)
        #expect(abs(model.elapsed - HatchlingTuning.maxFrame) < 1e-12)
        #expect(model.wipe < 0.2)
        #expect(!model.frame.creature.scaleY.isNaN)
        _ = model.step(0)
        _ = model.step(-1)
        #expect(abs(model.elapsed - HatchlingTuning.maxFrame) < 1e-12)
    }

    @Test func tabsHitTheirOwnPills() {
        let model = HatchlingModel()
        let first = HatchlingTuning.tabRect(index: 0, count: 4)
        #expect(model.tabIndex(at: Vec2(first.midX, first.midY)) == 0)
        let second = HatchlingTuning.tabRect(index: 1, count: 4)
        let gap = Vec2((first.x + first.width + second.x) / 2, first.midY)
        #expect(model.tabIndex(at: gap) == nil)
        #expect(model.tabIndex(at: HatchlingTuning.creatureCenter) == nil)
        #expect(model.tabIndex(at: Vec2(second.midX, second.midY)) == 1)
    }
}

@Suite("Parallax") struct HatchlingParallaxTests {
    @Test func theSameSeedReplaysAndAnotherSeedDoesNot() {
        let left = HatchlingModel(seed: 42).frame
        let right = HatchlingModel(seed: 42).frame
        let other = HatchlingModel(seed: 99).frame
        #expect(left.shards.map(\.x) == right.shards.map(\.x))
        #expect(left.gems.map(\.y) == right.gems.map(\.y))
        let moved = zip(left.shards, other.shards).contains { $0.x != $1.x || $0.y != $1.y }
        #expect(moved)
        #expect(HatchlingReel.model(at: 1.2) == HatchlingReel.model(at: 1.2))
    }

    @Test func aDragTiltsDeeperShardsFurther() {
        var still = HatchlingModel(seed: 3)
        var dragged = HatchlingModel(seed: 3)
        dragged.setDrag(Vec2(80, -40))
        for _ in 0..<45 {
            _ = still.step(HatchlingReel.dt)
            _ = dragged.step(HatchlingReel.dt)
        }
        #expect(dragged.frame.tilt.x > 40)
        #expect(dragged.frame.tilt.y < -10)
        let deltas = zip(still.frame.shards, dragged.frame.shards).map { abs($1.x - $0.x) }
        #expect(deltas.allSatisfy { $0 > 1 })
        let deepest = zip(dragged.frame.shards, deltas).max { $0.0.depth < $1.0.depth }
        let shallow = zip(dragged.frame.shards, deltas).min { $0.0.depth < $1.0.depth }
        #expect((deepest?.1 ?? 0) > (shallow?.1 ?? 1))
        dragged.setDrag(nil)
        run(&dragged, seconds: 1.4)
        #expect(abs(dragged.frame.tilt.x) < 1)
        #expect(abs(dragged.frame.tilt.y) < 1)
    }

    @Test func theCreatureBlinksThenOpens() {
        var model = HatchlingModel(seed: 8)
        var sawShut = false
        var sawOpen = false
        for _ in 0..<260 {
            _ = model.step(HatchlingReel.dt)
            if model.frame.creature.blink > 0.9 { sawShut = true }
            if sawShut && model.frame.creature.blink == 0 { sawOpen = true }
        }
        #expect(sawShut)
        #expect(sawOpen)
        #expect(model.needsClock)
    }
}

@Suite("Reduce Motion") struct HatchlingReduceMotionTests {
    @Test func themesCrossfadeWithoutBounceOrParallax() {
        var model = HatchlingModel(seed: 5, reduceMotion: true)
        let before = model.frame.shards.map { ($0.x, $0.y) }
        let events = model.select(1)
        #expect(events == [.selected("Frost")])
        model.setDrag(Vec2(60, 30))
        run(&model, seconds: HatchlingTuning.wipeDuration * 0.5)
        let frame = model.frame
        #expect(!frame.wipes)
        #expect(frame.tilt == .zero)
        #expect(frame.creature.scaleX == 1)
        #expect(frame.creature.scaleY == 1)
        #expect(frame.creature.blink == 0)
        #expect(frame.creature.wing == 0)
        #expect(frame.words[0].center.x == HatchlingTuning.wordCenter.x)
        #expect(frame.words[1].center.x == HatchlingTuning.wordCenter.x)
        #expect(frame.words[0].opacity > 0.4 && frame.words[0].opacity < 0.6)
        #expect(frame.words[1].opacity > 0.4 && frame.words[1].opacity < 0.6)
        #expect(frame.gems.allSatisfy { $0.crossfade && $0.scale == 1 })
        #expect(frame.gems.allSatisfy { abs($0.outgoingOpacity - $0.incomingOpacity) < 0.15 })
        #expect(frame.shards.map(\.x) == before.map(\.0))
        #expect(frame.shards.map(\.y) == before.map(\.1))
        #expect(!model.needsClock == false)
        run(&model, seconds: 1)
        #expect(model.wipe == 1)
        #expect(!model.needsClock)
        model.setReduceMotion(false)
        #expect(model.needsClock)
    }
}
