//
//  HatchlingThemeMorph.swift
//  HatchlingThemeMorph
//
//  A creature-shop hero. A baby peeks from a cracked egg under a giant theme
//  word, with shell shards and gems drifting in parallax. The tab row morphs
//  the whole theme: the background wipes, the word slides, the creature
//  recolors with a squash and stretch, and the gems swap. Reduce Motion
//  crossfades and leaves the parallax and the bounce alone.
//  The wipe, the springs and the shard ring live in HatchlingThemeMorphCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import HatchlingThemeMorphCore

/// A hatchling whose egg, word and gems morph with the selected theme.
///
/// ```swift
/// HatchlingThemeMorph(selection: $theme)
/// HatchlingThemeMorph(themes: .samples, selection: $theme) { theme in
///     MyCreature(tint: theme.accent)
/// }
/// ```
///
/// Drag the hero to tilt the parallax. VoiceOver treats the hero as one
/// adjustable element and announces the theme name.
public struct HatchlingThemeMorph: View {
    @Binding private var selection: Int
    private let themes: [HatchTheme]
    private let seed: UInt64
    private let creature: ((HatchTheme) -> AnyView)?

    @State private var model: HatchlingModel
    @State private var lastDate: Date?
    @State private var ticks = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        themes: [HatchTheme] = .samples,
        selection: Binding<Int>,
        seed: UInt64 = HatchlingTuning.defaultSeed
    ) {
        self.themes = themes
        _selection = selection
        self.seed = seed
        self.creature = nil
        _model = State(initialValue: HatchlingModel(themes: themes, selection: selection.wrappedValue, seed: seed))
    }

    /// The egg, the word and the gems stay. `creature` replaces the built-in hatchling.
    public init<Content: View>(
        themes: [HatchTheme] = .samples,
        selection: Binding<Int>,
        seed: UInt64 = HatchlingTuning.defaultSeed,
        @ViewBuilder creature: @escaping (HatchTheme) -> Content
    ) {
        self.themes = themes
        _selection = selection
        self.seed = seed
        self.creature = { theme in AnyView(creature(theme)) }
        _model = State(initialValue: HatchlingModel(themes: themes, selection: selection.wrappedValue, seed: seed))
    }

    public var body: some View {
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - HatchlingTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - HatchlingTuning.sceneHeight * scale) / 2
                ZStack(alignment: .topLeading) {
                    backdrop(in: geo.size)
                    scene
                        .frame(width: HatchlingTuning.sceneWidth, height: HatchlingTuning.sceneHeight, alignment: .topLeading)
                        .scaleEffect(scale, anchor: .topLeading)
                        .offset(x: originX, y: originY)
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .contentShape(Rectangle())
                .gesture(drag(scale: scale, originX: originX, originY: originY))
                .simultaneousGesture(tap(scale: scale, originX: originX, originY: originY))
                .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(HatchlingHaptics(ticks: ticks))
        .onAppear {
            model.setReduceMotion(reduceMotion)
            if selection != model.selection { _ = model.select(selection) }
            publishClampedSelection()
        }
        .onChange(of: reduceMotion) { _, on in model.setReduceMotion(on) }
        .onChange(of: themes) { _, newThemes in
            model.setThemes(newThemes)
            publishClampedSelection()
        }
        .onChange(of: selection) { _, newValue in
            guard newValue != model.selection else { return }
            let events = model.select(newValue)
            if !events.isEmpty { ticks += 1 }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityValue(model.accessibilityValue)
        .accessibilityHint(HatchlingTuning.accessibilityHint)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: choose(model.selection + 1)
            case .decrement: choose(model.selection - 1)
            default: break
            }
        }
        .modifier(HatchlingThemeActions(themes: themes, choose: choose))
    }

    private var scene: some View {
        let frame = model.frame
        return ZStack(alignment: .topLeading) {
            words(frame)
            pieces(frame, far: true)
            egg(frame)
            hatchling(frame)
            pieces(frame, far: false)
            wordmark
            tabs(frame)
            caption
        }
        .frame(width: HatchlingTuning.sceneWidth, height: HatchlingTuning.sceneHeight, alignment: .topLeading)
    }

    private func backdrop(in size: CGSize) -> some View {
        let frame = model.frame
        return Canvas { context, canvasSize in
            let from = rgb(frame.backgroundFrom)
            let to = rgb(frame.backgroundTo)
            context.fill(Path(CGRect(origin: .zero, size: canvasSize)), with: .color(frame.wipes ? from : rgb(frame.backgroundMix)))
            guard frame.wipes else { return }
            let edge = canvasSize.width * frame.wipe
            context.fill(Path(CGRect(x: 0, y: 0, width: max(edge, 0), height: canvasSize.height)), with: .color(to))
            let band = min(42, max(edge, 0))
            if band > 1 && frame.wipe < 1 {
                let soft = CGRect(x: edge - band, y: 0, width: band, height: canvasSize.height)
                context.fill(Path(soft), with: .linearGradient(
                    Gradient(colors: [to.opacity(0), to]),
                    startPoint: CGPoint(x: soft.minX, y: 0),
                    endPoint: CGPoint(x: soft.maxX, y: 0)
                ))
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func words(_ frame: HatchlingFrame) -> some View {
        ZStack {
            ForEach(Array(frame.words.enumerated()), id: \.offset) { _, word in
                Text(word.text)
                    .font(.system(size: HatchlingTuning.wordBaseSize, weight: .black, design: .rounded))
                    .minimumScaleFactor(0.05)
                    .lineLimit(1)
                    .frame(width: HatchlingTuning.sceneWidth - HatchlingTuning.wordMargin * 2)
                    .foregroundStyle(rgb(word.color))
                    .opacity(word.opacity)
                    .position(x: word.center.x, y: word.center.y)
            }
        }
        .accessibilityHidden(true)
    }

    private func egg(_ frame: HatchlingFrame) -> some View {
        let egg = frame.egg
        let side = CGSize(width: HatchlingTuning.eggRadiusX * 2, height: HatchlingTuning.eggRadiusY * 2)
        return ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.10))
                .frame(width: side.width * 0.78, height: 42)
                .position(x: egg.center.x - frame.tilt.x * 0.08, y: egg.center.y + HatchlingTuning.shadowOffsetY + HatchlingTuning.eggRadiusY * 0.72)
            Ellipse()
                .fill(rgb(egg.shell))
                .overlay(Ellipse().stroke(rgb(egg.shade), lineWidth: 4.5))
                .frame(width: side.width, height: side.height)
                .modifier(HatchlingSheenShader(enabled: metalEnabled, size: side, tilt: frame.tilt))
                .overlay {
                    if !metalEnabled {
                        Ellipse()
                            .fill(Color.white.opacity(0.28))
                            .frame(width: 81, height: 42)
                            .offset(x: egg.highlight.x, y: egg.highlight.y)
                            .blur(radius: 1)
                    }
                }
                .clipShape(Ellipse())
                .position(x: egg.center.x, y: egg.center.y)
            crack(egg)
        }
        .accessibilityHidden(true)
    }

    private func crack(_ egg: HatchEggPose) -> some View {
        Path { path in
            guard let first = egg.crack.first else { return }
            path.move(to: CGPoint(x: first.x, y: first.y))
            for point in egg.crack.dropFirst() {
                path.addLine(to: CGPoint(x: point.x, y: point.y))
            }
        }
        .stroke(rgb(egg.shade), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func hatchling(_ frame: HatchlingFrame) -> some View {
        let pose = frame.creature
        if let creature {
            creature(model.theme)
                .frame(width: 210, height: 225)
                .scaleEffect(x: pose.scaleX, y: pose.scaleY)
                .position(x: pose.center.x, y: pose.center.y)
                .accessibilityHidden(true)
        } else {
            HatchlingCreature(pose: pose)
                .accessibilityHidden(true)
        }
    }

    private func pieces(_ frame: HatchlingFrame, far: Bool) -> some View {
        Canvas { context, _ in
            for shard in frame.shards where (shard.depth >= HatchlingTuning.farDepth) == far {
                drawShard(shard, in: &context)
            }
            for gem in frame.gems where (gem.depth >= HatchlingTuning.farDepth) == far {
                if gem.crossfade {
                    drawGem(gem, shape: gem.outgoingShape, scale: gem.scale, opacity: gem.outgoingOpacity, in: &context)
                    drawGem(gem, shape: gem.incomingShape, scale: gem.scale, opacity: gem.incomingOpacity, in: &context)
                } else {
                    drawGem(gem, shape: gem.shape, scale: gem.scale, opacity: 1, in: &context)
                }
            }
        }
        .frame(width: HatchlingTuning.sceneWidth, height: HatchlingTuning.sceneHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawShard(_ shard: HatchShardDraw, in context: inout GraphicsContext) {
        var path = Path()
        let points = placed(HatchlingTuning.shardLocal, center: Vec2(shard.x, shard.y), rotation: shard.rotation, scale: shard.size)
        guard let first = points.first else { return }
        path.move(to: CGPoint(x: first.x, y: first.y))
        for point in points.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: point.y)) }
        path.closeSubpath()
        context.fill(path, with: .color(rgb(shard.color)))
        context.stroke(path, with: .color(rgb(HatchlingTuning.shellShade).opacity(0.8)), lineWidth: 1.5)
    }

    private func drawGem(_ gem: HatchGemDraw, shape: Int, scale: Double, opacity: Double, in context: inout GraphicsContext) {
        guard opacity > 0.01 else { return }
        let tint = rgb(gem.tint).opacity(opacity)
        let center = Vec2(gem.x, gem.y)
        if shape == HatchGemShape.round.rawValue {
            let radius = gem.size * scale * 0.72
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(tint))
            context.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.7 * opacity)), lineWidth: 1.5)
            return
        }
        let local = HatchlingTuning.gemPolygon(HatchGemShape(rawValue: shape) ?? .crystal)
        var path = Path()
        let points = placed(local, center: center, rotation: gem.rotation, scale: gem.size * scale)
        guard let first = points.first else { return }
        path.move(to: CGPoint(x: first.x, y: first.y))
        for point in points.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: point.y)) }
        path.closeSubpath()
        context.fill(path, with: .color(tint))
        context.stroke(path, with: .color(Color.white.opacity(0.75 * opacity)), lineWidth: 1.5)
    }

    private func placed(_ local: [Vec2], center: Vec2, rotation: Double, scale: Double) -> [Vec2] {
        local.map { point in
            let turned = HatchlingMath.rotate(Vec2(point.x * scale, point.y * scale), by: rotation)
            return Vec2(center.x + turned.x, center.y + turned.y)
        }
    }

    private func tabs(_ frame: HatchlingFrame) -> some View {
        ZStack {
            ForEach(frame.tabs, id: \.index) { tab in
                RoundedRectangle(cornerRadius: tab.rect.height / 2, style: .continuous)
                    .fill(tab.selected ? rgb(tab.accent) : Color.white.opacity(0.48))
                    .overlay(
                        Text(tab.name)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(tab.selected ? Color.white : rgb(tab.accent))
                    )
                    .frame(width: tab.rect.width, height: tab.rect.height)
                    .position(x: tab.rect.midX, y: tab.rect.midY)
            }
        }
        .accessibilityHidden(true)
    }

    private var wordmark: some View {
        Text(HatchlingTuning.wordmark)
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .tracking(3.2)
            .foregroundStyle(rgb(HatchlingTuning.backgroundInk).opacity(0.72))
            .position(x: HatchlingTuning.sceneWidth / 2, y: HatchlingTuning.wordmarkY)
            .accessibilityHidden(true)
    }

    private var caption: some View {
        Text(HatchlingTuning.caption)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .tracking(1.6)
            .foregroundStyle(rgb(HatchlingTuning.backgroundInk).opacity(0.62))
            .position(x: HatchlingTuning.sceneWidth / 2, y: HatchlingTuning.captionY)
            .accessibilityHidden(true)
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / HatchlingTuning.sceneWidth, size.height / HatchlingTuning.sceneHeight)
    }

    private func scenePoint(_ point: CGPoint, scale: CGFloat, originX: CGFloat, originY: CGFloat) -> Vec2 {
        guard scale > 0 else { return .zero }
        return Vec2(Double((point.x - originX) / scale), Double((point.y - originY) / scale))
    }

    private func drag(scale: CGFloat, originX: CGFloat, originY: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                let start = scenePoint(value.startLocation, scale: scale, originX: originX, originY: originY)
                guard model.tabIndex(at: start) == nil else { return }
                model.setDrag(Vec2(
                    Double(value.translation.width) / Double(max(scale, 0.001)),
                    Double(value.translation.height) / Double(max(scale, 0.001))
                ))
            }
            .onEnded { _ in model.setDrag(nil) }
    }

    private func tap(scale: CGFloat, originX: CGFloat, originY: CGFloat) -> some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                let point = scenePoint(value.location, scale: scale, originX: originX, originY: originY)
                if let index = model.tabIndex(at: point) { choose(index) }
            }
    }

    /// A shorter theme list clamps the model. The binding has to follow, or the parent keeps an index the hero no longer shows.
    private func publishClampedSelection() {
        if selection != model.selection { selection = model.selection }
    }

    private func choose(_ index: Int) {
        let events = model.select(index)
        if selection != model.selection { selection = model.selection }
        if !events.isEmpty { ticks += 1 }
    }

    private func advance(to now: Date) {
        if let lastDate {
            _ = model.step(now.timeIntervalSince(lastDate))
        }
        lastDate = now
    }

    private func rgb(_ color: HatchRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// The built-in baby: a round body, blinking eyes, stubby wings and two horns.
private struct HatchlingCreature: View {
    var pose: HatchCreaturePose

    private let origin = CGPoint(x: 150, y: 140)

    var body: some View {
        ZStack {
            wing(sign: -1)
            wing(sign: 1)
            horn(HatchlingTuning.hornLeft)
            horn(HatchlingTuning.hornRight)
            Ellipse()
                .fill(rgb(pose.body))
                .frame(width: HatchlingTuning.bodyRX * 2, height: HatchlingTuning.bodyRY * 2)
                .position(x: origin.x, y: origin.y)
            Ellipse()
                .fill(rgb(pose.belly))
                .frame(width: HatchlingTuning.bellyRX * 2, height: HatchlingTuning.bellyRY * 2)
                .position(x: origin.x, y: origin.y + HatchlingTuning.bellyOffsetY)
            cheek(sign: -1)
            cheek(sign: 1)
            eye(sign: -1)
            eye(sign: 1)
            smile
        }
        .frame(width: 300, height: 280)
        .scaleEffect(x: pose.scaleX, y: pose.scaleY)
        .position(x: pose.center.x, y: pose.center.y)
    }

    private func wing(sign: Double) -> some View {
        Ellipse()
            .fill(rgb(pose.accent).opacity(0.92))
            .frame(width: HatchlingTuning.wingRX * 2, height: HatchlingTuning.wingRY * 2)
            .rotationEffect(.radians(sign * (-HatchlingTuning.wingRest) + sign * pose.wing))
            .position(x: origin.x + sign * HatchlingTuning.wingOffsetX, y: origin.y + HatchlingTuning.wingOffsetY)
    }

    private func horn(_ points: [Vec2]) -> some View {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: local(first))
            for point in points.dropFirst() { path.addLine(to: local(point)) }
            path.closeSubpath()
        }
        .fill(rgb(pose.accent))
    }

    private func cheek(sign: Double) -> some View {
        Ellipse()
            .fill(rgb(pose.accent).opacity(0.45))
            .frame(width: HatchlingTuning.cheekRadius * 2, height: HatchlingTuning.cheekRadius * 1.6)
            .position(
                x: origin.x + sign * HatchlingTuning.cheekOffsetX,
                y: origin.y + HatchlingTuning.cheekOffsetY
            )
    }

    private func eye(sign: Double) -> some View {
        let open = max(HatchlingTuning.blinkClosedScale, 1 - pose.blink)
        let height = HatchlingTuning.eyeRadius * 2 * open
        return ZStack {
            Ellipse()
                .fill(rgb(HatchlingTuning.eyeWhite))
                .frame(width: HatchlingTuning.eyeRadius * 2, height: height)
            Ellipse()
                .fill(rgb(HatchlingTuning.ink))
                .frame(width: HatchlingTuning.pupilRadius * 2, height: max(2, HatchlingTuning.pupilRadius * 2 * open))
                .offset(x: HatchlingTuning.pupilNudge, y: HatchlingTuning.pupilNudge * open)
            Circle()
                .fill(Color.white)
                .frame(width: 4.8, height: 4.8)
                .offset(x: -1.5, y: -2 * open)
                .opacity(pose.blink > 0.85 ? 0 : 1)
        }
        .position(
            x: origin.x + sign * HatchlingTuning.eyeOffsetX,
            y: origin.y + HatchlingTuning.eyeOffsetY
        )
    }

    private var smile: some View {
        Path { path in
            path.move(to: local(HatchlingTuning.smileStart))
            path.addQuadCurve(to: local(HatchlingTuning.smileEnd), control: local(HatchlingTuning.smileControl))
        }
        .stroke(rgb(HatchlingTuning.ink), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
    }

    private func local(_ point: Vec2) -> CGPoint {
        CGPoint(x: origin.x + point.x, y: origin.y + point.y)
    }

    private func rgb(_ color: HatchRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// Names each theme in the Actions rotor, so a switch does not depend on a swipe.
private struct HatchlingThemeActions: ViewModifier {
    var themes: [HatchTheme]
    var choose: (Int) -> Void

    func body(content: Content) -> some View {
        apply(AnyView(content), index: 0)
    }

    private func apply(_ content: AnyView, index: Int) -> AnyView {
        guard index < themes.count else { return content }
        let named = content.accessibilityAction(named: Text(themes[index].name)) { choose(index) }
        return apply(AnyView(named), index: index + 1)
    }
}

/// A light tick when the theme changes. Older systems keep the morph and skip the haptic.
private struct HatchlingHaptics: ViewModifier {
    var ticks: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.sensoryFeedback(.selection, trigger: ticks)
        } else {
            content
        }
    }
}

/// The stitchable eggshell when it can load. Otherwise the ellipse keeps the Canvas highlight.
private struct HatchlingSheenShader: ViewModifier {
    var enabled: Bool
    var size: CGSize
    var tilt: Vec2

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
                ShaderLibrary.bundle(.module).hatchlingSheen(
                    .float2(Float(size.width), Float(size.height)),
                    .float(Float(tilt.x)),
                    .float(Float(tilt.y))
                )
            )
        } else {
            content
        }
    }
}

/// Gallery page. Starts on Ember.
public struct HatchlingThemeMorphDemo: View {
    @State private var selection = 0

    public init() {}

    public var body: some View {
        HatchlingThemeMorph(selection: $selection)
    }
}
#endif
