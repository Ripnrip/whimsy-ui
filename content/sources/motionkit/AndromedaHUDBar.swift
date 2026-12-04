// AndromedaHUDBar.swift
//
// Interaction patterns adapted from Hermes Agent's desktop "HUD mode"
// (NousResearch/hermes-agent, MIT) and re-expressed in SwiftUI against the
// Andromeda design system. Hermes ships Electron/React/Python — there is no
// Swift to copy, so this is a clean reimplementation of the *ideas*, not the
// code. What was worth taking, and why:
//
//   1. Hold-to-drag on the composer — a chrome-free always-on-top bar has no
//      titlebar, so Hermes makes a *held* press grab the window while a quick
//      press still types. Andromeda's floating command center is specified as
//      borderless + non-activating (andromeda-ui), so it has the same problem.
//   2. Snap-to-pointer — a global hotkey that jumps the panel to the cursor.
//   3. Position-as-context — the bar's location resolves "this"/"here" to
//      whatever sits underneath it. This lines up exactly with Andromeda's
//      scope-aware UI rule: always state whose/which scope is being viewed.
//   4. Context-usage meter with a per-category breakdown, so you can see what
//      is eating the window before compression kicks in.
//   5. Failure cards that name the failing layer instead of a generic toast —
//      the same instinct as Andromeda's truth-in-UI / CAVEAT discipline.
//
// Deliberately NOT adopted: Hermes' theme system (VS Code Marketplace theme
// import) — andromeda-ui's standing rule is one visual system, never a second
// theme. Also skipped: bot roster, tabs/panes, terminal, Electron plumbing.
//
// Conventions (swift-skill): Swift 6 strict concurrency, @MainActor on stateful
// views, Sendable value types, Reduce Motion honored, no color-only status.

import SwiftUI

// MARK: - 1. Hold-to-drag (Hermes: "a quick press still types; a held press grabs the window")

/// Reports a drag translation only after the press has been *held*, so the
/// same surface can host both text entry and window movement.
///
/// `onChanged` receives the running translation; `onEnded` fires once the
/// gesture completes. Wire these to window movement (see `AndromedaHUDPanel`).
struct AndromedaHoldToDrag: ViewModifier {
    var holdDuration: Double = 0.35
    var onChanged: (CGSize) -> Void
    var onEnded: () -> Void

    @State private var isArmed = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                // Honest affordance: the bar cannot be dragged until armed,
                // and there is no titlebar to hint at it, so say so.
                if isArmed {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(AndromedaTheme.primary)
                        .padding(5)
                        .transition(.opacity)
                }
            }
            .gesture(
                LongPressGesture(minimumDuration: holdDuration)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onChanged { value in
                        switch value {
                        case .first:
                            if !isArmed { isArmed = true }
                        case .second(_, let drag):
                            if !isArmed { isArmed = true }
                            if let drag { onChanged(drag.translation) }
                        }
                    }
                    .onEnded { _ in
                        isArmed = false
                        onEnded()
                    }
            )
            .accessibilityHint("Press and hold, then drag, to move the HUD")
    }
}

extension View {
    /// Hold-then-drag, for chrome-free windows with no titlebar.
    func andromedaHoldToDrag(
        holdDuration: Double = 0.35,
        onChanged: @escaping (CGSize) -> Void,
        onEnded: @escaping () -> Void = {}
    ) -> some View {
        modifier(AndromedaHoldToDrag(holdDuration: holdDuration, onChanged: onChanged, onEnded: onEnded))
    }
}

// MARK: - 2. Position-as-context scope chip

/// Andromeda's scope rule + Hermes' position-as-context idea: the HUD states
/// what "this"/"here" currently resolves to, rather than leaving it implicit.
struct AndromedaScopeChip: View {
    let scope: String
    /// `nil` when the HUD cannot determine what is underneath it. We say so
    /// rather than inventing a target.
    var target: String?

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: target == nil ? "viewfinder.trapezoid" : "viewfinder")
                .font(.system(size: 9, weight: .bold))
            Text(scope.uppercased())
                .tracking(1.2)
            if let target {
                Text("/")
                    .foregroundStyle(AndromedaTheme.border)
                Text(target)
                    .foregroundStyle(AndromedaTheme.primary)
            } else {
                Text("NO TARGET")
                    .foregroundStyle(AndromedaTheme.spec)
                    .tracking(1.2)
            }
        }
        .font(AndromedaTheme.Font.mono(size: 10))
        .foregroundStyle(AndromedaTheme.mutedForeground)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(AndromedaTheme.muted, in: Capsule())
        .overlay(Capsule().strokeBorder(AndromedaTheme.border, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Scope \(scope), target \(target ?? "none")")
    }
}

// MARK: - 3. Context-usage meter

