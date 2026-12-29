import Foundation

public enum LiquidTabPhase: String, Equatable, Sendable, Codable {
    case tabs
    case morphing
    case search
    case back
}

public enum LiquidTabEvent: Equatable, Sendable {
    case selected(Int)
    case searchOpened
    case searchClosed
    case badgeChanged(Int)
    case haptic
}

/// Drawn pose. The SwiftUI view and the canvas port both read this.
public struct LiquidTabPose: Equatable, Sendable {
    public var phase: LiquidTabPhase
    public var barX: Double
    public var barY: Double
    public var barWidth: Double
    public var barHeight: Double
    public var blobLeft: Double
    public var blobRight: Double
    public var blobHeight: Double
    public var blobOpacity: Double
    public var selectedIndex: Int
    public var searchProgress: Double
    public var chevronOpacity: Double
    public var chevronScale: Double
    public var chevronX: Double
    public var fieldOpacity: Double
    public var caretOn: Bool
    public var typedPlaceholder: String
    public var suggestionsProgress: Double
    public var refraction: Double
    public var badgeScale: Double
    public var badgeOpacity: Double
    public var badgeCount: Int
    public var tabOpacity: [Double]
    public var tabOffsetX: [Double]
    public var tabScale: [Double]
    public var pressScale: [Double]
    public var iconBounce: [Double]
    public var reduceMotion: Bool
    public var dark: Bool

    public var blobWidth: Double { max(0, blobRight - blobLeft) }
    public var blobCenter: Double { (blobLeft + blobRight) / 2 }
}

/// Liquid tab bar. The blob is two independent edge springs. Search is a
/// four-state machine: tabs → morphing → search → back → tabs.
public struct LiquidTabModel: Equatable, Sendable {
    public private(set) var configuration: LiquidTabBarConfiguration
    public private(set) var phase: LiquidTabPhase
    public private(set) var selectedIndex: Int
    public private(set) var previousIndex: Int
    public private(set) var elapsed: Double
    public private(set) var dragging: Bool
    public private(set) var query: String

    private var left: WhimsySpring
    private var right: WhimsySpring
    private var height: WhimsySpring
    private var morph: WhimsySpring
    private var chevron: WhimsySpring
    private var sheet: WhimsySpring
    private var badge: WhimsySpring
    private var refractionSpring: WhimsySpring
    private var press: [WhimsySpring]
    private var bounce: [WhimsySpring]
    private var crossfade: WhimsySpring

    private var leftTarget: Double
    private var rightTarget: Double
    private var dampingNow: Double
    private var morphElapsed: Double
    private var typeElapsed: Double
    private var typedCount: Int
    private var caretElapsed: Double
    private var pressIndex: Int?
    private var dragOriginX: Double
    private var dragLastX: Double
    private var dragVelocity: Double
    private var pendingSelect: Int?
    private var badgeCount: Int
    private var morphFromSearch: Bool
    private var squashArmed: Bool

