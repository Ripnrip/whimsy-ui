import Foundation
import Testing
@testable import MotionKitCore

@Suite("Motion springs")
struct MotionSpringTests {
    @Test func springConvergesWithoutNaNs() {
        var spring = MotionSpring(value: 0, velocity: 0, response: MotionKitTuning.smoothResponse, damping: MotionKitTuning.smoothDamping)
        #expect(!spring.isSettled(at: 1))
        spring.step(toward: .nan, dt: 1.0 / 60)
        spring.step(toward: .infinity, dt: 1.0 / 60)
        spring.step(toward: 1, dt: .nan)
        spring.step(toward: 1, dt: -1)
        #expect(spring.value == 0)
        #expect(spring.velocity == 0)
        for _ in 0..<480 {
            spring.step(toward: 1, dt: 1.0 / 240)
            #expect(spring.value.isFinite)
            #expect(spring.velocity.isFinite)
        }
        #expect(spring.isSettled(at: 1))
        #expect(abs(spring.value - 1) < 0.001)
    }

    @Test func bouncyOvershootsAndCriticalDoesNot() {
        let bouncy = MotionSpring.peak(
            from: 0,
            to: 1,
            response: MotionKitTuning.bouncyResponse,
            damping: MotionKitTuning.bouncyDamping
        )
        let critical = MotionSpring.peak(
            from: 0,
            to: 1,
            response: MotionKitTuning.smoothResponse,
            damping: MotionKitTuning.smoothDamping
        )
        #expect(bouncy.isFinite)
        #expect(critical.isFinite)
        #expect(bouncy > 1.02)
        #expect(critical <= 1)
        #expect(MotionKitTuning.bouncyDamping < 1)
        #expect(MotionKitTuning.smoothDamping == 1)
    }
}

@Suite("Stagger and text")
struct MotionTextTests {
    @Test func staggerDelaysStayOrdered() {
        let delays = MotionStagger.delays(count: 5, amount: 0.04)
        #expect(delays == [0, 0.04, 0.08, 0.12, 0.16])
        for index in 0..<delays.count - 1 {
            #expect(delays[index] < delays[index + 1])
        }
        let early = MotionStagger.progress(index: 0, time: 0.2, amount: 0.04, duration: 0.4)
        let later = MotionStagger.progress(index: 3, time: 0.2, amount: 0.04, duration: 0.4)
        #expect(early > later)
        #expect(MotionStagger.progress(index: 0, time: 0, amount: 0.04, duration: 0.4) == 0)
        #expect(MotionStagger.delays(count: 3, amount: -1) == [0, 0, 0])
    }

    @Test func graphemesKeepAccentsAndEmoji() {
        let accent = "cafe\u{0301}"
        let glyphs = MotionText.graphemes(accent)
        #expect(glyphs.count == 4)
        #expect(glyphs.last == "e\u{0301}")
        let family = "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}"
        #expect(MotionText.graphemes(family) == [family])
        let words = MotionText.words("caf\u{00E9} \(family) lamp")
        #expect(words == ["caf\u{00E9}", family, "lamp"])
        #expect(MotionText.segments("a b", unit: .word) == ["a", "b"])
        #expect(MotionText.segments("ab", unit: .character) == ["a", "b"])
    }
}

@Suite("Scramble and morph")
struct MotionScrambleTests {
    @Test func scrambleResolvesToTarget() {
        let frames = MotionScramble.sequence(target: "LUMEN", steps: 8, seed: 42)
        #expect(frames.count == 9)
        #expect(frames.last == "LUMEN")
        #expect(MotionScramble.resolvedCount(count: 5, step: 0, steps: 8) == 0)
        #expect(MotionScramble.resolvedCount(count: 5, step: 8, steps: 8) == 5)
        #expect(MotionScramble.resolvedCount(count: 5, step: 4, steps: 8) == 2)
        #expect(frames.first != "LUMEN")
        for frame in frames {
            #expect(MotionText.graphemes(frame).count == 5)
        }
    }

    @Test func scrambleIsDeterministicForASeed() {
        let seed = MotionKitTuning.scrambleSeed
        let first = MotionScramble.sequence(target: "LUMEN", steps: 6, seed: seed)
        let second = MotionScramble.sequence(target: "LUMEN", steps: 6, seed: seed)
        #expect(first == second)
        let other = MotionScramble.sequence(target: "LUMEN", steps: 6, seed: seed &+ 1)
        #expect(other != first)
        #expect(other.last == "LUMEN")
    }

