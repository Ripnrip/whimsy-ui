//
//  HoloDepthDissolve.swift
//  HoloDepthDissolve
//
//  A collage that liquifies into swirling holographic fluid, then reforms.
//  Near depth lifts first. Progress 0 is the source, 1 is the destination,
//  and 0.5 is the fluid peak. Metal displaces and retints; without it the
//  two views blur, rotate in hue, and crossfade. Reduce Motion is that
//  crossfade with neither blur nor hue. The clock and the field live in
//  HoloDepthDissolveCore. This is not the tilt-rainbow of HoloFoilCard.

#if canImport(SwiftUI)
import SwiftUI
@_exported import HoloDepthDissolveCore

/// Dissolves `source` into `destination` through a depth-ordered holographic fluid.
///
/// ```swift
/// HoloDepthDissolve(progress: $progress) {
///     photoA
/// } destination: {
///     photoB
/// }
/// ```
///
/// Drag sideways to scrub. The control fills its parent and plays unless `autoplay` is false.
public struct HoloDepthDissolve<Source: View, Destination: View>: View {
    @Binding private var progress: Double
    private let depthMap: HoloDepthMap?
    private let seed: UInt64
    private let autoplay: Bool
    private let source: Source
    private let destination: Destination

    @State private var model: HoloDepthModel
    @State private var lastDate: Date?
    @State private var dragOrigin: Double?
    @State private var arrivals = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        progress: Binding<Double>,
        depthMap: HoloDepthMap? = nil,
        seed: UInt64 = HoloDepthTuning.defaultSeed,
        autoplay: Bool = true,
        @ViewBuilder source: () -> Source,
        @ViewBuilder destination: () -> Destination
    ) {
        _progress = progress
        self.depthMap = depthMap
        self.seed = seed
        self.autoplay = autoplay
        self.source = source()
        self.destination = destination()
        _model = State(initialValue: HoloDepthModel(
            progress: progress.wrappedValue,
            seed: seed,
            depthMap: depthMap,
            playing: autoplay
        ))
    }

    public var body: some View {
        TimelineView(.animation(paused: !model.needsClock)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - HoloDepthTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - HoloDepthTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: HoloDepthTuning.sceneWidth, height: HoloDepthTuning.sceneHeight)
                    .contentShape(Rectangle())
                    .gesture(scrub)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.45), trigger: arrivals)
        .onAppear {
            model.setReduceMotion(reduceMotion)
            if abs(progress - model.progress) > 1e-6 { model.setProgress(progress) }
        }
        .onChange(of: reduceMotion) { _, on in model.setReduceMotion(on) }
        .onChange(of: progress) { _, newValue in
            guard abs(newValue - model.progress) > 1e-4 else { return }
            model.setProgress(newValue)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityValue(model.accessibilityValue)
        .accessibilityHint(HoloDepthTuning.accessibilityHint)
        .accessibilityAdjustableAction { direction in
            let delta = direction == .increment ? HoloDepthTuning.scrubStep : -HoloDepthTuning.scrubStep
            model.pause()
            model.setProgress(model.progress + delta)
            progress = model.progress
        }
        .accessibilityAction(named: Text(HoloDepthTuning.showCollageA)) { show(.a) }
        .accessibilityAction(named: Text(HoloDepthTuning.showCollageB)) { show(.b) }
        .accessibilityAction(named: Text(HoloDepthTuning.playAction)) {
            model.play()
        }
    }

    private var scene: some View {
        ZStack(alignment: .topLeading) {
            rgb(HoloDepthTuning.backgroundBottom)
            Canvas { context, _ in
                drawGround(&context)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            card
            chrome
        }
        .frame(width: HoloDepthTuning.sceneWidth, height: HoloDepthTuning.sceneHeight, alignment: .topLeading)
    }

    private var card: some View {
        let rect = HoloDepthTuning.cardRect
        let metal = depthMap == nil && !model.reduceMotion
        return ZStack {
            shaded(destination, role: 1, metal: metal)
            shaded(source, role: 0, metal: metal)
        }
        .frame(width: rect.width, height: rect.height)
        .clipShape(RoundedRectangle(cornerRadius: HoloDepthTuning.cardCorner, style: .continuous))
        .position(x: rect.midX, y: rect.midY)
        .accessibilityHidden(true)
    }

    private var chrome: some View {
        ZStack {
            Text(HoloDepthTuning.wordmark)
                .font(.system(size: 34, weight: .medium, design: .serif))
                .tracking(8)
                .foregroundStyle(rgb(HoloDepthTuning.ink))
                .position(x: HoloDepthTuning.sceneWidth / 2, y: HoloDepthTuning.wordmarkY)
            Text(HoloDepthTuning.caption)
                .font(.system(size: 13, weight: .semibold))
                .tracking(4)
                .foregroundStyle(rgb(HoloDepthTuning.captionColor))
                .position(x: HoloDepthTuning.sceneWidth / 2, y: HoloDepthTuning.captionY)
            Text(HoloDepthTuning.hint)
                .font(.system(size: 11, weight: .semibold))
                .tracking(2.4)
                .foregroundStyle(rgb(HoloDepthTuning.captionColor))
                .position(x: HoloDepthTuning.sceneWidth / 2, y: HoloDepthTuning.hintY)
            Text(model.readout)
                .font(.system(size: 28, weight: .medium, design: .serif))
                .foregroundStyle(rgb(HoloDepthTuning.ink))
                .position(x: HoloDepthTuning.sceneWidth / 2, y: HoloDepthTuning.readoutY)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func shaded<V: View>(_ content: V, role: Double, metal: Bool) -> some View {
        if metal {
            content.modifier(HoloMetalShade(
                progress: model.progress,
                time: model.time,
                seed: seed,
                role: role
            ))
        } else if role < 0.5 {
            content
                .blur(radius: model.fallbackBlur)
                .hueRotation(.degrees(model.fallbackHue))
                .opacity(1 - model.progress)
        } else {
            content
                .blur(radius: model.fallbackBlur)
                .hueRotation(.degrees(-model.fallbackHue * 0.35))
                .opacity(model.progress)
        }
    }

    private var scrub: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if dragOrigin == nil { dragOrigin = model.progress }
                let delta = Double(value.translation.width) / HoloDepthTuning.cardWidth
                model.scrub(to: (dragOrigin ?? model.progress) + delta)
                progress = model.progress
            }
            .onEnded { _ in
                dragOrigin = nil
                if autoplay {
                    model.endScrub()
                } else {
                    model.pause()
                }
                progress = model.progress
            }
    }

    private func show(_ side: HoloCollageSide) {
        switch side {
        case .a: model.showCollageA()
        case .b: model.showCollageB()
        }
        progress = model.progress
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let last = lastDate else { return }
        let events = model.step(now.timeIntervalSince(last))
        if !events.isEmpty { arrivals += events.count }
        if progress != model.progress { progress = model.progress }
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / HoloDepthTuning.sceneWidth, size.height / HoloDepthTuning.sceneHeight)
    }

    private func drawGround(_ ctx: inout GraphicsContext) {
        let width = HoloDepthTuning.sceneWidth
        let height = HoloDepthTuning.sceneHeight
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: width, height: height)),
            with: .linearGradient(
                Gradient(colors: [rgb(HoloDepthTuning.backgroundTop), rgb(HoloDepthTuning.backgroundBottom)]),
                startPoint: CGPoint(x: width / 2, y: 0),
                endPoint: CGPoint(x: width / 2, y: height)
            )
        )
        let rect = HoloDepthTuning.cardRect
        let track = CGRect(
            x: rect.x,
            y: HoloDepthTuning.trackY,
            width: rect.width,
            height: HoloDepthTuning.trackHeight
        )
        ctx.fill(Path(roundedRect: track, cornerRadius: 1.5), with: .color(rgb(HoloDepthTuning.track).opacity(0.16)))
        var filled = track
        filled.size.width = rect.width * model.progress
        ctx.fill(Path(roundedRect: filled, cornerRadius: 1.5), with: .color(rgb(HoloDepthTuning.trackFill)))
    }

    private func rgb(_ color: HoloRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// One collage, paper and tiles, for the gallery and for any caller who wants the sample sheets.
public struct HoloCollageView: View {
    private let slot: Int

    public init(slot: Int) {
        self.slot = slot
    }

    public var body: some View {
        Canvas { context, size in
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(Color(
                    red: HoloDepthTuning.paper.red,
                    green: HoloDepthTuning.paper.green,
                    blue: HoloDepthTuning.paper.blue
                ))
            )
            for tile in HoloCollage.tiles(slot: slot) {
                context.fill(HoloCollagePath.path(for: tile, in: size), with: .color(Color(
                    red: tile.color.red,
                    green: tile.color.green,
                    blue: tile.color.blue
                )))
            }
        }
        .accessibilityHidden(true)
    }
}

