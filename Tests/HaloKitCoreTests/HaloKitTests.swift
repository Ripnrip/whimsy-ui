import Foundation
import Testing
@testable import HaloKitCore

private func near(_ a: Double, _ b: Double, _ tol: Double = 1e-8) -> Bool {
    abs(a - b) <= tol
}

private func sameAngle(_ a: Double, _ b: Double, _ tol: Double = 1e-8) -> Bool {
    let d = HaloMath.wrap(a - b)
    return d <= tol || HaloMath.twoPi - d <= tol
}

private func samePose(_ a: HaloPose, _ b: HaloPose, _ tol: Double = 1e-8) -> Bool {
    guard a.arcs.count == b.arcs.count else { return false }
    guard near(a.lineWidth, b.lineWidth, tol), near(a.opacity, b.opacity, tol) else { return false }
    guard near(a.cornerRadius, b.cornerRadius, tol), near(a.perimeter, b.perimeter, tol) else { return false }
    for (left, right) in zip(a.arcs, b.arcs) {
        guard left.index == right.index else { return false }
        guard sameAngle(left.startAngle, right.startAngle, tol) else { return false }
        guard near(left.sweep, right.sweep, tol), near(left.intensity, right.intensity, tol) else { return false }
        guard left.stops.count == right.stops.count else { return false }
        for (p, q) in zip(left.stops, right.stops) {
            guard near(p.position, q.position, tol), near(p.opacity, q.opacity, tol) else { return false }
            guard near(p.color.r, q.color.r, tol), near(p.color.g, q.color.g, tol), near(p.color.b, q.color.b, tol) else { return false }
        }
    }
    return true
}

@Suite("Period") struct HaloPeriodTests {
    @Test func aRevolutionIsThePeriod() {
        let config = HaloConfiguration.standard
        #expect(near(HaloStroke.period(of: config), 4))
        var fast = config
        fast.rotationSpeed = -0.5
        #expect(near(HaloStroke.period(of: fast), 2))
        fast.rotationSpeed = 0
        #expect(near(HaloStroke.period(of: fast), config.reducedMotionPeriod))
        #expect(near(HaloStroke.period(of: config, reduceMotion: true), config.reducedMotionPeriod))
    }

    @Test func poseRepeatsAfterOnePeriod() {
        for curve in HaloCurve.allCases {
            var config = HaloConfiguration.standard
            config.curve = curve
            config.hueShiftPerSecond = 0
            config.lightCount = 3
            config.haloLength = 0.4
            let period = HaloStroke.period(of: config)
            for t in [0.0, 0.17, 0.5, 1.3] {
                let a = HaloStroke.pose(configuration: config, time: t, width: 140, height: 48, requestedRadius: 16)
                let b = HaloStroke.pose(configuration: config, time: t + period, width: 140, height: 48, requestedRadius: 16)
                #expect(samePose(a, b), "\(curve.rawValue) at \(t)")
            }
        }
    }

    @Test func reduceMotionHoldsTheAngleAndPulses() {
        let config = HaloConfiguration.standard
        let early = HaloStroke.pose(configuration: config, time: 0.2, width: 80, height: 80, reduceMotion: true, requestedRadius: 20)
        let later = HaloStroke.pose(configuration: config, time: 1.3, width: 80, height: 80, reduceMotion: true, requestedRadius: 20)
        #expect(sameAngle(early.arcs[0].startAngle, later.arcs[0].startAngle))
        #expect(early.arcs[0].startAngle == HaloStroke.pose(configuration: config, time: 0, width: 80, height: 80, reduceMotion: true, requestedRadius: 20).arcs[0].startAngle)
        let moving = HaloStroke.pose(configuration: config, time: 1.3, width: 80, height: 80, requestedRadius: 20)
        #expect(!sameAngle(moving.arcs[0].startAngle, early.arcs[0].startAngle) || abs(config.rotationSpeed) < 1e-9)
        let again = HaloStroke.pose(configuration: config, time: 0.2 + config.reducedMotionPeriod, width: 80, height: 80, reduceMotion: true, requestedRadius: 20)
        #expect(samePose(early, again))
        #expect(abs(early.opacity - later.opacity) > 0.05)
        #expect(early.opacity < 1 && early.opacity > 0.4)
    }

