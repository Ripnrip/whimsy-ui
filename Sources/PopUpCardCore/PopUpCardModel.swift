import Foundation

public enum PopUpCardPhase: String, Equatable, Sendable {
    case closed
    case opening
    case open
    case closing
}

/// One lit window. `order` is the flicker rank, from the seeded schedule.
public struct PopUpWindowCue: Equatable, Sendable {
    public var index: Int
    public var at: Double

    public init(index: Int, at: Double) {
        self.index = index
        self.at = at
    }
}

public struct PopUpSnowParticle: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var z: Double
    public var drift: Double
    public var size: Double

    public init(x: Double, y: Double, z: Double, drift: Double, size: Double) {
        self.x = x
        self.y = y
        self.z = z
        self.drift = drift
        self.size = size
    }
}

/// The card. The cover angle, the fold poses, the pull tab, the windows, the ink
/// and the snow all step from this model. Reduce Motion jumps to the open pose.
public struct PopUpCardModel: Equatable, Sendable {
    public private(set) var configuration: PopUpCardConfiguration
    public private(set) var phase: PopUpCardPhase
    public private(set) var cardAngle: Double
    public private(set) var pull: Double
    public private(set) var pullVelocity: Double
    public private(set) var wobble: Double
    public private(set) var openElapsed: Double
    public private(set) var inkElapsed: Double
    public private(set) var snowTime: Double
    public private(set) var dragging: Bool
    public private(set) var pulling: Bool
    public var reduceMotion: Bool

    private var pullSpring: WhimsySpring
    private var targetAngle: Double

    public init(configuration: PopUpCardConfiguration = .standard, reduceMotion: Bool = false) {
        let config = configuration.clamped()
        self.configuration = config
        self.reduceMotion = reduceMotion
        phase = reduceMotion ? .open : .closed
        cardAngle = reduceMotion ? PopUpCardMath.pi : 0
        pull = 0
        pullVelocity = 0
        wobble = 0
        openElapsed = reduceMotion ? 8 : 0
        inkElapsed = reduceMotion ? 8 : 0
        snowTime = 0
        dragging = false
        pulling = false
        pullSpring = WhimsySpring(
            value: 0,
            velocity: 0,
            stiffness: PopUpCardTuning.pullStiffness,
            dampingRatio: PopUpCardTuning.pullDamping
        )
        targetAngle = cardAngle
    }

    public var isOpen: Bool { cardAngle >= PopUpCardMath.pi - 1e-4 }
    public var isClosed: Bool { cardAngle <= 1e-4 }

    public var needsClock: Bool {
        if reduceMotion { return false }
        if dragging || pulling { return true }
        if phase == .opening || phase == .closing { return true }
        if isOpen && inkProgress < 1 { return true }
        if isOpen && configuration.style.snowAmount > 0.01 { return true }
        if abs(pull) > 1e-4 || abs(pullVelocity) > 1e-3 || abs(wobble) > 1e-4 { return true }
        return false
    }

    public var inkDuration: Double {
        PopUpCardTuning.inkDuration / configuration.style.inkSpeed
    }

    /// 0 before the card is open, then a steady write, clamped to 1.
    public var inkProgress: Double {
        guard isOpen || reduceMotion else { return 0 }
        if reduceMotion { return 1 }
        return PopUpCardMath.clamp01(inkElapsed / max(inkDuration, 0.05))
    }

    public var layers: [PopUpLayerSpec] {
        PopUpCardGeometry.sceneLayers(preset: configuration.preset)
    }

    public var poses: [PopUpLayerPose] {
        let style = configuration.style
        let built = layers.map {
            PopUpCardGeometry.pose(
                spec: $0,
                cardAngle: cardAngle,
                lampAngle: style.lampAngle,
                shadowStrength: style.shadowStrength
            )
        }
        return PopUpCardGeometry.drawOrder(built)
    }

    public var windowCues: [PopUpWindowCue] {
        Self.flickerSchedule(seed: configuration.seed, count: PopUpCardTuning.windowCount)
    }

    /// Windows lit at the current open time. Flicker off lights them all once the card is open.
    public var litWindows: [Bool] {
        let count = PopUpCardTuning.windowCount
        if !isOpen && !reduceMotion { return Array(repeating: false, count: count) }
        if !configuration.style.windowFlicker || reduceMotion {
            return Array(repeating: isOpen || reduceMotion, count: count)
        }
        return (0..<count).map { index in
            guard let cue = windowCues.first(where: { $0.index == index }) else { return false }
            return openElapsed >= cue.at
        }
    }

    public var snow: [PopUpSnowParticle] {
        guard isOpen || reduceMotion else { return [] }
        let amount = configuration.style.snowAmount
        if amount <= 0.01 { return [] }
        return Self.snowParticles(
            seed: configuration.seed,
            time: reduceMotion ? 0 : snowTime,
            amount: amount
        )
    }