    public init(configuration: LiquidTabBarConfiguration = .default, selection: Int = 0) {
        let config = configuration.clamped()
        self.configuration = config
        phase = .tabs
        let count = config.tabs.count
        selectedIndex = min(max(selection, 0), max(count - 1, 0))
        previousIndex = selectedIndex
        elapsed = 0
        dragging = false
        query = ""
        let layout = Self.layout(config: config, morph: 0)
        let edges = LiquidTabMath.restEdges(index: selectedIndex, barX: layout.barX, barWidth: layout.barWidth, count: count)
        let k = LiquidTabTuning.stiffness(response: config.springResponse)
        left = WhimsySpring(value: edges.left, stiffness: k, dampingRatio: config.springDamping)
        right = WhimsySpring(value: edges.right, stiffness: k, dampingRatio: config.springDamping)
        height = WhimsySpring(value: LiquidTabTuning.blobHeight, stiffness: k, dampingRatio: config.springDamping)
        morph = WhimsySpring(value: 0, stiffness: LiquidTabTuning.stiffness(response: LiquidTabTuning.sheetResponse), dampingRatio: LiquidTabTuning.sheetDamping)
        chevron = WhimsySpring(value: 0, stiffness: k, dampingRatio: config.springDamping)
        sheet = WhimsySpring(value: 0, stiffness: LiquidTabTuning.stiffness(response: LiquidTabTuning.sheetResponse), dampingRatio: LiquidTabTuning.sheetDamping)
        let startBadge = config.tabs.first(where: { ($0.badge ?? 0) > 0 })?.badge ?? 0
        badgeCount = startBadge
        badge = WhimsySpring(value: startBadge > 0 ? 1 : 0, stiffness: LiquidTabTuning.stiffness(response: LiquidTabTuning.badgeSpringResponse), dampingRatio: LiquidTabTuning.badgeSpringDamping)
        refractionSpring = WhimsySpring(value: 0, stiffness: LiquidTabTuning.stiffness(response: LiquidTabTuning.refractionDuration), dampingRatio: 1)
        press = Array(repeating: WhimsySpring(value: 1, stiffness: LiquidTabTuning.stiffness(response: 0.18), dampingRatio: 1), count: count)
        bounce = Array(repeating: WhimsySpring(value: 1, stiffness: LiquidTabTuning.stiffness(response: 0.28), dampingRatio: 0.82), count: count)
        crossfade = WhimsySpring(value: 1, stiffness: k, dampingRatio: 1)
        leftTarget = edges.left
        rightTarget = edges.right
        dampingNow = config.springDamping
        morphElapsed = 0
        typeElapsed = 0
        typedCount = 0
        caretElapsed = 0
        pressIndex = nil
        dragOriginX = 0
        dragLastX = 0
        dragVelocity = 0
        pendingSelect = nil
        morphFromSearch = false
        squashArmed = false
    }

    public var tabs: [LiquidTabItem] { configuration.tabs }
    public var count: Int { configuration.tabs.count }

    public var needsClock: Bool {
        if dragging { return true }
        if phase == .morphing || phase == .back { return true }
        if phase == .search { return true }
        if !left.isSettled(at: leftTarget, tolerance: 0.04) { return true }
        if !right.isSettled(at: rightTarget, tolerance: 0.04) { return true }
        if !height.isSettled(at: LiquidTabTuning.blobHeight, tolerance: 0.04) { return true }
        if !badge.isSettled(at: badgeCount > 0 ? 1 : 0, tolerance: 0.01) { return true }
        if bounce.contains(where: { !$0.isSettled(at: 1, tolerance: 0.004) }) { return true }
        if press.contains(where: { !$0.isSettled(at: 1, tolerance: 0.004) }) { return true }
        if !refractionSpring.isSettled(at: 0, tolerance: 0.01) { return true }
        if configuration.reduceMotion && !crossfade.isSettled(at: 1, tolerance: 0.01) { return true }
        return false
    }

