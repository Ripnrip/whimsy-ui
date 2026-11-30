import Foundation
import Testing
@testable import HoloDepthDissolveCore

@Suite("Depth and fluid") struct HoloDepthFieldTests {
    @Test func theCentreIsNearerThanACorner() {
        let center = HoloDepthMath.proceduralDepth(u: 0.5, v: 0.5, seed: HoloDepthTuning.defaultSeed)
        let corner = HoloDepthMath.proceduralDepth(u: 0.02, v: 0.02, seed: HoloDepthTuning.defaultSeed)
        #expect(center > 0.7)
        #expect(corner < 0.3)
        #expect(center > corner + 0.45)
        #expect(center <= 1)
        #expect(corner >= 0)
    }

    @Test func theSameSeedStaysOnTheSameDepth() {
        let left = HoloDepthMath.proceduralDepth(u: 0.37, v: 0.64, seed: 55)
        let right = HoloDepthMath.proceduralDepth(u: 0.37, v: 0.64, seed: 55)
        let other = HoloDepthMath.proceduralDepth(u: 0.37, v: 0.64, seed: 99)
        #expect(left == right)
        #expect(left != other)
        let again = HoloDepthMath.sample(u: 0.37, v: 0.64, progress: 0.4, time: 0.2, seed: 55)
        let twin = HoloDepthMath.sample(u: 0.37, v: 0.64, progress: 0.4, time: 0.2, seed: 55)
        #expect(again == twin)
    }

