import Foundation

public enum ComicPowEvent: Equatable, Sendable {
    /// The button landed a punch. The view runs `action`, the haptic and the optional pop.
    case fired
}

public struct ComicBurst: Equatable, Sendable {
    public var center: Vec2
    public var vertices: [Vec2]
    public var rays: [ComicRay]
    public var opacity: Double
    public var radiusScale: Double
    public var age: Double
}

public struct ComicRay: Equatable, Sendable {
    public var start: Vec2
    public var end: Vec2
    public var width: Double
}

public struct ComicMote: Equatable, Sendable {
    public var position: Vec2
    public var radius: Double
    public var opacity: Double
}

public struct ComicPuff: Equatable, Sendable {
    public var center: Vec2
    public var radius: Double
    public var opacity: Double
}

public struct ComicWord: Equatable, Sendable {
    public var text: String
    public var center: Vec2
    public var scale: Double
    public var rotation: Double
    public var opacity: Double
}

/// The punch button. Press flattens it on a spring (wider, shorter). Release
/// sends that spring back through rest, and a seeded burst, speed lines, ink
/// dots, a smoke puff and a comic word play out behind it. The button itself
/// takes a short shake.
///
/// Reduce Motion keeps the scale at 1, skips the shake, the dots and the smoke,
/// and crossfades a still starburst plus the word.
public struct ComicPowModel: Equatable, Sendable {
    public private(set) var title: String
    public private(set) var words: [String]
    public private(set) var reduceMotion: Bool
    public private(set) var pressed: Bool
    public private(set) var releaseCount: Int

    private var seed: UInt64
    private var scaleSpring: WhimsySpring
    private var effect: Effect?

    public init(
        title: String = ComicPowTuning.defaultTitle,
        words: [String] = ComicPowTuning.defaultWords,
        seed: UInt64 = ComicPowTuning.defaultSeed,
        reduceMotion: Bool = false
    ) {
        self.title = ComicPowTuning.cleanedTitle(title)
        self.words = ComicPowTuning.cleanedWords(words)
        self.seed = seed
        self.reduceMotion = reduceMotion
        self.pressed = false
        self.releaseCount = 0
        scaleSpring = WhimsySpring(
            value: 1,
            velocity: 0,
            stiffness: ComicPowTuning.squashStiffness,
            dampingRatio: ComicPowTuning.squashDamping
        )
        effect = nil
    }

    public var accessibilityLabel: String { title }

    /// Drawn height. 1 at rest, ``ComicPowTuning/squashY`` while held, past 1 for a moment after release.
    public var scaleY: Double { reduceMotion ? 1 : scaleSpring.value }

    /// Drawn width. Rises while `scaleY` falls, and narrows when the release overshoots tall.
    public var scaleX: Double {
        if reduceMotion { return 1 }
        return 1 + (1 - scaleY) * ComicPowTuning.wide
    }

    public var scaleVelocity: Double { reduceMotion ? 0 : scaleSpring.velocity }

    public var shake: Vec2 {
        guard !reduceMotion, let effect, !effect.reduced else { return .zero }
        return ComicPowMath.shake(at: effect.age)
    }

    public var effectAge: Double { effect?.age ?? 0 }

    public var burst: ComicBurst? {
        guard let effect else { return nil }
        let opacity = ComicPowMath.burstOpacity(age: effect.age, reduced: effect.reduced)
        guard opacity > 0 else { return nil }
        let scale = ComicPowMath.burstScale(age: effect.age, reduced: effect.reduced)
        let center = ComicPowTuning.buttonCenter
        let vertices = effect.cast.vertices.map { Vec2(center.x + $0.x * scale, center.y + $0.y * scale) }
        let rays: [ComicRay]
        if effect.reduced {
            rays = []
        } else {
            rays = effect.cast.rays.map { spec in
                let direction = Vec2(ComicPowMath.cos(spec.angle), ComicPowMath.sin(spec.angle))
                return ComicRay(
                    start: center + direction * (spec.inner * scale),
                    end: center + direction * (spec.outer * scale),
                    width: spec.width
                )
            }
        }
        return ComicBurst(
            center: center,
            vertices: vertices,
            rays: rays,
            opacity: opacity,
            radiusScale: scale,
            age: effect.age
        )
    }

    public var debris: [ComicMote] {
        guard let effect, !effect.reduced else { return [] }
        return effect.motes.compactMap { mote in
            let opacity = ComicPowMath.moteOpacity(age: mote.age, life: mote.life)
            guard opacity > 0 else { return nil }
            return ComicMote(position: mote.position, radius: mote.radius, opacity: opacity)
        }
    }

