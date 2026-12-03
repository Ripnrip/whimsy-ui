//
//  CraneDropHero.swift
//  CraneDropHero
//
//  A warm stoneworks hero. An orange lattice crane swings its jib in and lowers
//  a stone block on a damped pendulum. The block settles into the missing O.
//  Scroll drops the scene onto a dark band: a marquee and counters.
//  Drag the hook to swing the block; release and it damps back and drops.
//  Reduce Motion seats the block and shows the final counts. The motion lives in CraneDropCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import CraneDropCore

/// A hero whose crane lowers a stone into the word.
///
/// ```swift
/// CraneDropHero(word: "ONYX", tagline: "Quarried, cut, and finished.",
///               marquee: ["MARBLE SLABS", "GRANITE", "LIMESTONE"],
///               stats: CraneStat.samples) { openYard() }
/// CraneDropHero(word: "ONYX", tagline: "Quarried, cut, and finished.") { Button("Visit") { go() } }
/// ```
///
/// The built-in button calls `onCTA`. Pass `cta` to replace that button.
/// VoiceOver reads the word, the tagline and the stat values, and offers Drop the stone.
public struct CraneDropHero<CTA: View>: View {
    private let word: String
    private let tagline: String
    private let marquee: [String]
    private let stats: [CraneStat]
    private let seed: UInt64
    private let onCTA: () -> Void
    private let customCTA: CTA?

