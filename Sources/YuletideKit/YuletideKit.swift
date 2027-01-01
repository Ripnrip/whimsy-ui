//
//  YuletideKit.swift
//  YuletideKit
//
//  A cozy Christmas kit: snow globe, string lights, ornament toggle, gift unwrap,
//  advent calendar, candy-cane progress, tree-star rating, countdown, and yule
//  liquid pillars. Snowfall sits behind anything. Reduce Motion holds the snow
//  still, breathes the lights slowly, and skips the swing. Motion lives in
//  YuletideKitCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import YuletideKitCore

private struct YuletideStyleKey: EnvironmentKey {
    static let defaultValue = YuletideStyle.default
}

extension EnvironmentValues {
    public var yuletideStyle: YuletideStyle {
        get { self[YuletideStyleKey.self] }
        set { self[YuletideStyleKey.self] = newValue.clamped() }
    }
}

extension View {
    /// Cascades a Yuletide style to every piece in the tree.
    public func yuletideStyle(_ style: YuletideStyle) -> some View {
        environment(\.yuletideStyle, style.clamped())
    }
}

private func yuletideColor(_ rgb: YuletideRGB, opacity: Double = 1) -> Color {
    Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
}

private struct YuletideMotion {
    var style: YuletideStyle
    var reduce: Bool
    var haptics: Bool { style.hapticsEnabled && !reduce }
}

// MARK: - Snowfall

/// Layered parallax flakes. Decorative, so VoiceOver skips it.
public struct SnowfallLayer: View {
    private let seed: UInt64
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var field: YuletideSnowField
    @State private var lastDate: Date?

    public init(seed: UInt64 = YuletideTuning.defaultSeed) {
        self.seed = seed
        _field = State(initialValue: YuletideSnowField(seed: seed))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: reduce)) { timeline in
            Canvas { context, size in
                for flake in field.flakes {
                    let rect = CGRect(
                        x: flake.x / YuletideTuning.sceneWidth * size.width,
                        y: flake.y / YuletideTuning.sceneHeight * size.height,
                        width: flake.size * 2,
                        height: flake.size * 2
                    )
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(yuletideColor(style.palette.frost, opacity: 0.28 + Double(flake.layer) * 0.2))
                    )
                }
            }
            .onChange(of: timeline.date) { _, now in
                field.apply(configuration: style, reduceMotion: reduce)
                if let lastDate {
                    field.step(now.timeIntervalSince(lastDate))
                }
                lastDate = now
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            field = YuletideSnowField(
                seed: seed,
                density: style.snowDensity,
                wind: style.wind,
                flakeSize: style.flakeSize,
                reduceMotion: reduce
            )
        }
        .onChange(of: style) { _, newStyle in
            field.apply(configuration: newStyle, reduceMotion: newStyle.reducesMotion(system: systemReduce))
        }
    }
}

// MARK: - Snow globe

public struct SnowGlobeCard: View {
    private let seed: UInt64
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var globe: YuletideGlobe
    @State private var lastDate: Date?
    @State private var shakeTick = 0

