/**
 * 🎭 The Mark — Ring, Belt, and the Rupturing Star, on Four Planes
 *
 * "The app icon, taken apart into depth: a nebula that barely drifts, a ring,
 *  the belt, and the star that moves most of all. The pointer parts the layers;
 *  arrival makes the star glint — once, and then it is just a mark again."
 *
 * - The Spellbinding Museum Director of Insignia
 *
 * See `docs/EFFECTS-SWIFT-NOTES.md` §07. Geometry is the app icon's own 1024-unit vector
 * (site/index.html, `bundle/mint-icon.swift`). The web canvas cycled its glints on a
 * 2.4s interval forever; here every glint is a one-shot — on open, and on hover-enter —
 * so a quiet About panel costs a quiet CPU.
 */

import SwiftUI

// MARK: - Parallax arithmetic

/// 🪟 MarkParallax — the pointer-to-depth math, pure and testable.
public enum MarkParallax {
    /// 🌌 The four planes, back to front: nebula, ring, belt, star.
    public static let depths: [CGFloat] = [0.25, 0.6, 1.0, 1.5]
    /// 📏 Full-deflection travel at depth 1 — the canvas's 14px on a 300px mark, scaled.
    public static func travel(size: CGFloat) -> CGFloat { 14 * size / 300 }

    /// 🎯 A hover location → the pointer in -1...1 on both axes (centre is 0,0), clamped.
    public static func normalized(_ location: CGPoint, in size: CGSize) -> CGPoint {
        guard size.width > 0, size.height > 0 else { return .zero }
        return CGPoint(x: effectsClamp(location.x / size.width * 2 - 1, -1, 1),
                       y: effectsClamp(location.y / size.height * 2 - 1, -1, 1))
    }

    /// ↔️ One plane's offset — the pointer times its depth times the travel.
    public static func offset(pointer: CGPoint, depth: CGFloat, size: CGFloat) -> CGSize {
        let t = travel(size: size) * depth
        return CGSize(width: pointer.x * t, height: pointer.y * t)
    }

    /// 🧭 The whole mark's tilt in degrees — 6° about x against the pointer's y, 8° about y
    /// with its x, exactly as the canvas's `rotateX(-dy·6) rotateY(dx·8)`.
    public static func tilt(_ pointer: CGPoint) -> (x: Double, y: Double) {
        (Double(-pointer.y) * 6, Double(pointer.x) * 8)
    }
}

// MARK: - Glint arithmetic

/// ✨ MarkGlint — the three glints as pure curves of their own 0 → 1 progress. Every curve
/// is exactly at rest at both ends, so a glint that isn't playing draws the plain mark.
public enum MarkGlint {
    /// ⏱️ How long each one-shot plays.
    public static let flareDuration: Double = 1.0
    public static let sweepDuration: Double = 1.1
    public static let beltDuration: Double = 0.8
    /// 🎼 The belt's three twinkles, 140ms apart.
    public static let beltGap: Double = 0.14

    static func easeOut(_ t: Double) -> Double { 1 - pow(1 - t, 3) }
    static func easeInOut(_ t: Double) -> Double { t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }

    /// 🌟 The star's flare — up to 1.32× by 30% of its 0.9s, then home again.
    public static func flareScale(_ p: Double) -> CGFloat {
        let t = p * flareDuration / 0.9
        guard t > 0, t < 1 else { return 1 }
        if t < 0.3 { return CGFloat(1 + 0.32 * easeOut(t / 0.3)) }
        return CGFloat(1.32 - 0.32 * easeInOut((t - 0.3) / 0.7))
    }

    /// ✚ The spark cross — grows to 1.6×, turns 90°, flashes in by 35% and fades out.
    public static func spark(_ p: Double) -> (scale: CGFloat, rotation: Double, opacity: Double) {
        guard p > 0, p < 1 else { return (0, 0, 0) }
        let e = easeOut(p)
        return (CGFloat(1.6 * e), 90 * e, p < 0.35 ? p / 0.35 : 1 - (p - 0.35) / 0.65)
    }

    /// ⭕️ The flare's halo — .8 → 1.5×, peaking at .8 opacity 40% in.
    public static func halo(_ p: Double) -> (scale: CGFloat, opacity: Double) {
        guard p > 0, p < 1 else { return (0.8, 0) }
        return (CGFloat(0.8 + 0.7 * easeOut(p)), p < 0.4 ? 0.8 * p / 0.4 : 0.8 * (1 - (p - 0.4) / 0.6))
    }