    @Test func nonFiniteTimeMatchesTheRestAngle() {
        let config = HaloConfiguration.standard
        let rest = HaloStroke.orbitAngle(configuration: config, time: 0, reduceMotion: false)
        #expect(HaloStroke.orbitAngle(configuration: config, time: .nan, reduceMotion: false) == rest)
        #expect(HaloStroke.orbitAngle(configuration: config, time: .infinity, reduceMotion: false) == rest)
    }
}

@Suite("Clamps") struct HaloClampTests {
    @Test func bounds() {
        var wild = HaloConfiguration.standard
        wild.lineWidth = 0
        wild.bloomRadius = -4
        wild.bloomOpacity = 3
        wild.haloLength = 2
        wild.lightCount = 9
        wild.rotationSpeed = -8
        wild.idleIntensity = 4
        wild.activeIntensity = -1
        wild.saturation = 5
        wild.startHue = -1.25
        wild.hueShiftPerSecond = 4
        wild.reducedMotionPeriod = 0
        let low = wild.clamped()
        #expect(near(low.lineWidth, 0.5))
        #expect(near(low.bloomRadius, 0))
        #expect(near(low.bloomOpacity, 1))
        #expect(near(low.haloLength, 1))
        #expect(low.lightCount == 4)
        #expect(near(low.rotationSpeed, -2))
        #expect(near(low.idleIntensity, 1))
        #expect(near(low.activeIntensity, 0))
        #expect(near(low.saturation, 1))
        #expect(near(low.startHue, HaloMath.fract(-1.25)))
        #expect(near(low.hueShiftPerSecond, 1))
        #expect(near(low.reducedMotionPeriod, 0.5))

        wild.lineWidth = 9
        wild.haloLength = 0.01
        wild.lightCount = 0
        wild.rotationSpeed = .nan
        let high = wild.clamped()
        #expect(near(high.lineWidth, 4))
        #expect(near(high.haloLength, 0.1))
        #expect(high.lightCount == 1)
        #expect(near(high.rotationSpeed, HaloTuning.defaultSpeed))
        #expect(high.clamped() == high)
    }

    @Test func customColorCount() {
        var config = HaloConfiguration.standard
        config.palette = .custom
        config.customColors = [HaloRGB(r: 1, g: 0, b: 0)]
        #expect(config.clamped().customColors.count == 2)
        config.customColors = (0..<10).map { HaloRGB(r: Double($0) / 10, g: 0, b: 0) }
        let trimmed = config.clamped().customColors
        #expect(trimmed.count == 8)
        #expect(near(trimmed[0].r, 0))
        #expect(near(trimmed[7].r, 0.7))
        config.customColors = [HaloRGB(r: .nan, g: 0, b: 0), HaloRGB(r: 0, g: 2, b: -1)]
        let cleaned = config.clamped().customColors
        #expect(cleaned.count == 2)
        #expect(near(cleaned[0].g, 1))
        #expect(near(cleaned[0].b, 0))
    }

    @Test func arcFractionBounds() {
        var config = HaloConfiguration.standard
        config.haloLength = 0.1
        config.lightCount = 1
        let short = HaloStroke.pose(configuration: config, time: 0, width: 40, height: 40, requestedRadius: 8)
        #expect(near(short.arcs[0].sweep, 0.1 * HaloMath.twoPi))
        config.haloLength = 1
        let full = HaloStroke.pose(configuration: config, time: 0, width: 40, height: 40, requestedRadius: 8)
        #expect(near(full.arcs[0].sweep, HaloMath.twoPi))
        config.haloLength = 4
        let clamped = HaloStroke.pose(configuration: config, time: 0, width: 40, height: 40, requestedRadius: 8)
        #expect(near(clamped.arcs[0].sweep, HaloMath.twoPi))
        #expect(short.arcs.count == 1)
        config.lightCount = 4
        config.haloLength = 0.25
        let many = HaloStroke.pose(configuration: config, time: 0, width: 40, height: 40, requestedRadius: 8)
        #expect(many.arcs.count == 4)
        let step = HaloMath.wrap(many.arcs[1].startAngle - many.arcs[0].startAngle)
        #expect(near(step, HaloMath.twoPi / 4, 1e-8))
    }
}

