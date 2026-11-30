import Foundation
import Testing
@testable import GiftCoinCapsuleCore

private func run(_ model: inout GiftCoinModel, seconds: Double) {
    let steps = Int((seconds / GiftCoinReel.dt).rounded(.down))
    for _ in 0..<max(0, steps) {
        _ = model.step(GiftCoinReel.dt)
    }
}

private func untilSettled(_ model: inout GiftCoinModel, count: Int) -> Bool {
    for _ in 0..<360 {
        if model.settledCount >= count && model.draws.allSatisfy(\.settled) { return true }
        _ = model.step(GiftCoinReel.dt)
    }
    return model.settledCount >= count
}

@Suite("Drop") struct GiftCoinDropTests {
    @Test func anEmptyCapsuleSitsStill() {
        let model = GiftCoinModel()
        #expect(model.phase == .filling)
        #expect(model.coins.isEmpty)
        #expect(model.landedTotal == 0)
        #expect(model.shownTotal == 0)
        #expect(model.readout == "$0")
        #expect(model.seal == 0)
        #expect(model.flip == 0)
        #expect(model.pose.lidWidth == 0)
        #expect(model.pose.cardOpacity == 0)
        #expect(model.pose.width == GiftCoinTuning.capsuleWidth)
        #expect(model.pose.height == GiftCoinTuning.capsuleHeight)
        #expect(!model.canGift)
        #expect(model.canAdd)
        #expect(!model.needsClock)
        #expect(model.accessibilityValue == "Empty. Unlocks 1 Jun 2027.")
        #expect(model.ribbon == 0)
    }

    @Test func aCoinFallsBouncesSpinsAndLands() {
        var model = GiftCoinModel()
        let coin = GiftCoinCatalog.coin(index: 0)
        #expect(model.addCoin(coin) == [])
        #expect(model.draws[0].y == GiftCoinTuning.spawnY)
        #expect(abs(model.draws[0].x - GiftCoinTuning.capsuleCenter.x) <= 10)
        #expect(model.draws[0].face == CoinFace.crest.rawValue)
        #expect(model.draws[0].value == 5)
        let born = model.draws[0].rotation
        var sawUpward = false
        var sawRise = false
        var lowPoint = model.draws[0].y
        var spun = false
        for _ in 0..<240 {
            _ = model.step(GiftCoinReel.dt)
            let coin = model.draws[0]
            #expect(coin.x >= GiftCoinTuning.innerLeft - 1e-9)
            #expect(coin.x <= GiftCoinTuning.innerRight + 1e-9)
            #expect(coin.y <= GiftCoinTuning.floorY + 1e-6)
            #expect(coin.y >= GiftCoinTuning.spawnY - 1)
            if coin.vy < -1 { sawUpward = true }
            if coin.y > lowPoint { lowPoint = coin.y }
            if sawUpward && coin.y < lowPoint - 8 { sawRise = true }
            if abs(coin.rotation - born) > 0.15 { spun = true }
            if coin.foreshorten < 0.98 { spun = true }
            if coin.settled { break }
        }
        #expect(sawUpward)
        #expect(sawRise)
        #expect(spun)
        #expect(model.settledCount == 1)
        #expect(model.landedTotal == 5)
        #expect(model.draws[0].y == GiftCoinTuning.floorY)
        #expect(model.draws[0].x == GiftCoinTuning.capsuleCenter.x)
        #expect(model.draws[0].vy == 0)
        run(&model, seconds: 1.2)
        #expect(abs(model.shownTotal - 5) < 0.05)
        #expect(model.readout == "$5")
        #expect(model.accessibilityValue == "$5 inside, 1 of 1 coins. Unlocks 1 Jun 2027.")
    }

