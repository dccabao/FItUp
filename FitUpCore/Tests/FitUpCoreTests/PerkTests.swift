import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private let saturday = DayKey(year: 2027, month: 1, day: 2)
private func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
    cal.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))!
}
private func hero(_ heroClass: HeroClass = .warrior) -> GameState {
    var s = GameState(today: friday)
    s.chooseClass(heroClass, now: at(1, 9), calendar: cal, seed: 7)
    return s
}
private extension GameState {
    @discardableResult mutating func sync(_ now: Date) -> [AdventureEvent] { syncAdventure(now: now, calendar: cal) }
    mutating func done(_ id: String, _ times: Int = 1, _ day: DayKey = friday) {
        for _ in 0..<times { complete(id, on: day, calendar: cal) }
    }
    mutating func checkIn(pain: Int, _ day: DayKey = friday) {
        log(BodyLog(day: day, neck: pain, shoulders: 1, back: 1, warningSigns: false), calendar: cal)
    }
    func offer(_ day: DayKey = friday) -> ComboOffer? { comboOffer(today: day, calendar: cal) }
    func hints(_ day: DayKey = friday) -> [ComboHint] { comboHints(today: day, calendar: cal) }
}
private extension Adventure {
    /// Turns a perk on without any task.
    func with(_ perk: Perk) -> Adventure {
        var hero = self
        hero.save(perk)
        hero.start(perk)
        return hero
    }
}

// MARK: Earning

@Test func eachTaskSavesItsPerkOnceADay() {
    var s = hero()
    s.done("water", 2)
    s.sync(at(1, 9))
    #expect(s.adventure!.saved(.clearFocus) == 0)
    s.done("water")
    s.done("breaks", 4)
    s.done("chin-tucks")
    s.sync(at(1, 9))
    #expect(s.adventure!.saved(.clearFocus) == 1 && s.adventure!.saved(.quickstep) == 1 && s.adventure!.saved(.readyGuard) == 1)
    // An undone task never pays twice.
    s.undo("chin-tucks", on: friday, calendar: cal)
    s.sync(at(1, 9))
    s.done("chin-tucks")
    s.sync(at(1, 9))
    #expect(s.adventure!.saved(.readyGuard) == 1)
    s.recordSteps(3000, on: friday)
    s.checkIn(pain: 1)
    s.sync(at(1, 9))
    #expect(s.adventure!.saved(.trailSense) == 1 && s.adventure!.saved(.recovery) == 1 && s.adventure!.saved(.training) == 0)
}

@Test func savedPerksStopAtTheLimitAndNeverRunOut() {
    var s = hero()
    for d in 1...6 {
        s.done("chin-tucks", 1, DayKey(year: 2027, month: 1, day: d))
        s.sync(at(d, 10))
    }
    #expect(s.adventure!.saved(.readyGuard) == Adventure.perkLimit)
    // A week without a task takes nothing away.
    s.sync(at(14, 10))
    #expect(s.adventure!.saved(.readyGuard) == Adventure.perkLimit)
}

@Test func restedWaitsForThePlayerAndShortSleepGivesNothing() {
    var s = hero()
    s.sync(at(1, 9))
    #expect(s.adventure!.restedWaiting == 0)
    s.claimRested()
    #expect(s.adventure!.saved(.rested) == 0)
    s.done("sleep")
    s.sync(at(1, 9))
    #expect(s.adventure!.restedWaiting == 1 && s.adventure!.saved(.rested) == 0)
    s.sync(at(9, 9))
    s.claimRested()
    s.claimRested()
    #expect(s.adventure!.restedWaiting == 0 && s.adventure!.saved(.rested) == 1)
}

