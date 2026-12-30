//
//  LiquidPillars.swift
//  LiquidPillars
//
//  Seven vertical pill apertures over one continuous liquid-metal field.
//  Dragging or tapping injects a damped ripple that travels across the gaps.
//  Reduce Motion either breathes a slow specular shimmer or holds still.
//  The heightfield, layout and ripple queue live in LiquidPillarsCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import LiquidPillarsCore

private struct LiquidPillarsStyleKey: EnvironmentKey {
    static let defaultValue = LiquidPillarsConfiguration.default
}

extension EnvironmentValues {
    public var liquidPillarsStyle: LiquidPillarsConfiguration {
        get { self[LiquidPillarsStyleKey.self] }
        set { self[LiquidPillarsStyleKey.self] = newValue.clamped() }
    }
}

extension View {
    /// Cascades a liquid-pillars configuration down the view tree.
    public func liquidPillarsStyle(_ style: LiquidPillarsConfiguration) -> some View {
        environment(\.liquidPillarsStyle, style.clamped())
    }
}

/// Masked liquid-metal pillars. Drag or tap the strip to send a ripple.
///
/// ```swift
/// LiquidPillarsView()
///     .liquidPillarsStyle(LiquidPillarsConfiguration(palette: .chromeGold, apertureProfile: .wave))
/// ```
///
/// VoiceOver reads the palette and pillar count, and offers Send ripple.
public struct LiquidPillarsView: View {
    private let configurationOverride: LiquidPillarsConfiguration?
    private let rippleTrigger: Int

    @Environment(\.liquidPillarsStyle) private var environmentStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: LiquidPillarsModel
    @State private var lastDate: Date?
    @State private var rippleTick = 0
    @State private var dragging = false

    public init(configuration: LiquidPillarsConfiguration? = nil, rippleTrigger: Int = 0) {
        configurationOverride = configuration?.clamped()
        self.rippleTrigger = rippleTrigger
        _model = State(initialValue: LiquidPillarsModel(config: configuration ?? .default))
    }

