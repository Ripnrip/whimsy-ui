import SwiftUI

/// Kokonut UI → SwiftUI: animated components — typewriter text, glitch text,
/// swoosh/blur-in text, AI loading dots, animated counters, progressive blur.

// MARK: - Typewriter

struct TypewriterText: View {
    let text: String
    @State private var shown = 0
    @State private var task: Task<Void, Never>?

    var body: some View {
        HStack {
            Text(String(text.prefix(shown)))
                .font(.body.monospaced())
                .foregroundStyle(.primary)
            if shown < text.count {
                Rectangle()
                    .fill(Color.accent)
                    .frame(width: 2, height: 18)
                    .blink
            }
            Spacer(minLength: 0)
        }
        .onAppear(perform: start)
        .onDisappear { task?.cancel() }
    }

    private func start() {
        task?.cancel()
        shown = 0
        task = Task { @MainActor in
            for count in 1...text.count {
                try? await Task.sleep(for: .milliseconds(45))
                if Task.isCancelled { return }
                shown = count
            }
        }
    }
}

private extension View {
    var blink: some View {
        modifier(BlinkModifier())
    }
}

private struct BlinkModifier: ViewModifier {
    @State private var on = true
    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .animation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true), value: on)
            .onAppear { on.toggle() }
    }
}

// MARK: - Glitch text

struct GlitchText: View {
    let text: String
    @State private var glitching = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(text)
            .font(.title2.weight(.bold).monospaced())
            .foregroundStyle(.primary)
            .background(
                Text(text)
                    .font(.title2.weight(.bold).monospaced())
                    .foregroundStyle(.red)
                    .offset(x: glitching ? -2 : 0)
                    .blur(radius: 0.5)
                    .opacity(glitching ? 0.8 : 0),
                alignment: .center
            )
            .background(
                Text(text)
                    .font(.title2.weight(.bold).monospaced())
                    .foregroundStyle(.cyan)
                    .offset(x: glitching ? 2 : 0)
                    .blur(radius: 0.5)
                    .opacity(glitching ? 0.8 : 0),
                alignment: .center
            )
            .task {
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(900))
                    glitching = true
                    try? await Task.sleep(for: .milliseconds(120))
                    glitching = false
                }
            }
            .accessibilityLabel(text)
    }
}

// MARK: - Swoosh (blur + slide-in) text

struct SwooshText: View {
    let words: [String]
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ sentence: String) {
        words = sentence.split(separator: " ").map(String.init)
    }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(words.indices, id: \.self) { i in
                Text(words[i])
                    .font(.title3.weight(.semibold))
                    .blur(radius: appeared ? 0 : 8)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 14)
            }
        }
        .onAppear {
            guard !reduceMotion else {
                appeared = true
                return
            }
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
}

// MARK: - AI loading dots

struct AILoadingDots: View {
    @State private var phase = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color.accent)
                    .frame(width: 10, height: 10)
                    .offset(y: phase ? -6 : 3)
                    .animation(
                        .easeInOut(duration: 0.4)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.15),
                        value: phase
                    )
            }
        }
        .onAppear { phase = true }
        .accessibilityLabel("Loading")
    }
}

// MARK: - Animated counter

struct AnimatedCounter: View {
    let target: Int
    @State private var value: Double = 0
    @State private var started = false

    var body: some View {
        Text("\(Int(value))")
            .font(.system(size: 44, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.accent)
            .contentTransition(.numericText())
            .onAppear {
                guard !started else { return }
                started = true
                withAnimation(.spring(response: 1.2, dampingFraction: 0.85)) {
                    value = Double(target)
                }
            }
            .accessibilityLabel("\(target)")
    }
}

// MARK: - Progressive blur

/// Variable dissolve: stacked `.ultraThinMaterial` under a gradient mask so
/// scrolling content fades into glass instead of clipping hard. Matches the
/// Apple Music / iOS 26 chrome trick (vault gap).
struct ProgressiveBlur: View {
    enum Edge {
        case top, bottom
    }

    var edge: Edge = .top
    var height: CGFloat = 88
    /// Extra stacked bands densify the material toward the hard edge.
    var bands: Int = 5

