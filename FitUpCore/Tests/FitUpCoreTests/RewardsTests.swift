import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private func day(_ n: Int) -> DayKey { friday.adding(n, calendar: cal) }
private func fresh() -> GameState { GameState(today: friday, seed: 7) }
private func finishAll(_ s: inout GameState, on day: DayKey) {
    for quest in s.quests(on: day, calendar: cal) where !quest.isCustom {
        for _ in 0..<quest.target { s.complete(quest.id, on: day, calendar: cal) }
    }
}

@Test func oddsAddUpAndMatchPulls() {
    #expect(Rarity.allCases.reduce(0) { $0 + $1.percent } == 100)
    #expect(Rewards.rarity(for: 0.0299) == .legendary)
    #expect(Rewards.rarity(for: 0.0301) == .epic)
    #expect(Rewards.rarity(for: 0.131) == .rare)
    #expect(Rewards.rarity(for: 0.401) == .common)
    #expect(Set(Gear.all.map(\.id)).count == Gear.all.count)
    for rarity in Rarity.allCases { #expect(Gear.all.contains { $0.rarity == rarity && !$0.starter }) }

    let r = Rewards(since: friday, seed: 99)
    let rolls = (0..<20_000).map { Rewards.rarity(for: r.roll("rarity.\($0)")) }
    for rarity in Rarity.allCases {
        let share = Double(rolls.count { $0 == rarity }) / 200
        #expect(abs(share - Double(rarity.percent)) < 1.5)
    }
}

@Test func guaranteesHoldAndPullsRunOut() {
    for seed in 0..<50 as Range<UInt64> {
        var r = Rewards(since: friday, seed: seed)
        r.pulls = 200
        var epicGap = 0, legendaryGap = 0
        while let result = r.pull() {
            epicGap = result.gear.rarity >= .epic ? 0 : epicGap + 1
            legendaryGap = result.gear.rarity == .legendary ? 0 : legendaryGap + 1
            #expect(epicGap < Rewards.epicGuarantee)
            #expect(legendaryGap < Rewards.legendaryGuarantee)
            #expect(r.owns(result.gear))
        }
        #expect(r.pulls == 0)
    }
}

@Test func duplicatesBecomeShardsForCrafting() {
    var r = Rewards(since: friday, seed: 1)
    r.owned = Set(Gear.all.map(\.id))
    let result = r.pull()!
    #expect(!result.isNew && r.shards == result.gear.rarity.duplicateShards)

    let crown = Gear.find("hat.crown")!
    r.owned = []
    r.shards = crown.rarity.craftCost - 1
    #expect(!r.canCraft(crown))
    r.equip(crown)
    #expect(r.gear(in: .hat).starter)
    r.shards += 1
    #expect(r.canCraft(crown))
    r.craft(crown)
    r.equip(crown)
    #expect(r.shards == 0 && r.gear(in: .hat) == crown)
}

@Test func customTasksCannotFarmPulls() {
    var s = fresh()
    for n in 0..<30 { s.addCustom(CustomQuest(title: "Task \(n)", xp: 50, target: 10)) }
    for quest in s.customQuests {
        for _ in 0..<10 { s.complete(quest.id, on: friday, calendar: cal) }
    }
    #expect(s.level.level > 10)
    #expect(s.rewards.pulls == 4) // 3 to start and one level-up
    #expect(s.offer(on: friday, calendar: cal) == nil)
    #expect(s.waitingChests.isEmpty)
}

@Test func undoCannotFarmPicksOrChests() {
    var s = fresh()
    s.complete("neck-reset", on: friday, calendar: cal)
    let offer = s.offer(on: friday, calendar: cal)
    #expect(offer?.count == 3)
    s.undo("neck-reset", on: friday, calendar: cal)
    #expect(s.offer(on: friday, calendar: cal) == nil)
    s.complete("neck-reset", on: friday, calendar: cal)
    #expect(s.offer(on: friday, calendar: cal) == offer)
    var picked = s.pick(offer![0], on: friday, calendar: cal)
    #expect(picked)
    picked = s.pick(offer![1], on: friday, calendar: cal)
    #expect(!picked)
    s.undo("neck-reset", on: friday, calendar: cal)
    s.complete("neck-reset", on: friday, calendar: cal)
    #expect(s.offer(on: friday, calendar: cal) == nil)

    finishAll(&s, on: friday)
    let before = s.rewards.pulls
    let reward = s.openChest(on: friday, calendar: cal)
    #expect(reward != nil && s.rewards.pulls == before + reward!.pulls)
    s.undo("back-core", on: friday, calendar: cal)
    s.complete("back-core", on: friday, calendar: cal)
    let again = s.openChest(on: friday, calendar: cal)
    #expect(again == nil)
}

@Test func picksStopAtTheDailyLimitAndStartOverNextDay() {
    var s = fresh()
    finishAll(&s, on: friday)
    var picks = 0
    while let offer = s.offer(on: friday, calendar: cal), picks < 20 {
        s.pick(offer[0], on: friday, calendar: cal)
        picks += 1
    }
    #expect(picks == Rewards.picksPerDay)
    #expect(s.rewards.run(on: day(1)).boosts.isEmpty)
    // The chest from an earlier day still waits.
    #expect(s.waitingChests == [friday])
}

@Test func boostsCombine() {
    var s = fresh()
    let quest = Catalog.quest("back-core")!
    s.rewards.updateRun(on: friday) { run in
        run.picks = [Boost.momentum, .snowball, .alchemist, .deepPockets].map { DayRun.Pick(source: $0.rawValue, boost: $0.rawValue) }
    }
    #expect(s.boostedXP(quest, on: friday, calendar: cal) == 66) // 40 + 25% + 4 boosts at 10%
    #expect(s.chest(on: friday, calendar: cal).shards == 40)
    s.complete("neck-reset", on: friday, calendar: cal)
    s.complete("back-core", on: friday, calendar: cal)
    let opened = s.openChest(on: friday, calendar: cal)
    #expect(opened != nil)
    #expect(s.boostedXP(quest, on: friday, calendar: cal) == 40)
}

@Test func painfulDaysRewardRestInsteadOfExercise() {
    var s = fresh()
    s.log(BodyLog(day: friday, neck: 2, shoulders: 2, back: 2, warningSigns: true), calendar: cal)
    var picks = 0
    while let offer = s.offer(on: friday, calendar: cal), picks < 20 {
        s.pick(offer[0], on: friday, calendar: cal)
        picks += 1
    }
    #expect(picks >= 3) // the check-in and both routines, without doing them
    let routine = Catalog.quest("back-core")!
    #expect(s.boostedXP(routine, on: friday, calendar: cal) == routine.xp)
    s.complete(routine.id, on: friday, calendar: cal)
    #expect(s.offer(on: friday, calendar: cal) == nil)
}

@Test func everySeventhChestIsBig() {
    var s = fresh()
    var big: [Int] = []
    for n in 0..<14 {
        s.complete("neck-reset", on: day(n), calendar: cal)
        s.complete("back-core", on: day(n), calendar: cal)
        s.complete("check-in", on: day(n), calendar: cal)
        for _ in 0..<6 { s.complete("breaks", on: day(n), calendar: cal) }
        if s.openChest(on: day(n), calendar: cal)?.isBig == true { big.append(n) }
    }
    #expect(big == [6, 13])
}

@Test func rewardsSurviveSavingAndOldSavesStillLoad() throws {
    var s = fresh()
    finishAll(&s, on: friday)
    _ = s.rewards.pull()
    s.rewards.rename("  A very long name that goes on  ")
    #expect(s.rewards.name.count <= Rewards.maxNameLength)
    let data = try JSONEncoder().encode(s)
    #expect(try JSONDecoder().decode(GameState.self, from: data) == s)

    var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    json["rewards"] = nil
    let old = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: json))
    #expect(old.totalXP == s.totalXP && old.clearedDays == s.clearedDays)
    #expect(old.rewards.pulls == 3 && old.rewards.paidLevel == old.level.level)
    #expect(old.waitingChests == [friday])
}
