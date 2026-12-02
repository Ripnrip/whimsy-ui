import SwiftUI

/// Aceternity-style staggered section reveals + sticky feature panel.
/// Ports: sticky-scroll-reveal (ui.aceternity.com/components/sticky-scroll-reveal)
///        container-scroll 3D tilt (ui.aceternity.com/components/container-scroll-animation)
/// Auto-scrolls so heartbeat proof frames differ without GUI automation.

struct ScrollRevealSection: Identifiable, Equatable {
    let id: String
    let eyebrow: String
    let title: String
    let body: String
    let symbol: String
    let tint: Color
    let chips: [String]

    static func == (lhs: ScrollRevealSection, rhs: ScrollRevealSection) -> Bool {
        lhs.id == rhs.id
    }
}

private let scrollRevealCatalog: [ScrollRevealSection] = [
    .init(
        id: "collab",
        eyebrow: "01  REALTIME",
        title: "Work together",
        body: "Sticky panel holds while copy scrolls — the Aceternity sticky-scroll-reveal beat.",
        symbol: "person.2.fill",
        tint: Color(red: 0.38, green: 0.36, blue: 0.95),
        chips: ["presence", "cursors", "live"]
    ),
    .init(
        id: "diff",
        eyebrow: "02  TRACK",
        title: "See every change",
        body: "Staggered cards fade, rise, and un-blur as they cross the viewport identity phase.",
        symbol: "point.3.connected.trianglepath.dotted",
        tint: Color(red: 0.95, green: 0.32, blue: 0.48),
        chips: ["diff", "history", "blame"]
    ),
    .init(
        id: "flow",
        eyebrow: "03  FOCUS",
        title: "Stay in the loop",
        body: "scrollTransition is the native keyframe: opacity × offset × scale × blur, no timers.",
        symbol: "waveform.path.ecg",
        tint: Color(red: 0.12, green: 0.72, blue: 0.78),
        chips: ["phase", "identity", "settle"]
    ),
    .init(
        id: "ship",
        eyebrow: "04  SHIP",
        title: "Unleash scroll",
        body: "Container-scroll 3D: the feature card rotates in X as the active index advances.",
        symbol: "paperplane.fill",
        tint: Color(red: 0.98, green: 0.62, blue: 0.18),
        chips: ["tilt", "spring", "hero"]
    ),
    .init(
        id: "taste",
        eyebrow: "05  TASTE",
        title: "Restraint wins",
        body: "One motion triad — ken-burns is elsewhere; here it's stagger + sticky + tilt.",
        symbol: "sparkles",
        tint: Color(red: 0.62, green: 0.42, blue: 0.98),
        chips: ["triad", "calm", "premium"]
    )
]

// MARK: - Stage

struct ScrollRevealStage: View {
    @State private var activeID: String = scrollRevealCatalog[0].id
    @State private var autoTask: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var active: ScrollRevealSection {
        scrollRevealCatalog.first { $0.id == activeID } ?? scrollRevealCatalog[0]
    }

    private var activeIndex: Int {
        scrollRevealCatalog.firstIndex { $0.id == activeID } ?? 0
    }

    /// Aceternity container-scroll: card pitches toward the viewer as we advance.
    private var tilt: Double {
        reduceMotion ? 0 : -8 - Double(activeIndex) * 4.5
    }

