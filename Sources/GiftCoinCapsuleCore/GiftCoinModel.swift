import Foundation

public enum GiftCoinPhase: Int, Equatable, Sendable {
    case filling = 0
    case sealing
    case revealing
    case gifted

    public var name: String {
        switch self {
        case .filling: "filling"
        case .sealing: "sealing"
        case .revealing: "revealing"
        case .gifted: "gifted"
        }
    }
}

public enum GiftCoinEvent: Equatable, Sendable {
    /// A coin took its slot. The view ticks a haptic.
    case landed(Int)
    /// The end caps finished shutting. The view ticks a second haptic.
    case sealed
    /// The card is fully on screen. `onGift` has already fired, when the seal was asked for.
    case gifted
}

/// The capsule. Coins fall, bounce, spin and stack. Gift twists the caps shut, then the glass turns into a card.
///
/// The integrator is fixed-step and the drop jitter comes from `SeededRandom.uniform`, so a seed replays on every platform.
/// Reduce Motion seats each coin in its slot, and crossfades the seal and the card with no twist, flip or confetti.
public struct GiftCoinModel: Equatable, Sendable {
    public private(set) var phase: GiftCoinPhase
    public private(set) var reduceMotion: Bool
    public private(set) var elapsed: Double
    public private(set) var seal: Double
    public private(set) var flip: Double
    public private(set) var landedTotal: Int
    public private(set) var shownTotal: Double
    public private(set) var recipient: String
    public private(set) var unlockDate: Date

    private var bodies: [GiftBody]
    private var bits: [GiftBit]
    private var rng: SeededRandom
    private let seed: UInt64
    private var sealSpring: WhimsySpring
    private var totalSpring: WhimsySpring
    private var sealElapsed: Double
    private var flipElapsed: Double
    private var didSeal: Bool
    private var didGift: Bool
    private var confettiSpawned: Bool

    public init(
        coins: [Coin] = [],
        unlockDate: Date = GiftCoinTuning.demoUnlockDate,
        recipient: String = GiftCoinTuning.recipient,
        seed: UInt64 = GiftCoinTuning.defaultSeed,
        reduceMotion: Bool = false
    ) {
        phase = .filling
        self.reduceMotion = reduceMotion
        elapsed = 0
        seal = 0
        flip = 0
        landedTotal = 0
        shownTotal = 0
        self.recipient = recipient.isEmpty ? GiftCoinTuning.recipient : recipient
        self.unlockDate = unlockDate
        bodies = []
        bits = []
        self.seed = seed
        rng = SeededRandom(seed: seed)
        sealSpring = WhimsySpring(
            value: 0,
            velocity: 0,
            stiffness: GiftCoinTuning.sealStiffness,
            dampingRatio: GiftCoinTuning.sealDamping
        )
        totalSpring = WhimsySpring(
            value: 0,
            velocity: 0,
            stiffness: GiftCoinTuning.totalStiffness,
            dampingRatio: GiftCoinTuning.totalDamping
        )
        sealElapsed = 0
        flipElapsed = 0
        didSeal = false
        didGift = false
        confettiSpawned = false
        for coin in coins {
            _ = addCoin(coin)
        }
    }

    public var coins: [Coin] {
        bodies.map { Coin(id: $0.id, face: CoinFace(rawValue: $0.face) ?? .crest, value: $0.value) }
    }

    public var settledCount: Int { bodies.filter(\.settled).count }

    public var allTotal: Int { bodies.reduce(0) { $0 + $1.value } }

    public var canAdd: Bool { phase == .filling && bodies.count < GiftCoinTuning.maxCoins }

    public var canGift: Bool { phase == .filling && !bodies.isEmpty }

    public var pose: GiftPose { GiftCoinMath.pose(seal: seal, flip: flip, reduceMotion: reduceMotion) }

    public var ribbon: Double {
        if reduceMotion || pose.cardOpacity < 0.5 { return 0 }
        return GiftCoinMath.sin(elapsed * GiftCoinTuning.ribbonOmega)
    }

