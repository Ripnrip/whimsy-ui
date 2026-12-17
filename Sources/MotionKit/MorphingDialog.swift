//
//  MorphingDialog.swift
//  MotionKit
//
//  A compact card morphs into a detail sheet. Image, title and container share
//  a namespace so the frames move together. Reduce Motion crossfades.
//

#if canImport(SwiftUI)
import SwiftUI
import MotionKitCore

private enum DialogFocus: Hashable {
    case card, close
}

/// Drawn lamp: paper shade, brass stem, a low base. No photograph.
public struct LampArt: View {
    @Environment(\.motionKitStyle) private var settings

    public init() {}

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        ZStack {
            MotionPaint.color(colors.shade).opacity(0.55)
            VStack(spacing: 0) {
                Shade()
                    .fill(MotionPaint.color(colors.shade))
                    .overlay(Shade().stroke(MotionPaint.color(colors.ink).opacity(0.55), lineWidth: 1.25))
                    .frame(width: 116, height: 48)
                    .padding(.bottom, 0)
                Rectangle()
                    .fill(MotionPaint.color(colors.brass))
                    .frame(width: 5, height: 46)
                Ellipse()
                    .fill(MotionPaint.color(colors.brass))
                    .frame(width: 64, height: 12)
            }
            Image(systemName: "lamp.desk.fill")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(MotionPaint.color(colors.brass))
                .offset(y: 18)
                .accessibilityHidden(true)
        }
        .accessibilityHidden(true)
    }
}

private struct Shade: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.2, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// The short copy under the lamp once the sheet is open.
public struct LampDetail: View {
    @Environment(\.motionKitStyle) private var settings

    public init() {}

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        VStack(alignment: .leading, spacing: 12) {
            Text("Paper shade, turned stem, a base that sits flush. It throws a small pool of warm light.")
                .font(.system(size: 16))
                .foregroundStyle(MotionPaint.color(colors.ink))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                spec("Height", "42 cm", colors)
                spec("Shade", "Linen", colors)
                spec("Cord", "Cloth", colors)
            }
        }
    }

    private func spec(_ title: String, _ value: String, _ colors: MotionPalette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(MotionPaint.color(colors.secondary))
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MotionPaint.color(colors.ink))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A card that opens into a sheet. `art` and `detail` replace the drawn lamp
/// and the catalog copy. `onDismiss` runs after the sheet closes.
public struct MorphingDialog<Art: View, Detail: View>: View {
    @Binding private var isPresented: Bool
    private let title: String
    private let subtitle: String
    private let accessibilityLabelText: String
    private let onDismiss: (() -> Void)?
    private let art: Art
    private let detail: Detail

