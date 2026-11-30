import Foundation

public enum HoloCollageSide: Int, Equatable, Sendable {
    case a = 0
    case b = 1
}

public enum HoloDepthEvent: Equatable, Sendable {
    /// Playback reached an end and turned around.
    case arrived(HoloCollageSide)
}

/// The dissolve clock. `progress` 0 is collage A and 1 is collage B.
/// While it plays, progress ping-pongs. A drag scrubs it and pauses playback.
/// Reduce Motion keeps the clock and drops the fluid: the mix is `progress` itself.
public struct HoloDepthModel: Equatable, Sendable {
    public private(set) var progress: Double
    public private(set) var time: Double
    public private(set) var reduceMotion: Bool
    public private(set) var playing: Bool
    public private(set) var scrubbing: Bool
    public private(set) var direction: Double
    public let seed: UInt64
    public let depthMap: HoloDepthMap?

    public init(
        progress: Double = 0,
        time: Double = 0,
        seed: UInt64 = HoloDepthTuning.defaultSeed,
        depthMap: HoloDepthMap? = nil,
        reduceMotion: Bool = false,
        playing: Bool = true
    ) {
        let clamped = progress.isFinite ? WhimsyMath.clamp01(progress) : 0
        self.progress = clamped
        self.time = time.isFinite && time > 0 ? time : 0
        self.reduceMotion = reduceMotion
        self.playing = playing
        self.scrubbing = false
        self.direction = clamped >= 1 ? -1 : 1
        self.seed = seed
        self.depthMap = depthMap
    }

    public var needsClock: Bool {
        if playing && !scrubbing { return true }
        if reduceMotion { return false }
        return scrubbing && progress > 0.001 && progress < 0.999
    }

    public var readout: String {
        if reduceMotion { return "CROSSFADE" }
        if progress <= 0.001 { return "A" }
        if progress >= 0.999 { return "B" }
        return "\(HoloDepthMath.percent(progress))%"
    }

    public var accessibilityLabel: String { HoloDepthTuning.accessibilityLabel }

    /// "Collage A", "Collage B", "Holographic fluid, 25 percent", or "Crossfade, 50 percent".
    public var accessibilityValue: String {
        let percent = HoloDepthMath.percent(progress)
        if reduceMotion { return "Crossfade, \(percent) percent" }
        if progress <= 0.001 { return "Collage A" }
        if progress >= 0.999 { return "Collage B" }
        return "Holographic fluid, \(percent) percent"
    }

    public var fallbackBlur: Double {
        HoloDepthMath.fallbackBlur(progress: progress, reduceMotion: reduceMotion)
    }

    public var fallbackHue: Double {
        HoloDepthMath.fallbackHue(progress: progress, reduceMotion: reduceMotion)
    }

    public func sample(u: Double, v: Double) -> HoloDepthSample {
        HoloDepthMath.sample(
            u: u,
            v: v,
            progress: progress,
            time: time,
            seed: seed,
            depthMap: depthMap,
            reduceMotion: reduceMotion
        )
    }

    /// Replace the progress. Non-finite values are ignored. Playback direction is kept.
    public mutating func setProgress(_ raw: Double) {
        guard raw.isFinite else { return }
        progress = WhimsyMath.clamp01(raw)
    }

    public mutating func beginScrub(at raw: Double) {
        scrubbing = true
        playing = false
        setProgress(raw)
    }

    public mutating func scrub(to raw: Double) {
        scrubbing = true
        playing = false
        setProgress(raw)
    }

    /// Drop the finger. Playback resumes.
    public mutating func endScrub() {
        scrubbing = false
        playing = true
    }

    public mutating func pause() {
        playing = false
        scrubbing = false
    }

    public mutating func play() {
        playing = true
        scrubbing = false
    }

    public mutating func showCollageA() {
        progress = 0
        direction = 1
    }

    public mutating func showCollageB() {
        progress = 1
        direction = -1
    }

    public mutating func setReduceMotion(_ on: Bool) {
        guard on != reduceMotion else { return }
        reduceMotion = on
        if on { time = 0 }
    }