    @Test func morphDiffMatchesSharedLetters() {
        let swapped = MotionMorph.diff(from: "ab", to: "ba")
        #expect(swapped == [
            MorphSpan(kind: .persist, glyph: "a", source: 0, destination: 1),
            MorphSpan(kind: .persist, glyph: "b", source: 1, destination: 0),
        ])
        let hello = MotionMorph.diff(from: "HELLO", to: "HELP")
        #expect(hello.filter { $0.kind == .persist }.map(\.glyph) == ["H", "E", "L"])
        #expect(hello.filter { $0.kind == .exit }.map(\.glyph) == ["L", "O"])
        #expect(hello.filter { $0.kind == .enter }.map(\.glyph) == ["P"])
        #expect(hello.first { $0.glyph == "P" }?.destination == 3)
        let accent = MotionMorph.diff(from: "cafe\u{0301}", to: "cafe\u{0301}s")
        #expect(accent.filter { $0.kind == .persist }.count == 4)
        #expect(accent.filter { $0.kind == .enter }.map(\.glyph) == ["s"])
    }
}

@Suite("Digit rolls")
struct MotionNumberTests {
    @Test func digitRollPlansNinetyNineToOneHundred() {
        let plan = MotionNumber.plan(from: 99, to: 100, style: .decimal)
        #expect(plan.columns == [
            DigitColumn(from: " ", to: "1", rolls: true),
            DigitColumn(from: "9", to: "0", rolls: true),
            DigitColumn(from: "9", to: "0", rolls: true),
        ])
        #expect(plan.fromText == " 99")
        #expect(plan.toText == "100")
        #expect(MotionNumber.format(99, style: .decimal) == "99")
        #expect(MotionNumber.format(100, style: .decimal) == "100")
    }

    @Test func digitRollPlansNegatives() {
        let wider = MotionNumber.plan(from: -99, to: -100, style: .decimal)
        #expect(wider.columns == [
            DigitColumn(from: "-", to: "-", rolls: false),
            DigitColumn(from: " ", to: "1", rolls: true),
            DigitColumn(from: "9", to: "0", rolls: true),
            DigitColumn(from: "9", to: "0", rolls: true),
        ])
        let signed = MotionNumber.plan(from: 5, to: -12, style: .decimal)
        #expect(signed.columns == [
            DigitColumn(from: " ", to: "-", rolls: false),
            DigitColumn(from: " ", to: "1", rolls: true),
            DigitColumn(from: "5", to: "2", rolls: true),
        ])
        #expect(MotionNumber.format(-12, style: .decimal) == "-12")
    }

    @Test func digitRollPlansCurrencyAndPercent() {
        let money = MotionNumber.plan(from: 99, to: 100, style: .currency)
        #expect(money.columns.first == DigitColumn(from: "$", to: "$", rolls: false))
        #expect(money.toText == "$100")
        #expect(money.fromText == "$ 99")
        #expect(MotionNumber.format(99, style: .currency) == "$99")
        let percent = MotionNumber.plan(from: 99, to: 100, style: .percent)
        #expect(percent.columns.last == DigitColumn(from: "%", to: "%", rolls: false))
        #expect(percent.toText == "100%")
        #expect(MotionNumber.format(12.5, style: .decimal, fractionDigits: 1) == "12.5")
        let grouped = MotionNumber.plan(from: 1299, to: 1300, style: .currency)
        #expect(grouped.fromText == "$1,299")
        #expect(grouped.toText == "$1,300")
        #expect(grouped.columns.contains(DigitColumn(from: ",", to: ",", rolls: false)))
        #expect(MotionNumber.format(1299, style: .currency) == "$1,299")
        let percentDrop = MotionNumber.plan(from: 48, to: 46, style: .percent)
        #expect(percentDrop.fromText == "48%")
        #expect(percentDrop.toText == "46%")
        #expect(percentDrop.columns.filter(\.rolls).count == 2)
    }
}

@Suite("Dock, trail, magnetic, tilt, marquee")
struct MotionSpatialTests {
    @Test func dockPeaksAtThePointerAndIsSymmetric() {
        let peak = MotionDockMath.scale(distance: 0)
        #expect(abs(peak - MotionKitTuning.dockPeak) < 1e-9)
        for distance in [12.0, 40.0, 90.0, 139.0] {
            #expect(abs(MotionDockMath.scale(distance: distance) - MotionDockMath.scale(distance: -distance)) < 1e-12)
            #expect(MotionDockMath.scale(distance: distance) <= peak)
            #expect(MotionDockMath.scale(distance: distance) >= 1)
        }
        #expect(MotionDockMath.scale(distance: 20) > MotionDockMath.scale(distance: 100))
    }

