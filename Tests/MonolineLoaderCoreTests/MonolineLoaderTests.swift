import Foundation
import Testing
@testable import MonolineLoaderCore

private func near(_ a: Double, _ b: Double, _ tol: Double = 1e-8) -> Bool {
    abs(a - b) <= tol
}

private func samePose(_ a: MonolineMark, _ b: MonolineMark, _ tol: Double = 1e-8) -> Bool {
    guard a.strokes.count == b.strokes.count, a.dots.count == b.dots.count else { return false }
    guard near(a.opacity, b.opacity, tol) else { return false }
    for (left, right) in zip(a.strokes, b.strokes) {
        guard left.closed == right.closed, near(left.weight, right.weight, tol) else { return false }
        guard left.points.count == right.points.count else { return false }
        for (p, q) in zip(left.points, right.points) {
            if !near(p.x, q.x, tol) || !near(p.y, q.y, tol) { return false }
        }
    }
    for (left, right) in zip(a.dots, b.dots) {
        if !near(left.center.x, right.center.x, tol) || !near(left.center.y, right.center.y, tol) { return false }
        if !near(left.radius, right.radius, tol) || !near(left.weight, right.weight, tol) { return false }
        if !near(left.emphasis, right.emphasis, tol) { return false }
    }
    return true
}

@Suite("Styles") struct MonolineStyleTests {
    @Test func sixteenStyles() {
        #expect(MonolineStyle.allCases.count == 16)
        let names = Set(MonolineStyle.allCases.map(\.spokenName))
        #expect(names.count == 16)
        #expect(names.contains("Newton's cradle"))
        #expect(names.contains("Hourglass"))
    }

    @Test func periodsDivideTheWave() {
        for style in MonolineStyle.allCases {
            let period = MonolineTuning.period(of: style)
            let turns = MonolineTuning.wavePeriod / period
            #expect(period > 0)
            #expect(near(turns, turns.rounded(), 1e-9))
        }
    }

    @Test func posesRepeatAfterOnePeriod() {
        for style in MonolineStyle.allCases {
            let period = MonolineTuning.period(of: style)
            for t in [0.0, 0.17, 0.5, 1.3] {
                let a = MonolineGeometry.geometry(style: style, t: t)
                let b = MonolineGeometry.geometry(style: style, t: t + period)
                #expect(samePose(a, b), "\(style.rawValue) at \(t)")
            }
        }
    }

    @Test func restAndFullTurnMatchExactly() {
        for style in MonolineStyle.allCases {
            let period = MonolineTuning.period(of: style)
            let a = MonolineGeometry.geometry(style: style, t: 0)
            let b = MonolineGeometry.geometry(style: style, t: period)
            #expect(a == b, "\(style.rawValue)")
        }
    }

    @Test func stylesAreDistinct() {
        var seen: Set<String> = []
        for style in MonolineStyle.allCases {
            let mark = MonolineGeometry.geometry(style: style, t: 0.37)
            let signature = mark.strokes.map { stroke in
                stroke.points.map { "\(Int(($0.x * 100).rounded())):\(Int(($0.y * 100).rounded()))" }.joined(separator: ",")
            }.joined(separator: "|") + "#" + mark.dots.map {
                "\(Int(($0.center.x * 100).rounded())):\(Int(($0.center.y * 100).rounded()))"
            }.joined(separator: ",")
            #expect(seen.insert(signature).inserted, "\(style.rawValue) collides")
        }
    }

    @Test func pointsStayInsideTheCell() {
        let times = [0.0, 0.2, 0.45, 0.7, 1.1, 2.4, 3.9]
        for style in MonolineStyle.allCases {
            for t in times {
                let mark = MonolineGeometry.geometry(style: style, t: t)
                for stroke in mark.strokes {
                    #expect(stroke.points.count >= 2)
                    #expect(stroke.weight >= 0 && stroke.weight <= 1)
                    for p in stroke.points {
                        #expect(abs(p.x) <= 0.98 && abs(p.y) <= 0.98, "\(style.rawValue) \(p.x),\(p.y)")
                    }
                }
                for dot in mark.dots {
                    #expect(dot.radius > 0 && dot.radius <= 0.12)
                    #expect(dot.weight >= 0 && dot.weight <= 1)
                    #expect(abs(dot.center.x) + dot.radius <= 0.98)
                    #expect(abs(dot.center.y) + dot.radius <= 0.98)
                }
                #expect(mark.opacity == 1)
            }
        }
    }

