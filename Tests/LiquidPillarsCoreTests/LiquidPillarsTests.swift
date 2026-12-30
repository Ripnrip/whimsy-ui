import Foundation
import Testing
@testable import LiquidPillarsCore

@Suite("Heightfield") struct LiquidPillarsHeightfieldTests {
    @Test func samplesAreDeterministic() {
        let config = LiquidPillarsConfiguration.default
        let ripples = [LiquidRipple(x: 80, y: 400, birth: 0.2, amplitude: 1)]
        let a = LiquidPillarsMath.sampleField(x: 120, y: 360, time: 1.4, ripples: ripples, config: config)
        let b = LiquidPillarsMath.sampleField(x: 120, y: 360, time: 1.4, ripples: ripples, config: config)
        #expect(a == b)
        let c = LiquidPillarsMath.height(x: 40, y: 50, time: 0.8, ripples: [], config: config)
        let d = LiquidPillarsMath.height(x: 40, y: 50, time: 0.8, ripples: [], config: config)
        #expect(c == d)
    }

    @Test func normalsAreUnitLengthAndBounded() {
        let config = LiquidPillarsConfiguration.default
        for i in 0..<24 {
            let sample = LiquidPillarsMath.sampleField(
                x: 30 + Double(i) * 12,
                y: 260 + Double(i) * 9,
                time: 0.7,
                ripples: [],
                config: config
            )
            #expect(abs(sample.normalLength - 1) < 1e-9)
            #expect(sample.nx >= -1 && sample.nx <= 1)
            #expect(sample.ny >= -1 && sample.ny <= 1)
            #expect(sample.nz >= -1 && sample.nz <= 1)
            #expect(sample.nz > 0)
        }
    }

    @Test func specularStaysInsideUnitInterval() {
        var config = LiquidPillarsConfiguration.default
        config.specularSharpness = 1
        for palette in LiquidPillarsPalette.allCases {
            config.palette = palette
            for i in 0..<16 {
                let sample = LiquidPillarsMath.sampleField(
                    x: 48 + Double(i) * 18,
                    y: 300 + Double((i * 7) % 40),
                    time: 1.1,
                    ripples: [LiquidRipple(x: 100, y: 320, birth: 0, amplitude: 1.2)],
                    config: config
                )
                #expect(sample.specular >= 0 && sample.specular <= 1)
            }
        }
    }

    @Test func everyPaletteKeepsRGBInBounds() {
        for palette in LiquidPillarsPalette.allCases {
            var config = LiquidPillarsConfiguration.default
            config.palette = palette
            config.iridescence = 1
            let stops = LiquidPillarsMath.paletteStops(palette)
            #expect(stops.count == 5)
            for stop in stops {
                #expect(stop.red >= 0 && stop.red <= 1)
                #expect(stop.green >= 0 && stop.green <= 1)
                #expect(stop.blue >= 0 && stop.blue <= 1)
            }
            for i in 0..<12 {
                let sample = LiquidPillarsMath.sampleField(
                    x: 60 + Double(i) * 20,
                    y: 340,
                    time: 0.9,
                    ripples: [],
                    config: config
                )
                #expect(sample.red >= 0 && sample.red <= 1)
                #expect(sample.green >= 0 && sample.green <= 1)
                #expect(sample.blue >= 0 && sample.blue <= 1)
            }
        }
        #expect(LiquidPillarsPalette.allCases.count == 6)
    }
}

@Suite("Ripples") struct LiquidPillarsRippleTests {
    @Test func aRippleCrossesTheGapBetweenPillars() {
        let config = LiquidPillarsConfiguration.default
        let frames = pillarFrames(
            in: Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight),
            config: config
        )
        #expect(frames.count == 7)
        let origin = frames[1]
        let neighbour = frames[2]
        let ripple = LiquidRipple(x: origin.midX, y: origin.midY, birth: 0, amplitude: 1)
        let gapX = (origin.maxX + neighbour.x) / 2
        var peakGap = 0.0
        var peakNeighbour = 0.0
        var t = 0.0
        while t <= 1.6 {
            peakGap = max(peakGap, LiquidPillarsRippleField.influence(
                x: gapX, y: origin.midY, time: t, ripple: ripple, config: config
            ))
            peakNeighbour = max(peakNeighbour, LiquidPillarsRippleField.influence(
                x: neighbour.midX, y: neighbour.midY, time: t, ripple: ripple, config: config
            ))
            t += 1.0 / 60.0
        }
        #expect(peakGap > 0.04)
        #expect(peakNeighbour > 0.03)
        let fieldA = LiquidPillarsMath.height(
            x: neighbour.midX, y: neighbour.midY, time: 0.55, ripples: [ripple], config: config
        )
        let fieldB = LiquidPillarsMath.height(
            x: neighbour.midX, y: neighbour.midY, time: 0.55, ripples: [], config: config
        )
        #expect(abs(fieldA - fieldB) > 0.01)
    }

    @Test func ripplesDecayAndPruneOverTime() {
        var field = RippleField()
        field.inject(x: 120, y: 400, amplitude: 1, at: 0)
        let ripple = field.ripples[0]
        let config = LiquidPillarsConfiguration.default
        let early = LiquidPillarsRippleField.influence(
            x: 120, y: 400, time: 0.12, ripple: ripple, config: config
        )
        let late = LiquidPillarsRippleField.influence(
            x: 120, y: 400, time: 2.2, ripple: ripple, config: config
        )
        #expect(early > late)
        #expect(late < early * 0.45)
        for _ in 0..<40 {
            field.step(dt: 0.1, viscosity: config.viscosity)
        }
        #expect(field.ripples.isEmpty)
        #expect(field.time > 3.5)
    }
}