    public var body: some View {
        let style = (configurationOverride ?? environmentStyle).clamped()
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - LiquidPillarsTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - LiquidPillarsTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: LiquidPillarsTuning.sceneWidth, height: LiquidPillarsTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .contentShape(Rectangle())
                    .gesture(drag(scale: scale, originX: originX, originY: originY))
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(LiquidPillarsHaptic(tick: rippleTick))
        .onAppear {
            model.setReduceMotion(reduceMotion)
            model.apply(style)
        }
        .onChange(of: reduceMotion) { _, on in model.setReduceMotion(on) }
        .onChange(of: style) { _, next in model.apply(next) }
        .onChange(of: rippleTrigger) { _, _ in sendRipple() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(style.accessibilityLabel)
        .accessibilityValue(style.accessibilityValue)
        .accessibilityHint(LiquidPillarsTuning.accessibilityHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: Text(LiquidPillarsTuning.sendRippleAction)) { sendRipple() }
        .accessibilityAction { sendRipple() }
    }

    private var scene: some View {
        let cfg = model.displayedConfig
        let frames = pillarFrames(
            in: Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight),
            config: cfg
        )
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                drawGround(&context, config: cfg)
            }
            .frame(width: LiquidPillarsTuning.sceneWidth, height: LiquidPillarsTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            ForEach(Array(frames.enumerated()), id: \.offset) { _, frame in
                pillar(frame, config: cfg)
            }
        }
        .frame(width: LiquidPillarsTuning.sceneWidth, height: LiquidPillarsTuning.sceneHeight, alignment: .topLeading)
    }

    private func pillar(_ frame: LiquidPillarFrame, config: LiquidPillarsConfiguration) -> some View {
        let shape = pillarShape(frame)
        return ZStack {
            if metalEnabled {
                Rectangle()
                    .fill(Color.white)
                    .modifier(LiquidPillarsFieldShader(
                        enabled: true,
                        frame: frame,
                        time: model.fieldTime,
                        config: config,
                        ripples: model.field.ripples
                    ))
            } else {
                Canvas { context, size in
                    drawField(&context, size: size, frame: frame, config: config)
                }
            }
            shape
                .stroke(rimColor(config).opacity(0.92), lineWidth: LiquidPillarsTuning.hairline)
        }
        .frame(width: frame.width, height: frame.height)
        .clipShape(shape)
        .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: LiquidPillarsTuning.shadowLift * 0.35)
        .position(x: frame.midX, y: frame.midY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pillarShape(_ frame: LiquidPillarFrame) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: frame.cornerRadius, style: .continuous)
    }

    private func drawGround(_ context: inout GraphicsContext, config: LiquidPillarsConfiguration) {
        let tone = LiquidPillarsTuning.background(config.backgroundTone)
        context.fill(
            Path(CGRect(x: 0, y: 0, width: LiquidPillarsTuning.sceneWidth, height: LiquidPillarsTuning.sceneHeight)),
            with: .color(rgb(tone))
        )
        let glow = Path(ellipseIn: CGRect(x: 45, y: 210, width: 300, height: 420))
        context.fill(
            glow,
            with: .radialGradient(
                Gradient(colors: [rgb(LiquidPillarsTuning.glow).opacity(0.28), rgb(tone).opacity(0)]),
                center: CGPoint(x: 195, y: 430),
                startRadius: 10,
                endRadius: 220
            )
        )
        let title = Text(LiquidPillarsTuning.wordmark)
            .font(.system(size: 13, weight: .semibold))
            .tracking(4)
            .foregroundStyle(Color.white.opacity(0.72))
        context.draw(title, at: CGPoint(x: 195, y: LiquidPillarsTuning.headerY), anchor: .center)
        let caption = Text(LiquidPillarsTuning.caption)
            .font(.system(size: 28, weight: .medium, design: .serif))
            .foregroundStyle(Color.white.opacity(0.92))
        context.draw(caption, at: CGPoint(x: 195, y: LiquidPillarsTuning.captionY), anchor: .center)
    }

    private func drawField(
        _ context: inout GraphicsContext,
        size: CGSize,
        frame: LiquidPillarFrame,
        config: LiquidPillarsConfiguration
    ) {
        let cell = LiquidPillarsTuning.cellSize
        let cols = max(Int(ceil(size.width / cell)), 1)
        let rows = max(Int(ceil(size.height / cell)), 1)
        let time = model.fieldTime
        let ripples = model.field.ripples
        var heights = Array(repeating: 0.0, count: (cols + 2) * (rows + 2))
        for row in 0..<(rows + 2) {
            for col in 0..<(cols + 2) {
                let x = frame.x + (Double(col) - 0.5) * cell
                let y = frame.y + (Double(row) - 0.5) * cell
                heights[row * (cols + 2) + col] = LiquidPillarsMath.height(
                    x: x, y: y, time: time, ripples: ripples, config: config
                )
            }
        }
        for row in 0..<rows {
            for col in 0..<cols {
                let index = (row + 1) * (cols + 2) + (col + 1)
                let sample = LiquidPillarsMath.shade(
                    height: heights[index],
                    left: heights[index - 1],
                    right: heights[index + 1],
                    down: heights[index - (cols + 2)],
                    up: heights[index + (cols + 2)],
                    config: config
                )
                let rect = CGRect(
                    x: Double(col) * cell,
                    y: Double(row) * cell,
                    width: cell + 0.4,
                    height: cell + 0.4
                )
                context.fill(
                    Path(rect),
                    with: .color(Color(red: sample.red, green: sample.green, blue: sample.blue))
                )
            }
        }
    }

    private func rimColor(_ config: LiquidPillarsConfiguration) -> Color {
        let stops = LiquidPillarsMath.paletteStops(config.palette)
        return rgb(stops[stops.count - 1])
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / LiquidPillarsTuning.sceneWidth, size.height / LiquidPillarsTuning.sceneHeight)
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let lastDate else { return }
        let dt = min(now.timeIntervalSince(lastDate), LiquidPillarsTuning.maxFrame)
        if dt > 0 { _ = model.step(dt) }
    }

    private func drag(scale: CGFloat, originX: CGFloat, originY: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let point = scenePoint(value.location, scale: scale, originX: originX, originY: originY)
                if !dragging {
                    dragging = true
                    inject(at: point)
                } else if hypot(value.translation.width, value.translation.height) > 8 {
                    inject(at: point)
                }
            }
            .onEnded { _ in
                dragging = false
            }
    }

    private func scenePoint(_ location: CGPoint, scale: CGFloat, originX: CGFloat, originY: CGFloat) -> Vec2 {
        let safe = max(scale, 0.001)
        return Vec2(
            (location.x - originX) / safe,
            (location.y - originY) / safe
        )
    }

    private func inject(at point: Vec2) {
        model.injectRipple(x: point.x, y: point.y)
        rippleTick += 1
    }

    private func sendRipple() {
        model.sendRipple()
        rippleTick += 1
    }

    private func rgb(_ color: LiquidPillarsRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// Live settings for palette, apertures and the liquid field.
public struct LiquidPillarsSettingsPanel: View {
    @Binding private var configuration: LiquidPillarsConfiguration
    private let onSendRipple: () -> Void
    private let onRandomize: () -> Void
    private let onReset: () -> Void

    public init(
        configuration: Binding<LiquidPillarsConfiguration>,
        onSendRipple: @escaping () -> Void = {},
        onRandomize: @escaping () -> Void = {},
        onReset: @escaping () -> Void = {}
    ) {
        _configuration = configuration
        self.onSendRipple = onSendRipple
        self.onRandomize = onRandomize
        self.onReset = onReset
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Palette")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                ForEach(LiquidPillarsPalette.allCases, id: \.self) { palette in
                    Button {
                        configuration.palette = palette
                    } label: {
                        Circle()
                            .fill(chipColor(palette))
                            .frame(width: 22, height: 22)
                            .overlay {
                                Circle().stroke(configuration.palette == palette ? Color.white : Color.white.opacity(0.2), lineWidth: 1.5)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(palette.spokenName) palette")
                    .accessibilityAddTraits(configuration.palette == palette ? [.isSelected] : [])
                }
            }

            Picker("Aperture profile", selection: $configuration.apertureProfile) {
                ForEach(LiquidPillarsApertureProfile.allCases, id: \.self) { profile in
                    Text(profile.spokenName).tag(profile)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Aperture profile")

            Stepper(value: $configuration.pillarCount, in: LiquidPillarsTuning.minPillars...LiquidPillarsTuning.maxPillars) {
                Text("Pillars \(configuration.pillarCount)")
            }
            .accessibilityLabel("Pillar count")
            .accessibilityValue("\(configuration.pillarCount)")

            slider("Wave speed", value: $configuration.waveSpeed, range: LiquidPillarsTuning.minWaveSpeed...LiquidPillarsTuning.maxWaveSpeed)
            slider("Viscosity", value: $configuration.viscosity, range: LiquidPillarsTuning.minViscosity...LiquidPillarsTuning.maxViscosity)
            slider("Specular sharpness", value: $configuration.specularSharpness, range: LiquidPillarsTuning.minSpecular...LiquidPillarsTuning.maxSpecular)
            slider("Iridescence", value: $configuration.iridescence, range: LiquidPillarsTuning.minIridescence...LiquidPillarsTuning.maxIridescence)
            slider("Ripple strength", value: $configuration.rippleStrength, range: LiquidPillarsTuning.minRippleStrength...LiquidPillarsTuning.maxRippleStrength)

            HStack {
                Button("Send Ripple", action: onSendRipple)
                    .accessibilityLabel("Send Ripple")
                Button("Randomize", action: onRandomize)
                    .accessibilityLabel("Randomize")
                Button("Reset", action: onReset)
                    .accessibilityLabel("Reset")
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .onChange(of: configuration) { _, next in
            configuration = next.clamped()
        }
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Slider(value: value, in: range)
                .accessibilityLabel(title)
                .accessibilityValue(String(format: "%.2f", value.wrappedValue))
        }
    }

    private func chipColor(_ palette: LiquidPillarsPalette) -> Color {
        let stop = LiquidPillarsMath.paletteStops(palette)[2]
        return Color(red: stop.red, green: stop.green, blue: stop.blue)
    }
}

/// Dark gallery page: hero header, seven-pillar stage, palette dots, settings.
public struct LiquidPillarsShowcase: View {
    @State private var configuration = LiquidPillarsConfiguration.default
    @State private var showSettings = false
    @State private var rippleNonce = 0

    public init() {}

    public var body: some View {
        ZStack {
            Color(red: 0x07 / 255, green: 0x08 / 255, blue: 0x0B / 255).ignoresSafeArea()
            VStack(spacing: 12) {
                LiquidPillarsView(rippleTrigger: rippleNonce)
                    .liquidPillarsStyle(configuration)
                paletteDots
                Button(showSettings ? "Hide settings" : "Show settings") {
                    showSettings.toggle()
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(showSettings ? "Hide settings" : "Show settings")
                if showSettings {
                    LiquidPillarsSettingsPanel(
                        configuration: $configuration,
                        onSendRipple: { rippleNonce += 1 },
                        onRandomize: {
                            var model = LiquidPillarsModel(config: configuration)
                            model.randomize(seed: UInt64(Date().timeIntervalSince1970 * 1000))
                            configuration = model.config
                        },
                        onReset: { configuration = .default }
                    )
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal, 12)
                }
            }
            .padding(.bottom, 12)
        }
        .preferredColorScheme(.dark)
    }

    private var paletteDots: some View {
        HStack(spacing: 10) {
            ForEach(LiquidPillarsPalette.allCases, id: \.self) { palette in
                Button {
                    configuration.palette = palette
                } label: {
                    Circle()
                        .fill(dotColor(palette))
                        .frame(width: 16, height: 16)
                        .overlay {
                            Circle().stroke(configuration.palette == palette ? Color.white : Color.clear, lineWidth: 1.5)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(palette.spokenName) palette")
                .accessibilityAddTraits(configuration.palette == palette ? [.isSelected] : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Palette")
    }

    private func dotColor(_ palette: LiquidPillarsPalette) -> Color {
        let stop = LiquidPillarsMath.paletteStops(palette)[3]
        return Color(red: stop.red, green: stop.green, blue: stop.blue)
    }
}

public struct LiquidPillarsDemo: View {
    public init() {}
    public var body: some View { LiquidPillarsShowcase() }
}

private struct LiquidPillarsHaptic: ViewModifier {
    var tick: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: tick)
        } else {
            content
        }
    }
}

private struct LiquidPillarsFieldShader: ViewModifier {
    var enabled: Bool
    var frame: LiquidPillarFrame
    var time: Double
    var config: LiquidPillarsConfiguration
    var ripples: [LiquidRipple]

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
                ShaderLibrary.bundle(.module).liquidPillarsField(
                    .float2(Float(frame.width), Float(frame.height)),
                    .float2(Float(frame.x), Float(frame.y)),
                    .float(Float(time)),
                    .float(Float(config.waveSpeed)),
                    .float(Float(config.viscosity)),
                    .float(Float(config.specularSharpness)),
                    .float(Float(config.iridescence)),
                    .float(Float(config.rippleStrength)),
                    .float(Float(paletteIndex(config.palette))),
                    .float4(ripplePack(0)),
                    .float4(ripplePack(1)),
                    .float4(ripplePack(2))
                )
            )
        } else {
            content
        }
    }

    private func ripplePack(_ index: Int) -> (Float, Float, Float, Float) {
        guard index < ripples.count else { return (0, 0, -1, 0) }
        let ripple = ripples[ripples.count - 1 - index]
        return (Float(ripple.x), Float(ripple.y), Float(ripple.birth), Float(ripple.amplitude))
    }

    private func paletteIndex(_ palette: LiquidPillarsPalette) -> Int {
        switch palette {
        case .mercury: 0
        case .chromeGold: 1
        case .obsidianViolet: 2
        case .cobaltSilk: 3
        case .thermal: 4
        case .pearl: 5
        }
    }
}

#Preview("Liquid pillars") {
    LiquidPillarsShowcase()
}
#endif