struct ContextSlice: Identifiable, Sendable, Hashable {
    let id: String
    let label: String
    let tokens: Int

    init(label: String, tokens: Int) {
        self.id = label
        self.label = label
        self.tokens = tokens
    }
}

/// Clearly-labelled sample data. Per swift-skill, demo rows must read as demo.
extension Array where Element == ContextSlice {
    static let sampleBreakdown: [ContextSlice] = [
        .init(label: "system prompt", tokens: 2_400),
        .init(label: "tool definitions", tokens: 5_100),
        .init(label: "skills", tokens: 3_200),
        .init(label: "memory", tokens: 6_800),
        .init(label: "conversation", tokens: 21_500),
    ]
}

/// Live "% full" meter for a context window, with a per-category popover.
/// Note on color: the Andromeda palette has no red by design, so the amber
/// `partial` token is the highest severity — the mono word carries CRITICAL.
@MainActor
struct AndromedaContextMeter: View {
    let used: Int
    let capacity: Int
    var breakdown: [ContextSlice] = []

    @State private var showBreakdown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fraction: Double {
        guard capacity > 0 else { return 0 }
        return min(1, Double(used) / Double(capacity))
    }

    private var level: (word: String, color: Color) {
        switch fraction {
        case ..<0.70: ("NOMINAL", AndromedaTheme.signal)
        case ..<0.90: ("ELEVATED", AndromedaTheme.partial)
        default: ("CRITICAL", AndromedaTheme.partial)
        }
    }

    var body: some View {
        Button {
            showBreakdown.toggle()
        } label: {
            HStack(spacing: 7) {
                Circle()
                    .fill(level.color)
                    .frame(width: 6, height: 6)
                Text("\(Int(fraction * 100))% FULL")
                    .font(AndromedaTheme.Font.mono(size: 10))
                    .tracking(1.2)
                    .foregroundStyle(AndromedaTheme.foreground)
                Capsule()
                    .fill(AndromedaTheme.border)
                    .frame(width: 44, height: 3)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(level.color)
                            .frame(width: 44 * fraction, height: 3)
                    }
                Text(level.word)
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .tracking(1.2)
                    .foregroundStyle(level.color)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: fraction)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Context window \(Int(fraction * 100)) percent full, \(level.word)")
        .popover(isPresented: $showBreakdown, arrowEdge: .top) {
            AndromedaContextBreakdown(slices: breakdown, capacity: capacity)
        }
    }
}

private struct AndromedaContextBreakdown: View {
    let slices: [ContextSlice]
    let capacity: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CONTEXT USAGE")
                .font(AndromedaTheme.Font.mono(size: 9))
                .tracking(1.6)
                .foregroundStyle(AndromedaTheme.primary)

            if slices.isEmpty {
                Text("No breakdown available.")
                    .font(AndromedaTheme.Font.mono(size: 10))
                    .foregroundStyle(AndromedaTheme.spec)
            } else {
                ForEach(slices) { slice in
                    HStack(spacing: 10) {
                        Text(slice.label)
                            .font(AndromedaTheme.Font.mono(size: 10))
                            .foregroundStyle(AndromedaTheme.mutedForeground)
                        Spacer(minLength: 12)
                        Text("\(slice.tokens)")
                            .font(AndromedaTheme.Font.mono(size: 10))
                            .foregroundStyle(AndromedaTheme.foreground)
                        Capsule()
                            .fill(AndromedaTheme.border)
                            .frame(width: 40, height: 3)
                            .overlay(alignment: .leading) {
                                Capsule()
                                    .fill(AndromedaTheme.accent)
                                    .frame(
                                        width: capacity > 0
                                            ? 40 * min(1, Double(slice.tokens) / Double(capacity))
                                            : 0,
                                        height: 3
                                    )
                            }
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 268)
        .background(AndromedaTheme.popover)
    }
}

// MARK: - 4. Failing-layer failure card

/// Hermes names the layer that failed (provider, auth, gateway, disk…) instead
/// of a generic toast. Andromeda's truth-in-UI rule wants the same thing.
enum AndromedaFailureLayer: String, Sendable, CaseIterable {
    case provider = "PROVIDER"
    case authentication = "AUTH"
    case gateway = "GATEWAY"
    case runtime = "LOCAL RUNTIME"
    case disk = "DISK"
    case streaming = "STREAM"

