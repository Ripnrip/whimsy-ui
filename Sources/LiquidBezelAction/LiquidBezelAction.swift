//
//  LiquidBezelAction.swift
//  LiquidBezelAction
//
//  An iPhone Action Button press that feels liquid. The bezel bulges, a goo
//  neck pulls a white pill out beside the button, then the neck thins and
//  snaps. Repeat presses morph the pill. A hold fills a ring and commits.
//  Reduce Motion fades the pill at scale 0.97 with no goo. Motion lives in
//  LiquidBezelActionCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import LiquidBezelActionCore

/// Phone-frame Action Button with a liquid bezel popover.
///
/// ```swift
/// LiquidBezelActionView()
/// LiquidBezelActionView(modes: LiquidBezelMode.defaults, configuration: $config) { mode in
///     print(mode.title)
/// }
/// ```
///
/// A short press presents or cycles the mode. A hold fills a ring and commits.
/// `onSelect` fires when a mode is presented, cycled, or confirmed.
public struct LiquidBezelActionView<Content: View>: View {
    private let modes: [LiquidBezelMode]
    @Binding private var configuration: LiquidBezelConfiguration
    private let onSelect: (LiquidBezelMode) -> Void
    private let content: (LiquidBezelMode) -> Content

    @State private var model: LiquidBezelModel
    @State private var lastDate: Date?
    @State private var pressTick = 0
    @State private var modeTick = 0
    @State private var dragStart: CGPoint?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    public init(
        modes: [LiquidBezelMode] = LiquidBezelMode.defaults,
        configuration: Binding<LiquidBezelConfiguration> = .constant(.default),
        onSelect: @escaping (LiquidBezelMode) -> Void = { _ in },
        @ViewBuilder content: @escaping (LiquidBezelMode) -> Content
    ) {
        self.modes = modes
        _configuration = configuration
        self.onSelect = onSelect
        self.content = content
        _model = State(initialValue: LiquidBezelModel(modes: modes, configuration: configuration.wrappedValue))
    }