    @Test func cradleSwingsTheOuterBeads() {
        let rest = MonolineGeometry.geometry(style: .cradle, t: 0)
        let mid = MonolineGeometry.geometry(style: .cradle, t: 1)
        #expect(rest.dots.count == 5)
        let step = rest.dots[1].center.x - rest.dots[0].center.x
        #expect(near(rest.dots[2].center.x - rest.dots[1].center.x, step, 1e-6))
        let leftRest = rest.dots[0].center.x
        let leftLift = MonolineGeometry.geometry(style: .cradle, t: 0.5).dots[0].center.x
        #expect(leftLift < leftRest - 0.15)
        #expect(near(mid.dots[0].center.x, rest.dots[0].center.x, 1e-6))
        let rightLift = MonolineGeometry.geometry(style: .cradle, t: 1.5).dots[4].center.x
        #expect(rightLift > rest.dots[4].center.x + 0.15)
    }

    @Test func polygonChangesSidesAcrossTheLoop() {
        func radiusSpread(_ t: Double) -> Double {
            let mark = MonolineGeometry.geometry(style: .polygon, t: t)
            let radii = mark.strokes[0].points.map(\.length)
            return (radii.max() ?? 0) - (radii.min() ?? 0)
        }
        let triangle = radiusSpread(0)
        let square = radiusSpread(1)
        #expect(triangle > square)
        #expect(MonolineGeometry.geometry(style: .polygon, t: 0).strokes[0].closed)
        #expect(MonolineGeometry.geometry(style: .polygon, t: 0) == MonolineGeometry.geometry(style: .polygon, t: 4))
    }

    @Test func chaseHeadTravelsAroundTheRing() {
        let early = MonolineGeometry.geometry(style: .chase, t: 0.17)
        let emphases = early.dots.map(\.emphasis)
        let brightest = emphases.enumerated().max { $0.element < $1.element }!.offset
        let dimmest = emphases.min() ?? 1
        #expect(brightest == 1)
        #expect((emphases.max() ?? 0) - dimmest > 0.4)
        let later = MonolineGeometry.geometry(style: .chase, t: 0.5)
        let laterBright = later.dots.map(\.emphasis).enumerated().max { $0.element < $1.element }!.offset
        #expect(laterBright == 4)
        #expect(laterBright != brightest)
    }

    @Test func cubeDrawsTwelveEdges() {
        let mark = MonolineGeometry.geometry(style: .cube, t: 0.4)
        #expect(mark.strokes.count == 12)
        #expect(mark.strokes.allSatisfy { $0.points.count == 2 })
        let later = MonolineGeometry.geometry(style: .cube, t: 0.4 + 4)
        #expect(samePose(mark, later))
    }

    @Test func nonFiniteTimeHoldsTheRestPose() {
        let rest = MonolineGeometry.geometry(style: .orbit, t: 0)
        #expect(MonolineGeometry.geometry(style: .orbit, t: .nan) == rest)
        #expect(MonolineGeometry.geometry(style: .orbit, t: .infinity) == rest)
        #expect(MonolineGeometry.wave(column: 2, row: 2, time: .nan) == 0)
    }
}

@Suite("Reduce Motion") struct MonolineReduceMotionTests {
    @Test func pointsStayStill() {
        for style in MonolineStyle.allCases {
            let a = MonolineGeometry.geometry(style: style, t: 0.2, reduceMotion: true)
            let b = MonolineGeometry.geometry(style: style, t: 1.3, reduceMotion: true)
            #expect(a.strokes == b.strokes, "\(style.rawValue)")
            #expect(a.dots == b.dots, "\(style.rawValue)")
            #expect(a.strokes == MonolineGeometry.geometry(style: style, t: 0).strokes)
        }
    }

    @Test func opacityPulsesAndRepeats() {
        let rest = MonolineGeometry.pulse(0)
        let peak = MonolineGeometry.pulse(MonolineTuning.pulsePeriod / 4)
        #expect(rest < peak)
        #expect(near(peak, 1, 1e-9))
        #expect(rest > 0.4 && rest < 0.8)
        let mark = MonolineGeometry.geometry(style: .star, t: 0.2, reduceMotion: true)
        let again = MonolineGeometry.geometry(style: .star, t: 0.2 + MonolineTuning.pulsePeriod, reduceMotion: true)
        #expect(samePose(mark, again))
        #expect(mark.opacity == MonolineGeometry.pulse(0.2))
    }
}

@Suite("Wave") struct MonolineWaveTests {
    @Test func crestStartsAtTheOrigin() {
        #expect(near(MonolineGeometry.wave(column: 0, row: 0, time: 0), 1))
        #expect(MonolineGeometry.wave(column: 3, row: 4, time: 0) == 0)
        #expect(MonolineGeometry.wave(column: 0, row: 0, time: 0) > MonolineGeometry.wave(column: 1, row: 0, time: 0))
    }