    @State private var model: CraneDropModel
    @State private var lastDate: Date?
    @State private var seatedTick = 0
    @State private var dragKind: CraneDragKind?
    @State private var scrollAnchor = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        word: String = "ONYX",
        tagline: String = CraneTuning.tagline,
        marquee: [String] = CraneTuning.marquee,
        stats: [CraneStat] = CraneStat.samples,
        seed: UInt64 = CraneTuning.defaultSeed,
        onCTA: @escaping () -> Void = {}
    ) where CTA == EmptyView {
        self.word = word
        self.tagline = tagline
        self.marquee = marquee
        self.stats = stats
        self.seed = seed
        self.onCTA = onCTA
        customCTA = nil
        _model = State(initialValue: CraneDropModel(
            word: word, tagline: tagline, marquee: marquee, stats: stats, seed: seed
        ))
    }

    /// Replaces the built-in button. The crane, the word and the band stay.
    public init(
        word: String = "ONYX",
        tagline: String = CraneTuning.tagline,
        marquee: [String] = CraneTuning.marquee,
        stats: [CraneStat] = CraneStat.samples,
        seed: UInt64 = CraneTuning.defaultSeed,
        @ViewBuilder cta: () -> CTA
    ) {
        self.word = word
        self.tagline = tagline
        self.marquee = marquee
        self.stats = stats
        self.seed = seed
        onCTA = {}
        customCTA = cta()
        _model = State(initialValue: CraneDropModel(
            word: word, tagline: tagline, marquee: marquee, stats: stats, seed: seed
        ))
    }

    public var body: some View {
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - CraneTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - CraneTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: CraneTuning.sceneWidth, height: CraneTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .contentShape(Rectangle())
                    .gesture(drag(in: geo.size))
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(CraneHaptic(tick: seatedTick))
        .onAppear { _ = model.setReduceMotion(reduceMotion) }
        .onChange(of: reduceMotion) { _, on in _ = model.setReduceMotion(on) }
        .modifier(CraneAccess(
            label: model.accessibilityLabel,
            value: model.accessibilityValue,
            canDrop: model.canDrop,
            builtInButton: customCTA == nil,
            drop: dropStone,
            see: onCTA
        ))
    }

    private var scene: some View {
        let lift = model.heroLift
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                draw(&context)
            }
            .frame(width: CraneTuning.sceneWidth, height: CraneTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            if metalEnabled {
                CraneStoneShape()
                    .fill(rgb(CraneTuning.stone), style: FillStyle(eoFill: true))
                    .frame(width: CraneTuning.blockWidth * model.letterScale, height: CraneTuning.blockHeight * model.letterScale)
                    .modifier(CraneStoneShader(
                        enabled: true,
                        width: CraneTuning.blockWidth * model.letterScale,
                        height: CraneTuning.blockHeight * model.letterScale,
                        time: model.elapsed
                    ))
                    .blendMode(.overlay)
                    .opacity(0.55)
                    .position(x: model.blockCenter.x, y: model.blockCenter.y - lift)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            if let customCTA {
                customCTA
                    .position(x: model.ctaRect.midX, y: model.ctaRect.midY - lift)
                Color.clear
                    .frame(width: 4, height: 4)
                    .accessibilityElement()
                    .accessibilityLabel(model.accessibilityLabel)
                    .accessibilityValue(model.accessibilityValue)
                    .accessibilityHint(CraneTuning.accessibilityHint)
                    .accessibilityAction(named: Text(CraneTuning.dropAction)) { dropStone() }
            } else {
                Button(action: onCTA) {
                    Text(CraneTuning.ctaLabel)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(rgb(CraneTuning.paper))
                        .frame(width: CraneTuning.ctaWidth, height: CraneTuning.ctaHeight)
                        .background(rgb(CraneTuning.ink), in: Capsule())
                }
                .buttonStyle(.plain)
                .position(x: model.ctaRect.midX, y: model.ctaRect.midY - lift)
                .accessibilityHidden(true)
            }
        }
        .frame(width: CraneTuning.sceneWidth, height: CraneTuning.sceneHeight, alignment: .topLeading)
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / CraneTuning.sceneWidth, size.height / CraneTuning.sceneHeight)
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let lastDate else { return }
        let dt = now.timeIntervalSince(lastDate)
        let events = model.step(dt)
        if events.contains(.seated) { seatedTick += 1 }
    }

    private func dropStone() {
        let events = model.dropStone()
        if events.contains(.seated) { seatedTick += 1 }
    }

    private func drag(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let point = scenePoint(value.location, size: size)
                if dragKind == nil {
                    if model.hit(point) == .hook {
                        dragKind = .hook
                        model.beginDrag(at: point.x)
                    } else {
                        dragKind = .scroll
                        scrollAnchor = model.scroll
                    }
                }
                if dragKind == .hook {
                    model.drag(to: point.x)
                } else {
                    let travel = Double(value.translation.height) / 280
                    model.setScroll(scrollAnchor - travel)
                }
            }
            .onEnded { _ in
                if dragKind == .hook {
                    let events = model.endDrag()
                    if events.contains(.seated) { seatedTick += 1 }
                }
                dragKind = nil
            }
    }

    private func scenePoint(_ location: CGPoint, size: CGSize) -> Vec2 {
        let scale = Double(fitScale(in: size))
        let originX = (Double(size.width) - CraneTuning.sceneWidth * scale) / 2
        let originY = (Double(size.height) - CraneTuning.sceneHeight * scale) / 2
        let safe = max(scale, 0.0001)
        return Vec2((Double(location.x) - originX) / safe, (Double(location.y) - originY) / safe)
    }

    private func draw(_ context: inout GraphicsContext) {
        let width = CraneTuning.sceneWidth
        let height = CraneTuning.sceneHeight
        let paper = Path(CGRect(x: 0, y: 0, width: width, height: height))
        context.fill(
            paper,
            with: .linearGradient(
                Gradient(colors: [rgb(CraneTuning.backgroundTop), rgb(CraneTuning.backgroundBottom)]),
                startPoint: CGPoint(x: width / 2, y: 0),
                endPoint: CGPoint(x: width / 2, y: height)
            )
        )

        let lift = model.heroLift
        var hero = context
        hero.translateBy(x: 0, y: -lift)
        drawCrane(&hero)
        drawWord(&hero)
        drawBlock(&hero)
        drawCopy(&hero)
        drawBand(&context)
    }

    private func drawCrane(_ context: inout GraphicsContext) {
        let segments = model.segments
        stroke(segments, role: .mast, color: rgb(CraneTuning.orangeDark).opacity(0.35), width: 3.4, in: &context)
        stroke(segments, role: .jib, color: rgb(CraneTuning.orangeDark).opacity(0.35), width: 3.4, in: &context)
        stroke(segments, role: .mast, color: rgb(CraneTuning.orange), width: 2.15, in: &context)
        stroke(segments, role: .jib, color: rgb(CraneTuning.orange), width: 2.15, in: &context)
        stroke(segments, role: .cable, color: rgb(CraneTuning.orangeDark), width: 1.35, in: &context)
        stroke(segments, role: .hook, color: rgb(CraneTuning.orangeDark), width: 2.4, in: &context)

        let cab = Path(roundedRect: CGRect(x: CraneTuning.mastX - 8, y: CraneTuning.mastTopY, width: 26, height: 22), cornerRadius: 3)
        context.fill(cab, with: .color(rgb(CraneTuning.orangeDark)))
        context.fill(Path(CGRect(x: CraneTuning.mastX - 4, y: CraneTuning.mastTopY + 5, width: 8, height: 6)), with: .color(rgb(CraneTuning.paper).opacity(0.55)))
        context.fill(Path(CGRect(x: CraneTuning.mastX + 6, y: CraneTuning.mastTopY + 5, width: 8, height: 6)), with: .color(rgb(CraneTuning.paper).opacity(0.55)))

        let angle = model.jibAngle
        let tipX = CraneTuning.mastX + CraneMath.cos(angle) * -CraneTuning.counterLength
        let tipY = CraneTuning.mastTopY + CraneMath.sin(angle) * -CraneTuning.counterLength
        var weight = context
        weight.translateBy(x: tipX, y: tipY)
        weight.rotate(by: .radians(angle))
        weight.fill(Path(CGRect(x: -16, y: -7, width: 18, height: 16)), with: .color(rgb(CraneTuning.orangeDark)))
    }

    private func stroke(_ segments: [CraneSegment], role: CraneRole, color: Color, width: Double, in context: inout GraphicsContext) {
        var path = Path()
        for segment in segments where segment.role == role {
            path.move(to: CGPoint(x: segment.x1, y: segment.y1))
            path.addLine(to: CGPoint(x: segment.x2, y: segment.y2))
        }
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func drawWord(_ context: inout GraphicsContext) {
        for letter in model.letters where !letter.isStone {
            let text = Text(letter.glyph)
                .font(.system(size: 64 * model.letterScale, weight: .black))
                .foregroundStyle(rgb(CraneTuning.ink))
            context.draw(
                text,
                at: CGPoint(x: letter.rect.midX, y: letter.rect.midY + CraneTuning.capLift * model.letterScale),
                anchor: .center
            )
        }
    }

    private func drawBlock(_ context: inout GraphicsContext) {
        let center = model.blockCenter
        let slot = model.slot
        let dist = (center - slot).length
        let shadow = max(0, 1 - dist / 220)
        let scale = model.letterScale
        let width = CraneTuning.blockWidth * scale
        let height = CraneTuning.blockHeight * scale
        let holeRadius = CraneTuning.holeRadius * scale
        let corner = CraneTuning.blockCorner * scale
        var shade = Path()
        shade.addEllipse(in: CGRect(x: slot.x - width / 2 - (1 - shadow) * 6, y: slot.y + height / 2 + 2, width: width + (1 - shadow) * 12, height: 10))
        context.fill(shade, with: .color(Color(red: 0.16, green: 0.13, blue: 0.09).opacity(0.08 + shadow * 0.12)))
        var stone = Path()
        stone.addRoundedRect(
            in: CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height),
            cornerSize: CGSize(width: corner, height: corner)
        )
        stone.addEllipse(in: CGRect(
            x: center.x - holeRadius,
            y: center.y - holeRadius,
            width: holeRadius * 2,
            height: holeRadius * 2
        ))
        context.fill(
            stone,
            with: .linearGradient(
                Gradient(colors: [rgb(CraneTuning.stoneLight), rgb(CraneTuning.stone), rgb(CraneTuning.stoneEdge)]),
                startPoint: CGPoint(x: center.x - width / 2, y: center.y - height / 2),
                endPoint: CGPoint(x: center.x + width / 2, y: center.y + height / 2)
            ),
            style: FillStyle(eoFill: true)
        )
        var edge = Path()
        edge.addRoundedRect(
            in: CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height),
            cornerSize: CGSize(width: corner, height: corner)
        )
        context.stroke(edge, with: .color(rgb(CraneTuning.stoneEdge)), lineWidth: 1.4)
        var hole = Path()
        hole.addEllipse(in: CGRect(
            x: center.x - holeRadius,
            y: center.y - holeRadius,
            width: holeRadius * 2,
            height: holeRadius * 2
        ))
        context.stroke(hole, with: .color(rgb(CraneTuning.stoneEdge)), lineWidth: 1.4)

        var ring = Path()
        ring.addRoundedRect(
            in: CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height),
            cornerSize: CGSize(width: corner, height: corner)
        )
        ring.addEllipse(in: CGRect(x: center.x - holeRadius, y: center.y - holeRadius, width: holeRadius * 2, height: holeRadius * 2))
        var grain = context
        grain.clip(to: ring, style: FillStyle(eoFill: true))
        var veins = Path()
        for vein in model.veins {
            veins.move(to: CGPoint(x: center.x + vein.x0 * width, y: center.y + vein.y0 * height))
            veins.addLine(to: CGPoint(x: center.x + vein.x1 * width, y: center.y + vein.y1 * height))
        }
        grain.stroke(veins, with: .color(rgb(CraneTuning.stoneVein).opacity(0.85)), lineWidth: 1.3)
        var gloss = Path()
        gloss.move(to: CGPoint(x: center.x - width / 2 + 8 * scale, y: center.y - height / 2 + 8 * scale))
        gloss.addLine(to: CGPoint(x: center.x + width / 2 - 14 * scale, y: center.y - height / 2 + 8 * scale))
        context.stroke(gloss, with: .color(Color.white.opacity(0.45)), lineWidth: 1.5)
    }

    private func drawCopy(_ context: inout GraphicsContext) {
        let y = CraneTuning.wordTop + CraneTuning.cellHeight + CraneTuning.taglineGap
        let tagline = Text(model.tagline)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(rgb(CraneTuning.muted))
        context.draw(tagline, at: CGPoint(x: CraneTuning.sceneWidth / 2, y: y), anchor: .center)
    }

    private func drawBand(_ context: inout GraphicsContext) {
        let top = model.bandTop
        guard top < CraneTuning.sceneHeight - 0.5 else { return }
        let band = Path(CGRect(x: 0, y: top, width: CraneTuning.sceneWidth, height: CraneTuning.sceneHeight - top))
        context.fill(band, with: .color(rgb(CraneTuning.band)))
        context.fill(
            Path(CGRect(x: 0, y: top, width: CraneTuning.sceneWidth, height: 2)),
            with: .color(rgb(CraneTuning.orange))
        )
        let line = model.marqueeLine + " o "
        let period = model.marqueePeriod
        let offset = model.marqueeOffset
        var ticker = context
        ticker.clip(to: Path(CGRect(x: 16, y: top + 16, width: CraneTuning.sceneWidth - 32, height: 36)))
        drawRun(line, x: 16 - offset, y: top + 34, in: &ticker)
        drawRun(line, x: 16 - offset + period, y: top + 34, in: &ticker)

        let count = max(model.stats.count, 1)
        let column = CraneTuning.sceneWidth / Double(count)
        for (index, stat) in model.stats.enumerated() {
            let shown = Int(model.shown(stat).rounded())
            let cx = column * Double(index) + column / 2
            let number = Text("\(shown)\(stat.suffix)")
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(rgb(CraneTuning.bandInk))
            context.draw(number, at: CGPoint(x: cx, y: top + 118), anchor: .center)
            let label = Text(stat.label.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(rgb(CraneTuning.bandMuted))
            context.draw(label, at: CGPoint(x: cx, y: top + 154), anchor: .center)
        }
    }

    private func drawRun(_ text: String, x: Double, y: Double, in context: inout GraphicsContext) {
        let chars = Array(text)
        var cursor = x
        for (index, character) in chars.enumerated() {
            let advance = CraneWord.marqueeAdvance(character)
            let previous = index > 0 ? chars[index - 1] : nil
            let next = index + 1 < chars.count ? chars[index + 1] : nil
            if character == "o", previous == " ", next == " " {
                var dot = Path()
                dot.addEllipse(in: CGRect(x: cursor + advance / 2 - 3.2, y: y - 3.2, width: 6.4, height: 6.4))
                context.fill(dot, with: .color(rgb(CraneTuning.orange)))
            } else if character != " " {
                let glyph = Text(String(character))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(rgb(CraneTuning.bandInk))
                context.draw(glyph, at: CGPoint(x: cursor, y: y), anchor: .leading)
            }
            cursor += advance
        }
    }

    private func rgb(_ color: CraneRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

private struct CraneStoneShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let corner = rect.width * (CraneTuning.blockCorner / CraneTuning.blockWidth)
        path.addRoundedRect(in: rect, cornerSize: CGSize(width: corner, height: corner))
        let radius = rect.width * (CraneTuning.holeRadius / CraneTuning.blockWidth)
        path.addEllipse(in: CGRect(x: rect.midX - radius, y: rect.midY - radius, width: radius * 2, height: radius * 2))
        return path
    }
}

