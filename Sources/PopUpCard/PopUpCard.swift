//
//  PopUpCard.swift
//  PopUpCard
//
//  A paper pop-up card. The cover turns on the spine, and each layer rises
//  from the fold geometry in PopUpCardCore. Reduce Motion opens the card
//  with a fade. The paper grain is a Metal colorEffect when it can load.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import PopUpCardCore

private struct PopUpCardStyleKey: EnvironmentKey {
    static let defaultValue = PopUpCardStyle.standard
}

public extension EnvironmentValues {
    var popUpCardStyle: PopUpCardStyle {
        get { self[PopUpCardStyleKey.self] }
        set { self[PopUpCardStyleKey.self] = newValue }
    }
}

public extension View {
    /// Sets the paper, foil, lamp, snow and motion style for cards below.
    func popUpCardStyle(_ style: PopUpCardStyle) -> some View {
        environment(\.popUpCardStyle, style.clamped())
    }
}

/// A pop-up Christmas card. Drag the cover open, or use Open.
///
/// ```swift
/// PopUpCardView(configuration: .preset(.villageNight))
/// PopUpCardView(recipient: "Ada", message: "Merry Christmas, Ada.")
/// ```
public struct PopUpCardView<Content: View>: View {
    private let configuration: PopUpCardConfiguration
    private let content: Content?
    private let command: Binding<PopUpCardCommand?>?

    @Environment(\.popUpCardStyle) private var environmentStyle
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var model: PopUpCardModel
    @State private var lastDate: Date?
    @State private var dragStart: Double?
    @State private var hapticTick = 0

    public init(configuration: PopUpCardConfiguration = .standard) where Content == EmptyView {
        self.configuration = configuration
        self.content = nil
        self.command = nil
        _model = State(initialValue: PopUpCardModel(configuration: configuration))
    }

    public init(
        recipient: String = PopUpCardTuning.recipientDefault,
        message: String = PopUpCardTuning.christmasMessage,
        preset: PopUpCardPreset = .villageNight
    ) where Content == EmptyView {
        let configuration = PopUpCardConfiguration(recipient: recipient, message: message, preset: preset)
        self.configuration = configuration
        self.content = nil
        self.command = nil
        _model = State(initialValue: PopUpCardModel(configuration: configuration))
    }

    /// The card stays. `content` is drawn on the inner left page, under the written line.
    public init(configuration: PopUpCardConfiguration = .standard, @ViewBuilder content: () -> Content) {
        self.configuration = configuration
        self.content = content()
        self.command = nil
        _model = State(initialValue: PopUpCardModel(configuration: configuration))
    }

    /// `command` lets a settings panel open, close or reset this card without recreating it.
    public init(configuration: PopUpCardConfiguration, command: Binding<PopUpCardCommand?>) where Content == EmptyView {
        self.configuration = configuration
        self.content = nil
        self.command = command
        _model = State(initialValue: PopUpCardModel(configuration: configuration))
    }

