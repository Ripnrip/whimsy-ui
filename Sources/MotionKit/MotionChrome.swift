//
//  MotionChrome.swift
//  MotionKit
//
//  Dock, border trail, glow, magnetic pull, tilt, progressive blur,
//  marquee, tab panel and disclosure. Glows and trails are hidden from VoiceOver.
//

#if canImport(SwiftUI)
import SwiftUI
import MotionKitCore

/// SF Symbol stand-in so the dock's icon slot has a default.
public struct MotionDockSymbol: View {
    private let name: String

    public init(name: String) { self.name = name }

    public var body: some View {
        Image(systemName: name)
            .font(.system(size: 22, weight: .medium))
    }
}

/// Icons scale by distance to the pointer or the drag. Each item is a button.
public struct MotionDock<Icon: View>: View {
    private let items: [MotionDockItem]
    private let onSelect: ((MotionDockItem) -> Void)?
    private let icon: (MotionDockItem) -> Icon

    @State private var pointer: CGFloat?
    @State private var pressed: String?
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        items: [MotionDockItem],
        onSelect: ((MotionDockItem) -> Void)? = nil,
        @ViewBuilder icon: @escaping (MotionDockItem) -> Icon
    ) {
        self.items = items
        self.onSelect = onSelect
        self.icon = icon
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        GeometryReader { proxy in
            let slots = MotionDockMath.layout(
                pointer: reduceMotion ? nil : pointer.map { Double($0) },
                count: items.count,
                icon: 48,
                gap: 14,
                containerWidth: Double(proxy.size.width)
            )
            ZStack(alignment: .topLeading) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    let slot = slots.indices.contains(index) ? slots[index] : DockIconSlot(minX: 0, width: 48, scale: 1)
                    let distance = pointer.map { Double($0) - slot.center }
                    let showLabel = labelVisible(distance: distance, pressed: pressed == item.id)
                    Button {
                        onSelect?(item)
                        MotionTick.soft()
                    } label: {
                        icon(item)
                            .foregroundStyle(MotionPaint.color(colors.ink))
                            .frame(width: 48, height: 48)
                            .scaleEffect(slot.scale)
                            .frame(width: slot.width, height: slot.width)
                            .background(MotionPaint.color(colors.card), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(MotionPaint.color(colors.hairline), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title)
                    .overlay(alignment: .top) {
                        if showLabel {
                            Text(item.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(MotionPaint.color(colors.ink))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(MotionPaint.color(colors.card), in: Capsule())
                                .overlay(Capsule().stroke(MotionPaint.color(colors.hairline), lineWidth: 1))
                                .fixedSize()
                                .offset(y: -28)
                                .accessibilityHidden(true)
                        }
                    }
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.35)
                            .onEnded { _ in pressed = item.id }
                    )
                    .position(x: slot.center, y: proxy.size.height - 12 - slot.width / 2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(pointerGesture)
            #if os(macOS)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    pointer = location.x
                case .ended:
                    pointer = nil
                    pressed = nil
                }
            }
            #endif
        }
        .frame(height: 156)
        .onLongPressGesture(minimumDuration: 0.35) {
        } onPressingChanged: { pressing in
            if !pressing { pressed = nil }
        }
    }

    private func scale(for distance: Double?) -> CGFloat {
        guard !reduceMotion, let distance else { return 1 }
        return CGFloat(MotionDockMath.scale(distance: distance))
    }

    private func labelVisible(distance: Double?, pressed: Bool) -> Bool {
        if pressed { return true }
        guard !reduceMotion, let distance else { return false }
        return abs(distance) < 28
    }

    private var pointerGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                pointer = value.location.x
            }
            .onEnded { _ in
                pointer = nil
                pressed = nil
            }
    }
}

extension MotionDock where Icon == MotionDockSymbol {
    /// Built-in SF Symbols from each item's `symbol` name.
    public init(items: [MotionDockItem], onSelect: ((MotionDockItem) -> Void)? = nil) {
        self.init(items: items, onSelect: onSelect) { item in
            MotionDockSymbol(name: item.symbol)
        }
    }
}

/// A light segment traveling the rounded-rect border. Hidden from VoiceOver.
public struct BorderTrail<Content: View>: View {
    private let cornerRadius: Double
    private let content: Content

    @State private var origin = Date()
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(cornerRadius: Double = MotionKitTuning.trailRadius, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        content
            .padding(16)
            .background(MotionPaint.color(colors.card), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(MotionPaint.color(colors.hairline), lineWidth: 1)
            }
            .overlay { trail(colors) }
    }

    @ViewBuilder
    private func trail(_ colors: MotionPalette) -> some View {
        if reduceMotion {
            EmptyView()
        } else if #available(iOS 17, macOS 14, *) {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: false)) { timeline in
                GeometryReader { proxy in
                    let sample = MotionTrail.sample(
                        width: proxy.size.width,
                        height: proxy.size.height,
                        radius: cornerRadius,
                        time: timeline.date.timeIntervalSince(origin) * settings.resolvedSpeed,
                        duration: MotionKitTuning.trailDuration
                    )
                    Circle()
                        .fill(MotionPaint.color(colors.accent))
                        .frame(width: 10, height: 10)
                        .shadow(color: MotionPaint.color(colors.accent).opacity(0.8), radius: 6)
                        .position(x: sample.x, y: sample.y)
                        .accessibilityHidden(true)
                }
            }
        }
    }
}