    @Test func nearPixelsLiftBeforeFarPixels() {
        let near = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0.25, time: 0.2, seed: 55)
        let far = HoloDepthMath.sample(u: 0.02, v: 0.02, progress: 0.25, time: 0.2, seed: 55)
        #expect(near.fluid > 0.3)
        #expect(far.fluid < 0.08)
        #expect(near.fluid > far.fluid + 0.25)
        #expect(near.offset.length > far.offset.length)
        #expect(near.filmMix > far.filmMix)
    }

    @Test func theMiddleIsTheFluidPeakAndTheEndsArePhotographs() {
        let start = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0, time: 1, seed: 55)
        let quarter = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0.25, time: 1, seed: 55)
        let peakNear = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0.5, time: 1, seed: 55)
        let peakFar = HoloDepthMath.sample(u: 0.02, v: 0.02, progress: 0.5, time: 1, seed: 55)
        let late = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0.75, time: 1, seed: 55)
        let end = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 1, time: 1, seed: 55)
        #expect(start.fluid == 0)
        #expect(start.offset == .zero)
        #expect(start.filmMix == 0)
        #expect(start.sourceB == 0)
        #expect(start.photo == 1)
        #expect(peakNear.fluid == 1)
        #expect(peakFar.fluid == 1)
        #expect(abs(peakNear.filmMix - HoloDepthTuning.filmPeak) < 1e-12)
        #expect(peakNear.photo == 1 - peakNear.filmMix)
        #expect(peakNear.offset.length > 0.01)
        #expect(late.fluid > 0.3)
        #expect(HoloDepthMath.sample(u: 0.02, v: 0.02, progress: 0.75, time: 1, seed: 55).fluid < 0.08)
        #expect(end.fluid == 0)
        #expect(end.offset == .zero)
        #expect(end.sourceB == 1)
        #expect(quarter.fluid > 0.3)
        #expect(quarter.fluid < 1)
    }

    @Test func theSwirlMovesWhenTimeMoves() {
        let early = HoloDepthMath.sample(u: 0.42, v: 0.58, progress: 0.5, time: 0.1, seed: 55)
        let later = HoloDepthMath.sample(u: 0.42, v: 0.58, progress: 0.5, time: 1.6, seed: 55)
        #expect(early.offset != later.offset)
        #expect(early.film != later.film)
        #expect(early.film.red >= 0 && early.film.red <= 1)
        #expect(early.film.green >= 0 && early.film.green <= 1)
        #expect(early.film.blue >= 0 && early.film.blue <= 1)
        #expect(later.depth == early.depth)
    }

    @Test func aSuppliedDepthMapReplacesTheBowl() {
        let map = HoloDepthMap(width: 2, height: 2, samples: [0, 0.25, 0.5, 1])
        let far = HoloDepthMath.sample(u: 0, v: 0, progress: 0.25, time: 0, seed: 55, depthMap: map)
        let near = HoloDepthMath.sample(u: 1, v: 1, progress: 0.25, time: 0, seed: 55, depthMap: map)
        #expect(far.depth == 0)
        #expect(near.depth == 1)
        #expect(far.fluid < 0.05)
        #expect(near.fluid > 0.4)
        let mid = map.depth(u: 0.5, v: 0.5)
        #expect(abs(mid - 0.4375) < 1e-12)
        let padded = HoloDepthMap(width: 2, height: 1, samples: [0.2])
        #expect(padded.samples.count == 2)
        #expect(padded.samples[0] == 0.2)
        #expect(padded.samples[1] == 0.5)
        let messy = HoloDepthMap(width: 1, height: 1, samples: [.nan, 4, -1])
        #expect(messy.samples == [0])
    }

    @Test func aProceduralMapMatchesTheFunctionAtItsNodes() {
        let map = HoloDepthMap.procedural(width: 5, height: 4, seed: 55)
        #expect(map.samples.count == 20)
        let node = map.depth(u: 2.0 / 4.0, v: 1.0 / 3.0)
        let direct = HoloDepthMath.proceduralDepth(u: 0.5, v: 1.0 / 3.0, seed: 55)
        #expect(node == direct)
        #expect(map.depth(u: 0, v: 0) == map.samples[0])
    }

    @Test func reduceMotionIsAPlainMix() {
        let sample = HoloDepthMath.sample(u: 0.5, v: 0.5, progress: 0.35, time: 2, seed: 55, reduceMotion: true)
        #expect(sample.fluid == 0)
        #expect(sample.offset == .zero)
        #expect(sample.filmMix == 0)
        #expect(sample.photo == 1)
        #expect(abs(sample.sourceB - 0.35) < 1e-12)
        #expect(HoloDepthMath.fallbackBlur(progress: 0.5, reduceMotion: true) == 0)
        #expect(HoloDepthMath.fallbackHue(progress: 0.5, reduceMotion: true) == 0)
        let blur = HoloDepthMath.fallbackBlur(progress: 0.5, reduceMotion: false)
        #expect(abs(blur - HoloDepthTuning.maxBlur) < 1e-9)
        #expect(HoloDepthMath.fallbackBlur(progress: 0, reduceMotion: false) == 0)
        #expect(HoloDepthMath.fallbackBlur(progress: 1, reduceMotion: false) == 0)
        #expect(abs(HoloDepthMath.fallbackHue(progress: 0.5, reduceMotion: false) - HoloDepthTuning.maxHue) < 1e-9)
    }

    @Test func badNumbersDoNotEscapeTheField() {
        let sample = HoloDepthMath.sample(u: .nan, v: .infinity, progress: .nan, time: .nan, seed: 55)
        #expect(sample.depth >= 0 && sample.depth <= 1)
        #expect(sample.fluid == 0)
        #expect(sample.offset == .zero)
        #expect(HoloDepthMath.hashCell(0, 0, seed: 55) == HoloDepthMath.hashCell(0, 0, seed: 55))
        #expect(HoloDepthMath.noise(0.2, 0.4, seed: 55) == HoloDepthMath.noise(0.2, 0.4, seed: 55))
        #expect(HoloDepthMath.percent(0) == 0)
        #expect(HoloDepthMath.percent(1) == 100)
        #expect(HoloDepthMath.percent(0.005) == 1)
        #expect(HoloDepthMath.percent(.nan) == 0)
    }
}

@Suite("Collages") struct HoloCollageTests {
    @Test func theTwoSheetsDifferAndStayPut() {
        let a = HoloCollage.tiles(slot: 0)
        let b = HoloCollage.tiles(slot: 1)
        #expect(a == HoloCollage.tiles(slot: 0))
        #expect(b == HoloCollage.tiles(slot: 1))
        #expect(a != b)
        #expect(a.count == HoloCollage.base(slot: 0).count + HoloDepthTuning.speckCount)
        #expect(b.count == a.count)
        #expect(HoloCollage.specks(seed: 55) == HoloCollage.specks(seed: 55))
        #expect(HoloCollage.specks(seed: 55) != HoloCollage.specks(seed: 91))
        #expect(a.first?.kind == .rect)
        #expect(a.first?.color.red == 0.77)
    }
}