    @Test func dockIconsShiftApartAndStayInside() {
        let width = 346.0
        let middle = MotionDockMath.layout(pointer: width / 2, count: 5, containerWidth: width)
        #expect(middle.count == 5)
        #expect(middle[2].scale > middle[0].scale)
        #expect(middle[2].width > middle[1].width)
        expectDockFits(middle, width: width, gap: 14)
        let edge = MotionDockMath.layout(pointer: 20, count: 5, containerWidth: width)
        #expect(edge[0].scale >= edge[4].scale)
        expectDockFits(edge, width: width, gap: 14)
        let resting = MotionDockMath.layout(pointer: nil, count: 5, containerWidth: width)
        #expect(resting.allSatisfy { abs($0.scale - 1) < 1e-9 })
        expectDockFits(resting, width: width, gap: 14)
        let mirror = MotionDockMath.layout(pointer: 195, count: 5, icon: 48, gap: 14, containerWidth: 390)
        for index in 0..<mirror.count {
            let opposite = mirror.count - 1 - index
            let sum = mirror[index].minX + mirror[opposite].maxX
            #expect(abs(sum - 390) < 1e-4, "i \(index) min \(mirror[index].minX) w \(mirror[index].width) opp \(mirror[opposite].maxX) sum \(sum)")
        }
    }

    private func expectDockFits(_ slots: [DockIconSlot], width: Double, gap: Double) {
        #expect(slots.first?.minX ?? -1 >= -1e-6)
        #expect((slots.last?.maxX ?? width + 1) <= width + 1e-6)
        let mid = ((slots.first?.minX ?? 0) + (slots.last?.maxX ?? 0)) / 2
        #expect(abs(mid - width / 2) < 1e-6)
        for index in 0..<slots.count - 1 {
            #expect(abs(slots[index + 1].minX - slots[index].maxX - gap) < 1e-6)
            #expect(slots[index].maxX <= slots[index + 1].minX + 1e-6)
        }
    }

    @Test func dockClampsOutsideTheInfluence() {
        #expect(MotionDockMath.scale(distance: MotionKitTuning.dockInfluence) == 1)
        #expect(MotionDockMath.scale(distance: 10_000) == 1)
        #expect(MotionDockMath.scale(distance: .nan) == 1)
        #expect(MotionDockMath.scale(distance: 0, peak: 0.2) == 1)
    }

    @Test func borderTrailIsPeriodic() {
        let width = MotionKitTuning.trailWidth
        let height = MotionKitTuning.trailHeight
        let radius = MotionKitTuning.trailRadius
        let length = MotionTrail.perimeter(width: width, height: height, radius: radius)
        #expect(length > 0)
        #expect(length.isFinite)
        for distance in [0.0, 10.0, 40.0, 180.0, length * 0.5, length - 0.5] {
            let a = MotionTrail.sample(width: width, height: height, radius: radius, distance: distance)
            let b = MotionTrail.sample(width: width, height: height, radius: radius, distance: distance + length)
            let c = MotionTrail.sample(width: width, height: height, radius: radius, distance: distance + 2 * length)
            #expect(abs(a.x - b.x) < 1e-6)
            #expect(abs(a.y - b.y) < 1e-6)
            #expect(abs(a.x - c.x) < 1e-6)
            #expect(abs(a.y - c.y) < 1e-6)
            #expect(a.x.isFinite && a.y.isFinite && a.angle.isFinite)
        }
        let start = MotionTrail.sample(width: width, height: height, radius: radius, time: 0, duration: MotionKitTuning.trailDuration)
        let lap = MotionTrail.sample(width: width, height: height, radius: radius, time: MotionKitTuning.trailDuration, duration: MotionKitTuning.trailDuration)
        #expect(abs(start.x - lap.x) < 1e-6)
        #expect(abs(start.y - lap.y) < 1e-6)
        #expect(abs(start.x - radius) < 1e-6)
        #expect(abs(start.y) < 1e-6)
    }

    @Test func magneticFalloffStaysInBounds() {
        #expect(MotionMagnetic.falloff(distance: 0, radius: 120) == 1)
        #expect(MotionMagnetic.falloff(distance: 120, radius: 120) == 0)
        #expect(MotionMagnetic.falloff(distance: 200, radius: 120) == 0)
        let near = MotionMagnetic.falloff(distance: 30, radius: 120)
        let far = MotionMagnetic.falloff(distance: 90, radius: 120)
        #expect(near > far)
        #expect(near <= 1 && far >= 0)
        let inside = MotionMagnetic.offset(pointerX: 30, pointerY: 0)
        #expect(inside.length <= MotionKitTuning.magneticMaxPull + 1e-9)
        #expect(inside.x > 0)
        #expect(inside.y == 0)
        #expect(MotionMagnetic.offset(pointerX: 0, pointerY: 0) == .zero)
        #expect(MotionMagnetic.offset(pointerX: 500, pointerY: 0) == .zero)
        let diagonal = MotionMagnetic.offset(pointerX: 20, pointerY: 20)
        #expect(diagonal.x > 0 && diagonal.y > 0)
        #expect(diagonal.length <= MotionKitTuning.magneticMaxPull + 1e-9)
    }

