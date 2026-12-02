import SwiftUI
import UIKit

/// motion-primitives.com `animated-number` — native CPU port (MIT).
/// The source feeds a Motion spring through `Math.round(current).toLocaleString()`.
/// Registry demos preserved here: 0→2,082 / 2s, in-view 0→10,000 / 10s,
/// and a ±100 counter / 1s. All use bounce 0 and tabular monospaced figures.
private enum ANHue: String, CaseIterable, Identifiable {
    case ink, ember, ice
    var id: String { rawValue }
    var label: String { rawValue.uppercased() }
    var paneUI: UIColor { switch self { case .ink: .init(white: 0.035, alpha: 1); case .ember: .init(red: 0.085, green: 0.045, blue: 0.025, alpha: 1); case .ice: .init(red: 0.025, green: 0.04, blue: 0.075, alpha: 1) } }
    var pane: Color { Color(paneUI) }
    var card: UIColor { switch self { case .ink: .init(white: 0.095, alpha: 1); case .ember: .init(red: 0.145, green: 0.075, blue: 0.04, alpha: 1); case .ice: .init(red: 0.055, green: 0.08, blue: 0.135, alpha: 1) } }
    var accent: UIColor { switch self { case .ink: .init(white: 0.96, alpha: 1); case .ember: .init(red: 1, green: 0.73, blue: 0.42, alpha: 1); case .ice: .init(red: 0.67, green: 0.8, blue: 1, alpha: 1) } }
    var chrome: Color { Color(accent) }
}

private enum ANDump {
    static let enabled = ProcessInfo.processInfo.arguments.contains("-dumpProof")
    static let size = CGSize(width: 390, height: 704)
    static var count = 0
    @discardableResult static func write(_ image: CGImage?) -> Bool {
        guard enabled, let image, count < 2 else { return enabled && count >= 2 }
        count += 1
        let name = count == 1 ? "number-f1.png" : "number-f2.png"
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        try? UIImage(cgImage: image).pngData()?.write(to: url)
        return count >= 2
    }
}

/// Duration spring with bounce=0: critically damped response, normalized so
/// the duration endpoint is exactly the target. Motion's duration spring has
/// the same monotone, zero-overshoot shape; k=8 reaches 99.7% before snap.
private func durationSpring(_ elapsed: Double, duration: Double) -> Double {
    guard elapsed > 0 else { return 0 }
    if elapsed >= duration { return 1 }
    let u = elapsed / duration, x = 8 * u
    let y = 1 - (1 + x) * exp(-x)
    let end = 1 - 9 * exp(-8.0)
    return min(1, max(0, y / end))
}

private func animatedValue(from: Int, to: Int, elapsed: Double, duration: Double) -> Int {
    Int((Double(from) + Double(to - from) * durationSpring(elapsed, duration: duration)).rounded())
}

private let numberFormatter: NumberFormatter = {
    let f = NumberFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.numberStyle = .decimal; f.maximumFractionDigits = 0; return f
}()
private func numberText(_ n: Int) -> String { numberFormatter.string(from: NSNumber(value: n)) ?? "\(n)" }

private func drawRounded(_ rect: CGRect, radius: CGFloat, color: UIColor) {
    color.setFill(); UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
}

private func drawCentered(_ text: String, y: CGFloat, width: CGFloat, font: UIFont, color: UIColor) {
    let s = text as NSString, attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    let z = s.size(withAttributes: attrs)
    s.draw(at: CGPoint(x: (width-z.width)/2, y: y), withAttributes: attrs)
}

private func drawLabel(_ text: String, card: CGRect, color: UIColor) {
    let f = UIFont.monospacedSystemFont(ofSize: 10, weight: .semibold), s = text as NSString
    s.draw(at: CGPoint(x: card.minX + 16, y: card.minY + 15), withAttributes: [.font:f,.foregroundColor:color.withAlphaComponent(0.55),.kern:1.2])
}