@Suite("Clock") struct HoloDepthClockTests {
    @Test func playbackPingPongs() {
        var model = HoloDepthModel(playing: true)
        #expect(model.progress == 0)
        #expect(model.direction == 1)
        #expect(model.needsClock)
        var sawB = false
        for _ in 0..<240 {
            let events = model.step(HoloDepthReel.dt)
            if events.contains(.arrived(.b)) { sawB = true }
        }
        #expect(sawB)
        #expect(model.progress < 1)
        #expect(model.direction == -1)
        #expect(model.time > 3)
    }

    @Test func aScrubPausesTheClockAndAReleaseResumesIt() {
        var model = HoloDepthModel(progress: 0.2, playing: true)
        model.scrub(to: 0.62)
        #expect(model.scrubbing)
        #expect(!model.playing)
        #expect(abs(model.progress - 0.62) < 1e-12)
        let held = model.progress
        model.step(HoloDepthReel.dt)
        #expect(model.progress == held)
        #expect(model.time > 0)
        model.endScrub()
        #expect(model.playing)
        #expect(!model.scrubbing)
        model.step(HoloDepthReel.dt)
        #expect(model.progress > held)
    }

    @Test func countsClampAndAStalledFrameDoesNotRun() {
        var model = HoloDepthModel(progress: 4, time: -2, playing: true)
        #expect(model.progress == 1)
        #expect(model.direction == -1)
        #expect(model.time == 0)
        model.step(.nan)
        model.step(0)
        model.step(-0.2)
        #expect(model.progress == 1)
        #expect(model.time == 0)
        model.setProgress(.infinity)
        #expect(model.progress == 1)
        model.showCollageA()
        #expect(model.progress == 0)
        #expect(model.direction == 1)
        model.step(2)
        #expect(abs(model.time - HoloDepthTuning.maxFrame) < 1e-12)
        #expect(model.progress > 0)
        #expect(model.progress < 0.05)
    }

    @Test func reduceMotionCrossfadesAndDropsTheSwirl() {
        var model = HoloDepthModel(progress: 0.2, time: 1.2, playing: true)
        model.setReduceMotion(true)
        #expect(model.reduceMotion)
        #expect(model.time == 0)
        let before = model.progress
        model.step(HoloDepthReel.dt)
        #expect(model.time == 0)
        #expect(model.progress > before)
        let sample = model.sample(u: 0.5, v: 0.5)
        #expect(sample.fluid == 0)
        #expect(sample.offset == .zero)
        #expect(abs(sample.sourceB - model.progress) < 1e-12)
        #expect(model.fallbackBlur == 0)
        #expect(model.readout == "CROSSFADE")
        model.setReduceMotion(true)
        #expect(model.time == 0)
        model.setReduceMotion(false)
        model.step(HoloDepthReel.dt)
        #expect(model.time > 0)
    }

    @Test func voiceOverNamesThePhase() {
        let start = HoloDepthModel(progress: 0)
        #expect(start.accessibilityLabel == "Holographic depth dissolve")
        #expect(start.accessibilityValue == "Collage A")
        #expect(start.readout == "A")
        let mid = HoloDepthModel(progress: 0.25, playing: false)
        #expect(mid.accessibilityValue == "Holographic fluid, 25 percent")
        #expect(mid.readout == "25%")
        let end = HoloDepthModel(progress: 1, playing: false)
        #expect(end.accessibilityValue == "Collage B")
        #expect(end.readout == "B")
        var faded = HoloDepthModel(progress: 0.5, reduceMotion: true, playing: false)
        #expect(faded.accessibilityValue == "Crossfade, 50 percent")
        faded.showCollageB()
        #expect(faded.progress == 1)
        #expect(faded.accessibilityValue == "Crossfade, 100 percent")
        #expect(HoloDepthTuning.showCollageA == "Show collage A")
        #expect(HoloDepthTuning.showCollageB == "Show collage B")
        #expect(HoloDepthTuning.playAction == "Play")
    }
}

