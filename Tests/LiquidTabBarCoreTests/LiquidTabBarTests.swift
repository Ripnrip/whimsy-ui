import Foundation
import Testing
@testable import LiquidTabBarCore

private func run(_ model: inout LiquidTabModel, seconds: Double) {
    let steps = Int((seconds / LiquidTabReel.dt).rounded(.down))
    for _ in 0..<max(0, steps) {
        _ = model.step(LiquidTabReel.dt)
    }
}

@Suite("Blob edges") struct LiquidTabBlobTests {
    @Test func restBlobSitsOnHome() {
        let model = LiquidTabModel()
        let pose = model.pose
        #expect(model.phase == .tabs)
        #expect(model.selectedIndex == 0)
        #expect(pose.blobWidth > 40)
        #expect(abs(pose.blobCenter - LiquidTabMath.tabCenterX(
            index: 0,
            barX: pose.barX,
            barWidth: pose.barWidth,
            count: 5
        )) < 0.01)
        #expect(!model.needsClock)
    }

    @Test func leadingEdgeLeadsAndTrailingEdgeLags() {
        var model = LiquidTabModel()
        let startLeft = model.leftEdge
        let startRight = model.rightEdge
        _ = model.select(1)
        run(&model, seconds: 0.08)
        let leftTravel = abs(model.leftEdge - startLeft)
        let rightTravel = abs(model.rightEdge - startRight)
        #expect(rightTravel > leftTravel + 0.4)
        #expect(model.blobWidth > (startRight - startLeft) + 0.3)
        let rest = startRight - startLeft
        let bounds = LiquidTabMath.stretchBounds(restWidth: rest, stretch: LiquidTabTuning.defaultBlobStretch)
        #expect(model.blobWidth <= bounds.max + 0.6)
        #expect(model.blobWidth >= bounds.min - 0.6)
    }

    @Test func stretchStaysInsideBoundsThroughTheTrip() {
        var model = LiquidTabModel()
        let rest = model.blobWidth
        let bounds = LiquidTabMath.stretchBounds(restWidth: rest, stretch: model.configuration.blobStretch)
        _ = model.select(3)
        for _ in 0..<48 {
            _ = model.step(LiquidTabReel.dt)
            #expect(model.blobWidth <= bounds.max + 0.75)
            #expect(model.blobWidth >= bounds.min - 0.75)
            #expect(model.rightEdge > model.leftEdge)
        }
    }

    @Test func interruptKeepsPositionAndVelocity() {
        var model = LiquidTabModel()
        _ = model.select(1)
        run(&model, seconds: 0.07)
        let left = model.leftEdge
        let right = model.rightEdge
        let lv = model.leftVelocity
        let rv = model.rightVelocity
        _ = model.select(3)
        #expect(abs(model.leftEdge - left) < 1e-12)
        #expect(abs(model.rightEdge - right) < 1e-12)
        #expect(abs(model.leftVelocity - lv) < 1e-12)
        #expect(abs(model.rightVelocity - rv) < 1e-12)
        run(&model, seconds: 0.05)
        #expect(model.selectedIndex == 3)
        #expect(model.blobWidth > 20)
    }

    @Test func reduceMotionDoesNotStretch() {
        var config = LiquidTabBarConfiguration.default
        config.reduceMotion = true
        var model = LiquidTabModel(configuration: config)
        let rest = model.blobWidth
        _ = model.select(2)
        #expect(abs(model.blobWidth - rest) < 0.01)
        run(&model, seconds: 0.2)
        #expect(abs(model.pose.blobCenter - LiquidTabMath.tabCenterX(
            index: 2,
            barX: model.pose.barX,
            barWidth: model.pose.barWidth,
            count: 5
        )) < 0.5)
    }
}