@Suite("Palette") struct HaloPaletteTests {
    @Test func spectrumEndpoints() {
        let start = HaloColor.sample(palette: .spectrum, position: 0, hueShift: 0, saturation: 1, custom: [])
        let end = HaloColor.sample(palette: .spectrum, position: 1, hueShift: 0, saturation: 1, custom: [])
        let mid = HaloColor.sample(palette: .spectrum, position: 0.5, hueShift: 0, saturation: 1, custom: [])
        #expect(near(start.r, 1) && near(start.g, 0) && near(start.b, 0))
        #expect(start == end)
        #expect(near(mid.r, 0) && near(mid.g, 1) && near(mid.b, 1))
        let dull = HaloColor.sample(palette: .spectrum, position: 0, hueShift: 0, saturation: 0, custom: [])
        #expect(near(dull.r, 1) && near(dull.g, 1) && near(dull.b, 1))
    }

    @Test func gradientEndpointsMeet() {
        for palette in [HaloPalette.aurora, .sunset, .ocean, .monoWhite, .candy, .ember] {
            let start = HaloColor.sample(palette: palette, position: 0, hueShift: 0, saturation: 1, custom: [])
            let end = HaloColor.sample(palette: palette, position: 1, hueShift: 0, saturation: 1, custom: [])
            #expect(start == end)
            let first = HaloTuning.stops(for: palette)[0]
            if palette == .monoWhite {
                #expect(near(start.r, 1) && near(start.g, 1) && near(start.b, 1))
            } else {
                #expect(near(start.r, first.r, 1e-9) && near(start.g, first.g, 1e-9) && near(start.b, first.b, 1e-9))
            }
        }
    }

    @Test func hueShiftRotatesSpectrum() {
        let shifted = HaloColor.sample(palette: .spectrum, position: 0, hueShift: 0.5, saturation: 1, custom: [])
        let mid = HaloColor.sample(palette: .spectrum, position: 0.5, hueShift: 0, saturation: 1, custom: [])
        #expect(near(shifted.r, mid.r) && near(shifted.g, mid.g) && near(shifted.b, mid.b))
    }

    @Test func presetCoverage() {
        #expect(HaloPreset.allCases.count == 7)
        let names: Set<String> = ["Spectrum", "Aurora", "Sunset", "Ocean", "Mono White", "Candy", "Ember"]
        #expect(Set(HaloPreset.allCases.map(\.spokenName)) == names)
        var seen: Set<String> = []
        for preset in HaloPreset.allCases {
            let config = preset.configuration.clamped()
            #expect(config == preset.configuration.clamped())
            #expect(config.palette == preset.palette)
            #expect(config.lightCount >= 1 && config.lightCount <= 4)
            #expect(config.haloLength >= 0.1 && config.haloLength <= 1)
            #expect(config.lineWidth >= 0.5 && config.lineWidth <= 4)
            #expect(seen.insert(preset.rawValue).inserted)
        }
        #expect(HaloConfiguration.standard.palette == .spectrum)
        #expect(HaloStyle.standard == HaloConfiguration.standard)
    }
}

