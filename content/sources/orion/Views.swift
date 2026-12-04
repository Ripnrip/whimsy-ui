/**
 * 🎭 The Views — Three Windows, No Furniture Between
 *
 * "The notch is one shape. The palette is one surface. The toast is one breath.
 *  Everything the state says, the stage shows — nothing more."
 *
 * - The Spellbinding Museum Director of Scenography
 */

import AppKit
import SwiftUI

// MARK: - Breath

/// 🫁 The Pulse — opacity-and-scale breathing for dots and phase chips.
/// Snapshot-safe: it rests at full presence until the display timeline says otherwise.
struct Pulse: ViewModifier {
    let period: Double  // 0 = hold still (done states don't fidget)
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .opacity(period > 0 && on ? 0.45 : 1)
            .scaleEffect(period > 0 && on ? 0.8 : 1)
            .animation(period > 0 ? .easeInOut(duration: period).repeatForever(autoreverses: true) : nil, value: on)
            .onAppear { if period > 0 { on = true } }
    }
}

// MARK: - Shapes

/// 🌙 Bottom-only rounded corners — the notch is flush with heaven.
struct BottomCorners: Shape {
    var radius: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - radius))
        p.addArc(center: CGPoint(x: r.minX + radius, y: r.maxY - radius), radius: radius,
                 startAngle: .degrees(180), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: r.maxX - radius, y: r.maxY))
        p.addArc(center: CGPoint(x: r.maxX - radius, y: r.maxY - radius), radius: radius,
                 startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Panel chrome

/// 🌌 The PanelChrome — vibrancy, tint, two breaths of nebula, one hairline, one shadow.
/// `vibrancy: false` is the snapshot costume: flat, honest pixels, no representables.
struct PanelChrome: View {
    var vibrancy = true
    /// 🚪 08 Gate: `nil` outside a run; the live run's status while one holds the
    /// stage. Dresses the panel's own outline to match it — ember while a gate
    /// waits, agent green once the run lands, the everyday hairline the rest of
    /// the time (denial reads through the stream's strike-through instead).
    var gateStatus: RunStatus? = nil
    /// 📸 Snapshot costume for the ember breath below — no `onChange` loop, ever.
    var stagger: Bool = true
    @State private var emberBright = false

    public var body: some View {
        ZStack {
            if vibrancy { Veil(material: .hudWindow) }
            Color.orionPanel.opacity(0.82)
            // 🌌 the nebula survives the teardown — violet above-left, ember below-right
            RadialGradient(colors: [Color.orionViolet.opacity(0.16), .clear],
                           center: UnitPoint(x: 0.4, y: 0.3), startRadius: 10, endRadius: 340)
            RadialGradient(colors: [Color.runHot.opacity(0.13), .clear],
                           center: UnitPoint(x: 0.68, y: 0.7), startRadius: 10, endRadius: 280)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(outlineColor, lineWidth: gateStatus == .waiting ? 1.4 : 1)
                .opacity(outlineOpacity)
                .animation(Motion.respecting(.spring(response: 0.5)), value: gateStatus)
        )
        .shadow(color: .black.opacity(0.6), radius: 24, y: 18)
        .onChange(of: gateStatus) { _, new in
            guard stagger, !Motion.reduced else { emberBright = false; return }
            if new == .waiting {
                emberBright = false
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) { emberBright = true }
            } else {
                emberBright = false
            }
        }
    }

    /// Ember while waiting, agent green once the gate has released, the plain
    /// hairline everywhere else — including denial, which speaks through the
    /// stream's strike-through rather than the panel's own edge.
    private var outlineColor: Color {
        switch gateStatus {
        case .waiting: return .runGold
        case .some(.done): return .runLive
        default: return .hairline
        }
    }

    /// The gate's slow breath — 2s ember .35 ↔ .6, a flat .5 under Reduce Motion
    /// or the snapshot costume, and full presence for every other state.
    private var outlineOpacity: Double {
        guard gateStatus == .waiting else { return 1 }
        guard stagger, !Motion.reduced else { return 0.5 }
        return emberBright ? 0.6 : 0.35
    }
}

// MARK: - Notch

/// 🌙 THE NOTCH — ambient, single-shaped, forever. Clock · next event · agent dot.
/// Hover brightens the hairline (a preview, not a promise). Click summons. That is its whole life.
public struct NotchView: View {
    @ObservedObject var store: Store
    /// 📸 The snapshot costume — no `KeyframeAnimator`, no `TimelineView`, no
    /// repeating loop ever starts, so the camera can never race the display link.
    var stagger: Bool
    @State private var hovered = false
    /// 💥 One-shot flourish when a toast bows out — scale and color spring, then release.
    @State private var flash = false
    /// 🎉 02 One-shot flourish when a run lands — scale up, then settle, never to loop again.
    @State private var flare = false

    public init(store: Store, stagger: Bool = true) {
        self.store = store
        self.stagger = stagger
    }

    public var body: some View {
        let folded = store.notchFolded
        // 🪭 the fold — the pill slides up into the top edge (the window's own bounds
        // hide it), the lip fades in where it went. Reduce Motion: a quick crossfade only.
        let lift: CGFloat = folded && !Motion.reduced ? -(NotchGeometry.panel.height + 4) : 0
        ZStack(alignment: .top) {
            StageLip()
                .opacity(folded ? 1 : 0)
            pill(folded: folded)
                .offset(y: lift)
                .opacity(folded ? 0 : 1)
        }
        .animation(Motion.respecting(Motion.notchFold), value: folded)
    }

