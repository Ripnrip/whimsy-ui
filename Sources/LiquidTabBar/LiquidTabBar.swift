//
//  LiquidTabBar.swift
//  LiquidTabBar
//
//  A floating glass capsule over a photo feed. The active tab is a liquid blob
//  whose leading edge leads and trailing edge lags. Dragging scrubs the blob
//  with rubber-banding at the ends. Search morphs the capsule into a field.
//  Reduce Motion crossfades the blob and fades the search field.
//  Springs, stagger and the morph live in LiquidTabBarCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import LiquidTabBarCore

/// A liquid-glass tab bar with a search morph.
///
/// ```swift
/// LiquidTabBar(selection: $tab, configuration: $config, onSelect: { index in open(index) })
/// LiquidTabBar(selection: $tab, query: $query) {
///     SuggestionList(query: query)
/// }
/// ```
///
/// `onSelect` fires with the tab index. The suggestions slot grows from the bar.
/// VoiceOver reads each tab as "Saved, tab 2 of 5, selected".
public struct LiquidTabBar<Suggestions: View>: View {
    @Binding private var selection: Int
    @Binding private var configuration: LiquidTabBarConfiguration
    @Binding private var query: String
    private let onSelect: (Int) -> Void
    private let suggestions: Suggestions

    @State private var model: LiquidTabModel
    @State private var lastDate: Date?
    @State private var hapticTick = 0
    @State private var dragActive = false
    @State private var pressIndex: Int?
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    public init(
        selection: Binding<Int>,
        configuration: Binding<LiquidTabBarConfiguration> = .constant(.default),
        query: Binding<String> = .constant(""),
        onSelect: @escaping (Int) -> Void = { _ in },
        @ViewBuilder suggestions: () -> Suggestions
    ) {
        _selection = selection
        _configuration = configuration
        _query = query
        self.onSelect = onSelect
        self.suggestions = suggestions()
        var config = configuration.wrappedValue
        config.reduceMotion = config.reduceMotion
        _model = State(initialValue: LiquidTabModel(configuration: config, selection: selection.wrappedValue))
    }

    public var body: some View {
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - LiquidTabTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - LiquidTabTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: LiquidTabTuning.sceneWidth, height: LiquidTabTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(LiquidTabHaptics(enabled: configuration.haptics, tick: hapticTick))
        .onAppear {
            syncEnvironment()
            model.apply(configuration)
            if selection != model.selectedIndex { _ = model.select(selection) }
        }
        .onChange(of: reduceMotion) { _, _ in syncEnvironment() }
        .onChange(of: colorScheme) { _, _ in syncEnvironment() }
        .onChange(of: configuration) { _, next in
            model.apply(resolved(next))
        }
        .onChange(of: selection) { _, next in
            guard next != model.selectedIndex, model.phase == .tabs else { return }
            note(model.select(next))
        }
        .onChange(of: query) { _, text in model.setQuery(text) }
        .onChange(of: model.phase) { _, phase in
            searchFocused = phase == .search
        }
    }