    public var body: some View {
        let style = mergedStyle
        let reduce = resolvedReduceMotion(style)
        TimelineView(.animation(paused: !model.needsClock)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                scene(style: style, reduce: reduce)
                    .frame(width: PopUpCardTuning.sceneWidth, height: PopUpCardTuning.sceneHeight)
                    .scaleEffect(scale)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .gesture(coverDrag)
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(PopUpCardHaptics(tick: hapticTick, enabled: style.haptics))
        .onAppear {
            model.apply(appliedConfiguration(style))
            model.setReduceMotion(reduce)
        }
        .onChange(of: configuration) { _, next in
            model.apply(appliedConfiguration(next.style))
            model.setReduceMotion(resolvedReduceMotion(mergedStyle))
        }
        .onChange(of: environmentStyle) { _, _ in
            model.setReduceMotion(resolvedReduceMotion(mergedStyle))
        }
        .onChange(of: systemReduceMotion) { _, _ in
            model.setReduceMotion(resolvedReduceMotion(mergedStyle))
        }
        .onChange(of: command?.wrappedValue) { _, next in
            guard let next else { return }
            switch next {
            case .open: model.open()
            case .close: model.close()
            case .reset: model.reset()
            }
            command?.wrappedValue = nil
            hapticTick += 1
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(model.isOpen ? model.configuration.writtenMessage : "Closed")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { toggleOpen() }
        .accessibilityAction(named: Text(model.isOpen ? PopUpCardTuning.closeAction : PopUpCardTuning.openAction)) {
            toggleOpen()
        }
    }

    private var mergedStyle: PopUpCardStyle {
        var style = configuration.style
        if environmentStyle != .standard { style = environmentStyle }
        return style.clamped()
    }

    private func appliedConfiguration(_ style: PopUpCardStyle) -> PopUpCardConfiguration {
        var next = configuration
        next.style = style
        return next.clamped()
    }

    private func resolvedReduceMotion(_ style: PopUpCardStyle) -> Bool {
        switch style.reduceMotion {
        case .always: true
        case .never: false
        case .followSystem: systemReduceMotion
        }
    }

    private var accessibilityLabel: String {
        if model.isClosed { return PopUpCardTuning.closedLabel }
        return "\(PopUpCardTuning.openLabel) \(model.configuration.writtenMessage)"
    }

    private func scene(style: PopUpCardStyle, reduce: Bool) -> some View {
        let angle = reduce && model.isOpen ? Double.pi : model.cardAngle
        return ZStack {
            desk
            card(angle: angle, style: style, reduce: reduce)
            if model.isClosed {
                sprig
            }
            controls
        }
        .frame(width: PopUpCardTuning.sceneWidth, height: PopUpCardTuning.sceneHeight)
    }

    private var desk: some View {
        ZStack {
            LinearGradient(
                colors: [rgb(PopUpCardTuning.walnutLight), rgb(PopUpCardTuning.walnut), rgb(PopUpCardTuning.walnutDark)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Color(red: 1, green: 0.84, blue: 0.58).opacity(0.38), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 340
            )
        }
        .accessibilityHidden(true)
    }

    private var sprig: some View {
        HStack {
            Capsule()
                .fill(rgb(PopUpCardTuning.ribbon))
                .frame(width: 36, height: 10)
                .rotationEffect(.degrees(-18))
            Spacer()
            Image(systemName: "leaf.fill")
                .font(.system(size: 28))
                .foregroundStyle(rgb(PopUpCardTuning.pine))
                .rotationEffect(.degrees(28))
        }
        .padding(.horizontal, 36)
        .offset(y: 250)
        .accessibilityHidden(true)
    }

    private func card(angle: Double, style: PopUpCardStyle, reduce: Bool) -> some View {
        let poses = model.poses
        return ZStack {
            page(front: false, angle: angle, style: style)
            if angle > 0.08 {
                ForEach(poses, id: \.id) { pose in
                    layer(pose, style: style)
                        .accessibilityHidden(true)
                }
                snow(style: style)
                message(style: style)
            }
            if let content, angle > 2.4 {
                content
                    .frame(width: 120, height: 80)
                    .offset(x: -70, y: -10)
            }
            page(front: true, angle: angle, style: style)
                .rotation3DEffect(
                    .radians(angle),
                    axis: (x: 0, y: 1, z: 0),
                    anchor: .leading,
                    perspective: 0.62
                )
                .opacity(reduce && angle > 2.4 ? 0 : 1)
            if model.isClosed {
                Text(model.configuration.coverTitle)
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .foregroundStyle(rgb(style.foilColor))
                    .shadow(color: .black.opacity(0.25), radius: 0, y: 1)
                    .accessibilityHidden(true)
            }
            pullTab
        }
        .frame(width: PopUpCardTuning.pageWidth * 2, height: PopUpCardTuning.pageHeight)
    }

    private func page(front: Bool, angle: Double, style: PopUpCardStyle) -> some View {
        let tint = style.paperTint
        return RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(rgb(tint))
            .overlay {
                PopUpPaperGrain(amount: 1)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .stroke(Color(red: 0.55, green: 0.45, blue: 0.34).opacity(0.45), lineWidth: 1)
            }
            .frame(width: PopUpCardTuning.pageWidth, height: PopUpCardTuning.pageHeight)
            .shadow(color: .black.opacity(0.28), radius: 8, y: 6)
            .offset(x: front ? 0 : 0)
            .opacity(front || angle > 0.02 ? 1 : 1)
            .accessibilityHidden(true)
    }

    private func layer(_ pose: PopUpLayerPose, style: PopUpCardStyle) -> some View {
        let rise = pose.angle
        return PopUpLayerFace(id: pose.id, preset: model.configuration.preset, lit: model.litWindows)
            .frame(width: layerWidth(pose), height: layerHeight(pose))
            .rotation3DEffect(.radians(rise - .pi / 2), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.55)
            .shadow(
                color: .black.opacity(pose.shadowOpacity),
                radius: 3,
                x: pose.shadowOffset.x * 0.15,
                y: pose.shadowOffset.y * 0.2
            )
            .offset(
                x: pose.id == "sleigh" ? CGFloat(model.sleigh.x - 28) : 0,
                y: -CGFloat(pose.corners.map(\.z).max() ?? 0) * 0.15
                    + (pose.id == "sleigh" ? CGFloat(model.wobble) * 8 : 0)
            )
            .accessibilityHidden(true)
    }

    private func layerWidth(_ pose: PopUpLayerPose) -> CGFloat {
        CGFloat(model.layers.first { $0.id == pose.id }?.width ?? 80)
    }

    private func layerHeight(_ pose: PopUpLayerPose) -> CGFloat {
        CGFloat(model.layers.first { $0.id == pose.id }?.height ?? 40)
    }

    private func snow(style: PopUpCardStyle) -> some View {
        Canvas { context, size in
            for flake in model.snow {
                let rect = CGRect(x: flake.x, y: size.height - flake.y, width: flake.size * 2, height: flake.size * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.85)))
            }
        }
        .frame(width: PopUpCardTuning.pageWidth, height: PopUpCardTuning.pageHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .opacity(style.snowAmount)
    }

    private func message(style: PopUpCardStyle) -> some View {
        let text = model.configuration.writtenMessage
        let count = Int((Double(text.count) * model.inkProgress).rounded(.down))
        let shown = String(text.prefix(count))
        return Text(shown)
            .font(.system(size: 15, weight: .regular, design: .serif).italic())
            .foregroundStyle(rgb(PopUpCardTuning.ink))
            .frame(width: 120, alignment: .leading)
            .offset(x: -70, y: 20)
            .opacity(model.isOpen ? 1 : 0)
            .accessibilityHidden(true)
    }

    private var pullTab: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(rgb(PopUpCardTuning.ribbon))
            .frame(width: 36, height: 12)
            .overlay(Text("pull").font(.system(size: 8)).foregroundStyle(.white))
            .offset(y: PopUpCardTuning.pageHeight * 0.46)
            .opacity(model.isOpen ? 1 : 0)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        model.setPull(min(max(value.translation.width / 120, 0), 1))
                    }
                    .onEnded { _ in model.releasePull() }
            )
            .accessibilityElement()
            .accessibilityLabel(PopUpCardTuning.pullLabel)
            .accessibilityValue("\(Int((model.pull * 100).rounded())) percent")
            .accessibilityAdjustableAction { direction in
                let next = model.pull + (direction == .increment ? 0.1 : -0.1)
                model.setPull(min(max(next, 0), 1))
                if direction == .decrement && next <= 0 { model.releasePull() }
            }
            .accessibilityHidden(!model.isOpen)
    }

    private var controls: some View {
        VStack {
            Spacer()
            HStack {
                Button(model.isOpen ? "Close" : "Open") { toggleOpen() }
                    .buttonStyle(.borderedProminent)
                    .tint(rgb(PopUpCardTuning.ribbon))
            }
            .padding(.bottom, 28)
        }
        .accessibilityHidden(true)
    }

    private var coverDrag: some Gesture {
        DragGesture()
            .onChanged { value in
                if dragStart == nil { dragStart = model.cardAngle }
                let delta = value.translation.width / PopUpCardTuning.dragSpan * .pi
                let target = min(max((dragStart ?? 0) + delta, 0), .pi)
                model.dragCover(translation: (target - model.cardAngle) / .pi * PopUpCardTuning.dragSpan)
            }
            .onEnded { _ in
                dragStart = nil
                model.endCoverDrag()
                hapticTick += 1
            }
    }

    private func toggleOpen() {
        if model.isOpen || model.phase == .opening { model.close() } else { model.open() }
        hapticTick += 1
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let lastDate else { return }
        let dt = min(now.timeIntervalSince(lastDate), PopUpCardTuning.maxFrame)
        if dt > 0 { _ = model.step(dt) }
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / PopUpCardTuning.sceneWidth, size.height / PopUpCardTuning.sceneHeight)
    }
}

