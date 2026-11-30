import Foundation

public enum BendBracketEvent: Equatable, Sendable {
    /// The active section changed. A repeat of the current section emits nothing.
    case tick
}

/// The bending bracket. `center` chases the active row on a spring, and the
/// bracket's half-width chases a target that grows with that speed, so the
/// curve stretches while it travels and shortens as it settles. The active
/// title's slide and brightness are the emphasis of that center.
///
/// Reduce Motion does not travel. The old bracket and the new one crossfade,
/// each one already sitting on its row.
public struct BendBracketModel: Equatable, Sendable {
    public private(set) var items: [String]
    public private(set) var selection: Int
    public private(set) var reduceMotion: Bool
    public private(set) var seed: UInt64
    public private(set) var scrollOffset: Double
    public private(set) var elapsed: Double
    public private(set) var shimmerEnvelope: Double

    private var centerSpring: WhimsySpring
    private var widthSpring: WhimsySpring
    private var fadeFromIndex: Int
    private var fadeToIndex: Int
    private var fadeElapsed: Double

    public init(
        items: [String] = BendBracketArticle.titles,
        selection: Int = 0,
        seed: UInt64 = BendBracketTuning.defaultSeed,
        scrollOffset: Double = 0,
        reduceMotion: Bool = false
    ) {
        self.items = items
        let count = items.count
        let clamped = count == 0 ? 0 : min(max(selection, 0), count - 1)
        self.selection = clamped
        self.reduceMotion = reduceMotion
        self.seed = seed
        self.scrollOffset = scrollOffset.isFinite ? scrollOffset : 0
        let center = count == 0 ? 0 : BendBracketMath.rowCenter(clamped)
        centerSpring = WhimsySpring(
            value: center,
            velocity: 0,
            stiffness: BendBracketTuning.stiffness,
            dampingRatio: BendBracketTuning.dampingRatio
        )
        widthSpring = WhimsySpring(
            value: BendBracketTuning.settledHalf,
            velocity: 0,
            stiffness: BendBracketTuning.widthStiffness,
            dampingRatio: BendBracketTuning.widthDamping
        )
        fadeFromIndex = clamped
        fadeToIndex = clamped
        fadeElapsed = BendBracketTuning.crossfadeDuration
        shimmerEnvelope = 0
        elapsed = 0
    }

    public var count: Int { items.count }

    /// The spring's center. Under Reduce Motion this sits on the destination
    /// row at once; the travelling look is the two strokes, not this value.
    public var center: Double { centerSpring.value }

    public var centerVelocity: Double { reduceMotion ? 0 : centerSpring.velocity }

    public var halfWidth: Double {
        let raw = widthSpring.value
        guard raw.isFinite else { return BendBracketTuning.settledHalf }
        return max(raw, BendBracketTuning.minimumHalf)
    }

    public var reach: Double { BendBracketMath.reach(halfWidth: halfWidth) }

    public var lineTop: Double { BendBracketMath.lineTop(count: count) }

    public var lineBottom: Double { BendBracketMath.lineBottom(count: count) }

    /// 0 at the start of a Reduce Motion crossfade, 1 when it has finished.
    /// Motion mode keeps this at 1.
    public var fadeProgress: Double {
        let duration = BendBracketTuning.crossfadeDuration
        guard duration > 0 else { return 1 }
        return min(1, fadeElapsed / duration)
    }

    public var strokes: [BendBracketPose] {
        guard count > 0 else { return [] }
        if reduceMotion {
            let t = fadeProgress
            if fadeFromIndex == fadeToIndex || t >= 1 {
                return [settledPose(index: fadeToIndex, opacity: 1)]
            }
            return [
                settledPose(index: fadeFromIndex, opacity: 1 - t),
                settledPose(index: fadeToIndex, opacity: t),
            ]
        }
        return [BendBracketPose(center: center, halfWidth: halfWidth, reach: reach, opacity: 1)]
    }

    /// 1 on the row the bulge is hugging, falling off across the neighbouring row.
    /// Under Reduce Motion only the fading rows carry weight.
    public func emphasis(at index: Int) -> Double {
        guard index >= 0, index < count else { return 0 }
        if reduceMotion {
            var weight = 0.0
            let t = fadeProgress
            if index == fadeFromIndex { weight += 1 - t }
            if index == fadeToIndex { weight += t }
            return min(max(weight, 0), 1)
        }
        let distance = abs(center - BendBracketMath.rowCenter(index))
        let span = BendBracketTuning.rowPitch * BendBracketTuning.emphasisSpan
        return 1 - WhimsyMath.smoothstep(0, span, distance)
    }

