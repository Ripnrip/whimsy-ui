//
//  HaloKit.swift
//  HaloKit
//
//  Nine near-black controls that share one travelling edge light.
//  The stroke comes from HaloKitCore. Reduce Motion holds the angle and
//  pulses the opacity. The bloom is a Metal layerEffect when it can load,
//  and a blurred copy of the stroke otherwise.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import HaloKitCore
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

private struct HaloStyleKey: EnvironmentKey {
    static let defaultValue = HaloConfiguration.standard
}

extension EnvironmentValues {
    /// The halo shared by every control under this view.
    public var haloStyle: HaloConfiguration {
        get { self[HaloStyleKey.self] }
        set { self[HaloStyleKey.self] = newValue.clamped() }
    }
}

extension View {
    /// Cascades a halo configuration to every Halo control in the subtree.
    public func haloStyle(_ style: HaloConfiguration) -> some View {
        environment(\.haloStyle, style.clamped())
    }
}

private func inkColor(_ rgb: HaloRGB, _ alpha: Double = 1) -> Color {
    Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: alpha)
}

private func components(of color: Color) -> HaloRGB {
    #if canImport(UIKit)
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
    return HaloRGB(r: Double(r), g: Double(g), b: Double(b))
    #elseif canImport(AppKit)
    let native = NSColor(color).usingColorSpace(.sRGB) ?? .white
    return HaloRGB(r: Double(native.redComponent), g: Double(native.greenComponent), b: Double(native.blueComponent))
    #else
    return HaloRGB(r: 1, g: 1, b: 1)
    #endif
}

private enum HaloLightKind {
    case orbit
    case track(head: Double, tail: Double?, profile: HaloProfile)
}

/// The travelling stroke. Decoration only: VoiceOver skips it.
private struct HaloLight: View {
    var kind: HaloLightKind
    var active: Bool
    var radius: CGFloat