    public init(seed: UInt64 = YuletideTuning.defaultSeed) {
        self.seed = seed
        _globe = State(initialValue: YuletideGlobe(seed: seed))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: reduce && globe.settled)) { timeline in
            Canvas { context, size in
                drawGlobe(&context, size: size)
            }
            .onChange(of: timeline.date) { _, now in
                globe.reduceMotion = reduce
                if let lastDate { globe.step(now.timeIntervalSince(lastDate)) }
                lastDate = now
            }
        }
        .frame(width: 220, height: 250)
        .gesture(
            DragGesture()
                .onChanged { value in
                    globe.shake(dx: value.translation.width * 0.08, dy: value.translation.height * 0.08)
                    shakeTick += 1
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Snow globe")
        .accessibilityValue(globe.settled ? "Settled" : "Shaking")
        .accessibilityHint("Shake the globe and the snow settles.")
        .accessibilityAction(named: "Shake") {
            globe.shake(dx: 36, dy: -24)
            shakeTick += 1
        }
        .modifier(YuletideHaptic(enabled: style.hapticsEnabled, tick: shakeTick))
        .onAppear { globe.reduceMotion = reduce }
    }

    private func drawGlobe(_ context: inout GraphicsContext, size: CGSize) {
        let cx = size.width / 2
        let cy = size.height * 0.42
        let r = min(size.width, size.height) * 0.38
        var wood = Path(roundedRect: CGRect(x: cx - r * 0.85, y: cy + r * 0.78, width: r * 1.7, height: 28), cornerRadius: 6)
        context.fill(wood, with: .color(yuletideColor(YuletideTuning.wood)))
        wood = Path(roundedRect: CGRect(x: cx - 46, y: cy + r * 0.86, width: 92, height: 16), cornerRadius: 3)
        context.fill(wood, with: .color(yuletideColor(YuletideTuning.brass)))
        context.draw(
            Text(YuletideTuning.plaque).font(.system(size: 8, weight: .semibold, design: .serif)).foregroundColor(yuletideColor(YuletideTuning.woodDeep)),
            at: CGPoint(x: cx, y: cy + r * 0.86 + 8)
        )
        let dome = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        context.fill(dome, with: .color(yuletideColor(style.palette.night, opacity: 0.55)))
        context.stroke(dome, with: .color(yuletideColor(YuletideTuning.iceBlue, opacity: 0.55 * style.glassShine)), lineWidth: 3)
        var clip = context
        clip.clip(to: dome)
        for flake in globe.flakes {
            let p = CGPoint(x: cx + flake.x / globe.radius * r, y: cy + flake.y / globe.radius * r)
            clip.fill(
                Path(ellipseIn: CGRect(x: p.x, y: p.y, width: flake.size * 2, height: flake.size * 2)),
                with: .color(yuletideColor(style.palette.frost, opacity: 0.9))
            )
        }
        var highlight = Path()
        highlight.addArc(center: CGPoint(x: cx - r * 0.28, y: cy - r * 0.32), radius: r * 0.34, startAngle: .degrees(200), endAngle: .degrees(320), clockwise: false)
        context.stroke(highlight, with: .color(.white.opacity(0.45 * style.glassShine)), lineWidth: 3)
    }
}

// MARK: - String lights

public struct StringLightsBorder<Content: View>: View {
    private let cornerRadius: CGFloat
    private let content: Content
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var time = 0.0
    @State private var lastDate: Date?
    @State private var burst = 0.0
    @State private var burstTick = 0

    public init(cornerRadius: CGFloat = 22, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation) { timeline in
            content
                .padding(18)
                .overlay {
                    Canvas { context, size in
                        drawBulbs(&context, size: size, reduce: reduce)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .onChange(of: timeline.date) { _, now in
                    if let lastDate {
                        let dt = now.timeIntervalSince(lastDate)
                        time += dt
                        if burst > 0 { burst = max(0, burst - dt) }
                    }
                    lastDate = now
                }
        }
        .onTapGesture {
            burst = YuletideTuning.allOnDuration
            burstTick += 1
        }
        .modifier(YuletideHaptic(enabled: style.hapticsEnabled, tick: burstTick))
    }

    private func drawBulbs(_ context: inout GraphicsContext, size: CGSize, reduce: Bool) {
        let inset: CGFloat = 8
        let rect = CGRect(x: inset, y: inset, width: size.width - inset * 2, height: size.height - inset * 2)
        let path = Path(roundedRect: rect, cornerRadius: cornerRadius)
        context.stroke(path, with: .color(yuletideColor(YuletideTuning.wood, opacity: 0.9)), lineWidth: 2)
        let count = Int(YuletideTuning.bulbCount)
        for i in 0..<count {
            let t = Double(i) / Double(count)
            let p = point(on: rect, t: t)
            let lit = YuletideLights.intensity(
                bulb: i,
                time: time,
                pattern: reduce ? .breathe : style.twinklePattern,
                speed: reduce ? 0.35 : style.twinkleSpeed,
                allOn: burst > 0 ? 1 : 0,
                reduceMotion: reduce
            )
            let bloom = 10 + 10 * style.bloomStrength * lit
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - bloom, y: p.y - bloom, width: bloom * 2, height: bloom * 2)),
                with: .color(yuletideColor(style.palette.glow, opacity: 0.22 * lit * style.bloomStrength))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 6, width: 8, height: 12)),
                with: .color(yuletideColor(lit > 0.5 ? style.palette.glow : style.palette.accent))
            )
        }
    }

    private func point(on rect: CGRect, t: Double) -> CGPoint {
        let peri = 2 * (rect.width + rect.height)
        var d = t * peri
        if d < rect.width { return CGPoint(x: rect.minX + d, y: rect.minY) }
        d -= rect.width
        if d < rect.height { return CGPoint(x: rect.maxX, y: rect.minY + d) }
        d -= rect.height
        if d < rect.width { return CGPoint(x: rect.maxX - d, y: rect.maxY) }
        d -= rect.width
        return CGPoint(x: rect.minX, y: rect.maxY - d)
    }
}

