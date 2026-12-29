import Foundation

public enum LiquidBezelPhase: String, Equatable, Sendable, Codable {
    case idle
    case pressed
    case popping
    case open
    case morphing
    case holding
    case retracting
}

public enum LiquidBezelEvent: Equatable, Sendable {
    case pressHaptic
    case modeHaptic
    case commitHaptic
    case modeChanged(Int)
    case popped
    case retracted
    case committed(Int)
    case announce(String)
}

/// Action Button state machine. Springs carry velocity across reverse, so a
/// retract that is interrupted by a new press continues from the on-screen value.
public struct LiquidBezelModel: Equatable, Sendable {
    public private(set) var configuration: LiquidBezelConfiguration
    public private(set) var modes: [LiquidBezelMode]
    public private(set) var modeIndex: Int
    public private(set) var previousModeIndex: Int
    public private(set) var phase: LiquidBezelPhase
    public private(set) var reduceMotion: Bool
    public private(set) var elapsed: Double
    public private(set) var holdFill: Double
    public private(set) var morph: Double
    public private(set) var islandProgress: Double
    public private(set) var pressScale: Double
    public private(set) var bezelBulge: Double
    public private(set) var fingerDown: Bool

    private var progress: WhimsySpring
    private var island: WhimsySpring
    private var press: WhimsySpring
    private var bulge: WhimsySpring
    private var idleClock: Double
    private var holdClock: Double
    private var morphClock: Double
    private var holdReleasing: Bool
    private var holdReleaseFrom: Double
    private var holdReleaseClock: Double
    private var fadeClock: Double
    private var fadeTarget: Double
    private var fadeShown: Double
    private var pendingCommit: Bool

    public init(
        modes: [LiquidBezelMode] = LiquidBezelMode.defaults,
        configuration: LiquidBezelConfiguration = .default,
        reduceMotion: Bool = false
    ) {
        var config = configuration
        config.clamp()
        self.configuration = config
        self.modes = modes.isEmpty ? LiquidBezelMode.defaults : modes
        self.modeIndex = 0
        self.previousModeIndex = 0
        self.phase = .idle
        self.reduceMotion = reduceMotion || config.reduceMotion
        self.elapsed = 0
        self.holdFill = 0
        self.morph = 1
        self.islandProgress = 0
        self.pressScale = 1
        self.bezelBulge = 0
        self.fingerDown = false
        let kPop = LiquidBezelTuning.stiffness(response: config.popResponse)
        progress = WhimsySpring(value: 0, velocity: 0, stiffness: kPop, dampingRatio: config.popDamping)
        island = WhimsySpring(
            value: 0, velocity: 0,
            stiffness: LiquidBezelTuning.stiffness(response: LiquidBezelTuning.islandEnterResponse),
            dampingRatio: LiquidBezelTuning.islandEnterDamping
        )
        press = WhimsySpring(
            value: 1, velocity: 0,
            stiffness: LiquidBezelTuning.stiffness(response: 0.22),
            dampingRatio: 1
        )
        bulge = WhimsySpring(
            value: 0, velocity: 0,
            stiffness: LiquidBezelTuning.stiffness(response: 0.28),
            dampingRatio: 1
        )
        idleClock = 0
        holdClock = 0
        morphClock = LiquidBezelTuning.morphDuration
        holdReleasing = false
        holdReleaseFrom = 0
        holdReleaseClock = 0
        fadeClock = LiquidBezelTuning.reduceFadeDuration
        fadeTarget = 0
        fadeShown = 0
        pendingCommit = false
    }

    public var mode: LiquidBezelMode { modes[modeIndex] }
    public var previousMode: LiquidBezelMode { modes[previousModeIndex] }

    /// 0 hidden in the bezel, 1 settled pill.
    public var displayedProgress: Double {
        if reduceMotion { return fadeShown }
        return LiquidBezelMath.clamp01(progress.value)
    }

    public var progressVelocity: Double { reduceMotion ? 0 : progress.velocity }

    public var neckWidth: Double {
        if reduceMotion { return 0 }
        return LiquidBezelGoo.neckWidth(
            progress: max(progress.value, 0),
            liquid: configuration.liquid,
            thickness: configuration.neckThickness
        )
    }