    public var pose: LiquidTabPose {
        let morphValue = morph.value
        let layout = Self.layout(config: configuration, morph: morphValue)
        let rest = LiquidTabMath.blobWidth(barWidth: layout.barWidth, count: count)
        var blobL = left.value
        var blobR = right.value
        if !configuration.reduceMotion {
            let constrained = LiquidTabMath.constrainEdges(left: blobL, right: blobR, restWidth: rest, stretch: configuration.blobStretch)
            blobL = constrained.left
            blobR = constrained.right
        }
        let searchP = LiquidTabMath.clamp01(morphValue)
        var opacities: [Double] = []
        var offsets: [Double] = []
        var scales: [Double] = []
        var presses: [Double] = []
        var bounces: [Double] = []
        let searchSide = Double(max(count - 1, 0))
        for i in 0..<count {
            let order = Int(searchSide) - i
            let delay = LiquidTabMath.staggerDelay(order: max(order, 0), count: count)
            let local: Double
            if phase == .morphing || (phase == .search && searchP < 1) {
                local = LiquidTabMath.easeOut(LiquidTabMath.clamp01((morphElapsed - delay) / LiquidTabTuning.morphExitDuration))
            } else if phase == .back {
                local = 1 - LiquidTabMath.easeOut(LiquidTabMath.clamp01((morphElapsed - delay) / LiquidTabTuning.morphExitDuration))
            } else if phase == .search {
                local = 1
            } else {
                local = 0
            }
            var hide = configuration.reduceMotion ? searchP : local
            if phase == .back && sheet.value > 0.08 { hide = 1 }
            opacities.append(configuration.reduceMotion ? (1 - searchP) : (1 - hide))
            offsets.append(configuration.reduceMotion ? 0 : hide * 34)
            scales.append(LiquidTabMath.lerp(1, LiquidTabTuning.enterScale, hide))
            presses.append(press[i].value)
            bounces.append(bounce[i].value)
        }
        let dark = resolvedDark
        let typed = String(LiquidTabTuning.typedPlaceholder.prefix(typedCount))
        let caret = phase == .search && (caretElapsed.truncatingRemainder(dividingBy: LiquidTabTuning.caretPeriod) < LiquidTabTuning.caretPeriod * 0.5)
        return LiquidTabPose(
            phase: phase,
            barX: layout.barX,
            barY: LiquidTabTuning.barY,
            barWidth: layout.barWidth,
            barHeight: LiquidTabTuning.barHeight,
            blobLeft: blobL,
            blobRight: blobR,
            blobHeight: {
                let ratio = rest > 1 ? (blobR - blobL) / rest : 1
                let thin = configuration.reduceMotion ? 1 : max(0.78, 1 - max(0, ratio - 1) * 0.28)
                return height.value * thin
            }(),
            blobOpacity: phase == .tabs || phase == .back ? (configuration.reduceMotion ? crossfade.value : 1) : max(0, 1 - searchP * 1.4),
            selectedIndex: selectedIndex,
            searchProgress: searchP,
            chevronOpacity: LiquidTabMath.easeOut(LiquidTabMath.clamp01((searchP - 0.28) / 0.42)),
            chevronScale: LiquidTabMath.lerp(LiquidTabTuning.enterScale, 1, LiquidTabMath.clamp01((searchP - 0.28) / 0.42)),
            chevronX: layout.barX + 22 - (1 - LiquidTabMath.clamp01((searchP - 0.28) / 0.42)) * 14,
            fieldOpacity: LiquidTabMath.easeOut(LiquidTabMath.clamp01((searchP - 0.46) / 0.40)),
            caretOn: caret,
            typedPlaceholder: query.isEmpty ? typed : query,
            suggestionsProgress: sheet.value,
            refraction: refractionSpring.value * configuration.refractionStrength,
            badgeScale: LiquidTabMath.lerp(LiquidTabTuning.enterScale, 1, badge.value),
            badgeOpacity: badge.value,
            badgeCount: badgeCount,
            tabOpacity: opacities,
            tabOffsetX: offsets,
            tabScale: scales,
            pressScale: presses,
            iconBounce: bounces,
            reduceMotion: configuration.reduceMotion,
            dark: dark
        )
    }

    public var accessibilityValue: String {
        switch phase {
        case .tabs, .back:
            let tab = tabs[selectedIndex]
            return LiquidTabMath.accessibilityTabLabel(
                title: tab.title,
                index: selectedIndex,
                count: count,
                selected: true,
                badge: tab.badge
            )
        case .morphing:
            return "Opening search"
        case .search:
            let typed = pose.typedPlaceholder
            return typed.isEmpty ? "Search" : "Search, \(typed)"
        }
    }

    public mutating func apply(_ configuration: LiquidTabBarConfiguration) {
        let next = configuration.clamped()
        let oldCount = count
        self.configuration = next
        if next.tabs.count != oldCount {
            press = Array(repeating: WhimsySpring(value: 1, stiffness: LiquidTabTuning.stiffness(response: 0.18), dampingRatio: 1), count: next.tabs.count)
            bounce = Array(repeating: WhimsySpring(value: 1, stiffness: LiquidTabTuning.stiffness(response: 0.28), dampingRatio: 0.82), count: next.tabs.count)
        }
        selectedIndex = min(selectedIndex, next.tabs.count - 1)
        retuneSprings()
        seatBlob(animated: false)
        syncBadge()
    }

    public mutating func setReduceMotion(_ on: Bool) {
        configuration.reduceMotion = on
    }

    public mutating func setQuery(_ text: String) {
        query = text
    }