private struct PopUpLayerFace: View {
    var id: String
    var preset: PopUpCardPreset
    var lit: [Bool]

    var body: some View {
        ZStack {
            face
            if id == "village" {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 1)
                            .fill(lit.indices.contains(index) && lit[index] ? Color(red: 0.94, green: 0.76, blue: 0.42) : Color(red: 0.22, green: 0.26, blue: 0.34))
                            .frame(width: 6, height: 7)
                    }
                }
                .offset(y: 8)
            }
        }
    }

    @ViewBuilder private var face: some View {
        switch id {
        case "sky":
            Rectangle().fill(LinearGradient(colors: [Color(red: 0.12, green: 0.16, blue: 0.28), Color(red: 0.20, green: 0.27, blue: 0.42)], startPoint: .bottom, endPoint: .top))
        case "hills":
            Rectangle().fill(Color(red: 0.89, green: 0.92, blue: 0.93))
        case "village":
            Rectangle().fill(Color(red: 0.95, green: 0.91, blue: 0.84))
        case "tree", "foreground":
            Rectangle().fill(Color(red: 0.16, green: 0.30, blue: 0.23))
        default:
            Rectangle().fill(Color(red: 0.55, green: 0.20, blue: 0.22))
        }
    }
}

private struct PopUpPaperGrain: View {
    var amount: Double