    public var draws: [GiftCoinDraw] {
        bodies.map { $0.draw }.sorted { lhs, rhs in
            if lhs.y == rhs.y { return lhs.id < rhs.id }
            return lhs.y > rhs.y
        }
    }

    public var confetti: [GiftConfettiDraw] {
        bits.filter { $0.life > 0 }.map { $0.draw }
    }

    public var unlockText: String { GiftCoinTuning.unlockText(unlockDate) }

    public var readoutAmount: Int {
        if phase == .revealing || phase == .gifted { return allTotal }
        if reduceMotion { return landedTotal }
        return max(0, Int(shownTotal.rounded()))
    }

    public var readout: String { GiftCoinTuning.money(readoutAmount) }

    public var accessibilityLabel: String { GiftCoinTuning.accessibilityLabel }

    public var accessibilityValue: String {
        let when = unlockText
        switch phase {
        case .filling:
            if bodies.isEmpty { return "Empty. Unlocks \(when)." }
            return "\(GiftCoinTuning.money(landedTotal)) inside, \(settledCount) of \(bodies.count) coins. Unlocks \(when)."
        case .sealing:
            return "Sealing \(GiftCoinTuning.money(landedTotal)). Unlocks \(when)."
        case .revealing, .gifted:
            return "Gift card, \(GiftCoinTuning.money(allTotal)) for \(recipient), unlocks \(when)."
        }
    }

    public var needsClock: Bool {
        if bodies.contains(where: { !$0.settled }) { return true }
        if phase == .sealing || phase == .revealing { return true }
        if bits.contains(where: { $0.life > 0 }) { return true }
        if !reduceMotion && !totalSpring.isSettled(at: Double(landedTotal), tolerance: 0.02) { return true }
        return false
    }

    /// Append coins whose ids are new. Duplicates, a full capsule, and anything after Gift are ignored.
    @discardableResult
    public mutating func setCoins(_ incoming: [Coin]) -> [GiftCoinEvent] {
        var events: [GiftCoinEvent] = []
        for coin in incoming {
            events.append(contentsOf: addCoin(coin))
        }
        return events
    }

    /// Drop one coin. Reduce Motion seats it immediately and reports ``GiftCoinEvent/landed``.
    @discardableResult
    public mutating func addCoin(_ coin: Coin) -> [GiftCoinEvent] {
        guard canAdd else { return [] }
        guard !bodies.contains(where: { $0.id == coin.id }) else { return [] }
        var body = roll(coin)
        if reduceMotion {
            seat(&body, slot: bodies.filter(\.settled).count)
            bodies.append(body)
            return noteLanded(body)
        }
        bodies.append(body)
        return []
    }

    /// Start the seal. Empty capsules and a second tap do nothing.
    /// Coins still in the air keep falling until the caps settle, then they take their slots.
    @discardableResult
    public mutating func gift() -> [GiftCoinEvent] {
        guard canGift else { return [] }
        phase = .sealing
        sealElapsed = 0
        if reduceMotion {
            let landed = snapFlying()
            seal = 0
            sealSpring.snap(to: 0)
            return landed
        }
        return []
    }

    public mutating func setRecipient(_ name: String) {
        recipient = name.isEmpty ? GiftCoinTuning.recipient : name
    }

    public mutating func setUnlockDate(_ date: Date) {
        unlockDate = date
    }

    /// Seats anything still falling, clears the burst, and finishes the seal and the card as crossfades.
    @discardableResult
    public mutating func setReduceMotion(_ on: Bool) -> [GiftCoinEvent] {
        guard on != reduceMotion else { return [] }
        reduceMotion = on
        if !on { return [] }
        let landed = snapFlying()
        bits.removeAll()
        confettiSpawned = true
        totalSpring.snap(to: Double(landedTotal))
        shownTotal = Double(landedTotal)
        sealSpring.snap(to: min(max(seal, 0), 1))
        seal = sealSpring.value
        if phase == .gifted {
            flip = 1
            seal = 1
        }
        return landed
    }

