//
//  GiftCoinCapsule.swift
//  GiftCoinCapsule
//
//  A glass capsule. Add drops a gold coin; it falls, bounces, spins and stacks.
//  Gift twists the end caps shut, then the capsule turns into a card with the
//  total, a recipient and an unlock date. Reduce Motion seats the coins and
//  crossfades the card. The motion lives in GiftCoinCapsuleCore.
//

#if canImport(SwiftUI)
import SwiftUI
@_exported import GiftCoinCapsuleCore

/// A glass capsule that fills with coins and seals into a gift card.
///
/// ```swift
/// GiftCoinCapsule(coins: $coins, unlockDate: date, onGift: { send(coins) })
/// ```
///
/// Add drops the next coin. Gift seals the capsule. VoiceOver reads the total
/// and the unlock date, and offers Add coin and Gift.
public struct GiftCoinCapsule: View {
    @Binding private var coins: [Coin]
    private let unlockDate: Date
    private let recipient: String
    private let seed: UInt64
    private let onGift: (() -> Void)?

    @State private var model: GiftCoinModel
    @State private var lastDate: Date?
    @State private var landTick = 0
    @State private var sealTick = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        coins: Binding<[Coin]>,
        unlockDate: Date,
        recipient: String = GiftCoinTuning.recipient,
        seed: UInt64 = GiftCoinTuning.defaultSeed,
        onGift: (() -> Void)? = nil
    ) {
        _coins = coins
        self.unlockDate = unlockDate
        self.recipient = recipient
        self.seed = seed
        self.onGift = onGift
        _model = State(initialValue: GiftCoinModel(
            coins: coins.wrappedValue,
            unlockDate: unlockDate,
            recipient: recipient,
            seed: seed
        ))
    }

    public var body: some View {
        let running = model.needsClock
        return TimelineView(.animation(paused: !running)) { timeline in
            GeometryReader { geo in
                let scale = fitScale(in: geo.size)
                let originX = (geo.size.width - GiftCoinTuning.sceneWidth * scale) / 2
                let originY = (geo.size.height - GiftCoinTuning.sceneHeight * scale) / 2
                scene
                    .frame(width: GiftCoinTuning.sceneWidth, height: GiftCoinTuning.sceneHeight, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: originX, y: originY)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .onChange(of: timeline.date) { _, now in advance(to: now) }
            }
        }
        .modifier(GiftCoinHaptics(lands: landTick, seals: sealTick))
        .onAppear {
            model.setUnlockDate(unlockDate)
            model.setRecipient(recipient)
            note(model.setReduceMotion(reduceMotion))
            note(model.setCoins(coins))
        }
        .onChange(of: reduceMotion) { _, on in note(model.setReduceMotion(on)) }
        .onChange(of: unlockDate) { _, date in model.setUnlockDate(date) }
        .onChange(of: recipient) { _, name in model.setRecipient(name) }
        .onChange(of: coins) { _, newValue in note(model.setCoins(newValue)) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityValue(model.accessibilityValue)
        .accessibilityHint(model.canAdd || model.canGift ? GiftCoinTuning.accessibilityHint : GiftCoinTuning.sealedHint)
        .modifier(GiftCoinActions(
            canAdd: model.canAdd,
            canGift: model.canGift,
            add: addCoin,
            gift: gift
        ))
    }

    private var scene: some View {
        let pose = model.pose
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                drawBackdrop(&context, pose: pose)
            }
            .frame(width: GiftCoinTuning.sceneWidth, height: GiftCoinTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            glass(pose)

            Canvas { context, _ in
                drawForeground(&context, pose: pose)
            }
            .frame(width: GiftCoinTuning.sceneWidth, height: GiftCoinTuning.sceneHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            controls
        }
        .frame(width: GiftCoinTuning.sceneWidth, height: GiftCoinTuning.sceneHeight, alignment: .topLeading)
    }

    private func glass(_ pose: GiftPose) -> some View {
        let fill = Double(model.settledCount) / Double(GiftCoinTuning.maxCoins)
        return RoundedRectangle(cornerRadius: pose.radius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        rgb(GiftCoinTuning.glassInner).opacity(0.72 * pose.capsuleOpacity),
                        rgb(GiftCoinTuning.glassOuter).opacity(0.38 * pose.capsuleOpacity),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay {
                if !metalEnabled && pose.capsuleOpacity > 0.04 {
                    CapsuleHighlight()
                        .opacity(pose.capsuleOpacity)
                }
            }
            .frame(width: pose.width, height: pose.height)
            .scaleEffect(x: pose.scaleX, y: 1, anchor: .center)
            .modifier(GiftCoinGlassShader(
                enabled: metalEnabled && pose.capsuleOpacity > 0.04,
                width: pose.width,
                height: pose.height,
                fill: fill,
                seal: min(max(pose.seal, 0), 1.4),
                sheen: 0.35 + 0.65 * pose.capsuleOpacity
            ))
            .position(x: pose.center.x, y: pose.center.y)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var controls: some View {
        ZStack(alignment: .topLeading) {
            pill(
                GiftCoinTuning.addButton,
                title: GiftCoinTuning.addLabel,
                filled: false,
                enabled: model.canAdd,
                action: addCoin
            )
            pill(
                GiftCoinTuning.giftButton,
                title: GiftCoinTuning.giftLabel,
                filled: true,
                enabled: model.canGift,
                action: gift
            )
        }
        .accessibilityHidden(true)
    }

    private func pill(_ rect: GiftRect, title: String, filled: Bool, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(rgb(filled ? GiftCoinTuning.buttonInk : GiftCoinTuning.ink))
                .frame(width: rect.width, height: rect.height)
                .background {
                    Capsule()
                        .fill(rgb(filled ? GiftCoinTuning.buttonGift : GiftCoinTuning.cream).opacity(enabled ? 1 : 0.45))
                        .overlay(Capsule().stroke(rgb(GiftCoinTuning.ink).opacity(filled ? 0 : 0.85), lineWidth: 1.5))
                }
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .position(x: rect.midX, y: rect.midY)
    }

    private var metalEnabled: Bool {
        if #available(iOS 17.0, macOS 14.0, *) { return true }
        return false
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 1 }
        return min(size.width / GiftCoinTuning.sceneWidth, size.height / GiftCoinTuning.sceneHeight)
    }

    private func advance(to now: Date) {
        defer { lastDate = now }
        guard let last = lastDate else { return }
        note(model.step(now.timeIntervalSince(last)))
    }

    private func addCoin() {
        guard model.canAdd else { return }
        coins.append(GiftCoinCatalog.coin(index: coins.count))
    }

    private func gift() {
        guard model.canGift else { return }
        note(model.gift())
        onGift?()
    }

    private func note(_ events: [GiftCoinEvent]) {
        var lands = 0
        var sealed = false
        for event in events {
            switch event {
            case .landed: lands += 1
            case .sealed: sealed = true
            case .gifted: break
            }
        }
        if lands > 0 { landTick += lands }
        if sealed { sealTick += 1 }
    }

    private func drawBackdrop(_ ctx: inout GraphicsContext, pose: GiftPose) {
        let width = GiftCoinTuning.sceneWidth
        let height = GiftCoinTuning.sceneHeight
        ctx.fill(
            Path(CGRect(x: 0, y: 0, width: width, height: height)),
            with: .linearGradient(
                Gradient(colors: [rgb(GiftCoinTuning.backgroundTop), rgb(GiftCoinTuning.backgroundBottom)]),
                startPoint: CGPoint(x: width / 2, y: 0),
                endPoint: CGPoint(x: width / 2, y: height)
            )
        )
        var shadow = Path()
        shadow.addEllipse(in: CGRect(x: pose.center.x - pose.width * 0.42, y: pose.center.y + pose.height * 0.46, width: pose.width * 0.84, height: 28))
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 16))
            layer.fill(shadow, with: .color(rgb(GiftCoinTuning.ink).opacity(0.16 * max(pose.capsuleOpacity, pose.cardOpacity * 0.7))))
        }
    }

    private func drawForeground(_ ctx: inout GraphicsContext, pose: GiftPose) {
        ctx.drawLayer { layer in
            layer.translateBy(x: pose.center.x, y: pose.center.y)
            layer.scaleBy(x: pose.scaleX, y: 1)
            layer.translateBy(x: -pose.center.x, y: -pose.center.y)
            if pose.capsuleOpacity > 0.02 {
                drawCoins(&layer, opacity: pose.capsuleOpacity)
                drawLid(&layer, pose: pose)
                drawSheen(&layer, pose: pose)
            }
            if pose.cardOpacity > 0.02 {
                drawCard(&layer, pose: pose)
                drawCardCopy(&layer, pose: pose)
            }
        }
        if pose.cardOpacity > 0.02 { drawConfetti(&ctx) }
        drawCaptions(&ctx, pose: pose)
    }

    /// A faint inner reflection and a bright rim, drawn over the coins so the stack reads as inside the glass.
    private func drawSheen(_ ctx: inout GraphicsContext, pose: GiftPose) {
        let rect = CGRect(x: pose.originX, y: pose.originY, width: pose.width, height: pose.height)
        let glass = Path(roundedRect: rect, cornerRadius: min(pose.radius, pose.width / 2))
        ctx.drawLayer { layer in
            layer.clip(to: glass)
            layer.opacity = pose.capsuleOpacity
            var kiss = Path()
            kiss.addEllipse(in: CGRect(x: pose.center.x - pose.width * 0.28, y: pose.originY + pose.height * 0.08, width: pose.width * 0.46, height: pose.height * 0.22))
            layer.fill(kiss, with: .color(.white.opacity(0.28)))
            var inner = Path()
            inner.addEllipse(in: CGRect(x: pose.center.x - pose.width * 0.08, y: pose.center.y + pose.height * 0.08, width: pose.width * 0.34, height: pose.height * 0.28))
            layer.fill(inner, with: .color(rgb(GiftCoinTuning.glassShade).opacity(0.10)))
        }
        ctx.stroke(glass, with: .color(rgb(GiftCoinTuning.glassEdge).opacity(0.85 * pose.capsuleOpacity)), lineWidth: 2)
        ctx.stroke(glass, with: .color(rgb(GiftCoinTuning.glassShade).opacity(0.35 * pose.capsuleOpacity)), lineWidth: 1)
    }

    private func drawCoins(_ ctx: inout GraphicsContext, opacity: Double) {
        let radius = GiftCoinTuning.coinRadius
        for coin in model.draws {
            let foreshorten = max(0.2, coin.foreshorten)
            var disc = Path()
            disc.addEllipse(in: CGRect(
                x: coin.x - radius * foreshorten,
                y: coin.y - radius,
                width: radius * 2 * foreshorten,
                height: radius * 2
            ))
            ctx.drawLayer { layer in
                layer.opacity = opacity
                layer.translateBy(x: coin.x, y: coin.y)
                layer.rotate(by: .radians(coin.rotation))
                layer.translateBy(x: -coin.x, y: -coin.y)
                layer.fill(
                    disc,
                    with: .radialGradient(
                        Gradient(colors: [rgb(GiftCoinTuning.goldBright), rgb(GiftCoinTuning.gold), rgb(GiftCoinTuning.goldDeep)]),
                        center: CGPoint(x: coin.x - radius * 0.25, y: coin.y - radius * 0.3),
                        startRadius: 1,
                        endRadius: radius * 1.3
                    )
                )
                layer.stroke(disc, with: .color(rgb(GiftCoinTuning.goldDeep)), lineWidth: 2)
            }
        }
    }

    private func drawLid(_ ctx: inout GraphicsContext, pose: GiftPose) {
        guard pose.lidWidth > 1 else { return }
        let capH = GiftCoinTuning.capsuleWidth / 2
        let topY = GiftCoinTuning.capsuleY
        let bottomY = GiftCoinTuning.capsuleY + GiftCoinTuning.capsuleHeight - capH
        let x = GiftCoinTuning.capsuleCenter.x - pose.lidWidth / 2
        var top = Path()
        top.addEllipse(in: CGRect(x: x, y: topY, width: pose.lidWidth, height: capH))
        var bottom = Path()
        bottom.addEllipse(in: CGRect(x: x, y: bottomY, width: pose.lidWidth, height: capH))
        let color = rgb(GiftCoinTuning.glassEdge).opacity(0.55 * pose.capsuleOpacity)
        ctx.fill(top, with: .color(color))
        ctx.fill(bottom, with: .color(color))
        ctx.stroke(top, with: .color(rgb(GiftCoinTuning.glassShade).opacity(pose.capsuleOpacity)), lineWidth: 1.2)
        ctx.stroke(bottom, with: .color(rgb(GiftCoinTuning.glassShade).opacity(pose.capsuleOpacity)), lineWidth: 1.2)
    }

    private func drawCard(_ ctx: inout GraphicsContext, pose: GiftPose) {
        let rect = CGRect(x: pose.originX, y: pose.originY, width: pose.width, height: pose.height)
        let card = Path(roundedRect: rect, cornerRadius: pose.radius)
        ctx.drawLayer { layer in
            layer.opacity = pose.cardOpacity
            layer.fill(card, with: .color(rgb(GiftCoinTuning.card)))
            layer.stroke(card, with: .color(rgb(GiftCoinTuning.gold).opacity(0.85)), lineWidth: 1.5)
        }
    }

    private func drawConfetti(_ ctx: inout GraphicsContext) {
        let palette = [GiftCoinTuning.ribbonRed, GiftCoinTuning.gold, GiftCoinTuning.cream, GiftCoinTuning.navy]
        for bit in model.confetti {
            let index = min(max(Int(bit.hue), 0), palette.count - 1)
            var piece = Path()
            piece.addRect(CGRect(x: -bit.width / 2, y: -bit.height / 2, width: bit.width, height: bit.height))
            ctx.drawLayer { layer in
                layer.opacity = min(1, bit.life)
                layer.translateBy(x: bit.x, y: bit.y)
                layer.rotate(by: .radians(bit.rotation))
                let flutter = 1 + 0.15 * model.ribbon
                layer.scaleBy(x: flutter, y: flutter)
                layer.fill(piece, with: .color(rgb(palette[index])))
            }
        }
    }

    private func drawCardCopy(_ ctx: inout GraphicsContext, pose: GiftPose) {
        ctx.drawLayer { layer in
            layer.opacity = pose.cardOpacity
            layer.draw(
                Text(model.readout).font(.system(size: 48, weight: .medium, design: .serif)).foregroundStyle(rgb(GiftCoinTuning.cardInk)),
                at: CGPoint(x: pose.center.x, y: pose.center.y - 8)
            )
            layer.draw(
                Text(model.recipient).font(.system(size: 16, weight: .regular, design: .serif)).foregroundStyle(rgb(GiftCoinTuning.muted)),
                at: CGPoint(x: pose.center.x, y: pose.center.y + 28)
            )
            layer.draw(
                Text("\(GiftCoinTuning.unlockPrefix) \(model.unlockText)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(rgb(GiftCoinTuning.ribbonRed)),
                at: CGPoint(x: pose.center.x, y: pose.center.y + 52)
            )
        }
    }

    private func drawCaptions(_ ctx: inout GraphicsContext, pose: GiftPose) {
        ctx.draw(
            Text(GiftCoinTuning.wordmark).font(.system(size: 22, weight: .medium)).foregroundStyle(rgb(GiftCoinTuning.ink)),
            at: CGPoint(x: GiftCoinTuning.sceneWidth / 2, y: GiftCoinTuning.wordmarkY)
        )
        ctx.draw(
            Text(GiftCoinTuning.caption).font(.system(size: 12, weight: .semibold)).foregroundStyle(rgb(GiftCoinTuning.muted)),
            at: CGPoint(x: GiftCoinTuning.sceneWidth / 2, y: GiftCoinTuning.captionY)
        )
        ctx.drawLayer { layer in
            layer.opacity = 1 - pose.cardOpacity
            layer.draw(
                Text(model.readout).font(.system(size: 42, weight: .medium, design: .serif)).foregroundStyle(rgb(GiftCoinTuning.ink)),
                at: CGPoint(x: GiftCoinTuning.sceneWidth / 2, y: GiftCoinTuning.totalY)
            )
        }
    }

    private func rgb(_ color: GiftRGB) -> Color {
        Color(red: color.red, green: color.green, blue: color.blue)
    }
}