    @discardableResult
    public mutating func setBadge(tab id: String, count: Int?) -> [LiquidTabEvent] {
        guard let index = configuration.tabs.firstIndex(where: { $0.id == id }) else { return [] }
        var item = configuration.tabs[index]
        let clamped = count.map { min(max($0, 0), LiquidTabTuning.maxBadge) }
        item.badge = (clamped ?? 0) == 0 ? nil : clamped
        configuration.tabs[index] = item
        return syncBadge()
    }

    @discardableResult
    public mutating func pressDown(index: Int) -> [LiquidTabEvent] {
        guard phase == .tabs, index >= 0, index < count else { return [] }
        pressIndex = index
        press[index].velocity -= 2.4
        return []
    }

    @discardableResult
    public mutating func pressUp(index: Int, dragged: Bool) -> [LiquidTabEvent] {
        defer { pressIndex = nil }
        guard !dragged else { return [] }
        return select(index)
    }

    @discardableResult
    public mutating func select(_ index: Int) -> [LiquidTabEvent] {
        guard index >= 0, index < count else { return [] }
        if tabs[index].isSearch && configuration.searchEnabled {
            return openSearch()
        }
        guard phase == .tabs || phase == .back else { return [] }
        if phase == .back { return [] }
        let changed = index != selectedIndex
        previousIndex = selectedIndex
        selectedIndex = index
        dampingNow = configuration.springDamping
        if configuration.reduceMotion {
            crossfade.snap(to: 0)
            crossfade.velocity = 0
            seatBlob(animated: false)
        } else {
            aimBlob(toward: index, leadingFaster: true)
            squashArmed = changed
            if changed {
                bounce[index].velocity += 3.2
                refractionSpring.snap(to: 1)
            }
        }
        var events: [LiquidTabEvent] = []
        if changed {
            events.append(.selected(index))
            if configuration.haptics { events.append(.haptic) }
        }
        pendingSelect = nil
        return events
    }

    @discardableResult
    public mutating func openSearch() -> [LiquidTabEvent] {
        guard configuration.searchEnabled else { return [] }
        guard phase == .tabs else { return [] }
        phase = .morphing
        morphFromSearch = true
        morphElapsed = 0
        typeElapsed = 0
        typedCount = 0
        query = ""
        refractionSpring.snap(to: 1)
        var events: [LiquidTabEvent] = [.searchOpened]
        if configuration.haptics { events.append(.haptic) }
        return events
    }

    @discardableResult
    public mutating func closeSearch() -> [LiquidTabEvent] {
        guard phase == .search || phase == .morphing else { return [] }
        phase = .back
        morphElapsed = 0
        typedCount = 0
        query = ""
        var events: [LiquidTabEvent] = [.searchClosed]
        if configuration.haptics { events.append(.haptic) }
        return events
    }

    public mutating func dragBegan(x: Double) {
        guard phase == .tabs else { return }
        dragging = true
        dragOriginX = x
        dragLastX = x
        dragVelocity = 0
        followFinger(x)
    }

    public mutating func dragMoved(x: Double, dt: Double) {
        guard dragging else { return }
        if dt > 1e-6 {
            dragVelocity = (x - dragLastX) / dt
        }
        dragLastX = x
        followFinger(x)
    }

    @discardableResult
    public mutating func dragEnded() -> [LiquidTabEvent] {
        guard dragging else { return [] }
        dragging = false
        let layout = Self.layout(config: configuration, morph: 0)
        let center = (left.value + right.value) / 2
        let projected = center + LiquidTabMath.project(dragVelocity)
        var index = LiquidTabMath.nearestTab(x: projected, barX: layout.barX, barWidth: layout.barWidth, count: count)
        let released = LiquidTabMath.nearestTab(x: dragLastX, barX: layout.barX, barWidth: layout.barWidth, count: count)
        if configuration.searchEnabled, released < count, tabs[released].isSearch {
            dampingNow = LiquidTabTuning.flickDamping
            aimBlob(toward: selectedIndex, leadingFaster: false)
            left.velocity = dragVelocity
            right.velocity = dragVelocity
            return openSearch()
        }
        if index < count, tabs[index].isSearch {
            index = max(0, index - 1)
        }
        dampingNow = LiquidTabTuning.flickDamping
        previousIndex = selectedIndex
        let changed = index != selectedIndex
        selectedIndex = index
        if configuration.reduceMotion {
            seatBlob(animated: false)
        } else {
            aimBlob(toward: index, leadingFaster: true)
            left.velocity = dragVelocity
            right.velocity = dragVelocity
            bounce[index].velocity += 2.4
            squashArmed = true
        }
        var events: [LiquidTabEvent] = []
        if changed {
            events.append(.selected(index))
            if configuration.haptics { events.append(.haptic) }
        }
        return events
    }