    public func slide(at index: Int) -> Double {
        BendBracketTuning.titleSlide * emphasis(at: index)
    }

    public func samples(for pose: BendBracketPose) -> [Vec2] {
        let envelope = reduceMotion ? 0 : shimmerEnvelope
        return BendBracketMath.samples(
            pose: pose,
            seed: seed,
            shimmer: envelope,
            count: BendBracketTuning.sampleCount,
            lineTop: lineTop,
            lineBottom: lineBottom
        )
    }

    public var accessibilityLabel: String { BendBracketTuning.accessibilityLabel }

    /// For example `Method, 4 of 7`.
    public var accessibilityValue: String {
        guard count > 0, selection >= 0, selection < count else { return "No sections" }
        return "\(items[selection]), \(selection + 1) of \(count)"
    }

    public var needsClock: Bool {
        guard count > 0 else { return false }
        if reduceMotion {
            return fadeFromIndex != fadeToIndex && fadeElapsed < BendBracketTuning.crossfadeDuration
        }
        let target = BendBracketMath.rowCenter(selection)
        if !centerSpring.isSettled(at: target, tolerance: BendBracketTuning.settleTolerance) { return true }
        let extra = stretchExtra(speed: abs(centerSpring.velocity))
        if !widthSpring.isSettled(at: BendBracketTuning.settledHalf + extra, tolerance: BendBracketTuning.settleTolerance) {
            return true
        }
        if shimmerEnvelope > 0.02 { return true }
        return false
    }

    /// Move the bracket to `raw`. Out-of-range values clamp. The current
    /// section emits nothing, so a scroll that stays on the same row is quiet.
    @discardableResult
    public mutating func select(_ raw: Int) -> [BendBracketEvent] {
        guard count > 0 else { return [] }
        let next = min(max(raw, 0), count - 1)
        guard next != selection else { return [] }
        let previous = selection
        selection = next
        retarget(from: previous)
        return [.tick]
    }

    /// Replace the list. A selection past the new end clamps and snaps there,
    /// without a tick: the list changed, the reader did not choose a row.
    public mutating func setItems(_ items: [String]) {
        let wasEmpty = self.items.isEmpty
        self.items = items
        guard count > 0 else {
            selection = 0
            centerSpring.snap(to: 0)
            widthSpring.snap(to: BendBracketTuning.settledHalf)
            fadeFromIndex = 0
            fadeToIndex = 0
            fadeElapsed = BendBracketTuning.crossfadeDuration
            shimmerEnvelope = 0
            return
        }
        let clamped = min(max(selection, 0), count - 1)
        let mustSeat = wasEmpty || clamped != selection
        selection = clamped
        if mustSeat {
            centerSpring.snap(to: BendBracketMath.rowCenter(selection))
            widthSpring.snap(to: BendBracketTuning.settledHalf)
            fadeFromIndex = selection
            fadeToIndex = selection
            fadeElapsed = BendBracketTuning.crossfadeDuration
            shimmerEnvelope = 0
        }
    }

    /// Drive the selection from a scroll offset. The article origins default to
    /// the field book. Parking the offset without changing the row is ``parkScroll(_:)``.
    @discardableResult
    public mutating func setScroll(
        _ raw: Double,
        origins: [Double] = BendBracketArticle.origins
    ) -> [BendBracketEvent] {
        let offset = raw.isFinite ? raw : 0
        scrollOffset = offset
        let next = BendBracketMath.index(
            scrollOffset: offset,
            origins: origins,
            anchor: BendBracketTuning.scrollAnchor
        )
        return select(next)
    }

    /// Move the article without retargeting the bracket. A tap uses this while
    /// the spring is already on its way to the chosen row.
    public mutating func parkScroll(_ raw: Double) {
        scrollOffset = raw.isFinite ? raw : 0
    }

    public mutating func setReduceMotion(_ on: Bool) {
        guard on != reduceMotion else { return }
        reduceMotion = on
        shimmerEnvelope = 0
        if on {
            fadeFromIndex = selection
            fadeToIndex = selection
            fadeElapsed = BendBracketTuning.crossfadeDuration
            if count > 0 { centerSpring.snap(to: BendBracketMath.rowCenter(selection)) }
            widthSpring.snap(to: BendBracketTuning.settledHalf)
            elapsed = 0
        } else if count > 0 {
            centerSpring.snap(to: BendBracketMath.rowCenter(selection))
            widthSpring.snap(to: BendBracketTuning.settledHalf)
            fadeFromIndex = selection
            fadeToIndex = selection
            fadeElapsed = BendBracketTuning.crossfadeDuration
        }
    }