    /// 🌙 The pill itself — clock · glance · heartbeat, one dark shape flush with heaven.
    @ViewBuilder private func pill(folded: Bool) -> some View {
        let (dotColor, period, _) = store.dot
        let status = store.run?.status
        HStack(spacing: 14) {
            Text(store.clock)
                .font(.orionMono(11))
                .foregroundStyle(Color.orionMist)
            Circle().fill(Color.orionViolet.opacity(0.35)).frame(width: 3, height: 3)
            Text(Store.glance)
                .font(.orionGrotesk(11))
                .foregroundStyle(Color.orionMeta)
            HeartbeatDot(status: status, color: flash ? Color.orionLilac : dotColor,
                         fallbackPeriod: period, stagger: stagger)
                .scaleEffect(flash ? 1.7 : (flare ? 1.9 : 1))
                .shadow(color: dotColor, radius: 4)
                .onChange(of: store.dotFlashToken) { _, _ in
                    withAnimation(Motion.respecting(.spring(response: 0.22, dampingFraction: 0.45))) {
                        flash = true
                    }
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(220))
                        withAnimation(Motion.respecting(.spring(response: 0.3, dampingFraction: 0.7))) {
                            flash = false
                        }
                    }
                }
                .onChange(of: status) { old, new in
                    // 🎉 02 the one flare — fires once, the instant a run lands, never again
                    guard stagger, !Motion.reduced, old != .done, new == .done else { return }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { flare = true }
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(260))
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { flare = false }
                    }
                }
        }
        // 🪭 the contents lead the shape into the edge, then trail it back out
        .offset(y: folded && !Motion.reduced ? -10 : 0)
        .opacity(folded ? 0 : 1)
        .animation(Motion.respecting(folded ? Motion.notchContents
                                            : Motion.notchContents.delay(Motion.notchTrail)),
                   value: folded)
        .frame(width: 320, height: 34)
        .background(Color.orionNotch)
        .clipShape(BottomCorners(radius: 16))
        .overlay(BottomCorners(radius: 16).stroke(hovered ? Color.hairlineBright : Color.hairline, lineWidth: 1))
        // 🌬️ 02 the geometry never moves — only the shadow breathes, faintly green, while an agent streams
        .modifier(StreamingBreath(streaming: status == .running, stagger: stagger))
        .shadow(color: .black.opacity(0.55), radius: 10, y: 5)
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
        .onTapGesture { if !store.open { store.toggle() } }
        .padding(.bottom, 18)  // 🎨 room for the shadow to fall — the window must not eat it
    }
}

/// 🪭 The stage lip — all that's left of the notch on glass with no housing to merge
/// with: a 2pt lilac-to-ember hairline, 132pt wide, flush under the menu bar at top
/// centre, fading out at both ends with a faint glow. Quiet enough to read as a seam of
/// light rather than a stray pixel; there so the hot zone above it has a visible address.
struct StageLip: View {
    static let size = CGSize(width: 132, height: 2)

    var body: some View {
        Capsule()
            .fill(LinearGradient(
                stops: [
                    .init(color: Color.orionLilac.opacity(0), location: 0),
                    .init(color: Color.orionLilac.opacity(0.62), location: 0.3),
                    .init(color: Color.inkEmber.opacity(0.5), location: 0.72),
                    .init(color: Color.inkEmber.opacity(0), location: 1),
                ],
                startPoint: .leading, endPoint: .trailing))
            .frame(width: Self.size.width, height: Self.size.height)
            .shadow(color: Color.orionViolet.opacity(0.45), radius: 3)
            .frame(width: NotchGeometry.panel.width, height: NotchGeometry.panel.height, alignment: .top)
            .allowsHitTesting(false)
    }
}

// MARK: - Heartbeat (02 · notch)

/// 💓 02 Notch heartbeat — supersedes the old blanket `Pulse` on the status dot
/// with choreography keyed on the run itself: a lub-dub while it streams (plus
/// two rings blooming outward behind it), a slow ember breath while it waits at
/// a gate, and a settled still once it lands. With no run the dot rests still
/// (an always-on breath kept the notch redrawing at display rate); a failed run
/// keeps the long-standing ambient breath from `store.dot`.
/// `stagger: false` (goldens) or Reduce Motion always renders the plain rest
/// dot: no `TimelineView`, no repeating `KeyframeAnimator`, so the camera never
/// races the display link and the system's calmer-motion promise always holds.
struct HeartbeatDot: View {
    let status: RunStatus?
    let color: Color
    let fallbackPeriod: Double
    var stagger: Bool = true

    private var live: Bool { stagger && !Motion.reduced }

    var body: some View {
        ZStack {
            if live, status == .running {
                TimelineView(.animation) { context in
                    ring(context.date, delay: 0)
                    ring(context.date, delay: 0.55)
                }
            }
            core
        }
    }

    /// One expanding, fading ring — the lub-dub's echo, a beat behind its twin.
    private func ring(_ date: Date, delay: Double) -> some View {
        let period = 1.5
        let phase = (date.timeIntervalSinceReferenceDate + delay).truncatingRemainder(dividingBy: period) / period
        return Circle()
            .stroke(color, lineWidth: 1)
            .frame(width: 6, height: 6)
            .scaleEffect(0.5 + phase * 2.7)
            .opacity(0.75 * (1 - phase))
            .allowsHitTesting(false)
    }

    @ViewBuilder private var core: some View {
        let base = Circle().fill(color).frame(width: 6, height: 6)
        switch status {
        case .running where live:
            // 🫀 the lub-dub — scale 1 → 1.42 → 1 → 1.24 → 1, then a 0.78s rest, forever
            KeyframeAnimator(initialValue: 1.0, repeating: true) { scale in
                Circle().fill(color).frame(width: 6, height: 6).scaleEffect(scale)
            } keyframes: { _ in
                SpringKeyframe(HeartbeatDot.lubDubScales[0], duration: 0.18, spring: .snappy)
                SpringKeyframe(HeartbeatDot.lubDubScales[1], duration: 0.18)
                SpringKeyframe(HeartbeatDot.lubDubScales[2], duration: 0.18, spring: .snappy)
                SpringKeyframe(HeartbeatDot.lubDubScales[3], duration: 0.18)
                LinearKeyframe(HeartbeatDot.lubDubScales[4], duration: 0.78)
            }
        case .waiting where live:
            base.modifier(Pulse(period: HeartbeatDot.gatePeriod))
        case .done, .running, .waiting:
            base  // 🌙 landed, or reduced/staggered-off mid-run — held still, no loop
        case nil:
            // 🌙 idle (no run) — held still. The notch never leaves the screen, so an ambient
            // repeatForever breath here kept Core Animation redrawing ~75×/s around the clock
            // (≈6% CPU measured with the palette closed). Stillness is the resting state.
            base
        default:
            // 🌫️ a failed run — the original ambient breath, only while that run holds the stage
            base.modifier(Pulse(period: fallbackPeriod))
        }
    }

    /// 🫀 The lub-dub's scale table, as data — tested directly so the choreography
    /// (1 → 1.42 → 1 → 1.24 → 1, then the 0.78s rest) can't drift silently out of
    /// step with the effects spec.
    static let lubDubScales: [Double] = [1.42, 1.0, 1.24, 1.0, 1.0]
    /// The gate's slow ember breath — 2.2s, per the effects spec.
    static let gatePeriod = 2.2
}

/// 🌬️ The notch's own shadow breathes a faint green while an agent streams — the
/// geometry underneath never moves, only the glow around it. Held flat under
/// Reduce Motion, in the snapshot costume, or whenever nothing is streaming.
private struct StreamingBreath: ViewModifier {
    let streaming: Bool
    var stagger: Bool = true
    @State private var bright = false