    @Environment(\.haloStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var clock = 0.0
    @State private var lastDate: Date?

    var body: some View {
        TimelineView(.animation) { timeline in
            GeometryReader { geo in
                let pose = makePose(size: geo.size)
                ZStack {
                    crisp(pose)
                        .modifier(HaloMetalBloom(radius: pose.bloomRadius, amount: pose.bloomOpacity, fallback:
                            crisp(pose)
                                .blur(radius: CGFloat(pose.bloomRadius) * 0.45)
                                .opacity(pose.bloomOpacity)
                        ))
                    crisp(pose)
                }
            }
            .onChange(of: timeline.date) { _, now in
                let previous = lastDate ?? now
                let step = min(now.timeIntervalSince(previous), 0.05)
                if step > 0 { clock += step }
                lastDate = now
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func makePose(size: CGSize) -> HaloPose {
        let width = Double(size.width)
        let height = Double(size.height)
        switch kind {
        case .orbit:
            return HaloStroke.pose(
                configuration: style,
                time: clock,
                width: width,
                height: height,
                active: active,
                reduceMotion: reduceMotion,
                requestedRadius: Double(radius)
            )
        case .track(let head, let tail, let profile):
            return HaloStroke.trackPose(
                configuration: style,
                time: clock,
                width: width,
                height: height,
                headFraction: head,
                tailFraction: tail,
                active: active,
                reduceMotion: reduceMotion,
                profile: profile,
                requestedRadius: Double(radius)
            )
        }
    }

    private func crisp(_ pose: HaloPose) -> some View {
        Canvas { context, size in
            let samples = HaloStroke.edgeSamples(
                width: Double(size.width),
                height: Double(size.height),
                radius: pose.cornerRadius,
                count: 84
            )
            guard samples.count > 1 else { return }
            for index in samples.indices {
                let start = samples[index]
                let end = samples[(index + 1) % samples.count]
                let color = HaloStroke.sample(angle: start.angle, arcs: pose.arcs)
                let alpha = color.opacity * pose.opacity
                guard alpha > 0.02 else { continue }
                var path = Path()
                path.move(to: CGPoint(x: start.x, y: start.y))
                path.addLine(to: CGPoint(x: end.x, y: end.y))
                context.stroke(
                    path,
                    with: .color(inkColor(color.color, alpha)),
                    style: StrokeStyle(lineWidth: CGFloat(pose.lineWidth), lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}

private struct HaloMetalBloom<Fallback: View>: ViewModifier {
    var radius: Double
    var amount: Double
    var fallback: Fallback

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *), metalReady {
            content.layerEffect(
                ShaderLibrary.bundle(.module).haloBloom(
                    .float2(Float(HaloTuning.sceneWidth), Float(HaloTuning.sceneHeight)),
                    .float(Float(radius)),
                    .float(Float(amount))
                ),
                maxSampleOffset: CGSize(width: 36, height: 36)
            )
        } else {
            fallback
        }
    }

    private var metalReady: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }
}

private struct HaloSurface: ViewModifier {
    var radius: CGFloat
    func body(content: Content) -> some View {
        content
            .background(inkColor(HaloTuning.raised), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    .accessibilityHidden(true)
            )
    }
}

/// A pill toggle. The halo brightens while it is on and the knob glides across.
public struct GlowSwitch: View {
    @Binding private var isOn: Bool
    private let title: String
    private let accessibilityLabelText: String

    public init(isOn: Binding<Bool>, title: String = HaloTuning.switchTitle, accessibilityLabel: String? = nil) {
        self._isOn = isOn
        self.title = title
        self.accessibilityLabelText = accessibilityLabel ?? title
    }

    public var body: some View {
        let state = HaloSwitchState(isOn: isOn, title: title)
        VStack(spacing: 10) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(inkColor(HaloTuning.ink))
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                Circle()
                    .fill(inkColor(HaloTuning.ink))
                    .padding(3)
                    .frame(maxWidth: .infinity, alignment: isOn ? .trailing : .leading)
                    .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.78), value: isOn)
            }
            .frame(width: 84, height: 32)
            .overlay { HaloLight(kind: .orbit, active: state.isActive, radius: 16) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint(isOn ? "Double tap to turn off" : "Double tap to turn on")
        .accessibilityAction { isOn.toggle() }
        .onTapGesture { isOn.toggle() }
        .sensoryFeedback(.selection, trigger: isOn)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
}

/// A search field. The halo runs while the field is focused or holds text.
public struct GlowSearchField: View {
    @Binding private var text: String
    private let prompt: String
    private let accessibilityLabelText: String
    @FocusState private var focused: Bool

    public init(text: Binding<String>, prompt: String = HaloTuning.searchPrompt, accessibilityLabel: String? = nil) {
        self._text = text
        self.prompt = prompt
        self.accessibilityLabelText = accessibilityLabel ?? prompt
    }

    public var body: some View {
        let state = HaloSearchState(text: text, focused: focused, prompt: prompt)
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(inkColor(HaloTuning.mute))
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .focused($focused)
                .textFieldStyle(.plain)
                .foregroundStyle(inkColor(HaloTuning.ink))
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .modifier(HaloSurface(radius: 14))
        .overlay { HaloLight(kind: .orbit, active: state.isActive, radius: 14) }
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
    }
}

/// A file progress bar. The halo leads the filled head.
public struct GlowUploadBar: View {
    private let progress: Double
    private let filename: String
    private let accessibilityLabelText: String

    public init(progress: Double, filename: String = HaloTuning.uploadFilename, accessibilityLabel: String? = nil) {
        self.progress = progress
        self.filename = filename
        self.accessibilityLabelText = accessibilityLabel ?? filename
    }

    public var body: some View {
        let state = HaloUploadState(progress: progress, filename: filename)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(filename).font(.caption2).foregroundStyle(inkColor(HaloTuning.mute))
                Spacer()
                Text(state.percentLabel).font(.caption2.weight(.semibold)).foregroundStyle(inkColor(HaloTuning.ink))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                    Capsule()
                        .fill(Color.white.opacity(0.16))
                        .frame(width: max(18, geo.size.width * state.clamped))
                }
            }
            .frame(height: 28)
            .overlay {
                HaloLight(kind: .track(head: state.clamped, tail: nil, profile: .comet), active: true, radius: 14)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
    }
}

/// A 0...100 slider. The light sits on the thumb and leaves a comet behind it.
public struct GlowSlider: View {
    @Binding private var value: Double
    private let accessibilityLabelText: String

    public init(value: Binding<Double>, accessibilityLabel: String? = nil) {
        self._value = value
        self.accessibilityLabelText = accessibilityLabel ?? HaloTuning.sliderLabel
    }

    public var body: some View {
        let state = HaloSliderState(value: value)
        VStack(spacing: 8) {
            Text(state.readout)
                .font(.headline.monospacedDigit())
                .foregroundStyle(inkColor(HaloTuning.ink))
            GeometryReader { geo in
                let fraction = state.fraction
                ZStack {
                    Capsule().fill(Color(red: 0.1, green: 0.1, blue: 0.12))
                    Circle()
                        .fill(inkColor(HaloTuning.ink))
                        .frame(width: 22, height: 22)
                        .position(x: 16 + (geo.size.width - 32) * fraction, y: geo.size.height / 2)
                }
                .gesture(drag(width: geo.size.width))
            }
            .frame(height: 32)
            .overlay {
                HaloLight(kind: .track(head: state.fraction, tail: nil, profile: .comet), active: true, radius: 16)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 5.0 : -5.0
            value = min(100, max(0, value + step))
        }
    }

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { gesture in
                let span = max(width - 32, 1)
                let fraction = min(1, max(0, (gesture.location.x - 16) / span))
                value = Double(fraction) * 100
            }
    }
}

/// A glassy pass. Drag to tilt the orb. Pass `art` to replace the orb.
public struct HoloPassCard<Art: View>: View {
    private let title: String
    private let chip: String
    private let accessibilityLabelText: String?
    private let onTilt: (Double, Double) -> Void
    private let art: Art

    @Environment(\.haloStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tiltX = 0.0
    @State private var tiltY = 0.0

    public init(
        title: String = HaloTuning.cardTitle,
        chip: String = HaloTuning.cardChip,
        accessibilityLabel: String? = nil,
        onTilt: @escaping (Double, Double) -> Void = { _, _ in },
        @ViewBuilder art: () -> Art
    ) {
        self.title = title
        self.chip = chip
        self.accessibilityLabelText = accessibilityLabel
        self.onTilt = onTilt
        self.art = art()
    }

    public var body: some View {
        let state = HaloCardState(title: title, chip: chip, tiltX: tiltX, tiltY: tiltY, tiltReactive: style.tiltReactive)
        let hue = HaloColor.sample(palette: .spectrum, position: state.orbHue, hueShift: 0, saturation: style.saturation, custom: [])
        VStack(spacing: 12) {
            orb(hue)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(inkColor(HaloTuning.ink))
            barcode
                .accessibilityHidden(true)
            Text(chip)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.08), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                .foregroundStyle(inkColor(HaloTuning.ink))
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(HaloSurface(radius: 22))
        .overlay { HaloLight(kind: .orbit, active: true, radius: 22) }
        .rotation3DEffect(reduceMotion ? .zero : .degrees(tiltX * 8), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(reduceMotion ? .zero : .degrees(-tiltY * 6), axis: (x: 1, y: 0, z: 0))
        .gesture(drag)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText ?? state.spokenLabel)
    }

    @ViewBuilder private func orb(_ hue: HaloRGB) -> some View {
        if Art.self == EmptyView.self {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, inkColor(hue), inkColor(hue, 0.2)],
                        center: .init(x: 0.35, y: 0.35),
                        startRadius: 2,
                        endRadius: 28
                    )
                )
                .frame(width: 52, height: 52)
                .shadow(color: inkColor(hue, 0.7), radius: 16)
        } else {
            art.frame(width: 64, height: 64)
        }
    }

    private var barcode: some View {
        HStack(spacing: 1) {
            ForEach(Array(HaloBarcode.bits().enumerated()), id: \.offset) { _, bit in
                RoundedRectangle(cornerRadius: 0.5)
                    .fill(bit == 1 ? inkColor(HaloTuning.ink, 0.85) : Color.white.opacity(0.12))
                    .frame(width: 2, height: bit == 1 ? 16 : 10)
            }
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                tiltX = min(1, max(-1, Double(value.translation.width) / 80))
                tiltY = min(1, max(-1, Double(value.translation.height) / 80))
                onTilt(tiltX, tiltY)
            }
            .onEnded { _ in
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.4, dampingFraction: 0.7)) {
                    tiltX = 0
                    tiltY = 0
                }
                onTilt(0, 0)
            }
    }
}