@Suite("Direction") struct HaloDirectionTests {
    @Test func reverseIsTheMirror() {
        var forward = HaloConfiguration.standard
        forward.hueShiftPerSecond = 0
        forward.curve = .linear
        forward.lightCount = 2
        forward.direction = .clockwise
        forward.rotationSpeed = 0.5
        var back = forward
        back.direction = .counterClockwise
        for curve in HaloCurve.allCases {
            forward.curve = curve
            back.curve = curve
            for t in [0.2, 0.8, 1.7] {
                let a = HaloStroke.pose(configuration: forward, time: t, width: 90, height: 50, requestedRadius: 12)
                let b = HaloStroke.pose(configuration: back, time: t, width: 90, height: 50, requestedRadius: 12)
                for (left, right) in zip(a.arcs, b.arcs) {
                    let leftCenter = HaloMath.wrap(left.startAngle + left.sweep / 2)
                    let rightCenter = HaloMath.wrap(right.startAngle + right.sweep / 2)
                    #expect(sameAngle(leftCenter, HaloMath.wrap(-rightCenter)), "\(curve.rawValue) \(t)")
                }
            }
        }
    }

    @Test func negativeSpeedMatchesTheOppositeDirection() {
        var clockwise = HaloConfiguration.standard
        clockwise.direction = .clockwise
        clockwise.rotationSpeed = -0.4
        clockwise.hueShiftPerSecond = 0
        var counter = clockwise
        counter.direction = .counterClockwise
        counter.rotationSpeed = 0.4
        let a = HaloStroke.pose(configuration: clockwise, time: 0.6, width: 70, height: 70, requestedRadius: 20)
        let b = HaloStroke.pose(configuration: counter, time: 0.6, width: 70, height: 70, requestedRadius: 20)
        #expect(samePose(a, b))
        #expect(near(HaloStroke.signedSpeed(clockwise), HaloStroke.signedSpeed(counter)))
    }
}

@Suite("Controls") struct HaloControlTests {
    @Test func timerCountdownAndComplete() {
        let start = HaloTimerState(elapsed: 0)
        #expect(start.label == "0:05")
        #expect(!start.completed)
        #expect(!start.showsCheck)
        #expect(near(start.ringFraction, 1))
        #expect(start.spokenValue == "5 seconds remaining")
        let mid = HaloTimerState(elapsed: 2.5)
        #expect(mid.label == "0:03")
        #expect(mid.displaySeconds == 3)
        #expect(!mid.completed)
        let almost = HaloTimerState(elapsed: 4)
        #expect(almost.label == "0:01")
        #expect(!almost.completed)
        let done = HaloTimerState(elapsed: 5)
        #expect(done.label == "0:00")
        #expect(done.completed)
        #expect(done.showsCheck)
        #expect(done.ringFraction == 0)
        #expect(done.spokenValue == "Complete")
        let held = HaloTimerState(elapsed: 8)
        #expect(held.completed)
        #expect(held.label == "0:00")
        #expect(HaloTimerState.clock(65) == "1:05")
    }

    @Test func stepperBoundsAndPulse() {
        var low = HaloStepperState(value: -3, minimum: 1, maximum: 3)
        #expect(low.value == 1)
        #expect(!low.canDecrement)
        let blocked = low.decrement()
        #expect(!blocked)
        #expect(low.value == 1)
        let stepped = low.increment()
        #expect(stepped)
        #expect(low.value == 2)
        var high = HaloStepperState(value: 9, minimum: 1, maximum: 3)
        #expect(high.value == 3)
        let capped = high.increment()
        #expect(!capped)
        #expect(high.value == 3)
        let swapped = HaloStepperState(value: 2, minimum: 5, maximum: 1)
        #expect(swapped.minimum == 1 && swapped.maximum == 5 && swapped.value == 2)
        #expect(HaloStepperMotion.pulse(age: 0) == 0)
        #expect(HaloStepperMotion.pulse(age: HaloTuning.stepperFlip / 2) > 0.99)
        #expect(HaloStepperMotion.pulse(age: HaloTuning.stepperFlip) == 0)
        #expect(HaloStepperMotion.pulse(age: -1) == 0)
        let up = HaloStepperMotion.offsets(age: 0, direction: 1)
        #expect(near(up.outgoing, 0) && near(up.incoming, 1))
        let done = HaloStepperMotion.offsets(age: HaloTuning.stepperFlip, direction: 1)
        #expect(near(done.outgoing, -1) && near(done.incoming, 0))
        let down = HaloStepperMotion.offsets(age: 0, direction: -1)
        #expect(near(down.incoming, -1))
    }

