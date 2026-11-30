import Foundation

/// Shared numbers for the gift capsule. The SwiftUI view, the tests and
/// `webports/giftcoincapsule-core.mjs` all read these; the web port copies the values.
public enum GiftCoinTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    /// SplitMix64 seed for the drop jitter. A caller can pass another.
    public static let defaultSeed: UInt64 = 0xC0FFEE
    public static let maxCoins = 6
    public static let minimumValue = 1
    public static let maximumValue = 999

    public static let coinRadius = 16.0
    public static let stackPitch = 29.0
    public static let gravity = 2400.0
    public static let floorRestitution = 0.38
    public static let wallRestitution = 0.32
    public static let coinRestitution = 0.34
    public static let friction = 0.42
    /// A contact slower than this sticks and takes its stack slot.
    public static let settleSpeed = 96.0
    /// A coin that is still flying after this long is seated, so a gift cannot wait on a stuck body.
    public static let maxFlight = 2.4
    public static let initialDrop = 20.0
    public static let speedCap = 4000.0

    public static let maxFrame = 0.1
    public static let substep = 1.0 / 240.0

    public static let capsuleWidth = 132.0
    public static let capsuleHeight = 240.0
    public static let capsuleCenter = Vec2(195, 392)
    public static var capsuleX: Double { capsuleCenter.x - capsuleWidth / 2 }
    public static var capsuleY: Double { capsuleCenter.y - capsuleHeight / 2 }
    /// How far a coin centre may sit from the capsule axis. Narrower than the glass, so the bowl still contains it.
    public static let wallLimit = 36.0
    public static var innerLeft: Double { capsuleCenter.x - wallLimit }
    public static var innerRight: Double { capsuleCenter.x + wallLimit }
    /// Coin-centre y of the bottom slot. The glass floor is the bowl under this.
    public static let floorY = 470.0
    /// Coin-centre y at the moment Add lets go. Above the mouth.
    public static let spawnY = 210.0

    public static let sealStiffness = 80.0
    public static let sealDamping = 0.42
    public static let flipDuration = 0.84
    public static let crossfadeDuration = 0.28
    public static let totalStiffness = 110.0
    public static let totalDamping = 0.82
    public static let totalKick = 6.0
    public static let ribbonOmega = 5.2
    /// Flip angle, in radians, at the thin edge-on moment.
    public static let flipAngle = 1.05
    public static let revealSpawn = 0.5

    public static let cardWidth = 300.0
    public static let cardHeight = 176.0
    public static let cardCenter = Vec2(195, 404)
    public static let cardRadius = 22.0

    public static let confettiCount = 14
    public static let confettiLife = 1.15
    public static let confettiGravity = 720.0
    /// Mixed into the model seed so the burst does not depend on how many coins were rolled.
    public static let confettiSalt: UInt64 = 0xA5A5_C0FF

    /// 1 June 2027, 00:00 UTC. The gallery and the reel use this so the label matches the web port.
    public static let demoUnlockUnix: Double = 1_811_808_000
    public static var demoUnlockDate: Date { Date(timeIntervalSince1970: demoUnlockUnix) }

    public static let addButton = GiftRect(x: 46, y: 690, width: 140, height: 52)
    public static let giftButton = GiftRect(x: 204, y: 690, width: 140, height: 52)

    public static let wordmark = "CAPSULE"
    public static let caption = "A GIFT IN GLASS"
    public static let recipient = "For you"
    public static let addLabel = "Add"
    public static let giftLabel = "Gift"
    public static let unlockPrefix = "Unlocks"

    public static let wordmarkY = 108.0
    public static let captionY = 138.0
    public static let totalY = 196.0

    public static let backgroundTop = GiftRGB(0.973, 0.953, 0.918)
    public static let backgroundBottom = GiftRGB(0.902, 0.871, 0.816)
    public static let glassInner = GiftRGB(0.97, 0.985, 1.0)
    public static let glassOuter = GiftRGB(0.74, 0.84, 0.90)
    public static let glassEdge = GiftRGB(1, 1, 1)
    public static let glassShade = GiftRGB(0.55, 0.66, 0.75)
    public static let gold = GiftRGB(0.93, 0.74, 0.30)
    public static let goldDeep = GiftRGB(0.62, 0.40, 0.10)
    public static let goldBright = GiftRGB(1.0, 0.92, 0.62)
    public static let ink = GiftRGB(0.18, 0.14, 0.10)
    public static let ribbonRed = GiftRGB(0.70, 0.16, 0.22)
    public static let ribbonDeep = GiftRGB(0.45, 0.08, 0.12)
    public static let card = GiftRGB(0.992, 0.976, 0.952)
    public static let cardInk = GiftRGB(0.16, 0.13, 0.10)
    public static let muted = GiftRGB(0.45, 0.40, 0.34)
    public static let buttonInk = GiftRGB(0.18, 0.15, 0.12)
    public static let buttonGift = GiftRGB(0.86, 0.66, 0.22)
    public static let cream = GiftRGB(0.96, 0.94, 0.88)
    public static let navy = GiftRGB(0.18, 0.28, 0.42)

    public static let accessibilityLabel = "Gift coin capsule"
    public static let accessibilityHint = "Adds a coin, or seals the capsule into a gift card."
    public static let sealedHint = "The gift card is sealed."
    public static let addCoinAction = "Add coin"
    public static let giftAction = "Gift"

    public static let sampleValues = [5, 10, 25, 50, 10, 5]

    public static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    public static func money(_ amount: Int) -> String { "$\(amount)" }

    /// `1 Jun 2027`. Gregorian, UTC, English abbreviations, so the web port can print the same line.
    public static func unlockText(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        if let utc = TimeZone(secondsFromGMT: 0) {
            calendar.timeZone = utc
        }
        let day = calendar.component(.day, from: date)
        let monthIndex = calendar.component(.month, from: date) - 1
        let year = calendar.component(.year, from: date)
        let month = months[min(max(monthIndex, 0), months.count - 1)]
        return "\(day) \(month) \(year)"
    }

    public static func clampValue(_ value: Int) -> Int {
        min(max(value, minimumValue), maximumValue)
    }
}

/// The next coin the Add button drops. Faces cycle crest, wreath, star, numeral.
public enum GiftCoinCatalog {
    public static func coin(index: Int) -> Coin {
        let i = max(index, 0)
        let faces = CoinFace.allCases
        let face = faces[i % faces.count]
        let value = GiftCoinTuning.sampleValues[i % GiftCoinTuning.sampleValues.count]
        return Coin(id: i + 1, face: face, value: value)
    }
}

/// One face stamped on a coin. The raw value is the drawing index.
public enum CoinFace: Int, CaseIterable, Equatable, Hashable, Sendable {
    case crest = 0
    case wreath
    case star
    case numeral

    public var name: String {
        switch self {
        case .crest: "Crest"
        case .wreath: "Wreath"
        case .star: "Star"
        case .numeral: "Numeral"
        }
    }
}

/// A coin the capsule can hold. `value` is a whole-dollar amount. The model clamps it to 1…999.
public struct Coin: Equatable, Hashable, Sendable, Identifiable {
    public var id: Int
    public var face: CoinFace
    public var value: Int

    public init(id: Int, face: CoinFace, value: Int) {
        self.id = id
        self.face = face
        self.value = value
    }
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct GiftRGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// A rectangle in scene points, y down.
public struct GiftRect: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }

    public func contains(_ point: Vec2) -> Bool {
        point.x >= x && point.x <= x + width && point.y >= y && point.y <= y + height
    }
}