    func body(content: Content) -> some View {
        content
            .shadow(color: .runLive.opacity(streaming ? breathOpacity : 0), radius: streaming ? 9 : 0)
            .onChange(of: streaming) { _, on in
                guard stagger, !Motion.reduced else { bright = false; return }
                if on {
                    withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bright = true }
                } else {
                    bright = false
                }
            }
    }

    private var breathOpacity: Double {
        guard stagger, !Motion.reduced else { return 0.22 }
        return bright ? 0.32 : 0.14
    }
}

// MARK: - Toast

/// ✨ The completion toast — the notch speaks once, briefly, then returns to silence.
/// It drops out from behind the notch, draws its own checkmark, and burns a hairline
/// for the length of its stay.
public struct ToastView: View {
    @ObservedObject var store: Store
    var stagger: Bool

    /// `stagger: false` is the snapshot costume — the pill lands fully settled, cold,
    /// with no draw-in-progress mid-flight frame to chase.
    public init(store: Store, stagger: Bool = true) {
        self.store = store
        self.stagger = stagger
    }

    /// 🚪 hidden = tucked behind the notch · shown = settled on stage.
    @State private var shown = false
    @State private var checkDrawn = false
    @State private var capIn = false
    @State private var hairlineOn = false

    public var body: some View {
        VStack {
            pill
        }
        .frame(height: 98, alignment: .top)
        .clipped()  // 🌙 the pill starts above this frame — behind the notch — until it drops
        .onAppear {
            guard !stagger else { return }  // 📸 snapshots skip straight to the landed frame
            settleInstantly(for: store.toast)
        }
        .onChange(of: store.toast) { _, toast in
            guard stagger else { settleInstantly(for: toast); return }
            if let t = toast {
                checkDrawn = false
                capIn = false
                hairlineOn = false
                withAnimation(Motion.respecting(Motion.summonSpring)) { shown = true }
                withAnimation(Motion.respecting(.easeOut(duration: 0.38)).delay(0.18)) { checkDrawn = true }
                withAnimation(Motion.respecting(.easeOut(duration: 0.3)).delay(0.3)) { capIn = true }
                let hold = max(0.05, t.until.timeIntervalSinceNow)
                withAnimation(.linear(duration: hold)) { hairlineOn = true }
            } else {
                withAnimation(Motion.respecting(Motion.summonSpring)) { shown = false }
            }
        }
    }

    /// 📸 The rest frame for a still camera: fully landed if a toast is showing, tucked away if not.
    private func settleInstantly(for toast: Store.ToastState?) {
        shown = toast != nil
        checkDrawn = toast != nil
        capIn = toast != nil
        hairlineOn = toast != nil
    }

    private var pill: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                CheckMark()
                    .trim(from: 0, to: checkDrawn ? 1 : 0)
                    .stroke(Color.runLive, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    .frame(width: 11, height: 11)
                Text(store.toast?.text ?? "")
                    .font(.orionGrotesk(12))
                    .foregroundStyle(Color.orionText)
                Text(store.toast?.cap ?? "")
                    .font(.orionMono(9.5))
                    .foregroundStyle(Color.orionMeta)
                    .opacity(capIn ? 1 : 0)
                    .offset(x: capIn ? 0 : 8)
            }
            Rectangle()
                .fill(Color.hairlineBright)
                .frame(height: 1)
                .scaleEffect(x: hairlineOn ? 1 : 0.001, anchor: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orionPanel.opacity(0.85))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.runLive.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 6)
        .padding(16)  // shadow room
        .offset(y: shown ? 0 : -56)
        .opacity(shown ? 1 : 0)
    }
}

/// ✓ The toast's own checkmark — three points, drawn left to right by `.trim(to:)`.
private struct CheckMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY + r.height * 0.05))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.38, y: r.maxY - r.height * 0.1))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.1))
        return p
    }
}

// MARK: - Palette

/// 🎯 THE PALETTE — the entire product. Input, one ranked list, a grammar line. Nothing else.
public struct PaletteView: View {
    @ObservedObject var store: Store
    var vibrancy: Bool
    var stagger: Bool
    var plainField: Bool
    /// 🎬 Rings once the dismiss spring has finished its bow — the caller's cue to `orderOut`
    /// the real NSPanel. `nil` (the snapshot costume's default) means nobody's listening.
    var onDismissed: (() -> Void)?

    /// 🌌 The whole entrance in one bool: false is "still behind the curtain,"
    /// true is "landed." Everything below reads off this one switch.
    @State private var summoned = false
    /// 🪄 One shared id ties every row's plate together, so the selection reads as
    /// a single shape gliding row to row instead of six shapes fading in and out.
    @Namespace private var plate
    /// 🌠 13 The frozen text a starfall dismiss is currently falling — the query as it
    /// stood, and the selected row's title, if there was one. `nil` means no starfall
    /// is in flight (the everyday case).
    @State private var starfallEcho: (query: String, rowTitle: String?)?
    /// 0 → 1 across the whole fall; also driven back toward 0 (with `starRising`) if a
    /// resummon interrupts a fall already in flight.
    @State private var starProgress: Double = 0
    /// 🌱 True only while a resummon is raining an interrupted fall back in.
    @State private var starRising = false
    /// 13 The chrome's own fade, starting 0.42s after a starfall dismiss begins —
    /// separate from `summoned`'s scale/blur so the falling glyphs can keep governing
    /// their own opacity while everything around them dims out from under them.
    @State private var frameOpacity: Double = 1
    /// 🌊 10 The ripple landing's rail — 0 at rest, tweened to 1 over 900ms on each
    /// theatrics summon, then snapped back to 0 (both ends are the untouched frame).
    @State private var ripple: Double = 0
    /// 🌌 09 The playbill's mood — the sky hanging still, ranking, or handed to the list.
    @State private var playbill: Constellation.Phase = .field
    /// 🎟️ Bumped per flight so a stale handoff timer never ends a newer flight early.
    @State private var handoffToken = 0

    /// `vibrancy: false`, `stagger: false`, `plainField: true` are the snapshot costume —
    /// flat, still, honest. The plain field exists because ImageRenderer paints
    /// NSViewRepresentables as a yellow 🚫 placard: the real NSTextField keeps the stage,
    /// and only the camera gets the stand-in that reads the same lines at the same mark.
    public init(
        store: Store, vibrancy: Bool = true, stagger: Bool = true, plainField: Bool = false,
        onDismissed: (() -> Void)? = nil
    ) {
        self.store = store
        self.vibrancy = vibrancy
        self.stagger = stagger
        self.plainField = plainField
        self.onDismissed = onDismissed
    }