    /// Advances the drop, the seal and the flip by `dt` seconds.
    /// A stalled frame is clamped to ``GiftCoinTuning/maxFrame``. Non-positive and non-finite deltas are ignored.
    @discardableResult
    public mutating func step(_ dt: Double) -> [GiftCoinEvent] {
        guard dt.isFinite, dt > 0 else { return [] }
        let frame = min(dt, GiftCoinTuning.maxFrame)
        elapsed += frame
        if reduceMotion { return reduceStep(frame) }
        var events: [GiftCoinEvent] = []
        var remaining = frame
        while remaining > 1e-12 {
            let h = min(remaining, GiftCoinTuning.substep)
            events.append(contentsOf: substep(h))
            remaining -= h
        }
        totalSpring.step(toward: Double(landedTotal), dt: frame)
        shownTotal = totalSpring.value
        if phase == .sealing {
            sealSpring.step(toward: 1, dt: frame)
            seal = sealSpring.value
            if !didSeal && sealSpring.isSettled(at: 1, tolerance: 0.02) && seal > 0.98 {
                didSeal = true
                events.append(contentsOf: snapFlying())
                phase = .revealing
                flipElapsed = 0
                flip = 0
                events.append(.sealed)
            }
        }
        if phase == .revealing {
            flipElapsed += frame
            flip = GiftCoinMath.clamp01(flipElapsed / GiftCoinTuning.flipDuration)
            if !confettiSpawned && flip >= GiftCoinTuning.revealSpawn {
                spawnConfetti()
            }
            if !didGift && flip >= 1 {
                didGift = true
                phase = .gifted
                events.append(.gifted)
            }
        }
        return events
    }

    public func hit(_ point: Vec2) -> GiftCoinHit {
        if GiftCoinTuning.addButton.contains(point) { return .add }
        if GiftCoinTuning.giftButton.contains(point) { return .gift }
        return .none
    }

    private mutating func reduceStep(_ frame: Double) -> [GiftCoinEvent] {
        var events: [GiftCoinEvent] = []
        shownTotal = Double(landedTotal)
        totalSpring.snap(to: shownTotal)
        if phase == .sealing {
            sealElapsed += frame
            let t = GiftCoinMath.clamp01(sealElapsed / GiftCoinTuning.crossfadeDuration)
            seal = t
            sealSpring.snap(to: t)
            if !didSeal && sealElapsed >= GiftCoinTuning.crossfadeDuration {
                didSeal = true
                seal = 1
                phase = .revealing
                flipElapsed = 0
                flip = 0
                events.append(.sealed)
            }
        } else if phase == .revealing {
            flipElapsed += frame
            flip = GiftCoinMath.clamp01(flipElapsed / GiftCoinTuning.crossfadeDuration)
            if !didGift && flipElapsed >= GiftCoinTuning.crossfadeDuration {
                didGift = true
                flip = 1
                phase = .gifted
                events.append(.gifted)
            }
        }
        return events
    }

    private mutating func substep(_ h: Double) -> [GiftCoinEvent] {
        for index in bodies.indices where !bodies[index].settled {
            var coin = bodies[index]
            coin.vy += GiftCoinTuning.gravity * h
            coin.vy = capSpeed(coin.vy)
            coin.vx = capSpeed(coin.vx)
            coin.x += coin.vx * h
            coin.y += coin.vy * h
            coin.rotation += coin.omega * h
            coin.tumble += coin.tumbleV * h
            coin.age += h
            contain(&coin)
            bodies[index] = coin
        }
        collideFlying()
        var events: [GiftCoinEvent] = []
        for index in bodies.indices where !bodies[index].settled {
            if shouldSettle(bodies[index]) {
                events.append(contentsOf: seatAt(index))
            }
        }
        for index in bodies.indices where bodies[index].settled && bodies[index].tumble != 0 {
            bodies[index].tumble *= max(0, 1 - 10 * h)
            if abs(bodies[index].tumble) < 0.002 { bodies[index].tumble = 0 }
        }
        if confettiSpawned {
            for index in bits.indices where bits[index].life > 0 {
                bits[index].vy += GiftCoinTuning.confettiGravity * h
                bits[index].x += bits[index].vx * h
                bits[index].y += bits[index].vy * h
                bits[index].rotation += bits[index].omega * h
                bits[index].life -= h
                if bits[index].life < 0 { bits[index].life = 0 }
            }
        }
        return events
    }