@Suite("Reel") struct HoloDepthReelTests {
    @Test func theStillsHitTheNamedPhases() {
        let imageA = HoloDepthReel.model(atFrame: HoloDepthReel.frameA)
        #expect(imageA.progress == 0)
        #expect(!imageA.reduceMotion)
        #expect(imageA.readout == "A")
        #expect(imageA.sample(u: 0.5, v: 0.5).fluid == 0)

        let quarter = HoloDepthReel.model(atFrame: HoloDepthReel.frameQuarter)
        #expect(abs(quarter.progress - 0.25) < 1e-6)
        let near = quarter.sample(u: 0.5, v: 0.5)
        let far = quarter.sample(u: 0.02, v: 0.02)
        #expect(near.fluid > far.fluid + 0.25)
        #expect(far.fluid < 0.08)

        let peak = HoloDepthReel.model(atFrame: HoloDepthReel.frameHalf)
        #expect(abs(peak.progress - 0.5) < 1e-6)
        #expect(peak.sample(u: 0.5, v: 0.5).fluid > 0.95)
        #expect(peak.sample(u: 0.02, v: 0.02).fluid > 0.95)
        #expect(peak.readout == "50%")

        let late = HoloDepthReel.model(atFrame: HoloDepthReel.frameThreeQuarter)
        #expect(abs(late.progress - 0.75) < 1e-6)
        #expect(late.sample(u: 0.5, v: 0.5).fluid > 0.3)
        #expect(late.sample(u: 0.02, v: 0.02).fluid < 0.08)

        let imageB = HoloDepthReel.model(atFrame: HoloDepthReel.frameB)
        #expect(imageB.progress == 1)
        #expect(!imageB.scrubbing)
        #expect(imageB.readout == "B")
        #expect(imageB.sample(u: 0.5, v: 0.5).offset == .zero)

        let scrub = HoloDepthReel.model(atFrame: HoloDepthReel.frameScrub)
        #expect(scrub.scrubbing)
        #expect(abs(scrub.progress - HoloDepthReel.scrubAt) < 1e-12)
        #expect(scrub.readout == "38%")
        #expect(scrub.sample(u: 0.5, v: 0.5).fluid > 0.4)
        #expect(scrub.time > imageB.time)

        let reduced = HoloDepthReel.model(atFrame: HoloDepthReel.frameReduce)
        #expect(reduced.reduceMotion)
        #expect(abs(reduced.progress - 0.5) < 1e-12)
        #expect(reduced.sample(u: 0.5, v: 0.5).fluid == 0)
        #expect(reduced.sample(u: 0.5, v: 0.5).offset == .zero)
        #expect(abs(reduced.sample(u: 0.2, v: 0.8).sourceB - 0.5) < 1e-12)
        #expect(reduced.readout == "CROSSFADE")
        #expect(reduced.fallbackBlur == 0)

        #expect(HoloDepthReel.stills.map(\.name) == [
            "Image A", "25%", "50% fluid peak", "75%", "Image B", "Scrub", "Reduce Motion",
        ])
        #expect(HoloDepthReel.stills.map(\.frame) == [
            HoloDepthReel.frameA,
            HoloDepthReel.frameQuarter,
            HoloDepthReel.frameHalf,
            HoloDepthReel.frameThreeQuarter,
            HoloDepthReel.frameB,
            HoloDepthReel.frameScrub,
            HoloDepthReel.frameReduce,
        ])
        #expect(HoloDepthReel.duration > 6)
        #expect(HoloDepthReel.duration < 9)
        #expect(HoloDepthReel.model(at: Double(HoloDepthReel.frameHalf) / 60) == peak)
        #expect(HoloDepthReel.model(at: 0) == HoloDepthReel.model(atFrame: 0))
        #expect(abs(HoloDepthTuning.cardWidth - 300) < 1e-9)
        #expect(abs(HoloDepthTuning.cardHeight - 420) < 1e-9)
        #expect(abs(HoloDepthTuning.cycleDuration - 3.6) < 1e-12)
    }
}