    @Test func theNextCoinStacksAboveTheFirst() {
        var model = GiftCoinModel(seed: 11)
        #expect(model.addCoin(GiftCoinCatalog.coin(index: 0)) == [])
        #expect(untilSettled(&model, count: 1))
        let events = model.addCoin(GiftCoinCatalog.coin(index: 1))
        #expect(events == [])
        #expect(untilSettled(&model, count: 2))
        let draws = model.draws.sorted { $0.slot < $1.slot }
        #expect(draws[0].slot == 0)
        #expect(draws[1].slot == 1)
        #expect(abs((draws[0].y - draws[1].y) - GiftCoinTuning.stackPitch) < 1e-9)
        #expect(draws[1].y < draws[0].y)
        #expect(model.landedTotal == 15)
        #expect(draws[1].face == CoinFace.wreath.rawValue)
        #expect(draws[1].value == 10)
    }

    @Test func theSameSeedReplaysAndAnotherSeedDoesNot() {
        var left = GiftCoinModel(seed: 42)
        var right = GiftCoinModel(seed: 42)
        var other = GiftCoinModel(seed: 99)
        #expect(left.addCoin(GiftCoinCatalog.coin(index: 2)) == right.addCoin(GiftCoinCatalog.coin(index: 2)))
        _ = other.addCoin(GiftCoinCatalog.coin(index: 2))
        #expect(left.draws[0].x != other.draws[0].x || left.draws[0].rotation != other.draws[0].rotation)
        for _ in 0..<48 {
            _ = left.step(GiftCoinReel.dt)
            _ = right.step(GiftCoinReel.dt)
            #expect(left.draws[0].x == right.draws[0].x)
            #expect(left.draws[0].y == right.draws[0].y)
            #expect(left.draws[0].rotation == right.draws[0].rotation)
            #expect(left.shownTotal == right.shownTotal)
        }
        #expect(left == right)
        #expect(GiftCoinReel.model(atFrame: 40) == GiftCoinReel.model(atFrame: 40))
    }

    @Test func countsClampAndAFullCapsuleRefusesAnother() {
        var model = GiftCoinModel()
        let bogus = Coin(id: 7, face: .star, value: 0)
        #expect(model.addCoin(bogus) == [])
        #expect(model.coins[0].value == 1)
        var rich = GiftCoinModel()
        _ = rich.addCoin(Coin(id: 8, face: .numeral, value: 5_000))
        #expect(rich.coins[0].value == GiftCoinTuning.maximumValue)
        var full = GiftCoinModel(reduceMotion: true)
        for index in 0..<GiftCoinTuning.maxCoins {
            let events = full.addCoin(GiftCoinCatalog.coin(index: index))
            #expect(events == [.landed(index + 1)])
        }
        #expect(full.coins.count == 6)
        #expect(full.canAdd == false)
        #expect(full.addCoin(Coin(id: 99, face: .crest, value: 5)) == [])
        #expect(full.setCoins([GiftCoinCatalog.coin(index: 0)]).isEmpty)
        #expect(full.settledCount == 6)
        let again = full.addCoin(GiftCoinCatalog.coin(index: 0))
        #expect(again.isEmpty)
        #expect(full.allTotal == 5 + 10 + 25 + 50 + 10 + 5)
    }

    @Test func aLongFrameOnlyAdvancesByTheCap() {
        var model = GiftCoinModel()
        _ = model.step(.nan)
        _ = model.step(0)
        _ = model.step(-0.2)
        #expect(model.elapsed == 0)
        _ = model.addCoin(GiftCoinCatalog.coin(index: 0))
        let dropped = model
        _ = model.step(.nan)
        #expect(model == dropped)
        _ = model.step(1)
        #expect(abs(model.elapsed - GiftCoinTuning.maxFrame) < 1e-12)
        #expect(model.draws[0].y > GiftCoinTuning.spawnY)
        #expect(model.draws[0].y < GiftCoinTuning.spawnY + 80)
        #expect(!model.draws[0].settled)
    }
}

@Suite("Seal") struct GiftCoinSealTests {
    @Test func giftingAnEmptyCapsuleDoesNothing() {
        var model = GiftCoinModel()
        #expect(model.gift() == [])
        #expect(model.phase == .filling)
        _ = model.step(0.5)
        #expect(model.phase == .filling)
        #expect(model.seal == 0)
    }

