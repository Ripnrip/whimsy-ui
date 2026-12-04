/**
 * 🎭 The Ripple Landing — The Palette Strikes the Water and Stills
 *
 * "The web reel rippled the desk behind the glass; the desk belongs to other
 *  apps, so the native cut ripples the glass itself — rings racing out from
 *  the centre, a shock of lilac and ember, a few specks thrown clear, and
 *  then nothing at all, which is the whole point."
 *
 * - The Spellbinding Museum Director of Motion
 *
 * See `docs/EFFECTS-SWIFT-NOTES.md` §10 (option 2: ripple the palette, not the desk).
 *
 * Why pure SwiftUI and not `.distortionEffect(ShaderLibrary…)`: the notes prefer a
 * Metal shader, but `swift build` (the CLI this repo ships with) only *copies* a
 * `.metal` resource into the bundle — it never compiles a `default.metallib`, so
 * `ShaderLibrary.bundle(.module)` finds no function at runtime (verified against
 * Xcode 26.6's toolchain). And even with a library, a shader effect can't rasterize
 * the palette's AppKit guests (`QueryField`'s NSTextField, `Veil`'s vibrancy). So the
 * water is drawn: a few concentric wave rings, a squash-and-settle of the panel, a
 * shock ring pair and five ember specks — every frame a pure function of one
 * `progress` value that SwiftUI tweens 0 → 1 over 900 ms and then lets go of.
 */

import SwiftUI

// MARK: - The curve

/// 🌊 RippleLanding — the arithmetic of one landing. Everything the effect draws is a
/// pure function of `progress` (0 → 1 across `duration`), so tests and goldens can
/// pin any frame without a display link.
public enum RippleLanding {
    /// ⏱️ The whole landing, start to stillness.
    public static let duration: Double = 0.9
    /// 🌋 Peak displacement, in the web reel's own unit (feDisplacementMap scale).
    public static let peak: Double = 46

    /// 📈 Amplitude envelope — 0 → 46 in the first 12%, then rings down to 0, the same
    /// shape the canvas's SMIL `values="0;48;19;6;0"` traced, compressed to 900 ms.
    /// Both ends are exactly 0, so the rest frame (before *and* after) is untouched glass.
    public static func amplitude(at progress: Double) -> Double {
        let keys: [(t: Double, a: Double)] = [(0, 0), (0.12, peak), (0.35, 18), (0.65, 5), (1, 0)]
        let p = effectsClamp(progress, 0, 1)
        for i in 1..<keys.count where p <= keys[i].t {
            let (t0, a0) = keys[i - 1]
            let (t1, a1) = keys[i]
            let u = (p - t0) / (t1 - t0)
            return a0 + (a1 - a0) * u
        }
        return 0
    }

    /// 🫧 The panel's squash-and-settle: a damped sine on the vertical scale, peaking near
    /// ±1.1% when the amplitude does. Returns the (x, y) scale pair — x leans the other way
    /// so the glass reads as displaced water, not a zoom.
    public static func wobble(at progress: Double) -> (x: CGFloat, y: CGFloat) {
        let a = amplitude(at: progress) / peak
        let s = sin(progress * 2 * .pi * 3.5) * 0.011 * a
        return (CGFloat(1 - s * 0.6), CGFloat(1 + s))
    }

    /// 💍 One wave ring's state: `radius` as a fraction of the panel's half-diagonal and the
    /// opacity it strokes with. Rings leave the centre 90 ms apart; each fades as it travels
    /// and with the envelope.
    public static func ring(_ index: Int, at progress: Double) -> (radius: CGFloat, opacity: Double) {
        let local = progress - Double(index) * 0.1
        guard local > 0, progress < 1 else { return (0, 0) }
        let travel = effectsClamp(local / 0.7, 0, 1)
        let fade = (1 - travel) * (amplitude(at: progress) / peak + 0.25)
        return (CGFloat(1 - pow(1 - travel, 2.2)) * 1.05, effectsClamp(fade * 0.55, 0, 1))
    }

    /// ⚡ The shock ring pair — lilac first (scale .15 → 2.8), ember a beat behind
    /// (.15 → 2.2), both gone by two-thirds of the landing, exactly once.
    public static func shock(ember: Bool, at progress: Double) -> (scale: CGFloat, opacity: Double) {
        let start = ember ? 0.04 : 0.0
        let span = ember ? 0.62 : 0.56
        let local = (progress - start) / span
        guard local > 0, local < 1 else { return (0.15, 0) }
        let eased = 1 - pow(1 - local, 3)
        let reach: CGFloat = ember ? 2.2 : 2.8
        let lift = min(local / 0.06, 1)  // 🌅 a quick flash up to full strength, then the long fade
        let peakOpacity = ember ? 0.5 : 0.85
        return (0.15 + (reach - 0.15) * CGFloat(eased), peakOpacity * lift * (1 - local))
    }