    private func capSpeed(_ v: Double) -> Double {
        GiftCoinMath.clamp(v, -GiftCoinTuning.speedCap, GiftCoinTuning.speedCap)
    }

    private func contain(_ coin: inout GiftBody) {
        if coin.x < GiftCoinTuning.innerLeft {
            coin.x = GiftCoinTuning.innerLeft
            if coin.vx < 0 { coin.vx = -coin.vx * GiftCoinTuning.wallRestitution }
        } else if coin.x > GiftCoinTuning.innerRight {
            coin.x = GiftCoinTuning.innerRight
            if coin.vx > 0 { coin.vx = -coin.vx * GiftCoinTuning.wallRestitution }
        }
        if let top = topSettled() {
            resolve(coin: &coin, against: top)
        }
        if coin.y > GiftCoinTuning.floorY {
            coin.y = GiftCoinTuning.floorY
            if coin.vy > 0 {
                coin.vy = -coin.vy * GiftCoinTuning.floorRestitution
                coin.vx *= (1 - GiftCoinTuning.friction)
                coin.omega *= (1 - GiftCoinTuning.friction)
            }
        }
    }

    /// Equal-mass push between two coins that are both still falling.
    private mutating func collideFlying() {
        let count = bodies.count
        guard count >= 2 else { return }
        var i = 0
        while i < count {
            var j = i + 1
            while j < count {
                if !bodies[i].settled && !bodies[j].settled {
                    var a = bodies[i]
                    var b = bodies[j]
                    separate(&a, &b)
                    bodies[i] = a
                    bodies[j] = b
                }
                j += 1
            }
            i += 1
        }
    }

    private func separate(_ a: inout GiftBody, _ b: inout GiftBody) {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let dist2 = dx * dx + dy * dy
        let minDist = GiftCoinTuning.coinRadius * 2
        guard dist2 < minDist * minDist, dist2 > 1e-8 else { return }
        let dist = dist2.squareRoot()
        let nx = dx / dist
        let ny = dy / dist
        let overlap = (minDist - dist) * 0.5
        a.x -= nx * overlap
        a.y -= ny * overlap
        b.x += nx * overlap
        b.y += ny * overlap
        let vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
        guard vn < 0 else { return }
        let impulse = -(1 + GiftCoinTuning.coinRestitution) * vn * 0.5
        a.vx -= impulse * nx
        a.vy -= impulse * ny
        b.vx += impulse * nx
        b.vy += impulse * ny
    }

    /// `top` is immovable. The normal points from the seated coin toward the falling one.
    private func resolve(coin: inout GiftBody, against top: GiftBody) {
        let dx = coin.x - top.x
        let dy = coin.y - top.y
        let dist2 = dx * dx + dy * dy
        let minDist = GiftCoinTuning.coinRadius * 2
        guard dist2 < minDist * minDist, dist2 > 1e-8 else { return }
        let dist = dist2.squareRoot()
        let nx = dx / dist
        let ny = dy / dist
        let overlap = minDist - dist
        coin.x += nx * overlap
        coin.y += ny * overlap
        let vn = coin.vx * nx + coin.vy * ny
        guard vn < 0 else { return }
        let delta = -(1 + GiftCoinTuning.coinRestitution) * vn
        coin.vx += delta * nx
        coin.vy += delta * ny
        let tx = -ny
        let ty = nx
        let vt = coin.vx * tx + coin.vy * ty
        coin.vx -= vt * GiftCoinTuning.friction * tx
        coin.vy -= vt * GiftCoinTuning.friction * ty
    }