    var body: some View {
        VStack(spacing: 0) {
            stickyHero
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 10)

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        ForEach(scrollRevealCatalog) { section in
                            sectionCard(section)
                                .id(section.id)
                                .scrollTransition(.animated(.spring(response: 0.5, dampingFraction: 0.86))) { content, phase in
                                    content
                                        .opacity(phase.isIdentity ? 1 : 0.18)
                                        .offset(y: phase.isIdentity ? 0 : 28)
                                        .scaleEffect(phase.isIdentity ? 1 : 0.94)
                                        .blur(radius: phase.isIdentity ? 0 : 5)
                                }
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal, 14)
                    .padding(.bottom, 18)
                }
                .scrollTargetBehavior(.viewAligned)
                .task { await autoCycle(proxy) }
                .onDisappear { autoTask?.cancel() }
            }
        }
        .frame(height: 520)
        .background(stageBackdrop)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Aceternity scroll reveal demo")
    }

    private var stickyHero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            active.tint.opacity(0.55),
                            active.tint.opacity(0.12),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 0.7)

            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(active.tint.opacity(0.95))
                        .frame(width: 72, height: 72)
                    Image(systemName: active.symbol)
                        .font(.title.weight(.semibold))
                        .foregroundStyle(.white)
                        .symbolEffect(.bounce, value: activeID)
                }
                .rotation3DEffect(
                    .degrees(tilt),
                    axis: (x: 1, y: 0.15, z: 0),
                    perspective: 0.55
                )
                .shadow(color: active.tint.opacity(0.45), radius: 16, y: 10)

                VStack(alignment: .leading, spacing: 4) {
                    Text(active.eyebrow)
                        .font(.caption2.weight(.semibold).monospaced())
                        .foregroundStyle(.white.opacity(0.7))
                    Text(active.title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text(active.body)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .frame(height: 124)
        .animation(heroAnim, value: activeID)
    }

    private func sectionCard(_ section: ScrollRevealSection) -> some View {
        let on = section.id == activeID
        return HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(section.tint)
                .frame(width: 10, height: 10)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 8) {
                Text(section.eyebrow)
                    .font(.caption2.weight(.semibold).monospaced())
                    .foregroundStyle(section.tint)
                Text(section.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(section.body)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    ForEach(section.chips, id: \.self) { chip in
                        Text(chip)
                            .font(.caption2.weight(.semibold).monospaced())
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(section.tint.opacity(0.35))
                            )
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(on ? 0.12 : 0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(section.tint.opacity(on ? 0.7 : 0.18), lineWidth: on ? 1.2 : 0.6)
                )
        )
        .scaleEffect(on ? 1.0 : 0.98)
        .animation(heroAnim, value: activeID)
    }

    private var stageBackdrop: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.08, blue: 0.16),
                    Color(red: 0.12, green: 0.10, blue: 0.28),
                    Color(red: 0.06, green: 0.16, blue: 0.22)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(active.tint.opacity(0.38))
                .frame(width: 240, height: 240)
                .blur(radius: 48)
                .offset(x: -80, y: -90)
                .animation(heroAnim, value: activeID)
            Circle()
                .fill(Color(red: 0.12, green: 0.72, blue: 0.78).opacity(0.22))
                .frame(width: 200, height: 200)
                .blur(radius: 40)
                .offset(x: 110, y: 140)
        }
    }

    private var heroAnim: Animation {
        reduceMotion
            ? .easeInOut(duration: 0.18)
            : .spring(response: 0.55, dampingFraction: 0.82)
    }

    @MainActor
    private func autoCycle(_ proxy: ScrollViewProxy) async {
        let task = Task { @MainActor in
            if reduceMotion { return }
            try? await Task.sleep(for: .milliseconds(500))
            while !Task.isCancelled {
                for section in scrollRevealCatalog {
                    withAnimation(heroAnim) { activeID = section.id }
                    withAnimation(.easeInOut(duration: 0.7)) {
                        proxy.scrollTo(section.id, anchor: .center)
                    }
                    try? await Task.sleep(for: .milliseconds(2000))
                    if Task.isCancelled { return }
                }
            }
        }
        autoTask = task
        await task.value
    }
}

// MARK: - Tab

struct ScrollRevealTabView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Card(
                    title: "Scroll reveal",
                    caption: "Aceternity sticky-scroll + staggered scrollTransition + 3D tilt"
                ) {
                    ScrollRevealStage()
                }

                Card(title: "Recipe", caption: "Native SwiftUI stand-ins for the Motion/Framer hooks") {
                    VStack(alignment: .leading, spacing: 10) {
                        recipeRow("1", "scrollTransition — fade / rise / scale / blur on identity phase.")
                        recipeRow("2", "Sticky hero crossfades tint + symbol; rotation3DEffect is container-scroll.")
                        recipeRow("3", "Auto-scroll via ScrollViewReader so proof frames differ without taps.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.vertical)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Scroll Reveal")
        .embedInNav()
    }

    private func recipeRow(_ n: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(n)
                .font(.caption.weight(.bold).monospaced())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.accent))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview("Scroll Reveal") {
    ScrollRevealTabView()
}