    /// ✨ The five specks thrown clear on impact — flight vector (pt), ink, size, and the
    /// launch point as a fraction of the panel's half-width from the centre.
    public static let specks: [(dx: CGFloat, dy: CGFloat, ink: Color, size: CGFloat, x: CGFloat)] = [
        (-60, -70, .inkEmber, 3, -0.42),
        (70, -60, .inkEmber, 3, 0.42),
        (-40, -110, .orionLilac, 2, -0.33),
        (50, -120, .orionLilac, 2, 0.33),
        (0, -140, .orionMist, 3, 0),
    ]

    /// 🎯 One speck's flight: travelled fraction and opacity. Flies for the first 55% of the
    /// landing on an ease-out, fading to nothing as it goes.
    public static func speck(at progress: Double) -> (travel: CGFloat, opacity: Double) {
        let local = progress / 0.55
        guard local > 0, local < 1 else { return (local >= 1 ? 1 : 0, 0) }
        return (CGFloat(1 - pow(1 - local, 3)), local < 0.05 ? local / 0.05 : 1 - local)
    }
}

// MARK: - The modifier

/// 🌊 RippleLandingEffect — wraps the palette surface. `progress` is the only animatable
/// knob: at exactly 0 or 1 it's an identity (no rings, no squash, nothing drawn), so the
/// landed palette and every golden render as if this modifier weren't there.
struct RippleLandingEffect: ViewModifier, Animatable {
    var progress: Double

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private var live: Bool { progress > 0 && progress < 1 }

    func body(content: Content) -> some View {
        let w = RippleLanding.wobble(at: progress)
        content
            .scaleEffect(x: w.x, y: w.y, anchor: UnitPoint(x: 0.5, y: 0.6))
            .overlay {
                if live { RippleWater(progress: progress).allowsHitTesting(false) }
            }
    }
}

/// 💧 The drawn water — wave rings clipped to the panel, the shock pair, the specks.
/// Lives only while a landing is in flight; at rest it isn't in the tree at all.
private struct RippleWater: View {
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            // 🎯 the surface carries 24pt side / 28pt bottom padding around the 620pt panel
            let panel = CGRect(x: 24, y: 0, width: max(size.width - 48, 0), height: max(size.height - 28, 0))
            let centre = CGPoint(x: panel.midX, y: panel.minY + panel.height * 0.45)
            ZStack {
                // 🌊 the rings race outward across the glass, clipped to the panel's body
                Canvas { ctx, _ in
                    let reach = (panel.width * panel.width + panel.height * panel.height).squareRoot() / 2
                    ctx.clip(to: Path(roundedRect: panel, cornerRadius: 16, style: .continuous))
                    for i in 0..<3 {
                        let r = RippleLanding.ring(i, at: progress)
                        guard r.opacity > 0.01 else { continue }
                        let rx = r.radius * reach
                        let ry = rx * 0.62  // 🫧 a little perspective — the water lies flat
                        let rect = CGRect(x: centre.x - rx, y: centre.y - ry, width: rx * 2, height: ry * 2)
                        ctx.stroke(Path(ellipseIn: rect),
                                   with: .color(Color.orionLilac.opacity(r.opacity)),
                                   lineWidth: 1.2)
                    }
                }

                // ⚡ the shock — lilac, then ember a beat behind
                shockRing(ember: false, centre: centre)
                shockRing(ember: true, centre: centre)

                // ✨ the specks, thrown clear once
                let s = RippleLanding.speck(at: progress)
                ForEach(0..<RippleLanding.specks.count, id: \.self) { i in
                    let sp = RippleLanding.specks[i]
                    Circle()
                        .fill(sp.ink)
                        .frame(width: sp.size, height: sp.size)
                        .shadow(color: sp.ink, radius: 3)
                        .position(x: centre.x + sp.x * panel.width * 0.5 + sp.dx * s.travel,
                                  y: centre.y + sp.dy * s.travel)
                        .opacity(s.opacity)
                }
            }
        }
    }

    private func shockRing(ember: Bool, centre: CGPoint) -> some View {
        let k = RippleLanding.shock(ember: ember, at: progress)
        return Ellipse()
            .stroke(ember ? Color.inkEmber.opacity(0.6) : Color.orionLilac.opacity(0.7), lineWidth: 1)
            .shadow(color: ember ? .clear : Color.orionLilac.opacity(0.25), radius: 10)
            .frame(width: 320, height: 200)
            .scaleEffect(k.scale)
            .position(centre)
            .opacity(k.opacity)
    }
}

extension View {
    /// 🌊 Applies the ripple landing at a fixed `progress` — 0 or 1 is the untouched rest frame.
    func rippleLanding(_ progress: Double) -> some View {
        modifier(RippleLandingEffect(progress: progress))
    }
}