    public var body: some View {
        ZStack {
            halo
            surface
            if #available(macOS 15, *), let echo = starfallEcho {
                starfallOverlay(echo)
            }
        }
        .onAppear {
            // 📸 snapshots skip the curtain entirely — they render the landed frame cold.
            if !stagger || store.open { summoned = true }
        }
        .onChange(of: store.open) { _, open in
            guard stagger else { summoned = open; return }
            if open { playbill = .field; beginSummon() } else { beginDismiss() }
        }
        .onChange(of: store.query) { old, new in
            guard stagger else { return }  // 📸 goldens never fly — they hold a phase still
            let next = Constellation.next(playbill, from: old, to: new, eligible: skyEligible)
            if next == .ranking, playbill != .ranking { scheduleHandoff() }
            if next != playbill {
                withAnimation(Motion.respecting(.easeOut(duration: 0.22))) { playbill = next }
            }
        }
    }

    // MARK: 09 · Constellation rank

    /// 🎟️ May the sky perform? Theatrics on, motion not reduced, nothing running, a query
    /// the ranked list owns — and a house small enough to hang (≤ `Constellation.limit`).
    private var skyEligible: Bool {
        Constellation.eligible(theatrics: store.theatrics, reduced: Motion.reduced,
                               running: store.run != nil, query: store.query)
            && ITEMS.count + store.marquee.count <= Constellation.limit
    }

    /// 🌌 The sky shows while it hangs over an empty query, and for the length of a flight.
    private var showSky: Bool {
        skyEligible && (playbill == .ranking || (playbill == .field && store.query.isEmpty))
    }

    /// 🚪 The handoff — once the flight and its trail have played, the sky bows out and
    /// the plain list (already risen, invisibly, underneath) takes the stage. One sleep,
    /// one state change; nothing left ticking.
    private func scheduleHandoff() {
        handoffToken += 1
        let token = handoffToken
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(Constellation.handoff))
            guard token == handoffToken, playbill == .ranking else { return }
            withAnimation(Motion.respecting(.easeOut(duration: 0.22))) { playbill = .list }
        }
    }

    /// 📜 The list area, with the sky hung over it when it's eligible. The list keeps one
    /// identity throughout — hidden, not removed, during a flight — so its rows have
    /// already risen by the time the sky hands them the stage, and ↑↓↵ never notice.
    private var listStage: some View {
        let sky = showSky
        return ZStack(alignment: .top) {
            listArea
                .opacity(sky && playbill == .ranking ? 0 : 1)
            if sky {
                ConstellationRankView(store: store, phase: playbill, stagger: stagger)
                    .transition(.opacity)
            }
        }
        .frame(height: sky ? Constellation.fieldSize.height : nil, alignment: .top)
    }

    /// The everyday dismiss (macOS 14, Reduce Motion, or theatrics off): the same
    /// quick 170ms bow it's always been, `onDismissed` firing the instant it lands.
    /// The theatrics path hands off to 13's starfall instead.
    private func beginDismiss() {
        if #available(macOS 15, *), store.theatrics, !Motion.reduced {
            starfallDismiss()
        } else {
            withAnimation(Motion.respecting(Motion.dismiss), completionCriteria: .logicallyComplete) {
                summoned = false
            } completion: {
                onDismissed?()  // 🚪 the panel vanishes only once the bow is over
            }
        }
    }

    /// 13 The starfall dismiss: the query echo and the selected row's title (if there
    /// was one) tumble away on their own seeded arcs over ~1.1s while the rest of the
    /// chrome fades out from under them, 0.42s late. The panel only `orderOut`s once
    /// the whole performance — not just the chrome's own fade — has finished.
    @available(macOS 15, *)
    private func starfallDismiss() {
        let rows = store.results.list
        let title = rows.indices.contains(store.current) ? rows[store.current].title : nil
        starfallEcho = (store.query, title)
        starRising = false
        starProgress = 0
        frameOpacity = 1
        withAnimation(.linear(duration: 1.1)) { starProgress = 1 }
        withAnimation(.easeOut(duration: 0.68).delay(0.42)) { frameOpacity = 0 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1100))
            summoned = false
            frameOpacity = 1
            starfallEcho = nil
            onDismissed?()
        }
    }

    /// The everyday summon springs the panel in exactly as before. If a starfall was
    /// still mid-flight (a resummon interrupted it), 13's rise rains that same echo
    /// back in on the summon spring instead of just snapping it away.
    private func beginSummon() {
        if #available(macOS 15, *), starfallEcho != nil, !Motion.reduced {
            starRising = true
            withAnimation(Motion.summonSpring, completionCriteria: .logicallyComplete) {
                starProgress = 0
            } completion: {
                starfallEcho = nil
                starRising = false
            }
        }
        withAnimation(Motion.respecting(Motion.summonSpring)) { summoned = true }
        beginRipple()
    }

    /// 🌊 10 The ripple landing — the panel strikes the water once, ~120ms into the summon
    /// spring (as it touches down), and stills in 900ms. Theatrics only; Reduce Motion and
    /// the goldens never see a ring. One tween, then nothing: no loop survives the landing.
    private func beginRipple() {
        guard store.theatrics, !Motion.reduced else { return }
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { ripple = 0 }
        withAnimation(.linear(duration: RippleLanding.duration).delay(0.12),
                      completionCriteria: .logicallyComplete) {
            ripple = 1
        } completion: {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { ripple = 0 }  // 🌙 back to the identity rest, silently
        }
    }

    /// 🌠 13 The falling (or, mid-resummon, rising) echo — the query as it read at the
    /// moment of dismissal, and the selected row's title, each on its own seeded
    /// `StarfallRenderer` arc. Applying the renderer to every row (rather than just
    /// the one that was selected) proved invasive to thread through `RowView`'s own
    /// identity and stagger machinery, so this is the deliberately-scoped pair.
    @available(macOS 15, *)
    private func starfallOverlay(_ echo: (query: String, rowTitle: String?)) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(echo.query.isEmpty ? "type to search" : echo.query)
                .font(.orionGrotesk(15))
                .foregroundStyle(Color.orionText)
                .textRenderer(StarfallRenderer(progress: starProgress, seed: 11, rise: starRising))
            if let title = echo.rowTitle {
                Text(title)
                    .font(.orionGrotesk(13.5))
                    .foregroundStyle(Color.orionMist)
                    .textRenderer(StarfallRenderer(progress: starProgress, seed: 29, rise: starRising))
            }
        }
        .padding(.horizontal, 42)
        .padding(.top, 32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .allowsHitTesting(false)
    }

    /// 🌌 A violet halo breathing behind the panel — fades in with the same spring as the panel itself.
    private var halo: some View {
        RadialGradient(
            colors: [Color.orionViolet.opacity(Motion.reduced ? 0 : (summoned ? 0.55 : 0)), .clear],
            center: UnitPoint(x: 0.5, y: 0.35), startRadius: 20, endRadius: 420
        )
        .allowsHitTesting(false)
    }

    /// 🎨 The panel content — animated as one surface: scale, rise, and a blur that lifts as it lands.
    private var surface: some View {
        VStack(spacing: 0) {
            inputRow
            Rectangle().fill(Color.hairlineDim).frame(height: 1).padding(.horizontal, 18)
            if calc(store.query) != nil {
                CalcAnswerView(store: store, stagger: stagger)
                    .transition(.opacity.combined(with: .offset(y: 6)))
            }
            if store.run != nil {
                AgentCard(store: store, stagger: stagger)
            } else {
                listStage
            }
        }
        .frame(width: 620)
        .background(PanelChrome(vibrancy: vibrancy, gateStatus: store.run?.status, stagger: stagger))
        .padding(.horizontal, 24)
        .padding(.bottom, 28)
        .rippleLanding(ripple)  // 🌊 10 identity at rest; rings only mid-landing
        .animation(Motion.blurIn, value: store.query)
        .scaleEffect(Motion.reduced ? 1 : (summoned ? 1 : 0.955))
        .offset(y: Motion.reduced ? 0 : (summoned ? 0 : 18))
        .blur(radius: (Motion.reduced || summoned) ? 0 : 7)
        .opacity(summoned ? 1 : (Motion.reduced ? 0 : 1))
        .opacity(frameOpacity)  // 🌠 13 the chrome's own late fade during a starfall dismiss
    }

    /// ✍️ The input row — prompt, field, and (while a run lives) its phase.
    private var inputRow: some View {
        HStack(spacing: 12) {
            Text("❯")
                .font(.orionMono(13))
                .foregroundStyle(Color.orionViolet)
            if plainField {
                // 🎬 the understudy — same lines, same mark, no AppKit beneath the bitmap
                Text(store.query.isEmpty ? "type to search" : store.query)
                    .font(.orionGrotesk(15))
                    .foregroundStyle(store.query.isEmpty ? Color.orionMist.opacity(0.45) : Color.orionText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 22)
            } else {
                QueryField(
                    text: Binding(get: { store.query }, set: { store.type($0) }),
                    onKey: { store.key($0) },
                    focusToken: store.focusToken
                )
                .frame(height: 22)
            }
            if store.run != nil {
                let (label, color) = store.phase
                let period: Double = store.run?.status == .waiting ? 0.9 : 1.2
                Text(label.uppercased())
                    .font(.orionMono(10))
                    .kerning(0.8)
                    .foregroundStyle(color)
                    .modifier(Pulse(period: period))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    /// 📜 The ranked list — flat, four kinds, six rows max, idle hint underneath.
    private var listArea: some View {
        let res = store.results
        let rows = Array(res.list.prefix(6))
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { idx, item in
                    RowView(item: item, selected: idx == store.current, ink: item.kind.tint,
                            index: idx, stagger: stagger, plate: plate)
                        .id("\(store.query)#\(idx)")  // 🎬 re-key on query → the list re-rises
                        .onTapGesture { store.primary(item) }
                        .onHover { if $0 { store.sel = idx } }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 6)
            // 🪄 the plate's glide between rows — collapses to a fade under reduced motion
            .animation(stagger ? Motion.respecting(Motion.plateSpring) : nil, value: store.current)
            if res.idle {
                Text("type to search · ↵ run · esc close")
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMeta)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Row

/// One result row — glyph, title, meta, and the ↵ that only the chosen wear.
struct RowView: View {
    let item: Item
    let selected: Bool
    let ink: Color
    let index: Int
    var stagger = true
    /// 🪄 The namespace the marquee plate glides within — `nil` lets a row stand alone
    /// (a lone `RowView` in a preview or a future caller) with a plain crossfaded highlight.
    var plate: Namespace.ID? = nil
    @State private var appeared = false

    public var body: some View {
        HStack(spacing: 12) {
            Text(item.glyph)
                .font(.orionMono(12))
                .foregroundStyle(ink)
                .opacity(selected ? 1 : 0.75)
                // 💫 the chip pops on its own spring, independent of the row's rise —
                // `stagger == false` keeps it snapped to rest for the camera.
                .scaleEffect(appeared ? 1 : 0.6)
                .animation(stagger ? Motion.respecting(Motion.chipSpring) : nil, value: appeared)
            Text(item.title)
                .font(.orionGrotesk(13.5))
                .foregroundStyle(selected ? Color.orionText : Color.orionMist)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(item.meta)
                .font(.orionMono(10))
                .foregroundStyle(Color.orionMeta)
            if selected {
                Text("↵").font(.orionMono(10)).foregroundStyle(ink)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(rowPlate)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
        .onAppear {
            guard stagger else { appeared = true; return }  // 📸 snapshots skip the choreography
            withAnimation(Motion.stagger(index)) { appeared = true }
        }
    }

    /// 🪄 The selected row wears the one shared plate; everyone else stays glass.
    /// With a namespace, `matchedGeometryEffect` makes the plate glide instead of refading.
    @ViewBuilder private var rowPlate: some View {
        if selected {
            if let plate {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.orionViolet.opacity(0.09))
                    .matchedGeometryEffect(id: "plate", in: plate)
            } else {
                Color.orionViolet.opacity(0.09)
            }
        } else {
            Color.clear
        }
    }
}

// MARK: - Calc answer

/// 💎 The inline answer — the serif moment. Math, units, money, time answer as you type.
struct CalcAnswerView: View {
    @ObservedObject var store: Store
    /// 📸 The snapshot costume — `false` pins 05's reveal at its landed frame
    /// (`progress == 1`) instead of chasing the spring mid-flight.
    var stagger: Bool = true

    public var body: some View {
        if let a = calc(store.query) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                answerText(a.value)
                Spacer()
                Text("\(a.note) · ↵ copies")
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMeta)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 12)
            .contentShape(Rectangle())
            .onTapGesture { store.copyAnswer(a) }
        }
    }

    /// 05 On macOS 15+, the answer lifts itself out of the dark one glyph at a time
    /// via `RevealRenderer`; macOS 14 keeps the plain serif `Text` it always was.
    @ViewBuilder
    private func answerText(_ value: String) -> some View {
        if #available(macOS 15, *) {
            RevealingAnswerText(value: value, stagger: stagger)
        } else {
            Text(value)
                .font(.orionSerif(27))
                .foregroundStyle(Color.orionText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

/// ✨ 05 The macOS 15 half of the Oracle reveal — the serif answer's own `TextRenderer`
/// pass, keyed on the answer string so a fresh answer re-runs the cascade. Reduce
/// Motion (or the snapshot costume) skips straight to `progress == 1`: fully landed,
/// no cascade, nothing for a still camera to chase.
@available(macOS 15, *)
private struct RevealingAnswerText: View {
    let value: String
    var stagger: Bool = true
    @State private var progress: Double = 0

    var body: some View {
        Text(value)
            .font(.orionSerif(27))
            .foregroundStyle(Color.orionText)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .textRenderer(RevealRenderer(progress: progress))
            .task(id: value) {
                guard stagger, !Motion.reduced else { progress = 1; return }
                progress = 0
                withAnimation(.spring(response: 0.62)) { progress = 1 }
            }
    }
}

// MARK: - Agent card

/// 🌟 The agent card — a run lives where its row lived. Stream, progress, gate: same two keys.
struct AgentCard: View {
    @ObservedObject var store: Store
    /// 📸 Snapshot costume — every one-shot and loop below checks this before it plays.
    var stagger: Bool = true

    /// 💫 08 The approval ripple's one-shot instance — a fresh token gives it a fresh
    /// identity, so `GateRipple` gets to bloom-and-fade again on every approval.
    @State private var rippleToken: Int?
    /// 🟢 08 The brief green wash that floods the card the instant a gate opens.
    @State private var washOn = false
    /// ⛔️ 08 The gate line's strike-through, drawn once, the instant a gate is denied.
    @State private var strikeOn = false
    /// 🔷 12 Whether the iris overlay is still on stage — set the instant a gate opens,
    /// held true through its own exit animation, cleared only once that animation
    /// calls back. This is what lets the overlay outlive the very status change
    /// (`.waiting` → `.running`/`.failed`) that tells it to leave.
    @State private var irisActive = false

    public var body: some View {
        let r = store.run!
        let (_, phaseColor) = store.phase
        let (grammarText, grammarColor) = store.grammar
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Text("⌁").font(.orionMono(12)).foregroundStyle(phaseColor)
                Text(r.item.title)
                    .font(.orionGrotesk(13.5))
                    .foregroundStyle(Color.orionText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer()
                Text(String(format: "%.1fs", r.elapsed))
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMeta)
            }
            progressTrack(r, phaseColor)
            HStack {
                Text(stepLabel(r))
                Spacer()
                Text(r.item.cap)
            }
            .font(.orionMono(9.5))
            .foregroundStyle(Color.orionMeta)
            .padding(.bottom, 8)
            stream(r)
            hairline(r, ink: phaseColor)
            Text(grammarText)
                .font(.orionMono(10))
                .foregroundStyle(grammarColor)
                .padding(.top, 8)
                .padding(.bottom, 4)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        // 🟢 08 the wash floods from behind the ↵ keycap's corner, never intercepts a click
        .background(gateWash, alignment: .bottomLeading)
        .overlay(alignment: .bottomLeading) {
            if let rippleToken { GateRipple().id(rippleToken).offset(x: 4, y: -6).allowsHitTesting(false) }
        }
        // 🔷 12 the iris — hosted the instant a gate opens, and kept on stage through
        // its own exit animation even after `r.status` has already moved on.
        .overlay {
            if store.theatrics, irisActive || r.status == .waiting {
                IrisGateOverlay(status: r.status, toolName: r.item.cap, stagger: stagger) {
                    irisActive = false
                }
            }
        }
        .onChange(of: r.status) { old, new in
            if new == .waiting { irisActive = true }
            // 🚪 08 the gate just resolved — approve rings and washes, deny strikes through
            guard stagger, !Motion.reduced, old == .waiting else { return }
            if new == .running {
                rippleToken = (rippleToken ?? 0) + 1
                withAnimation(.easeOut(duration: 0.5)) { washOn = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(550))
                    withAnimation(.easeOut(duration: 0.4)) { washOn = false }
                }
            } else if new == .failed {
                withAnimation(.easeIn(duration: 0.32)) { strikeOn = true }
            }
        }
    }

    /// "step 2 of 3" while it moves, "done" when it lands.
    private func stepLabel(_ r: RunState) -> String {
        if r.status == .done { return "done" }
        if r.status == .failed { return "halted" }
        return "step \(min(r.step + 1, r.item.steps.count)) of \(r.item.steps.count)"
    }

    /// 🎚️ Progress: one hairline, one ember dot riding a spring. Steps as text, never as chrome.
    private func progressTrack(_ r: RunState, _ phaseColor: Color) -> some View {
        let px = progressX(r)
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.hairlineDim)
                Capsule().fill(phaseColor).opacity(0.75)
                    .frame(width: max(2, geo.size.width * px))
                Circle().fill(phaseColor).frame(width: 6, height: 6)
                    .shadow(color: phaseColor, radius: 5)
                    .offset(x: min(max(0, geo.size.width * px - 3), max(0, geo.size.width - 6)))
            }
        }
        .frame(height: 2)
        .padding(.vertical, 12)
        // 04 the dot rides a spring rather than the plain hairline ease it used to share
        .animation(Motion.respecting(.spring(response: 0.7, dampingFraction: 0.75)), value: px)
    }

    private func progressX(_ r: RunState) -> CGFloat {
        switch r.status {
        case .running, .waiting:
            return min(1, CGFloat(r.step) / max(CGFloat(r.item.steps.count), 1))
        case .done, .failed:
            return 1
        }
    }

    /// 📜 04 The stream — last five lines, mono, colored by fate, each one arriving with
    /// a rise-and-shimmer and (the gate line alone) a status-driven ink of its own.
    private func stream(_ r: RunState) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(r.lines) { l in
                StreamLineRow(line: l, ink: Self.lineInk(l, r.status), strike: l.kind == GATE && strikeOn, stagger: stagger)
                    .transition(Motion.reduced ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.bottom, 8)
        .animation(Motion.respecting(.spring(response: 0.3)), value: r.lines)
    }

    /// 🚪 08 The gate line alone follows the run's resolution — ember while waiting,
    /// agent green once approved, meta (paired with the strike-through) once denied.
    /// Every other line keeps whatever color `StreamLine` already gave it. A pure
    /// function of `(kind, status)`, tested directly so the mapping can't drift.
    static func lineInk(_ l: StreamLine, _ status: RunStatus) -> Color {
        guard l.kind == GATE else { return l.color }
        switch status {
        case .waiting: return .runGold
        case .running, .done: return .runLive
        case .failed: return .orionMeta
        }
    }

    /// The hairline beneath the stream. Theatrics on (and motion not reduced): 11 a
    /// plucked-string track that rings down on every fresh line, its dot riding the
    /// curve's own belly at the run's progress. Theatrics off: the original violet
    /// track with its live streaming glow, untouched, note for note.
    @ViewBuilder
    private func hairline(_ r: RunState, ink: Color) -> some View {
        if store.theatrics, !Motion.reduced {
            pluckedHairline(r, ink: ink)
        } else {
            plainHairline(r)
        }
    }

    /// 🌙 The pre-11 hairline — kept exactly as it always was for the non-theatrics path.
    private func plainHairline(_ r: RunState) -> some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(Color.orionViolet.opacity(0.10)).frame(height: 1)
            if stagger, !Motion.reduced, r.status == .running {
                TimelineView(.animation) { context in
                    GeometryReader { geo in
                        let period = 1.8
                        let t = context.date.timeIntervalSinceReferenceDate
                            .truncatingRemainder(dividingBy: period) / period
                        Capsule()
                            .fill(Color.orionViolet.opacity(0.6))
                            .frame(width: 46, height: 1.5)
                            .offset(x: CGFloat(t) * (geo.size.width + 46) - 46)
                    }
                }
                .frame(height: 1.5)
                .allowsHitTesting(false)
            }
        }
    }

    /// 🎻 11 The plucked hairline — the track itself rings down like a plucked string
    /// whenever a fresh line lands (`hard: true` for a gate or landing line — a bigger
    /// pull), and a small dot rides the curve's own belly at the run's own progress
    /// fraction. `stagger == false` (goldens) always renders the flat rest curve
    /// (`pluck == 0`) so a snapshot can never catch the driver mid-ring.
    private func pluckedHairline(_ r: RunState, ink: Color) -> some View {
        let trigger = Self.pluckTrigger(r.lines)
        let hard = Self.pluckIsHard(r.lines)
        let t = progressX(r)
        return GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            Group {
                if stagger {
                    PluckedStringDriver(trigger: trigger, hard: hard) { pluck in
                        pluckedTrack(pluck: pluck, t: t, rect: rect, ink: ink)
                    }
                } else {
                    pluckedTrack(pluck: 0, t: t, rect: rect, ink: ink)
                }
            }
        }
        .frame(height: 2)
    }

    /// The string itself plus the dot riding it — split out so both the live driver
    /// and the static (snapshot) rest frame share the exact same drawing code.
    private func pluckedTrack(pluck: CGFloat, t: CGFloat, rect: CGRect, ink: Color) -> some View {
        let dot = PluckedString.point(at: t, in: rect, pluck: pluck)
        return ZStack(alignment: .topLeading) {
            PluckedString(pluck: pluck).stroke(ink, lineWidth: 1)
            Circle().fill(ink).frame(width: 5, height: 5)
                .shadow(color: ink, radius: 3)
                .position(dot)
        }
    }

    /// 🎯 11 The plucked hairline's trigger token — a pure function of the line list,
    /// tested directly. `lines.count` alone repeats once the stream caps at five, so
    /// the last line's own id joins the mix — a fresh line always mints a fresh token,
    /// a repeat of the same lines never does.
    static func pluckTrigger(_ lines: [StreamLine]) -> Int {
        guard let last = lines.last else { return 0 }
        return lines.count &+ last.id.hashValue
    }

    /// 🪕 11 A gate line, or the line that lands the curtain (kind `GATE` or `2` — see
    /// `Model.swift`), pulls the string harder than an ordinary line.
    static func pluckIsHard(_ lines: [StreamLine]) -> Bool {
        guard let last = lines.last else { return false }
        return last.kind == GATE || last.kind == 2
    }

    /// 🟢 08 The approve wash — a green radial bloom from the ↵ keycap's corner, gone
    /// as quickly as it came.
    private var gateWash: some View {
        RadialGradient(colors: [Color.runLive.opacity(washOn ? 0.16 : 0), .clear],
                       center: .bottomLeading, startRadius: 4, endRadius: 240)
            .allowsHitTesting(false)
    }
}