    var body: some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            Color.white.opacity(0.001)
                .colorEffect(
                    ShaderLibrary.bundle(.module).popUpPaperGrain(.float(Float(amount)))
                )
                .allowsHitTesting(false)
        } else {
            Color.clear
        }
    }
}

private struct PopUpCardHaptics: ViewModifier {
    var tick: Int
    var enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: tick)
        } else {
            content
        }
    }
}

/// Presets, the recipient, sliders and the open, close and reset actions.
public struct PopUpCardSettingsPanel: View {
    @Binding private var configuration: PopUpCardConfiguration
    private let onOpen: () -> Void
    private let onClose: () -> Void
    private let onReset: () -> Void

    public init(
        configuration: Binding<PopUpCardConfiguration>,
        onOpen: @escaping () -> Void = {},
        onClose: @escaping () -> Void = {},
        onReset: @escaping () -> Void = {}
    ) {
        _configuration = configuration
        self.onOpen = onOpen
        self.onClose = onClose
        self.onReset = onReset
    }

    public var body: some View {
        Form {
            Picker("Scene", selection: $configuration.preset) {
                ForEach(PopUpCardPreset.allCases, id: \.self) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            TextField("Recipient", text: $configuration.recipient)
            TextField("Message", text: $configuration.message)
            Slider(value: $configuration.style.lampAngle, in: PopUpCardTuning.lampAngleMin...PopUpCardTuning.lampAngleMax) {
                Text("Lamp")
            }
            Slider(value: $configuration.style.shadowStrength, in: 0...1) { Text("Shadow") }
            Slider(value: $configuration.style.snowAmount, in: 0...1) { Text("Snow") }
            Slider(value: $configuration.style.inkSpeed, in: PopUpCardTuning.inkSpeedMin...PopUpCardTuning.inkSpeedMax) {
                Text("Ink")
            }
            Toggle("Window flicker", isOn: $configuration.style.windowFlicker)
            Toggle("Haptics", isOn: $configuration.style.haptics)
            Picker("Reduce Motion", selection: $configuration.style.reduceMotion) {
                Text("Follow system").tag(PopUpCardReduceMotion.followSystem)
                Text("Always").tag(PopUpCardReduceMotion.always)
                Text("Never").tag(PopUpCardReduceMotion.never)
            }
            HStack {
                Button("Open", action: onOpen)
                Button("Close", action: onClose)
                Button("Reset", action: onReset)
            }
        }
        .onChange(of: configuration) { _, _ in
            configuration.clamp()
        }
    }
}

/// The card and its settings, for the gallery.
/// Open, close or reset, sent from `PopUpCardShowcase` to the card already on screen.
public enum PopUpCardCommand: Equatable, Sendable {
    case open
    case close
    case reset
}

public struct PopUpCardShowcase: View {
    @State private var configuration = PopUpCardConfiguration.standard
    @State private var command: PopUpCardCommand?

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            PopUpCardView(configuration: configuration, command: $command)
                .popUpCardStyle(configuration.style)
            PopUpCardSettingsPanel(
                configuration: $configuration,
                onOpen: { command = .open },
                onClose: { command = .close },
                onReset: {
                    configuration = .standard
                    command = .reset
                }
            )
            .frame(maxHeight: 280)
        }
    }
}

public struct PopUpCardDemo: View {
    public init() {}
    public var body: some View { PopUpCardShowcase() }
}

private func rgb(_ color: PopUpRGB) -> Color {
    Color(.sRGB, red: color.red, green: color.green, blue: color.blue)
}

private func rgb(_ color: PopUpRGB, fallback: PopUpRGB) -> Color {
    rgb(color)
}

#Preview("Pop-up card") {
    PopUpCardDemo()
}
#endif