@Suite("Drag") struct LiquidTabDragTests {
    @Test func rubberBandFormulaMatchesTheRule() {
        let dim = 358.0
        let c = 0.55
        let overshoot = 40.0
        let got = LiquidTabMath.rubberband(overshoot, dim: dim, c: c)
        let expected = (overshoot * dim * c) / (dim + c * abs(overshoot))
        #expect(abs(got - expected) < 1e-12)
        #expect(got < overshoot)
        #expect(LiquidTabMath.rubberband(0, dim: dim) == 0)
        let far = LiquidTabMath.rubberband(400, dim: dim, c: c)
        #expect(far < dim * c + 1)
        #expect(LiquidTabMath.rubberband(-40, dim: dim) == -got)
    }

    @Test func projectionPicksTheTabFromMomentum() {
        let v = 900.0
        let projected = LiquidTabMath.project(v)
        let expected = (v / 1000) * 0.998 / (1 - 0.998)
        #expect(abs(projected - expected) < 1e-12)
        var model = LiquidTabModel()
        let pose = model.pose
        let home = LiquidTabMath.tabCenterX(index: 0, barX: pose.barX, barWidth: pose.barWidth, count: 5)
        model.dragBegan(x: home)
        // Finger stays on Home, but the flick velocity projects onto Saved.
        model.dragMoved(x: home + 6, dt: 1.0 / 60)
        model.dragMoved(x: home + 12, dt: 1.0 / 60)
        let events = model.dragEnded()
        #expect(model.selectedIndex >= 1)
        #expect(events.contains(.selected(model.selectedIndex)))
        #expect(model.phase == .tabs)
    }

    @Test func dragPastTheEndRubberBands() {
        var model = LiquidTabModel()
        let pose = model.pose
        let first = LiquidTabMath.tabCenterX(index: 0, barX: pose.barX, barWidth: pose.barWidth, count: 5)
        model.dragBegan(x: first)
        model.dragMoved(x: first - 80, dt: 1.0 / 60)
        let center = model.pose.blobCenter
        #expect(center < first)
        #expect(center > first - 80)
        let banded = LiquidTabMath.draggedCenter(fingerX: first - 80, barX: pose.barX, barWidth: pose.barWidth, count: 5)
        #expect(abs(center - banded) < 1e-9)
    }
}

@Suite("Search morph") struct LiquidTabSearchTests {
    @Test func stateMachineWalksTabsMorphingSearchBack() {
        var model = LiquidTabModel()
        #expect(model.phase == .tabs)
        let opened = model.openSearch()
        #expect(opened.contains(.searchOpened))
        #expect(model.phase == .morphing)
        run(&model, seconds: 0.7)
        #expect(model.phase == .search)
        #expect(model.pose.searchProgress > 0.98)
        #expect(model.pose.typedPlaceholder == "sunset" || model.pose.typedPlaceholder.count > 0)
        run(&model, seconds: 0.6)
        #expect(model.pose.typedPlaceholder == "sunset")
        #expect(model.pose.suggestionsProgress > 0.5)
        let closed = model.closeSearch()
        #expect(closed.contains(.searchClosed))
        #expect(model.phase == .back)
        run(&model, seconds: 0.8)
        #expect(model.phase == .tabs)
        #expect(model.pose.searchProgress < 0.05)
        #expect(model.selectedIndex == 0)
    }

    @Test func staggerDelaysStayInsideThirtyToEightyMilliseconds() {
        for count in 2...6 {
            for order in 0..<count {
                let delay = LiquidTabMath.staggerDelay(order: order, count: count)
                #expect(delay >= LiquidTabTuning.staggerMin - 1e-12)
                #expect(delay <= LiquidTabTuning.staggerMax + 1e-12)
            }
            if count > 1 {
                let first = LiquidTabMath.staggerDelay(order: 0, count: count)
                let last = LiquidTabMath.staggerDelay(order: count - 1, count: count)
                #expect(last > first)
            }
        }
    }

    @Test func tappingSearchOpensTheMorph() {
        var model = LiquidTabModel()
        let events = model.select(4)
        #expect(events.contains(.searchOpened))
        #expect(model.phase == .morphing)
        #expect(model.selectedIndex == 0)
    }
}

