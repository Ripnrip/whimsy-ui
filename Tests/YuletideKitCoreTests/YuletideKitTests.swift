import Foundation
import Testing
@testable import YuletideKitCore

@Suite("Snow") struct YuletideSnowTests {
    @Test func aSeedReplaysTheSameFlakes() {
        var a = YuletideSnowField(seed: 42, density: 0.6, wind: 0.2)
        var b = YuletideSnowField(seed: 42, density: 0.6, wind: 0.2)
        #expect(a.flakes == b.flakes)
        for _ in 0..<30 {
            a.step(1.0 / 60.0)
            b.step(1.0 / 60.0)
        }
        #expect(a.flakes == b.flakes)
        let c = YuletideSnowField(seed: 43, density: 0.6, wind: 0.2)
        #expect(c.flakes != a.flakes)
    }

    @Test func flakesWrapAndStayInsideTheField() {
        var field = YuletideSnowField(seed: 7, width: 200, height: 300, density: 0.8, wind: 0.9)
        for _ in 0..<180 {
            field.step(1.0 / 60.0)
            for flake in field.flakes {
                #expect(flake.x >= 0)
                #expect(flake.x < 200 + 1e-6)
            }
        }
        #expect(field.flakes.count == YuletideConfiguration(snowDensity: 0.8).flakeCount())
    }

    @Test func flakeSizeRescalesExistingParticles() {
        var field = YuletideSnowField(seed: 8, density: 0.5, flakeSize: 1)
        let before = field.flakes.map(\.size)
        field.apply(configuration: YuletideConfiguration(snowDensity: 0.5, flakeSize: 1.6), reduceMotion: false)
        #expect(field.flakes.count == before.count)
        for (old, flake) in zip(before, field.flakes) {
            #expect(abs(flake.size - old * 1.6) < 1e-9)
        }
    }

    @Test func reduceMotionHoldsTheFlakesStill() {
        var field = YuletideSnowField(seed: 3, reduceMotion: true)
        let start = field.flakes
        field.step(0.5)
        #expect(field.flakes.map(\.x) == start.map(\.x))
        #expect(field.flakes.map(\.y) == start.map(\.y))
        #expect(field.meanSpeed == 0)
    }
}

@Suite("Globe") struct YuletideGlobeTests {
    @Test func aShakeLiftsTheFlakesThenTheySettle() {
        var globe = YuletideGlobe(seed: 11)
        #expect(globe.settled)
        globe.shake(dx: 40, dy: -30)
        #expect(globe.meanSpeed > YuletideTuning.globeSettleSpeed)
        var speeds: [Double] = [globe.meanSpeed]
        for _ in 0..<240 {
            globe.step(1.0 / 60.0)
            speeds.append(globe.meanSpeed)
        }
        #expect(speeds.last! < speeds[1])
        #expect(globe.meanSpeed < YuletideTuning.globeSettleSpeed * 3)
        for _ in 0..<240 {
            globe.step(1.0 / 60.0)
        }
        #expect(globe.settled)
        #expect(globe.meanSpeed < YuletideTuning.globeSettleSpeed)
    }

    @Test func reduceMotionIgnoresAShake() {
        var globe = YuletideGlobe(seed: 5, reduceMotion: true)
        globe.shake(dx: 50, dy: 20)
        globe.step(0.2)
        #expect(globe.meanSpeed == 0)
        #expect(globe.settled)
    }
}

@Suite("Lights") struct YuletideLightTests {
    @Test func chaseAndBreatheArePeriodic() {
        let speed = 1.25
        for pattern in [YuletideTwinklePattern.chase, .breathe] {
            let period = YuletideLights.period(pattern: pattern, speed: speed)
            for bulb in 0..<6 {
                let a = YuletideLights.intensity(bulb: bulb, time: 0.37, pattern: pattern, speed: speed)
                let b = YuletideLights.intensity(bulb: bulb, time: 0.37 + period, pattern: pattern, speed: speed)
                #expect(abs(a - b) < 1e-9)
            }
        }
    }

    @Test func allOnOverridesThePattern() {
        let lit = YuletideLights.intensity(bulb: 3, time: 1.2, pattern: .chase, speed: 1, allOn: 1)
        #expect(lit == 1)
        #expect(YuletideLights.allOnAmount(elapsed: 0) == 1)
        #expect(YuletideLights.allOnAmount(elapsed: YuletideTuning.allOnDuration) == 0)
    }

    @Test func reduceMotionBreathesSlowly() {
        let a = YuletideLights.intensity(bulb: 0, time: 0, pattern: .chase, speed: 2, reduceMotion: true)
        let b = YuletideLights.intensity(bulb: 9, time: 0, pattern: .chase, speed: 2, reduceMotion: true)
        #expect(abs(a - b) < 1e-12)
    }
}