    @discardableResult
    public mutating func step(_ dt: Double) -> [LiquidTabEvent] {
        guard dt > 0, dt.isFinite else { return [] }
        let step = min(dt, WhimsySpring.maxFrame)
        elapsed += step
        caretElapsed += step
        let events: [LiquidTabEvent] = []

        if dragging {
            // Finger owns the edges. Springs stay seated on the current values.
        } else {
            left.step(toward: leftTarget, dt: step)
            right.step(toward: rightTarget, dt: step)
            if !configuration.reduceMotion {
                let layout = Self.layout(config: configuration, morph: morph.value)
                let rest = LiquidTabMath.blobWidth(barWidth: layout.barWidth, count: count)
                let constrained = LiquidTabMath.constrainEdges(left: left.value, right: right.value, restWidth: rest, stretch: configuration.blobStretch)
                left.value = constrained.left
                right.value = constrained.right
            }
            let arrived = left.isSettled(at: leftTarget, tolerance: 0.45) && right.isSettled(at: rightTarget, tolerance: 0.45)
            if squashArmed && arrived && phase == .tabs && !configuration.reduceMotion {
                height.velocity -= 22
                squashArmed = false
            }
            height.step(toward: LiquidTabTuning.blobHeight, dt: step)
        }

        stepMorph(step)
        chevron.step(toward: (phase == .search || phase == .morphing) ? 1 : 0, dt: step)
        let sheetTarget = phase == .search && typedCount >= LiquidTabTuning.typedPlaceholder.count ? 1.0 : 0.0
        if phase == .back {
            sheet.stiffness = LiquidTabTuning.stiffness(response: 0.18)
            sheet.dampingRatio = 1
        } else {
            sheet.stiffness = LiquidTabTuning.stiffness(response: LiquidTabTuning.sheetResponse)
            sheet.dampingRatio = LiquidTabTuning.sheetDamping
        }
        sheet.step(toward: configuration.reduceMotion ? (phase == .search ? 1 : 0) : sheetTarget, dt: step)
        badge.step(toward: badgeCount > 0 ? 1 : 0, dt: step)
        refractionSpring.step(toward: 0, dt: step)
        crossfade.step(toward: 1, dt: step)
        for i in 0..<count {
            let pressTarget = pressIndex == i ? LiquidTabTuning.pressScale : 1
            press[i].step(toward: pressTarget, dt: step)
            bounce[i].step(toward: 1, dt: step)
        }

        if phase == .morphing && morph.value > 0.98 {
            phase = .search
            morph.snap(to: 1)
        }
        if phase == .back && morph.value < 0.02 {
            phase = .tabs
            morph.snap(to: 0)
            seatBlob(animated: false)
        }
        if phase == .search {
            typeElapsed += step
            let next = min(LiquidTabTuning.typedPlaceholder.count, Int(typeElapsed / LiquidTabTuning.typeInterval))
            typedCount = next
        }
        _ = events
        return events
    }

    public var leadingEdge: Double { left.value }
    public var trailingEdge: Double { right.value }
    public var leadingVelocity: Double { left.velocity }
    public var trailingVelocity: Double { right.velocity }
    public var leftEdge: Double { left.value }
    public var rightEdge: Double { right.value }
    public var leftVelocity: Double { left.velocity }
    public var rightVelocity: Double { right.velocity }
    public var blobWidth: Double { right.value - left.value }

    // MARK: - Private

    private var resolvedDark: Bool {
        switch configuration.background {
        case .light: return false
        case .dark: return true
        case .auto: return false
        }
    }

    private static func layout(config: LiquidTabBarConfiguration, morph: Double) -> (barX: Double, barWidth: Double) {
        let t = LiquidTabMath.clamp01(morph)
        let width = LiquidTabMath.lerp(LiquidTabTuning.tabsBarWidth, LiquidTabTuning.searchBarWidth, t)
        let x = (LiquidTabTuning.sceneWidth - width) / 2
        return (x, width)
    }