    private var scene: some View {
        let pose = model.pose
        return ZStack(alignment: .topLeading) {
            glass(pose)
            blob(pose)
            tabs(pose)
            searchChrome(pose)
            suggestionsSheet(pose)
        }
        .frame(width: LiquidTabTuning.sceneWidth, height: LiquidTabTuning.sceneHeight, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(LiquidTabTuning.accessibilityBar)
    }

    private func glass(_ pose: LiquidTabPose) -> some View {
        let fill = pose.dark ? LiquidTabTuning.glassFillDark : LiquidTabTuning.glassFill
        return Capsule(style: .continuous)
            .fill(rgb(fill).opacity(pose.dark ? 0.28 : 0.16))
            .background {
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .blur(radius: configuration.glassBlur * 0.22)
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.85),
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.55),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2 * configuration.glassThickness
                    )
            }
            .overlay {
                if !metalEnabled {
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.55 + 0.25 * pose.refraction), lineWidth: 2.4)
                        .blur(radius: 1.2)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: pose.barWidth, height: pose.barHeight)
            .modifier(LiquidTabGlassShader(
                enabled: metalEnabled,
                width: pose.barWidth,
                height: pose.barHeight,
                strength: configuration.refractionStrength,
                progress: pose.refraction
            ))
            .shadow(color: Color.black.opacity(0.16), radius: 18, y: 8)
            .position(x: pose.barX + pose.barWidth / 2, y: pose.barY + pose.barHeight / 2)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func blob(_ pose: LiquidTabPose) -> some View {
        Capsule(style: .continuous)
            .fill(rgb(configuration.tint).opacity(pose.dark ? 0.42 : 0.28))
            .frame(width: max(pose.blobWidth, 8), height: pose.blobHeight)
            .position(
                x: pose.blobCenter,
                y: pose.barY + pose.barHeight / 2
            )
            .opacity(pose.blobOpacity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func tabs(_ pose: LiquidTabPose) -> some View {
        let count = configuration.tabs.count
        return ZStack(alignment: .topLeading) {
            ForEach(Array(configuration.tabs.enumerated()), id: \.element.id) { index, tab in
                let slot = pose.barWidth / Double(max(count, 1))
                let x = pose.barX + slot * (Double(index) + 0.5) + pose.tabOffsetX[index]
                let selected = index == pose.selectedIndex && pose.phase == .tabs
                let tint = selected ? rgb(configuration.tint) : (pose.dark ? rgb(LiquidTabTuning.inkDark) : rgb(LiquidTabTuning.inkMuted))
                VStack(spacing: 2) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 18, weight: .semibold))
                        if let badge = tab.badge, badge > 0 {
                            Text(badge > 99 ? "99+" : "\(badge)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(rgb(LiquidTabTuning.badgeFill), in: Capsule())
                                .scaleEffect(pose.badgeScale)
                                .opacity(pose.badgeOpacity)
                                .offset(x: 10, y: -8)
                                .accessibilityHidden(true)
                        }
                    }
                    if configuration.showsLabels {
                        Text(tab.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                }
                .foregroundStyle(tint)
                .scaleEffect(pose.pressScale[index] * pose.iconBounce[index] * pose.tabScale[index])
            .opacity(pose.tabOpacity[index])
            .blur(radius: pose.tabOpacity[index] < 0.98 && pose.tabOpacity[index] > 0.02 ? LiquidTabTuning.crossfadeBlur : 0)
                .position(x: x, y: pose.barY + pose.barHeight / 2)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(LiquidTabMath.accessibilityTabLabel(
                    title: tab.title,
                    index: index,
                    count: count,
                    selected: selected,
                    badge: tab.badge
                ))
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                .accessibilityHidden(pose.phase != .tabs)
            }
        }
        .gesture(barGesture(pose))
        .opacity(pose.phase == .search ? 0 : 1)
    }

    private func searchChrome(_ pose: LiquidTabPose) -> some View {
        HStack(spacing: 10) {
            Button {
                note(model.closeSearch())
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(pose.dark ? rgb(LiquidTabTuning.inkDark) : rgb(LiquidTabTuning.ink))
                    .frame(width: 32, height: 32)
            }
            .scaleEffect(pose.chevronScale)
            .opacity(pose.chevronOpacity)
            .accessibilityLabel(LiquidTabTuning.backLabel)

            HStack(spacing: 2) {
                TextField(pose.typedPlaceholder.isEmpty ? LiquidTabTuning.searchPlaceholder : pose.typedPlaceholder, text: $query)
                    .focused($searchFocused)
                    .textFieldStyle(.plain)
                    .accessibilityLabel(LiquidTabTuning.searchFieldLabel)
                if pose.caretOn && query.isEmpty {
                    Rectangle()
                        .fill(rgb(configuration.tint))
                        .frame(width: 1.5, height: 18)
                        .accessibilityHidden(true)
                }
            }
            .opacity(pose.fieldOpacity)
        }
        .padding(.horizontal, 14)
        .frame(width: pose.barWidth, height: pose.barHeight)
        .position(x: pose.barX + pose.barWidth / 2, y: pose.barY + pose.barHeight / 2)
        .opacity(max(pose.fieldOpacity, pose.chevronOpacity))
        .allowsHitTesting(pose.phase == .search || pose.phase == .morphing)
    }

    private func suggestionsSheet(_ pose: LiquidTabPose) -> some View {
        let rise = pose.suggestionsProgress
        return suggestions
            .padding(12)
            .frame(width: pose.barWidth, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(LiquidTabTuning.enterScale + (1 - LiquidTabTuning.enterScale) * rise, anchor: .bottom)
            .opacity(rise)
            .blur(radius: rise < 0.98 && rise > 0.02 ? LiquidTabTuning.crossfadeBlur * (1 - rise) : 0)
            .position(
                x: pose.barX + pose.barWidth / 2,
                y: pose.barY - 8 - 54 * rise
            )
            .allowsHitTesting(rise > 0.6)
            .accessibilityHidden(rise < 0.5)
    }

    private func barGesture(_ pose: LiquidTabPose) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let x = Double(value.location.x)
                if !dragActive && hypot(value.translation.width, value.translation.height) > LiquidTabTuning.dragSlop {
                    dragActive = true
                    model.dragBegan(x: x)
                } else if dragActive {
                    model.dragMoved(x: x, dt: 1.0 / 60.0)
                } else if pressIndex == nil {
                    let index = LiquidTabMath.nearestTab(x: x, barX: pose.barX, barWidth: pose.barWidth, count: configuration.tabs.count)
                    pressIndex = index
                    _ = model.pressDown(index: index)
                }
            }
            .onEnded { value in
                let dragged = dragActive
                dragActive = false
                if dragged {
                    note(model.dragEnded())
                    selection = model.selectedIndex
                    onSelect(model.selectedIndex)
                } else if let index = pressIndex {
                    let travel = hypot(value.translation.width, value.translation.height)
                    if travel <= LiquidTabTuning.pressHysteresis {
                        note(model.pressUp(index: index, dragged: false))
                        if model.phase == .tabs {
                            selection = model.selectedIndex
                            onSelect(index)
                        }
                    } else {
                        _ = model.pressUp(index: index, dragged: true)
                    }
                }
                pressIndex = nil
            }
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / LiquidTabTuning.sceneWidth, size.height / LiquidTabTuning.sceneHeight)
    }

    private func advance(to date: Date) {
        let previous = lastDate ?? date
        lastDate = date
        let dt = min(max(date.timeIntervalSince(previous), 0), 0.05)
        if dt > 0 { note(model.step(dt)) }
        if model.phase == .tabs, selection != model.selectedIndex {
            selection = model.selectedIndex
        }
    }

    private func syncEnvironment() {
        var next = configuration
        next.reduceMotion = configuration.reduceMotion || reduceMotion
        if configuration.background == .auto {
            // Pose uses configuration.background; auto stays light unless the panel forces dark.
        }
        model.apply(resolved(next))
        model.setReduceMotion(next.reduceMotion)
    }

    private func resolved(_ config: LiquidTabBarConfiguration) -> LiquidTabBarConfiguration {
        var next = config.clamped()
        next.reduceMotion = config.reduceMotion || reduceMotion
        return next
    }

    private func note(_ events: [LiquidTabEvent]) {
        if events.contains(.haptic) { hapticTick += 1 }
        if case .selected(let index)? = events.first(where: {
            if case .selected = $0 { return true }
            return false
        }) {
            selection = index
            onSelect(index)
        }
    }

    private func rgb(_ color: LiquidTabRGB) -> Color {
        Color(.sRGB, red: color.red, green: color.green, blue: color.blue, opacity: 1)
    }
}

