//
//  MotionType.swift
//  MotionKit
//
//  Text reveal, shimmer, scramble, morph and rolling numbers.
//  Reduce Motion keeps the final string. VoiceOver reads that string once.
//

#if canImport(SwiftUI)
import SwiftUI
import MotionKitCore

/// Per-character or per-word reveal. `trigger` replays the stagger.
public struct TextEffect: View {
    private let text: String
    private let unit: MotionTextUnit
    private let preset: MotionRevealPreset
    private let trigger: Int
    private let accessibilityLabelText: String

    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ text: String,
        unit: MotionTextUnit = .character,
        preset: MotionRevealPreset = .fadeInBlur,
        trigger: Int = 0,
        accessibilityLabel: String? = nil
    ) {
        self.text = text
        self.unit = unit
        self.preset = preset
        self.trigger = trigger
        self.accessibilityLabelText = accessibilityLabel ?? text
    }

    public var body: some View {
        Group {
            if reduceMotion {
                Text(text)
            } else if #available(iOS 17, macOS 14, *) {
                staggered
            } else {
                Text(text)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
    }

    @available(iOS 17, macOS 14, *)
    private var staggered: some View {
        let segments = MotionText.segments(text, unit: unit)
        HStack(spacing: unit == .word ? 8 : 0) {
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                PhaseAnimator([1.0, 0.0, 1.0], trigger: trigger) { phase in
                    glyph(segment, progress: phase)
                } animation: { phase in
                    .spring(
                        response: settings.response / settings.resolvedSpeed,
                        dampingFraction: settings.damping
                    )
                    .delay(phase < 1 ? 0 : Double(index) * settings.resolvedStagger / settings.resolvedSpeed)
                }
            }
        }
    }

    private func glyph(_ segment: String, progress: Double) -> some View {
        let pose = MotionReveal.pose(preset, progress: progress)
        Text(segment)
            .opacity(pose.opacity)
            .blur(radius: pose.blur)
            .offset(y: pose.offsetY)
            .scaleEffect(pose.scale)
    }
}

/// A highlight that sweeps across the text. Decorative motion; the words are the label.
public struct TextShimmer: View {
    private let text: String
    private let speed: Double
    private let spread: Double
    private let highlight: Color?
    private let base: Color?
    private let trigger: Int
    private let accessibilityLabelText: String

    @State private var origin = Date()
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ text: String,
        speed: Double = MotionKitTuning.shimmerSpeed,
        spread: Double = MotionKitTuning.shimmerSpread,
        highlight: Color? = nil,
        base: Color? = nil,
        trigger: Int = 0,
        accessibilityLabel: String? = nil
    ) {
        self.text = text
        self.speed = speed
        self.spread = spread
        self.highlight = highlight
        self.base = base
        self.trigger = trigger
        self.accessibilityLabelText = accessibilityLabel ?? text
    }

    public var body: some View {
        Group {
            if reduceMotion {
                Text(text).foregroundStyle(baseColor)
            } else if #available(iOS 17, macOS 14, *) {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: false)) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(origin) * settings.resolvedSpeed
                    sweeping(phase: MotionShimmer.phase(time: elapsed + Double(trigger), speed: speed))
                }
            } else {
                Text(text).foregroundStyle(baseColor)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .onChange(of: trigger) { _, _ in origin = Date() }
    }

    private var baseColor: Color {
        if let base { return base }
        return MotionPaint.color(MotionPaint.palette(for: settings).ink)
    }

    private var highlightColor: Color {
        if let highlight { return highlight }
        return MotionPaint.color(MotionPaint.palette(for: settings).accent)
    }

    private func sweeping(phase: Double) -> some View {
        let lead = motionClamp(phase - spread / 2, 0, 1)
        let mid = motionClamp(phase, 0, 1)
        let tail = motionClamp(phase + spread / 2, 0, 1)
        Text(text)
            .foregroundStyle(
                LinearGradient(
                    stops: [
                        .init(color: baseColor, location: 0),
                        .init(color: baseColor, location: lead),
                        .init(color: highlightColor, location: mid),
                        .init(color: baseColor, location: tail),
                        .init(color: baseColor, location: 1),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
    }
}

/// Characters scramble, then resolve to `text`. A seed replays the same sequence.
public struct TextScramble: View {
    private let text: String
    private let seed: UInt64
    private let steps: Int
    private let trigger: Int

    @State private var origin = Date()
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        text: String,
        seed: UInt64 = MotionKitTuning.scrambleSeed,
        steps: Int = MotionKitTuning.scrambleSteps,
        trigger: Int = 0
    ) {
        self.text = text
        self.seed = seed
        self.steps = steps
        self.trigger = trigger
    }

    public var body: some View {
        Group {
            if reduceMotion {
                Text(text)
            } else if #available(iOS 17, macOS 14, *) {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: false)) { timeline in
                    Text(frame(at: timeline.date))
                }
            } else {
                Text(text)
            }
        }
        .font(.system(size: 28, weight: .medium, design: .monospaced))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .onChange(of: trigger) { _, _ in origin = Date() }
    }

    private func frame(at date: Date) -> String {
        let elapsed = date.timeIntervalSince(origin) * settings.resolvedSpeed
        let step = min(steps, Int(elapsed / 0.07))
        return MotionScramble.frame(target: text, step: step, steps: steps, seed: seed &+ UInt64(trigger))
    }
}

