import SwiftUI

/// Motion (motion.dev) → SwiftUI: smooth hover/press effects, drag interactions,
/// and layout transitions.

// MARK: - Hover / press springs

private struct SpringyCard: View {
    let label: String
    let symbol: String
    @State private var hover = false
    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 34, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 92, height: 92)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.accent.gradient)
            )
            .overlay(alignment: .bottom) {
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.bottom, 8)
            }
            .scaleEffect(pressed ? 0.9 : hover ? 1.08 : 1.0)
            .shadow(color: .black.opacity(hover ? 0.25 : 0.12), radius: hover ? 14 : 6, y: hover ? 8 : 3)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.55), value: hover)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.5), value: pressed)
            .onHover { hovering in
                hover = hovering
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in pressed = true }
                    .onEnded { _ in pressed = false }
            )
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

// MARK: - Drag with spring-back

private struct DraggableBadge: View {
    let text: String
    @State private var offset = CGSize.zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let settle = reduceMotion
            ? Animation.easeOut(duration: 0.15)
            : Animation.spring(response: 0.45, dampingFraction: 0.6)

        return Text(text)
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Color.accent.opacity(0.15)))
            .overlay(Capsule().strokeBorder(Color.accent, lineWidth: 1.5))
            .offset(offset)
            .gesture(
                DragGesture()
                    .onChanged { value in offset = value.translation }
                    .onEnded { _ in
                        withAnimation(settle) { offset = .zero }
                    }
            )
            .accessibilityHint("Draggable; springs back when released")
    }
}

// MARK: - Layout transition

private struct LayoutSwitcher: View {
    @State private var grid = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let items = Array(1...6)

    var body: some View {
        VStack(spacing: 14) {
            Picker("Layout", selection: $grid) {
                Label("Grid", systemImage: "square.grid.2x2").tag(true)
                Label("List", systemImage: "list.bullet").tag(false)
            }
            .pickerStyle(.segmented)

            Group {
                if grid {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 12) {
                        ForEach(items, id: \.self) { n in
                            tile(n)
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        ForEach(items, id: \.self) { n in
                            HStack(spacing: 12) {
                                tile(n)
                                Text("Item \(n)")
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                            }
                        }
                    }
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.8), value: grid)
        }
    }

    private func tile(_ n: Int) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.accent.gradient.opacity(0.85))
            .frame(width: 64, height: 64)
            .overlay {
                Text("\(n)")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
    }
}

// MARK: - Tab

struct MotionTabView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Card(title: "Hover & press springs", caption: "scale + shadow spring on hover/press — motion.dev hover effects, natively") {
                    HStack(spacing: 18) {
                        SpringyCard(label: "Hover", symbol: "hand.point.up.left")
                        SpringyCard(label: "Press", symbol: "hand.tap")
                        SpringyCard(label: "Spring", symbol: "waveform.path")
                    }
                    .frame(maxWidth: .infinity)
                }

                Card(title: "Drag interactions", caption: "Drag a chip — it springs home on release") {
                    VStack(spacing: 16) {
                        DraggableBadge(text: "drag me")
                        DraggableBadge(text: "I spring back ⤾")
                    }
                    .frame(maxWidth: .infinity)
                }

                Card(title: "Layout transitions", caption: "Grid ↔ List with animated relayout") {
                    LayoutSwitcher()
                }
            }
            .padding(.vertical)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Motion")
        .embedInNav()
    }
}

extension View {
    func embedInNav() -> some View {
        NavigationStack { self }
    }
}

#Preview("Motion") {
    MotionTabView()
}