@Suite("Ornament") struct YuletideOrnamentTests {
    @Test func thePendulumLosesEnergy() {
        var pendulum = YuletidePendulum(theta: 0.55, omega: 0)
        let start = pendulum.energy
        for _ in 0..<40 { pendulum.step(0.05) }
        let mid = pendulum.energy
        for _ in 0..<80 { pendulum.step(0.05) }
        let later = pendulum.energy
        #expect(mid < start)
        #expect(later < mid)
        #expect(later < start * 0.25)
    }

    @Test func aToggleKicksTheBaubleAndSetsTheGlow() {
        var ornament = YuletideOrnament()
        #expect(ornament.accessibilityValue == "Off")
        ornament.toggle()
        #expect(ornament.isOn)
        #expect(ornament.accessibilityValue == "On")
        ornament.step(1.0 / 60.0)
        #expect(abs(ornament.pendulum.omega) > 0.2)
        let kicked = ornament.pendulum.energy
        for _ in 0..<180 { ornament.step(1.0 / 60.0) }
        #expect(ornament.pendulum.energy < kicked)
        #expect(ornament.pendulum.energy < kicked * 0.35)
    }
}

@Suite("Gift") struct YuletideGiftTests {
    @Test func unwrapMovesWrappedToUntyingToOpen() {
        var gift = YuletideGift(seed: 9)
        #expect(gift.phase == .wrapped)
        #expect(gift.accessibilityValue == "Wrapped")
        let started = gift.beginUntie()
        #expect(started)
        #expect(gift.phase == .untying)
        let again = gift.beginUntie()
        #expect(!again)
        for _ in 0..<60 { gift.step(1.0 / 60.0) }
        #expect(gift.phase == .open)
        #expect(gift.accessibilityValue == "Open")
        #expect(gift.lid > 0.4)
        #expect(!gift.confetti.isEmpty)
    }

    @Test func reduceMotionOpensWithoutConfetti() {
        var gift = YuletideGift(reduceMotion: true)
        let opened = gift.beginUntie()
        #expect(opened)
        #expect(gift.phase == .open)
        #expect(gift.confetti.isEmpty)
        #expect(gift.lid == 1)
    }
}

@Suite("Advent") struct YuletideAdventTests {
    @Test func doorsAfterTodayStayLocked() {
        let now = YuletideCountdown.date(year: 2026, month: 12, day: 12, hour: 9)
        var advent = YuletideAdvent(now: now)
        #expect(advent.unlockedThrough() == 12)
        #expect(advent.isLocked(13))
        #expect(!advent.isLocked(12))
        #expect(advent.isToday(12))
        #expect(advent.state(of: 12) == .today)
        #expect(advent.accessibilityValue(day: 12) == "Day 12, today")
        #expect(advent.accessibilityValue(day: 13) == "Day 13, locked")
        let lockedTap = advent.tap(13)
        #expect(!lockedTap)
        #expect(advent.shakeDoor == 13)
        let todayTap = advent.tap(12)
        #expect(todayTap)
        #expect(advent.accessibilityValue(day: 12) == "Day 12, opened")
        let earlierTap = advent.tap(4)
        #expect(earlierTap)
        #expect(advent.state(of: 4) == .opened)
    }

    @Test func beforeDecemberEveryDoorIsLocked() {
        let advent = YuletideAdvent(now: YuletideCountdown.date(year: 2026, month: 11, day: 30))
        #expect(advent.unlockedThrough() == 0)
        #expect(advent.isLocked(1))
    }
}

@Suite("Countdown") struct YuletideCountdownTests {
    @Test func december24CountsTheHoursLeft() {
        let now = YuletideCountdown.date(year: 2026, month: 12, day: 24, hour: 12)
        let snap = YuletideCountdown.snapshot(now: now)
        #expect(!snap.isChristmasDay)
        #expect(snap.days == 0)
        #expect(snap.hours == 12)
        #expect(snap.minutes == 0)
        #expect(snap.seconds == 0)
        #expect(snap.targetYear == 2026)
        #expect(snap.accessibilityValue.contains("12 hours"))
    }

    @Test func december25IsMerryChristmas() {
        let morning = YuletideCountdown.snapshot(now: YuletideCountdown.date(year: 2026, month: 12, day: 25, hour: 0))
        let evening = YuletideCountdown.snapshot(now: YuletideCountdown.date(year: 2026, month: 12, day: 25, hour: 23, minute: 59, second: 59))
        #expect(morning.isChristmasDay)
        #expect(evening.isChristmasDay)
        #expect(morning.accessibilityValue == "Merry Christmas")
        #expect(morning.remaining == 0)
    }

