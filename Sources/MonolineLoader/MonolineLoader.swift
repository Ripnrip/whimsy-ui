//
//  MonolineLoader.swift
//  MonolineLoader
//
//  Thin loading loops on near-black. Each style is a monoline stroke and a few
//  dots from MonolineLoaderCore. A diagonal wave turns a cell coral and blooms.
//  Reduce Motion holds the pose and pulses the opacity. The bloom is a Metal
//  layerEffect when it can load, and a blurred copy of the strokes otherwise.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import MonolineLoaderCore

/// One monoline loader.
///
/// ```swift
/// MonolineLoader(style: .cradle, tint: .white, size: 44)
/// MonolineLoader(style: .orbit, tint: coral, size: 64, time: $time, accessibilityLabel: "Syncing")
/// ```
///
/// `Style` is `MonolineStyle`. Pass `time` to drive the loop yourself; leave it
/// off and the loader keeps its own clock. The label defaults to "Loading".
public struct MonolineLoader: View {
    public typealias Style = MonolineStyle

    private let style: Style
    private let tint: Color
    private let size: CGFloat
    private let time: Binding<Double>?
    private let accessibilityLabelText: String

    @State private var clock = 0.0
    @State private var lastDate: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        style: Style,
        tint: Color = Color(
            .sRGB,
            red: MonolineTuning.warm.r,
            green: MonolineTuning.warm.g,
            blue: MonolineTuning.warm.b
        ),
        size: CGFloat = 44,
        time: Binding<Double>? = nil,
        accessibilityLabel: String = MonolineTuning.loadingLabel
    ) {
        self.style = style
        self.tint = tint
        self.size = size
        self.time = time
        self.accessibilityLabelText = accessibilityLabel
    }

    public var body: some View {
        let shown = time?.wrappedValue ?? clock
        let mark = MonolineGeometry.geometry(style: style, t: shown, reduceMotion: reduceMotion)
        TimelineView(.animation(paused: time != nil)) { timeline in
            loader(mark)
                .onChange(of: timeline.date) { _, now in
                    guard time == nil else { return }
                    let previous = lastDate ?? now
                    let step = min(now.timeIntervalSince(previous), 0.05)
                    if step > 0 { clock += step }
                    lastDate = now
                }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(style.spokenName)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func loader(_ mark: MonolineMark) -> some View {
        let drawn = Canvas { context, canvasSize in
            let side = min(canvasSize.width, canvasSize.height)
            let origin = CGPoint(x: (canvasSize.width - side) / 2, y: (canvasSize.height - side) / 2)
            draw(mark, in: &context, origin: origin, side: side, tint: tint, wave: 0)
        }
        .opacity(mark.opacity)
        return drawn
    }
}

/// The 6×9 showcase. One VoiceOver element. The wave walks coral across the grid.
///
/// ```swift
/// MonolineLoaderGrid()
/// MonolineLoaderGrid(styles: [.cradle, .orbit, .star], accessibilityLabel: "Syncing")
/// ```
///
/// An empty `styles` list keeps every loop. Pass `time` to scrub the wave.
public struct MonolineLoaderGrid: View {
    private let seed: UInt64
    private let styles: [MonolineStyle]
    private let time: Binding<Double>?
    private let accessibilityLabelText: String

    @State private var clock = 0.0
    @State private var lastDate: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        seed: UInt64 = MonolineTuning.defaultSeed,
        styles: [MonolineStyle] = [],
        time: Binding<Double>? = nil,
        accessibilityLabel: String = MonolineTuning.loadingLabel
    ) {
        self.seed = seed
        self.styles = styles
        self.time = time
        self.accessibilityLabelText = accessibilityLabel
    }

    public var body: some View {
        let shown = time?.wrappedValue ?? clock
        let cells = MonolineGeometry.cells(time: shown, seed: seed, reduceMotion: reduceMotion, styles: styles)
        let peak = cells.map(\.wave).max() ?? 0
        TimelineView(.animation(paused: time != nil)) { timeline in
            scene(cells, peak: peak)
                .onChange(of: timeline.date) { _, now in
                    guard time == nil else { return }
                    let previous = lastDate ?? now
                    let step = min(now.timeIntervalSince(previous), 0.05)
                    if step > 0 { clock += step }
                    lastDate = now
                }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue(MonolineTuning.gridValue)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func scene(_ cells: [MonolineCell], peak: Double) -> some View {
        let board = Canvas { context, size in
            let scale = fit(in: size)
            drawBoard(&context, cells: cells, scale: scale, canvas: size)
        }
        return board
            .background(rgb(MonolineTuning.paper))
            .modifier(MonolineBloom(amount: reduceMotion ? 0 : peak, fallback: board))
    }

    private func drawBoard(_ context: inout GraphicsContext, cells: [MonolineCell], scale: CGFloat, canvas: CGSize) {
        let originX = (canvas.width - CGFloat(MonolineTuning.sceneWidth) * scale) / 2
        let originY = (canvas.height - CGFloat(MonolineTuning.sceneHeight) * scale) / 2
        let word = context.resolve(
            Text(MonolineTuning.wordmark)
                .font(.system(size: 13 * scale, weight: .medium, design: .monospaced))
                .tracking(6 * scale)
                .foregroundColor(rgb(MonolineTuning.warm).opacity(0.62))
        )
        context.draw(
            word,
            at: CGPoint(x: canvas.width / 2, y: originY + CGFloat(MonolineTuning.wordmarkY) * scale),
            anchor: .center
        )
        for cell in cells {
            let origin = CGPoint(
                x: originX + CGFloat(cell.origin.x) * scale,
                y: originY + CGFloat(cell.origin.y) * scale
            )
            let side = CGFloat(cell.side) * scale
            if cell.wave > 0.001 {
                let halo = rgb(MonolineGeometry.bloomColor(wave: cell.wave), MonolineGeometry.bloomOpacity(wave: cell.wave))
                let rect = CGRect(x: origin.x, y: origin.y, width: side, height: side).insetBy(dx: -side * 0.08, dy: -side * 0.08)
                context.fill(Path(ellipseIn: rect), with: .color(halo))
            }
            let tint = rgb(MonolineGeometry.strokeColor(wave: cell.wave))
            var layer = context
            layer.opacity = cell.mark.opacity
            draw(cell.mark, in: &layer, origin: origin, side: side, tint: tint, wave: cell.wave)
        }
    }

    private func fit(in size: CGSize) -> CGFloat {
        guard size.width > 0, size.height > 0 else { return 1 }
        return min(size.width / CGFloat(MonolineTuning.sceneWidth), size.height / CGFloat(MonolineTuning.sceneHeight))
    }
}

/// Gallery page. The grid plays on its own clock.
public struct MonolineLoaderDemo: View {
    public init() {}

    public var body: some View {
        MonolineLoaderGrid()
    }
}

private func draw(
    _ mark: MonolineMark,
    in context: inout GraphicsContext,
    origin: CGPoint,
    side: CGFloat,
    tint: Color,
    wave: Double
) {
    func map(_ point: Vec2) -> CGPoint {
        CGPoint(
            x: origin.x + CGFloat((point.x + 1) * 0.5) * side,
            y: origin.y + CGFloat((point.y + 1) * 0.5) * side
        )
    }
    let coral = rgb(MonolineTuning.coral)
    for stroke in mark.strokes where stroke.points.count >= 2 {
        var path = Path()
        path.move(to: map(stroke.points[0]))
        for point in stroke.points.dropFirst() {
            path.addLine(to: map(point))
        }
        if stroke.closed { path.closeSubpath() }
        context.stroke(
            path,
            with: .color(tint.opacity(stroke.weight)),
            style: StrokeStyle(lineWidth: MonolineTuning.stroke, lineCap: .round, lineJoin: .round)
        )
    }
    for dot in mark.dots {
        let radius = CGFloat(dot.radius) * side / 2
        let center = map(dot.center)
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .color(tint.opacity(dot.weight)))
        if dot.emphasis > 0 {
            let mix = min(1, dot.emphasis * (0.45 + 0.55 * wave))
            context.fill(Path(ellipseIn: rect), with: .color(coral.opacity(mix * dot.weight)))
        }
    }
}

private func rgb(_ color: MonolineRGB, _ alpha: Double = 1) -> Color {
    Color(.sRGB, red: color.r, green: color.g, blue: color.b, opacity: alpha)
}

/// Metal bloom when the shader can load. Otherwise a blurred copy of the same drawing.
private struct MonolineBloom<Fallback: View>: ViewModifier {
    var amount: Double
    var fallback: Fallback

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *), metalReady {
            content.layerEffect(
                ShaderLibrary.bundle(.module).monolineBloom(
                    .float2(Float(MonolineTuning.sceneWidth), Float(MonolineTuning.sceneHeight)),
                    .float(Float(amount))
                ),
                maxSampleOffset: CGSize(width: 18, height: 18)
            )
        } else {
            ZStack {
                fallback
                    .blur(radius: 1.4 + 7.0 * amount)
                    .opacity(0.72)
                    .blendMode(.plusLighter)
                    .accessibilityHidden(true)
                content
            }
        }
    }

    private var metalReady: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }
}

#Preview("Monoline loader") {
    MonolineLoader(style: .cradle, size: 88)
        .padding(40)
        .background(Color(.sRGB, red: 11.0 / 255, green: 11.0 / 255, blue: 12.0 / 255))
}

#Preview("Monoline grid") {
    MonolineLoaderDemo()
}
#endif