    public func field(at point: Vec2) -> Double {
        LiquidBezelGoo.field(
            at: point,
            progress: max(reduceMotion ? fadeShown : progress.value, 0),
            pill: pill,
            bulge: bezelBulge,
            liquid: configuration.liquid,
            thickness: configuration.neckThickness
        )
    }

    public var pill: LiquidBezelPillPose {
        LiquidBezelAnchor.pose(
            progress: displayedProgress,
            pressScale: pressScale,
            corner: configuration.pillCorner,
            reduceMotion: reduceMotion
        )
    }

    public var islandGlyph: Vec2 {
        LiquidBezelIsland.glyphCenter(progress: islandProgress)
    }

    public var islandVisible: Bool { islandProgress > 0.02 && displayedProgress > 0.08 }

    public var needsClock: Bool {
        if fingerDown { return true }
        if holdReleasing { return true }
        if phase == .popping || phase == .retracting || phase == .morphing || phase == .holding || phase == .pressed {
            return true
        }
        if phase == .open { return true }
        if reduceMotion {
            return abs(fadeShown - fadeTarget) > 0.001
        }
        if !progress.isSettled(at: progressTarget, tolerance: LiquidBezelTuning.settleTolerance) { return true }
        if !island.isSettled(at: islandTarget, tolerance: LiquidBezelTuning.settleTolerance) { return true }
        if !press.isSettled(at: fingerDown ? LiquidBezelTuning.pressScale : 1, tolerance: 0.001) { return true }
        return false
    }

    public var accessibilityLabel: String {
        "Action button, \(mode.title) mode. Double-tap to switch."
    }

    public var accessibilityValue: String {
        "\(mode.title), \(mode.subtitle)"
    }

    public var pillAnnouncement: String {
        "\(mode.title), \(mode.subtitle)"
    }

    private var progressTarget: Double {
        // Press-down only bulges the bezel. The pill is pulled out on release.
        if fingerDown && phase == .pressed && displayedProgress < 0.35 { return 0 }
        switch phase {
        case .idle, .retracting: return 0
        case .pressed, .popping, .open, .morphing, .holding: return 1
        }
    }

    private var islandTarget: Double {
        displayedProgress > 0.45 && LiquidBezelIsland.showsGlyph(for: mode) ? 1 : 0
    }

    public mutating func setConfiguration(_ next: LiquidBezelConfiguration) {
        var config = next
        config.clamp()
        configuration = config
        reduceMotion = reduceMotion || config.reduceMotion
        progress.stiffness = LiquidBezelTuning.stiffness(response: config.popResponse)
        progress.dampingRatio = config.popDamping
    }

    public mutating func setModes(_ next: [LiquidBezelMode]) {
        modes = next.isEmpty ? LiquidBezelMode.defaults : next
        modeIndex = min(modeIndex, modes.count - 1)
        previousModeIndex = min(previousModeIndex, modes.count - 1)
    }

    public mutating func setReduceMotion(_ on: Bool) {
        let next = on || configuration.reduceMotion
        if next == reduceMotion { return }
        reduceMotion = next
        if next {
            fadeShown = displayedProgress
            fadeTarget = progressTarget
            fadeClock = 0
            progress.snap(to: progressTarget)
        } else {
            progress.snap(to: fadeShown)
        }
    }

    /// Touch down on the Action Button. Instant press scale, rigid haptic.
    @discardableResult
    public mutating func pressDown() -> [LiquidBezelEvent] {
        fingerDown = true
        holdClock = 0
        holdFill = 0
        holdReleasing = false
        pendingCommit = false
        if phase == .idle || phase == .retracting {
            phase = .pressed
        } else if phase == .open || phase == .morphing {
            phase = .pressed
        }
        var events: [LiquidBezelEvent] = []
        if configuration.hapticsEnabled { events.append(.pressHaptic) }
        return events
    }

    /// Touch up. A short press cycles. A hold that already filled commits.
    /// Movement past the hysteresis cancels.
    @discardableResult
    public mutating func pressUp(moved: Double = 0) -> [LiquidBezelEvent] {
        fingerDown = false
        var events: [LiquidBezelEvent] = []
        if moved > LiquidBezelTuning.pressHysteresis {
            cancelHold()
            if displayedProgress < 0.08 { phase = .idle }
            else if phase == .pressed { phase = displayedProgress > 0.9 ? .open : .popping }
            return events
        }
        if pendingCommit {
            pendingCommit = false
            events.append(contentsOf: commit())
            return events
        }
        if holdFill > 0 && holdClock >= LiquidBezelTuning.holdArm {
            beginHoldRelease()
            if displayedProgress > 0.9 { phase = .open } else { phase = .popping }
            idleClock = 0
            return events
        }
        events.append(contentsOf: presentOrCycle())
        return events
    }