    @Test func ratingFill() {
        let rating = HaloRatingState(value: 3)
        #expect(rating.spokenValue == "3 of 5 stars")
        #expect(rating.isFilled(0) && rating.isFilled(2) && !rating.isFilled(3) && !rating.isFilled(-1))
        #expect(near(rating.sweepFraction, 0.6))
        #expect(near(rating.starHue(0), 0))
        #expect(near(rating.starHue(4), 0.8))
        let first = rating.starColor(0)
        let last = rating.starColor(4)
        #expect(first != last)
        var picked = HaloRatingState(value: 9)
        #expect(picked.clamped == 5)
        picked.select(0)
        #expect(picked.clamped == 0)
        #expect(picked.spokenValue == "0 of 5 stars")
    }

    @Test func segmentSelection() {
        var segment = HaloSegmentState(selection: 1)
        #expect(segment.count == 3)
        #expect(segment.title == "Dusk")
        #expect(segment.spokenValue == "Dusk, 2 of 3")
        #expect(near(segment.center, 0.5))
        #expect(near(segment.window.start, 1.0 / 3.0))
        segment.select(9)
        #expect(segment.clampedSelection == 2)
        #expect(segment.title == "Night")
        segment.select(-4)
        #expect(segment.clampedSelection == 0)
        var wide = HaloConfiguration.standard
        wide.haloLength = 1
        wide.lightCount = 1
        let window = HaloSegmentState(selection: 1).window
        let lit = HaloStroke.trackPose(
            configuration: wide,
            time: 0,
            width: 100,
            height: 32,
            headFraction: window.end,
            tailFraction: window.start,
            profile: .sweep,
            requestedRadius: 12
        )
        let midU = (window.start + window.end) / 2
        let midPoint = HaloStroke.topPoint(fraction: midU, width: 100, height: 32, radius: lit.cornerRadius)
        let midAngle = HaloStroke.angle(of: midPoint, width: 100, height: 32)
        let arc = lit.arcs[0]
        let center = HaloMath.wrap(arc.startAngle + arc.sweep / 2)
        #expect(sameAngle(center, midAngle))
        #expect(HaloStroke.sample(angle: midAngle, arcs: lit.arcs).opacity > 0.2)
        let start = HaloSegmentState.slideCenter(from: 0, to: 2, count: 3, t: 0)
        let end = HaloSegmentState.slideCenter(from: 0, to: 2, count: 3, t: 1)
        #expect(near(start, 0.5 / 3))
        #expect(near(end, 2.5 / 3))
        #expect(end > start)
        let captions = HaloControlID.allCases.map(\.caption)
        #expect(captions.first == "01 Glow Switch")
        #expect(captions.last == "09 Glow Focus")
        #expect(HaloCellFrame.grid().count == 9)
    }

