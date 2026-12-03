import Foundation

/// What the hero did, for the view (a selection tick) and the tests.
public enum HatchlingEvent: Equatable, Sendable {
    /// The target theme changed. The string is the theme name VoiceOver announces.
    case selected(String)
    /// The wipe reached the new theme.
    case settled
}

/// The theme morph: a wipe, a sliding word, a squash-and-stretch bounce, and
/// parallax on the shell shards. Deterministic for a seed. Reduce Motion
/// crossfades, and it does not bounce or parallax.
public struct HatchlingModel: Equatable, Sendable {
    public private(set) var themes: [HatchTheme]
    public private(set) var fromIndex: Int
    public private(set) var toIndex: Int
    public private(set) var wipe: Double
    public private(set) var elapsed: Double
    public private(set) var reduceMotion: Bool
    public let seed: UInt64

    private var squash: WhimsySpring
    private var tiltX: WhimsySpring
    private var tiltY: WhimsySpring
    private var dragX: Double
    private var dragY: Double
    private var blinkPhase: Double
    private var pieces: [HatchPiece]

    public init(
        themes: [HatchTheme] = .samples,
        selection: Int = 0,
        seed: UInt64 = HatchlingTuning.defaultSeed,
        reduceMotion: Bool = false
    ) {
        let themes = themes.isEmpty ? [] : themes
        self.themes = themes
        let index = Self.clamp(selection, count: themes.count)
        self.fromIndex = index
        self.toIndex = index
        self.wipe = 1
        self.elapsed = 0
        self.reduceMotion = reduceMotion
        self.seed = seed
        self.squash = WhimsySpring(value: 0, stiffness: HatchlingTuning.squashStiffness, dampingRatio: HatchlingTuning.squashDamping)
        self.tiltX = WhimsySpring(value: 0, stiffness: HatchlingTuning.tiltStiffness, dampingRatio: HatchlingTuning.tiltDamping)
        self.tiltY = WhimsySpring(value: 0, stiffness: HatchlingTuning.tiltStiffness, dampingRatio: HatchlingTuning.tiltDamping)
        self.dragX = 0
        self.dragY = 0
        let ring = HatchPiece.ring(seed: seed)
        self.blinkPhase = ring.phase
        self.pieces = ring.pieces
    }

    public var selection: Int { toIndex }

    public var theme: HatchTheme { theme(at: toIndex) }

    public var accessibilityLabel: String { HatchlingTuning.accessibilityLabel }

    public var accessibilityValue: String {
        guard !themes.isEmpty else { return HatchlingTuning.emptyValue }
        return "\(themes[toIndex].name), \(toIndex + 1) of \(themes.count)"
    }

    public var needsClock: Bool {
        if reduceMotion { return wipe < 1 }
        return true
    }

    public mutating func setThemes(_ themes: [HatchTheme]) {
        self.themes = themes
        fromIndex = Self.clamp(fromIndex, count: themes.count)
        toIndex = Self.clamp(toIndex, count: themes.count)
    }