    /// Advances the springs, or the crossfade, by `dt` seconds.
    /// A stalled frame is clamped to ``WhimsySpring/maxFrame``. Non-positive and
    /// non-finite deltas are ignored.
    public mutating func step(_ dt: Double) {
        guard dt.isFinite, dt > 0 else { return }
        let frame = min(dt, WhimsySpring.maxFrame)
        if reduceMotion {
            advanceFade(frame)
            return
        }
        guard count > 0 else { return }
        elapsed += frame
        centerSpring.step(toward: BendBracketMath.rowCenter(selection), dt: frame)
        let extra = stretchExtra(speed: abs(centerSpring.velocity))
        widthSpring.step(toward: BendBracketTuning.settledHalf + extra, dt: frame)
        advanceShimmer(frame)
    }

    // MARK: private

    private func settledPose(index: Int, opacity: Double) -> BendBracketPose {
        let clamped = min(max(index, 0), max(count - 1, 0))
        return BendBracketPose(
            center: BendBracketMath.rowCenter(clamped),
            halfWidth: BendBracketTuning.settledHalf,
            reach: BendBracketTuning.settledReach,
            opacity: opacity
        )
    }

    private func stretchExtra(speed: Double) -> Double {
        guard speed.isFinite else { return 0 }
        return min(BendBracketTuning.maxExtraHalf, speed * BendBracketTuning.stretchGain)
    }

    private mutating func retarget(from previous: Int) {
        if reduceMotion {
            fadeFromIndex = previous
            fadeToIndex = selection
            fadeElapsed = 0
            centerSpring.snap(to: BendBracketMath.rowCenter(selection))
            widthSpring.snap(to: BendBracketTuning.settledHalf)
            shimmerEnvelope = 0
            return
        }
        let target = BendBracketMath.rowCenter(selection)
        let delta = target - centerSpring.value
        guard delta != 0, delta.isFinite else { return }
        let kick = min(BendBracketTuning.maxImpulse, abs(delta) * BendBracketTuning.impulseGain)
        centerSpring.velocity += delta > 0 ? kick : -kick
        let cap = BendBracketTuning.maxVelocity
        if centerSpring.velocity > cap { centerSpring.velocity = cap }
        if centerSpring.velocity < -cap { centerSpring.velocity = -cap }
    }

    private mutating func advanceFade(_ dt: Double) {
        fadeElapsed = min(BendBracketTuning.crossfadeDuration, fadeElapsed + dt)
        shimmerEnvelope = 0
        widthSpring.snap(to: BendBracketTuning.settledHalf)
        if count > 0 { centerSpring.snap(to: BendBracketMath.rowCenter(selection)) }
    }

    private mutating func advanceShimmer(_ dt: Double) {
        let speed = abs(centerSpring.velocity)
        let target = speed.isFinite ? WhimsyMath.clamp01(speed / BendBracketTuning.shimmerSpeed) : 0
        let rate = target > shimmerEnvelope ? BendBracketTuning.shimmerRise : BendBracketTuning.shimmerFall
        let delta = target - shimmerEnvelope
        let limit = rate * dt
        if abs(delta) <= limit {
            shimmerEnvelope = target
        } else {
            shimmerEnvelope += delta > 0 ? limit : -limit
        }
    }
}

/// One section of the companion article. `origin` is the y of its top in the
/// scroll content. `height` is the distance to the next top. The body is the
/// prose the page draws; the height is what the scroll math uses, so a font
/// difference cannot move the active row.
public struct BendBracketSection: Equatable, Sendable {
    public var title: String
    public var origin: Double
    public var height: Double
    public var body: String

    public init(title: String, origin: Double, height: Double, body: String) {
        self.title = title
        self.origin = origin
        self.height = height
        self.body = body
    }
}

/// The field book the gallery demo scrolls. Seven sections, so the line has a
/// row to leave and a row to settle on.
public enum BendBracketArticle {
    public static let sections: [BendBracketSection] = make()

    public static var titles: [String] { sections.map(\.title) }

    public static var origins: [Double] { sections.map(\.origin) }