private enum CraneDragKind {
    case hook
    case scroll
}

private struct CraneHaptic: ViewModifier {
    var tick: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.sensoryFeedback(.impact(weight: .medium, intensity: 0.8), trigger: tick)
        } else {
            content
        }
    }
}

private struct CraneAccess: ViewModifier {
    var label: String
    var value: String
    var canDrop: Bool
    var builtInButton: Bool
    var drop: () -> Void
    var see: () -> Void

    func body(content: Content) -> some View {
        if builtInButton {
            labeled(content)
        } else {
            content.accessibilityElement(children: .contain)
        }
    }

    @ViewBuilder
    private func labeled(_ content: Content) -> some View {
        let base = content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityHint(CraneTuning.accessibilityHint)
        if canDrop {
            base
                .accessibilityAction(named: Text(CraneTuning.dropAction)) { drop() }
                .accessibilityAction(named: Text(CraneTuning.ctaLabel)) { see() }
        } else {
            base.accessibilityAction(named: Text(CraneTuning.ctaLabel)) { see() }
        }
    }
}

private struct CraneStoneShader: ViewModifier {
    var enabled: Bool
    var width: Double
    var height: Double
    var time: Double

    func body(content: Content) -> some View {
        if enabled {
            shaded(content)
        } else {
            content
        }
    }

    @ViewBuilder
    private func shaded(_ content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.colorEffect(
                ShaderLibrary.bundle(.module).craneStoneGrain(
                    .float2(Float(width), Float(height)),
                    .float(Float(time))
                )
            )
        } else {
            content
        }
    }
}

/// Gallery page. The crane builds ONYX, then the band counts the yard.
public struct CraneDropHeroDemo: View {
    public init() {}

    public var body: some View {
        CraneDropHero(
            word: "ONYX",
            tagline: CraneTuning.tagline,
            marquee: CraneTuning.marquee,
            stats: CraneStat.samples,
            onCTA: {}
        )
    }
}

#Preview("Crane drop hero") {
    CraneDropHeroDemo()
}
#endif