/// 🔷 12 The iris gate — theatrics-on path for 08's waiting gate: the pane closes to
/// an octagonal aperture the moment a gate lands, breathes while it waits, and lights
/// the restricted capability in the opening. Approval blooms the iris back open (its
/// edge turning agent green) before the overlay lifts; denial pinches it shut. The
/// overlay's own exit animation outlives the status change that starts it — `onFinished`
/// is the cue for the host (`AgentCard`) to stop mounting it at all, mirroring the
/// palette's own dismiss-then-`orderOut` shape. `stagger == false` (goldens) always
/// holds the plain waiting radius: no breathing, no timeline, ever.
struct IrisGateOverlay: View {
    let status: RunStatus
    let toolName: String
    var stagger: Bool = true
    var onFinished: (() -> Void)?

    @State private var r: CGFloat = IrisAperture.waiting(in: .zero)
    @State private var edgeColor: Color = .runGold
    @State private var showQuestion = true
    /// The pane's own size, captured on appear so `.onChange(of: status)` — which
    /// fires outside the `GeometryReader` closure below — still knows where "open"
    /// and "closed" are.
    @State private var lastRect: CGRect?

    var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            ZStack {
                IrisAperture(r: r).fill(Color.orionPanel.opacity(0.94), style: FillStyle(eoFill: true))
                IrisAperture.edge(r: r, in: rect)
                    .stroke(edgeColor, lineWidth: 1.4)
                    .shadow(color: edgeColor, radius: 8)
                if showQuestion {
                    VStack(spacing: 4) {
                        Text("restricted")
                            .font(.orionMono(9.5))
                            .foregroundStyle(Color.orionMeta)
                        Text(toolName)
                            .font(.orionSerif(18))
                            .foregroundStyle(Color.inkEmber)
                    }
                }
            }
            .onAppear { settle(in: rect) }
        }
        .allowsHitTesting(false)
        .onChange(of: status) { _, new in
            guard let rect = lastRect else { onFinished?(); return }
            advance(new, in: rect)
        }
    }

    /// 🌬️ The entrance: the iris opens on `open`, eases to `waiting` on the summon
    /// spring, then breathes between `breathingLow` and `breathingHigh` forever — but
    /// only if the gate is still waiting once the entrance itself has landed.
    private func settle(in rect: CGRect) {
        lastRect = rect
        guard stagger, !Motion.reduced else {
            r = IrisAperture.waiting(in: rect)
            return
        }
        r = IrisAperture.open(in: rect)
        withAnimation(Motion.summonSpring, completionCriteria: .logicallyComplete) {
            r = IrisAperture.waiting(in: rect)
        } completion: {
            breathe()
        }
    }

    private func breathe() {
        guard stagger, !Motion.reduced, status == .waiting else { return }
        r = IrisAperture.breathingLow
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            r = IrisAperture.breathingHigh
        }
    }

    /// The verdict lands: approve blooms the iris open (edge green), deny pinches it
    /// shut — either way `onFinished` rings once the animation completes, so the host
    /// knows it may stop mounting this overlay.
    private func advance(_ new: RunStatus, in rect: CGRect) {
        guard stagger, !Motion.reduced else { onFinished?(); return }
        guard let target = Self.targetRadius(for: new, open: IrisAperture.open(in: rect)) else { return }
        showQuestion = false
        edgeColor = Self.edgeColor(for: new)
        let anim: Animation = new == .running ? Motion.summonSpring : .easeIn(duration: 0.52)
        withAnimation(anim, completionCriteria: .logicallyComplete) {
            r = target
        } completion: {
            onFinished?()
        }
    }
}