    @discardableResult
    public mutating func cancelPress() -> [LiquidBezelEvent] {
        fingerDown = false
        cancelHold()
        if displayedProgress < 0.05 {
            phase = .idle
        } else if phase == .pressed {
            phase = .open
        }
        return []
    }

    /// VoiceOver / demo: same as a short press.
    @discardableResult
    public mutating func activate() -> [LiquidBezelEvent] {
        _ = pressDown()
        return pressUp()
    }

    @discardableResult
    public mutating func step(_ dt: Double) -> [LiquidBezelEvent] {
        guard dt > 0, dt.isFinite else { return [] }
        let frame = min(dt, LiquidBezelTuning.maxFrame)
        elapsed += frame
        var events: [LiquidBezelEvent] = []

        let pressTarget = fingerDown ? LiquidBezelTuning.pressScale : 1
        press.step(toward: pressTarget, dt: frame)
        pressScale = press.value

        let bulgeTarget: Double
        if fingerDown {
            bulgeTarget = 1
        } else if phase == .retracting || phase == .idle {
            bulgeTarget = 0
        } else {
            bulgeTarget = max(0, 0.55 * (1 - displayedProgress))
        }
        bulge.dampingRatio = (phase == .retracting || (!fingerDown && phase == .idle))
            ? LiquidBezelTuning.retractDamping
            : 1
        bulge.step(toward: bulgeTarget, dt: frame)
        bezelBulge = bulge.value

        if fingerDown {
            holdClock += frame
            if holdClock >= LiquidBezelTuning.holdArm {
                if phase != .holding {
                    phase = .holding
                    if displayedProgress < 0.2 {
                        // Hold still presents the current mode, then the ring fills.
                        events.append(contentsOf: presentWithoutCycle())
                    }
                }
                let filled = (holdClock - LiquidBezelTuning.holdArm) / LiquidBezelTuning.holdFillDuration
                holdFill = LiquidBezelMath.clamp01(filled)
                if holdFill >= 1, !pendingCommit {
                    pendingCommit = true
                    events.append(contentsOf: commit())
                    fingerDown = false
                }
            }
        } else if holdReleasing {
            holdReleaseClock += frame
            let t = LiquidBezelMath.clamp01(holdReleaseClock / LiquidBezelTuning.holdReleaseDuration)
            holdFill = holdReleaseFrom * (1 - LiquidBezelMath.easeOut(t))
            if t >= 1 {
                holdFill = 0
                holdReleasing = false
            }
        }

        if phase == .morphing {
            morphClock += frame
            morph = LiquidBezelMath.clamp01(morphClock / LiquidBezelTuning.morphDuration)
            if morph >= 1 {
                morph = 1
                phase = .open
                idleClock = 0
            }
        }

        if reduceMotion {
            fadeClock += frame
            let rate = frame / LiquidBezelTuning.reduceFadeDuration
            if fadeShown < fadeTarget {
                fadeShown = min(fadeTarget, fadeShown + rate)
            } else if fadeShown > fadeTarget {
                fadeShown = max(fadeTarget, fadeShown - rate * 1.15)
            }
            fadeShown = LiquidBezelMath.clamp01(fadeShown)
        } else {
            let target = progressTarget
            let retracting = target < 0.5
            progress.stiffness = LiquidBezelTuning.stiffness(
                response: retracting ? configuration.retractResponse : configuration.popResponse
            )
            progress.dampingRatio = retracting ? configuration.retractDamping : configuration.popDamping
            progress.step(toward: target, dt: frame)
        }

        island.step(toward: islandTarget, dt: frame)
        islandProgress = LiquidBezelMath.clamp01(island.value)

        if phase == .pressed, !fingerDown, displayedProgress > 0.02 {
            phase = .popping
        }
        if (phase == .popping || phase == .pressed), progress.isSettled(at: 1, tolerance: 0.01), displayedProgress > 0.98 {
            if phase != .holding && phase != .morphing {
                phase = .open
                idleClock = 0
                events.append(.popped)
            }
        }
        if phase == .open, !fingerDown {
            idleClock += frame
            if idleClock >= configuration.idleTimeout {
                phase = .retracting
                fadeTarget = 0
                fadeClock = 0
            }
        }
        if phase == .retracting {
            let settled = reduceMotion
                ? fadeShown <= 0.01
                : progress.isSettled(at: 0, tolerance: 0.01) && displayedProgress < 0.02
            if settled {
                phase = .idle
                progress.snap(to: 0)
                fadeShown = 0
                island.snap(to: 0)
                islandProgress = 0
                events.append(.retracted)
            }
        }
        return events
    }

