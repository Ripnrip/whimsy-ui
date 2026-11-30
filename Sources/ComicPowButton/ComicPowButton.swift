//
//  ComicPowButton.swift
//  ComicPowButton
//
//  A chunky comic button. Press and it squashes. Release and the spring
//  overshoots, a starburst pops behind it, ink dots fall, a puff drifts off,
//  and a word lands. Reduce Motion keeps the button still and crossfades the
//  burst and the word. The spring and the cast live in ComicPowCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import ComicPowCore
#if canImport(AVFoundation)
import AVFoundation
#endif

/// A comic-book button that punches back.
///
/// ```swift
/// ComicPowButton("PUNCH!") { session.note() }
/// ComicPowButton("PUNCH!", words: ["POW!", "BAM!", "ZAP!"], soundEnabled: false) { }
/// ```
///
/// VoiceOver reads the title and runs `action`. The comic word is decorative.
public struct ComicPowButton: View {
    private let title: String
    private let words: [String]
    private let soundEnabled: Bool
    private let action: () -> Void

    @State private var model: ComicPowModel
    @State private var fingerDown = false
    @State private var lastDate: Date?
    @State private var pops = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ title: String,
        words: [String] = ["POW!", "BAM!", "ZAP!"],
        soundEnabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.words = words
        self.soundEnabled = soundEnabled
        self.action = action
        _model = State(initialValue: ComicPowModel(title: title, words: words))
    }

    public var body: some View {
        TimelineView(.animation(paused: !model.needsClock)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - ComicPowTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - ComicPowTuning.sceneHeight * scale) / 2
                panel
                    .frame(width: ComicPowTuning.sceneWidth, height: ComicPowTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .background(rgb(ComicPowTuning.backgroundBottom))
        .modifier(ComicPowHaptics(pops: pops))
        .onAppear {
            model.setReduceMotion(reduceMotion)
            model.setTitle(title)
            model.setWords(words)
        }
        .onChange(of: reduceMotion) { _, on in model.setReduceMotion(on) }
        .onChange(of: title) { _, newTitle in model.setTitle(newTitle) }
        .onChange(of: words) { _, newWords in model.setWords(newWords) }
        .onChange(of: fingerDown) { _, down in
            if down { model.press() } else { model.lift() }
        }
    }

    private var panel: some View {
        let center = ComicPowTuning.buttonCenter
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                drawPaper(&context)
                drawBehind(&context)
            }
            .frame(width: ComicPowTuning.sceneWidth, height: ComicPowTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            Button(action: punch) {
                buttonFace
                    .accessibilityHidden(true)
            }
            .buttonStyle(ComicPowPressStyle(pressed: $fingerDown))
            .frame(width: ComicPowTuning.buttonWidth, height: ComicPowTuning.buttonHeight)
            .scaleEffect(x: model.scaleX, y: model.scaleY)
            .position(x: center.x + model.shake.x, y: center.y + model.shake.y)

            Canvas { context, _ in
                drawInFront(&context)
            }
            .frame(width: ComicPowTuning.sceneWidth, height: ComicPowTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .frame(width: ComicPowTuning.sceneWidth, height: ComicPowTuning.sceneHeight, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityHint(ComicPowTuning.accessibilityHint)
        .accessibilityAction(.default) { punch() }
    }

    private var buttonFace: some View {
        let corner = ComicPowTuning.corner
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        return shape
            .fill(rgb(ComicPowTuning.buttonFill))
            .background(alignment: .topLeading) {
                shape
                    .fill(rgb(ComicPowTuning.ink))
                    .offset(x: ComicPowTuning.shadowOffset.x, y: ComicPowTuning.shadowOffset.y)
            }
            .overlay {
                if !metalEnabled {
                    Canvas { context, _ in
                        let origin = ComicPowTuning.buttonRect
                        for dot in ComicPowMath.halftoneDots() {
                            let rect = CGRect(
                                x: dot.x - origin.x - ComicPowTuning.halftoneDot,
                                y: dot.y - origin.y - ComicPowTuning.halftoneDot,
                                width: ComicPowTuning.halftoneDot * 2,
                                height: ComicPowTuning.halftoneDot * 2
                            )
                            context.fill(Path(ellipseIn: rect), with: .color(rgb(ComicPowTuning.halftoneInk)))
                        }
                    }
                    .clipShape(shape)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .overlay { shape.strokeBorder(rgb(ComicPowTuning.ink), lineWidth: ComicPowTuning.inkWidth) }
            .modifier(ComicPowHalftoneShader(enabled: metalEnabled))
            .overlay {
                Text(model.title)
                    .font(.system(size: ComicPowTuning.labelSize, weight: .black, design: .rounded))
                    .foregroundStyle(rgb(ComicPowTuning.ink))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 12)
            }
            .compositingGroup()
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func punch() {
        let events = model.punch()
        guard events.contains(.fired) else { return }
        pops += 1
        action()
        guard soundEnabled else { return }
        #if canImport(AVFoundation)
        ComicPowAudio.play()
        #endif
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let last = lastDate else { return }
        model.step(now.timeIntervalSince(last))
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / ComicPowTuning.sceneWidth, size.height / ComicPowTuning.sceneHeight)
    }

    private func drawPaper(_ context: inout GraphicsContext) {
        let width = ComicPowTuning.sceneWidth
        let height = ComicPowTuning.sceneHeight
        context.fill(
            Path(CGRect(x: 0, y: 0, width: width, height: height)),
            with: .linearGradient(
                Gradient(colors: [rgb(ComicPowTuning.backgroundTop), rgb(ComicPowTuning.backgroundBottom)]),
                startPoint: CGPoint(x: width / 2, y: 0),
                endPoint: CGPoint(x: width / 2, y: height)
            )
        )
        let mark = Text(ComicPowTuning.wordmark)
            .font(.system(size: 28, weight: .black, design: .rounded))
            .foregroundStyle(rgb(ComicPowTuning.wordmarkColor))
        context.draw(mark, at: CGPoint(x: width / 2, y: ComicPowTuning.wordmarkY))
        let caption = Text(ComicPowTuning.caption)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(rgb(ComicPowTuning.captionColor))
        context.draw(caption, at: CGPoint(x: width / 2, y: ComicPowTuning.captionY))
    }

    private func drawBehind(_ context: inout GraphicsContext) {
        if !model.smoke.isEmpty {
            for puff in model.smoke {
                var lobe = Path()
                lobe.addEllipse(in: CGRect(
                    x: puff.center.x - puff.radius,
                    y: puff.center.y - puff.radius,
                    width: puff.radius * 2,
                    height: puff.radius * 2
                ))
                context.stroke(lobe, with: .color(rgb(ComicPowTuning.smokeInk).opacity(puff.opacity)), lineWidth: 2)
                context.fill(lobe, with: .color(rgb(ComicPowTuning.smokeFill).opacity(0.85 * puff.opacity)))
            }
        }
        if let burst = model.burst {
            for ray in burst.rays {
                var line = Path()
                line.move(to: CGPoint(x: ray.start.x, y: ray.start.y))
                line.addLine(to: CGPoint(x: ray.end.x, y: ray.end.y))
                context.stroke(
                    line,
                    with: .color(rgb(ComicPowTuning.ink).opacity(burst.opacity)),
                    style: StrokeStyle(lineWidth: ray.width, lineCap: .round)
                )
            }
            if burst.vertices.count > 2 {
                var star = Path()
                star.move(to: CGPoint(x: burst.vertices[0].x, y: burst.vertices[0].y))
                for vertex in burst.vertices.dropFirst() {
                    star.addLine(to: CGPoint(x: vertex.x, y: vertex.y))
                }
                star.closeSubpath()
                context.fill(star, with: .color(rgb(ComicPowTuning.burstFill).opacity(burst.opacity)))
                context.stroke(star, with: .color(rgb(ComicPowTuning.ink).opacity(burst.opacity)), lineWidth: 4)
            }
        }
        for mote in model.debris {
            let rect = CGRect(
                x: mote.position.x - mote.radius,
                y: mote.position.y - mote.radius,
                width: mote.radius * 2,
                height: mote.radius * 2
            )
            context.fill(Path(ellipseIn: rect), with: .color(rgb(ComicPowTuning.ink).opacity(mote.opacity)))
        }
    }

    private func drawInFront(_ context: inout GraphicsContext) {
        if let word = model.word {
            drawWord(word, in: &context)
        }
    }

    private func drawWord(_ word: ComicWord, in context: inout GraphicsContext) {
        let font = Font.system(size: 64, weight: .black, design: .rounded).italic()
        let ink = Text(word.text).font(font).foregroundStyle(rgb(ComicPowTuning.wordInk))
        let fill = Text(word.text).font(font).foregroundStyle(rgb(ComicPowTuning.wordFill))
        context.drawLayer { layer in
            layer.translateBy(x: word.center.x, y: word.center.y)
            layer.rotate(by: .radians(word.rotation))
            layer.scaleBy(x: word.scale, y: word.scale)
            layer.opacity = word.opacity
            let radius = 3.5
            let offsets = [
                CGPoint(x: radius, y: 0), CGPoint(x: -radius, y: 0),
                CGPoint(x: 0, y: radius), CGPoint(x: 0, y: -radius),
                CGPoint(x: radius, y: radius), CGPoint(x: -radius, y: -radius),
                CGPoint(x: radius, y: -radius), CGPoint(x: -radius, y: radius),
            ]
            for offset in offsets {
                layer.draw(ink, at: offset)
            }
            layer.draw(fill, at: .zero)
        }
    }

    private func rgb(_ color: ComicRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// Reports the press so the core can squash, without drawing its own chrome.
private struct ComicPowPressStyle: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, down in
                pressed = down
            }
    }
}

/// One rigid impact for each punch. Older systems keep the button and skip the haptic.
private struct ComicPowHaptics: ViewModifier {
    var pops: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.sensoryFeedback(.impact, trigger: pops)
        } else {
            content
        }
    }
}