    private mutating func retuneSprings() {
        let k = LiquidTabTuning.stiffness(response: configuration.springResponse)
        left.stiffness = k
        right.stiffness = k
        left.dampingRatio = dampingNow
        right.dampingRatio = dampingNow
        height.stiffness = k
        height.dampingRatio = configuration.springDamping
    }

    private mutating func seatBlob(animated: Bool) {
        let layout = Self.layout(config: configuration, morph: morph.value)
        let edges = LiquidTabMath.restEdges(index: selectedIndex, barX: layout.barX, barWidth: layout.barWidth, count: count)
        leftTarget = edges.left
        rightTarget = edges.right
        if !animated {
            left.snap(to: edges.left)
            right.snap(to: edges.right)
            height.snap(to: LiquidTabTuning.blobHeight)
        }
    }

    private mutating func aimBlob(toward index: Int, leadingFaster: Bool) {
        let layout = Self.layout(config: configuration, morph: 0)
        let edges = LiquidTabMath.restEdges(index: index, barX: layout.barX, barWidth: layout.barWidth, count: count)
        leftTarget = edges.left
        rightTarget = edges.right
        let goingRight = edges.left + edges.right > left.value + right.value
        let stretch = configuration.reduceMotion ? 0 : configuration.blobStretch
        let leadR = leadingFaster ? LiquidTabMath.leadingResponse(response: configuration.springResponse, stretch: stretch) : configuration.springResponse
        let trailR = leadingFaster ? LiquidTabMath.trailingResponse(response: configuration.springResponse, stretch: stretch) : configuration.springResponse
        if configuration.reduceMotion {
            left.stiffness = LiquidTabTuning.stiffness(response: configuration.springResponse)
            right.stiffness = left.stiffness
            left.dampingRatio = 1
            right.dampingRatio = 1
        } else if goingRight {
            right.stiffness = LiquidTabTuning.stiffness(response: leadR)
            left.stiffness = LiquidTabTuning.stiffness(response: trailR)
            right.dampingRatio = dampingNow
            left.dampingRatio = dampingNow
        } else {
            left.stiffness = LiquidTabTuning.stiffness(response: leadR)
            right.stiffness = LiquidTabTuning.stiffness(response: trailR)
            left.dampingRatio = dampingNow
            right.dampingRatio = dampingNow
        }
        if !configuration.reduceMotion {
            height.velocity -= 18
        }
    }

    private mutating func followFinger(_ x: Double) {
        let layout = Self.layout(config: configuration, morph: 0)
        let center = LiquidTabMath.draggedCenter(fingerX: x, barX: layout.barX, barWidth: layout.barWidth, count: count)
        let width = LiquidTabMath.blobWidth(barWidth: layout.barWidth, count: count)
        left.snap(to: center - width / 2)
        right.snap(to: center + width / 2)
        leftTarget = left.value
        rightTarget = right.value
    }

    private mutating func stepMorph(_ dt: Double) {
        morphElapsed += dt
        let target: Double
        switch phase {
        case .tabs: target = 0
        case .morphing, .search: target = 1
        case .back: target = 0
        }
        if configuration.reduceMotion {
            // Fade, do not stretch. Critically damped, no overshoot.
            morph.dampingRatio = 1
            morph.stiffness = LiquidTabTuning.stiffness(response: LiquidTabTuning.searchFadeDuration)
        } else {
            morph.dampingRatio = LiquidTabTuning.sheetDamping
            morph.stiffness = LiquidTabTuning.stiffness(response: LiquidTabTuning.sheetResponse)
        }
        morph.step(toward: target, dt: dt)
        morph.value = LiquidTabMath.clamp01(morph.value)
    }

    @discardableResult
    private mutating func syncBadge() -> [LiquidTabEvent] {
        let next = configuration.tabs.compactMap(\.badge).max() ?? 0
        let changed = next != badgeCount
        badgeCount = next
        if configuration.reduceMotion {
            badge.snap(to: next > 0 ? 1 : 0)
        }
        return changed ? [.badgeChanged(next)] : []
    }
}