private func drawStar(center: CGPoint, radius: CGFloat, color: UIColor) {
    let p=UIBezierPath()
    for i in 0..<10 { let a = -CGFloat.pi/2 + CGFloat(i)*CGFloat.pi/5, r = i.isMultiple(of:2) ? radius : radius*0.43, q=CGPoint(x:center.x+cos(a)*r,y:center.y+sin(a)*r); i==0 ? p.move(to:q):p.addLine(to:q) }
    p.close(); color.setStroke(); p.lineWidth=1.3; p.stroke()
}

private func drawControl(center: CGPoint, plus: Bool, color: UIColor) {
    let p=UIBezierPath(); p.move(to:.init(x:center.x-8,y:center.y)); p.addLine(to:.init(x:center.x+8,y:center.y)); if plus { p.move(to:.init(x:center.x,y:center.y-8));p.addLine(to:.init(x:center.x,y:center.y+8)) }; color.setStroke(); p.lineWidth=1.5; p.stroke()
}

private func rasterAN(size: CGSize, hue: ANHue, time: Double, counterTarget: Int = 1100) -> CGImage? {
    guard size.width > 8, size.height > 8 else { return nil }
    let f=UIGraphicsImageRendererFormat.default(); f.scale=1; f.opaque=true
    return UIGraphicsImageRenderer(size:size,format:f).image { out in
        hue.paneUI.setFill(); out.fill(CGRect(origin:.zero,size:size))
        let scale=min(1,size.width/390,size.height/704), cardW=310*scale, cardH=145*scale, x=(size.width-cardW)/2
        let cards=[CGRect(x:x,y:size.height*0.09,width:cardW,height:cardH),CGRect(x:x,y:size.height*0.385,width:cardW,height:cardH),CGRect(x:x,y:size.height*0.68,width:cardW,height:cardH)]
        let numFont=UIFont.monospacedDigitSystemFont(ofSize:24*scale,weight:.light)
        let muted=UIColor(white:0.55,alpha:1)
        for c in cards { drawRounded(c,radius:12*scale,color:hue.card); UIColor(white:0.35,alpha:0.42).setStroke(); let p=UIBezierPath(roundedRect:c,cornerRadius:12*scale);p.lineWidth=1;p.stroke() }
        drawLabel("BASIC · 2 SEC",card:cards[0],color:hue.accent)
        let basic=animatedValue(from:0,to:2082,elapsed:time,duration:2)
        let bText=numberText(basic), bAttrs:[NSAttributedString.Key:Any]=[.font:numFont,.foregroundColor:hue.accent]
        let bSize=(bText as NSString).size(withAttributes:bAttrs), rowY=cards[0].midY-8*scale
        drawStar(center:.init(x:cards[0].midX-bSize.width/2-22*scale,y:rowY+10*scale),radius:7*scale,color:hue.accent)
        (bText as NSString).draw(at:.init(x:cards[0].midX-bSize.width/2+5*scale,y:rowY-3*scale),withAttributes:bAttrs)
        drawLabel("IN VIEW · 10 SEC",card:cards[1],color:hue.accent)
        let inView=animatedValue(from:0,to:10000,elapsed:time,duration:10)
        drawCentered(numberText(inView),y:cards[1].midY-14*scale,width:size.width,font:numFont,color:hue.accent)
        ("starts once visible" as NSString).draw(at:.init(x:cards[1].midX-49*scale,y:cards[1].midY+22*scale),withAttributes:[.font:UIFont.systemFont(ofSize:11*scale),.foregroundColor:muted])
        drawLabel("COUNTER · 1 SEC",card:cards[2],color:hue.accent)
        let local=time.truncatingRemainder(dividingBy:1.6), from=local<0.8 ? 1000 : counterTarget, to=local<0.8 ? counterTarget : 1000, e=local<0.8 ? local : local-0.8
        let counter=animatedValue(from:from,to:to,elapsed:e,duration:1)
        drawCentered(numberText(counter),y:cards[2].midY-14*scale,width:size.width,font:numFont,color:hue.accent)
        drawControl(center:.init(x:cards[2].midX-82*scale,y:cards[2].midY),plus:false,color:hue.accent)
        drawControl(center:.init(x:cards[2].midX+82*scale,y:cards[2].midY),plus:true,color:hue.accent)
    }.cgImage
}