    public var body: some View {
        let running = model.needsClock
        TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - LiquidBezelTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - LiquidBezelTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: LiquidBezelTuning.sceneWidth, height: LiquidBezelTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .contentShape(Rectangle())
                    .gesture(press(scale: scale, originX: originX, originY: originY))
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.85), trigger: pressTick)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: modeTick)
        .onAppear {
            model.setModes(modes)
            model.setConfiguration(configuration)
            model.setReduceMotion(systemReduceMotion || configuration.reduceMotion)
        }
        .onChange(of: systemReduceMotion) { _, on in
            model.setReduceMotion(on || configuration.reduceMotion)
        }
        .onChange(of: configuration) { _, next in
            model.setConfiguration(next)
            model.setReduceMotion(systemReduceMotion || next.reduceMotion)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityValue(model.accessibilityValue)
        .accessibilityHint(LiquidBezelTuning.accessibilityHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { activate() }
    }

    private var scene: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                drawPhone(&context)
            }
            .frame(width: LiquidBezelTuning.sceneWidth, height: LiquidBezelTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            goo
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            pillContent
                .allowsHitTesting(false)

            islandGlyph
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(width: LiquidBezelTuning.sceneWidth, height: LiquidBezelTuning.sceneHeight, alignment: .topLeading)
    }

    @ViewBuilder private var goo: some View {
        if model.reduceMotion || model.displayedProgress < 0.01 {
            EmptyView()
        } else {
            Canvas { context, _ in
                drawGoo(&context)
            }
            .frame(width: LiquidBezelTuning.sceneWidth, height: LiquidBezelTuning.sceneHeight)
        }
    }

    private var pillContent: some View {
        let pose = model.pill
        let morphing = model.phase == .morphing
        return ZStack {
            if pose.opacity > 0.02 {
                RoundedRectangle(cornerRadius: pose.corner, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
                    .frame(width: pose.width, height: pose.height)
                    .overlay {
                        pillLabels(morphing: morphing)
                    }
                    .overlay {
                        if model.holdFill > 0.01 {
                            holdRing(pose)
                        }
                    }
                    .scaleEffect(pose.scale, anchor: UnitPoint(x: pose.anchorX, y: pose.anchorY))
                    .opacity(pose.opacity)
                    .position(x: pose.x + pose.width / 2, y: pose.y + pose.height / 2)
                    .accessibilityHidden(true)
            }
        }
    }

    private func pillLabels(morphing: Bool) -> some View {
        let outgoing = model.previousMode
        let incoming = model.mode
        let t = model.morph
        return HStack(spacing: 10) {
            ZStack {
                modeIcon(outgoing)
                    .opacity(morphing ? 1 - t : 0)
                    .blur(radius: morphing ? LiquidBezelTuning.morphBlur * t : 0)
                modeIcon(incoming)
                    .opacity(morphing ? t : 1)
                    .blur(radius: morphing ? LiquidBezelTuning.morphBlur * (1 - t) : 0)
            }
            .frame(width: 28, height: 28)
            ZStack(alignment: .leading) {
                if morphing {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(outgoing.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.black)
                        Text(outgoing.subtitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.black.opacity(0.55))
                    }
                    .offset(y: -t * 6)
                    .opacity(1 - t)
                    .blur(radius: LiquidBezelTuning.morphBlur * t)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(incoming.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                        .offset(y: morphing ? (1 - t) * 6 : 0)
                        .opacity(morphing ? t : 1)
                    Text(incoming.subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.black.opacity(0.55))
                        .offset(y: morphing ? (1 - min(1, max(0, (t - 0.12) / 0.88))) * 6 : 0)
                        .opacity(morphing ? min(1, max(0, (t - 0.12) / 0.88)) : 1)
                }
                .blur(radius: morphing ? LiquidBezelTuning.morphBlur * (1 - t) : 0)
            }
            content(incoming)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
    }

    private func modeIcon(_ mode: LiquidBezelMode) -> some View {
        Image(systemName: mode.symbol)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(rgb(mode.tint))
    }

    private func holdRing(_ pose: LiquidBezelPillPose) -> some View {
        RoundedRectangle(cornerRadius: pose.corner + 4, style: .continuous)
            .trim(from: 0, to: model.holdFill)
            .stroke(rgb(model.mode.tint), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .padding(-5)
            .rotationEffect(.degrees(-90))
    }

    private var islandGlyph: some View {
        let center = model.islandGlyph
        let glyph = (model.phase == .morphing && model.morph < 0.45) ? model.previousMode : model.mode
        return Image(systemName: glyph.symbol)
            .font(.system(size: LiquidBezelTuning.islandGlyphSize, weight: .semibold))
            .foregroundStyle(rgb(glyph.tint))
            .opacity(model.islandVisible ? model.islandProgress : 0)
            .scaleEffect(0.94 + 0.06 * model.islandProgress)
            .position(x: center.x, y: center.y)
    }

    private func drawPhone(_ context: inout GraphicsContext) {
        let scene = CGRect(x: 0, y: 0, width: LiquidBezelTuning.sceneWidth, height: LiquidBezelTuning.sceneHeight)
        context.fill(Path(scene), with: .color(Color(red: 0.07, green: 0.07, blue: 0.08)))

        let phone = CGRect(
            x: LiquidBezelTuning.phoneX, y: LiquidBezelTuning.phoneY,
            width: LiquidBezelTuning.phoneWidth, height: LiquidBezelTuning.phoneHeight
        )
        context.fill(
            Path(roundedRect: phone, cornerRadius: LiquidBezelTuning.phoneCorner, style: .continuous),
            with: .color(bezelColor)
        )

        let screen = CGRect(
            x: LiquidBezelTuning.screenX, y: LiquidBezelTuning.screenY,
            width: LiquidBezelTuning.screenWidth, height: LiquidBezelTuning.screenHeight
        )
        context.fill(
            Path(roundedRect: screen, cornerRadius: LiquidBezelTuning.screenCorner, style: .continuous),
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.16, green: 0.18, blue: 0.28),
                    Color(red: 0.08, green: 0.09, blue: 0.14),
                ]),
                startPoint: CGPoint(x: screen.midX, y: screen.minY),
                endPoint: CGPoint(x: screen.midX, y: screen.maxY)
            )
        )

        let island = CGRect(
            x: LiquidBezelTuning.islandCenter.x - LiquidBezelTuning.islandWidth / 2,
            y: LiquidBezelTuning.islandCenter.y - LiquidBezelTuning.islandHeight / 2,
            width: LiquidBezelTuning.islandWidth,
            height: LiquidBezelTuning.islandHeight
        )
        context.fill(Path(roundedRect: island, cornerRadius: 16, style: .continuous), with: .color(.black))

        let button = CGRect(
            x: LiquidBezelTuning.phoneX - 3,
            y: LiquidBezelTuning.buttonCenter.y - LiquidBezelTuning.buttonHeight / 2,
            width: LiquidBezelTuning.buttonWidth,
            height: LiquidBezelTuning.buttonHeight
        )
        context.fill(Path(roundedRect: button, cornerRadius: 2, style: .continuous), with: .color(bezelHighlight))
    }

    private func drawGoo(_ context: inout GraphicsContext) {
        let progress = model.displayedProgress
        let pose = model.pill
        guard model.neckWidth > 0.4 else { return }
        let blobs = LiquidBezelGoo.blobs(progress: progress, pill: pose)
        var goo = context
        goo.addFilter(.alphaThreshold(min: 0.52, color: .white))
        goo.addFilter(.blur(radius: 10 + 6 * configuration.liquid))
        goo.drawLayer { layer in
            layer.fill(
                Path(ellipseIn: CGRect(
                    x: blobs.button.center.x - blobs.button.radius,
                    y: blobs.button.center.y - blobs.button.radius,
                    width: blobs.button.radius * 2,
                    height: blobs.button.radius * 2
                )),
                with: .color(.white)
            )
            let neck = model.neckWidth
            if neck > 0.4 {
                let neckRect = CGRect(
                    x: blobs.button.center.x,
                    y: LiquidBezelTuning.buttonCenter.y - neck / 2,
                    width: max(4, pose.x - blobs.button.center.x + 8),
                    height: neck
                )
                layer.fill(Path(roundedRect: neckRect, cornerRadius: neck / 2), with: .color(.white))
            }
            layer.fill(
                Path(roundedRect: CGRect(x: pose.x, y: pose.y, width: pose.width, height: pose.height),
                     cornerRadius: pose.corner, style: .continuous),
                with: .color(.white)
            )
        }
    }

    private var bezelColor: Color {
        switch configuration.bezelTone {
        case .blackTitanium: Color(red: 0.12, green: 0.12, blue: 0.13)
        case .natural: Color(red: 0.62, green: 0.60, blue: 0.56)
        case .white: Color(red: 0.90, green: 0.90, blue: 0.92)
        }
    }

    private var bezelHighlight: Color {
        switch configuration.bezelTone {
        case .blackTitanium: Color(red: 0.28, green: 0.28, blue: 0.30)
        case .natural: Color(red: 0.74, green: 0.72, blue: 0.68)
        case .white: Color(red: 0.78, green: 0.78, blue: 0.80)
        }
    }

    private func press(scale: CGFloat, originX: CGFloat, originY: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragStart == nil {
                    dragStart = value.startLocation
                    let point = scenePoint(value.startLocation, scale: scale, originX: originX, originY: originY)
                    if hitsButton(point) {
                        note(model.pressDown())
                    }
                }
            }
            .onEnded { value in
                defer { dragStart = nil }
                guard dragStart != nil else { return }
                let start = scenePoint(value.startLocation, scale: scale, originX: originX, originY: originY)
                guard hitsButton(start) || model.fingerDown else { return }
                let dx = value.translation.width / scale
                let dy = value.translation.height / scale
                let moved = hypot(dx, dy)
                note(model.pressUp(moved: moved))
            }
    }

    private func hitsButton(_ point: CGPoint) -> Bool {
        let c = LiquidBezelTuning.buttonCenter
        let dx = point.x - c.x
        let dy = point.y - c.y
        return abs(dx) < 28 && abs(dy) < 40
    }

    private func scenePoint(_ point: CGPoint, scale: CGFloat, originX: CGFloat, originY: CGFloat) -> CGPoint {
        CGPoint(x: (point.x - originX) / scale, y: (point.y - originY) / scale)
    }

    private func activate() {
        note(model.activate())
    }

    private func advance(to now: Date) {
        let previous = lastDate ?? now
        let dt = min(now.timeIntervalSince(previous), LiquidBezelTuning.maxFrame)
        lastDate = now
        if dt > 0 { note(model.step(dt)) }
    }

    private func note(_ events: [LiquidBezelEvent]) {
        for event in events {
            switch event {
            case .pressHaptic:
                if configuration.hapticsEnabled { pressTick += 1 }
            case .modeHaptic, .commitHaptic:
                if configuration.hapticsEnabled { modeTick += 1 }
            case .modeChanged, .committed:
                onSelect(model.mode)
            case .announce(let text):
                AccessibilityNotification.Announcement(text).post()
            case .popped, .retracted:
                break
            }
        }
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        let sx = size.width / LiquidBezelTuning.sceneWidth
        let sy = size.height / LiquidBezelTuning.sceneHeight
        return max(0.2, min(sx, sy))
    }

    private func rgb(_ color: LiquidBezelRGB) -> Color {
        Color(.sRGB, red: color.red, green: color.green, blue: color.blue)
    }
}

