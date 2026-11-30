import Foundation
import Testing
@testable import BendBracketCore

@Suite("Geometry") struct BendBracketGeometryTests {
    @Test func theRowsSitOnAFixedPitch() {
        #expect(BendBracketArticle.titles.count == 7)
        #expect(BendBracketArticle.titles[0] == "Opening")
        #expect(BendBracketArticle.titles[3] == "Method")
        #expect(BendBracketMath.rowCenter(0) == BendBracketTuning.firstRowCenter)
        #expect(BendBracketMath.rowCenter(3) - BendBracketMath.rowCenter(0) == 3 * BendBracketTuning.rowPitch)
        let top = BendBracketMath.lineTop(count: 7)
        let bottom = BendBracketMath.lineBottom(count: 7)
        #expect(top < BendBracketMath.rowCenter(0))
        #expect(bottom > BendBracketMath.rowCenter(6))
        #expect(bottom < BendBracketTuning.sceneHeight)
        #expect(BendBracketArticle.origins[0] == 0)
        #expect(BendBracketArticle.origins[3] == 320 + 360 + 340)
        var cursor = 0.0
        for section in BendBracketArticle.sections {
            #expect(section.origin == cursor)
            #expect(section.height > 200)
            cursor += section.height
        }
    }

    @Test func theBracketIsFlatInTheMiddleAndOnTheSpineOutside() {
        #expect(BendBracketMath.bracket(0) == 1)
        #expect(BendBracketMath.bracket(0.4) == 1)
        #expect(BendBracketMath.bracket(1) == 0)
        #expect(BendBracketMath.bracket(1.4) == 0)
        #expect(BendBracketMath.bracket(0.85) > 0.2)
        #expect(BendBracketMath.bracket(0.85) < 0.95)
        #expect(BendBracketMath.bracket(-0.85) == BendBracketMath.bracket(0.85))
        #expect(BendBracketMath.reach(halfWidth: BendBracketTuning.settledHalf) == BendBracketTuning.settledReach)
        let stretched = BendBracketMath.reach(halfWidth: BendBracketTuning.settledHalf * 2)
        #expect(abs(stretched - BendBracketTuning.settledReach / 2.squareRoot()) < 1e-12)
        #expect(stretched < BendBracketTuning.settledReach)
        #expect(BendBracketMath.reach(halfWidth: 4) == BendBracketTuning.settledReach)

        let pose = BendBracketPose(
            center: BendBracketMath.rowCenter(3),
            halfWidth: BendBracketTuning.settledHalf,
            reach: BendBracketTuning.settledReach,
            opacity: 1
        )
        let points = BendBracketMath.samples(
            pose: pose,
            seed: BendBracketTuning.defaultSeed,
            shimmer: 0,
            lineTop: BendBracketMath.lineTop(count: 7),
            lineBottom: BendBracketMath.lineBottom(count: 7)
        )
        #expect(points.count == BendBracketTuning.sampleCount)
        #expect(abs(points[0].x - BendBracketTuning.lineX) < 1e-9)
        #expect(abs(points[points.count - 1].x - BendBracketTuning.lineX) < 1e-9)
        let peak = points.max(by: { $0.x < $1.x })!
        #expect(abs(peak.x - (BendBracketTuning.lineX + BendBracketTuning.settledReach)) < 1e-6)
        #expect(abs(peak.y - pose.center) < BendBracketTuning.settledHalf * 0.7)
        let flat = points.filter { abs($0.x - peak.x) < 1e-6 }
        #expect(flat.count >= 3)
    }

