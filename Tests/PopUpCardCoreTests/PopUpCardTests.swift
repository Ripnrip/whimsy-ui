import Foundation
import Testing
@testable import PopUpCardCore

private let village = PopUpCardGeometry.villageLayers

@Suite("Fold geometry") struct PopUpCardFoldTests {
    @Test func layersLieFlatWhenTheCardIsShut() {
        for spec in village {
            let pose = PopUpCardGeometry.pose(spec: spec, cardAngle: 0, lampAngle: 0.72, shadowStrength: 0.7)
            #expect(pose.angle < 1e-9)
            for corner in pose.corners + pose.wing {
                #expect(abs(corner.z) < 1e-6)
            }
        }
    }

    @Test func layersStandWhenTheCardIsFlatOpen() {
        for spec in village {
            let pose = PopUpCardGeometry.pose(spec: spec, cardAngle: .pi, lampAngle: 0.72, shadowStrength: 0.7)
            let upright = spec.kind == .vFold ? PopUpCardMath.halfPi : PopUpCardMath.halfPi
            #expect(abs(pose.angle - upright) < 1e-6)
            let rise = pose.corners.map(\.z).max() ?? 0
            #expect(rise > spec.height * 0.85)
        }
    }

    @Test func riseIsMonotonic() {
        var previous = Array(repeating: -1.0, count: village.count)
        for step in 0...36 {
            let theta = Double(step) / 36 * Double.pi
            for (index, spec) in village.enumerated() {
                let angle = PopUpCardGeometry.layerAngle(spec: spec, cardAngle: theta)
                #expect(angle + 1e-9 >= previous[index])
                previous[index] = angle
            }
        }
    }

    @Test func vFoldIdentityHolds() {
        let rib = 40.0
        for step in 1..<18 {
            let theta = Double(step) / 18 * Double.pi
            let tip = PopUpCardGeometry.vFoldRibTip(cardAngle: theta, rib: rib)
            let length = tip.length
            #expect(abs(length - rib) < 1e-6)
            let half = PopUpCardMath.tan(theta * 0.5)
            #expect(abs(tip.z - tip.x * half) < 1e-6)
            let scene = PopUpCardGeometry.vFoldAngle(cardAngle: theta)
            #expect(abs(scene - theta * 0.5) < 1e-12)
        }
        let shut = PopUpCardGeometry.vFoldRibTip(cardAngle: 0, rib: rib)
        #expect(abs(shut.z) < 1e-12)
        #expect(abs(PopUpCardGeometry.vFoldAngle(cardAngle: .pi) - .pi / 2) < 1e-12)
    }

    @Test func parallelLayersStayOffTheSpineAndClearTheirNeighbour() {
        let parallels = village.filter { $0.kind == .parallel && $0.id != "sleigh" }
            .sorted { $0.distance < $1.distance }
        for step in 0...24 {
            let theta = Double(step) / 24 * Double.pi
            var poses: [PopUpLayerPose] = []
            for spec in parallels {
                let pose = PopUpCardGeometry.pose(spec: spec, cardAngle: theta, lampAngle: 0.72, shadowStrength: 0.7)
                #expect(!PopUpCardGeometry.crossesSpine(pose, spec: spec))
                poses.append(pose)
            }
            for index in 0..<(poses.count - 1) {
                #expect(!PopUpCardGeometry.intersects(poses[index], poses[index + 1]))
            }
        }
    }

    @Test func drawOrderIsStable() {
        for step in 0...12 {
            let theta = Double(step) / 12 * Double.pi
            let poses = village.map {
                PopUpCardGeometry.pose(spec: $0, cardAngle: theta, lampAngle: 0.72, shadowStrength: 0.7)
            }
            let once = PopUpCardGeometry.drawOrder(poses).map(\.id)
            let twice = PopUpCardGeometry.drawOrder(poses.reversed()).map(\.id)
            #expect(once == twice)
        }
    }
}