    @Test func uploadSliderSwitchSearchAndCard() {
        let over = HaloUploadState(progress: 1.4)
        let under = HaloUploadState(progress: -0.2)
        #expect(over.percent == 100 && over.percentLabel == "100%")
        #expect(under.percent == 0)
        #expect(HaloUploadState(progress: 0.5).percent == 50)
        #expect(over.spokenValue == "OneLight.mov, 100 percent")
        let head = over.head(width: 100, height: 20, radius: 4)
        let tail = under.head(width: 100, height: 20, radius: 4)
        #expect(head.x > tail.x)
        #expect(HaloSliderState(value: 140).clamped == 100)
        #expect(HaloSliderState(value: 140).readout == "100")
        #expect(HaloSliderState(value: -5).readout == "0")
        #expect(near(HaloSliderState(value: 72).fraction, 0.72))
        #expect(near(HaloSliderState(value: 20).trail(haloLength: 0.34), 0))
        #expect(near(HaloSliderState(value: 72).trail(haloLength: 0.34), 0.72 - 0.34))
        var toggle = HaloSwitchState()
        #expect(toggle.spokenValue == "Off")
        toggle.toggle()
        #expect(toggle.isOn && toggle.isActive && toggle.knobFraction == 1)
        #expect(!HaloSearchState().isActive)
        #expect(HaloSearchState(text: "", focused: true).isActive)
        #expect(HaloSearchState(text: "a", focused: false).spokenValue == "a")
        let tilt = HaloCardState(tiltX: 0.5, tiltY: 0, tiltReactive: true)
        #expect(near(tilt.orbHue, 0.62 + 0.11))
        #expect(HaloCardState(tiltX: 0.5, tiltY: 0, tiltReactive: false).orbHue == 0)
        let clamped = HaloCardState(tiltX: 3, tiltY: -3, tiltReactive: true)
        #expect(near(clamped.orbHue, HaloMath.fract(0.62 + 0.22 - 0.08)))
        #expect(tilt.spokenLabel == "One Light, Collected")
    }

    @Test func codableRoundTrip() throws {
        var config = HaloPreset.ember.configuration
        config.palette = .custom
        config.customColors = [HaloRGB(r: 0.2, g: 0.4, b: 0.6), HaloRGB(r: 1, g: 0.5, b: 0), HaloRGB(r: 0, g: 1, b: 0.25)]
        config.startHue = 0.3
        config.tiltReactive = false
        let data = try JSONEncoder().encode(config)
        let back = try JSONDecoder().decode(HaloConfiguration.self, from: data)
        #expect(back == config)
        let again = try JSONDecoder().decode(HaloConfiguration.self, from: JSONEncoder().encode(back))
        #expect(again == back)
    }

    @Test func randomizeReplays() {
        let a = HaloConfiguration.randomized(seed: 11)
        let b = HaloConfiguration.randomized(seed: 11)
        let c = HaloConfiguration.randomized(seed: 12)
        #expect(a == b)
        #expect(a != c)
        #expect(a == a.clamped())
        #expect(a.lightCount >= 1 && a.lightCount <= 4)
        #expect(a.haloLength >= 0.1 && a.haloLength <= 1)
    }

    @Test func cornersFollowTheStyle() {
        let sharp = HaloStroke.corner(style: .sharp, width: 100, height: 40, requested: 30)
        #expect(sharp.radius == 0 && !sharp.continuous)
        let round = HaloStroke.corner(style: .rounded, width: 100, height: 40, requested: 30)
        #expect(near(round.radius, 20) && !round.continuous)
        let cap = HaloStroke.corner(style: .capsule, width: 100, height: 40, requested: 4)
        #expect(near(cap.radius, 20) && !cap.continuous)
        let smooth = HaloStroke.corner(style: .continuous, width: 100, height: 40, requested: 8)
        #expect(near(smooth.radius, 8) && smooth.continuous)
        let square = HaloStroke.perimeter(width: 100, height: 40, radius: 0)
        #expect(near(square, 280))
        let pill = HaloStroke.perimeter(width: 100, height: 40, radius: 20)
        #expect(near(pill, 120 + HaloMath.twoPi * 20))
        let samples = HaloStroke.edgeSamples(width: 80, height: 36, radius: 12, count: 16)
        #expect(samples.count == 16)
        #expect(samples.allSatisfy { $0.x >= -1e-8 && $0.x <= 80 + 1e-6 && $0.y >= -1e-8 && $0.y <= 36 + 1e-6 })
        let sharpSamples = HaloStroke.edgeSamples(width: 80, height: 36, radius: 0, count: 8)
        #expect(abs(samples[0].x - sharpSamples[0].x) > 1)
    }
}

@Suite("Golden trace") struct HaloGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = HaloTrace.text()
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try got.write(to: url, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: url, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("01 Glow Switch"))
        #expect(got.contains("Complete"))
    }
}