/// Scripted preview. `dt` is 1/60 s so both ports share a frame.
public enum LiquidTabReel {
    public static let dt = 1.0 / 60.0
    public static let motionFrames = 620
    public static let reduceSpan = 70

    public static let stills: [LiquidTabStill] = [
        LiquidTabStill(name: "Home over ocean", frame: 8),
        LiquidTabStill(name: "Blob mid-stretch", frame: 37),
        LiquidTabStill(name: "Long jump stretch", frame: 163),
        LiquidTabStill(name: "Alerts badge", frame: 148),
        LiquidTabStill(name: "Rubber-band drag", frame: 248),
        LiquidTabStill(name: "Search morph", frame: 306),
        LiquidTabStill(name: "Sunset suggestions", frame: 400),
        LiquidTabStill(name: "Dark mode", frame: 500),
        LiquidTabStill(name: "Settings panel", frame: 560),
    ]

    public static var reduceStart: Int { motionFrames }
    public static var totalFrames: Int { motionFrames + reduceSpan }
    public static var duration: Double { Double(totalFrames) * dt }

    public static func frameCount(_ time: Double) -> Int {
        guard time.isFinite, time > 0 else { return 0 }
        return Int((time / dt + 0.5).rounded(.down))
    }

    public static func model(at time: Double) -> LiquidTabModel {
        model(atFrame: frameCount(time))
    }

    public static func model(atFrame frame: Int) -> LiquidTabModel {
        if frame >= reduceStart { return reduceModel(local: frame - reduceStart) }
        return motionModel(steps: max(0, frame))
    }

    public static func showsSettings(atFrame frame: Int) -> Bool {
        frame >= 540 && frame < reduceStart
    }

    public static func showsDark(atFrame frame: Int) -> Bool {
        frame >= 470 && frame < 540
    }

    private static func motionModel(steps: Int) -> LiquidTabModel {
        var model = LiquidTabModel()
        for frame in 0..<max(0, steps) {
            apply(frame: frame, to: &model)
            _ = model.step(dt)
        }
        return model
    }

    private static func reduceModel(local: Int) -> LiquidTabModel {
        var config = LiquidTabBarConfiguration.default
        config.reduceMotion = true
        var model = LiquidTabModel(configuration: config)
        for frame in 0..<max(0, local) {
            if frame == 8 { _ = model.select(1) }
            if frame == 28 { _ = model.openSearch() }
            if frame == 60 { _ = model.closeSearch() }
            _ = model.step(dt)
        }
        return model
    }

    private static func apply(frame: Int, to model: inout LiquidTabModel) {
        switch frame {
        case 30:
            _ = model.select(1) // Home → Saved
        case 78:
            _ = model.select(2)
        case 112:
            _ = model.select(3) // Alerts with badge
        case 156:
            _ = model.select(0) // start a long jump, then retarget
        case 162:
            _ = model.select(3) // mid-flight retarget Home → Alerts
        case 210:
            _ = model.select(0)
        case 228:
            let home = LiquidTabMath.tabCenterX(
                index: 0,
                barX: (LiquidTabTuning.sceneWidth - LiquidTabTuning.tabsBarWidth) / 2,
                barWidth: LiquidTabTuning.tabsBarWidth,
                count: 5
            )
            model.dragBegan(x: home)
        case 229...258:
            let t = Double(frame - 228) / 30
            let home = LiquidTabMath.tabCenterX(
                index: 0,
                barX: (LiquidTabTuning.sceneWidth - LiquidTabTuning.tabsBarWidth) / 2,
                barWidth: LiquidTabTuning.tabsBarWidth,
                count: 5
            )
            model.dragMoved(x: LiquidTabMath.lerp(home, home - 150, t), dt: dt)
        case 259:
            _ = model.dragEnded()
        case 300:
            _ = model.select(4)
        case 450:
            _ = model.closeSearch()
        case 470:
            var dark = model.configuration
            dark.background = .dark
            model.apply(dark)
        case 540:
            var light = model.configuration
            light.background = .light
            model.apply(light)
        default:
            break
        }
    }
}

public struct LiquidTabStill: Equatable, Sendable {
    public var name: String
    public var frame: Int
    public init(name: String, frame: Int) {
        self.name = name
        self.frame = frame
    }
}