    var symbol: String {
        switch self {
        case .provider: "cpu"
        case .authentication: "lock.trianglebadge.exclamationmark"
        case .gateway: "network"
        case .runtime: "gearshape.2"
        case .disk: "internaldrive"
        case .streaming: "waveform.slash"
        }
    }
}

struct AndromedaFailureCard: View {
    let layer: AndromedaFailureLayer
    let message: String
    var onRetry: (() -> Void)?
    var onOpenLogs: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: layer.symbol)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AndromedaTheme.partial)
                Text(layer.rawValue)
                    .font(AndromedaTheme.Font.mono(size: 10))
                    .tracking(1.6)
                    .foregroundStyle(AndromedaTheme.partial)
                Spacer()
                Text("FAILED")
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .tracking(1.4)
                    .foregroundStyle(AndromedaTheme.spec)
            }

            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(AndromedaTheme.foreground)
                .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(AndromedaTheme.border)
                .frame(height: 1)

            HStack(spacing: 8) {
                if let onRetry {
                    Button("Retry", action: onRetry)
                        .buttonStyle(AndromedaHUDButtonStyle(prominent: true))
                }
                if let onOpenLogs {
                    Button("Open logs", action: onOpenLogs)
                        .buttonStyle(AndromedaHUDButtonStyle(prominent: false))
                }
            }
        }
        .padding(14)
        .background(AndromedaTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius)
                .strokeBorder(AndromedaTheme.partial.opacity(0.35), lineWidth: 1)
        )
    }
}

struct AndromedaHUDButtonStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AndromedaTheme.Font.mono(size: 10))
            .tracking(1.1)
            .foregroundStyle(prominent ? AndromedaTheme.background : AndromedaTheme.foreground)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(prominent ? AndromedaTheme.primary : AndromedaTheme.muted)
            .clipShape(Capsule())
            .overlay(
                Capsule().strokeBorder(
                    prominent ? .clear : AndromedaTheme.border,
                    lineWidth: 1
                )
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

// MARK: - 5. The assembled HUD bar

/// Andromeda's floating command center, wearing the Hermes HUD interaction
/// model: chrome-free, hold-to-drag, scope-aware, with a live status strip.
@MainActor
struct AndromedaHUDBar: View {
    var scope: String = "session"
    var target: String? = "Xcode — AndromedaBrand"
    var contextUsed: Int = 39_000
    var contextCapacity: Int = 128_000
    var onSubmit: (String) -> Void = { _ in }
    var onExit: () -> Void = {}
    /// Window translation callback — wire to the hosting NSPanel.
    var onDragTranslation: (CGSize) -> Void = { _ in }

    @State private var prompt = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Composer row — this is the hold-to-drag surface.
            HStack(spacing: 10) {
                AndromedaRotatingRing()
                    .frame(width: 16, height: 16)

                TextField("Ask about what's underneath…", text: $prompt)
                    .textFieldStyle(.plain)
                    .font(AndromedaTheme.Font.mono(size: 13))
                    .foregroundStyle(AndromedaTheme.foreground)
                    .focused($focused)
                    .onSubmit {
                        guard !prompt.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        onSubmit(prompt)
                        prompt = ""
                    }

                Button(action: onExit) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AndromedaTheme.mutedForeground)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Exit HUD")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .andromedaHoldToDrag(onChanged: onDragTranslation)

            Rectangle()
                .fill(AndromedaTheme.border)
                .frame(height: 1)

            // Status strip
            HStack(spacing: 12) {
                AndromedaScopeChip(scope: scope, target: target)
                AndromedaContextMeter(
                    used: contextUsed,
                    capacity: contextCapacity,
                    breakdown: .sampleBreakdown
                )
                Spacer(minLength: 8)
                AndromedaKbdHint(keys: ["⌘", "⇧", "H"])
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
        }
        .frame(width: 640)
        .background(AndromedaTheme.popover.opacity(0.92))
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius)
                .strokeBorder(AndromedaTheme.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
    }
}

struct AndromedaKbdHint: View {
    let keys: [String]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .foregroundStyle(AndromedaTheme.mutedForeground)
                    .frame(minWidth: 15)
                    .padding(.vertical, 2)
                    .background(AndromedaTheme.muted, in: RoundedRectangle(cornerRadius: 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(AndromedaTheme.border, lineWidth: 1)
                    )
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Toggle HUD shortcut: Command Shift H")
    }
}

// MARK: - 6. Memory graph controls (Hermes "Star Map": All / Used / Learned + scrubber)

enum MemoryGraphFilter: String, CaseIterable, Sendable {
    case all = "ALL"
    case used = "USED"
    case learned = "LEARNED"
}