extension HoloPassCard where Art == EmptyView {
    public init(
        title: String = HaloTuning.cardTitle,
        chip: String = HaloTuning.cardChip,
        accessibilityLabel: String? = nil,
        onTilt: @escaping (Double, Double) -> Void = { _, _ in }
    ) {
        self.init(title: title, chip: chip, accessibilityLabel: accessibilityLabel, onTilt: onTilt) { EmptyView() }
    }
}

/// Minus, value, plus. The value flips, and the halo pulses on a change.
public struct GlowStepper: View {
    @Binding private var value: Int
    private let range: ClosedRange<Int>
    private let onChange: (Int) -> Void
    private let accessibilityLabelText: String
    @State private var pulse = false

    public init(
        value: Binding<Int>,
        in range: ClosedRange<Int> = 0...12,
        onChange: @escaping (Int) -> Void = { _ in },
        accessibilityLabel: String? = nil
    ) {
        self._value = value
        self.range = range
        self.onChange = onChange
        self.accessibilityLabelText = accessibilityLabel ?? HaloTuning.stepperLabel
    }

    public var body: some View {
        let state = HaloStepperState(value: value, minimum: range.lowerBound, maximum: range.upperBound)
        HStack {
            Button { step(-1) } label: { Text("−").frame(width: 36, height: 40) }
                .buttonStyle(.plain)
                .foregroundStyle(inkColor(HaloTuning.ink))
                .accessibilityLabel("Decrement")
            Spacer()
            Text(state.readout)
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(inkColor(HaloTuning.ink))
                .contentTransition(.numericText())
            Spacer()
            Button { step(1) } label: { Text("+").frame(width: 36, height: 40) }
                .buttonStyle(.plain)
                .foregroundStyle(inkColor(HaloTuning.ink))
                .accessibilityLabel("Increment")
        }
        .padding(.horizontal, 6)
        .frame(height: 40)
        .modifier(HaloSurface(radius: 20))
        .scaleEffect(pulse ? 1.03 : 1)
        .animation(.easeOut(duration: 0.18), value: pulse)
        .overlay { HaloLight(kind: .orbit, active: true, radius: 20) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
        .accessibilityAdjustableAction { direction in
            step(direction == .increment ? 1 : -1)
        }
        .sensoryFeedback(.selection, trigger: value)
        .task(id: pulse) {
            guard pulse else { return }
            try? await Task.sleep(for: .milliseconds(Int(HaloTuning.stepperFlip * 1000)))
            pulse = false
        }
    }

    private func step(_ delta: Int) {
        var state = HaloStepperState(value: value, minimum: range.lowerBound, maximum: range.upperBound)
        let changed = delta > 0 ? state.increment() : state.decrement()
        guard changed else { return }
        value = state.value
        onChange(state.value)
        pulse = true
    }
}

/// Five stars. Filled stars take spectrum colours, and the halo sweeps under them.
public struct GlowRating: View {
    @Binding private var value: Int
    private let onSelect: (Int) -> Void
    private let accessibilityLabelText: String