extension LiquidTabBar where Suggestions == EmptyView {
    public init(
        selection: Binding<Int>,
        configuration: Binding<LiquidTabBarConfiguration> = .constant(.default),
        query: Binding<String> = .constant(""),
        onSelect: @escaping (Int) -> Void = { _ in }
    ) {
        self.init(selection: selection, configuration: configuration, query: query, onSelect: onSelect) {
            EmptyView()
        }
    }
}

private struct LiquidTabHaptics: ViewModifier {
    var enabled: Bool
    var tick: Int

    func body(content: Content) -> some View {
        if enabled {
            content.sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: tick)
        } else {
            content
        }
    }
}

private struct LiquidTabGlassShader: ViewModifier {
    var enabled: Bool
    var width: Double
    var height: Double
    var strength: Double
    var progress: Double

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
            let lib = ShaderLibrary.bundle(.module)
            content
                .distortionEffect(
                    lib.liquidTabRefract(
                        .float2(Float(width), Float(height)),
                        .float(Float(strength)),
                        .float(Float(progress))
                    ),
                    maxSampleOffset: CGSize(width: 18, height: 18)
                )
                .colorEffect(
                    lib.liquidTabRim(
                        .float2(Float(width), Float(height)),
                        .float(Float(strength)),
                        .float(Float(progress))
                    )
                )
        } else {
            content
        }
    }
}