    private func shouldSettle(_ coin: GiftBody) -> Bool {
        if coin.age >= GiftCoinTuning.maxFlight { return true }
        let speed = GiftCoinMath.hypot(coin.vx, coin.vy)
        guard speed < GiftCoinTuning.settleSpeed else { return false }
        if coin.y >= GiftCoinTuning.floorY - 0.8 { return true }
        if let top = topSettled() {
            let dx = coin.x - top.x
            let dy = coin.y - top.y
            let dist = GiftCoinMath.hypot(dx, dy)
            if dist < GiftCoinTuning.coinRadius * 2 + 1.5 && coin.y < top.y - 8 { return true }
        }
        return false
    }

    private func topSettled() -> GiftBody? {
        bodies.filter(\.settled).max { $0.slot < $1.slot }
    }

    private mutating func seatAt(_ index: Int) -> [GiftCoinEvent] {
        let slot = bodies.filter(\.settled).count
        seat(&bodies[index], slot: slot)
        return noteLanded(bodies[index])
    }

    private mutating func snapFlying() -> [GiftCoinEvent] {
        var events: [GiftCoinEvent] = []
        for index in bodies.indices where !bodies[index].settled {
            events.append(contentsOf: seatAt(index))
        }
        return events
    }

    private func seat(_ coin: inout GiftBody, slot: Int) {
        coin.settled = true
        coin.slot = slot
        coin.x = GiftCoinTuning.capsuleCenter.x
        coin.y = GiftCoinTuning.floorY - Double(slot) * GiftCoinTuning.stackPitch
        coin.vx = 0
        coin.vy = 0
        coin.omega = 0
        coin.tumbleV = 0
        if reduceMotion {
            coin.rotation = 0
            coin.tumble = 0
        }
    }

    private mutating func noteLanded(_ coin: GiftBody) -> [GiftCoinEvent] {
        landedTotal += coin.value
        if reduceMotion {
            totalSpring.snap(to: Double(landedTotal))
            shownTotal = Double(landedTotal)
        } else {
            totalSpring.velocity += GiftCoinTuning.totalKick
        }
        return [.landed(coin.id)]
    }

    /// Six uniform draws, in this order: x jitter, vx, spin, tumble speed, rotation, tumble.
    private mutating func roll(_ coin: Coin) -> GiftBody {
        let face = min(max(coin.face.rawValue, 0), CoinFace.numeral.rawValue)
        let jitter = rng.uniform(-10...10)
        let vx = rng.uniform(-36...36)
        let omega = rng.uniform(-7...7)
        let tumbleV = rng.uniform(-5.5...5.5)
        let rotation = rng.uniform(-0.4...0.4)
        let tumble = rng.uniform(-0.6...0.6)
        return GiftBody(
            id: coin.id,
            face: face,
            value: GiftCoinTuning.clampValue(coin.value),
            x: GiftCoinTuning.capsuleCenter.x + jitter,
            y: GiftCoinTuning.spawnY,
            vx: vx,
            vy: GiftCoinTuning.initialDrop,
            rotation: rotation,
            omega: omega,
            tumble: tumble,
            tumbleV: tumbleV,
            settled: false,
            slot: -1,
            age: 0
        )
    }

    private mutating func spawnConfetti() {
        guard !confettiSpawned else { return }
        confettiSpawned = true
        guard !reduceMotion else { return }
        var burst = SeededRandom(seed: seed &+ GiftCoinTuning.confettiSalt)
        bits.removeAll(keepingCapacity: true)
        for _ in 0..<GiftCoinTuning.confettiCount {
            bits.append(GiftBit(
                x: GiftCoinTuning.cardCenter.x + burst.uniform(-36...36),
                y: GiftCoinTuning.cardCenter.y + burst.uniform(-16...16),
                vx: burst.uniform(-240...240),
                vy: burst.uniform(-520 ... -60),
                rotation: burst.uniform(0...GiftCoinMath.twoPi),
                omega: burst.uniform(-9...9),
                life: GiftCoinTuning.confettiLife,
                width: burst.uniform(4...10),
                height: burst.uniform(6...14),
                hue: burst.uniform(0...3.999)
            ))
        }
    }
}