    @State private var machine = DialogMachine()
    @Namespace private var morph
    @AccessibilityFocusState private var focus: DialogFocus?
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        isPresented: Binding<Bool>,
        title: String,
        subtitle: String,
        accessibilityLabel: String? = nil,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder art: () -> Art,
        @ViewBuilder detail: () -> Detail
    ) {
        _isPresented = isPresented
        self.title = title
        self.subtitle = subtitle
        self.accessibilityLabelText = accessibilityLabel ?? "\(title), \(subtitle)"
        self.onDismiss = onDismiss
        self.art = art()
        self.detail = detail()
    }

    public var body: some View {
        let colors = MotionPaint.palette(for: settings)
        ZStack {
            if isPresented {
                Rectangle()
                    .fill(.black.opacity(0.32))
                    .background(.ultraThinMaterial)
                    .ignoresSafeArea()
                    .onTapGesture { dismiss() }
                    .transition(.opacity)
                    .accessibilityHidden(true)
                sheet(colors)
                    .transition(reduceMotion ? .opacity : .identity)
            } else {
                cardButton(colors)
                    .transition(reduceMotion ? .opacity : .identity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 520)
        .animation(motion, value: isPresented)
        .onChange(of: isPresented) { _, open in
            focus = open ? .close : .card
        }
    }

    private var motion: Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return .spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)
    }

    private func cardButton(_ colors: MotionPalette) -> some View {
        Button {
            open()
        } label: {
            face(colors, expanded: false)
        }
        .buttonStyle(.plain)
        .accessibilityFocused($focus, equals: .card)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityHint("Opens the detail")
    }

    private func sheet(_ colors: MotionPalette) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(MotionPaint.color(colors.ink))
                        .frame(width: 32, height: 32)
                        .background(MotionPaint.color(colors.paper), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
                .accessibilityFocused($focus, equals: .close)
            }
            face(colors, expanded: true)
            detail
                .opacity(reduceMotion ? 1 : 1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(sheetFill(colors))
        .offset(y: machine.drag)
        .gesture(drag)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { dismiss() }
    }

    private func face(_ colors: MotionPalette, expanded: Bool) -> some View {
        let match = !reduceMotion
        return VStack(alignment: .leading, spacing: expanded ? 14 : 10) {
            art
                .frame(maxWidth: .infinity)
                .frame(height: expanded ? 230 : 168)
                .clipShape(RoundedRectangle(cornerRadius: expanded ? 22 : 14, style: .continuous))
                .motionMatched("art", in: morph, enabled: match)
            Text(title)
                .font(.system(size: 26, weight: .semibold, design: .serif))
                .foregroundStyle(MotionPaint.color(colors.ink))
                .motionMatched("title", in: morph, enabled: match)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(MotionPaint.color(colors.secondary))
                .motionMatched("subtitle", in: morph, enabled: match)
        }
        .padding(expanded ? 0 : 14)
        .frame(maxWidth: expanded ? .infinity : 250)
        .background {
            if !expanded {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(MotionPaint.color(colors.card))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(MotionPaint.color(colors.hairline), lineWidth: 1)
                    )
                    .motionMatched("container", in: morph, enabled: match)
            }
        }
    }

    private func sheetFill(_ colors: MotionPalette) -> some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(MotionPaint.color(colors.card))
            .motionMatched("container", in: morph, enabled: !reduceMotion)
            .shadow(color: .black.opacity(0.12), radius: 24, y: 10)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard machine.phase == .expanded, !reduceMotion else { return }
                var copy = machine
                copy.dragChanged(value.translation.height)
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { machine = copy }
            }
            .onEnded { value in
                guard machine.phase == .expanded else { return }
                var copy = machine
                let velocity = reduceMotion ? 0 : value.velocity.height
                copy.dragEnded(translation: value.translation.height, velocity: velocity)
                if copy.phase == .dismissing {
                    machine = copy
                    dismiss()
                } else {
                    withAnimation(motion) { machine = copy }
                }
            }
    }

    private func open() {
        guard machine.phase == .collapsed else { return }
        var copy = machine
        copy.open()
        machine = copy
        MotionTick.soft()
        withAnimation(motion, completionCriteria: .logicallyComplete) {
            isPresented = true
        } completion: {
            var done = machine
            done.finishExpand()
            machine = done
        }
    }

    private func dismiss() {
        guard machine.phase != .collapsed else { return }
        var copy = machine
        if copy.phase != .dismissing { copy.close() }
        machine = copy
        withAnimation(motion, completionCriteria: .logicallyComplete) {
            isPresented = false
        } completion: {
            var done = machine
            done.finishDismiss()
            machine = done
            onDismiss?()
        }
    }
}

extension MorphingDialog where Art == LampArt, Detail == LampDetail {
    /// The catalog card: EB27, a drawn desk lamp.
    public init(
        isPresented: Binding<Bool>,
        title: String = MotionKitTuning.catalogTitle,
        subtitle: String = MotionKitTuning.catalogSubtitle,
        accessibilityLabel: String? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.init(
            isPresented: isPresented,
            title: title,
            subtitle: subtitle,
            accessibilityLabel: accessibilityLabel,
            onDismiss: onDismiss
        ) {
            LampArt()
        } detail: {
            LampDetail()
        }
    }
}

private struct DialogDemo: View {
    @State private var open = false

    var body: some View {
        MorphingDialog(isPresented: $open)
            .frame(minHeight: 560)
    }
}
#endif
