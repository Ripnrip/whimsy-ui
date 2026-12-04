// AndromedaHUDAura.swift
//
// The transcendental layer for Andromeda's floating command center — the
// ambient, morphing, beam-lit chrome that makes the HUD feel like a living
// instrument rather than a text field. This is the shortcut into the master
// control plane, so it should captivate on sight and then get out of the way.
//
// DESIGN-CANON NOTE (read before landing):
// `andromeda-ui` specifies, for macOS surfaces, "all animation <= 200 ms,
// easeOut, opacity/scale only", "no gradients as primary elements", and
// "a single soft radial cyan glow -- never stacked blurred blobs". This file
// deliberately goes further, on explicit direction. The reconciliation:
//
//   * The <=200 ms rule is kept for *interaction feedback* (press, focus,
//     presence changes) -- see `AndromedaAura.transition`. The long, slow
//     motion here is *ambient* continuous drift, a different category.
//   * Gradients stay strictly BEHIND content and never carry meaning; every
//     status is still a mono word plus a token color, never a hue alone.
//   * The composer keeps an opaque scrim so text contrast never depends on
//     whatever the aura is doing. Legibility is not negotiable.
//   * Palette discipline holds absolutely: cyan / teal / signal-green /
//     amber only. No purple, ever.
//
// If this ships, `andromeda-ui` should be amended to describe an "aura"
// exception for the command center rather than leaving this file in conflict
// with the written canon.
//
// Conventions (swift-skill): Swift 6 strict concurrency, deterministic
// time-driven motion via TimelineView (no randomness, no Timers) so previews
// and snapshots are reproducible, Reduce Motion honored on every layer, and
// all decorative layers marked accessibilityHidden.

import SwiftUI

// MARK: - Presence — one state that drives every layer

/// What the HUD is currently doing. Every aura layer reads this so the whole
/// surface breathes as a single organism instead of a pile of effects.
///
/// Presence is *honest*: `.dormant` looks genuinely inert, and there is no
/// state that implies work the agent is not doing.
enum AndromedaPresence: String, CaseIterable, Sendable {
    case dormant   // idle, waiting, nearly invisible
    case listening // focused, input accepted
    case thinking  // work in flight
    case speaking  // streaming a response
    case strained  // context pressure / degraded

    /// Overall aura energy, 0...1.
    var energy: Double {
        switch self {
        case .dormant: 0.18
        case .listening: 0.45
        case .thinking: 0.85
        case .speaking: 0.70
        case .strained: 0.60
        }
    }

    /// Seconds per full ambient cycle. Slower reads calmer.
    var period: Double {
        switch self {
        case .dormant: 14
        case .listening: 9
        case .thinking: 4.5
        case .speaking: 6
        case .strained: 5
        }
    }

    /// Trefoil morph depth — how far the sigil departs from a circle toward
    /// the Andromeda three-lobed mark.
    var morphDepth: Double {
        switch self {
        case .dormant: 0.04
        case .listening: 0.16
        case .thinking: 0.34
        case .speaking: 0.24
        case .strained: 0.20
        }
    }

    /// The state's leading token color. Paired with `label` — never color alone.
    var tint: Color {
        switch self {
        case .dormant: AndromedaTheme.spec
        case .listening: AndromedaTheme.accent
        case .thinking: AndromedaTheme.primary
        case .speaking: AndromedaTheme.signal
        case .strained: AndromedaTheme.partial
        }
    }

    /// Mono status word. Required — status is never conveyed by color alone.
    var label: String {
        switch self {
        case .dormant: "DORMANT"
        case .listening: "LISTENING"
        case .thinking: "THINKING"
        case .speaking: "STREAMING"
        case .strained: "PRESSURE"
        }
    }
}

// MARK: - Shared aura math (pure, deterministic, Sendable)

enum AndromedaAura {
    /// Interaction-feedback transition. Stays inside the canon's 200 ms rule.
    static let transition: Animation = .easeOut(duration: 0.18)