extension IrisGateOverlay {
    /// 🔷 12 Which radius a status transition animates *to* — `nil` means "no verdict
    /// yet, stay put." A pure function, tested directly so the iris's fate table can't
    /// drift out of step with the effects spec.
    static func targetRadius(for status: RunStatus, open: CGFloat) -> CGFloat? {
        switch status {
        case .running: return open
        case .failed: return IrisAperture.closed
        case .waiting, .done: return nil
        }
    }

    /// The edge light's colour once a verdict lands — agent green on approval, the
    /// gate's own gold everywhere else (denial speaks through the pinch itself).
    static func edgeColor(for status: RunStatus) -> Color {
        status == .running ? .runLive : .runGold
    }
}

/// 💫 08 One-shot approval ripple — blooms from the ↵ keycap and fades. A fresh
/// `.id()` per approval gives it a fresh `@State`, so it can play again and again.
private struct GateRipple: View {
    @State private var grown = false

    var body: some View {
        Circle()
            .stroke(Color.runLive, lineWidth: 1.4)
            .frame(width: 12, height: 12)
            .scaleEffect(grown ? 6 : 0.4)
            .opacity(grown ? 0 : 0.9)
            .onAppear {
                withAnimation(.easeOut(duration: 0.9)) { grown = true }
            }
    }
}