/// Filter + timeline scrubber for the constellation graph already built in
/// AndromedaDreamMemoryScenes.swift. Hermes' Memory Graph pairs a node map
/// with exactly these two controls, and it maps cleanly onto Andromeda's
/// semantic-memory scene.
@MainActor
struct AndromedaMemoryGraphControls: View {
    @Binding var filter: MemoryGraphFilter
    @Binding var progress: Double

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(MemoryGraphFilter.allCases, id: \.self) { option in
                    Button {
                        filter = option
                    } label: {
                        Text(option.rawValue)
                            .font(AndromedaTheme.Font.mono(size: 9))
                            .tracking(1.3)
                            .foregroundStyle(
                                filter == option ? AndromedaTheme.background : AndromedaTheme.mutedForeground
                            )
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                filter == option ? AndromedaTheme.primary : AndromedaTheme.muted,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Text("TIMELINE")
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .tracking(1.4)
                    .foregroundStyle(AndromedaTheme.primary)
                Slider(value: $progress, in: 0...1)
                    .tint(AndromedaTheme.primary)
                Text(String(format: "%3.0f%%", progress * 100))
                    .font(AndromedaTheme.Font.mono(size: 9))
                    .foregroundStyle(AndromedaTheme.mutedForeground)
                    .monospacedDigit()
            }
        }
    }
}

// MARK: - 7. macOS host panel (non-activating, floating, snap-to-pointer)

#if os(macOS)
import AppKit

/// Borderless, non-activating floating panel — the andromeda-ui spec for the
/// command center, plus Hermes' snap-to-pointer behavior.
@MainActor
final class AndromedaHUDPanel: NSPanel {
    init<Content: View>(@ViewBuilder content: () -> Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 96),
            styleMask: [.nonactivatingPanel, .borderless, .resizable],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = false // hold-to-drag owns movement
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        contentView = NSHostingView(rootView: content())
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Hermes' ⌘⇧G: jump the panel to wherever the cursor is.
    func snapToPointer() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
        var origin = CGPoint(x: mouse.x - frame.width / 2, y: mouse.y - frame.height / 2)
        // Keep the whole panel on-screen.
        let visible = screen.visibleFrame
        origin.x = min(max(origin.x, visible.minX), visible.maxX - frame.width)
        origin.y = min(max(origin.y, visible.minY), visible.maxY - frame.height)
        setFrameOrigin(origin)
    }

    /// Apply a SwiftUI drag translation to the window origin. SwiftUI's y grows
    /// downward; AppKit's grows upward, hence the inverted dy.
    func applyDragTranslation(_ translation: CGSize, from origin: CGPoint) {
        setFrameOrigin(CGPoint(x: origin.x + translation.width, y: origin.y - translation.height))
    }
}
#endif

// MARK: - Previews

#Preview("HUD bar — resolved target") {
    AndromedaHUDBar()
        .padding(40)
        .background(AndromedaTheme.background)
}

#Preview("HUD bar — no target (honest empty scope)") {
    AndromedaHUDBar(target: nil, contextUsed: 8_000)
        .padding(40)
        .background(AndromedaTheme.background)
}

#Preview("HUD bar — context critical") {
    AndromedaHUDBar(contextUsed: 121_000)
        .padding(40)
        .background(AndromedaTheme.background)
}

#Preview("Scope chip states") {
    VStack(alignment: .leading, spacing: 12) {
        AndromedaScopeChip(scope: "session", target: "Xcode — AndromedaBrand")
        AndromedaScopeChip(scope: "workspace", target: "Safari — nousresearch.com")
        AndromedaScopeChip(scope: "session", target: nil)
    }
    .padding(24)
    .background(AndromedaTheme.background)
}

#Preview("Context meter levels") {
    VStack(alignment: .leading, spacing: 16) {
        AndromedaContextMeter(used: 30_000, capacity: 128_000, breakdown: .sampleBreakdown)
        AndromedaContextMeter(used: 100_000, capacity: 128_000, breakdown: .sampleBreakdown)
        AndromedaContextMeter(used: 124_000, capacity: 128_000, breakdown: .sampleBreakdown)
    }
    .padding(24)
    .background(AndromedaTheme.background)
}

#Preview("Failure cards — every layer") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach(AndromedaFailureLayer.allCases, id: \.self) { layer in
                AndromedaFailureCard(
                    layer: layer,
                    message: "Sample failure text for the \(layer.rawValue.lowercased()) layer.",
                    onRetry: {},
                    onOpenLogs: {}
                )
            }
        }
        .padding(24)
    }
    .frame(width: 420, height: 620)
    .background(AndromedaTheme.background)
}

#Preview("Memory graph + controls") {
    @Previewable @State var filter: MemoryGraphFilter = .all
    @Previewable @State var progress: Double = 0.6

    VStack(spacing: 16) {
        AndromedaConstellationGraph()
            .frame(height: 150)
            .clipShape(RoundedRectangle(cornerRadius: AndromedaTheme.cornerRadius))
        AndromedaMemoryGraphControls(filter: $filter, progress: $progress)
    }
    .padding(24)
    .frame(width: 420)
    .background(AndromedaTheme.background)
}