    /// 💫 The ring sweep — a 5% arc of light rotating once (-40° → 320°).
    public static func sweep(_ p: Double) -> (rotation: Double, opacity: Double) {
        guard p > 0, p < 1 else { return (-40, 0) }
        return (-40 + 360 * easeInOut(p), p < 0.2 ? p / 0.2 : 1 - (p - 0.2) / 0.8)
    }

    /// 🎐 Belt star `index`'s twinkle — 1 → 1.7 → 1 over 0.52s, each 140ms after the last.
    public static func beltScale(_ p: Double, index: Int) -> CGFloat {
        let local = (p * beltDuration - Double(index) * beltGap) / 0.52
        guard p > 0, p < 1, local > 0, local < 1 else { return 1 }
        return CGFloat(1 + 0.7 * sin(.pi * local))
    }

    /// 🔁 Which glint a hover-enter fires — the three take turns.
    public enum Kind: Int, CaseIterable { case flare, sweep, belt }
    public static func next(after k: Kind?) -> Kind {
        guard let k else { return .flare }
        return Kind(rawValue: (k.rawValue + 1) % Kind.allCases.count) ?? .flare
    }
}

// MARK: - The art

/// 🎨 MarkArt — the mark drawn at one frozen instant: pointer, and each glint's progress.
/// `Animatable`, so SwiftUI tweens all five numbers and the curves above do the rest.
struct MarkArt: View, Animatable {
    var size: CGFloat
    var pointer: CGPoint
    var flare: Double
    var sweep: Double
    var belt: Double

    nonisolated var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<Double, AnimatablePair<Double, Double>>> {
        get { AnimatablePair(AnimatablePair(pointer.x, pointer.y), AnimatablePair(flare, AnimatablePair(sweep, belt))) }
        set {
            pointer = CGPoint(x: newValue.first.first, y: newValue.first.second)
            flare = newValue.second.first
            sweep = newValue.second.second.first
            belt = newValue.second.second.second
        }
    }

    private static let star = Color.inkEmber
    private static let violet = Color(hex: 0xb28bff)

