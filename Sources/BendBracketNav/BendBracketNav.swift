//
//  BendBracketNav.swift
//  BendBracketNav
//
//  A table-of-contents line. It runs straight down the margin, and at the
//  active section it bows out into a curved bracket that wraps that row.
//  Choosing another section, by tap or by the article's scroll position,
//  sends the bulge along the line. The half-width is its own spring, driven
//  by the center's speed, so the bracket stretches while it travels and
//  settles back around the row. The active title slides a little to the right
//  and brightens as the bulge arrives.
//
//  `BendBracketStroke` is the animatable path: its center, half-width and
//  reach are the springs. A Canvas draws the soft bloom underneath. A Metal
//  colorEffect adds a sheen along the stroke when it can load; the bloom is
//  the fallback. Reduce Motion crossfades two settled brackets and does not
//  travel. The springs, the profile and the scroll mapping live in
//  BendBracketCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import BendBracketCore

/// The lit margin of a table of contents.
///
/// ```swift
/// BendBracketNav(items: titles, selection: $section)
/// ```
///
/// `selection` is the active row. Tapping a title, or the adjustable action,
/// writes it and ticks a selection haptic. Pass `onUserSelect` when a
/// companion scroll view should follow a tap; changes that arrive through the
/// binding, such as a scroll, do not call it back.
public struct BendBracketNav: View {
    private let items: [String]
    @Binding private var selection: Int
    private let seed: UInt64
    private let onUserSelect: ((Int) -> Void)?

    @State private var model: BendBracketModel
    @State private var lastDate: Date?
    @State private var hapticTick = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        items: [String],
        selection: Binding<Int>,
        seed: UInt64 = BendBracketTuning.defaultSeed,
        onUserSelect: ((Int) -> Void)? = nil
    ) {
        self.items = items
        _selection = selection
        self.seed = seed
        self.onUserSelect = onUserSelect
        _model = State(initialValue: BendBracketModel(
            items: items,
            selection: selection.wrappedValue,
            seed: seed
        ))
    }

    public var body: some View {
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            column
                .onChange(of: timeline.date) { _, now in advance(to: now) }
        }
        .modifier(BendBracketHaptics(ticks: hapticTick))
        .onAppear {
            model.setReduceMotion(reduceMotion)
            if selection != model.selection { note(model.select(selection), user: false) }
        }
        .onChange(of: reduceMotion) { _, on in model.setReduceMotion(on) }
        .onChange(of: items) { _, newItems in
            model.setItems(newItems)
            if selection != model.selection { selection = model.selection }
        }
        .onChange(of: selection) { _, newValue in
            guard newValue != model.selection else { return }
            note(model.select(newValue), user: false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityValue(model.accessibilityValue)
        .accessibilityHint(BendBracketTuning.accessibilityHint)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: choose(model.selection + 1)
            case .decrement: choose(model.selection - 1)
            default: break
            }
        }
        .accessibilityAction(named: Text(BendBracketTuning.nextAction)) { choose(model.selection + 1) }
        .accessibilityAction(named: Text(BendBracketTuning.previousAction)) { choose(model.selection - 1) }
    }

    private var column: some View {
        ZStack(alignment: .topLeading) {
            bloom
            ForEach(Array(model.strokes.enumerated()), id: \.offset) { _, pose in
                stroke(pose)
            }
            Text(BendBracketTuning.contentsLabel)
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(rgb(BendBracketTuning.kicker))
                .position(x: BendBracketTuning.navWidth / 2, y: BendBracketTuning.contentsY)
                .accessibilityHidden(true)
            titles
        }
        .frame(width: BendBracketTuning.navWidth, height: BendBracketTuning.sceneHeight, alignment: .topLeading)
    }

    private var bloom: some View {
        Canvas { context, _ in
            for pose in model.strokes {
                let path = strokePath(pose)
                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: 5))
                    layer.opacity = pose.opacity * 0.55
                    layer.stroke(
                        path,
                        with: .color(rgb(BendBracketTuning.line)),
                        style: StrokeStyle(lineWidth: BendBracketTuning.stroke * 2.4, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
        .frame(width: BendBracketTuning.navWidth, height: BendBracketTuning.sceneHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stroke(_ pose: BendBracketPose) -> some View {
        BendBracketStroke(
            center: pose.center,
            halfWidth: pose.halfWidth,
            reach: pose.reach,
            seed: model.seed,
            shimmer: model.reduceMotion ? 0 : model.shimmerEnvelope,
            lineTop: model.lineTop,
            lineBottom: model.lineBottom
        )
        .stroke(
            rgb(BendBracketTuning.line),
            style: StrokeStyle(lineWidth: BendBracketTuning.stroke, lineCap: .round, lineJoin: .round)
        )
        .opacity(pose.opacity)
        .frame(width: BendBracketTuning.navWidth, height: BendBracketTuning.sceneHeight)
        .modifier(BendBracketSheen(
            enabled: metalEnabled,
            center: pose.center,
            halfWidth: pose.halfWidth,
            reach: pose.reach
        ))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var titles: some View {
        ForEach(Array(items.enumerated()), id: \.offset) { index, title in
            let weight = model.emphasis(at: index)
            Button {
                choose(index)
            } label: {
                Text(title)
                    .font(.system(size: 16, weight: weight > 0.65 ? .semibold : .medium, design: .serif))
                    .foregroundStyle(mix(BendBracketTuning.titleDim, BendBracketTuning.titleActive, weight))
                    .lineLimit(1)
                    .frame(width: BendBracketTuning.navWidth - BendBracketTuning.titleRestX - 8, alignment: .leading)
                    .offset(x: model.slide(at: index))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, BendBracketTuning.titleRestX)
                    .frame(height: BendBracketTuning.rowPitch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .position(x: BendBracketTuning.navWidth / 2, y: BendBracketMath.rowCenter(index))
            .accessibilityLabel(title)
            .accessibilityValue(index == model.selection ? "Selected" : "Not selected")
            .accessibilityHint(BendBracketTuning.accessibilityHint)
            .accessibilityAddTraits(index == model.selection ? .isSelected : [])
        }
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func strokePath(_ pose: BendBracketPose) -> Path {
        let points = model.samples(for: pose)
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.x, y: first.y))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x, y: point.y))
        }
        return path
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let last = lastDate else { return }
        model.step(now.timeIntervalSince(last))
    }

    private func choose(_ index: Int) {
        let events = model.select(index)
        guard !events.isEmpty else { return }
        note(events, user: true)
    }

    /// `user` is a tap or an accessibility action. A change that came in through
    /// the binding, such as the article scrolling, ticks and does not call back.
    private func note(_ events: [BendBracketEvent], user: Bool) {
        guard !events.isEmpty else { return }
        hapticTick += 1
        if selection != model.selection { selection = model.selection }
        guard user else { return }
        onUserSelect?(model.selection)
        announce()
    }

    private func announce() {
        let value = model.accessibilityValue
        if #available(iOS 17.0, macOS 14.0, *) {
            AccessibilityNotification.Announcement(value).post()
        }
    }

    private func rgb(_ color: BendRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }

    private func mix(_ a: BendRGB, _ b: BendRGB, _ t: Double) -> Color {
        let clamped = min(max(t, 0), 1)
        return Color(
            red: a.red + (b.red - a.red) * clamped,
            green: a.green + (b.green - a.green) * clamped,
            blue: a.blue + (b.blue - a.blue) * clamped
        )
    }
}