/// Live knobs for glass, stretch, springs, labels, appearance, search and haptics.
public struct LiquidTabBarSettingsPanel: View {
    @Binding private var configuration: LiquidTabBarConfiguration

    public init(configuration: Binding<LiquidTabBarConfiguration>) {
        _configuration = configuration
    }

    public var body: some View {
        Form {
            Section("Glass") {
                slider("Thickness", value: $configuration.glassThickness, range: LiquidTabTuning.minGlassThickness...LiquidTabTuning.maxGlassThickness)
                slider("Blur", value: $configuration.glassBlur, range: LiquidTabTuning.minGlassBlur...LiquidTabTuning.maxGlassBlur)
                slider("Refraction", value: $configuration.refractionStrength, range: LiquidTabTuning.minRefraction...LiquidTabTuning.maxRefraction)
            }
            Section("Blob") {
                slider("Stretch", value: $configuration.blobStretch, range: LiquidTabTuning.minBlobStretch...LiquidTabTuning.maxBlobStretch)
                slider("Response", value: $configuration.springResponse, range: LiquidTabTuning.minSpringResponse...LiquidTabTuning.maxSpringResponse)
                slider("Damping", value: $configuration.springDamping, range: LiquidTabTuning.minSpringDamping...LiquidTabTuning.maxSpringDamping)
            }
            Section("Bar") {
                Toggle("Labels", isOn: $configuration.showsLabels)
                Toggle("Search", isOn: $configuration.searchEnabled)
                Toggle("Haptics", isOn: $configuration.haptics)
                Toggle("Reduce Motion", isOn: $configuration.reduceMotion)
                Picker("Background", selection: $configuration.background) {
                    Text("Light").tag(LiquidTabBackground.light)
                    Text("Dark").tag(LiquidTabBackground.dark)
                    Text("Auto").tag(LiquidTabBackground.auto)
                }
            }
        }
        .onChange(of: configuration) { _, _ in
            configuration = configuration.clamped()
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

/// Scrolling photo feed behind the bar so the glass and refraction read clearly.
public struct LiquidTabBarShowcase: View {
    @State private var selection = 0
    @State private var configuration = LiquidTabBarConfiguration.default
    @State private var query = ""
    @State private var showSettings = false

    public init() {}

    public var body: some View {
        ZStack(alignment: .bottom) {
            photoFeed
            LiquidTabBar(selection: $selection, configuration: $configuration, query: $query, onSelect: { _ in }) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(LiquidTabTuning.suggestions, id: \.self) { item in
                        Text(item).font(.subheadline)
                    }
                }
            }
            if showSettings {
                LiquidTabBarSettingsPanel(configuration: $configuration)
                    .frame(maxHeight: 360)
                    .background(.regularMaterial)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(showSettings ? "Done" : "Settings") { showSettings.toggle() }
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var photoFeed: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(0..<8, id: \.self) { index in
                    oceanBand(index)
                        .frame(height: 220)
                        .overlay(alignment: .bottomLeading) {
                            Text(index.isMultiple(of: 2) ? "Pacific swell" : "Evening tide")
                                .font(.title3.bold())
                                .foregroundStyle(.white)
                                .padding(20)
                        }
                }
            }
        }
        .background(configuration.background == .dark ? Color.black : Color(red: 0.05, green: 0.22, blue: 0.38))
    }

    private func oceanBand(_ index: Int) -> some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.22 + Double(index) * 0.02, blue: 0.38),
                Color(red: 0.10, green: 0.42, blue: 0.58),
                Color(red: 0.78, green: 0.90, blue: 0.94),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// Gallery page. Home starts selected over the ocean feed.
public struct LiquidTabBarDemo: View {
    public init() {}

    public var body: some View {
        LiquidTabBarShowcase()
    }
}

#Preview("Liquid tab bar") {
    LiquidTabBarDemo()
}

#Preview("Settings") {
    LiquidTabBarSettingsPanel(configuration: .constant(.default))
}
#endif