    @Test func theSameSeedRepeatsAndADifferentSeedShimmers() {
        let pose = BendBracketPose(center: 400, halfWidth: 30, reach: 16, opacity: 1)
        let top = BendBracketMath.lineTop(count: 7)
        let bottom = BendBracketMath.lineBottom(count: 7)
        let left = BendBracketMath.samples(pose: pose, seed: 54, shimmer: 1, lineTop: top, lineBottom: bottom)
        let again = BendBracketMath.samples(pose: pose, seed: 54, shimmer: 1, lineTop: top, lineBottom: bottom)
        let right = BendBracketMath.samples(pose: pose, seed: 99, shimmer: 1, lineTop: top, lineBottom: bottom)
        let quiet = BendBracketMath.samples(pose: pose, seed: 99, shimmer: 0, lineTop: top, lineBottom: bottom)
        #expect(left == again)
        #expect(left != right)
        #expect(quiet[40].x != left[40].x)
        #expect(abs(quiet[0].x - BendBracketTuning.lineX) < 1e-9)
        #expect(abs(BendBracketMath.shimmer(seed: 54, index: 7)) <= 1)
    }

    @Test func scrollAndVisibleTopsAgree() {
        let origins = BendBracketArticle.origins
        let anchor = BendBracketTuning.scrollAnchor
        let parked = BendBracketMath.offset(forSelection: 3, origins: origins, anchor: anchor)
        #expect(BendBracketMath.index(scrollOffset: 0, origins: origins, anchor: anchor) == 0)
        #expect(BendBracketMath.index(scrollOffset: parked, origins: origins, anchor: anchor) == 3)
        #expect(BendBracketMath.index(scrollOffset: parked - 2, origins: origins, anchor: anchor) == 2)
        let later = BendBracketMath.offset(forSelection: 5, origins: origins, anchor: anchor)
        #expect(BendBracketMath.index(scrollOffset: later, origins: origins, anchor: anchor) == 5)
        let tops = origins.map { $0 - parked }
        #expect(BendBracketMath.index(visibleTops: tops, anchor: anchor) == 3)
        #expect(BendBracketMath.index(visibleTops: [], anchor: anchor) == 0)
        #expect(BendBracketMath.index(scrollOffset: .nan, origins: origins, anchor: anchor) == 0)
        #expect(BendBracketMath.offset(forSelection: 0, origins: origins, anchor: anchor) == 0)
    }
}

@Suite("Motion") struct BendBracketMotionTests {
    @Test func itIdlesOnTheFirstRow() {
        let model = BendBracketModel()
        #expect(model.selection == 0)
        #expect(model.center == BendBracketMath.rowCenter(0))
        #expect(model.centerVelocity == 0)
        #expect(model.halfWidth == BendBracketTuning.settledHalf)
        #expect(model.reach == BendBracketTuning.settledReach)
        #expect(model.shimmerEnvelope == 0)
        #expect(model.emphasis(at: 0) == 1)
        #expect(model.emphasis(at: 1) == 0)
        #expect(model.slide(at: 0) == BendBracketTuning.titleSlide)
        #expect(model.slide(at: 2) == 0)
        #expect(model.strokes.count == 1)
        #expect(model.strokes[0].opacity == 1)
        #expect(!model.needsClock)
        #expect(model.accessibilityValue == "Opening, 1 of 7")
        #expect(model.samples(for: model.strokes[0])[0].x == BendBracketTuning.lineX)
    }

