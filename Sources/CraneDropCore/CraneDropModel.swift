import Foundation

public enum CranePhase: Int, Equatable, Sendable {
    case approach = 0
    case sway
    case drop
    case seated

    public var name: String {
        switch self {
        case .approach: "approach"
        case .sway: "sway"
        case .drop: "drop"
        case .seated: "seated"
        }
    }
}

public enum CraneEvent: Equatable, Sendable {
    /// The block snapped into the letter slot.
    case seated
}

public enum CraneHit: Equatable, Sendable {
    case none
    case hook
    case cta
}

/// The crane hero. The jib swings in, the cable length eases, and the block is a damped pendulum
/// that settles into the missing letter. Scroll then lifts the scene and counts the stats.
///
/// The integrator is fixed-step. The opening angle and the veins come from `SeededRandom.uniform`,
/// so a seed replays on every platform. Reduce Motion seats the block, shows the band, and holds the counters.
public struct CraneDropModel: Equatable, Sendable {
    public private(set) var phase: CranePhase
    public private(set) var reduceMotion: Bool
    public private(set) var elapsed: Double
    public private(set) var scroll: Double
    public private(set) var dragging: Bool
    public private(set) var dropAt: Double
    public private(set) var seatedAt: Double

    public let word: String
    public let tagline: String
    public let letters: [CraneLetter]
    public let stoneIndex: Int
    public let slot: Vec2
    public let trolley: Double
    public let seatLength: Double
    public let hangLength: Double
    public let raisedLength: Double
    public let stats: [CraneStat]
    public let veins: [CraneVein]

    private var marqueeItems: [String]
    private var pendulum: CranePendulum
    private var holdX: Double
    private var jibHome: Bool
    private var didSeat: Bool
    private var autoScroll: Bool
    private let seed: UInt64

    public init(
        word: String = "ONYX",
        tagline: String = CraneTuning.tagline,
        marquee: [String] = CraneTuning.marquee,
        stats: [CraneStat] = CraneStat.samples,
        seed: UInt64 = CraneTuning.defaultSeed,
        reduceMotion: Bool = false
    ) {
        let layout = CraneWord.layout(word: word)
        self.word = layout.text
        self.tagline = tagline.isEmpty ? CraneTuning.tagline : tagline
        letters = layout.letters
        stoneIndex = layout.stoneIndex
        slot = layout.slot
        trolley = slot.x - CraneTuning.mastX
        seatLength = max(slot.y - CraneTuning.mastTopY, CraneTuning.minLength + 4)
        let hang = min(CraneTuning.hangLength, seatLength * 0.62)
        hangLength = hang
        raisedLength = min(CraneTuning.raisedLength, hang * 0.5)
        self.stats = stats.isEmpty ? CraneStat.samples : stats
        marqueeItems = marquee
        self.seed = seed
        var rng = SeededRandom(seed: seed)
        let magnitude = rng.uniform(0.42...0.62)
        let sign = rng.uniform(0...1) < 0.5 ? -1.0 : 1.0
        let theta = magnitude * sign
        let omega = rng.uniform(-0.18...0.18)
        var drawn: [CraneVein] = []
        for _ in 0..<CraneTuning.veinCount {
            drawn.append(CraneVein(
                x0: rng.uniform(-0.42...0.42),
                y0: rng.uniform(-0.46...0.46),
                x1: rng.uniform(-0.42...0.42),
                y1: rng.uniform(-0.46...0.46)
            ))
        }
        veins = drawn
        self.reduceMotion = reduceMotion
        dragging = false
        holdX = slot.x
        jibHome = reduceMotion
        didSeat = reduceMotion
        autoScroll = !reduceMotion
        dropAt = reduceMotion ? 0 : 0
        seatedAt = 0
        scroll = reduceMotion ? 1 : 0
        if reduceMotion {
            phase = .seated
            pendulum = CranePendulum(theta: 0, omega: 0, length: seatLength)
            elapsed = 0
        } else {
            phase = .approach
            pendulum = CranePendulum(theta: theta, omega: omega, length: hangLength)
            elapsed = 0
        }
    }

    public var theta: Double { pendulum.theta }
    public var omega: Double { pendulum.omega }
    public var cableLength: Double { pendulum.length }
    public var energy: Double { pendulum.energy }

    public var jibAngle: Double {
        if reduceMotion || jibHome { return 0 }
        return CraneMath.lerp(
            CraneTuning.jibStart,
            0,
            CraneMath.smoothstep(0, CraneTuning.jibDuration, elapsed)
        )
    }

    public var pivot: Vec2 {
        Vec2(
            CraneTuning.mastX + CraneMath.cos(jibAngle) * trolley,
            CraneTuning.mastTopY + CraneMath.sin(jibAngle) * trolley
        )
    }

    public var blockCenter: Vec2 {
        let origin = pivot
        return Vec2(
            origin.x + CraneMath.sin(theta) * cableLength,
            origin.y + CraneMath.cos(theta) * cableLength
        )
    }