    /// First press presents the current mode. A repeat press while the pill is
    /// open cycles and morphs the content instead of popping again.
    private mutating func presentOrCycle() -> [LiquidBezelEvent] {
        var events: [LiquidBezelEvent] = []
        let alreadyOpen = displayedProgress > 0.35 && (
            phase == .open || phase == .morphing || phase == .pressed
                || phase == .popping || phase == .holding
        )
        idleClock = 0
        fadeTarget = 1
        fadeClock = 0
        if alreadyOpen {
            previousModeIndex = modeIndex
            modeIndex = (modeIndex + 1) % modes.count
            events.append(.modeChanged(modeIndex))
            if configuration.hapticsEnabled { events.append(.modeHaptic) }
            events.append(.announce(pillAnnouncement))
            phase = .morphing
            morph = 0
            morphClock = 0
        } else {
            if configuration.hapticsEnabled { events.append(.modeHaptic) }
            events.append(.announce(pillAnnouncement))
            phase = .popping
            morph = 1
        }
        return events
    }

    private mutating func presentWithoutCycle() -> [LiquidBezelEvent] {
        fadeTarget = 1
        fadeClock = 0
        phase = .holding
        idleClock = 0
        return [.announce(pillAnnouncement)]
    }

    private mutating func commit() -> [LiquidBezelEvent] {
        var events: [LiquidBezelEvent] = [.committed(modeIndex), .announce("\(mode.title) confirmed")]
        if configuration.hapticsEnabled { events.append(.commitHaptic) }
        phase = .open
        idleClock = 0
        holdFill = 1
        return events
    }

    private mutating func cancelHold() {
        if holdFill > 0 { beginHoldRelease() }
        holdClock = 0
        pendingCommit = false
    }

    private mutating func beginHoldRelease() {
        holdReleasing = true
        holdReleaseFrom = holdFill
        holdReleaseClock = 0
        holdClock = 0
    }
}

/// Scripted reel the canvas port plays, and the stills it freezes.
public enum LiquidBezelReel {
    public static let dt = 1.0 / 60.0
    public static let totalFrames = 640
    public static var duration: Double { Double(totalFrames) * dt }

    public struct Still: Equatable, Sendable {
        public var name: String
        public var frame: Int
        public init(_ name: String, _ frame: Int) {
            self.name = name
            self.frame = frame
        }
    }

    /// idle, press-down, mid-stretch, Silent, Flashlight, Focus, hold, retract, settings.
    public static let stills: [Still] = [
        Still("idle", 8),
        Still("press-down", 24),
        Still("mid-stretch", 36),
        Still("silent", 78),
        Still("flashlight", 150),
        Still("focus", 220),
        Still("hold", 330),
        Still("retract", 468),
        Still("settings", 600),
    ]

    public static func model(atFrame frame: Int, reduceMotion: Bool = false) -> LiquidBezelModel {
        var model = LiquidBezelModel(reduceMotion: reduceMotion)
        let last = min(max(frame, 0), totalFrames)
        for i in 0..<last {
            applyCue(frame: i, model: &model)
            _ = model.step(dt)
        }
        applyCue(frame: last, model: &model)
        return model
    }

    public static func applyCue(frame: Int, model: inout LiquidBezelModel) {
        switch frame {
        case 18:
            _ = model.pressDown()
        case 28:
            _ = model.pressUp()
        case 118:
            _ = model.pressDown()
        case 122:
            _ = model.pressUp()
        case 188:
            _ = model.pressDown()
        case 192:
            _ = model.pressUp()
        case 268:
            _ = model.pressDown()
        case 348:
            _ = model.pressUp()
        default:
            break
        }
    }
}