    public mutating func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if on {
            squash.snap(to: 0)
            tiltX.snap(to: 0)
            tiltY.snap(to: 0)
            dragX = 0
            dragY = 0
        }
    }

    /// Points the hero at `index`. A repeat of the current target does nothing.
    /// The squash spring takes a kick unless Reduce Motion is on.
    @discardableResult
    public mutating func select(_ index: Int) -> [HatchlingEvent] {
        guard !themes.isEmpty else { return [] }
        let next = Self.clamp(index, count: themes.count)
        if next == toIndex { return [] }
        fromIndex = toIndex
        toIndex = next
        wipe = 0
        if !reduceMotion {
            squash.velocity = HatchlingTuning.squashKick
        } else {
            squash.snap(to: 0)
        }
        return [.selected(themes[next].name)]
    }

    /// One step for VoiceOver. Positive moves toward the next theme. The ends clamp.
    @discardableResult
    public mutating func adjust(by direction: Int) -> [HatchlingEvent] {
        select(toIndex + direction)
    }

    /// A drag on the hero, in scene points. `nil` lets the tilt spring home.
    /// Reduce Motion ignores it.
    public mutating func setDrag(_ translation: Vec2?) {
        guard !reduceMotion else {
            dragX = 0
            dragY = 0
            return
        }
        if let translation {
            dragX = HatchlingMath.clamp(translation.x, -HatchlingTuning.tiltLimit, HatchlingTuning.tiltLimit)
            dragY = HatchlingMath.clamp(translation.y, -HatchlingTuning.tiltLimit, HatchlingTuning.tiltLimit)
        } else {
            dragX = 0
            dragY = 0
        }
    }

    public func tabIndex(at point: Vec2) -> Int? {
        guard !themes.isEmpty else { return nil }
        for index in themes.indices {
            let rect = HatchlingTuning.tabRect(index: index, count: themes.count)
            if rect.contains(point, slop: HatchlingTuning.tabHitSlop) { return index }
        }
        return nil
    }

    @discardableResult
    public mutating func step(_ dt: Double) -> [HatchlingEvent] {
        guard dt.isFinite, dt > 0 else { return [] }
        let frame = min(dt, HatchlingTuning.maxFrame)
        elapsed += frame
        if reduceMotion {
            squash.snap(to: 0)
            tiltX.snap(to: 0)
            tiltY.snap(to: 0)
        } else {
            squash.step(toward: 0, dt: frame)
            tiltX.step(toward: dragX, dt: frame)
            tiltY.step(toward: dragY, dt: frame)
        }
        guard wipe < 1 else { return [] }
        let next = min(1, wipe + frame / HatchlingTuning.wipeDuration)
        let arrived = next >= 1
        wipe = next
        if arrived {
            fromIndex = toIndex
            return [.settled]
        }
        return []
    }

    public var frame: HatchlingFrame {
        let from = theme(at: fromIndex)
        let to = theme(at: toIndex)
        let t = HatchlingMath.clamp01(wipe)
        let mix = HatchlingMath.oklabLerp(from.background, to.background, t)
        let accent = HatchlingMath.oklabLerp(from.accent, to.accent, t)
        let tilt = Vec2(reduceMotion ? 0 : tiltX.value, reduceMotion ? 0 : tiltY.value)
        let scales = reduceMotion ? (x: 1.0, y: 1.0) : HatchlingMath.scales(squash: squash.value)
        let shift = parallax(depth: HatchlingTuning.creatureDepth, tilt: tilt)
        let eggShift = parallax(depth: HatchlingTuning.eggDepth, tilt: tilt)
        let wordShift = parallax(depth: HatchlingTuning.wordDepth, tilt: tilt)
        let resting = fromIndex == toIndex && t >= 1
        let outgoing = HatchWordDraw(
            text: from.name,
            center: Vec2(
                HatchlingTuning.wordCenter.x + HatchlingMath.wordOffset(wipe: t, incoming: false, reduceMotion: reduceMotion) + wordShift.x,
                HatchlingTuning.wordCenter.y + wordShift.y
            ),
            opacity: resting ? 0 : HatchlingMath.wordOpacity(wipe: t, incoming: false, reduceMotion: reduceMotion),
            color: HatchlingMath.oklabLerp(from.accent, HatchlingTuning.backgroundInk, HatchlingTuning.wordInk)
        )
        let incoming = HatchWordDraw(
            text: to.name,
            center: Vec2(
                HatchlingTuning.wordCenter.x + HatchlingMath.wordOffset(wipe: t, incoming: true, reduceMotion: reduceMotion) + wordShift.x,
                HatchlingTuning.wordCenter.y + wordShift.y
            ),
            opacity: HatchlingMath.wordOpacity(wipe: t, incoming: true, reduceMotion: reduceMotion),
            color: HatchlingMath.oklabLerp(to.accent, HatchlingTuning.backgroundInk, HatchlingTuning.wordInk)
        )
        let shell = HatchlingMath.oklabLerp(HatchlingTuning.shell, mix, HatchlingTuning.shellMix)
        let shade = HatchlingMath.oklabLerp(HatchlingTuning.shellShade, mix, HatchlingTuning.shellMix)
        let eggCenter = Vec2(HatchlingTuning.eggCenter.x + eggShift.x, HatchlingTuning.eggCenter.y + eggShift.y)
        let crack = HatchlingTuning.crack.map { Vec2(eggCenter.x + $0.x, eggCenter.y + $0.y) }
        let egg = HatchEggPose(
            center: eggCenter,
            shell: shell,
            shade: shade,
            crack: crack,
            highlight: Vec2(
                HatchlingTuning.sheenX + tilt.x * HatchlingTuning.sheenSlide,
                HatchlingTuning.sheenY + tilt.y * HatchlingTuning.sheenSlide
            )
        )
        let creature = HatchCreaturePose(
            center: Vec2(HatchlingTuning.creatureCenter.x + shift.x, HatchlingTuning.creatureCenter.y + shift.y),
            scaleX: scales.x,
            scaleY: scales.y,
            body: HatchlingMath.oklabLerp(accent, HatchlingTuning.white, HatchlingTuning.creatureLight),
            belly: HatchlingMath.oklabLerp(accent, HatchlingTuning.white, HatchlingTuning.bellyLight),
            accent: accent,
            blink: HatchlingMath.blink(elapsed: elapsed, phase: blinkPhase, reduceMotion: reduceMotion),
            wing: HatchlingMath.wing(elapsed: elapsed, reduceMotion: reduceMotion)
        )
        let shardColor = HatchlingMath.oklabLerp(shell, accent, HatchlingTuning.shardMix)
        let dip = reduceMotion ? 0 : HatchlingMath.sin(t * HatchlingMath.pi)
        let gemScale = reduceMotion ? 1 : 1 - HatchlingTuning.gemDip * max(dip, 0)
        var shards: [HatchShardDraw] = []
        var gems: [HatchGemDraw] = []
        for piece in pieces {
            let bob = reduceMotion ? 0 : HatchlingMath.sin(elapsed * HatchlingTuning.bobOmega + piece.phase) * HatchlingTuning.bobAmplitude * piece.depth
            let slide = parallax(depth: piece.depth, tilt: tilt)
            let x = piece.rest.x + slide.x
            let y = piece.rest.y + bob + slide.y
            if piece.kind == 0 {
                shards.append(HatchShardDraw(x: x, y: y, rotation: piece.rotation, size: piece.size, depth: piece.depth, color: shardColor))
            } else {
                let shape = t < 0.5 ? from.gem : to.gem
                gems.append(HatchGemDraw(
                    x: x,
                    y: y,
                    rotation: piece.rotation,
                    size: piece.size,
                    depth: piece.depth,
                    shape: shape.rawValue,
                    outgoingShape: from.gem.rawValue,
                    incomingShape: to.gem.rawValue,
                    scale: gemScale,
                    outgoingOpacity: reduceMotion ? 1 - t : (shape == from.gem ? 1 : 0),
                    incomingOpacity: reduceMotion ? t : (shape == to.gem ? 1 : 0),
                    tint: accent,
                    crossfade: reduceMotion
                ))
            }
        }
        let tabs = themes.enumerated().map { index, theme in
            HatchTabDraw(
                index: index,
                name: theme.name,
                rect: HatchlingTuning.tabRect(index: index, count: themes.count),
                selected: index == toIndex,
                accent: theme.accent
            )
        }
        return HatchlingFrame(
            backgroundFrom: from.background,
            backgroundTo: to.background,
            backgroundMix: mix,
            wipe: t,
            wipes: !reduceMotion,
            words: [outgoing, incoming],
            creature: creature,
            egg: egg,
            shards: shards,
            gems: gems,
            tabs: tabs,
            tilt: tilt
        )
    }

    private func theme(at index: Int) -> HatchTheme {
        guard !themes.isEmpty else { return .fallback }
        return themes[Self.clamp(index, count: themes.count)]
    }

    private func parallax(depth: Double, tilt: Vec2) -> Vec2 {
        if reduceMotion { return .zero }
        return Vec2(tilt.x * depth * HatchlingTuning.parallaxGain, tilt.y * depth * HatchlingTuning.parallaxGain)
    }

    private static func clamp(_ index: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return min(max(index, 0), count - 1)
    }
}

/// The scripted reel the canvas port plays. Frames are 1/60 s.
public enum HatchlingReel {
    public static let dt = HatchlingTuning.reelDT
    public static let duration = HatchlingTuning.reelDuration
    public static var totalFrames: Int { Int((duration / dt).rounded(.down)) }

    public static func model(at time: Double) -> HatchlingModel {
        var model = HatchlingModel(seed: HatchlingTuning.defaultSeed)
        let steps = Int((max(time, 0) / dt).rounded(.down))
        for frame in 0..<steps {
            cue(&model, frame: frame)
            model.step(dt)
        }
        return model
    }

    public static func cue(_ model: inout HatchlingModel, frame: Int) {
        if frame == HatchlingTuning.reelDragFrame { model.setDrag(HatchlingTuning.reelDrag) }
        if frame == HatchlingTuning.reelReleaseFrame { model.setDrag(nil) }
        if frame == HatchlingTuning.reelFrostFrame { model.select(1) }
        if frame == HatchlingTuning.reelStormFrame { model.select(2) }
        if frame == HatchlingTuning.reelGoldFrame { model.select(3) }
    }
}