    public init(value: Binding<Int>, onSelect: @escaping (Int) -> Void = { _ in }, accessibilityLabel: String? = nil) {
        self._value = value
        self.onSelect = onSelect
        self.accessibilityLabelText = accessibilityLabel ?? HaloTuning.ratingLabel
    }

    public var body: some View {
        let state = HaloRatingState(value: value)
        HStack(spacing: 6) {
            ForEach(0..<HaloTuning.starCount, id: \.self) { index in
                Image(systemName: state.isFilled(index) ? "star.fill" : "star")
                    .foregroundStyle(state.isFilled(index) ? inkColor(state.starColor(index)) : Color.white.opacity(0.28))
                    .onTapGesture { choose(index + 1) }
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 8)
        .overlay {
            HaloLight(
                kind: .track(head: state.sweepFraction, tail: nil, profile: .sweep),
                active: state.clamped > 0,
                radius: 8
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
        .accessibilityAdjustableAction { direction in
            if direction == .increment { choose(min(HaloTuning.starCount, state.clamped + 1)) }
            else { choose(max(0, state.clamped - 1)) }
        }
    }

    private func choose(_ star: Int) {
        var state = HaloRatingState(value: value)
        let next = state.select(star)
        value = next
        onSelect(next)
    }
}

/// Three segments. The halo slides onto the selected one.
public struct GlowSegmented: View {
    @Binding private var selection: Int
    private let segments: [String]
    private let onSelect: (Int) -> Void

    public init(
        selection: Binding<Int>,
        segments: [String] = HaloTuning.defaultSegments,
        onSelect: @escaping (Int) -> Void = { _ in }
    ) {
        self._selection = selection
        self.segments = segments.isEmpty ? HaloTuning.defaultSegments : segments
        self.onSelect = onSelect
    }

    public var body: some View {
        let state = HaloSegmentState(selection: selection, titles: segments)
        HStack(spacing: 0) {
            ForEach(Array(state.titles.enumerated()), id: \.offset) { index, title in
                Button {
                    var next = state
                    selection = next.select(index)
                    onSelect(selection)
                } label: {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(index == state.clampedSelection ? Color.white.opacity(0.08) : Color.clear, in: Capsule())
                        .foregroundStyle(inkColor(index == state.clampedSelection ? HaloTuning.ink : HaloTuning.mute))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title)
                .accessibilityAddTraits(index == state.clampedSelection ? .isSelected : [])
            }
        }
        .padding(4)
        .modifier(HaloSurface(radius: 12))
        .overlay {
            HaloLight(
                kind: .track(head: state.window.end, tail: state.window.start, profile: .sweep),
                active: true,
                radius: 12
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(HaloTuning.segmentLabel)
        .accessibilityValue(state.spokenValue)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// A circular countdown from 0:05 to a check. The halo orbits the ring.
public struct GlowFocusRing<Center: View>: View {
    private let duration: Double
    private let remaining: Double?
    private let accessibilityLabelText: String
    private let center: Center

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var elapsed = 0.0
    @State private var lastDate: Date?

    public init(
        remaining: Double? = nil,
        duration: Double = HaloTuning.timerDuration,
        accessibilityLabel: String? = nil,
        @ViewBuilder center: () -> Center
    ) {
        self.remaining = remaining
        self.duration = duration
        self.accessibilityLabelText = accessibilityLabel ?? HaloTuning.focusLabel
        self.center = center()
    }

    public var body: some View {
        let shown = remaining.map { max(0, duration - $0) } ?? elapsed
        let state = HaloTimerState(elapsed: shown, duration: duration)
        TimelineView(.animation(paused: remaining != nil || state.completed)) { timeline in
            ZStack {
                Circle().stroke(Color.white.opacity(0.14), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: state.ringFraction)
                    .stroke(inkColor(HaloTuning.ink, 0.85), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if Center.self == EmptyView.self {
                    if state.showsCheck {
                        Image(systemName: "checkmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(inkColor(HaloTuning.ink))
                    } else {
                        Text(state.label)
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .foregroundStyle(inkColor(HaloTuning.ink))
                    }
                } else {
                    center
                }
            }
            .padding(8)
            .overlay { HaloLight(kind: .orbit, active: true, radius: 39) }
            .onChange(of: timeline.date) { _, now in
                guard remaining == nil, !state.completed else { return }
                let previous = lastDate ?? now
                let step = min(now.timeIntervalSince(previous), 0.05)
                if step > 0 { elapsed += step }
                lastDate = now
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(state.spokenValue)
    }
}

extension GlowFocusRing where Center == EmptyView {
    public init(remaining: Double? = nil, duration: Double = HaloTuning.timerDuration, accessibilityLabel: String? = nil) {
        self.init(remaining: remaining, duration: duration, accessibilityLabel: accessibilityLabel) { EmptyView() }
    }
}

/// Sliders, preset chips, and color pickers that edit one `HaloConfiguration`.
public struct HaloSettingsPanel: View {
    @Binding private var configuration: HaloConfiguration

    public init(configuration: Binding<HaloConfiguration>) {
        self._configuration = configuration
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
                .font(.headline)
                .foregroundStyle(inkColor(HaloTuning.ink))
            chipRow
            slider("Line width", value: \.lineWidth, range: 0.5...4, format: "%.2f pt")
            slider("Bloom", value: \.bloomRadius, range: 0...36, format: "%.0f")
            slider("Bloom opacity", value: \.bloomOpacity, range: 0...1, format: "%.2f")
            slider("Halo length", value: \.haloLength, range: 0.1...1, format: "%.2f")
            lights
            slider("Speed", value: \.rotationSpeed, range: -2...2, format: "%.2f")
            slider("Start hue", value: \.startHue, range: 0...1, format: "%.2f")
            slider("Hue shift", value: \.hueShiftPerSecond, range: -1...1, format: "%.2f")
            slider("Saturation", value: \.saturation, range: 0...1, format: "%.2f")
            slider("Idle", value: \.idleIntensity, range: 0...1, format: "%.2f")
            slider("Active", value: \.activeIntensity, range: 0...1, format: "%.2f")
            slider("Reduce Motion pulse", value: \.reducedMotionPeriod, range: 0.5...8, format: "%.1f s")
            pickers
            colorRow
            HStack {
                Button("Randomize") {
                    configuration = HaloConfiguration.randomized(seed: UInt64.random(in: 0...UInt64.max))
                }
                .buttonStyle(.borderedProminent)
                .tint(inkColor(HaloTuning.ink))
                .foregroundStyle(inkColor(HaloTuning.surface))
                Button("Reset") { configuration = .standard }
                    .buttonStyle(.bordered)
                    .tint(inkColor(HaloTuning.ink))
            }
        }
        .padding(16)
    }

    private var chipRow: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
            ForEach(HaloPreset.allCases, id: \.self) { preset in
                Button(preset.spokenName) {
                    configuration = preset.configuration
                }
                .buttonStyle(.plain)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(configuration.palette == preset.palette ? Color.white.opacity(0.12) : Color.white.opacity(0.04), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(configuration.palette == preset.palette ? 0.4 : 0.12), lineWidth: 1))
                .foregroundStyle(inkColor(HaloTuning.ink))
                .accessibilityAddTraits(configuration.palette == preset.palette ? .isSelected : [])
            }
        }
    }

    private func slider(_ title: String, value keyPath: WritableKeyPath<HaloConfiguration, Double>, range: ClosedRange<Double>, format: String) -> some View {
        let binding = Binding<Double>(
            get: { configuration[keyPath: keyPath] },
            set: { configuration[keyPath: keyPath] = $0 }
        )
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption).foregroundStyle(inkColor(HaloTuning.mute))
                Spacer()
                Text(String(format: format, binding.wrappedValue))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(inkColor(HaloTuning.ink))
            }
            Slider(value: binding, in: range)
                .tint(inkColor(HaloColor.sample(palette: configuration.palette, position: 0.2, hueShift: configuration.startHue, saturation: configuration.saturation, custom: configuration.customColors)))
        }
    }

    private var lights: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Lights").font(.caption).foregroundStyle(inkColor(HaloTuning.mute))
                Spacer()
                Text("\(configuration.lightCount)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(inkColor(HaloTuning.ink))
            }
            Slider(value: Binding(
                get: { Double(configuration.lightCount) },
                set: { configuration.lightCount = Int($0.rounded()) }
            ), in: 1...4, step: 1)
        }
    }

    private var pickers: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Curve", selection: $configuration.curve) {
                ForEach(HaloCurve.allCases, id: \.self) { Text($0.spokenName).tag($0) }
            }
            Picker("Direction", selection: $configuration.direction) {
                ForEach(HaloDirection.allCases, id: \.self) { Text($0.spokenName).tag($0) }
            }
            Picker("Ground", selection: $configuration.background) {
                ForEach(HaloBackground.allCases, id: \.self) { Text($0.spokenName).tag($0) }
            }
            Picker("Corners", selection: $configuration.cornerStyle) {
                ForEach(HaloCornerStyle.allCases, id: \.self) { Text($0.spokenName).tag($0) }
            }
            Toggle("Tilt hue", isOn: $configuration.tiltReactive)
                .font(.caption)
                .foregroundStyle(inkColor(HaloTuning.ink))
        }
        .pickerStyle(.menu)
        .tint(inkColor(HaloTuning.ink))
    }