/// Shared letters glide. New letters enter and missing letters leave.
public struct TextMorph: View {
    private let from: String
    private let to: String
    private let trigger: Int

    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(from: String, to: String, trigger: Int = 0) {
        self.from = from
        self.to = to
        self.trigger = trigger
    }

    public var body: some View {
        Group {
            if reduceMotion {
                Text(to)
            } else if #available(iOS 17, macOS 14, *) {
                PhaseAnimator([0.0, 1.0], trigger: trigger) { phase in
                    layout(progress: phase)
                } animation: { _ in
                    .spring(response: settings.response / settings.resolvedSpeed, dampingFraction: settings.damping)
                }
            } else {
                Text(to)
            }
        }
        .font(.system(size: 28, weight: .medium, design: .monospaced))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(to)
    }

    private func layout(progress: Double) -> some View {
        let spans = MotionMorph.diff(from: from, to: to)
        let advance = 18.0
        ZStack(alignment: .topLeading) {
            ForEach(Array(spans.enumerated()), id: \.offset) { _, span in
                let fromX = Double(span.source < 0 ? span.destination : span.source) * advance
                let toX = Double(span.destination < 0 ? span.source : span.destination) * advance
                let x = fromX + (toX - fromX) * progress
                Text(span.glyph)
                    .opacity(opacity(span, progress: progress))
                    .blur(radius: span.kind == .persist ? 0 : (1 - opacity(span, progress: progress)) * 8)
                    .offset(x: x)
            }
        }
        .frame(width: advance * Double(max(MotionText.graphemes(from).count, MotionText.graphemes(to).count)), height: 36, alignment: .leading)
    }

    private func opacity(_ span: MorphSpan, progress: Double) -> Double {
        switch span.kind {
        case .persist: 1
        case .enter: progress
        case .exit: 1 - progress
        }
    }
}

/// Digits roll vertically when `value` changes. `SlidingNumber` is the same view.
public struct AnimatedNumber: View {
    public typealias Format = MotionNumberFormat

    private let value: Double
    private let style: MotionNumberFormat
    private let fractionDigits: Int

    @State private var origin: Double
    @State private var token = 0
    @Environment(\.motionKitStyle) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(value: Double, format: MotionNumberFormat = .decimal, fractionDigits: Int = 0) {
        self.value = value
        self.style = format
        self.fractionDigits = fractionDigits
        _origin = State(initialValue: value)
    }

    public var body: some View {
        Group {
            if reduceMotion {
                Text(spoken)
                    .font(digitFont)
                    .id(spoken)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.25), value: spoken)
            } else if #available(iOS 17, macOS 14, *) {
                rolling
            } else {
                Text(spoken).font(digitFont)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .onChange(of: value) { old, _ in
            origin = old
            token += 1
        }
    }

    private var spoken: String {
        MotionNumber.format(value, style: style, fractionDigits: fractionDigits)
    }

    private var digitFont: Font {
        .system(size: 28, weight: .medium).monospacedDigit()
    }

    private var plan: DigitRollPlan {
        MotionNumber.plan(from: origin, to: value, style: style, fractionDigits: fractionDigits)
    }

    @available(iOS 17, macOS 14, *)
    private var rolling: some View {
        KeyframeAnimator(initialValue: 1.0, trigger: token) { progress in
            row(progress: progress)
        } keyframes: { _ in
            CubicKeyframe(0, duration: 0.01)
            SpringKeyframe(1, duration: max(settings.response / settings.resolvedSpeed, 0.2), spring: .smooth)
        }
    }

    private func row(progress: Double) -> some View {
        HStack(alignment: .center, spacing: 0) {
            ForEach(Array(plan.columns.enumerated()), id: \.offset) { _, column in
                columnView(column, progress: progress)
            }
        }
        .font(digitFont)
        .foregroundStyle(MotionPaint.color(MotionPaint.palette(for: settings).ink))
    }

    /// One column. Digits roll inside a fixed line-height mask with a little
    /// padding so the glyph is not sliced. Prefix and suffix sit on that same line.
    private func columnView(_ column: DigitColumn, progress: Double) -> some View {
        let line: CGFloat = 40
        let width = columnWidth(column)
        return ZStack(alignment: .top) {
            if column.rolls {
                VStack(spacing: 0) {
                    glyph(column.from, line: line, width: width)
                    glyph(column.to, line: line, width: width)
                }
                .offset(y: -CGFloat(progress) * line)
            } else {
                glyph(progress < 0.5 ? column.from : column.to, line: line, width: width)
            }
        }
        .frame(width: width, height: line, alignment: .top)
        .clipped()
    }

    private func glyph(_ text: String, line: CGFloat, width: CGFloat) -> some View {
        Text(text == " " ? " " : text)
            .font(digitFont)
            .monospacedDigit()
            .lineLimit(1)
            .frame(width: width, height: line, alignment: .center)
    }

    private func columnWidth(_ column: DigitColumn) -> CGFloat {
        if column.rolls { return 20 }
        let mark = column.to == " " ? column.from : column.to
        if mark == "," { return 8 }
        if mark == "$" || mark == "%" || mark == "-" { return 16 }
        return 12
    }
}

/// Same rolling number as `AnimatedNumber`.
public typealias SlidingNumber = AnimatedNumber
#endif