/// The indicator stroke. `center`, `halfWidth` and `reach` are animatable, and
/// the view feeds them from the springs in ``BendBracketModel`` on each frame.
public struct BendBracketStroke: Shape {
    public var center: Double
    public var halfWidth: Double
    public var reach: Double
    public var seed: UInt64
    public var shimmer: Double
    public var lineTop: Double
    public var lineBottom: Double

    public init(
        center: Double,
        halfWidth: Double,
        reach: Double,
        seed: UInt64,
        shimmer: Double,
        lineTop: Double,
        lineBottom: Double
    ) {
        self.center = center
        self.halfWidth = halfWidth
        self.reach = reach
        self.seed = seed
        self.shimmer = shimmer
        self.lineTop = lineTop
        self.lineBottom = lineBottom
    }

    public var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(CGFloat(center), AnimatablePair(CGFloat(halfWidth), CGFloat(reach))) }
        set {
            center = Double(newValue.first)
            halfWidth = Double(newValue.second.first)
            reach = Double(newValue.second.second)
        }
    }

    public func path(in rect: CGRect) -> Path {
        let pose = BendBracketPose(center: center, halfWidth: halfWidth, reach: reach, opacity: 1)
        let points = BendBracketMath.samples(
            pose: pose,
            seed: seed,
            shimmer: shimmer,
            count: BendBracketTuning.sampleCount,
            lineTop: lineTop,
            lineBottom: lineBottom
        )
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.x, y: first.y))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x, y: point.y))
        }
        return path
    }
}

/// Selection tick when the active section changes. Older systems keep the nav
/// and skip the haptic.
private struct BendBracketHaptics: ViewModifier {
    var ticks: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.sensoryFeedback(.selection, trigger: ticks)
        } else {
            content
        }
    }
}

/// A cool sheen on the stroke when the shader can load. The Canvas bloom
/// stays either way, so a missing Metal library still reads as a soft line.
private struct BendBracketSheen: ViewModifier {
    var enabled: Bool
    var center: Double
    var halfWidth: Double
    var reach: Double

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
            content.colorEffect(
                ShaderLibrary.bundle(.module).bendBracketSheen(
                    .float2(Float(BendBracketTuning.navWidth), Float(BendBracketTuning.sceneHeight)),
                    .float(Float(center)),
                    .float(Float(halfWidth)),
                    .float(Float(reach))
                )
            )
        } else {
            content
        }
    }
}

