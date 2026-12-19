import Foundation

/// Eight-decimal trace shared with `webports/halokit-core.mjs`.
public enum HaloTrace {
    public static func fmt(_ x: Double) -> String {
        guard x.isFinite else { return "nan" }
        let negative = x < 0
        let rounded = (abs(x) * 100_000_000 + 0.5).rounded(.down)
        let whole = (rounded / 100_000_000).rounded(.down)
        var frac = (rounded - whole * 100_000_000).rounded(.toNearestOrAwayFromZero)
        var wholeOut = whole
        if frac >= 100_000_000 {
            frac -= 100_000_000
            wholeOut += 1
        }
        let digits = String(format: "%08d", Int(frac))
        return "\(negative ? "-" : "")\(Int(wholeOut)).\(digits)"
    }

    public static func text() -> String {
        var lines: [String] = ["v1"]
        let standard = HaloConfiguration.standard.clamped()
        lines.append("period \(fmt(HaloStroke.period(of: standard))) pulse \(fmt(standard.reducedMotionPeriod))")
        lines.append("sin \(fmt(HaloMath.sin(0))) \(fmt(HaloMath.sin(HaloMath.halfPi))) \(fmt(HaloMath.sin(HaloMath.pi)))")
        lines.append("atan \(fmt(HaloMath.atan(0))) \(fmt(HaloMath.atan(1))) \(fmt(HaloMath.atan2(-1, -1)))")
        for palette in [HaloPalette.spectrum, .aurora, .monoWhite, .ember] {
            for position in [0.0, 0.5, 1.0] {
                let color = HaloColor.sample(palette: palette, position: position, hueShift: 0.1, saturation: 1, custom: [])
                lines.append("swatch \(palette.rawValue) \(fmt(position)) \(rgb(color))")
            }
        }
        let shifted = HaloColor.sample(palette: .spectrum, position: 0, hueShift: 0.25, saturation: 0.5, custom: [])
        lines.append("shift \(rgb(shifted))")

        var wide = standard
        wide.lineWidth = 9
        wide.haloLength = -1
        wide.lightCount = 0
        wide.rotationSpeed = 8
        wide.bloomOpacity = 4
        wide.saturation = 3
        wide.customColors = Array(repeating: HaloRGB(r: 2, g: -1, b: .nan), count: 10)
        wide.palette = .custom
        let clamped = wide.clamped()
        lines.append("clamp \(fmt(clamped.lineWidth)) \(fmt(clamped.haloLength)) \(clamped.lightCount) \(fmt(clamped.rotationSpeed)) \(fmt(clamped.bloomOpacity)) \(fmt(clamped.saturation)) \(clamped.customColors.count)")

        let pose = HaloStroke.pose(configuration: standard, time: 0.3, width: 120, height: 48, requestedRadius: 16)
        lines.append(arcLine("orbit", pose))
        let later = HaloStroke.pose(configuration: standard, time: 0.3 + HaloStroke.period(of: standard), width: 120, height: 48, requestedRadius: 16)
        lines.append(arcLine("later", later))
        var reverse = standard
        reverse.direction = .counterClockwise
        reverse.hueShiftPerSecond = 0
        let back = HaloStroke.pose(configuration: reverse, time: 0.3, width: 120, height: 48, requestedRadius: 16)
        lines.append(arcLine("back", back))
        let still = HaloStroke.pose(configuration: standard, time: 0.4, width: 120, height: 48, active: false, reduceMotion: true, requestedRadius: 16)
        let stillLater = HaloStroke.pose(configuration: standard, time: 0.4 + standard.reducedMotionPeriod, width: 120, height: 48, active: false, reduceMotion: true, requestedRadius: 16)
        lines.append("still \(fmt(still.arcs[0].startAngle)) \(fmt(still.opacity)) \(fmt(stillLater.opacity))")

        let samples = HaloStroke.edgeSamples(width: 80, height: 36, radius: 12, count: 8)
        lines.append(samples.map { "\(fmt($0.x)) \(fmt($0.y)) \(fmt($0.angle))" }.joined(separator: " | "))

        let sharp = HaloStroke.corner(style: .sharp, width: 100, height: 40, requested: 16)
        let cap = HaloStroke.corner(style: .capsule, width: 100, height: 40, requested: 16)
        lines.append("corner \(fmt(sharp.radius)) \(fmt(cap.radius)) \(fmt(HaloStroke.perimeter(width: 100, height: 40, radius: 0))) \(fmt(HaloStroke.perimeter(width: 100, height: 40, radius: cap.radius)))")

        let timer0 = HaloTimerState(elapsed: 0)
        let timerMid = HaloTimerState(elapsed: 2.5)
        let timerDone = HaloTimerState(elapsed: 5)
        let timerHeld = HaloTimerState(elapsed: 6)
        lines.append("timer 0 \(timer0.label) \(timer0.completed ? 1 : 0) \(fmt(timer0.ringFraction))")
        lines.append("timer 2.5 \(timerMid.label) \(timerMid.displaySeconds) \(fmt(timerMid.remaining))")
        lines.append("timer 5 \(timerDone.label) \(timerDone.showsCheck ? 1 : 0) \(timerDone.spokenValue)")
        lines.append("timer 6 \(timerHeld.label) \(timerHeld.completed ? 1 : 0)")

        var stepper = HaloStepperState(value: 1, minimum: 1, maximum: 3)
        lines.append("step \(stepper.value) \(stepper.decrement() ? 1 : 0) \(stepper.value)")
        stepper = HaloStepperState(value: 3, minimum: 1, maximum: 3)
        lines.append("step \(stepper.value) \(stepper.increment() ? 1 : 0) \(stepper.value)")
        lines.append("flip \(fmt(HaloStepperMotion.pulse(age: 0))) \(fmt(HaloStepperMotion.pulse(age: HaloTuning.stepperFlip / 2))) \(fmt(HaloStepperMotion.pulse(age: 2)))")

        let rating = HaloRatingState(value: 3)
        lines.append("rate \(rating.spokenValue) \(rating.isFilled(2) ? 1 : 0) \(rating.isFilled(3) ? 1 : 0) \(fmt(rating.starHue(2)))")
        var cleared = rating
        cleared.select(0)
        lines.append("rate0 \(cleared.clamped)")

        var segment = HaloSegmentState(selection: 1)
        lines.append("seg \(segment.spokenValue) \(fmt(segment.center))")
        segment.select(9)
        lines.append("seg \(segment.clampedSelection) \(segment.title)")
        lines.append("slide \(fmt(HaloSegmentState.slideCenter(from: 0, to: 2, count: 3, t: 0))) \(fmt(HaloSegmentState.slideCenter(from: 0, to: 2, count: 3, t: 1)))")

        let upload = HaloUploadState(progress: 1.4)
        let uploadZero = HaloUploadState(progress: -0.2)
        lines.append("upload \(upload.percent) \(uploadZero.percent) \(HaloSliderState(value: 140).readout) \(HaloSliderState(value: -4).readout)")

        let card = HaloCardState(tiltX: 0.5, tiltY: 0, tiltReactive: true)
        let flat = HaloCardState(tiltX: 0.5, tiltY: 0, tiltReactive: false)
        lines.append("card \(fmt(card.orbHue)) \(fmt(flat.orbHue)) \(fmt(HaloCardState(tiltX: 4, tiltY: -4, tiltReactive: true).orbHue))")

        var on = HaloSwitchState()
        on.toggle()
        let search = HaloSearchState(text: "", focused: false)
        let typing = HaloSearchState(text: "a", focused: false)
        lines.append("switch \(on.spokenValue) \(on.isActive ? 1 : 0) search \(search.isActive ? 1 : 0) \(typing.isActive ? 1 : 0)")

        let roll = HaloConfiguration.randomized(seed: 11)
        let again = HaloConfiguration.randomized(seed: 11)
        lines.append("rand \(roll.palette.rawValue) \(fmt(roll.lineWidth)) \(roll.lightCount) \(fmt(roll.rotationSpeed)) \(roll.curve.rawValue) \(roll.cornerStyle.rawValue) \(roll.customColors.count) \(again == roll ? 1 : 0)")

        let demo = HaloDemo.frame(time: 0.5)
        lines.append("demo \(demo.timer.label) \(fmt(demo.upload.clamped)) \(fmt(demo.card.orbHue)) \(fmt(demo.slider.fraction)) \(demo.poses.count)")
        lines.append(arcLine("demo0", demo.poses[0]))
        lines.append(arcLine("demo3", demo.poses[3]))
        lines.append("bits \(HaloBarcode.bits().map(String.init).joined())")
        lines.append("captions \(HaloControlID.allCases.map(\.caption).joined(separator: "|"))")
        return lines.joined(separator: "\n") + "\n"
    }

    private static func rgb(_ color: HaloRGB) -> String {
        "\(fmt(color.r)) \(fmt(color.g)) \(fmt(color.b))"
    }

    private static func arcLine(_ name: String, _ pose: HaloPose) -> String {
        let arc = pose.arcs[0]
        let stop = arc.stops[0]
        return "\(name) \(pose.arcs.count) \(fmt(arc.startAngle)) \(fmt(arc.sweep)) \(fmt(arc.intensity)) \(fmt(stop.opacity)) \(rgb(stop.color)) \(fmt(pose.cornerRadius)) \(fmt(pose.perimeter))"
    }
}