    var body: some View {
        let tilt = MarkParallax.tilt(pointer)
        let corner = size * 68 / 300
        ZStack {
            Color.orionVoid
            plane(0) { ctx in nebula(&ctx) }.scaleEffect(1.08)
            plane(1) { ctx in ring(&ctx) }
            plane(2) { ctx in beltStars(&ctx) }
            plane(3) { ctx in starburst(&ctx) }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous)
            .strokeBorder(Color.orionMist.opacity(0.14), lineWidth: 1))
        .shadow(color: .black.opacity(0.6), radius: 26, y: 18)
        .rotation3DEffect(.degrees(tilt.x), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
        .rotation3DEffect(.degrees(tilt.y), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }

    /// 🪟 One depth plane — a Canvas in icon units (1024), offset by its parallax.
    private func plane(_ i: Int, draw: @escaping (inout GraphicsContext) -> Void) -> some View {
        let k = size / 1024
        return Canvas { ctx, _ in
            ctx.scaleBy(x: k, y: k)
            draw(&ctx)
        }
        .frame(width: size, height: size)
        .offset(MarkParallax.offset(pointer: pointer, depth: MarkParallax.depths[i], size: size))
    }

    private func nebula(_ ctx: inout GraphicsContext) {
        let all = Path(CGRect(x: 0, y: 0, width: 1024, height: 1024))
        ctx.fill(all, with: .radialGradient(
            Gradient(colors: [Self.violet.opacity(0.26), Self.violet.opacity(0)]),
            center: CGPoint(x: 287, y: 225), startRadius: 0, endRadius: 640))
        ctx.fill(all, with: .radialGradient(
            Gradient(colors: [Self.star.opacity(0.18), Self.star.opacity(0)]),
            center: CGPoint(x: 758, y: 819), startRadius: 0, endRadius: 563))
    }

    private func ring(_ ctx: inout GraphicsContext) {
        let c = CGPoint(x: 512, y: 512)
        let circle = Path(ellipseIn: CGRect(x: 232, y: 232, width: 560, height: 560))
        ctx.drawLayer { l in
            l.addFilter(.shadow(color: Color.orionMist.opacity(0.35), radius: 6))
            l.stroke(circle, with: .linearGradient(
                Gradient(stops: [.init(color: Self.star, location: 0), .init(color: Self.violet, location: 0.38),
                                 .init(color: .orionMist, location: 0.66), .init(color: Self.star, location: 1)]),
                startPoint: CGPoint(x: 1024, y: 0), endPoint: CGPoint(x: 0, y: 1024)), lineWidth: 44)
        }
        let s = MarkGlint.sweep(sweep)
        guard s.opacity > 0 else { return }
        var arc = Path()
        arc.addRelativeArc(center: c, radius: 280, startAngle: .degrees(s.rotation), delta: .degrees(18.4))
        ctx.drawLayer { l in
            l.opacity = s.opacity
            l.addFilter(.blur(radius: 2))
            l.stroke(arc, with: .color(.white), style: StrokeStyle(lineWidth: 44, lineCap: .round))
        }
    }

    private func beltStars(_ ctx: inout GraphicsContext) {
        let dots: [(CGPoint, CGFloat)] = [(CGPoint(x: 420, y: 604), 15), (CGPoint(x: 512, y: 512), 21), (CGPoint(x: 604, y: 420), 15)]
        for (i, (c, r)) in dots.enumerated() {
            let sc = MarkGlint.beltScale(belt, index: i)
            let rr = r * sc
            let dot = Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2))
            ctx.drawLayer { l in
                if i == 1 { l.addFilter(.shadow(color: Color.orionMist.opacity(0.8), radius: 12)) }
                // 🔆 brightness rides the scale — the twinkle whitens as it swells
                let lift = Double((sc - 1) / 0.7)
                l.fill(dot, with: .color(Color.orionMist))
                if lift > 0 { l.fill(dot, with: .color(.white.opacity(0.7 * lift))) }
            }
        }
    }

    private func starburst(_ ctx: inout GraphicsContext) {
        let c = CGPoint(x: 716, y: 308)
        let h = MarkGlint.halo(flare)
        if h.opacity > 0 {
            let r = 120 * h.scale
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                       with: .color(Self.star.opacity(h.opacity)), lineWidth: 3)
        }
        var star = Path()
        star.move(to: CGPoint(x: 716, y: 224))
        star.addQuadCurve(to: CGPoint(x: 800, y: 308), control: CGPoint(x: 759, y: 265))
        star.addQuadCurve(to: CGPoint(x: 716, y: 392), control: CGPoint(x: 759, y: 351))
        star.addQuadCurve(to: CGPoint(x: 632, y: 308), control: CGPoint(x: 673, y: 351))
        star.addQuadCurve(to: CGPoint(x: 716, y: 224), control: CGPoint(x: 673, y: 265))
        star.closeSubpath()
        let f = MarkGlint.flareScale(flare)
        let grow = CGAffineTransform(translationX: c.x, y: c.y).scaledBy(x: f, y: f).translatedBy(x: -c.x, y: -c.y)
        ctx.drawLayer { l in
            l.addFilter(.shadow(color: Self.star.opacity(0.6), radius: 26))
            l.fill(star.applying(grow), with: .color(Self.star))
        }
        let sp = MarkGlint.spark(flare)
        guard sp.opacity > 0 else { return }
        var cross = Path()
        cross.move(to: CGPoint(x: 0, y: -140)); cross.addLine(to: CGPoint(x: 0, y: 140))
        cross.move(to: CGPoint(x: -140, y: 0)); cross.addLine(to: CGPoint(x: 140, y: 0))
        let spin = CGAffineTransform(translationX: c.x, y: c.y)
            .rotated(by: CGFloat(sp.rotation * .pi / 180)).scaledBy(x: sp.scale, y: sp.scale)
        ctx.stroke(cross.applying(spin), with: .color(.white.opacity(0.9 * sp.opacity)),
                   style: StrokeStyle(lineWidth: 6, lineCap: .round))
    }
}

// MARK: - The live mark

/// ✶ OrionMarkView — the mark with its pointer and its glints wired up. Hover parts the
/// planes (`.onContinuousHover`, a short interactive spring — settles, never loops);
/// arriving fires one glint, the first appearance fires all three. `stagger: false`
/// (goldens) and Reduce Motion hold the plain, centred mark.
public struct OrionMarkView: View {
    var size: CGFloat
    var stagger: Bool

    @State private var pointer: CGPoint = .zero
    @State private var flare: Double = 0
    @State private var sweep: Double = 0
    @State private var belt: Double = 0
    @State private var hovering = false
    @State private var lastGlint: MarkGlint.Kind?

    public init(size: CGFloat = 196, stagger: Bool = true) {
        self.size = size
        self.stagger = stagger
    }

    private var live: Bool { stagger && !Motion.reduced }