// MARK: - Ornament

public struct OrnamentToggle: View {
    @Binding private var isOn: Bool
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var ornament: YuletideOrnament
    @State private var lastDate: Date?
    @State private var tick = 0

    public init(isOn: Binding<Bool>) {
        _isOn = isOn
        _ornament = State(initialValue: YuletideOrnament(isOn: isOn.wrappedValue))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: reduce)) { timeline in
            Canvas { context, size in
                draw(&context, size: size)
            }
            .onChange(of: timeline.date) { _, now in
                ornament.setReduceMotion(reduce)
                if ornament.isOn != isOn {
                    ornament.toggle()
                }
                if let lastDate { ornament.step(now.timeIntervalSince(lastDate)) }
                lastDate = now
            }
        }
        .frame(width: 88, height: 120)
        .onTapGesture {
            isOn.toggle()
            tick += 1
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ornament")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        .accessibilityAction { isOn.toggle() }
        .modifier(YuletideHaptic(enabled: style.hapticsEnabled, tick: tick))
        .onAppear { syncOrnament(reduce: reduce) }
        .onChange(of: isOn) { _, _ in syncOrnament(reduce: reduce) }
        .onChange(of: reduce) { _, on in syncOrnament(reduce: on) }
    }

    private func syncOrnament(reduce: Bool) {
        ornament.setReduceMotion(reduce)
        if ornament.isOn != isOn {
            ornament.toggle()
        }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        let hook = CGPoint(x: size.width / 2, y: 8)
        let theta = ornament.pendulum.theta
        let length = 54.0
        let ball = CGPoint(
            x: hook.x + YuletideMath.sin(theta) * length,
            y: hook.y + YuletideMath.cos(theta) * length
        )
        var cord = Path()
        cord.move(to: hook)
        cord.addLine(to: CGPoint(x: ball.x, y: ball.y - 16))
        context.stroke(cord, with: .color(yuletideColor(YuletideTuning.brass)), lineWidth: 2)
        context.fill(
            Path(roundedRect: CGRect(x: ball.x - 8, y: ball.y - 22, width: 16, height: 10), cornerRadius: 2),
            with: .color(yuletideColor(YuletideTuning.brass))
        )
        let fill = ornament.glow > 0.4 ? style.palette.glow : YuletideTuning.iceBlue
        context.fill(
            Path(ellipseIn: CGRect(x: ball.x - 22, y: ball.y - 22, width: 44, height: 44)),
            with: .color(yuletideColor(fill, opacity: 0.92))
        )
        context.fill(
            Path(ellipseIn: CGRect(x: ball.x - 12, y: ball.y - 14, width: 10, height: 10)),
            with: .color(.white.opacity(0.5 * style.glassShine))
        )
    }
}

// MARK: - Gift