    /// Sleigh position on the sky arc. `pull` 0 is the rest seat, 1 is the far end.
    public var sleigh: PopUpVec3 {
        Self.arcPoint(pull: pull, cardAngle: cardAngle, wobble: wobble)
    }

    public mutating func apply(_ configuration: PopUpCardConfiguration) {
        self.configuration = configuration.clamped()
    }

    public mutating func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on {
            phase = .open
            cardAngle = PopUpCardMath.pi
            targetAngle = cardAngle
            dragging = false
            pulling = false
            pull = 0
            pullVelocity = 0
            wobble = 0
            inkElapsed = inkDuration
            openElapsed = 8
        }
    }

    public mutating func open() {
        if reduceMotion {
            setReduceMotion(true)
            return
        }
        phase = .opening
        targetAngle = PopUpCardMath.pi
        dragging = false
    }

    public mutating func close() {
        if reduceMotion {
            phase = .closed
            cardAngle = 0
            targetAngle = 0
            inkElapsed = 0
            openElapsed = 0
            pull = 0
            return
        }
        phase = .closing
        targetAngle = 0
        dragging = false
        pulling = false
    }

    public mutating func reset() {
        let config = configuration
        let motion = reduceMotion
        self = PopUpCardModel(configuration: config, reduceMotion: motion)
        if motion { setReduceMotion(true) }
    }

    /// Drag the cover. `translation` is horizontal points; positive opens.
    public mutating func dragCover(translation: Double) {
        guard !reduceMotion else { return }
        dragging = true
        let delta = translation / PopUpCardTuning.dragSpan * PopUpCardMath.pi
        cardAngle = PopUpCardMath.clamp(cardAngle + delta, 0, PopUpCardMath.pi)
        phase = cardAngle <= 1e-4 ? .closed : (cardAngle >= PopUpCardMath.pi - 1e-4 ? .open : .opening)
        if phase != .open {
            openElapsed = 0
            inkElapsed = 0
        }
    }

    public mutating func endCoverDrag() {
        guard dragging else { return }
        dragging = false
        if cardAngle >= PopUpCardTuning.openSnap * PopUpCardMath.pi {
            open()
        } else {
            close()
        }
    }

    public mutating func setPull(_ value: Double) {
        guard isOpen || reduceMotion else { return }
        pulling = true
        pull = PopUpCardMath.clamp01(value)
        pullVelocity = 0
        pullSpring.value = pull
        pullSpring.velocity = 0
    }

    public mutating func releasePull() {
        pulling = false
        pullSpring.value = pull
        pullSpring.velocity = -PopUpCardTuning.pullWobble * 8
    }

    @discardableResult
    public mutating func step(_ dt: Double) -> Bool {
        guard dt.isFinite, dt > 0 else { return false }
        let frame = min(dt, PopUpCardTuning.maxFrame)
        if reduceMotion { return false }

        if !dragging && (phase == .opening || phase == .closing) {
            let duration = phase == .opening ? PopUpCardTuning.openDuration : PopUpCardTuning.closeDuration
            let step = PopUpCardMath.pi / max(duration, 0.05) * frame
            if cardAngle < targetAngle {
                cardAngle = min(targetAngle, cardAngle + step)
            } else if cardAngle > targetAngle {
                cardAngle = max(targetAngle, cardAngle - step)
            }
            if abs(cardAngle - targetAngle) < 1e-6 {
                cardAngle = targetAngle
                phase = cardAngle >= PopUpCardMath.pi - 1e-6 ? .open : .closed
                if phase == .closed {
                    openElapsed = 0
                    inkElapsed = 0
                    pull = 0
                    wobble = 0
                }
            }
        }

        if isOpen {
            openElapsed += frame
            inkElapsed += frame
            snowTime += frame
        }

        if !pulling && (pull > 0 || abs(pullSpring.velocity) > 0 || abs(wobble) > 0) {
            pullSpring.step(toward: 0, dt: frame)
            pull = PopUpCardMath.clamp(pullSpring.value, -0.04, 1)
            pullVelocity = pullSpring.velocity
            wobble = pullSpring.velocity * PopUpCardTuning.pullWobble
            if abs(pull) < 0.002 && abs(pullVelocity) < 0.02 {
                pull = 0
                pullVelocity = 0
                wobble = 0
                pullSpring.value = 0
                pullSpring.velocity = 0
            }
        }
        return needsClock
    }

    /// Seeded order and times. The same seed always lights the same windows in the same order.
    public static func flickerSchedule(seed: UInt64, count: Int) -> [PopUpWindowCue] {
        let n = max(count, 0)
        var rng = SeededRandom(seed: seed ^ PopUpCardTuning.flickerSalt)
        var order = Array(0..<n)
        if n > 1 {
            for i in stride(from: n - 1, through: 1, by: -1) {
                let j = Int(rng.next() % UInt64(i + 1))
                order.swapAt(i, j)
            }
        }
        return order.enumerated().map { rank, index in
            let jitter = rng.uniform(0...0.08)
            let at = PopUpCardTuning.flickerStart + Double(rank) * PopUpCardTuning.flickerGap + jitter
            return PopUpWindowCue(index: index, at: at)
        }
    }

    /// Ink reveal, 0…1. Speed scales how fast the stroke finishes.
    public static func inkProgress(elapsed: Double, speed: Double, open: Bool) -> Double {
        guard open else { return 0 }
        let duration = PopUpCardTuning.inkDuration / PopUpCardTuning.clampInkSpeed(speed)
        return PopUpCardMath.clamp01(elapsed / max(duration, 0.05))
    }

    /// Arc across the sky. The point stays inside the card volume.
    public static func arcPoint(pull: Double, cardAngle: Double, wobble: Double) -> PopUpVec3 {
        let t = PopUpCardMath.clamp(pull, 0, 1)
        let rise = PopUpCardGeometry.vFoldAngle(cardAngle: cardAngle)
        let span = PopUpCardMath.pi * 0.72
        let a = -span * 0.5 + span * t
        let radius = 46.0
        let x = 28 + PopUpCardMath.sin(a) * radius * 0.15
        let y = 176 + PopUpCardMath.cos(a) * 8
        let z = 18 + PopUpCardMath.sin(rise) * (36 + PopUpCardMath.sin(a + PopUpCardMath.halfPi) * 10) + wobble * 6
        return PopUpVec3(x, y, max(z, 0))
    }

    public static func snowParticles(seed: UInt64, time: Double, amount: Double) -> [PopUpSnowParticle] {
        let count = Int((Double(PopUpCardTuning.snowMax) * PopUpCardMath.clamp01(amount)).rounded(.down))
        var rng = SeededRandom(seed: seed ^ PopUpCardTuning.snowSalt)
        var flakes: [PopUpSnowParticle] = []
        flakes.reserveCapacity(count)
        let volume = snowVolume
        for _ in 0..<count {
            let x0 = rng.uniform(volume.minX...volume.maxX)
            let y0 = rng.uniform(volume.minY...volume.maxY)
            let z0 = rng.uniform(volume.minZ...volume.maxZ)
            let drift = rng.uniform(-1...1)
            let size = rng.uniform(0.7...1.8)
            let fall = PopUpCardTuning.snowFall * (0.65 + size * 0.25)
            let span = volume.maxZ - volume.minZ
            var z = z0 - fall * time
            let cycle = span + 4
            z = volume.minZ + positiveMod(z - volume.minZ, cycle)
            if z > volume.maxZ { z = volume.maxZ }
            var x = x0 + PopUpCardMath.sin(time * 0.7 + drift * 3) * PopUpCardTuning.snowDrift * drift
            var y = y0 + PopUpCardMath.cos(time * 0.5 + drift) * 2.2
            x = min(max(x, volume.minX), volume.maxX)
            y = min(max(y, volume.minY), volume.maxY)
            flakes.append(PopUpSnowParticle(x: x, y: y, z: z, drift: drift, size: size))
        }
        return flakes
    }

    /// Snow stays inside the open card: above the pages, between the covers' reach.
    public static var snowVolume: (minX: Double, maxX: Double, minY: Double, maxY: Double, minZ: Double, maxZ: Double) {
        (
            minX: 4,
            maxX: PopUpCardTuning.pageWidth - 6,
            minY: 16,
            maxY: PopUpCardTuning.pageHeight - 12,
            minZ: 2,
            maxZ: 108
        )
    }

    public static func snowInside(_ flake: PopUpSnowParticle) -> Bool {
        let v = snowVolume
        return flake.x >= v.minX - 1e-9 && flake.x <= v.maxX + 1e-9
            && flake.y >= v.minY - 1e-9 && flake.y <= v.maxY + 1e-9
            && flake.z >= v.minZ - 1e-9 && flake.z <= v.maxZ + 1e-9
    }

    private static func positiveMod(_ value: Double, _ modulus: Double) -> Double {
        guard modulus > 0 else { return 0 }
        let r = value - (value / modulus).rounded(.down) * modulus
        return r < 0 ? r + modulus : r
    }
}

/// Scripted reel for the canvas port and the golden trace. Times are seconds.
public enum PopUpCardReel {
    public static let dt = 1.0 / 60.0
    public static let duration = 8.4

    public static func model(at time: Double, preset: PopUpCardPreset = .villageNight) -> PopUpCardModel {
        var model = PopUpCardModel(configuration: .preset(preset))
        let t = max(time, 0)
        if t < 0.55 { return model }
        model.open()
        var clock = 0.55
        while clock + dt <= t + 1e-9 {
            _ = model.step(dt)
            clock += dt
            if clock > 5.15 && clock < 5.15 + dt {
                model.setPull(0.62)
            }
            if clock > 6.05 && clock < 6.05 + dt {
                model.releasePull()
            }
        }
        let remain = t - clock
        if remain > 1e-6 { _ = model.step(remain) }
        if t > 5.15 && t < 6.05 { model.setPull(0.62) }
        return model
    }
}