@Suite("Damped interpolator") struct LiquidPillarsDampedTests {
    @Test func dampedValueConvergesToItsTarget() {
        var value = DampedValue(value: 0, target: 1, viscosity: 0.45)
        for _ in 0..<90 {
            value.step(dt: 1.0 / 60.0)
        }
        #expect(value.isSettled(tolerance: 0.01))
        #expect(abs(value.value - 1) < 0.01)
        value.setTarget(0.2)
        for _ in 0..<90 {
            value.step(dt: 1.0 / 60.0)
        }
        #expect(abs(value.value - 0.2) < 0.01)
    }

    @Test func higherViscosityFollowsMoreSlowly() {
        var slow = DampedValue(value: 0, target: 1, viscosity: 1)
        var fast = DampedValue(value: 0, target: 1, viscosity: 0.1)
        for _ in 0..<12 {
            slow.step(dt: 1.0 / 60.0)
            fast.step(dt: 1.0 / 60.0)
        }
        #expect(fast.value > slow.value)
        #expect(fast.value < 1)
        #expect(slow.value > 0)
    }
}

@Suite("Aperture layout") struct LiquidPillarsLayoutTests {
    @Test func everyProfileAndCountFitsTheStage() {
        let size = Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight)
        for profile in LiquidPillarsApertureProfile.allCases {
            for count in 3...9 {
                var config = LiquidPillarsConfiguration.default
                config.apertureProfile = profile
                config.pillarCount = count
                let frames = pillarFrames(in: size, config: config)
                #expect(frames.count == count)
                for (index, frame) in frames.enumerated() {
                    #expect(frame.width > 6)
                    #expect(frame.height > 40)
                    #expect(frame.x >= LiquidPillarsTuning.stageInsetX - 0.01)
                    #expect(frame.maxX <= size.x - LiquidPillarsTuning.stageInsetX + 0.01)
                    #expect(frame.y >= LiquidPillarsTuning.stageTop - 0.5)
                    #expect(frame.maxY <= LiquidPillarsTuning.stageTop + LiquidPillarsTuning.stageHeight + 0.5)
                    #expect(frame.cornerRadius > 0)
                    #expect(frame.cornerRadius <= min(frame.width, frame.height) / 2 + 1e-9)
                    if index > 0 {
                        let previous = frames[index - 1]
                        #expect(frame.x >= previous.maxX + config.pillarSpacing - 0.05)
                    }
                }
            }
        }
    }

    @Test func profilesChangeRelativeHeights() {
        let size = Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight)
        var uniform = LiquidPillarsConfiguration.default
        uniform.apertureProfile = .uniform
        let uniformFrames = pillarFrames(in: size, config: uniform)
        #expect(uniformFrames.allSatisfy { abs($0.height - uniformFrames[0].height) < 1e-9 })

        var arch = uniform
        arch.apertureProfile = .arch
        let archFrames = pillarFrames(in: size, config: arch)
        #expect(archFrames[3].height > archFrames[0].height)
        #expect(archFrames[3].height > archFrames[6].height)

        var wave = uniform
        wave.apertureProfile = .wave
        let waveFrames = pillarFrames(in: size, config: wave)
        #expect(waveFrames.map(\.height).max()! > waveFrames.map(\.height).min()!)

        var cascade = uniform
        cascade.apertureProfile = .cascade
        let cascadeFrames = pillarFrames(in: size, config: cascade)
        #expect(cascadeFrames[0].height > cascadeFrames[6].height)
        #expect(cascadeFrames[6].y > cascadeFrames[0].y)
    }

    @Test func pillCornersAreHalfTheShortSide() {
        var config = LiquidPillarsConfiguration.default
        config.cornerStyle = .pill
        let frames = pillarFrames(
            in: Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight),
            config: config
        )
        for frame in frames {
            #expect(abs(frame.cornerRadius - min(frame.width, frame.height) / 2) < 1e-9)
        }
        config.cornerStyle = .softRect
        let soft = pillarFrames(
            in: Vec2(LiquidPillarsTuning.sceneWidth, LiquidPillarsTuning.sceneHeight),
            config: config
        )
        for frame in soft {
            #expect(frame.cornerRadius <= LiquidPillarsTuning.softRectRadius + 1e-9)
            #expect(frame.cornerRadius < min(frame.width, frame.height) / 2)
        }
    }
}