/// The stitchable halftone when it can load. Otherwise the face keeps the Canvas dots.
private struct ComicPowHalftoneShader: ViewModifier {
    var enabled: Bool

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
                ShaderLibrary.bundle(.module).comicPowHalftone(
                    .float(Float(ComicPowTuning.halftoneSpacing)),
                    .float(Float(ComicPowTuning.halftoneDot))
                )
            )
        } else {
            content
        }
    }
}

#if canImport(AVFoundation)
/// A short synthesized pop. No audio file. Played only when `soundEnabled` is true.
enum ComicPowAudio {
    private static let engine = AVAudioEngine()
    private static let player = AVAudioPlayerNode()
    private static var started = false

    static func play() {
        let rate = 44_100.0
        let count = AVAudioFrameCount(rate * 0.05)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let channels = buffer.floatChannelData else { return }
        buffer.frameLength = count
        let samples = channels[0]
        let frames = Int(count)
        for index in 0..<frames {
            let time = Double(index) / rate
            let body = sin(2 * Double.pi * 174 * time) * exp(-time * 86)
            let click = sin(2 * Double.pi * 680 * time) * exp(-time * 240)
            samples[index] = Float((0.7 * body + 0.3 * click) * 0.85)
        }
        if !started {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            started = (try? engine.start()) != nil
        }
        guard started else { return }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }
}
#endif

/// Gallery page. The button reads PUNCH! and cycles POW!, BAM!, ZAP!.
public struct ComicPowButtonDemo: View {
    public init() {}

    public var body: some View {
        ComicPowButton("PUNCH!") {}
    }
}

#Preview("Comic pow button") {
    ComicPowButtonDemo()
}
#endif