public struct GiftUnwrap<Reveal: View>: View {
    private let seed: UInt64
    private let reveal: Reveal
    private let onOpen: (() -> Void)?
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var gift: YuletideGift
    @State private var lastDate: Date?
    @State private var tick = 0
    @State private var notifiedOpen = false

    public init(seed: UInt64 = YuletideTuning.defaultSeed, onOpen: (() -> Void)? = nil, @ViewBuilder reveal: () -> Reveal) {
        self.seed = seed
        self.onOpen = onOpen
        self.reveal = reveal()
        _gift = State(initialValue: YuletideGift(seed: seed))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: gift.phase == .wrapped)) { timeline in
            ZStack {
                if gift.phase == .open {
                    reveal
                        .opacity(YuletideMath.clamp01(gift.lid))
                }
                Canvas { context, size in
                    drawGift(&context, size: size)
                }
            }
            .onChange(of: timeline.date) { _, now in
                gift.reduceMotion = reduce
                gift.confettiAmount = style.confettiAmount
                if let lastDate { gift.step(now.timeIntervalSince(lastDate)) }
                lastDate = now
            }
        }
        .frame(width: 200, height: 200)
        .gesture(
            DragGesture()
                .onChanged { value in
                    gift.pull(abs(value.translation.width) / 400)
                    noteOpen()
                }
                .onEnded { _ in
                    if gift.phase == .wrapped { open() }
                    else { noteOpen() }
                }
        )
        .onTapGesture { open() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Gift")
        .accessibilityValue(gift.accessibilityValue)
        .accessibilityHint("Untie the ribbon to open the gift.")
        .accessibilityAction(named: "Unwrap") { open() }
        .modifier(YuletideHaptic(enabled: style.hapticsEnabled, tick: tick))
        .onAppear {
            gift.reduceMotion = reduce
            gift.confettiAmount = style.confettiAmount
        }
    }

    private func open() {
        if gift.beginUntie() {
            noteOpen()
        }
    }

    private func noteOpen() {
        guard !notifiedOpen, gift.phase != .wrapped else { return }
        notifiedOpen = true
        tick += 1
        onOpen?()
    }

    private func drawGift(_ context: inout GraphicsContext, size: CGSize) {
        let cx = size.width / 2
        let cy = size.height / 2 + 10
        if gift.phase != .open || gift.lid < 0.95 {
            context.fill(
                Path(roundedRect: CGRect(x: cx - 70, y: cy - 10, width: 140, height: 88), cornerRadius: 8),
                with: .color(yuletideColor(style.palette.pine))
            )
            context.fill(Path(CGRect(x: cx - 10, y: cy - 10, width: 20, height: 88)), with: .color(yuletideColor(style.palette.accent)))
        }
        let lift = gift.lid * 46
        context.fill(
            Path(roundedRect: CGRect(x: cx - 76, y: cy - 38 - lift, width: 152, height: 32), cornerRadius: 6),
            with: .color(yuletideColor(style.palette.pine, opacity: 1 - gift.lid * 0.15))
        )
        if gift.untie < 1 {
            context.stroke(
                Path(ellipseIn: CGRect(x: cx - 28, y: cy - 58, width: 24, height: 16)),
                with: .color(yuletideColor(style.palette.glow)),
                lineWidth: 4
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: cx + 4, y: cy - 58, width: 24, height: 16)),
                with: .color(yuletideColor(style.palette.glow)),
                lineWidth: 4
            )
        }
        for bit in gift.confetti {
            var piece = context
            piece.translateBy(x: cx + bit.x, y: cy + bit.y)
            piece.rotate(by: .radians(bit.rotation))
            let color = [style.palette.accent, style.palette.glow, style.palette.frost, style.palette.pine][bit.hue % 4]
            piece.fill(Path(CGRect(x: -3, y: -5, width: 6, height: 10)), with: .color(yuletideColor(color)))
        }
    }
}