enum HoloCollagePath {
    static func path(for tile: HoloTile, in size: CGSize) -> Path {
        let w = Double(size.width)
        let h = Double(size.height)
        var path = Path()
        switch tile.kind {
        case .rect:
            path.addRect(CGRect(x: tile.x * w, y: tile.y * h, width: tile.w * w, height: tile.h * h))
        case .ellipse:
            path.addEllipse(in: CGRect(
                x: (tile.x - tile.w) * w,
                y: (tile.y - tile.h) * h,
                width: tile.w * 2 * w,
                height: tile.h * 2 * h
            ))
        }
        return path
    }
}

/// The stitchable warp and film when they can load.
private struct HoloMetalShade: ViewModifier {
    var progress: Double
    var time: Double
    var seed: UInt64
    var role: Double

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            let lib = ShaderLibrary.bundle(.module)
            let size = CGSize(width: HoloDepthTuning.cardWidth, height: HoloDepthTuning.cardHeight)
            content
                .distortionEffect(
                    lib.holoDepthWarp(
                        .float2(Float(size.width), Float(size.height)),
                        .float(Float(progress)),
                        .float(Float(time)),
                        .float(Float(seed))
                    ),
                    maxSampleOffset: CGSize(width: 72, height: 72)
                )
                .colorEffect(
                    lib.holoDepthFilm(
                        .float2(Float(size.width), Float(size.height)),
                        .float(Float(progress)),
                        .float(Float(time)),
                        .float(Float(seed)),
                        .float(Float(role))
                    )
                )
        } else {
            content
        }
    }
}