    /// 1 for ONYX. Longer words shrink the cell, and the stone draws at this scale.
    public var letterScale: Double {
        guard let cell = letters.first?.rect.width, CraneTuning.cellWidth > 0 else { return 1 }
        return cell / CraneTuning.cellWidth
    }

    public var blockRect: CraneRect {
        let width = CraneTuning.blockWidth * letterScale
        let height = CraneTuning.blockHeight * letterScale
        return CraneRect(
            x: blockCenter.x - width / 2,
            y: blockCenter.y - height / 2,
            width: width,
            height: height
        )
    }

    public var marqueeLine: String { CraneWord.marqueeLine(marqueeItems) }

    public var marqueePeriod: Double {
        Double(marqueeLine.count + 3) * CraneTuning.marqueeAdvance
    }

    public var marqueeOffset: Double {
        if reduceMotion { return 0 }
        let period = marqueePeriod
        guard period > 0 else { return 0 }
        let shift = elapsed * CraneTuning.marqueeSpeed
        let wraps = (shift / period).rounded(.down)
        return shift - wraps * period
    }

    /// 0 before the band, 1 when it has arrived. Reduce Motion reports the arrived band.
    public var reveal: Double {
        if reduceMotion { return 1 }
        return CraneMath.easeOutCubic(scroll)
    }

    public var heroLift: Double {
        if reduceMotion { return 0 }
        return CraneTuning.heroLift * reveal
    }

    public var bandTop: Double {
        CraneTuning.sceneHeight - CraneTuning.bandHeight * reveal
    }

    public func shown(_ stat: CraneStat) -> Double {
        if reduceMotion { return Double(stat.value) }
        return Double(stat.value) * reveal
    }

    public var jibReach: Double {
        let end = letters.last?.rect.maxX ?? slot.x
        return max(CraneTuning.jibLength, end - CraneTuning.mastX + 12)
    }

    public var segments: [CraneSegment] {
        CraneLattice.segments(jibAngle: jibAngle, trolley: trolley, reach: jibReach, block: blockCenter, scale: letterScale)
    }

    public var ctaRect: CraneRect {
        let y = CraneTuning.wordTop + CraneTuning.cellHeight + CraneTuning.taglineGap + 28
        let x = (CraneTuning.sceneWidth - CraneTuning.ctaWidth) / 2
        return CraneRect(x: x, y: y, width: CraneTuning.ctaWidth, height: CraneTuning.ctaHeight)
    }

    public var canDrop: Bool { !reduceMotion && phase != .seated }

    public var accessibilityLabel: String { "\(word). \(tagline)" }

    public var accessibilityValue: String {
        let stone: String
        switch phase {
        case .approach, .sway: stone = "Stone swinging"
        case .drop: stone = "Stone dropping"
        case .seated: stone = "Stone seated"
        }
        let parts = stats.map { stat -> String in
            let amount = Int(shown(stat).rounded())
            return "\(amount)\(stat.suffix) \(stat.label)"
        }
        if parts.isEmpty { return "\(stone)." }
        return "\(stone). " + parts.joined(separator: ". ") + "."
    }

    public var needsClock: Bool {
        if reduceMotion { return false }
        if phase != .seated { return true }
        if scroll < 1 { return true }
        return true
    }

    /// The hook follows `x` until ``endDrag()``. A seated block is lifted back to the hang first.
    public mutating func beginDrag(at x: Double) {
        guard !reduceMotion, x.isFinite else { return }
        if phase == .seated { liftOff() }
        dragging = true
        holdX = x
    }

    public mutating func drag(to x: Double) {
        guard dragging, x.isFinite else { return }
        holdX = x
    }

    /// The sway damps and the cable eases down into the slot.
    @discardableResult
    public mutating func endDrag() -> [CraneEvent] {
        guard dragging else { return [] }
        dragging = false
        beginDrop()
        return []
    }

    /// VoiceOver's "Drop the stone". The jib goes home and the cable eases into the slot.
    @discardableResult
    public mutating func dropStone() -> [CraneEvent] {
        guard canDrop else { return [] }
        dragging = false
        beginDrop()
        return []
    }

    /// Linear band progress, 0…1. The counters and the band ease from this.
    public mutating func setScroll(_ value: Double) {
        guard value.isFinite else { return }
        autoScroll = false
        scroll = CraneMath.clamp01(value)
    }

    @discardableResult
    public mutating func setReduceMotion(_ on: Bool) -> [CraneEvent] {
        guard on != reduceMotion else { return [] }
        reduceMotion = on
        if !on { return [] }
        let was = phase
        dragging = false
        jibHome = true
        phase = .seated
        didSeat = true
        pendulum.snap(theta: 0, omega: 0, length: seatLength)
        scroll = 1
        autoScroll = false
        if was == .seated { return [] }
        seatedAt = elapsed
        return [.seated]
    }