    private var colorRow: some View {
        HStack {
            ForEach(0..<min(4, max(2, configuration.customColors.count)), id: \.self) { index in
                ColorPicker("", selection: colorBinding(index), supportsOpacity: false)
                    .labelsHidden()
            }
            Spacer()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Custom colours")
    }

    private func colorBinding(_ index: Int) -> Binding<Color> {
        Binding(
            get: {
                let colors = configuration.customColors
                let rgb = index < colors.count ? colors[index] : HaloTuning.customFallback[0]
                return Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b)
            },
            set: { newColor in
                var colors = configuration.customColors
                while colors.count <= index { colors.append(HaloTuning.customFallback[0]) }
                colors[index] = components(of: newColor)
                configuration.customColors = colors
                configuration.palette = .custom
            }
        )
    }
}

/// The 3×3 kit plus the settings panel. One configuration drives every control.
public struct HaloKitShowcase: View {
    @State private var owned = HaloConfiguration.standard
    private let external: Binding<HaloConfiguration>?

    @State private var airplane = true
    @State private var query = "light"
    @State private var slider = 72.0
    @State private var count = 4
    @State private var rating = 4
    @State private var segment = 1

    public init(configuration: Binding<HaloConfiguration>? = nil) {
        self.external = configuration
    }

    private var configuration: Binding<HaloConfiguration> {
        external ?? $owned
    }