    var body: some View {
        ZStack {
            ForEach(0..<bands, id: \.self) { i in
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .mask(bandMask(index: i))
            }
            // Soft color wash so the dissolve reads even on busy content
            LinearGradient(
                colors: edge == .top
                    ? [Color(.systemBackground).opacity(0.55), .clear]
                    : [.clear, Color(.systemBackground).opacity(0.45)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func bandMask(index i: Int) -> some View {
        let n = max(bands, 1)
        // Band i occupies a slice near the edge; later bands reach farther in
        // with lower opacity so the blur ramps instead of striping.
        let leading = Double(i) / Double(n)
        let trailing = Double(i + 1) / Double(n)
        let fromTop = edge == .top
        return LinearGradient(
            stops: [
                .init(color: .black.opacity(fromTop ? 1 : 0), location: 0),
                .init(color: .black.opacity(fromTop ? 1 : 0), location: leading),
                .init(color: .black.opacity(0.55), location: (leading + trailing) / 2),
                .init(color: .black.opacity(fromTop ? 0 : 1), location: min(trailing + 0.12, 1)),
                .init(color: .black.opacity(fromTop ? 0 : 1), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

private struct ProgressiveBlurTile: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let a: Color
    let b: Color
}

/// Auto-scrolling strip under top+bottom progressive blur — motion is the proof.
struct ProgressiveBlurDemo: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Pinned loop progress (0...1) for deterministic proof captures; nil = live.
    var overrideProgress: Double? = nil

    private let tiles: [ProgressiveBlurTile] = [
        .init(id: 0, title: "Aurora", subtitle: "Canvas blobs", a: Color(red: 0.31, green: 0.45, blue: 1), b: Color(red: 0.73, green: 0.38, blue: 1)),
        .init(id: 1, title: "Cortex", subtitle: "Point cloud", a: Color(red: 0.05, green: 0.75, blue: 0.72), b: Color(red: 0.12, green: 0.22, blue: 0.55)),
        .init(id: 2, title: "Manus", subtitle: "Staged publish", a: Color(red: 1, green: 0.45, blue: 0.25), b: Color(red: 0.95, green: 0.20, blue: 0.45)),
        .init(id: 3, title: "Motion", subtitle: "Spring grid", a: Color(red: 0.38, green: 0.36, blue: 0.95), b: Color(red: 0.20, green: 0.85, blue: 0.95)),
        .init(id: 4, title: "HUD", subtitle: "Ping island", a: Color(red: 0.15, green: 0.15, blue: 0.18), b: Color(red: 0.55, green: 0.45, blue: 1)),
        .init(id: 5, title: "Glass", subtitle: "Refraction", a: Color(red: 0.55, green: 0.85, blue: 1), b: Color(red: 0.85, green: 0.55, blue: 1))
    ]

    private let tileHeight: CGFloat = 72
    private let spacing: CGFloat = 10
    private let period: Double = 10

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let loopHeight = CGFloat(tiles.count) * (tileHeight + spacing)
            let t = timeline.date.timeIntervalSinceReferenceDate
            let progress = overrideProgress ?? t.truncatingRemainder(dividingBy: period) / period
            let offset = (reduceMotion && overrideProgress == nil) ? 0 : CGFloat(progress) * loopHeight

            ZStack(alignment: .top) {
                VStack(spacing: spacing) {
                    ForEach(0..<2, id: \.self) { copy in
                        ForEach(tiles) { tile in
                            tileRow(tile)
                                .id("\(copy)-\(tile.id)")
                        }
                    }
                }
                .offset(y: -offset)

                VStack(spacing: 0) {
                    ProgressiveBlur(edge: .top, height: 92)
                    Spacer(minLength: 0)
                    ProgressiveBlur(edge: .bottom, height: 64)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("UNDER GLASS")
                        .font(.caption2.weight(.semibold).monospaced())
                        .foregroundStyle(.secondary)
                    Text("Progressive Blur")
                        .font(.title3.weight(.bold))
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 268)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progressive blur over auto-scrolling tiles")
    }

    private func tileRow(_ tile: ProgressiveBlurTile) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(colors: [tile.a, tile.b], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(tile.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(tile.subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(height: tileHeight)
        .background(
            LinearGradient(colors: [tile.a.opacity(0.85), tile.b.opacity(0.75)], startPoint: .leading, endPoint: .trailing),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }
}

// MARK: - Tab

struct ComponentsTabView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Card(title: "Progressive blur", caption: ".ultraThinMaterial + gradient mask over scroll") {
                    ProgressiveBlurDemo()
                }

                Card(title: "Typewriter", caption: "Kokonut's typewriter, character by character") {
                    TypewriterText(text: "vibe coding in swift ✨")
                }

                Card(title: "Glitch text", caption: "RGB-split glitch every second") {
                    GlitchText(text: "GL1TCH")
                }

                Card(title: "Swoosh text", caption: "Words blur-and-rise in") {
                    SwooshText("Swift hits different")
                }

                Card(title: "AI loading state", caption: "Bouncing dots, staggered") {
                    HStack {
                        AILoadingDots()
                        Text("thinking…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Card(title: "Animated counter", caption: "Spring-driven numeric count-up") {
                    AnimatedCounter(target: 2048)
                }
            }
            .padding(.vertical)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Components")
        .embedInNav()
    }
}

#Preview("Components") {
    ComponentsTabView()
}