    /// Continuous phase in 0..<1. When Reduce Motion is on we freeze at a
    /// chosen representative phase rather than 0, so the frozen composition
    /// still looks intentional instead of degenerate.
    static func phase(
        _ context: TimelineViewDefaultContext,
        reduceMotion: Bool,
        period: Double,
        frozenAt: Double = 0.32
    ) -> Double {
        guard !reduceMotion else { return frozenAt }
        let t = context.date.timeIntervalSinceReferenceDate
        return (t.truncatingRemainder(dividingBy: period)) / period
    }

    /// Smooth 0..1..0 breathing curve.
    static func breathe(_ phase: Double) -> Double {
        (1 - cos(phase * 2 * .pi)) / 2
    }

    /// A drifting center that never repeats visibly — two incommensurate
    /// harmonics, so the motion reads organic while staying fully determined.
    static func lissajous(
        phase: Double,
        in size: CGSize,
        xFreq: Double,
        yFreq: Double,
        xPhase: Double,
        yPhase: Double,
        inset: Double = 0.22
    ) -> CGPoint {
        let ax = size.width * inset
        let ay = size.height * inset
        return CGPoint(
            x: size.width / 2 + ax * sin(phase * 2 * .pi * xFreq + xPhase),
            y: size.height / 2 + ay * sin(phase * 2 * .pi * yFreq + yPhase)
        )
    }

    /// Radius of the morphing sigil at a given angle. `depth` 0 is a circle;
    /// higher values pull toward the Andromeda trefoil (three lobes).
    /// A second, faster harmonic keeps the silhouette from feeling mechanical.
    static func sigilRadius(
        angle: Double,
        base: Double,
        depth: Double,
        phase: Double
    ) -> Double {
        let spin = phase * 2 * .pi
        let trefoil = depth * cos(3 * angle + spin)
        let ripple = depth * 0.28 * cos(5 * angle - spin * 1.6)
        return base * (1 + trefoil + ripple)
    }
}

// MARK: - Layer 1 — the morphing gradient ground

/// Slow, deep color field: a few wide radial gradients drifting on
/// incommensurate paths. Reads as one living nebula, not as stacked blobs,
/// because the lobes overlap heavily and share a single hue family.
struct AndromedaAuraField: View {
    var presence: AndromedaPresence
    /// Extra multiplier for surfaces that want this even quieter.
    var intensity: Double = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Lobe {
        let color: Color
        let xFreq, yFreq, xPhase, yPhase: Double
        let scale: Double
        let weight: Double
    }

    private var lobes: [Lobe] {
        [
            Lobe(color: AndromedaTheme.primary, xFreq: 1.0, yFreq: 0.7,
                 xPhase: 0.0, yPhase: 1.1, scale: 0.85, weight: 1.0),
            Lobe(color: AndromedaTheme.accent, xFreq: 0.6, yFreq: 1.3,
                 xPhase: 2.2, yPhase: 0.4, scale: 1.05, weight: 0.75),
            Lobe(color: presence.tint, xFreq: 1.4, yFreq: 0.9,
                 xPhase: 4.1, yPhase: 2.7, scale: 0.65, weight: 0.6),
        ]
    }

    var body: some View {
        TimelineView(.animation) { context in
            let phase = AndromedaAura.phase(
                context, reduceMotion: reduceMotion, period: presence.period * 2.4
            )
            Canvas { ctx, size in
                let energy = presence.energy * intensity
                for lobe in lobes {
                    let center = AndromedaAura.lissajous(
                        phase: phase, in: size,
                        xFreq: lobe.xFreq, yFreq: lobe.yFreq,
                        xPhase: lobe.xPhase, yPhase: lobe.yPhase,
                        inset: 0.3
                    )
                    let radius = max(size.width, size.height) * lobe.scale
                    let alpha = 0.42 * energy * lobe.weight
                    let rect = CGRect(
                        x: center.x - radius, y: center.y - radius,
                        width: radius * 2, height: radius * 2
                    )
                    ctx.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [
                                lobe.color.opacity(alpha),
                                lobe.color.opacity(alpha * 0.35),
                                .clear,
                            ]),
                            center: center,
                            startRadius: 0,
                            endRadius: radius
                        )
                    )
                }
            }
            .blendMode(.plusLighter)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Layer 2 — beam sweep