    /// Advances the swirl clock and, unless a finger is down, the ping-pong.
    /// A stalled frame is clamped to ``HoloDepthTuning/maxFrame``. Non-positive and
    /// non-finite deltas are ignored. Reduce Motion does not advance the swirl clock.
    @discardableResult
    public mutating func step(_ dt: Double) -> [HoloDepthEvent] {
        guard dt.isFinite, dt > 0 else { return [] }
        let frame = min(dt, HoloDepthTuning.maxFrame)
        if !reduceMotion { time += frame }
        guard playing, !scrubbing else { return [] }
        let next = progress + direction * frame / HoloDepthTuning.cycleDuration
        if next >= 1 - 1e-12 {
            let crossed = progress < 1
            progress = 1
            direction = -1
            return crossed ? [.arrived(.b)] : []
        }
        if next <= 1e-12 {
            let crossed = progress > 0
            progress = 0
            direction = 1
            return crossed ? [.arrived(.a)] : []
        }
        progress = next
        return []
    }
}

/// A named frame of the reel, shared with the contact sheet.
public struct HoloDepthStill: Equatable, Sendable {
    public var name: String
    public var frame: Int

    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}

/// The scripted reel: collage A, the rise through the fluid, collage B, a scrub
/// that is not on that line, then a Reduce Motion crossfade. `dt` is 1/60 s.
public enum HoloDepthReel {
    public static let dt = 1.0 / 60.0
    public static let holdA = 20
    public static let cycleFrames = 216
    public static let holdB = 28
    public static let scrubAt = 0.38
    public static let scrubFrames = 36
    public static let reduceLead = 16
    public static let reduceSpan = 90
    public static let reduceHold = 24

    /// Points the golden trace and the tests sample. Centre, a far corner, an edge.
    public static let probeCenter = Vec2(0.50, 0.50)
    public static let probeCorner = Vec2(0.02, 0.02)
    public static let probeEdge = Vec2(0.50, 0.08)

    public static var playStart: Int { holdA }
    public static var arriveB: Int { holdA + cycleFrames }
    public static var scrubStart: Int { arriveB + holdB }
    public static var motionFrames: Int { scrubStart + scrubFrames }
    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { reduceStart + reduceLead + reduceSpan + reduceHold }
    public static var duration: Double { Double(totalFrames) * dt }

    public static var frameA: Int { 8 }
    /// `atFrame` has already stepped that many times, and play begins on frame `holdA`,
    /// so 54 play steps (exactly 0.25) land on `holdA + 54`.
    public static var frameQuarter: Int { holdA + 54 }
    public static var frameHalf: Int { holdA + 108 }
    public static var frameThreeQuarter: Int { holdA + 162 }
    public static var frameB: Int { arriveB + holdB / 2 }
    public static var frameScrub: Int { scrubStart + 12 }
    public static var frameReduce: Int { reduceStart + reduceLead + reduceSpan / 2 }

    public static let stills: [HoloDepthStill] = [
        HoloDepthStill(name: "Image A", frame: frameA),
        HoloDepthStill(name: "25%", frame: frameQuarter),
        HoloDepthStill(name: "50% fluid peak", frame: frameHalf),
        HoloDepthStill(name: "75%", frame: frameThreeQuarter),
        HoloDepthStill(name: "Image B", frame: frameB),
        HoloDepthStill(name: "Scrub", frame: frameScrub),
        HoloDepthStill(name: "Reduce Motion", frame: frameReduce),
    ]

    /// Half away from zero, matching `Math.floor(t / dt + 0.5)` for a positive time.
    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> HoloDepthModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> HoloDepthModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    private static func motionModel(steps: Int) -> HoloDepthModel {
        var model = HoloDepthModel(progress: 0, seed: HoloDepthTuning.defaultSeed, playing: false)
        for frame in 0..<max(0, steps) {
            if frame == playStart { model.play() }
            if frame == arriveB { model.pause() }
            if frame == scrubStart { model.scrub(to: scrubAt) }
            _ = model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> HoloDepthModel {
        var model = HoloDepthModel(progress: 0, seed: HoloDepthTuning.defaultSeed, reduceMotion: true, playing: false)
        let travel = min(max(local - reduceLead, 0), reduceSpan)
        model.setProgress(Double(travel) / Double(reduceSpan))
        let ticks = min(max(local, 0), 4)
        for _ in 0..<ticks { _ = model.step(dt) }
        return model
    }
}