@Suite("Configuration") struct LiquidPillarsConfigurationTests {
    @Test func valuesClampIntoRange() {
        var config = LiquidPillarsConfiguration(
            pillarCount: 99,
            pillarSpacing: 40,
            waveSpeed: 9,
            viscosity: 0,
            specularSharpness: 4,
            iridescence: -2,
            rippleStrength: 8
        )
        #expect(config.pillarCount == 9)
        #expect(config.pillarSpacing == 18)
        #expect(config.waveSpeed == 2.5)
        #expect(config.viscosity == 0.1)
        #expect(config.specularSharpness == 1)
        #expect(config.iridescence == 0)
        #expect(config.rippleStrength == 1.5)

        config.pillarCount = 1
        config.pillarSpacing = 1
        config.waveSpeed = -3
        config.viscosity = 4
        config.specularSharpness = 0
        config.iridescence = 3
        config.rippleStrength = -1
        config.clamp()
        #expect(config.pillarCount == 3)
        #expect(config.pillarSpacing == 4)
        #expect(config.waveSpeed == 0)
        #expect(config.viscosity == 1)
        #expect(config.specularSharpness == 0.2)
        #expect(config.iridescence == 1)
        #expect(config.rippleStrength == 0)
    }

    @Test func codableRoundTripPreservesTheLook() throws {
        var config = LiquidPillarsConfiguration.default
        config.palette = .cobaltSilk
        config.pillarCount = 5
        config.apertureProfile = .cascade
        config.pillarSpacing = 12
        config.cornerStyle = .softRect
        config.waveSpeed = 1.2
        config.viscosity = 0.7
        config.specularSharpness = 0.4
        config.iridescence = 0.3
        config.rippleStrength = 1.1
        config.backgroundTone = .midnight
        config.reducedMotion = .still
        let data = try JSONEncoder().encode(config)
        let decoded = try JSONDecoder().decode(LiquidPillarsConfiguration.self, from: data)
        #expect(decoded == config)
        let style: LiquidPillarsStyle = decoded
        #expect(style.palette == .cobaltSilk)
    }

    @Test func breatheRipplesShareTheSamplingClock() {
        var model = LiquidPillarsModel(reduceMotion: true)
        for _ in 0..<240 {
            _ = model.step(1.0 / 60.0)
        }
        model.injectRipple(x: 120, y: 400)
        #expect(model.field.ripples.count == 1)
        #expect(abs(model.field.ripples[0].birth - model.fieldTime) < 1e-9)
        for _ in 0..<30 {
            _ = model.step(1.0 / 60.0)
        }
        #expect(model.field.ripples.count == 1)
        #expect(model.field.ripples[0].birth < model.fieldTime)
    }

    @Test func stillModeClearsRipplesAndCanPause() {
        var model = LiquidPillarsModel()
        model.injectRipple(x: 100, y: 380)
        #expect(!model.field.ripples.isEmpty)
        var still = LiquidPillarsConfiguration.default
        still.reducedMotion = .still
        model.apply(still)
        model.setReduceMotion(true)
        #expect(model.field.ripples.isEmpty)
        for _ in 0..<20 {
            _ = model.step(1.0 / 60.0)
        }
        #expect(model.field.ripples.isEmpty)
        #expect(!model.needsClock)
    }

    @Test func resetRealignsTheRippleClock() {
        var model = LiquidPillarsModel()
        for _ in 0..<90 {
            _ = model.step(1.0 / 60.0)
        }
        model.injectRipple(x: 80, y: 360)
        model.reset()
        #expect(model.field.ripples.isEmpty)
        #expect(model.fieldTime == 0)
        model.injectRipple(x: 80, y: 360)
        #expect(model.field.ripples[0].birth == 0)
    }

    @Test func sineMatchesTheSharedPolynomial() {
        #expect(abs(LiquidPillarsMath.sin(0)) < 1e-12)
        #expect(abs(LiquidPillarsMath.sin(LiquidPillarsMath.halfPi) - 1) < 1e-12)
        #expect(abs(LiquidPillarsMath.cos(0) - 1) < 1e-12)
    }
}

@Suite("Golden trace") struct LiquidPillarsGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = LiquidPillarsGolden.make()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: LiquidPillarsGolden.fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: LiquidPillarsGolden.fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: LiquidPillarsGolden.fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("mercury"))
    }
}