    public var smoke: [ComicPuff] {
        guard let effect, !effect.reduced else { return [] }
        let opacity = ComicPowMath.smokeOpacity(age: effect.age)
        guard opacity > 0 else { return [] }
        let spread = ComicPowMath.smokeSpread(age: effect.age)
        let origin = ComicPowTuning.buttonCenter + ComicPowTuning.smokeOrigin + ComicPowTuning.smokeDrift * effect.age
        return effect.cast.lobes.map { lobe in
            let radius = lobe.radius * (0.45 + 0.55 * spread)
            return ComicPuff(center: origin + lobe.offset * spread, radius: radius, opacity: opacity)
        }
    }

    public var smokeOpacity: Double {
        guard let effect, !effect.reduced else { return 0 }
        return ComicPowMath.smokeOpacity(age: effect.age)
    }

    public var word: ComicWord? {
        guard let effect else { return nil }
        let opacity = ComicPowMath.wordOpacity(age: effect.age, reduced: effect.reduced)
        guard opacity > 0 else { return nil }
        let center = ComicPowTuning.buttonCenter + ComicPowTuning.wordOffset
        let scale = effect.reduced ? 1 : effect.wordSpring.value
        let rotation = effect.reduced ? ComicPowTuning.wordRestRotation : effect.spinSpring.value
        return ComicWord(text: effect.text, center: center, scale: scale, rotation: rotation, opacity: opacity)
    }

    public var needsClock: Bool {
        if effect != nil { return true }
        if reduceMotion { return false }
        return !scaleSpring.isSettled(at: scaleTarget, tolerance: ComicPowTuning.settleTolerance)
    }

    /// Finger down, or a hold in the reel. The spring aims at the squash. Nothing bursts yet.
    public mutating func press() {
        pressed = true
    }

    /// Finger up outside the button, or a cancelled hold. The spring returns home and nothing bursts.
    public mutating func lift() {
        pressed = false
    }

    /// Lands the punch: the spring lets go, the cast spawns, and one ``ComicPowEvent/fired`` is returned.
    /// A punch without a preceding `press` still fires, which is the VoiceOver path.
    @discardableResult
    public mutating func punch() -> [ComicPowEvent] {
        pressed = false
        spawn(index: releaseCount)
        releaseCount += 1
        return [.fired]
    }

    /// Press, then punch. Used when a caller has no separate down event.
    @discardableResult
    public mutating func activate() -> [ComicPowEvent] {
        if !pressed { press() }
        return punch()
    }

    public mutating func setTitle(_ title: String) {
        self.title = ComicPowTuning.cleanedTitle(title)
    }

    public mutating func setWords(_ words: [String]) {
        self.words = ComicPowTuning.cleanedWords(words)
    }

    public mutating func setReduceMotion(_ on: Bool) {
        guard on != reduceMotion else { return }
        reduceMotion = on
        if on {
            scaleSpring.snap(to: 1)
            if var current = effect {
                current.reduced = true
                current.age = 0
                current.motes = []
                effect = current
            }
        }
    }

    /// Advances the squash spring, the word, the dots and the clocks by `dt` seconds.
    /// A stalled frame is clamped to ``WhimsySpring/maxFrame``. Non-positive and
    /// non-finite deltas are ignored. Reduce Motion only fades the still cast.
    public mutating func step(_ dt: Double) {
        guard dt.isFinite, dt > 0 else { return }
        let frame = min(dt, WhimsySpring.maxFrame)
        if reduceMotion {
            scaleSpring.snap(to: 1)
            advanceClock(frame)
            return
        }
        scaleSpring.step(toward: scaleTarget, dt: frame)
        if var current = effect {
            current.wordSpring.step(toward: 1, dt: frame)
            current.spinSpring.step(toward: ComicPowTuning.wordRestRotation, dt: frame)
            effect = current
        }
        advanceClock(frame)
    }

    // MARK: private

    private var scaleTarget: Double {
        if reduceMotion { return 1 }
        return pressed ? ComicPowTuning.squashY : 1
    }

