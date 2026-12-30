import Foundation

/// Live pillar stage. Time, ripples and damped look parameters live here so the
/// SwiftUI view and the canvas port can step the same model.
public struct LiquidPillarsModel: Equatable, Sendable {
    public private(set) var config: LiquidPillarsConfiguration
    public private(set) var field: RippleField
    public private(set) var elapsed: Double
    public private(set) var reduceMotion: Bool
    public var speed: DampedValue
    public var viscosity: DampedValue
    public var specular: DampedValue
    public var iridescence: DampedValue
    public var rippleStrength: DampedValue

    public init(config: LiquidPillarsConfiguration = .default, reduceMotion: Bool = false) {
        let cfg = config.clamped()
        self.config = cfg
        field = RippleField()
        elapsed = 0
        self.reduceMotion = reduceMotion
        speed = DampedValue(value: cfg.waveSpeed, target: cfg.waveSpeed, viscosity: cfg.viscosity)
        viscosity = DampedValue(value: cfg.viscosity, target: cfg.viscosity, viscosity: cfg.viscosity)
        specular = DampedValue(value: cfg.specularSharpness, target: cfg.specularSharpness, viscosity: cfg.viscosity)
        iridescence = DampedValue(value: cfg.iridescence, target: cfg.iridescence, viscosity: cfg.viscosity)
        rippleStrength = DampedValue(value: cfg.rippleStrength, target: cfg.rippleStrength, viscosity: cfg.viscosity)
    }

    public var displayedConfig: LiquidPillarsConfiguration {
        var cfg = config
        cfg.waveSpeed = speed.value
        cfg.viscosity = viscosity.value
        cfg.specularSharpness = specular.value
        cfg.iridescence = iridescence.value
        cfg.rippleStrength = rippleStrength.value
        return cfg.clamped()
    }

    /// Ripple birth, sampling, and pruning share this clock.
    public var fieldTime: Double { field.time }

    public var needsClock: Bool {
        if reduceMotion && config.reducedMotion == .still && field.ripples.isEmpty {
            return !speed.isSettled()
                || !viscosity.isSettled()
                || !specular.isSettled()
                || !iridescence.isSettled()
                || !rippleStrength.isSettled()
        }
        return true
    }

    public mutating func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        retireStillRipplesIfNeeded()
    }

    public mutating func apply(_ next: LiquidPillarsConfiguration) {
        let cfg = next.clamped()
        config = cfg
        retireStillRipplesIfNeeded()
        speed.setTarget(cfg.waveSpeed)
        viscosity.setTarget(cfg.viscosity)
        specular.setTarget(cfg.specularSharpness)
        iridescence.setTarget(cfg.iridescence)
        rippleStrength.setTarget(cfg.rippleStrength)
        speed.viscosity = cfg.viscosity
        viscosity.viscosity = cfg.viscosity
        specular.viscosity = cfg.viscosity
        iridescence.viscosity = cfg.viscosity
        rippleStrength.viscosity = cfg.viscosity
    }

    public mutating func injectRipple(x: Double, y: Double, amplitude: Double = LiquidPillarsTuning.rippleImpulse) {
        if reduceMotion && config.reducedMotion == .still { return }
        field.inject(x: x, y: y, amplitude: amplitude, at: field.time)
    }

    public mutating func sendRipple(in size: Vec2 = Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight)) {
        let frames = pillarFrames(in: size, config: config)
        guard let first = frames.first else { return }
        injectRipple(x: first.midX, y: first.midY)
    }

    @discardableResult
    public mutating func step(_ dt: Double) -> Bool {
        guard dt.isFinite, dt > 0 else { return false }
        let h = min(dt, LiquidPillarsTuning.maxFrame)
        elapsed += h
        speed.step(dt: h)
        viscosity.step(dt: h)
        specular.step(dt: h)
        iridescence.step(dt: h)
        rippleStrength.step(dt: h)
        if reduceMotion && config.reducedMotion == .still {
            field = RippleField(time: field.time)
        } else {
            let clock = reduceMotion ? h * LiquidPillarsTuning.breatheScale : h
            field.step(dt: clock, viscosity: viscosity.value)
        }
        return true
    }

    private mutating func retireStillRipplesIfNeeded() {
        if reduceMotion && config.reducedMotion == .still {
            field = RippleField(time: field.time)
        }
    }

    public func sample(x: Double, y: Double) -> LiquidFieldSample {
        LiquidPillarsMath.sampleField(
            x: x,
            y: y,
            time: fieldTime,
            ripples: field.ripples,
            config: displayedConfig
        )
    }

    public mutating func randomize(seed: UInt64) {
        var rng = SeededRandom(seed: seed)
        let palettes = LiquidPillarsPalette.allCases
        let profiles = LiquidPillarsApertureProfile.allCases
        let corners = LiquidPillarsCornerStyle.allCases
        let tones = LiquidPillarsBackgroundTone.allCases
        var next = config
        next.palette = palettes[Int(rng.uniform(0...Double(palettes.count - 1)).rounded(.down)) % palettes.count]
        next.apertureProfile = profiles[Int(rng.uniform(0...Double(profiles.count - 1)).rounded(.down)) % profiles.count]
        next.cornerStyle = corners[Int(rng.uniform(0...Double(corners.count - 1)).rounded(.down)) % corners.count]
        next.backgroundTone = tones[Int(rng.uniform(0...Double(tones.count - 1)).rounded(.down)) % tones.count]
        next.pillarCount = LiquidPillarsTuning.minPillars + Int(rng.uniform(0...Double(LiquidPillarsTuning.maxPillars - LiquidPillarsTuning.minPillars)).rounded(.down))
        next.pillarSpacing = rng.uniform(LiquidPillarsTuning.minSpacing...LiquidPillarsTuning.maxSpacing)
        next.waveSpeed = rng.uniform(LiquidPillarsTuning.minWaveSpeed...LiquidPillarsTuning.maxWaveSpeed)
        next.viscosity = rng.uniform(LiquidPillarsTuning.minViscosity...LiquidPillarsTuning.maxViscosity)
        next.specularSharpness = rng.uniform(LiquidPillarsTuning.minSpecular...LiquidPillarsTuning.maxSpecular)
        next.iridescence = rng.uniform(LiquidPillarsTuning.minIridescence...LiquidPillarsTuning.maxIridescence)
        next.rippleStrength = rng.uniform(LiquidPillarsTuning.minRippleStrength...LiquidPillarsTuning.maxRippleStrength)
        apply(next)
    }

    public mutating func reset() {
        apply(.default)
        field = RippleField()
        elapsed = 0
        speed.snap(to: LiquidPillarsTuning.defaultWaveSpeed)
        viscosity.snap(to: LiquidPillarsTuning.defaultViscosity)
        specular.snap(to: LiquidPillarsTuning.defaultSpecular)
        iridescence.snap(to: LiquidPillarsTuning.defaultIridescence)
        rippleStrength.snap(to: LiquidPillarsTuning.defaultRippleStrength)
    }
}