    @Test func tiltClampsToTheMaximum() {
        let limit = MotionKitTuning.tiltMaxDegrees
        let hard = MotionTilt.angles(dragX: 10_000, dragY: -10_000, width: 200, height: 120, maxDegrees: limit)
        #expect(hard.yaw == limit)
        #expect(hard.pitch == limit)
        let soft = MotionTilt.angles(dragX: 20, dragY: 10, width: 200, height: 100, maxDegrees: limit)
        #expect(abs(soft.yaw - 2.4) < 1e-9)
        #expect(abs(soft.pitch - -2.4) < 1e-9)
        #expect(abs(soft.yaw) <= limit)
        #expect(abs(soft.pitch) <= limit)
    }

    @Test func marqueeWrapsAround() {
        let distance = 200.0
        let speed = 40.0
        #expect(MotionMarquee.offset(time: 0, distance: distance, speed: speed) == 0)
        #expect(abs(MotionMarquee.offset(time: 2.5, distance: distance, speed: speed) - 100) < 1e-9)
        #expect(abs(MotionMarquee.offset(time: 5, distance: distance, speed: speed)) < 1e-9)
        #expect(abs(MotionMarquee.offset(time: 7.5, distance: distance, speed: speed) - 100) < 1e-9)
        #expect(abs(MotionMarquee.offset(time: -2.5, distance: distance, speed: speed) - 100) < 1e-9)
        let hovering = MotionMarquee.offset(time: 2.5, distance: distance, speed: speed, hovering: true, hoverFactor: 0.2)
        #expect(abs(hovering - 20) < 1e-9)
        #expect(MotionMarquee.offset(time: 3, distance: 0, speed: speed) == 0)
    }

    @Test func blurStopsFadeTheChosenEdge() {
        let top = MotionBlur.stops(edge: .top, maxRadius: 28)
        let bottom = MotionBlur.stops(edge: .bottom, maxRadius: 28)
        #expect(top.map(\.location) == MotionKitTuning.blurLocations)
        #expect(top.map(\.radius) == [28, 28 * 0.55, 28 * 0.18, 0])
        #expect(bottom.map(\.radius) == top.map(\.radius).reversed())
        for stop in top + bottom {
            #expect(stop.radius >= 0)
            #expect(stop.location >= 0 && stop.location <= 1)
        }
        #expect(top[0].radius > top[1].radius)
        #expect(top[1].radius > top[2].radius)
    }
}

@Suite("Dialog")
struct MotionDialogTests {
    @Test func dialogOpensAndCloses() {
        var machine = DialogMachine()
        #expect(machine.phase == .collapsed)
        machine.dragChanged(40)
        #expect(machine.phase == .collapsed)
        machine.open()
        #expect(machine.phase == .expanding)
        machine.open()
        #expect(machine.phase == .expanding)
        machine.dragChanged(80)
        #expect(machine.drag == 0)
        machine.finishExpand()
        #expect(machine.phase == .expanded)
        machine.close()
        #expect(machine.phase == .dismissing)
        machine.finishDismiss()
        #expect(machine.phase == .collapsed)
        #expect(machine.drag == 0)
    }

    @Test func dialogDragDismissesPastTheThreshold() {
        var machine = expanded()
        machine.dragChanged(MotionKitTuning.dismissDistance)
        #expect(machine.phase == .expanded)
        #expect(machine.drag == MotionKitTuning.dismissDistance)
        machine.dragEnded(translation: MotionKitTuning.dismissDistance, velocity: 0)
        #expect(machine.phase == .dismissing)
        machine.finishDismiss()
        #expect(machine.phase == .collapsed)

        var flicked = expanded()
        flicked.dragEnded(translation: 10, velocity: MotionKitTuning.dismissVelocity)
        #expect(flicked.phase == .dismissing)

        var upward = expanded()
        upward.dragChanged(-40)
        #expect(upward.drag == 0)
        upward.dragEnded(translation: -40, velocity: -100)
        #expect(upward.phase == .expanded)
    }

    @Test func dialogSpringsBackUnderTheThreshold() {
        var machine = expanded()
        machine.dragChanged(40)
        machine.dragEnded(translation: 40, velocity: 100)
        #expect(machine.phase == .expanded)
        #expect(machine.drag == 0)
        var early = DialogMachine()
        early.open()
        early.close()
        #expect(early.phase == .dismissing)
    }

    private func expanded() -> DialogMachine {
        var machine = DialogMachine()
        machine.open()
        machine.finishExpand()
        return machine
    }
}