/// 🌊 04 One streamed line — timestamp, text, and (once, the instant it arrives) a
/// violet→ember light sweep crossing it while its ink cools from violet to its own
/// settled color. `stagger: false` (goldens) or Reduce Motion skips both and lands
/// straight on the settled rest frame — no sweep, no cooling, no surprises for the camera.
private struct StreamLineRow: View {
    let line: StreamLine
    let ink: Color
    /// ⛔️ 08 True only for the gate line, only after a denial — draws the strike.
    var strike: Bool = false
    var stagger: Bool = true

    @State private var settled: Bool
    @State private var sweepIn = false

    init(line: StreamLine, ink: Color, strike: Bool = false, stagger: Bool = true) {
        self.line = line
        self.ink = ink
        self.strike = strike
        self.stagger = stagger
        _settled = State(initialValue: !stagger || Motion.reduced)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(line.t).font(.orionMono(9.5)).foregroundStyle(Color.orionMeta)
            Text(line.text)
                .font(.orionMono(10.5))
                .foregroundStyle(settled ? ink : Color.orionViolet)
                .lineLimit(1)
                .overlay(sweep)
                .overlay(alignment: .leading) {
                    if strike {
                        Rectangle().fill(Color.orionMeta).frame(height: 1)
                            .scaleEffect(x: strike ? 1 : 0, anchor: .leading)
                    }
                }
                .animation(Motion.respecting(.spring(response: 0.5)), value: ink)
                .animation(Motion.respecting(.easeIn(duration: 0.32)), value: strike)
        }
        .task(id: line.id) {
            guard stagger, !Motion.reduced else { return }
            withAnimation(.easeOut(duration: 1.1).delay(0.2)) { settled = true }
            withAnimation(.easeOut(duration: 0.76)) { sweepIn = true }
        }
    }

    /// The light sweep — transparent → violet → ember → transparent, crossing once on arrival.
    @ViewBuilder private var sweep: some View {
        if stagger, !Motion.reduced {
            GeometryReader { geo in
                LinearGradient(
                    colors: [.clear, Color.orionViolet.opacity(0.22), Color.runHot.opacity(0.10), .clear],
                    startPoint: .leading, endPoint: .trailing
                )
                .frame(width: geo.size.width)
                .offset(x: sweepIn ? geo.size.width : -geo.size.width)
                .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Query field

/// ⌨️ The QueryField — an NSTextField in SwiftUI dress, because the keyboard grammar
/// (arrows, esc, enter) belongs to the product, not to whatever SwiftUI feels like today.
struct QueryField: NSViewRepresentable {
    @Binding var text: String
    var onKey: (Key) -> Void
    var focusToken: Int

    func makeNSView(context: Context) -> NSTextField {
        let f = NSTextField()
        f.placeholderString = "type to search"
        f.isBordered = false
        f.drawsBackground = false
        f.focusRingType = .none
        f.font = Foundry.grotesk(15)
        f.textColor = .orionTextNS
        f.usesSingleLineMode = true
        f.allowsEditingTextAttributes = false
        f.delegate = context.coordinator
        return f
    }

    func updateNSView(_ f: NSTextField, context: Context) {
        context.coordinator.parent = self
        // 🧹 only write when the truth differs — a same-value write would evict the caret
        if f.stringValue != text { f.stringValue = text }
        if context.coordinator.lastFocus != focusToken {
            context.coordinator.lastFocus = focusToken
            Task { @MainActor in
                f.window?.makeFirstResponder(f)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: QueryField
        var lastFocus = 0

        init(_ p: QueryField) { parent = p }

        func controlTextDidChange(_ obj: Notification) {
            guard let f = obj.object as? NSTextField else { return }
            parent.text = f.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.moveUp(_:)):
                parent.onKey(.up); return true
            case #selector(NSResponder.moveDown(_:)):
                parent.onKey(.down); return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.onKey(.esc); return true
            case #selector(NSResponder.insertNewline(_:)):
                parent.onKey(.enter); return true
            default:
                return false
            }
        }
    }
}