    /// Advances by `dt` seconds. A stalled frame is clamped to ``CraneTuning/maxFrame``.
    /// Non-positive and non-finite deltas are ignored.
    @discardableResult
    public mutating func step(_ dt: Double) -> [CraneEvent] {
        guard dt.isFinite, dt > 0 else { return [] }
        let frame = min(dt, CraneTuning.maxFrame)
        if reduceMotion {
            pendulum.advance(frame)
            elapsed = pendulum.clock
            return []
        }
        var events: [CraneEvent] = []
        var remaining = frame
        while remaining > 1e-12 {
            let h = min(remaining, CraneTuning.substep)
            events.append(contentsOf: substep(h))
            remaining -= h
        }
        return events
    }

    public func hit(_ point: Vec2) -> CraneHit {
        let block = blockRect
        let pad = CraneRect(
            x: block.x - 20,
            y: block.y - heroLift - 36,
            width: block.width + 40,
            height: block.height + 48
        )
        if pad.contains(point) { return .hook }
        let button = ctaRect
        let lifted = CraneRect(x: button.x, y: button.y - heroLift, width: button.width, height: button.height)
        if lifted.contains(point) { return .cta }
        return .none
    }

    private var landed: Bool {
        pendulum.near(seatLength) && abs(theta) < CraneTuning.seatAngle && abs(omega) < CraneTuning.seatOmega
    }

    private mutating func substep(_ h: Double) -> [CraneEvent] {
        var events: [CraneEvent] = []
        if !dragging {
            switch phase {
            case .approach:
                if elapsed >= CraneTuning.swayUntil || elapsed >= CraneTuning.forceDrop {
                    beginDrop()
                } else if elapsed >= CraneTuning.jibDuration {
                    phase = .sway
                }
            case .sway:
                if elapsed >= CraneTuning.swayUntil || elapsed >= CraneTuning.forceDrop {
                    beginDrop()
                }
            case .drop:
                if landed || elapsed - dropAt >= CraneTuning.forceSeat {
                    events.append(contentsOf: snapSeat())
                }
            case .seated:
                break
            }
        }
        if phase == .seated {
            pendulum.advance(h)
        } else if dragging {
            pendulum.substep(h, drive: driveAngle())
        } else {
            pendulum.substep(h, drive: nil)
        }
        elapsed = pendulum.clock
        if phase == .seated && autoScroll {
            scroll = CraneMath.clamp01((elapsed - seatedAt) / CraneTuning.scrollDuration)
        }
        return events
    }

    private func driveAngle() -> Double {
        let sway = CraneMath.clamp(holdX - pivot.x, -CraneTuning.maxSway, CraneTuning.maxSway)
        return CraneMath.atan(sway / max(cableLength, CraneTuning.minLength))
    }

    private mutating func beginDrop() {
        guard phase != .drop, phase != .seated else { return }
        phase = .drop
        jibHome = true
        dropAt = elapsed
        pendulum.tweenLength(to: seatLength, duration: CraneTuning.dropDuration)
    }

    private mutating func liftOff() {
        guard phase == .seated else { return }
        phase = .sway
        didSeat = false
        autoScroll = false
        pendulum.tweenLength(to: hangLength, duration: CraneTuning.liftDuration)
    }

    private mutating func snapSeat() -> [CraneEvent] {
        guard !didSeat else { return [] }
        didSeat = true
        phase = .seated
        jibHome = true
        dragging = false
        pendulum.snap(theta: 0, omega: 0, length: seatLength)
        seatedAt = elapsed
        return [.seated]
    }
}

/// One named frame of the reel the canvas port plays.
public struct CraneStill: Equatable, Sendable {
    public var name: String
    public var frame: Int

    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}

/// The opening swing, the drop into the word, the band, then a Reduce Motion hold.
/// `dt` is 1/60 s so both ports share a frame.
public enum CraneDropReel {
    public static let dt = 1.0 / 60.0
    public static let seed = CraneTuning.defaultSeed
    public static let motionFrames = 340
    public static let reduceSpan = 60

    public static let stills: [CraneStill] = [
        CraneStill(name: "Jib swings in", frame: 18),
        CraneStill(name: "Block on the cable", frame: 48),
        CraneStill(name: "Dropping into the word", frame: 160),
        CraneStill(name: "Stone seated", frame: 200),
        CraneStill(name: "Band and counters", frame: 310),
        CraneStill(name: "Reduce Motion", frame: 370),
    ]

    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { motionFrames + reduceSpan }
    public static var duration: Double { Double(totalFrames) * dt }

    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> CraneDropModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> CraneDropModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    private static func motionModel(steps: Int) -> CraneDropModel {
        var model = CraneDropModel(seed: seed, reduceMotion: false)
        for _ in 0..<max(0, steps) {
            _ = model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> CraneDropModel {
        var model = CraneDropModel(seed: seed, reduceMotion: true)
        for _ in 0..<max(0, local) {
            _ = model.step(dt)
        }
        return model
    }
}