@Suite("Motion") struct PopUpCardMotionTests {
    @Test func pullTabSpringSettles() {
        var model = PopUpCardModel()
        model.setReduceMotion(false)
        model.open()
        for _ in 0..<180 { _ = model.step(1.0 / 60.0) }
        #expect(model.isOpen)
        model.setPull(0.8)
        #expect(abs(model.pull - 0.8) < 1e-9)
        model.releasePull()
        for _ in 0..<240 { _ = model.step(1.0 / 60.0) }
        #expect(abs(model.pull) < 0.01)
        #expect(abs(model.wobble) < 0.01)
        let rest = PopUpCardModel.arcPoint(pull: 0, cardAngle: .pi, wobble: 0)
        #expect(abs(model.sleigh.x - rest.x) < 0.4)
    }

    @Test func flickerIsDeterminedByTheSeed() {
        let a = PopUpCardModel.flickerSchedule(seed: 7, count: 7)
        let b = PopUpCardModel.flickerSchedule(seed: 7, count: 7)
        let c = PopUpCardModel.flickerSchedule(seed: 8, count: 7)
        #expect(a == b)
        #expect(a != c)
        #expect(Set(a.map(\.index)).count == 7)
        #expect(a.map(\.at) == a.map(\.at).sorted())
    }

    @Test func inkProgressStaysInBounds() {
        #expect(PopUpCardModel.inkProgress(elapsed: -1, speed: 1, open: true) == 0)
        #expect(PopUpCardModel.inkProgress(elapsed: 0, speed: 1, open: false) == 0)
        #expect(PopUpCardModel.inkProgress(elapsed: 99, speed: 1, open: true) == 1)
        let mid = PopUpCardModel.inkProgress(elapsed: 1.3, speed: 1, open: true)
        #expect(mid > 0 && mid < 1)
        let fast = PopUpCardModel.inkProgress(elapsed: 1.3, speed: 2, open: true)
        #expect(fast > mid)
    }

    @Test func snowStaysInsideTheCard() {
        for time in stride(from: 0.0, through: 6.0, by: 0.35) {
            let flakes = PopUpCardModel.snowParticles(seed: 11, time: time, amount: 1)
            #expect(!flakes.isEmpty)
            for flake in flakes {
                #expect(PopUpCardModel.snowInside(flake))
            }
        }
        #expect(PopUpCardModel.snowParticles(seed: 11, time: 1, amount: 0).isEmpty)
    }
}

@Suite("Configuration") struct PopUpCardConfigTests {
    @Test func clampingHoldsTheRanges() {
        var style = PopUpCardStyle(
            lampAngle: 9,
            shadowStrength: 4,
            snowAmount: -2,
            inkSpeed: 0
        )
        style.clamp()
        #expect(style.lampAngle == PopUpCardTuning.lampAngleMax)
        #expect(style.shadowStrength == 1)
        #expect(style.snowAmount == 0)
        #expect(style.inkSpeed == PopUpCardTuning.inkSpeedMin)

        let config = PopUpCardConfiguration(recipient: "   ", message: "", preset: .generic)
        #expect(config.recipient == PopUpCardTuning.recipientDefault)
        #expect(config.message == PopUpCardTuning.genericMessage)
        #expect(!config.writtenMessage.contains("Christmas"))
    }

    @Test func codableRoundTrip() throws {
        let original = PopUpCardConfiguration(
            recipient: "Ada",
            message: "Hello, Ada.",
            preset: .snowyForest,
            style: PopUpCardStyle(lampAngle: 0.9, shadowStrength: 0.4, snowAmount: 0.2, windowFlicker: false, inkSpeed: 1.4, haptics: false, reduceMotion: .always),
            seed: 99
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PopUpCardConfiguration.self, from: data)
        #expect(decoded == original)
    }

    @Test func everyPresetBuildsAScene() {
        for preset in PopUpCardPreset.allCases {
            let layers = PopUpCardGeometry.sceneLayers(preset: preset)
            #expect(layers.count == 6)
            #expect(layers.contains { $0.kind == .vFold })
            #expect(layers.contains { $0.kind == .parallel })
            let config = PopUpCardConfiguration.preset(preset)
            #expect(config.preset == preset)
            if preset == .generic {
                #expect(!config.coverTitle.contains("Christmas"))
            } else {
                #expect(config.coverTitle == "Merry Christmas")
            }
        }
    }

    @Test func reduceMotionOpensWithoutAClock() {
        var model = PopUpCardModel(reduceMotion: true)
        #expect(model.isOpen)
        #expect(model.inkProgress == 1)
        #expect(!model.needsClock)
        model.close()
        #expect(model.isClosed)
    }
}