    @Test func december26RollsToTheNextYear() {
        let now = YuletideCountdown.date(year: 2026, month: 12, day: 26, hour: 0)
        let snap = YuletideCountdown.snapshot(now: now)
        #expect(!snap.isChristmasDay)
        #expect(snap.targetYear == 2027)
        #expect(snap.days == 364)
        #expect(snap.hours == 0)
    }
}

@Suite("Candy") struct YuletideCandyTests {
    @Test func progressClampsAndThePhaseWraps() {
        #expect(YuletideCandy.clampProgress(-1) == 0)
        #expect(YuletideCandy.clampProgress(1.4) == 1)
        let a = YuletideCandy.phase(progress: 0.2, time: 0.5)
        let b = YuletideCandy.phase(progress: 0.2, time: 0.5)
        #expect(a == b)
        #expect(a >= 0 && a < 1)
        let still = YuletideCandy.phase(progress: 0.4, time: 9, reduceMotion: true)
        #expect(abs(still - 0.4) < 1e-12)
    }
}

@Suite("Stars") struct YuletideStarTests {
    @Test func ratingStaysInsideZeroToFive() {
        var stars = YuletideStars(rating: 9)
        #expect(stars.rating == 5)
        #expect(stars.accessibilityValue == "5 of 5 stars")
        stars.setRating(-3)
        #expect(stars.rating == 0)
        stars.setRating(4)
        #expect(stars.rating == 4)
        #expect(stars.isFilled(4))
        #expect(!stars.isFilled(5))
        #expect(stars.accessibilityValue == "4 of 5 stars")
        #expect(stars.twinkle == 1)
        stars.step(YuletideTuning.starTwinkleDuration)
        #expect(stars.twinkle == 0)
    }
}

@Suite("Pillars") struct YuletidePillarTests {
    @Test func theFieldIsDeterministicAndARippleChangesIt() {
        var pillars = YuletidePillars()
        let a = pillars.sample(x: 40, y: 80)
        pillars.step(0.2)
        let b = pillars.sample(x: 40, y: 80)
        #expect(a != b)
        let before = pillars.sample(x: 10, y: 40)
        pillars.drag(x: 10)
        let after = pillars.sample(x: 10, y: 40)
        #expect(after != before)
        #expect(YuletidePillars.fieldWidth > 200)
        #expect(YuletidePillarPalette.allCases.count == 3)
    }
}

@Suite("Configuration") struct YuletideConfigurationTests {
    @Test func clampingKeepsEverySliderInRange() {
        var config = YuletideConfiguration(
            snowDensity: 4,
            wind: -8,
            flakeSize: 9,
            twinkleSpeed: 0,
            bloomStrength: 3,
            glassShine: -1,
            confettiAmount: 8
        )
        #expect(config.snowDensity == 1)
        #expect(config.wind == -1)
        #expect(config.flakeSize == 2.2)
        #expect(config.twinkleSpeed == 0.15)
        #expect(config.bloomStrength == 1)
        #expect(config.glassShine == 0)
        #expect(config.confettiAmount == 2)
        config.snowDensity = .nan
        config.clampInPlace()
        #expect(config.snowDensity == YuletideTuning.snowDefaultDensity)
    }

    @Test func codableRoundTripKeepsTheStyle() throws {
        let original = YuletideConfiguration(
            palette: .sugarplum,
            snowDensity: 0.33,
            wind: -0.2,
            flakeSize: 1.4,
            twinklePattern: .breathe,
            twinkleSpeed: 1.7,
            bloomStrength: 0.4,
            glassShine: 0.9,
            confettiAmount: 0.5,
            hapticsEnabled: false,
            reduceMotionBehavior: .forceOn
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(YuletideConfiguration.self, from: data)
        #expect(decoded == original)
        #expect(decoded.reducesMotion(system: false))
    }

    @Test func everyPalettePresetIsNamedAndDistinct() {
        #expect(YuletidePalette.allCases.count == 5)
        let names = Set(YuletidePalette.allCases.map(\.name))
        #expect(names == ["Classic", "Nordic Frost", "Candlelight", "Sugarplum", "Evergreen"])
        let nights = Set(YuletidePalette.allCases.map(\.night))
        #expect(nights.count == 5)
        let randomized = YuletideConfiguration.randomized(seed: 99)
        #expect(randomized == randomized.clamped())
        #expect(YuletidePalette.classic.accent == YuletideTuning.cranberry)
    }
}