    @Test func aJumpStretchesOnTheWayAndSettlesOnItemFour() {
        var model = BendBracketModel()
        let events = model.select(3)
        #expect(events == [.tick])
        #expect(model.selection == 3)
        #expect(model.center == BendBracketMath.rowCenter(0))
        #expect(model.centerVelocity > 100)
        #expect(model.needsClock)
        var peakWidth = model.halfWidth
        var sawShimmer = false
        for _ in 0..<18 {
            model.step(BendBracketReel.dt)
            peakWidth = max(peakWidth, model.halfWidth)
            if model.shimmerEnvelope > 0.2 { sawShimmer = true }
        }
        #expect(peakWidth > BendBracketTuning.settledHalf + 12)
        #expect(model.halfWidth > BendBracketTuning.settledHalf + 6)
        #expect(model.reach < BendBracketTuning.settledReach - 1)
        #expect(model.center > BendBracketMath.rowCenter(0) + 30)
        #expect(model.center < BendBracketMath.rowCenter(3))
        #expect(sawShimmer)
        #expect(model.emphasis(at: 0) < 0.5)
        for _ in 0..<120 { model.step(BendBracketReel.dt) }
        #expect(abs(model.center - BendBracketMath.rowCenter(3)) < 0.5)
        #expect(abs(model.centerVelocity) < 1)
        #expect(model.halfWidth < BendBracketTuning.settledHalf + 1.5)
        #expect(model.reach > BendBracketTuning.settledReach - 0.6)
        #expect(model.emphasis(at: 3) > 0.95)
        #expect(model.emphasis(at: 2) < 0.2)
        #expect(model.emphasis(at: 4) < 0.2)
        #expect(model.shimmerEnvelope < 0.05)
        #expect(!model.needsClock)
        #expect(model.accessibilityValue == "Method, 4 of 7")
        #expect(model.select(3).isEmpty)
    }

    @Test func theSameInputsStayOnTheSamePath() {
        var left = BendBracketModel(seed: 54)
        var right = BendBracketModel(seed: 54)
        #expect(left.select(3) == right.select(3))
        for _ in 0..<24 {
            left.step(BendBracketReel.dt)
            right.step(BendBracketReel.dt)
            #expect(left.center == right.center)
            #expect(left.halfWidth == right.halfWidth)
            #expect(left.reach == right.reach)
            #expect(left.shimmerEnvelope == right.shimmerEnvelope)
            #expect(left.samples(for: left.strokes[0]) == right.samples(for: right.strokes[0]))
        }
        #expect(left == right)
        var other = BendBracketModel(seed: 7)
        _ = other.select(3)
        for _ in 0..<24 { other.step(BendBracketReel.dt) }
        #expect(other.center == left.center)
        #expect(other.samples(for: other.strokes[0]) != left.samples(for: left.strokes[0]))
        #expect(BendBracketReel.model(atFrame: 40) == BendBracketReel.model(atFrame: 40))
    }

    @Test func aLongFrameOnlyAdvancesByTheCap() {
        var model = BendBracketModel()
        model.step(.nan)
        model.step(0)
        model.step(-0.2)
        #expect(model.center == BendBracketMath.rowCenter(0))
        #expect(model.elapsed == 0)
        #expect(model.select(3) == [.tick])
        let kicked = model
        model.step(.nan)
        model.step(0)
        #expect(model == kicked)
        model.step(1)
        #expect(abs(model.elapsed - WhimsySpring.maxFrame) < 1e-12)
        #expect(model.center > BendBracketMath.rowCenter(0))
        #expect(model.center < BendBracketMath.rowCenter(3) + 40)
        #expect(model.selection == 3)
    }

    @Test func countsClampAndAnEmptyListStaysQuiet() {
        var high = BendBracketModel(selection: 40)
        #expect(high.selection == 6)
        #expect(high.select(100) == [])
        #expect(high.select(-2) == [.tick])
        #expect(high.selection == 0)
        var empty = BendBracketModel(items: [])
        #expect(empty.count == 0)
        #expect(empty.select(1).isEmpty)
        #expect(empty.strokes.isEmpty)
        #expect(empty.accessibilityValue == "No sections")
        #expect(!empty.needsClock)
        empty.setItems(BendBracketArticle.titles)
        #expect(empty.count == 7)
        empty.setItems(["Only"])
        #expect(empty.selection == 0)
        #expect(empty.center == BendBracketMath.rowCenter(0))
        #expect(empty.accessibilityValue == "Only, 1 of 1")
    }