    private static func make() -> [BendBracketSection] {
        let rows: [(String, Double, String)] = [
            (
                "Opening",
                320,
                "The path starts where the road gives up. A blue line in the margin is enough to keep your place: it bends out, holds the line you are on, and lets the rest of the page stay quiet."
            ),
            (
                "The Coast",
                360,
                "West of the village the ground turns to shale. You walk it at a low tide, when the rock shelves show and the pools keep the sky. Nothing here is straight for long."
            ),
            (
                "Materials",
                340,
                "A pencil, a folded chart, and a length of cotton thread. The thread is the measure. Held against the page it shows how far a note has to travel before it sits."
            ),
            (
                "Method",
                380,
                "Read the margin first. When the section changes, let the mark move with it instead of jumping. A slow stretch, then a settle, is easier to follow than a blink."
            ),
            (
                "Field Notes",
                360,
                "Noon. Wind from the south. The bracket on the page sat beside Method while the chart scrolled under a thumb, and the two stayed in step without a glance up."
            ),
            (
                "Results",
                340,
                "Seven sections, one line. The mark found Field Notes, then Results, and a title brightened only when it arrived. The rest of the list stayed in the grain of the paper."
            ),
            (
                "Closing",
                300,
                "Fold the chart. The line goes straight again, except for the one place you left it. That curve is the page remembering where you were."
            ),
        ]
        var cursor = 0.0
        return rows.map { title, height, body in
            let section = BendBracketSection(title: title, origin: cursor, height: height, body: body)
            cursor += height
            return section
        }
    }
}

/// A named frame of the reel, shared with the contact sheet.
public struct BendBracketStill: Equatable, Sendable {
    public var name: String
    public var frame: Int

    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}

/// The scripted reel. A tap carries the bracket from Opening to Method while the
/// article eases down to meet it. A later scroll keeps going, and the bracket
/// follows the anchor. The tail is a Reduce Motion crossfade of the same jump.
/// `dt` is 1/60 s so both ports share a frame.
public enum BendBracketReel {
    public static let dt = 1.0 / 60.0
    public static let motionFrames = 360
    public static let reduceSpan = 48
    public static let reduceCueFrame = 8

    /// The tap, a little after the idle hold.
    public static let selectFrame = 28
    /// The article eases from the top to Method across this span, without
    /// retargeting the bracket. The spring is already going there.
    public static let parkStart = 28
    /// From here the offset drives the selection. It eases from Method to Results.
    /// The park eases up to this frame, so the article does not jump when scrolling takes over.
    public static let scrollStart = 168
    public static let scrollEnd = 268

    public static let stills: [BendBracketStill] = [
        BendBracketStill(name: "Idle on item 1", frame: 12),
        BendBracketStill(name: "Mid-travel stretch", frame: 36),
        BendBracketStill(name: "Settled on item 4", frame: 130),
        BendBracketStill(name: "Scroll-driven", frame: 330),
        BendBracketStill(name: "Reduce Motion", frame: 378),
    ]

    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { motionFrames + reduceSpan }
    public static var duration: Double { Double(totalFrames) * dt }

    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> BendBracketModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> BendBracketModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    private static func motionModel(steps: Int) -> BendBracketModel {
        var model = BendBracketModel()
        let origins = BendBracketArticle.origins
        let anchor = BendBracketTuning.scrollAnchor
        let parked = BendBracketMath.offset(forSelection: 3, origins: origins, anchor: anchor)
        let later = BendBracketMath.offset(forSelection: 5, origins: origins, anchor: anchor)
        for frame in 0..<max(0, steps) {
            if frame == selectFrame { _ = model.select(3) }
            if frame >= parkStart && frame < scrollStart {
                let span = Double(scrollStart - parkStart)
                let t = span > 0 ? Double(frame - parkStart + 1) / span : 1
                model.parkScroll(parked * smooth(t))
            } else if frame >= scrollStart {
                let span = Double(scrollEnd - scrollStart)
                let t = span > 0 ? min(1, Double(frame - scrollStart) / span) : 1
                let offset = parked + (later - parked) * smooth(t)
                _ = model.setScroll(offset, origins: origins)
            }
            model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> BendBracketModel {
        var model = BendBracketModel(reduceMotion: true)
        for frame in 0..<max(0, local) {
            if frame == reduceCueFrame { _ = model.select(3) }
            model.step(dt)
        }
        return model
    }

    private static func smooth(_ t: Double) -> Double {
        let c = min(max(t, 0), 1)
        return c * c * (3 - 2 * c)
    }
}