/// A narrow raking beam that crosses the surface and re-enters, like light
/// passing over glass. Two beams at different speeds so the surface never
/// looks like it is on a loop.
struct AndromedaBeamSweep: View {
    var presence: AndromedaPresence
    var beams: Int = 2

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { context in
            Canvas { ctx, size in
                for i in 0..<beams {
                    let period = presence.period * (i == 0 ? 1.6 : 2.9)
                    let phase = AndromedaAura.phase(
                        context, reduceMotion: reduceMotion,
                        period: period, frozenAt: i == 0 ? 0.38 : 0.72
                    )
                    // Travel well past the edges so entry/exit is off-screen.
                    let travel = size.width * 2.2
                    let x = -size.width * 0.6 + travel * phase
                    let width = size.width * (i == 0 ? 0.18 : 0.1)
                    let alpha = 0.3 * presence.energy * (i == 0 ? 1 : 0.6)
                    let color = i == 0 ? AndromedaTheme.primary : presence.tint

                    // Skew the beam so it rakes rather than scanning flat.
                    var path = Path()
                    let skew = size.height * 0.55
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + width, y: 0))
                    path.addLine(to: CGPoint(x: x + width - skew, y: size.height))
                    path.addLine(to: CGPoint(x: x - skew, y: size.height))
                    path.closeSubpath()

                    ctx.fill(
                        path,
                        with: .linearGradient(
                            Gradient(colors: [
                                .clear,
                                color.opacity(alpha),
                                .clear,
                            ]),
                            startPoint: CGPoint(x: x - skew, y: size.height / 2),
                            endPoint: CGPoint(x: x + width, y: size.height / 2)
                        )
                    )
                }
            }
            .blur(radius: 6)
            .blendMode(.plusLighter)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Layer 3 — the halo rim

/// The border itself becomes the instrument: an angular gradient that rotates,
/// so the panel edge always has one bright arc travelling around it. This is
/// what makes the HUD read as "alive" from the corner of your eye.
struct AndromedaHaloRim: View {
    var presence: AndromedaPresence
    var cornerRadius: CGFloat = AndromedaTheme.cornerRadius
    var lineWidth: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { context in
            let phase = AndromedaAura.phase(
                context, reduceMotion: reduceMotion, period: presence.period * 1.8
            )
            let energy = presence.energy
            ZStack {
                // Base hairline — always present, so the panel has a real edge
                // even when the aura is at its quietest.
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(AndromedaTheme.border, lineWidth: lineWidth)

                // Travelling bright arc.
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: presence.tint.opacity(0.15 * energy), location: 0.12),
                                .init(color: AndromedaTheme.primary.opacity(0.95 * energy), location: 0.26),
                                .init(color: presence.tint.opacity(0.15 * energy), location: 0.40),
                                .init(color: .clear, location: 0.55),
                                .init(color: .clear, location: 1.0),
                            ]),
                            center: .center,
                            angle: .degrees(phase * 360)
                        ),
                        lineWidth: lineWidth * 1.6
                    )
                    .blur(radius: 0.6)

                // Outer bloom so the rim casts light instead of just being lit.
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: AndromedaTheme.primary.opacity(0.5 * energy), location: 0.26),
                                .init(color: .clear, location: 0.55),
                                .init(color: .clear, location: 1.0),
                            ]),
                            center: .center,
                            angle: .degrees(phase * 360)
                        ),
                        lineWidth: lineWidth * 5
                    )
                    .blur(radius: 9)
                    .blendMode(.plusLighter)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Layer 4 — the morphing sigil