    @Test func crestWalksTheDiagonal() {
        let steps = Double(MonolineTuning.columns + MonolineTuning.rows - 1)
        let peak = MonolineTuning.wavePeriod / steps
        #expect(MonolineGeometry.wave(column: 1, row: 0, time: peak) > 0.99)
        #expect(MonolineGeometry.wave(column: 1, row: 0, time: peak) > MonolineGeometry.wave(column: 0, row: 0, time: peak))
        let last = MonolineTuning.wavePeriod * Double(5 + 8) / steps
        #expect(MonolineGeometry.wave(column: 5, row: 8, time: last) > 0.99)
        #expect(MonolineGeometry.wave(column: 0, row: 0, time: last) < MonolineGeometry.wave(column: 5, row: 8, time: last))
    }

    @Test func waveRepeats() {
        for column in 0..<MonolineTuning.columns {
            for row in stride(from: 0, to: MonolineTuning.rows, by: 2) {
                let a = MonolineGeometry.wave(column: column, row: row, time: 0.37)
                let b = MonolineGeometry.wave(column: column, row: row, time: 0.37 + MonolineTuning.wavePeriod)
                #expect(near(a, b))
            }
        }
    }

    @Test func coralRisesWithTheWave() {
        let quiet = MonolineGeometry.strokeColor(wave: 0)
        let loud = MonolineGeometry.strokeColor(wave: 1)
        #expect(near(quiet.r, MonolineTuning.warm.r) && near(quiet.g, MonolineTuning.warm.g) && near(quiet.b, MonolineTuning.warm.b))
        #expect(near(loud.r, MonolineTuning.coral.r) && near(loud.g, MonolineTuning.coral.g) && near(loud.b, MonolineTuning.coral.b))
        #expect(MonolineGeometry.bloomOpacity(wave: 0) == 0)
        #expect(MonolineGeometry.bloomOpacity(wave: 1) > MonolineGeometry.bloomOpacity(wave: 0.5))
        let bloom = MonolineGeometry.bloomColor(wave: 0)
        #expect(bloom == MonolineTuning.peach)
    }
}

@Suite("Grid") struct MonolineGridTests {
    @Test func fiftyFourCellsCycleStyles() {
        let cells = MonolineGeometry.cells(time: 0, seed: MonolineTuning.defaultSeed)
        #expect(cells.count == 54)
        #expect(cells[0].style == .cradle)
        #expect(cells[16].style == .cradle)
        #expect(cells[15].style == .spiral)
        #expect(cells[53].column == 5 && cells[53].row == 8)
        #expect(near(cells[0].origin.x, MonolineTuning.gridOriginX))
        #expect(near(cells[1].origin.x, cells[0].origin.x + MonolineTuning.cell + MonolineTuning.gap))
    }

    @Test func seedReplaysPhase() {
        let a = MonolineGeometry.phaseOffset(index: 4, seed: 11)
        let b = MonolineGeometry.phaseOffset(index: 4, seed: 11)
        let c = MonolineGeometry.phaseOffset(index: 4, seed: 12)
        #expect(a == b)
        #expect(a != c)
        #expect(a >= 0 && a <= 1)
        let grid = MonolineGeometry.cells(time: 0.4, seed: 11)
        let again = MonolineGeometry.cells(time: 0.4, seed: 11)
        #expect(grid == again)
    }

    @Test func reduceMotionFreezesTheGrid() {
        let early = MonolineGeometry.cells(time: 0.2, seed: 3, reduceMotion: true)
        let later = MonolineGeometry.cells(time: 1.1, seed: 3, reduceMotion: true)
        #expect(early.count == later.count)
        for (a, b) in zip(early, later) {
            #expect(a.wave == 0)
            #expect(a.mark.strokes == b.mark.strokes)
            #expect(a.mark.dots == b.mark.dots)
            #expect(a.mark.opacity != b.mark.opacity)
        }
        let moving = MonolineGeometry.cells(time: 0.2, seed: 3, reduceMotion: false)
        #expect(moving.contains { $0.wave > 0 } || moving.contains { $0.wave == 0 })
        #expect(moving[0].mark.strokes != early[0].mark.strokes || moving[0].mark.dots != early[0].mark.dots || moving[0].wave != early[0].wave)
    }

    @Test func customStyleListCycles() {
        let cells = MonolineGeometry.cells(time: 0, styles: [.star, .cube])
        #expect(cells[0].style == .star)
        #expect(cells[1].style == .cube)
        #expect(cells[2].style == .star)
    }
}