/// A soft colored glow behind a card. The glow itself is decorative.
public struct GlowEffect<Content: View>: View {
    private let mode: GlowMode
    private let content: Content

    @State private var origin = Date()
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(mode: GlowMode = .breathe, @ViewBuilder content: () -> Content) {
        self.mode = mode
        self.content = content()
    }

    public var body: some View {
        ZStack {
            glow.accessibilityHidden(true)
            content
        }
    }

    @ViewBuilder
    private var glow: some View {
        if #available(iOS 17, macOS 14, *) {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || mode == .steady)) { timeline in
                blob(at: timeline.date)
            }
        } else {
            blob(at: origin)
        }
    }

    private func blob(at date: Date) -> some View {
        let sample = MotionGlow.sample(
            mode: reduceMotion ? .steady : mode,
            time: date.timeIntervalSince(origin) * settings.resolvedSpeed,
            reduceMotion: reduceMotion
        )
        let colors = MotionPaint.palette(for: settings)
        Ellipse()
            .fill(MotionPaint.color(colors.accent).opacity(sample.opacity))
            .blur(radius: 28)
            .scaleEffect(x: 1.05, y: 0.72)
            .rotationEffect(.radians(sample.angle))
            .hueRotation(.degrees(sample.hue * 40))
            .padding(-12)
            .allowsHitTesting(false)
    }
}

private struct MagneticModifier: ViewModifier {
    var radius: Double
    var strength: Double
    var maxPull: Double

    @State private var pull = CGSize.zero
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(reduceMotion ? .zero : pull)
            .overlay {
                GeometryReader { geo in
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard !reduceMotion else { return }
                                    let dx = value.location.x - geo.size.width / 2
                                    let dy = value.location.y - geo.size.height / 2
                                    let offset = MotionMagnetic.offset(
                                        pointerX: Double(dx),
                                        pointerY: Double(dy),
                                        radius: radius,
                                        strength: strength,
                                        maxPull: maxPull
                                    )
                                    pull = CGSize(width: offset.x, height: offset.y)
                                }
                                .onEnded { _ in
                                    withAnimation(.spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)) {
                                        pull = .zero
                                    }
                                }
                        )
                }
            }
    }
}

private struct TiltModifier: ViewModifier {
    var maxDegrees: Double
    var spotlight: Bool

    @State private var angles = TiltAngles(yaw: 0, pitch: 0)
    @State private var sheen = UnitPoint.center
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(reduceMotion ? 0 : angles.pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .rotation3DEffect(.degrees(reduceMotion ? 0 : angles.yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .overlay {
                GeometryReader { geo in
                    ZStack {
                        if spotlight && !reduceMotion {
                            RadialGradient(
                                colors: [Color.white.opacity(0.38), Color.white.opacity(0)],
                                center: sheen,
                                startRadius: 0,
                                endRadius: 120
                            )
                            .blendMode(.plusLighter)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                        }
                        Color.clear
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        guard !reduceMotion else { return }
                                        angles = MotionTilt.angles(
                                            dragX: Double(value.location.x - geo.size.width / 2),
                                            dragY: Double(value.location.y - geo.size.height / 2),
                                            width: Double(geo.size.width),
                                            height: Double(geo.size.height),
                                            maxDegrees: maxDegrees
                                        )
                                        sheen = UnitPoint(
                                            x: motionClamp(Double(value.location.x / max(geo.size.width, 1)), 0, 1),
                                            y: motionClamp(Double(value.location.y / max(geo.size.height, 1)), 0, 1)
                                        )
                                    }
                                    .onEnded { _ in
                                        withAnimation(.spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)) {
                                            angles = TiltAngles(yaw: 0, pitch: 0)
                                            sheen = .center
                                        }
                                    }
                            )
                    }
                }
            }
    }
}

extension View {
    /// Pulls the view toward the pointer, then springs back. Off when Reduce Motion is on.
    public func magnetic(
        radius: Double = MotionKitTuning.magneticRadius,
        strength: Double = MotionKitTuning.magneticStrength,
        maxPull: Double = MotionKitTuning.magneticMaxPull
    ) -> some View {
        modifier(MagneticModifier(radius: radius, strength: strength, maxPull: maxPull))
    }

    /// Tilts in 3D toward a drag, with an optional sheen. Off when Reduce Motion is on.
    public func tilt(maxDegrees: Double = MotionKitTuning.tiltMaxDegrees, spotlight: Bool = true) -> some View {
        modifier(TiltModifier(maxDegrees: maxDegrees, spotlight: spotlight))
    }