/// The signature element. A closed form that morphs between a circle and the
/// Andromeda trefoil depending on presence, with a counter-rotating inner
/// echo. This is the one thing on the bar allowed to be spectacular; the rest
/// stays quiet around it.
struct AndromedaMorphSigil: View {
    var presence: AndromedaPresence
    var showsCore: Bool = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func sigilPath(in size: CGSize, depth: Double, phase: Double, scale: Double) -> Path {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let base = min(size.width, size.height) / 2 * scale
        var path = Path()
        let steps = 96
        for i in 0...steps {
            let angle = Double(i) / Double(steps) * 2 * .pi
            let r = AndromedaAura.sigilRadius(
                angle: angle, base: base, depth: depth, phase: phase
            )
            let p = CGPoint(x: c.x + cos(angle) * r, y: c.y + sin(angle) * r)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }

    var body: some View {
        TimelineView(.animation) { context in
            let phase = AndromedaAura.phase(
                context, reduceMotion: reduceMotion, period: presence.period
            )
            let breath = AndromedaAura.breathe(phase)
            let depth = presence.morphDepth * (0.75 + 0.25 * breath)

            Canvas { ctx, size in
                // Outer bloom
                let outer = sigilPath(in: size, depth: depth, phase: phase, scale: 0.94)
                ctx.addFilter(.blur(radius: 5))
                ctx.stroke(
                    outer,
                    with: .color(AndromedaTheme.primary.opacity(0.55 * presence.energy)),
                    lineWidth: 2.4
                )

                // Crisp outer ring
                var crisp = ctx
                crisp.addFilter(.blur(radius: 0))
                crisp.stroke(
                    outer,
                    with: .linearGradient(
                        Gradient(colors: [AndromedaTheme.primary, presence.tint]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: size.width, y: size.height)
                    ),
                    lineWidth: 1.4
                )

                // Counter-rotating inner echo — the sense of depth/mechanism.
                let inner = sigilPath(
                    in: size, depth: depth * 1.5, phase: -phase * 1.35, scale: 0.56
                )
                crisp.stroke(
                    inner,
                    with: .color(presence.tint.opacity(0.75)),
                    lineWidth: 1
                )

                // Core
                if showsCore {
                    let coreR = min(size.width, size.height) / 2 * (0.14 + 0.06 * breath)
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let rect = CGRect(
                        x: c.x - coreR, y: c.y - coreR,
                        width: coreR * 2, height: coreR * 2
                    )
                    crisp.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [
                                AndromedaTheme.foreground.opacity(0.95),
                                presence.tint.opacity(0.6),
                                .clear,
                            ]),
                            center: c, startRadius: 0, endRadius: coreR * 2.4
                        )
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Layer 5 — presence chip (the honest label for all of the above)

/// The aura is beautiful but ambiguous; this is the part that tells the truth.
/// Mono word + token dot, per the never-color-only rule.
struct AndromedaPresenceChip: View {
    var presence: AndromedaPresence

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 6) {
            TimelineView(.animation) { context in
                let phase = AndromedaAura.phase(
                    context, reduceMotion: reduceMotion, period: presence.period * 0.5
                )
                let breath = AndromedaAura.breathe(phase)
                Circle()
                    .fill(presence.tint)
                    .frame(width: 5, height: 5)
                    .shadow(color: presence.tint.opacity(0.9), radius: 2 + 3 * breath)
                    .opacity(0.65 + 0.35 * breath)
            }
            .frame(width: 5, height: 5)

            Text(presence.label)
                .font(AndromedaTheme.Font.mono(size: 10))
                .tracking(1.4)
                .foregroundStyle(presence.tint)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Status: \(presence.label.lowercased())")
    }
}

// MARK: - The composed aura surface

/// Wraps any content in the full aura stack. Order matters: field → beams
/// behind, content above an opaque scrim, rim on top.
struct AndromedaAuraSurface<Content: View>: View {
    var presence: AndromedaPresence
    var cornerRadius: CGFloat = AndromedaTheme.cornerRadius
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background {
                ZStack {
                    // Opaque floor first — content legibility never depends on
                    // what the aura happens to be doing.
                    AndromedaTheme.popover.opacity(0.94)
                    Rectangle().fill(.ultraThinMaterial).opacity(0.5)
                    AndromedaAuraField(presence: presence)
                    AndromedaBeamSweep(presence: presence)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            }
            .overlay {
                AndromedaHaloRim(presence: presence, cornerRadius: cornerRadius)
            }
            .shadow(color: .black.opacity(0.5), radius: 28, y: 12)
            .shadow(
                color: AndromedaTheme.primary.opacity(0.16 * presence.energy),
                radius: 34
            )
    }
}

// MARK: - The transcendental HUD bar

/// The aura-clad command center. Same interaction model as `AndromedaHUDBar`
/// (hold-to-drag, scope-aware, keyboard hints) with the full presence system
/// on top. Use this as the primary entry surface.
@MainActor
struct AndromedaAuraHUDBar: View {
    var presence: AndromedaPresence = .listening
    var scope: String = "session"
    var target: String? = "Xcode — AndromedaBrand"
    var onSubmit: (String) -> Void = { _ in }
    var onExit: () -> Void = {}
    var onDragTranslation: (CGSize) -> Void = { _ in }

    @State private var prompt = ""
    @FocusState private var focused: Bool

    var body: some View {
        AndromedaAuraSurface(presence: presence) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    AndromedaMorphSigil(presence: presence)
                        .frame(width: 26, height: 26)

                    TextField("Ask about what's underneath…", text: $prompt)
                        .textFieldStyle(.plain)
                        .font(AndromedaTheme.Font.mono(size: 13))
                        .foregroundStyle(AndromedaTheme.foreground)
                        .focused($focused)
                        .onSubmit {
                            let trimmed = prompt.trimmingCharacters(in: .whitespaces)
                            guard !trimmed.isEmpty else { return }
                            onSubmit(trimmed)
                            prompt = ""
                        }

                    Button(action: onExit) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AndromedaTheme.mutedForeground)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Exit HUD")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .andromedaHoldToDrag(onChanged: onDragTranslation)

                // Hairline that fades at the ends rather than butting the edge.
                LinearGradient(
                    colors: [.clear, AndromedaTheme.border, .clear],
                    startPoint: .leading, endPoint: .trailing
                )
                .frame(height: 1)

                HStack(spacing: 12) {
                    AndromedaPresenceChip(presence: presence)
                    AndromedaScopeChip(scope: scope, target: target)
                    Spacer(minLength: 8)
                    AndromedaKbdHint(keys: ["⌘", "⇧", "H"])
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .frame(width: 640)
        }
        .animation(AndromedaAura.transition, value: presence)
    }
}

// MARK: - Previews

#Preview("Aura HUD — every presence") {
    VStack(spacing: 22) {
        ForEach(AndromedaPresence.allCases, id: \.self) { p in
            AndromedaAuraHUDBar(presence: p)
        }
    }
    .padding(44)
    .background(AndromedaTheme.background)
}

#Preview("Aura HUD — listening") {
    AndromedaAuraHUDBar(presence: .listening)
        .padding(48)
        .background(AndromedaTheme.background)
}