private struct BendBracketTopsKey: PreferenceKey {
    static var defaultValue: [Int: Double] = [:]

    static func reduce(value: inout [Int: Double], nextValue: () -> [Int: Double]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

/// Gallery page. The nav sits in the margin of a scrolling field book, and the
/// bracket follows whichever section has passed the anchor.
public struct BendBracketNavDemo: View {
    @State private var selection = 0
    @State private var pinned: Int?

    public init() {}

    public var body: some View {
        GeometryReader { geo in
            let scale = fitScale(in: geo.size)
            let originX = (geo.size.width - BendBracketTuning.sceneWidth * scale) / 2
            let originY = (geo.size.height - BendBracketTuning.sceneHeight * scale) / 2
            page
                .frame(width: BendBracketTuning.sceneWidth, height: BendBracketTuning.sceneHeight, alignment: .topLeading)
                .scaleEffect(scale, anchor: .topLeading)
                .offset(x: originX, y: originY)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
    }

    private var page: some View {
        ZStack(alignment: .topLeading) {
            rgb(BendBracketTuning.paper)
            rail
            header
            BendBracketNav(items: BendBracketArticle.titles, selection: $selection) { index in
                pinned = index
            }
            article
            Rectangle()
                .fill(rgb(BendBracketTuning.rule))
                .frame(width: 1, height: BendBracketTuning.articleHeight)
                .position(x: BendBracketTuning.articleX - 8, y: BendBracketTuning.articleTop + BendBracketTuning.articleHeight / 2)
                .accessibilityHidden(true)
        }
        .frame(width: BendBracketTuning.sceneWidth, height: BendBracketTuning.sceneHeight, alignment: .topLeading)
    }

    private var rail: some View {
        Rectangle()
            .fill(rgb(BendBracketTuning.rail))
            .frame(width: BendBracketTuning.navWidth, height: BendBracketTuning.sceneHeight)
            .accessibilityHidden(true)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(BendBracketTuning.wordmark)
                .font(.system(size: 13, weight: .semibold))
                .tracking(2.4)
                .foregroundStyle(rgb(BendBracketTuning.ink))
            Text(BendBracketTuning.deck)
                .font(.system(size: 13, weight: .regular, design: .serif))
                .foregroundStyle(rgb(BendBracketTuning.deckColor))
        }
        .padding(.leading, 22)
        .padding(.top, BendBracketTuning.wordmarkY - 14)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var article: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(BendBracketArticle.sections.enumerated()), id: \.offset) { index, section in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(String(format: "%02d", index + 1))
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.4)
                                .foregroundStyle(rgb(BendBracketTuning.kicker))
                            Text(section.title)
                                .font(.system(size: 26, weight: .regular, design: .serif))
                                .foregroundStyle(rgb(BendBracketTuning.ink))
                            Text(section.body)
                                .font(.system(size: 15, weight: .regular, design: .serif))
                                .foregroundStyle(rgb(BendBracketTuning.body))
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 22)
                        .padding(.trailing, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: section.height, alignment: .topLeading)
                        .id(index)
                        .background(alignment: .top) {
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: BendBracketTopsKey.self,
                                    value: [index: geo.frame(in: .named("bendArticle")).minY]
                                )
                            }
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .coordinateSpace(name: "bendArticle")
            .onPreferenceChange(BendBracketTopsKey.self) { frames in
                let count = BendBracketArticle.sections.count
                let tops = (0..<count).map { frames[$0] ?? Double.greatestFiniteMagnitude }
                let next = BendBracketMath.index(visibleTops: tops, anchor: BendBracketTuning.scrollAnchor)
                if let pinned {
                    if next == pinned { self.pinned = nil }
                    return
                }
                if next != selection { selection = next }
            }
            .onChange(of: pinned) { _, index in
                guard let index else { return }
                withAnimation(.easeInOut(duration: 0.45)) {
                    proxy.scrollTo(index, anchor: UnitPoint(x: 0, y: 0))
                }
            }
            .frame(width: BendBracketTuning.sceneWidth - BendBracketTuning.articleX - 12, height: BendBracketTuning.articleHeight)
            .offset(x: BendBracketTuning.articleX, y: BendBracketTuning.articleTop)
        }
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / BendBracketTuning.sceneWidth, size.height / BendBracketTuning.sceneHeight)
    }

    private func rgb(_ color: BendRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

#Preview("Bend bracket nav") {
    BendBracketNavDemo()
}

#Preview("Nav") {
    BendBracketNav(items: BendBracketArticle.titles, selection: .constant(3))
        .background(Color(red: 0.945, green: 0.925, blue: 0.886))
}
#endif