public enum GiftCoinHit: Equatable, Sendable {
    case none
    case add
    case gift
}

struct GiftBody: Equatable, Sendable {
    var id: Int
    var face: Int
    var value: Int
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var rotation: Double
    var omega: Double
    var tumble: Double
    var tumbleV: Double
    var settled: Bool
    var slot: Int
    var age: Double

    var draw: GiftCoinDraw {
        GiftCoinDraw(
            id: id,
            x: x,
            y: y,
            vx: vx,
            vy: vy,
            rotation: rotation,
            foreshorten: GiftCoinMath.foreshorten(tumble),
            face: face,
            value: value,
            settled: settled,
            slot: slot
        )
    }
}

struct GiftBit: Equatable, Sendable {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var rotation: Double
    var omega: Double
    var life: Double
    var width: Double
    var height: Double
    var hue: Double

    var draw: GiftConfettiDraw {
        GiftConfettiDraw(x: x, y: y, rotation: rotation, life: life, width: width, height: height, hue: hue)
    }
}

/// One scripted change in the reel the canvas port plays.
public enum GiftCoinCue: Equatable, Sendable {
    case add(Int)
    case gift
}

/// A named frame of the reel, shared with the contact sheet.
public struct GiftCoinStill: Equatable, Sendable {
    public var name: String
    public var frame: Int

    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}

/// Empty glass, a falling coin, a stack, the caps shutting, the card, then Reduce Motion.
/// `dt` is 1/60 s so both ports share a frame.
public enum GiftCoinReel {
    public static let dt = 1.0 / 60.0
    public static let seed = GiftCoinTuning.defaultSeed
    public static let motionFrames = 520
    public static let reduceCueAdd = 8
    public static let reduceCueGift = 28
    public static let reduceSpan = 100

    public static let cues: [(frame: Int, cue: GiftCoinCue)] = [
        (24, .add(0)),
        (100, .add(1)),
        (176, .add(2)),
        (252, .add(3)),
        (340, .gift),
    ]

    public static let stills: [GiftCoinStill] = [
        GiftCoinStill(name: "Empty capsule", frame: 8),
        GiftCoinStill(name: "First coin falling", frame: 40),
        GiftCoinStill(name: "Stacked coins", frame: 334),
        GiftCoinStill(name: "Sealing", frame: 348),
        GiftCoinStill(name: "Gift card reveal", frame: 450),
        GiftCoinStill(name: "Reduce Motion", frame: 590),
    ]

    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { motionFrames + reduceSpan }
    public static var duration: Double { Double(totalFrames) * dt }

    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> GiftCoinModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> GiftCoinModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    private static func motionModel(steps: Int) -> GiftCoinModel {
        var model = GiftCoinModel(seed: seed, reduceMotion: false)
        for frame in 0..<max(0, steps) {
            for entry in cues where entry.frame == frame {
                apply(entry.cue, to: &model)
            }
            _ = model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> GiftCoinModel {
        var model = GiftCoinModel(seed: seed, reduceMotion: true)
        for frame in 0..<max(0, local) {
            if frame == reduceCueAdd {
                _ = model.addCoin(GiftCoinCatalog.coin(index: 0))
                _ = model.addCoin(GiftCoinCatalog.coin(index: 1))
            }
            if frame == reduceCueGift { _ = model.gift() }
            _ = model.step(dt)
        }
        return model
    }

    private static func apply(_ cue: GiftCoinCue, to model: inout GiftCoinModel) {
        switch cue {
        case .add(let index):
            _ = model.addCoin(GiftCoinCatalog.coin(index: index))
        case .gift:
            _ = model.gift()
        }
    }
}
