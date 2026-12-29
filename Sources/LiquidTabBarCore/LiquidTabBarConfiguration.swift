import Foundation

/// One tab. `badge` is a count; nil or 0 hides the badge. `isSearch` marks the
/// trailing search control that morphs the bar into a field.
public struct LiquidTabItem: Equatable, Sendable, Codable, Identifiable, Hashable {
    public var id: String
    public var symbol: String
    public var title: String
    public var badge: Int?
    public var isSearch: Bool

    public init(id: String, symbol: String, title: String, badge: Int? = nil, isSearch: Bool = false) {
        self.id = id
        self.symbol = symbol
        self.title = title
        self.badge = badge
        self.isSearch = isSearch
    }

    public func clamped() -> LiquidTabItem {
        var copy = self
        if let badge {
            copy.badge = min(max(badge, 0), LiquidTabTuning.maxBadge)
            if copy.badge == 0 { copy.badge = nil }
        }
        if copy.id.isEmpty { copy.id = copy.title.isEmpty ? "tab" : copy.title.lowercased() }
        if copy.title.isEmpty { copy.title = "Tab" }
        if copy.symbol.isEmpty { copy.symbol = "circle" }
        return copy
    }
}

public enum LiquidTabBackground: String, Equatable, Sendable, Codable, CaseIterable {
    case light
    case dark
    case auto
}

/// Caller-facing knobs. Sendable, Equatable and Codable so a settings panel
/// can round-trip the same values the bar draws.
public struct LiquidTabBarConfiguration: Equatable, Sendable, Codable {
    public var tabs: [LiquidTabItem]
    public var tint: LiquidTabRGB
    public var glassThickness: Double
    public var glassBlur: Double
    public var refractionStrength: Double
    public var blobStretch: Double
    public var springResponse: Double
    public var springDamping: Double
    public var showsLabels: Bool
    public var background: LiquidTabBackground
    public var searchEnabled: Bool
    public var haptics: Bool
    public var reduceMotion: Bool

    public init(
        tabs: [LiquidTabItem] = LiquidTabTuning.defaultTabs,
        tint: LiquidTabRGB = LiquidTabTuning.defaultTint,
        glassThickness: Double = LiquidTabTuning.defaultGlassThickness,
        glassBlur: Double = LiquidTabTuning.defaultGlassBlur,
        refractionStrength: Double = LiquidTabTuning.defaultRefraction,
        blobStretch: Double = LiquidTabTuning.defaultBlobStretch,
        springResponse: Double = LiquidTabTuning.defaultSpringResponse,
        springDamping: Double = LiquidTabTuning.defaultSpringDamping,
        showsLabels: Bool = true,
        background: LiquidTabBackground = .auto,
        searchEnabled: Bool = true,
        haptics: Bool = true,
        reduceMotion: Bool = false
    ) {
        self.tabs = tabs
        self.tint = tint
        self.glassThickness = glassThickness
        self.glassBlur = glassBlur
        self.refractionStrength = refractionStrength
        self.blobStretch = blobStretch
        self.springResponse = springResponse
        self.springDamping = springDamping
        self.showsLabels = showsLabels
        self.background = background
        self.searchEnabled = searchEnabled
        self.haptics = haptics
        self.reduceMotion = reduceMotion
    }

    public static let `default` = LiquidTabBarConfiguration()

    /// Values the model actually uses. Counts, springs and glass all clamp here.
    public func clamped() -> LiquidTabBarConfiguration {
        var copy = self
        var items = tabs.map { $0.clamped() }
        if items.count < 2 {
            items = LiquidTabTuning.defaultTabs
        }
        if items.count > 6 {
            items = Array(items.prefix(6))
        }
        if !searchEnabled {
            items = items.map { item in
                var tab = item
                tab.isSearch = false
                return tab
            }
        } else if !items.contains(where: \.isSearch) {
            items[items.count - 1].isSearch = true
        }
        copy.tabs = items
        copy.tint = tint.clamped()
        copy.glassThickness = LiquidTabMath.clamp(glassThickness, LiquidTabTuning.minGlassThickness, LiquidTabTuning.maxGlassThickness)
        copy.glassBlur = LiquidTabMath.clamp(glassBlur, LiquidTabTuning.minGlassBlur, LiquidTabTuning.maxGlassBlur)
        copy.refractionStrength = LiquidTabMath.clamp(refractionStrength, LiquidTabTuning.minRefraction, LiquidTabTuning.maxRefraction)
        copy.blobStretch = LiquidTabMath.clamp(blobStretch, LiquidTabTuning.minBlobStretch, LiquidTabTuning.maxBlobStretch)
        copy.springResponse = LiquidTabMath.clamp(springResponse, LiquidTabTuning.minSpringResponse, LiquidTabTuning.maxSpringResponse)
        copy.springDamping = LiquidTabMath.clamp(springDamping, LiquidTabTuning.minSpringDamping, LiquidTabTuning.maxSpringDamping)
        return copy
    }

    public var searchIndex: Int? {
        clamped().tabs.firstIndex(where: \.isSearch)
    }
}