    @Test func aSecondJumpKeepsTheSpring() {
        var model = BendBracketModel()
        _ = model.select(6)
        for _ in 0..<24 { model.step(BendBracketReel.dt) }
        let mid = model.center
        #expect(mid > BendBracketMath.rowCenter(2))
        #expect(model.select(0) == [.tick])
        #expect(model.center == mid)
        #expect(model.centerVelocity < 0)
        for _ in 0..<180 { model.step(BendBracketReel.dt) }
        #expect(abs(model.center - BendBracketMath.rowCenter(0)) < 0.8)
        #expect(model.selection == 0)
        #expect(model.halfWidth < BendBracketTuning.settledHalf + 1.5)
    }
}

@Suite("Reduce Motion") struct BendBracketReduceTests {
    @Test func theBulgeJumpsAndCrossfades() {
        var model = BendBracketModel(reduceMotion: true)
        #expect(model.strokes.count == 1)
        #expect(model.strokes[0].center == BendBracketMath.rowCenter(0))
        let events = model.select(3)
        #expect(events == [.tick])
        #expect(model.center == BendBracketMath.rowCenter(3))
        #expect(model.centerVelocity == 0)
        #expect(model.halfWidth == BendBracketTuning.settledHalf)
        #expect(model.reach == BendBracketTuning.settledReach)
        #expect(model.shimmerEnvelope == 0)
        #expect(model.strokes.count == 2)
        #expect(model.strokes[0].center == BendBracketMath.rowCenter(0))
        #expect(model.strokes[1].center == BendBracketMath.rowCenter(3))
        #expect(model.strokes[0].halfWidth == BendBracketTuning.settledHalf)
        #expect(model.strokes[1].reach == BendBracketTuning.settledReach)
        #expect(abs(model.strokes[0].opacity - 1) < 1e-12)
        #expect(model.strokes[1].opacity == 0)
        #expect(model.emphasis(at: 0) == 1)
        #expect(model.emphasis(at: 3) == 0)
        #expect(model.needsClock)
        var clamped = model
        clamped.step(1)
        #expect(abs(clamped.fadeProgress - (WhimsySpring.maxFrame / BendBracketTuning.crossfadeDuration)) < 1e-12)
        let halfSteps = 20
        let slice = BendBracketTuning.crossfadeDuration / Double(halfSteps * 2)
        for _ in 0..<halfSteps { model.step(slice) }
        #expect(abs(model.fadeProgress - 0.5) < 1e-9)
        #expect(abs(model.strokes[0].opacity - 0.5) < 1e-9)
        #expect(abs(model.strokes[1].opacity - 0.5) < 1e-9)
        #expect(model.strokes[0].center == BendBracketMath.rowCenter(0))
        #expect(model.strokes[1].center == BendBracketMath.rowCenter(3))
        #expect(abs(model.emphasis(at: 0) - 0.5) < 1e-9)
        #expect(abs(model.emphasis(at: 3) - 0.5) < 1e-9)
        #expect(model.emphasis(at: 1) == 0)
        for _ in 0..<halfSteps { model.step(slice) }
        #expect(model.fadeProgress == 1)
        #expect(model.strokes.count == 1)
        #expect(model.strokes[0].center == BendBracketMath.rowCenter(3))
        #expect(model.strokes[0].opacity == 1)
        #expect(model.emphasis(at: 3) == 1)
        #expect(model.emphasis(at: 0) == 0)
        #expect(!model.needsClock)
        #expect(model.elapsed == 0)
    }

    @Test func turningReduceMotionOnDropsTheTravel() {
        var model = BendBracketModel()
        _ = model.select(4)
        for _ in 0..<6 { model.step(BendBracketReel.dt) }
        #expect(model.halfWidth > BendBracketTuning.settledHalf)
        model.setReduceMotion(true)
        #expect(model.reduceMotion)
        #expect(model.center == BendBracketMath.rowCenter(4))
        #expect(model.halfWidth == BendBracketTuning.settledHalf)
        #expect(model.shimmerEnvelope == 0)
        #expect(model.strokes.count == 1)
        #expect(!model.needsClock)
        model.setReduceMotion(true)
        #expect(model.selection == 4)
        model.setReduceMotion(false)
        #expect(!model.reduceMotion)
        #expect(model.center == BendBracketMath.rowCenter(4))
        #expect(!model.needsClock)
    }
}