extension GiftUnwrap where Reveal == Text {
    public init(seed: UInt64 = YuletideTuning.defaultSeed, onOpen: (() -> Void)? = nil) {
        self.init(seed: seed, onOpen: onOpen) {
            Text("For you").font(.system(.title3, design: .serif))
        }
    }
}

// MARK: - Advent

public struct AdventCalendar<Door: View>: View {
    private let now: Date
    private let onSelect: ((Int) -> Void)?
    private let door: (Int) -> Door
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var advent: YuletideAdvent
    @State private var lastDate: Date?
    @State private var time = 0.0

    public init(now: Date = Date(), onSelect: ((Int) -> Void)? = nil, @ViewBuilder door: @escaping (Int) -> Door) {
        self.now = now
        self.onSelect = onSelect
        self.door = door
        _advent = State(initialValue: YuletideAdvent(now: now))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation) { timeline in
            let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: YuletideTuning.adventColumns)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(1...Int(YuletideTuning.adventDays), id: \.self) { day in
                    doorCell(day, reduce: reduce)
                }
            }
            .onChange(of: timeline.date) { _, date in
                advent.now = now
                advent.reduceMotion = reduce
                if let lastDate {
                    let dt = date.timeIntervalSince(lastDate)
                    advent.step(dt)
                    time += dt
                }
                lastDate = date
            }
        }
        .onAppear {
            advent.now = now
            advent.reduceMotion = reduce
        }
    }

    private func doorCell(_ day: Int, reduce: Bool) -> some View {
        let state = advent.state(of: day)
        return Button {
            let opened = advent.tap(day)
            if opened { onSelect?(day) }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(yuletideColor(state == .locked ? style.palette.night : style.palette.pine, opacity: 0.9))
                if state == .opened {
                    door(day)
                } else {
                    Text("\(day)")
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(yuletideColor(state == .today ? style.palette.glow : style.palette.frost))
                        .opacity(state == .today && !reduce ? advent.pulse(time: time) : 1)
                }
            }
            .frame(height: 48)
            .rotation3DEffect(.degrees(advent.flipping == day ? (1 - advent.flip) * 80 : 0), axis: (x: 0, y: 1, z: 0))
            .offset(x: advent.shakeDoor == day ? YuletideMath.sin(advent.shake * 28) * 4 : 0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Day \(day)")
        .accessibilityValue(advent.accessibilityValue(day: day).replacingOccurrences(of: "Day \(day), ", with: ""))
        .accessibilityHint(state == .locked ? "Locked until this day." : "Opens the door.")
    }
}

extension AdventCalendar where Door == Text {
    public init(now: Date = Date(), onSelect: ((Int) -> Void)? = nil) {
        self.init(now: now, onSelect: onSelect) { _ in Text("★") }
    }
}

// MARK: - Candy cane

public struct CandyCaneProgress: View {
    private let progress: Double
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var time = 0.0
    @State private var lastDate: Date?

    public init(progress: Double) {
        self.progress = progress
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        let fill = YuletideCandy.clampProgress(progress)
        TimelineView(.animation(paused: reduce)) { timeline in
            Canvas { context, size in
                draw(&context, size: size, fill: fill, reduce: reduce)
            }
            .onChange(of: timeline.date) { _, now in
                if let lastDate { time += now.timeIntervalSince(lastDate) }
                lastDate = now
            }
        }
        .frame(height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Candy cane progress")
        .accessibilityValue("\(Int((fill * 100).rounded())) percent")
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, fill: Double, reduce: Bool) {
        let track = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2)
        context.fill(track, with: .color(yuletideColor(style.palette.night)))
        var clip = context
        clip.clip(to: Path(roundedRect: CGRect(x: 0, y: 0, width: size.width * fill, height: size.height), cornerRadius: size.height / 2))
        let phase = YuletideCandy.stripeOffset(progress: fill, time: time, reduceMotion: reduce)
        var x = -YuletideTuning.candyStripeWidth * 2 + phase
        var stripe = 0
        while x < size.width + 20 {
            var path = Path()
            path.move(to: CGPoint(x: x, y: size.height + 4))
            path.addLine(to: CGPoint(x: x + 10, y: -4))
            path.addLine(to: CGPoint(x: x + 20, y: -4))
            path.addLine(to: CGPoint(x: x + 10, y: size.height + 4))
            path.closeSubpath()
            clip.fill(path, with: .color(yuletideColor(stripe % 2 == 0 ? style.palette.accent : style.palette.frost)))
            x += YuletideTuning.candyStripeWidth
            stripe += 1
        }
        context.fill(
            Path(ellipseIn: CGRect(x: size.width * fill - 9, y: size.height / 2 - 9, width: 18, height: 18)),
            with: .color(yuletideColor(style.palette.frost))
        )
    }
}