    private mutating func spawn(index: Int) {
        let reduced = reduceMotion
        let cast = ComicPowMath.cast(seed: seed, index: index)
        let text = words[index % words.count]
        var wordSpring = WhimsySpring(
            value: ComicPowTuning.wordStart,
            velocity: 0,
            stiffness: ComicPowTuning.wordStiffness,
            dampingRatio: ComicPowTuning.wordDamping
        )
        var spinSpring = WhimsySpring(
            value: cast.spin,
            velocity: 0,
            stiffness: ComicPowTuning.spinStiffness,
            dampingRatio: ComicPowTuning.spinDamping
        )
        if reduced {
            wordSpring.snap(to: 1)
            spinSpring.snap(to: ComicPowTuning.wordRestRotation)
        }
        let origin = ComicPowTuning.buttonCenter
        let motes: [LiveMote] = reduced ? [] : cast.motes.map {
            LiveMote(position: origin, velocity: $0.velocity, radius: $0.radius, life: $0.life, age: 0)
        }
        effect = Effect(
            age: 0,
            reduced: reduced,
            text: text,
            cast: cast,
            motes: motes,
            wordSpring: wordSpring,
            spinSpring: spinSpring
        )
    }

    private mutating func advanceClock(_ frame: Double) {
        guard var current = effect else { return }
        var remaining = frame
        while remaining > 1e-12 {
            let h = min(remaining, WhimsySpring.maxSubstep)
            current.age += h
            if !current.reduced {
                let gravity = ComicPowTuning.debrisGravity
                for index in current.motes.indices where current.motes[index].age < current.motes[index].life {
                    current.motes[index].velocity.y += gravity * h
                    current.motes[index].position.x += current.motes[index].velocity.x * h
                    current.motes[index].position.y += current.motes[index].velocity.y * h
                    current.motes[index].age += h
                }
            }
            remaining -= h
        }
        let limit = current.reduced ? ComicPowTuning.reduceDuration : ComicPowTuning.effectLife
        if current.age >= limit {
            effect = nil
        } else {
            effect = current
        }
    }
}

private struct LiveMote: Equatable, Sendable {
    var position: Vec2
    var velocity: Vec2
    var radius: Double
    var life: Double
    var age: Double
}

private struct Effect: Equatable, Sendable {
    var age: Double
    var reduced: Bool
    var text: String
    var cast: ComicCast
    var motes: [LiveMote]
    var wordSpring: WhimsySpring
    var spinSpring: WhimsySpring
}

/// One scripted change in the reel the canvas port plays.
public enum ComicPowCue: Equatable, Sendable {
    case press
    case punch
}

/// A named frame of the reel, shared with the contact sheet.
public struct ComicPowStill: Equatable, Sendable {
    public var name: String
    public var frame: Int

    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}

/// The scripted reel: idle, a squash, a POW punch, a BAM punch, then a Reduce Motion fade.
/// `dt` is 1/60 s so both ports share a frame.
public enum ComicPowReel {
    public static let dt = 1.0 / 60.0
    public static let title = "PUNCH!"
    public static let seed = ComicPowTuning.defaultSeed
    public static let pressFrame = 20
    public static let releaseFrame = 54
    public static let secondPress = 156
    public static let secondRelease = 190
    public static let motionFrames = 268
    public static let reduceFire = 16
    public static let reduceSpan = 48

    public static let cues: [(frame: Int, cue: ComicPowCue)] = [
        (pressFrame, .press),
        (releaseFrame, .punch),
        (secondPress, .press),
        (secondRelease, .punch),
    ]

    public static let stills: [ComicPowStill] = [
        ComicPowStill(name: "Idle", frame: 8),
        ComicPowStill(name: "Press squash", frame: 46),
        ComicPowStill(name: "Release overshoot", frame: 64),
        ComicPowStill(name: "Debris mid-flight", frame: 78),
        ComicPowStill(name: "Word pop", frame: 70),
        ComicPowStill(name: "Smoke fading", frame: 98),
        ComicPowStill(name: "Reduce Motion", frame: 268 + 16 + 11),
    ]

    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { motionFrames + reduceSpan }
    public static var duration: Double { Double(totalFrames) * dt }

    /// Half away from zero, matching `Math.floor(t / dt + 0.5)` for a positive time.
    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> ComicPowModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> ComicPowModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    private static func motionModel(steps: Int) -> ComicPowModel {
        var model = ComicPowModel(title: title, seed: seed, reduceMotion: false)
        for frame in 0..<max(0, steps) {
            for entry in cues where entry.frame == frame {
                apply(entry.cue, to: &model)
            }
            model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> ComicPowModel {
        var model = ComicPowModel(title: title, seed: seed, reduceMotion: true)
        for frame in 0..<max(0, local) {
            if frame == reduceFire { _ = model.activate() }
            model.step(dt)
        }
        return model
    }

    private static func apply(_ cue: ComicPowCue, to model: inout ComicPowModel) {
        switch cue {
        case .press:
            model.press()
        case .punch:
            _ = model.punch()
        }
    }
}