@Test func aSportGivesTrainingAndARestDaySwapsExerciseForACheckIn() {
    var s = hero()
    let sport = CustomQuest(sport: .badminton)
    s.addCustom(sport)
    s.logSport(sport.id, SportSession(minutes: 30, effort: .easy), on: friday, calendar: cal)
    s.sync(at(1, 9))
    #expect(s.adventure!.saved(.training) == 1)

    var rest = hero()
    rest.checkIn(pain: 9)
    rest.sync(at(1, 9))
    for perk in [Perk.recovery, .readyGuard, .trailSense, .training] { #expect(rest.adventure!.saved(perk) == 1, "\(perk)") }
    // Exercise on top gives nothing, and is never suggested.
    rest.done("chin-tucks")
    rest.sync(at(1, 9))
    #expect(rest.adventure!.saved(.readyGuard) == 1)
    #expect(rest.hints().allSatisfy { ![.readyGuard, .trailSense, .training].contains($0.missing) })
    rest.sync(at(2, 9))
    #expect(rest.hints(saturday).isEmpty)
    rest.done("water", 3, saturday)
    rest.sync(at(2, 9))
    #expect(rest.hints(saturday).isEmpty)
}

// MARK: Combos

@Test func aComboShowsBeforeTheSecondTaskAndThePlayerPicks() throws {
    var s = hero()
    #expect(s.hints().isEmpty && s.offer() == nil)
    s.done("water", 3)
    s.sync(at(1, 9))
    #expect(s.hints() == [ComboHint(combo: .easyStride, missing: .trailSense)] && s.offer() == nil)
    s.recordSteps(3000, on: friday)
    s.done("sleep")
    s.done("breaks")
    s.sync(at(1, 9))
    let offer = try #require(s.offer())
    #expect(offer.combos == [.easyStride, .freshLegs])
    let wrong = s.claimCombo(.ironStart, from: offer, today: friday, calendar: cal)
    let right = s.claimCombo(.freshLegs, from: offer, today: friday, calendar: cal)
    let second = s.claimCombo(.easyStride, from: offer, today: friday, calendar: cal)
    #expect(!wrong && right && !second)
    // One a day, and the two task perks stay.
    #expect(s.offer() == nil && s.hints().isEmpty)
    #expect(s.adventure!.saved(.freshLegs) == 1 && s.adventure!.saved(.quickstep) == 1 && s.adventure!.saved(.clearFocus) == 1)
}

@Test func yesterdaysComboStillWaits() {
    var s = hero()
    s.done("sleep")
    s.done("breaks")
    s.sync(at(1, 23))
    #expect(s.offer(saturday)?.day == friday)
    #expect(s.offer(DayKey(year: 2027, month: 1, day: 3)) == nil)
}

@Test func strengthIsOnlySuggestedWhenItCanBeDone() {
    var s = hero()
    s.done("chin-tucks")
    s.sync(at(1, 9))
    #expect(!s.hints().contains { $0.missing == .training } && s.hints().contains { $0.missing == .recovery })
    s.addCustom(CustomQuest(sport: .gym))
    #expect(s.hints().contains { $0.missing == .training })
}

// MARK: Using

@Test func aPerkLastsForBeatenBossesAndNotForHoursOrLostTries() {
    var s = hero()
    s.sync(at(1, 21))
    let level = s.level.level
    #expect(s.adventure!.isStuck(level: level))
    s.adventure!.save(.readyGuard)
    s.adventure!.save(.readyGuard)
    s.startPerk(.readyGuard)
    #expect(s.adventure!.saved(.readyGuard) == 1 && s.adventure!.active(.readyGuard)?.fights == 3)
    // One at a time.
    s.startPerk(.readyGuard)
    #expect(s.adventure!.saved(.readyGuard) == 1)
    guard s.adventure!.isStuck(level: level) else { return }
    s.sync(at(2, 21))
    #expect(s.adventure!.active(.readyGuard)?.fights == 3)
    let floor = s.adventure!.floor
    s.adventure!.charge = 1e5
    s.sync(at(3, 21))
    #expect(s.adventure!.floor > floor + 15 && s.adventure!.active(.readyGuard) == nil)
    #expect(s.adventure!.lastFight!.perks.isEmpty)
}

/// Perks may only help, whatever the class, level, build or boss.
@Test(arguments: HeroClass.allCases) func noPerkEverMakesAFightWorse(heroClass: HeroClass) {
    for level in [1, 4, 12, 25, 60] {
        var plain = hero(heroClass).adventure!
        plain.add(Item(id: 50, kind: .chest, rarity: .legendary, floor: 10))
        plain.storyHealth = plain.bossDamage(level: level) * Adventure.storySeconds
        for (floor, activity) in [(5, Activity.fighting), (20, .fighting), (45, .fighting), (5, .story)] {
            (plain.floor, plain.activity) = (floor, activity)
            let before = plain.duel(level: level)
            for perk in Perk.allCases {
                let after = plain.with(perk).duel(level: level)
                // Against the Milemarker, more damage also means an earlier last phase, so there only the result counts.
                #expect(activity == .story || after.fight.survival >= before.fight.survival - 1e-9, "\(perk) \(heroClass) \(level) \(floor)")
                #expect(after.strikes <= before.strikes + 1e-9, "\(perk) \(heroClass) \(level) \(floor) \(activity)")
                #expect(after.work <= before.work + 1e-9, "\(perk) \(heroClass) \(level) \(floor) \(activity)")
            }
        }
    }
}

@Test func quickstepDodgesAndIronStartStaggers() {
    var a = hero().adventure!
    a.floor = 45
    let plain = a.fightSummary(level: 5)!
    let quick = a.with(.quickstep).fightSummary(level: 5)!
    #expect(quick.dodges >= plain.dodges + 1 && quick.perks == [.quickstep] && quick.seconds > plain.seconds)
    let iron = a.with(.ironStart).bossFight(level: 5)
    #expect(iron.seconds.prefix(9).allSatisfy { $0.hit == nil } && iron.seconds[11].hit != nil && iron.defense.shield > 0)
}

@Test func gatheringPerksGiveAFixedNumberOfPieces() {
    func wood(_ perk: Perk?, hours: [Double]) -> Double {
        var a = hero().adventure!
        if let perk { a = a.with(perk) }
        a.activity = .logging
        for part in hours { _ = a.advance(part * 3600, level: 1) }
        if perk != nil { #expect(a.active(perk!)?.haul ?? 0 == 0) }
        return a.wood
    }
    #expect(abs(wood(.trailSense, hours: [10]) - wood(nil, hours: [10]) - 20) < 0.001)
    // The same after many looks at the screen.
    let looks = Array(repeating: 0.5, count: 20)
    #expect(abs(wood(.easyStride, hours: looks) - wood(nil, hours: looks) - 40) < 0.001)
}

/// The final boss keeps its health, so a perk must not count when it is measured.
@Test func aPerkNeverMakesTheFinalBossTougher() {
    var s = hero()
    s.startExpedition(on: friday, calendar: cal)
    var plain = s.adventure!, strong = s.adventure!.with(.training).with(.clearFocus)
    plain.meetFinalBoss(level: 5)
    strong.meetFinalBoss(level: 5)
    #expect(plain.expedition!.finalHealth == strong.expedition!.finalHealth)
    #expect(strong.chargeMissing(level: 5) < plain.chargeMissing(level: 5))
}

// MARK: Story

@Test func theStoryOpensThroughOrdinaryFights() {
    var s = hero()
    #expect(s.adventure!.storyChapter?.id == 1)
    s.send(to: .story)
    #expect(s.adventure!.activity == .fighting)
    s.sync(at(2, 9))
    #expect(s.adventure!.storyBossIsOpen && s.completions.isEmpty)
}

private func ready(_ heroClass: HeroClass = .warrior) -> GameState {
    var s = hero(heroClass)
    s.adventure!.beaten = ["slime": 20, "mushroom": 10, "golem": 1]
    s.adventure!.lastSeen = at(1, 9)
    return s
}

@Test func theMilemarkerHasThreePhasesWithTells() {
    var s = ready()
    s.send(to: .story)
    let seconds = s.adventure!.bossFight(level: 1).seconds
    let phases = seconds.compactMap { $0.story?.phase }
    #expect(phases.count == seconds.count && phases == phases.sorted { $0.rawValue < $1.rawValue } && Set(phases).count == 3)
    // Every heavy strike is announced for three seconds.
    for (index, second) in seconds.enumerated() where second.hit != nil && second.story!.phase == .planted {
        #expect(seconds[(index - 3)...index].allSatisfy { $0.story!.isWindingUp })
    }
    let heavy = seconds.first { $0.hit != nil }!.hit!.raw
    let banner = seconds.first { $0.hit != nil && $0.story!.banner }!.hit!.raw
    let open = seconds.first { $0.hit != nil && $0.story!.phase == .openRoad }!.hit!.raw
    #expect(heavy > banner && banner > open)
    #expect(seconds.contains { $0.story!.phase == .crossroads && !$0.story!.banner && $0.story!.ward && $0.reach < 1 })
    #expect(seconds.contains { $0.story!.phase == .openRoad && $0.reach > 1 })
    // A skill that hits a pack brings both posts down sooner.
    func posts(_ pack: Bool) -> Int {
        let beats = Array(repeating: Adventure.Beat(strength: 1, hitsPack: pack), count: 60)
        let wall = Defense(usualHealth: 100, health: 1e6, evasion: 0, block: 0, armor: 0, resistance: 0, shield: 0, recovery: 0)
        return BossFight(defense: wall, isMagic: false, beats: beats, critChance: 0, phasedWork: 32).seconds.count { $0.story!.ward }
    }
    #expect(posts(true) < posts(false))
}

@Test func aLostStoryFightCostsNothingAndTheRunGoesOn() {
    var s = ready()
    s.adventure!.storyHealth = 1e9
    s.send(to: .story)
    let before = s.adventure!
    #expect(before.inStory)
    s.sync(at(1, 9, 3))
    let after = s.adventure!
    #expect(after.activity == .fighting && !after.storyBeaten && after.progress + Double(after.floor) > before.progress + Double(before.floor))
    #expect(after.charge == before.charge && after.bag == before.bag && after.beatenCount(.golem) == 1 && after.storyBossIsOpen)
    #expect(s.adventure!.storyHealth == 1e9)
}

/// No real task is ever needed, for any class.
@Test(arguments: HeroClass.allCases) func theMilemarkerFallsWithoutRealTasks(heroClass: HeroClass) {
    var s = ready(heroClass)
    var tries = 0
    while s.adventure!.storyBossIsOpen, tries < 7 {
        tries += 1
        s.send(to: .story)
        s.sync(at(tries + 1, 9))
        _ = s.openChests(20)
        for slot in ItemSlot.allCases {
            if let best = s.adventure!.bag.filter({ $0.slot == slot }).max(by: { $0.power < $1.power }) { s.equip(best) }
        }
    }
    #expect(s.adventure!.storyBeaten && s.completions.isEmpty)
}

@Test func beatingTheMilemarkerGivesOneRewardOfThePlayersChoice() {
    var s = ready()
    s.adventure!.charge = 500
    s.adventure!.save(.quickstep)
    s.startPerk(.quickstep)
    s.send(to: .story)
    let events = s.sync(at(1, 9, 2))
    #expect(events.contains(.storyBossBeaten) && s.adventure!.activity == .fighting)
    #expect(s.adventure!.storyRewardWaits && s.adventure!.beatenCount(.golem) == 2 && s.adventure!.active(.quickstep)?.fights == 2)
    #expect(s.adventure!.lastFight?.bossTitle == "Milemarker" && s.adventure!.lastFight?.won == true)
    var tool = s, blade = s
    let chests = s.adventure!.chestCount
    tool.pickStoryReward(.tool)
    #expect(tool.adventure!.bonuses(level: 1).gather == s.adventure!.bonuses(level: 1).gather + 10 && tool.adventure!.chestCount == chests)
    blade.pickStoryReward(.weapon)
    blade.pickStoryReward(.guardPiece)
    #expect(blade.adventure!.chestCount == chests + 1 && blade.adventure!.chests.last?.slot == .weapon && blade.adventure!.chests.last?.rarity == .rare)
    blade.send(to: .story)
    #expect(!blade.adventure!.inStory)
}

/// The numbers on the screen are the ones of the fight.
@Test func theStoryFightOnTheScreenMatches() throws {
    var s = ready()
    s.adventure!.storyHealth = 1e9
    s.send(to: .story)
    s.adventure!.lastSeen = at(1, 9)
    let fight = s.adventure!.bossFight(level: 1)
    for second in fight.seconds.indices {
        let now = try #require(s.adventure(at: at(1, 9).addingTimeInterval(Double(second) + 0.5), level: 1))
        let moment = now.moment(at: now.lastSeen.timeIntervalSinceReferenceDate, level: 1)
        #expect(moment.story != nil && moment.hero > 0 || second >= fight.seconds.count - 2)
    }
    let down = s.adventure(at: at(1, 9).addingTimeInterval(fight.survival + 2), level: 1)!
    #expect(down.inStory && down.moment(at: down.lastSeen.timeIntervalSinceReferenceDate, level: 1).isDown)
}

// MARK: Saves

@Test func perksAndStorySurviveASave() throws {
    var s = ready()
    s.done("breaks")
    s.done("sleep")
    s.sync(at(1, 9))
    s.startPerk(.quickstep)
    _ = s.claimCombo(.freshLegs, from: s.offer()!, today: friday, calendar: cal)
    s.send(to: .story)
    s.sync(at(1, 9, 0).addingTimeInterval(10))
    #expect(s.adventure!.storyProgress > 0)
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
}

@Test func anOldSaveOpensWithEverythingItHad() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../Saves/before-hero-health.json")
    var s = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: file))
    let old = s.adventure!
    #expect(old.savedPerks.isEmpty && old.perks.isEmpty && !old.storyBeaten && old.storyBossIsOpen)
    s.sync(old.lastSeen.addingTimeInterval(600))
    let new = s.adventure!
    #expect(new.bag == old.bag && new.floor >= old.floor && new.charge >= old.charge && new.picks == old.picks && new.beaten.count >= old.beaten.count)
    #expect(Perk.tasks.allSatisfy { new.saved($0) <= Adventure.perkLimit } && new.perks.isEmpty)
}

@Test func perkTextsStartWithACapitalOrANumber() {
    for perk in Perk.allCases { #expect(perk.detail.first?.isLowercase == false, "\(perk.detail)") }
}