/// The specular ellipse used when the Metal glass cannot load.
private struct CapsuleHighlight: View {
    var body: some View {
        Ellipse()
            .fill(Color.white.opacity(0.45))
            .frame(width: 54, height: 28)
            .offset(x: -18, y: -62)
            .blur(radius: 0.4)
            .allowsHitTesting(false)
    }
}

/// A landing tick for each coin, and a firmer tick when the caps shut.
private struct GiftCoinHaptics: ViewModifier {
    var lands: Int
    var seals: Int

    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content
                .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.8), trigger: lands)
                .sensoryFeedback(.impact(weight: .medium, intensity: 1), trigger: seals)
        } else {
            content
        }
    }
}

/// Add coin and Gift, only while each one still does something.
private struct GiftCoinActions: ViewModifier {
    var canAdd: Bool
    var canGift: Bool
    var add: () -> Void
    var gift: () -> Void

    func body(content: Content) -> some View {
        if canAdd && canGift {
            content
                .accessibilityAction { add() }
                .accessibilityAction(named: Text(GiftCoinTuning.addCoinAction)) { add() }
                .accessibilityAction(named: Text(GiftCoinTuning.giftAction)) { gift() }
        } else if canAdd {
            content
                .accessibilityAction { add() }
                .accessibilityAction(named: Text(GiftCoinTuning.addCoinAction)) { add() }
        } else if canGift {
            content
                .accessibilityAction { gift() }
                .accessibilityAction(named: Text(GiftCoinTuning.giftAction)) { gift() }
        } else {
            content
        }
    }
}

/// The stitchable glass when it can load. Otherwise the capsule keeps the highlight.
private struct GiftCoinGlassShader: ViewModifier {
    var enabled: Bool
    var width: Double
    var height: Double
    var fill: Double
    var seal: Double
    var sheen: Double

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
                ShaderLibrary.bundle(.module).giftCoinGlass(
                    .float2(Float(width), Float(height)),
                    .float(Float(fill)),
                    .float(Float(seal)),
                    .float(Float(sheen))
                )
            )
        } else {
            content
        }
    }
}

/// Gallery page. The capsule starts empty. Add drops a coin. Gift seals it.
public struct GiftCoinCapsuleDemo: View {
    @State private var coins: [Coin] = []

    public init() {}

    public var body: some View {
        GiftCoinCapsule(coins: $coins, unlockDate: GiftCoinTuning.demoUnlockDate, onGift: nil)
    }
}

#Preview("Gift coin capsule") {
    GiftCoinCapsuleDemo()
}
#endif