    public var body: some View {
        MarkArt(size: size, pointer: pointer, flare: flare, sweep: sweep, belt: belt)
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .onContinuousHover(coordinateSpace: .local) { phase in
                guard live else { return }
                switch phase {
                case .active(let location):
                    let p = MarkParallax.normalized(location, in: CGSize(width: size, height: size))
                    withAnimation(.interactiveSpring(response: 0.16, dampingFraction: 0.86)) { pointer = p }
                    if !hovering {
                        hovering = true
                        let k = MarkGlint.next(after: lastGlint)
                        lastGlint = k
                        fire(k)
                    }
                case .ended:
                    hovering = false
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { pointer = .zero }
                }
            }
            .onAppear {
                guard live else { return }
                // 🎆 opening night: all three, staggered — flare, sweep, then the belt
                fire(.flare)
                fire(.sweep, delay: 0.18)
                fire(.belt, delay: 0.42)
                lastGlint = .belt
            }
    }

    /// ✨ One glint, one tween, then back to 0 silently. A glint already in flight isn't
    /// restarted — it simply finishes.
    private func fire(_ kind: MarkGlint.Kind, delay: Double = 0) {
        switch kind {
        case .flare:
            guard flare == 0 else { return }
            play(MarkGlint.flareDuration, delay, { flare = 1 }, { flare = 0 })
        case .sweep:
            guard sweep == 0 else { return }
            play(MarkGlint.sweepDuration, delay, { sweep = 1 }, { sweep = 0 })
        case .belt:
            guard belt == 0 else { return }
            play(MarkGlint.beltDuration, delay, { belt = 1 }, { belt = 0 })
        }
    }

    private func play(_ duration: Double, _ delay: Double, _ go: () -> Void, _ reset: @escaping () -> Void) {
        withAnimation(.linear(duration: duration).delay(delay), completionCriteria: .logicallyComplete) {
            go()
        } completion: {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { reset() }
        }
    }
}

// MARK: - The About panel

/// 🎟️ AboutView — the program note: the mark, a line of serif, the version. Lives in its
/// own non-key panel (see `main.swift`) so the palette never loses the keyboard to it.
public struct AboutView: View {
    var stagger: Bool
    var info: [String: Any]?
    var onClose: (() -> Void)?

    public init(stagger: Bool = true, info: [String: Any]? = Bundle.main.infoDictionary,
                onClose: (() -> Void)? = nil) {
        self.stagger = stagger
        self.info = info
        self.onClose = onClose
    }

    public static let size = CGSize(width: 580, height: 300)

    /// 🏷️ The version line — from the bundle's Info.plist when Orion wears its .app
    /// costume, an honest "dev build" when it runs bare from `.build/`.
    public static func versionLine(_ info: [String: Any]?) -> String {
        guard let v = info?["CFBundleShortVersionString"] as? String, !v.isEmpty else {
            return "dev build · no Info.plist"
        }
        if let b = info?["CFBundleVersion"] as? String, !b.isEmpty { return "v\(v) · build \(b)" }
        return "v\(v)"
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 34) {
            OrionMarkView(size: 196, stagger: stagger)
            VStack(alignment: .leading, spacing: 12) {
                (Text("THE MARK · ").foregroundStyle(Color.orionMeta) + Text("ORION").foregroundStyle(Color.inkEmber))
                    .font(.orionMono(10))
                    .kerning(2.4)
                Text("Ring, belt, and the rupturing star, on four planes.")
                    .font(.orionSerif(28))
                    .italic()
                    .foregroundStyle(Color.orionLilac)
                    .fixedSize(horizontal: false, vertical: true)
                Text("A launcher that stays dark until it's called.")
                    .font(.orionGrotesk(13))
                    .foregroundStyle(Color.orionMeta)
                Spacer(minLength: 0)
                Text(Self.versionLine(info))
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMist)
                Text("Binary Bros")
                    .font(.orionMono(10))
                    .foregroundStyle(Color.orionMeta)
            }
            .frame(maxHeight: 196, alignment: .topLeading)
        }
        .padding(.horizontal, 40)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.orionVoid)
                RadialGradient(colors: [Color(hex: 0xb28bff).opacity(0.08), .clear],
                               center: UnitPoint(x: 0.3, y: 0.5), startRadius: 0, endRadius: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1)
            }
        }
        .overlay(alignment: .topTrailing) {
            if let onClose {
                Button(action: onClose) {
                    Text("close ×")
                        .font(.orionMono(10))
                        .foregroundStyle(Color.orionMeta)
                        .padding(10)
                }
                .buttonStyle(.plain)
                .padding(6)
            }
        }
    }
}