    /// A frosted edge whose stops come from `MotionBlur`. The band is decorative.
    public func progressiveBlur(
        _ edge: MotionBlurEdge = .top,
        maxRadius: Double = MotionKitTuning.blurMax
    ) -> some View {
        overlay(alignment: edge == .top ? .top : .bottom) {
            ProgressiveBlurBand(edge: edge, maxRadius: maxRadius)
                .frame(height: 64)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct ProgressiveBlurBand: View {
    var edge: MotionBlurEdge
    var maxRadius: Double
    @Environment(\.motionKitStyle) private var settings

    var body: some View {
        let stops = MotionBlur.stops(edge: edge, maxRadius: maxRadius)
        let cap = max(maxRadius, 1)
        let colors = MotionPaint.palette(for: settings)
        LinearGradient(
            stops: stops.map { stop in
                Gradient.Stop(
                    color: MotionPaint.color(colors.paper).opacity(stop.radius / cap),
                    location: stop.location
                )
            },
            startPoint: .top,
            endPoint: .bottom
        )
        .blur(radius: min(maxRadius * 0.35, 12))
    }
}

/// A marquee that wraps and slows while hovered or pressed.
public struct InfiniteSlider<Content: View>: View {
    private let distance: Double
    private let speed: Double
    private let accessibilityLabelText: String
    private let content: Content

    @State private var origin = Date()
    @State private var hovering = false
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        distance: Double = MotionKitTuning.marqueeDistance,
        speed: Double = MotionKitTuning.marqueeSpeed,
        accessibilityLabel: String,
        @ViewBuilder content: () -> Content
    ) {
        self.distance = distance
        self.speed = speed
        self.accessibilityLabelText = accessibilityLabel
        self.content = content()
    }

    public var body: some View {
        Group {
            if #available(iOS 17, macOS 14, *) {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                    track(at: timeline.date)
                }
            } else {
                track(at: origin)
            }
        }
        .frame(height: 28)
        .clipped()
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in hovering = true }
                .onEnded { _ in hovering = false }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
    }

    private func track(at date: Date) -> some View {
        let time = reduceMotion ? 0 : date.timeIntervalSince(origin)
        let x = MotionMarquee.offset(
            time: time,
            distance: distance,
            speed: speed,
            hovering: hovering,
            hoverFactor: MotionKitTuning.marqueeHover,
            speedMultiplier: settings.resolvedSpeed
        )
        HStack(spacing: 0) {
            content.frame(width: distance, alignment: .leading)
            content.frame(width: distance, alignment: .leading)
        }
        .offset(x: -x)
    }
}

private struct PanelFx: ViewModifier, Animatable, Equatable {
    var opacity: Double
    var y: Double
    var blur: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { AnimatablePair(opacity, AnimatablePair(y, blur)) }
        set {
            opacity = newValue.first
            y = newValue.second.first
            blur = newValue.second.second
        }
    }

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .offset(y: y)
            .blur(radius: max(blur, 0))
    }
}

/// Crossfades, slides and blurs between steps. Reduce Motion is opacity only.
public struct TransitionPanel<Content: View>: View {
    @Binding private var selection: Int
    private let titles: [String]
    private let onSelect: ((Int) -> Void)?
    private let content: (Int) -> Content

    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        selection: Binding<Int>,
        titles: [String],
        onSelect: ((Int) -> Void)? = nil,
        @ViewBuilder content: @escaping (Int) -> Content
    ) {
        _selection = selection
        self.titles = titles
        self.onSelect = onSelect
        self.content = content
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                    let on = selection == index
                    Button {
                        selection = index
                        onSelect?(index)
                    } label: {
                        Text(title)
                            .font(.system(size: 13, weight: .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .foregroundStyle(MotionPaint.color(on ? colors.card : colors.ink))
                            .background(MotionPaint.color(on ? colors.ink : colors.paper), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            ZStack {
                content(clamped)
                    .id(clamped)
                    .transition(panelTransition)
            }
            .animation(panelAnimation, value: selection)
        }
        .accessibilityElement(children: .contain)
    }

    private var clamped: Int {
        guard !titles.isEmpty else { return 0 }
        return min(max(selection, 0), titles.count - 1)
    }

    private var panelTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .modifier(
            active: PanelFx(opacity: 0, y: 10, blur: 8),
            identity: PanelFx(opacity: 1, y: 0, blur: 0)
        )
    }

    private var panelAnimation: Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return .spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)
    }
}

/// Expands with a spring. Reduce Motion fades the body in without travel.
public struct MotionDisclosure<Content: View>: View {
    private let title: String
    @Binding private var isExpanded: Bool
    private let content: Content

    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(title: String, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self.title = title
        _isExpanded = isExpanded
        self.content = content()
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(panelAnimation) { isExpanded.toggle() }
            } label: {
                HStack {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(MotionPaint.color(colors.ink))
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MotionPaint.color(colors.secondary))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            if isExpanded {
                content
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(panelAnimation, value: isExpanded)
        .clipped()
    }

    private var panelAnimation: Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return .spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)
    }
}
#endif