public extension LiquidBezelActionView where Content == EmptyView {
    init(
        modes: [LiquidBezelMode] = LiquidBezelMode.defaults,
        configuration: Binding<LiquidBezelConfiguration> = .constant(.default),
        onSelect: @escaping (LiquidBezelMode) -> Void = { _ in }
    ) {
        self.init(modes: modes, configuration: configuration, onSelect: onSelect) { _ in EmptyView() }
    }
}

/// Live sliders and toggles for `LiquidBezelConfiguration`.
public struct LiquidBezelSettingsPanel: View {
    @Binding private var configuration: LiquidBezelConfiguration

    public init(configuration: Binding<LiquidBezelConfiguration>) {
        _configuration = configuration
    }

    public var body: some View {
        Form {
            Section("Liquid") {
                slider("Viscosity", value: $configuration.liquid, range: 0...1)
                slider("Neck", value: $configuration.neckThickness, range: LiquidBezelTuning.minNeckThickness...LiquidBezelTuning.maxNeckThickness)
                slider("Pill corner", value: $configuration.pillCorner, range: LiquidBezelTuning.minPillCorner...LiquidBezelTuning.maxPillCorner)
            }
            Section("Springs") {
                slider("Pop response", value: $configuration.popResponse, range: LiquidBezelTuning.minResponse...LiquidBezelTuning.maxResponse)
                slider("Pop damping", value: $configuration.popDamping, range: LiquidBezelTuning.minDamping...LiquidBezelTuning.maxDamping)
                slider("Retract response", value: $configuration.retractResponse, range: LiquidBezelTuning.minResponse...LiquidBezelTuning.maxResponse)
                slider("Retract damping", value: $configuration.retractDamping, range: LiquidBezelTuning.minDamping...LiquidBezelTuning.maxDamping)
            }
            Section("Feel") {
                slider("Idle timeout", value: $configuration.idleTimeout, range: LiquidBezelTuning.minIdleTimeout...LiquidBezelTuning.maxIdleTimeout)
                Toggle("Haptics", isOn: $configuration.hapticsEnabled)
                Toggle("Reduce Motion", isOn: $configuration.reduceMotion)
                Picker("Bezel", selection: $configuration.bezelTone) {
                    ForEach(LiquidBezelTone.allCases, id: \.self) { tone in
                        Text(tone.spokenName).tag(tone)
                    }
                }
            }
        }
        .onChange(of: configuration) { _, _ in
            configuration.clamp()
        }
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            Text("\(title) \(value.wrappedValue, format: .number.precision(.fractionLength(2)))")
                .font(.caption)
                .foregroundStyle(.secondary)
            Slider(value: value, in: range)
        }
    }
}

/// Showcase: the phone, then the settings panel.
public struct LiquidBezelShowcase: View {
    @State private var configuration = LiquidBezelConfiguration.default
    @State private var lastMode = LiquidBezelMode.silent.title

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            LiquidBezelActionView(configuration: $configuration) { mode in
                lastMode = mode.title
            }
            .frame(maxWidth: .infinity, maxHeight: 520)
            Text(lastMode)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 4)
            LiquidBezelSettingsPanel(configuration: $configuration)
        }
        .background(Color(red: 0.07, green: 0.07, blue: 0.08))
    }
}

/// Gallery page.
public struct LiquidBezelActionDemo: View {
    public init() {}
    public var body: some View { LiquidBezelShowcase() }
}

#Preview("Liquid bezel") {
    LiquidBezelActionDemo()
}
#endif
