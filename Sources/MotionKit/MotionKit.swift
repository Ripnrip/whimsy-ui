//
//  MotionKit.swift
//  MotionKit
//
//  The gallery chapter for spring-driven motion: a settings panel and a
//  numbered showcase. Primitives read `.motionKitStyle(_:)` for the spring,
//  the speed, the stagger and the color scheme.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import MotionKitCore
#if canImport(UIKit)
import UIKit
#endif

private struct MotionSettingsKey: EnvironmentKey {
    static let defaultValue = MotionSettings()
}

extension EnvironmentValues {
    /// The spring, speed, stagger and color scheme for MotionKit primitives.
    public var motionKitStyle: MotionSettings {
        get { self[MotionSettingsKey.self] }
        set { self[MotionSettingsKey.self] = newValue }
    }
}

extension View {
    /// Cascades a `MotionSettings` value to every MotionKit primitive inside.
    public func motionKitStyle(_ settings: MotionSettings) -> some View {
        environment(\.motionKitStyle, settings)
    }

    @ViewBuilder
    func motionMatched(_ id: String, in space: Namespace.ID, enabled: Bool) -> some View {
        if enabled {
            matchedGeometryEffect(id: id, in: space)
        } else {
            self
        }
    }
}

enum MotionPaint {
    static func color(_ rgb: MotionRGB) -> Color {
        Color(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b)
    }

    static func palette(for settings: MotionSettings) -> MotionPalette {
        MotionPalette.resolve(settings.scheme)
    }
}

enum MotionTick {
    static func soft() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }
}

struct MotionReplay: View {
    var title: String
    var action: () -> Void
    @Environment(\.motionKitStyle) private var settings

    var body: some View {
        let colors = MotionPaint.palette(for: settings)
        Button(action: action) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(MotionPaint.color(colors.ink))
                .frame(width: 32, height: 32)
                .background(MotionPaint.color(colors.card), in: Circle())
                .overlay(Circle().stroke(MotionPaint.color(colors.hairline), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Replay \(title)")
    }
}

struct MotionBlock<Content: View>: View {
    var index: String
    var title: String
    var replay: () -> Void
    @ViewBuilder var content: () -> Content
    @Environment(\.motionKitStyle) private var settings

    var body: some View {
        let colors = MotionPaint.palette(for: settings)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(index)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(MotionPaint.color(colors.secondary))
                Text(title)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(MotionPaint.color(colors.ink))
                Spacer(minLength: 8)
                MotionReplay(title: title, action: replay)
            }
            content()
        }
    }
}

/// Spring preset, speed, stagger and appearance. Put it above the primitives
/// and pass the same value to `.motionKitStyle(_:)`.
public struct MotionSettingsPanel: View {
    @Binding private var settings: MotionSettings
    @Environment(\.motionKitStyle) private var ambient