    @Test func theCapsOvershootThenTheCardAndConfettiAppear() {
        var model = GiftCoinModel(seed: 3)
        _ = model.addCoin(GiftCoinCatalog.coin(index: 0))
        #expect(untilSettled(&model, count: 1))
        _ = model.addCoin(GiftCoinCatalog.coin(index: 3))
        #expect(untilSettled(&model, count: 2))
        #expect(model.gift() == [])
        #expect(model.phase == .sealing)
        #expect(model.addCoin(GiftCoinCatalog.coin(index: 2)) == [])
        #expect(model.coins.count == 2)
        var peak = 0.0
        var sealed = false
        var gifted = false
        for _ in 0..<240 {
            let events = model.step(GiftCoinReel.dt)
            peak = max(peak, model.seal)
            if events.contains(.sealed) { sealed = true }
            if events.contains(.gifted) { gifted = true }
            if model.phase == .gifted { break }
        }
        #expect(peak > 1.05)
        #expect(sealed)
        #expect(gifted)
        #expect(model.phase == .gifted)
        #expect(model.pose.cardOpacity > 0.99)
        #expect(model.pose.capsuleOpacity < 0.01)
        #expect(model.pose.width == GiftCoinTuning.cardWidth)
        #expect(model.confetti.count == GiftCoinTuning.confettiCount)
        #expect(model.readout == "$55")
        #expect(model.accessibilityValue == "Gift card, $55 for For you, unlocks 1 Jun 2027.")
        #expect(abs(model.pose.scaleX - 1) < 1e-9)
        let thin = GiftCoinMath.pose(seal: 1, flip: 0.5, reduceMotion: false)
        #expect(thin.scaleX < 0.65)
        #expect(thin.scaleX > 0.1)
    }

    @Test func theLidPinchesShutAndOpensAHairPastTheMark() {
        let open = GiftCoinMath.lidWidth(seal: 0)
        let shut = GiftCoinMath.lidWidth(seal: 1)
        let past = GiftCoinMath.lidWidth(seal: 1.2)
        #expect(open == 0)
        #expect(abs(shut - GiftCoinTuning.capsuleWidth) < 1e-9)
        #expect(past < shut)
        #expect(past > GiftCoinTuning.capsuleWidth * 0.9)
        let pose = GiftCoinMath.pose(seal: 0, flip: 1, reduceMotion: false)
        #expect(pose.cardOpacity == 1)
        #expect(pose.capsuleOpacity == 0)
        #expect(abs(pose.center.x - 195) < 1e-9)
    }
}

@Suite("Reduce Motion") struct GiftCoinReduceTests {
    @Test func coinsAreAlreadyStackedAndTheCardCrossfades() {
        var model = GiftCoinModel(reduceMotion: true)
        let events = model.setCoins([
            GiftCoinCatalog.coin(index: 0),
            GiftCoinCatalog.coin(index: 1),
        ])
        #expect(events == [.landed(1), .landed(2)])
        #expect(model.settledCount == 2)
        #expect(model.draws.allSatisfy { $0.vy == 0 && abs($0.rotation) < 1e-12 && abs($0.foreshorten - 1) < 1e-9 })
        let stacked = model.draws.sorted { $0.slot < $1.slot }
        #expect(abs((stacked[0].y - stacked[1].y) - GiftCoinTuning.stackPitch) < 1e-9)
        #expect(model.shownTotal == 15)
        #expect(model.gift() == [])
        var peak = 0.0
        var sealed = false
        for _ in 0..<20 {
            let events = model.step(GiftCoinReel.dt)
            peak = max(peak, model.seal)
            #expect(model.seal <= 1 + 1e-12)
            #expect(model.pose.scaleX == 1)
            #expect(model.confetti.isEmpty)
            if events.contains(.sealed) { sealed = true }
        }
        #expect(sealed)
        #expect(peak <= 1 + 1e-12)
        #expect(model.phase == .revealing || model.phase == .gifted)
        for _ in 0..<24 {
            _ = model.step(GiftCoinReel.dt)
        }
        #expect(model.phase == .gifted)
        #expect(model.pose.cardOpacity == 1)
        #expect(model.pose.scaleX == 1)
        #expect(model.ribbon == 0)
        #expect(model.confetti.isEmpty)
        #expect(!model.needsClock)
    }