@Suite("Scroll") struct BendBracketScrollTests {
    @Test func scrollingTicksOncePerSection() {
        var model = BendBracketModel()
        let origins = BendBracketArticle.origins
        let anchor = BendBracketTuning.scrollAnchor
        let toMethod = BendBracketMath.offset(forSelection: 3, origins: origins, anchor: anchor)
        #expect(model.setScroll(0).isEmpty)
        #expect(model.selection == 0)
        let events = model.setScroll(toMethod)
        #expect(events == [.tick])
        #expect(model.selection == 3)
        #expect(model.scrollOffset == toMethod)
        #expect(model.centerVelocity > 0)
        #expect(model.setScroll(toMethod + 4).isEmpty)
        #expect(model.selection == 3)
        model.step(.nan)
        let results = BendBracketMath.offset(forSelection: 5, origins: origins, anchor: anchor)
        #expect(model.setScroll(results) == [.tick])
        #expect(model.selection == 5)
        #expect(model.setScroll(.infinity) == [.tick])
        #expect(model.selection == 0)
        #expect(model.scrollOffset == 0)
        #expect(model.setScroll(.nan).isEmpty)
        #expect(model.scrollOffset == 0)
    }

    @Test func theReelHitsEveryStill() {
        let idle = BendBracketReel.model(atFrame: 12)
        #expect(idle.selection == 0)
        #expect(abs(idle.center - BendBracketMath.rowCenter(0)) < 0.01)
        #expect(idle.scrollOffset == 0)
        #expect(!idle.reduceMotion)
        #expect(idle.halfWidth < BendBracketTuning.settledHalf + 0.01)

        let mid = BendBracketReel.model(atFrame: 36)
        #expect(mid.selection == 3)
        #expect(mid.halfWidth > BendBracketTuning.settledHalf + 10)
        #expect(mid.center > BendBracketMath.rowCenter(0) + 40)
        #expect(mid.center < BendBracketMath.rowCenter(3) - 10)
        #expect(mid.scrollOffset > 0)
        #expect(mid.scrollOffset < 400)

        let settled = BendBracketReel.model(atFrame: 130)
        #expect(settled.selection == 3)
        #expect(abs(settled.center - BendBracketMath.rowCenter(3)) < 1.2)
        #expect(settled.halfWidth < BendBracketTuning.settledHalf + 2)
        #expect(settled.emphasis(at: 3) > 0.9)
        #expect(settled.scrollOffset > 700)

        let scrolled = BendBracketReel.model(atFrame: 330)
        #expect(scrolled.selection == 5)
        #expect(scrolled.scrollOffset > 1500)
        #expect(abs(scrolled.center - BendBracketMath.rowCenter(5)) < 1.5)
        #expect(scrolled.emphasis(at: 5) > 0.9)
        #expect(!scrolled.reduceMotion)

        let faded = BendBracketReel.model(atFrame: 378)
        #expect(faded.reduceMotion)
        #expect(faded.selection == 3)
        #expect(faded.strokes.count == 2)
        #expect(faded.strokes[0].center == BendBracketMath.rowCenter(0))
        #expect(faded.strokes[1].center == BendBracketMath.rowCenter(3))
        #expect(faded.fadeProgress > 0.35)
        #expect(faded.fadeProgress < 0.65)
        #expect(faded.halfWidth == BendBracketTuning.settledHalf)
        #expect(BendBracketReel.model(at: 0).selection == 0)
        #expect(BendBracketReel.frameCount(0) == 0)
        #expect(BendBracketReel.frameCount(BendBracketReel.dt) == 1)
        #expect(BendBracketReel.stills.count == 5)
        #expect(BendBracketReel.duration == Double(BendBracketReel.totalFrames) * BendBracketReel.dt)
    }
}