    public init(settings: Binding<MotionSettings>) {
        _settings = settings
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        VStack(alignment: .leading, spacing: 16) {
            Text("Motion")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(MotionPaint.color(colors.secondary))
                .textCase(.uppercase)
                .tracking(1.2)

            chipRow(colors)
            sliderRow(
                title: "Speed",
                value: $settings.speed,
                range: 0.25...2.5,
                caption: String(format: "%.2f×", settings.resolvedSpeed),
                colors: colors
            )
            sliderRow(
                title: "Stagger",
                value: $settings.stagger,
                range: 0...0.12,
                caption: String(format: "%.0f ms", settings.resolvedStagger * 1000),
                colors: colors
            )
            if settings.preset == .custom {
                sliderRow(
                    title: "Response",
                    value: $settings.customResponse,
                    range: 0.15...1.2,
                    caption: String(format: "%.2f s", settings.response),
                    colors: colors
                )
                sliderRow(
                    title: "Damping",
                    value: $settings.customDamping,
                    range: 0.2...1.2,
                    caption: String(format: "%.2f", settings.damping),
                    colors: colors
                )
            } else {
                Text("Response \(String(format: "%.2f", settings.response)) s · damping \(String(format: "%.2f", settings.damping))")
                    .font(.system(size: 13))
                    .foregroundStyle(MotionPaint.color(colors.secondary))
            }
            schemeRow(colors)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MotionPaint.color(colors.card), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(MotionPaint.color(colors.hairline), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Motion settings")
    }

    private func chipRow(_ colors: MotionPalette) -> some View {
        HStack(spacing: 8) {
            ForEach(MotionSpringPreset.allCases, id: \.rawValue) { preset in
                let on = settings.preset == preset
                Button {
                    settings.preset = preset
                } label: {
                    Text(preset.spokenName)
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .foregroundStyle(MotionPaint.color(on ? colors.card : colors.ink))
                        .background(MotionPaint.color(on ? colors.ink : colors.paper), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        caption: String,
        colors: MotionPalette
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.system(size: 14, weight: .medium))
                Spacer()
                Text(caption)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(MotionPaint.color(colors.secondary))
            }
            .foregroundStyle(MotionPaint.color(colors.ink))
            Slider(value: value, in: range)
                .tint(MotionPaint.color(colors.accent))
                .accessibilityLabel(title)
        }
    }

    private func schemeRow(_ colors: MotionPalette) -> some View {
        HStack(spacing: 8) {
            ForEach(MotionColorScheme.allCases, id: \.rawValue) { scheme in
                let on = settings.scheme == scheme
                Button {
                    settings.scheme = scheme
                } label: {
                    Text(scheme.spokenName)
                        .font(.system(size: 13, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(MotionPaint.color(on ? colors.card : colors.ink))
                        .background(MotionPaint.color(on ? colors.accent : colors.paper), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(scheme.spokenName) appearance")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// Numbered scroll of the ten primitives, with a replay control on each
/// and the settings panel at the top.
public struct MotionKitShowcase: View {
    @State private var settings = MotionSettings()
    @State private var textTrigger = 0
    @State private var shimmerTrigger = 0
    @State private var scrambleTrigger = 0
    @State private var morphTrigger = 0
    @State private var plain = 100.0
    @State private var money = 1300.0
    @State private var percent = 46.0
    @State private var dockNote = "Choose an icon"
    @State private var glowMode: GlowMode = .breathe
    @State private var tab = 0
    @State private var disclosed = false

    public init() {}

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Motion Kit")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(MotionPaint.color(colors.ink))
                    Text("Ten quiet primitives. Springs, not timelines.")
                        .font(.system(size: 15))
                        .foregroundStyle(MotionPaint.color(colors.secondary))
                }
                MotionSettingsPanel(settings: $settings)
                MotionBlock(index: "01", title: "Morphing Dialog", replay: {}) {
                    DialogDemo()
                }
                MotionBlock(index: "02", title: "Text Effect", replay: { textTrigger += 1 }) {
                    TextEffect("Arrive quietly", unit: .character, preset: .fadeInBlur, trigger: textTrigger)
                        .font(.system(size: 28, weight: .semibold, design: .default))
                }
                MotionBlock(index: "03", title: "Text Shimmer", replay: { shimmerTrigger += 1 }) {
                    TextShimmer("A moving highlight", trigger: shimmerTrigger)
                        .font(.system(size: 28, weight: .semibold, design: .default))
                }
                MotionBlock(index: "04", title: "Scramble and Morph", replay: {
                    scrambleTrigger += 1
                    morphTrigger += 1
                }) {
                    VStack(alignment: .leading, spacing: 16) {
                        TextScramble(text: "LUMEN", trigger: scrambleTrigger)
                        TextMorph(from: "Spring", to: "String", trigger: morphTrigger)
                    }
                }
                MotionBlock(index: "05", title: "Animated Number", replay: { cycleAmount() }) {
                    VStack(alignment: .leading, spacing: 18) {
                        numberLine("99 → 100", AnimatedNumber(value: plain, format: .decimal))
                        numberLine("$1,299 → $1,300", AnimatedNumber(value: money, format: .currency))
                        numberLine("48% → 46%", AnimatedNumber(value: percent, format: .percent))
                    }
                    .padding(.top, 8)
                }
                MotionBlock(index: "06", title: "Dock", replay: { dockNote = "Choose an icon" }) {
                    VStack(alignment: .leading, spacing: 8) {
                        MotionDock(items: MotionDockItem.samples) { item in
                            dockNote = item.title
                        }
                        Text(dockNote)
                            .font(.system(size: 13))
                            .foregroundStyle(MotionPaint.color(colors.secondary))
                    }
                }
                MotionBlock(index: "07", title: "Border and Glow", replay: { glowMode = glowMode == .breathe ? .rotate : .breathe }) {
                    GlowEffect(mode: glowMode) {
                        BorderTrail {
                            Text("EB27")
                                .font(.system(size: 20, weight: .semibold, design: .default))
                                .frame(maxWidth: .infinity, minHeight: 72)
                        }
                    }
                }
                MotionBlock(index: "08", title: "Magnetic and Tilt", replay: {}) {
                    HStack(spacing: 12) {
                        sampleCard("Magnetic", colors)
                            .magnetic()
                        sampleCard("Tilt", colors)
                            .tilt(spotlight: true)
                    }
                }
                MotionBlock(index: "09", title: "Blur and Slider", replay: {}) {
                    VStack(alignment: .leading, spacing: 16) {
                        sampleCard("The edge softens as the page passes under it.", colors)
                            .progressiveBlur(.bottom)
                        InfiniteSlider(accessibilityLabel: "Motion, spring, stagger, quiet") {
                            Text("MOTION  ·  SPRING  ·  STAGGER  ·  QUIET  ·  ")
                                .font(.system(size: 13, weight: .medium, design: .monospaced))
                                .foregroundStyle(MotionPaint.color(colors.secondary))
                        }
                    }
                }
                MotionBlock(index: "10", title: "Panels", replay: {
                    tab = (tab + 1) % 3
                    disclosed.toggle()
                }) {
                    VStack(alignment: .leading, spacing: 16) {
                        TransitionPanel(selection: $tab, titles: ["Overview", "Materials", "Shipping"]) { index in
                            Text(panelCopy[index])
                                .font(.system(size: 15))
                                .foregroundStyle(MotionPaint.color(colors.ink))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 8)
                        }
                        MotionDisclosure(title: "How the spring settles", isExpanded: $disclosed) {
                            Text("Smooth damping arrives without passing the target. Bouncy damping goes past it, then comes back.")
                                .font(.system(size: 14))
                                .foregroundStyle(MotionPaint.color(colors.secondary))
                                .padding(.top, 4)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 28)
        }
        .background(MotionPaint.color(colors.paper).ignoresSafeArea())
        .motionKitStyle(settings)
        .preferredColorScheme(settings.scheme == .dark ? .dark : .light)
    }

    private var panelCopy: [String] {
        [
            "A compact lamp for a desk. The shade is paper and the stem is brass.",
            "Linen shade, cloth cord, a base that sits flush.",
            "Ships in a small crate. No assembly.",
        ]
    }

    private func cycleAmount() {
        plain = plain == 100 ? 99 : 100
        money = money == 1300 ? 1299 : 1300
        percent = percent == 46 ? 48 : 46
    }

    private func numberLine(_ caption: String, _ number: some View) -> some View {
        let colors = MotionPaint.palette(for: settings)
        return VStack(alignment: .leading, spacing: 6) {
            Text(caption)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(MotionPaint.color(colors.secondary))
            number
        }
    }

    private func sampleCard(_ title: String, _ colors: MotionPalette) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(MotionPaint.color(colors.ink))
            .frame(maxWidth: .infinity, minHeight: 96)
            .background(MotionPaint.color(colors.card), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(MotionPaint.color(colors.hairline), lineWidth: 1)
            )
    }
}

#Preview("Motion Kit") {
    MotionKitShowcase()
}
#endif