public extension View {
    /// Dissolves this view into holographic fluid and back as `progress` goes 0…1.
    /// The ends are the picture. The middle is the fluid. A second view belongs in ``HoloDepthDissolve``.
    func holoDepthDissolve(
        progress: Double,
        time: Double = 0,
        seed: UInt64 = HoloDepthTuning.defaultSeed
    ) -> some View {
        modifier(HoloSoloShade(progress: progress, time: time, seed: seed))
    }
}

private struct HoloSoloShade: ViewModifier {
    var progress: Double
    var time: Double
    var seed: UInt64
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let blur = HoloDepthMath.fallbackBlur(progress: progress, reduceMotion: reduceMotion)
        let hue = HoloDepthMath.fallbackHue(progress: progress, reduceMotion: reduceMotion)
        if reduceMotion {
            content
        } else if #available(iOS 17.0, macOS 14.0, *) {
            content.modifier(HoloMetalShade(progress: progress, time: time, seed: seed, role: 2))
        } else {
            content
                .blur(radius: blur)
                .hueRotation(.degrees(hue))
        }
    }
}

/// Gallery page. Collage A plays into collage B, and a drag scrubs the dissolve.
public struct HoloDepthDissolveDemo: View {
    @State private var progress = 0.0

    public init() {}

    public var body: some View {
        HoloDepthDissolve(progress: $progress) {
            HoloCollageView(slot: 0)
        } destination: {
            HoloCollageView(slot: 1)
        }
    }
}

#Preview("Holo depth dissolve") {
    HoloDepthDissolveDemo()
}
#endif