    @Test func turningItOnMidFallSeatsTheCoin() {
        var model = GiftCoinModel(seed: 5)
        _ = model.addCoin(GiftCoinCatalog.coin(index: 4))
        run(&model, seconds: 0.12)
        #expect(!model.draws[0].settled)
        let events = model.setReduceMotion(true)
        #expect(events == [.landed(5)])
        #expect(model.draws[0].settled)
        #expect(model.draws[0].y == GiftCoinTuning.floorY)
        #expect(model.draws[0].vy == 0)
        #expect(model.shownTotal == 10)
        model.setReduceMotion(true)
        #expect(model.draws[0].y == GiftCoinTuning.floorY)
    }
}

@Suite("Copy and reel") struct GiftCoinCopyTests {
    @Test func theUnlockLineIsGregorianUTC() {
        #expect(GiftCoinTuning.unlockText(GiftCoinTuning.demoUnlockDate) == "1 Jun 2027")
        let christmas = GiftCoinTuning.unlockText(Date(timeIntervalSince1970: 1_798_156_800))
        #expect(christmas == "25 Dec 2026")
        var model = GiftCoinModel(recipient: "")
        #expect(model.recipient == "For you")
        model.setRecipient("Avery")
        #expect(model.recipient == "Avery")
        #expect(model.hit(Vec2(GiftCoinTuning.addButton.midX, GiftCoinTuning.addButton.midY)) == .add)
        #expect(model.hit(Vec2(GiftCoinTuning.giftButton.midX, GiftCoinTuning.giftButton.midY)) == .gift)
        #expect(model.hit(Vec2(10, 10)) == .none)
        #expect(GiftCoinCatalog.coin(index: 0).face == .crest)
        #expect(GiftCoinCatalog.coin(index: 1).face == .wreath)
        #expect(GiftCoinCatalog.coin(index: 2).face == .star)
        #expect(GiftCoinCatalog.coin(index: 3).face == .numeral)
    }

    @Test func theContactSheetHitsEachPose() {
        let empty = GiftCoinReel.model(atFrame: 8)
        #expect(empty.coins.isEmpty)
        #expect(empty.phase == .filling)

        let falling = GiftCoinReel.model(atFrame: 40)
        #expect(falling.coins.count == 1)
        #expect(falling.settledCount == 0)
        #expect(falling.draws[0].y > GiftCoinTuning.spawnY + 20)
        #expect(falling.draws[0].y < GiftCoinTuning.floorY - 10)

        let stacked = GiftCoinReel.model(atFrame: 334)
        #expect(stacked.settledCount == 4)
        #expect(stacked.phase == .filling)
        #expect(stacked.readoutAmount >= 80)

        let sealing = GiftCoinReel.model(atFrame: 348)
        #expect(sealing.phase == .sealing)
        #expect(sealing.seal > 0.35)
        #expect(sealing.seal < 0.7)
        #expect(sealing.pose.lidWidth > 70)
        #expect(sealing.pose.lidWidth < 110)

        let reveal = GiftCoinReel.model(atFrame: 450)
        #expect(reveal.pose.cardOpacity > 0.8)
        #expect(reveal.phase == .revealing || reveal.phase == .gifted)
        #expect(!reveal.confetti.isEmpty || reveal.phase == .gifted)

        let reduced = GiftCoinReel.model(atFrame: 590)
        #expect(reduced.reduceMotion)
        #expect(reduced.phase == .gifted)
        #expect(reduced.pose.scaleX == 1)
        #expect(reduced.settledCount == 2)
        #expect(reduced.confetti.isEmpty)
        #expect(GiftCoinReel.stills.count == 6)
        #expect(GiftCoinReel.duration > 8)
    }
}