struct AnimatedNumberTabView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hue:ANHue={let a=ProcessInfo.processInfo.arguments;guard let i=a.firstIndex(of:"-startVariant"),i+1<a.count else{return .ink};return ANHue(rawValue:a[i+1]) ?? .ink}()
    @State private var image:CGImage?; @State private var proof:CGImage?; @State private var clock:Double=0; @State private var stamp:Date?; @State private var done=false; @State private var counterTarget=1100
    var body:some View {
        ZStack { hue.pane.ignoresSafeArea(); VStack(spacing:0) {
            HStack { Text("ANIMATED NUMBER").font(.system(.caption,design:.monospaced)).tracking(1.4).foregroundStyle(hue.chrome); Spacer(); Text("motion-primitives").font(.system(.caption2,design:.monospaced).bold()).padding(.horizontal,10).padding(.vertical,5).background(Color.accent,in:RoundedRectangle(cornerRadius:8)).foregroundStyle(.white) }.padding(.horizontal,18).padding(.top,10).padding(.bottom,8)
            stage
            HStack(spacing:8) { ForEach(ANHue.allCases) { m in Button { hue=m } label:{ Text(m.label).font(.system(.caption2,design:.monospaced).bold()).padding(.horizontal,12).padding(.vertical,6).background(hue==m ? Color.accent:Color.white.opacity(0.08),in:Capsule()).foregroundStyle(.white.opacity(hue==m ? 1:0.7)) }.buttonStyle(.plain) } }.padding(.vertical,8)
            Text("Math.round · locale grouping · bounce 0 duration spring").font(.system(.caption2,design:.monospaced)).foregroundStyle(Color(white:0.48)).padding(.bottom,12)
        } }
        .task(id:hue) { guard ANDump.enabled,!done else{return};if let a=rasterAN(size:ANDump.size,hue:hue,time:0.32){proof=a;_=ANDump.write(a)};try? await Task.sleep(nanoseconds:300_000_000);if let b=rasterAN(size:ANDump.size,hue:hue,time:1.12){proof=b;if ANDump.write(b){done=true}} }
    }
    private var stage: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1 : 1.0 / 24, paused: done)) { tick in
            GeometryReader { geometry in
                ZStack {
                    hue.pane
                    if let proof, ANDump.enabled {
                        Image(decorative: proof, scale: 1).resizable().scaledToFill().clipped()
                    } else if let image {
                        Image(decorative: image, scale: 1).resizable().scaledToFill().clipped()
                    }
                    counterControls(in: geometry.size)
                }
                .onAppear { image = rasterAN(size: geometry.size, hue: hue, time: 0, counterTarget: counterTarget) }
                .onChange(of: hue) { _, _ in
                    clock = 0
                    image = rasterAN(size: geometry.size, hue: hue, time: 0, counterTarget: counterTarget)
                }
                .onChange(of: tick.date) { _, now in step(now, size: geometry.size) }
            }
        }
    }

    private func counterControls(in size: CGSize) -> some View {
        let scale = min(1, size.width / 390, size.height / 704)
        let centerY = size.height * 0.68 + 72.5 * scale
        return ZStack {
            counterButton(label: "Decrease counter", target: 900)
                .position(x: size.width / 2 - 82 * scale, y: centerY)
            counterButton(label: "Increase counter", target: 1100)
                .position(x: size.width / 2 + 82 * scale, y: centerY)
        }
    }

    private func counterButton(label: String, target: Int) -> some View {
        Button {
            counterTarget = target
            clock = 0
        } label: {
            Color.clear.frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue("Target \(counterTarget.formatted())")
        .accessibilityHint("Animates the counter to \(target.formatted())")
        .disabled(counterTarget == target)
    }
    private func step(_ now:Date,size:CGSize){if reduceMotion||ANDump.enabled||done{stamp=now;return};let last=stamp ?? now;stamp=now;var dt=now.timeIntervalSince(last);if dt<=0||dt>0.25{dt=1.0/24};clock+=dt;image=rasterAN(size:size,hue:hue,time:clock,counterTarget:counterTarget)}
}
#Preview("AnimatedNumber") { AnimatedNumberTabView() }