#Preview("Aura HUD — thinking") {
    AndromedaAuraHUDBar(presence: .thinking)
        .padding(48)
        .background(AndromedaTheme.background)
}

#Preview("Aura HUD — no target (honest)") {
    AndromedaAuraHUDBar(presence: .dormant, target: nil)
        .padding(48)
        .background(AndromedaTheme.background)
}

#Preview("Morph sigil — all states") {
    HStack(spacing: 26) {
        ForEach(AndromedaPresence.allCases, id: \.self) { p in
            VStack(spacing: 10) {
                AndromedaMorphSigil(presence: p)
                    .frame(width: 60, height: 60)
                Text(p.label)
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .tracking(1.2)
                    .foregroundStyle(AndromedaTheme.mutedForeground)
            }
        }
    }
    .padding(36)
    .background(AndromedaTheme.background)
}

#Preview("Aura field only") {
    AndromedaAuraField(presence: .thinking)
        .frame(width: 420, height: 200)
        .background(AndromedaTheme.popover)
        .clipShape(RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius))
        .padding(36)
        .background(AndromedaTheme.background)
}

#Preview("Halo rim only") {
    AndromedaHaloRim(presence: .speaking)
        .frame(width: 420, height: 120)
        .padding(36)
        .background(AndromedaTheme.background)
}

#Preview("Beam sweep only") {
    AndromedaBeamSweep(presence: .thinking)
        .frame(width: 420, height: 120)
        .background(AndromedaTheme.popover)
        .clipShape(RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius))
        .padding(36)
        .background(AndromedaTheme.background)
}