// MARK: - Stars

public struct TreeStarRating: View {
    @Binding private var rating: Int
    private let onSelect: ((Int) -> Void)?
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var stars: YuletideStars
    @State private var lastDate: Date?
    @State private var time = 0.0

    public init(rating: Binding<Int>, onSelect: ((Int) -> Void)? = nil) {
        _rating = rating
        self.onSelect = onSelect
        _stars = State(initialValue: YuletideStars(rating: rating.wrappedValue))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: reduce && stars.twinkle == 0)) { timeline in
            HStack(spacing: 8) {
                ForEach(1...Int(YuletideTuning.starCount), id: \.self) { index in
                    Button {
                        rating = index
                        stars.setRating(index)
                        onSelect?(index)
                    } label: {
                        Image(systemName: "star.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(yuletideColor(style.palette.glow, opacity: stars.glow(index: index, time: time)))
                            .shadow(color: yuletideColor(style.palette.glow, opacity: stars.isFilled(index) ? 0.7 : 0), radius: stars.isFilled(index) ? 8 : 0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHidden(true)
                }
            }
            .onChange(of: timeline.date) { _, now in
                stars.reduceMotion = reduce
                if stars.rating != YuletideStars.clamp(rating) { stars.setRating(rating) }
                if let lastDate {
                    let dt = now.timeIntervalSince(lastDate)
                    stars.step(dt)
                    time += dt
                }
                lastDate = now
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tree star rating")
        .accessibilityValue(stars.accessibilityValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: rating = YuletideStars.clamp(rating + 1)
            case .decrement: rating = YuletideStars.clamp(rating - 1)
            default: break
            }
            stars.setRating(rating)
            onSelect?(rating)
        }
    }
}

// MARK: - Countdown

public struct ChristmasCountdown: View {
    private let now: Date?
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var clock = Date()

    public init(now: Date? = nil) {
        self.now = now
    }

    public var body: some View {
        let instant = now ?? clock
        let snap = YuletideCountdown.snapshot(now: instant)
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.periodic(from: .now, by: now == nil ? 1 : 60)) { timeline in
            VStack(spacing: 12) {
                if snap.isChristmasDay {
                    Text("Merry Christmas")
                        .font(.system(.largeTitle, design: .serif).weight(.semibold))
                        .foregroundStyle(yuletideColor(style.palette.glow))
                        .shadow(color: yuletideColor(style.palette.glow, opacity: reduce ? 0.4 : 0.9), radius: reduce ? 6 : 16)
                } else {
                    HStack(spacing: 10) {
                        tile(snap.days, "DAYS")
                        tile(snap.hours, "HRS")
                        tile(snap.minutes, "MIN")
                        tile(snap.seconds, "SEC")
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(yuletideColor(style.palette.frost, opacity: 0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(yuletideColor(YuletideTuning.iceBlue, opacity: 0.28), lineWidth: 1)
                    )
            )
            .overlay(alignment: .top) {
                Capsule()
                    .fill(yuletideColor(style.palette.frost, opacity: 0.85))
                    .frame(height: 10)
                    .padding(.horizontal, 18)
                    .offset(y: -4)
                    .accessibilityHidden(true)
            }
            .onChange(of: timeline.date) { _, date in
                if now == nil { clock = date }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Christmas countdown")
        .accessibilityValue(snap.accessibilityValue)
        .onAppear { clock = now ?? Date() }
    }

    private func tile(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(String(format: "%02d", value))
                .font(.system(size: 28, weight: .semibold, design: .serif))
                .foregroundStyle(yuletideColor(style.palette.frost))
                .frame(width: 64, height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(yuletideColor(style.palette.night, opacity: 0.7))
                )
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(yuletideColor(YuletideTuning.iceBlue))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Pillars

public struct YuleLiquidPillars: View {
    @Binding private var palette: YuletidePillarPalette
    @Environment(\.yuletideStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @State private var field: YuletidePillars
    @State private var lastDate: Date?

    public init(palette: Binding<YuletidePillarPalette>) {
        _palette = palette
        _field = State(initialValue: YuletidePillars(palette: palette.wrappedValue))
    }

    public var body: some View {
        let reduce = style.reducesMotion(system: systemReduce)
        TimelineView(.animation(paused: reduce)) { timeline in
            Canvas { context, size in
                field.palette = palette
                field.reduceMotion = reduce
                let width = YuletidePillars.fieldWidth
                let originX = (size.width - width) / 2
                for i in 0..<Int(YuletideTuning.pillarCount) {
                    let x = originX + YuletidePillars.pillarOrigin(index: i)
                    let rect = CGRect(x: x, y: 8, width: YuletideTuning.pillarWidth, height: min(YuletideTuning.pillarHeight, size.height - 16))
                    var clip = context
                    clip.clip(to: Path(roundedRect: rect, cornerRadius: 18))
                    var py = 0.0
                    while py < rect.height {
                        var px = 0.0
                        while px < rect.width {
                            let color = field.color(x: YuletidePillars.pillarOrigin(index: i) + px, y: py)
                            clip.fill(
                                Path(CGRect(x: rect.minX + px, y: rect.minY + py, width: 4, height: 4)),
                                with: .color(yuletideColor(color))
                            )
                            px += 4
                        }
                        py += 4
                    }
                    context.stroke(Path(roundedRect: rect, cornerRadius: 18), with: .color(yuletideColor(style.palette.glow, opacity: 0.35)), lineWidth: 1)
                }
            }
            .onChange(of: timeline.date) { _, now in
                if let lastDate { field.step(now.timeIntervalSince(lastDate)) }
                lastDate = now
            }
        }
        .frame(height: 236)
        .gesture(
            DragGesture()
                .onChanged { value in
                    field.drag(x: value.location.x)
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Yule liquid pillars")
        .accessibilityValue(palette.name)
        .accessibilityAdjustableAction { direction in
            let all = YuletidePillarPalette.allCases
            guard let index = all.firstIndex(of: palette) else { return }
            switch direction {
            case .increment: palette = all[min(index + 1, all.count - 1)]
            case .decrement: palette = all[max(index - 1, 0)]
            default: break
            }
        }
    }
}

// MARK: - Settings

public struct YuletideSettingsPanel: View {
    @Binding private var style: YuletideStyle
    private let onSnowBurst: (() -> Void)?

    public init(style: Binding<YuletideStyle>, onSnowBurst: (() -> Void)? = nil) {
        _style = style
        self.onSnowBurst = onSnowBurst
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Yuletide settings")
                .font(.system(.title3, design: .serif).weight(.semibold))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(YuletidePalette.allCases, id: \.self) { palette in
                        Button(palette.name) { style.palette = palette }
                            .buttonStyle(.bordered)
                            .tint(style.palette == palette ? yuletideColor(palette.accent) : .secondary)
                            .accessibilityAddTraits(style.palette == palette ? .isSelected : [])
                    }
                }
            }
            slider("Snow", value: $style.snowDensity, range: 0...1)
            slider("Wind", value: $style.wind, range: -1...1)
            slider("Flake size", value: $style.flakeSize, range: 0.4...2.2)
            slider("Twinkle", value: $style.twinkleSpeed, range: 0.15...3)
            slider("Bloom", value: $style.bloomStrength, range: 0...1)
            slider("Glass shine", value: $style.glassShine, range: 0...1)
            slider("Confetti", value: $style.confettiAmount, range: 0...2)
            Picker("Twinkle pattern", selection: $style.twinklePattern) {
                ForEach(YuletideTwinklePattern.allCases, id: \.self) { pattern in
                    Text(pattern.name).tag(pattern)
                }
            }
            Toggle("Haptics", isOn: $style.hapticsEnabled)
            Picker("Reduce Motion", selection: $style.reduceMotionBehavior) {
                Text("Follow system").tag(YuletideReduceMotionBehavior.followSystem)
                Text("Always reduce").tag(YuletideReduceMotionBehavior.forceOn)
                Text("Never reduce").tag(YuletideReduceMotionBehavior.forceOff)
            }
            HStack {
                Button("Let it snow") { onSnowBurst?() }
                    .buttonStyle(.borderedProminent)
                    .tint(yuletideColor(YuletideTuning.evergreen))
                Button("Randomize") { style = .randomized(seed: UInt64.random(in: 1...UInt64.max)) }
                Button("Reset") { style = .default }
            }
        }
        .padding()
        .onChange(of: style) { _, newValue in
            style = newValue.clamped()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Yuletide settings")
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption)
            Slider(value: value, in: range)
                .accessibilityLabel(title)
        }
    }
}

// MARK: - Showcase

public struct YuletideKitShowcase: View {
    @State private var style = YuletideStyle.default
    @State private var ornamentOn = true
    @State private var rating = 4
    @State private var candy = 0.62
    @State private var pillarPalette = YuletidePillarPalette.cranberryGold
    @State private var burst = 0
    private let now: Date

    public init(now: Date = Date()) {
        self.now = now
    }

    public var body: some View {
        ZStack {
            yuletideColor(style.palette.night).ignoresSafeArea()
            SnowfallLayer()
                .id(burst)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    ChristmasCountdown(now: now)
                    caption("01  Snow Globe")
                    SnowGlobeCard()
                        .frame(maxWidth: .infinity)
                    caption("02  String Lights")
                    StringLightsBorder {
                        Text("Warm the room")
                            .font(.system(.title3, design: .serif))
                            .foregroundStyle(yuletideColor(style.palette.glow))
                            .frame(maxWidth: .infinity, minHeight: 80)
                    }
                    caption("03  Ornament")
                    OrnamentToggle(isOn: $ornamentOn)
                        .frame(maxWidth: .infinity)
                    caption("04  Gift Unwrap")
                    GiftUnwrap()
                        .frame(maxWidth: .infinity)
                    caption("05  Advent Calendar")
                    AdventCalendar(now: now)
                    caption("06  Candy Cane")
                    CandyCaneProgress(progress: candy)
                    caption("07  Tree Stars")
                    TreeStarRating(rating: $rating)
                    caption("08  Countdown")
                    ChristmasCountdown(now: now)
                    caption("09  Yule Pillars")
                    YuleLiquidPillars(palette: $pillarPalette)
                    YuletideSettingsPanel(style: $style) {
                        burst += 1
                    }
                }
                .padding(20)
            }
        }
        .yuletideStyle(style)
        .preferredColorScheme(.dark)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(.caption, design: .serif).weight(.semibold))
            .foregroundStyle(yuletideColor(YuletideTuning.iceBlue))
            .accessibilityAddTraits(.isHeader)
    }
}

public struct YuletideKitDemo: View {
    public init() {}
    public var body: some View {
        YuletideKitShowcase()
    }
}

private struct YuletideHaptic: ViewModifier {
    var enabled: Bool
    var tick: Int

    func body(content: Content) -> some View {
        if enabled {
            content.sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: tick)
        } else {
            content
        }
    }
}

#Preview("Yuletide kit") {
    YuletideKitDemo()
}
#endif