    public var body: some View {
        let tone = configuration.wrappedValue.background.tone
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 4) {
                    Text("HALO")
                        .font(.title2.weight(.semibold))
                        .tracking(6)
                    Text("One light on every edge")
                        .font(.caption)
                        .foregroundStyle(inkColor(HaloTuning.mute))
                }
                .frame(maxWidth: .infinity)
                .foregroundStyle(inkColor(HaloTuning.ink))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 16) {
                    tile("01 Glow Switch") { GlowSwitch(isOn: $airplane, title: "Airplane") }
                    tile("02 Glow Search") { GlowSearchField(text: $query) }
                    tile("03 Glow Upload") { GlowUploadBar(progress: 0.64) }
                    tile("04 Glow Slider") { GlowSlider(value: $slider) }
                    tile("05 Holo Pass") { HoloPassCard() }
                    tile("06 Glow Stepper") { GlowStepper(value: $count, in: 0...12) }
                    tile("07 Glow Rating") { GlowRating(value: $rating) }
                    tile("08 Glow Segmented") { GlowSegmented(selection: $segment) }
                    tile("09 Glow Focus") { GlowFocusRing().frame(height: 88) }
                }
                HaloSettingsPanel(configuration: configuration)
            }
            .padding(16)
        }
        .background(inkColor(tone))
        .haloStyle(configuration.wrappedValue)
        .preferredColorScheme(.dark)
    }

    private func tile<Content: View>(_ caption: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 8) {
            content()
                .frame(maxWidth: .infinity, minHeight: 120)
                .padding(8)
                .modifier(HaloSurface(radius: 22))
            Text(caption)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(inkColor(HaloTuning.mute))
        }
    }
}

public struct HaloKitDemo: View {
    public init() {}
    public var body: some View { HaloKitShowcase() }
}

#Preview("Halo kit") {
    HaloKitDemo()
}
#endif