@Suite("Badge and config") struct LiquidTabConfigTests {
    @Test func badgeSpringsInAndOut() {
        var model = LiquidTabModel()
        #expect(model.pose.badgeCount == 3)
        #expect(model.pose.badgeOpacity > 0.9)
        let cleared = model.setBadge(tab: "alerts", count: 0)
        #expect(cleared.contains(.badgeChanged(0)))
        run(&model, seconds: 0.5)
        #expect(model.pose.badgeCount == 0)
        #expect(model.pose.badgeOpacity < 0.05)
        _ = model.setBadge(tab: "alerts", count: 7)
        #expect(model.pose.badgeScale >= LiquidTabTuning.enterScale - 0.001)
        run(&model, seconds: 0.45)
        #expect(model.pose.badgeCount == 7)
        #expect(model.pose.badgeOpacity > 0.9)
        #expect(model.pose.badgeScale > 0.98)
    }

    @Test func clampingKeepsGlassAndSpringsInRange() {
        var config = LiquidTabBarConfiguration.default
        config.glassThickness = 9
        config.glassBlur = 1
        config.refractionStrength = -2
        config.blobStretch = 4
        config.springResponse = 0.01
        config.springDamping = 3
        config.tabs = [LiquidTabItem(id: "only", symbol: "house", title: "Home", badge: 140)]
        let clamped = config.clamped()
        #expect(clamped.glassThickness == LiquidTabTuning.maxGlassThickness)
        #expect(clamped.glassBlur == LiquidTabTuning.minGlassBlur)
        #expect(clamped.refractionStrength == LiquidTabTuning.minRefraction)
        #expect(clamped.blobStretch == LiquidTabTuning.maxBlobStretch)
        #expect(clamped.springResponse == LiquidTabTuning.minSpringResponse)
        #expect(clamped.springDamping == LiquidTabTuning.maxSpringDamping)
        #expect(clamped.tabs.count == 5)
    }

    @Test func codableRoundTripIsStable() throws {
        var config = LiquidTabBarConfiguration.default
        config.tint = LiquidTabRGB(0.2, 0.4, 0.9)
        config.showsLabels = false
        config.background = .dark
        config.searchEnabled = true
        config.haptics = false
        config.reduceMotion = true
        config.blobStretch = 0.33
        let data = try JSONEncoder().encode(config)
        let decoded = try JSONDecoder().decode(LiquidTabBarConfiguration.self, from: data)
        #expect(decoded == config)
        let again = try JSONDecoder().decode(LiquidTabBarConfiguration.self, from: data)
        #expect(again == decoded)
    }

    @Test func steppingIsDeterministic() {
        var a = LiquidTabModel()
        var b = LiquidTabModel()
        _ = a.select(1)
        _ = b.select(1)
        for _ in 0..<40 {
            _ = a.step(LiquidTabReel.dt)
            _ = b.step(LiquidTabReel.dt)
        }
        #expect(a == b)
        #expect(a.pose == b.pose)
        _ = a.openSearch()
        _ = b.openSearch()
        for _ in 0..<30 {
            _ = a.step(LiquidTabReel.dt)
            _ = b.step(LiquidTabReel.dt)
        }
        #expect(a.pose.barWidth == b.pose.barWidth)
        #expect(a.phase == b.phase)
    }

    @Test func accessibilityLabelReadsTabPlaceAndBadge() {
        let saved = LiquidTabMath.accessibilityTabLabel(title: "Saved", index: 1, count: 5, selected: true, badge: nil)
        #expect(saved == "Saved, tab 2 of 5, selected")
        let alerts = LiquidTabMath.accessibilityTabLabel(title: "Alerts", index: 3, count: 5, selected: false, badge: 3)
        #expect(alerts == "Alerts, tab 4 of 5, 3 alerts")
    }
}
