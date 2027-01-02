import Foundation

/// A family's answer to one day's habit offer.
struct HabitPick: Codable, Equatable, Sendable {
    let day: DayKey
    /// Both are nil when the offer was skipped.
    var family: String?
    var relic: String?
}

/// A finished run, weekly or expedition.
public struct RunRecord: Codable, Equatable, Sendable {
    /// The day it started.
    public let week: DayKey
    /// The last floor it reached, which is also its best one.
    public let floor: Int
    public let bosses: Int
    let relicNames: [String]
    /// Only for expeditions.
    var expeditionNumber: Int?
    var modifierName: String?
    /// The final boss was beaten. Optional, so older saves still load.
    var cleared: Bool?

    public var isCleared: Bool { cleared == true }
    public var isExpedition: Bool { expeditionNumber != nil }
    public var modifier: ExpeditionModifier? { modifierName.flatMap(ExpeditionModifier.init) }
    public var relics: [Relic] { relicNames.compactMap(Relic.init) }
}

/// Relics to choose from.
public struct RelicOffer: Equatable, Identifiable, Sendable {
    /// Stays the same after a reroll or a fourth choice.
    public let id: String
    /// Nil for the one that comes with the run or a boss.
    public let family: HabitFamily?
    /// The day that earned it. Only for habits.
    public let day: DayKey?
    public let relics: [Relic]
    /// What a reroll and a fourth choice would show. Nil when there is nothing new left.
    let rerolled: [Relic]?
    let extended: [Relic]?

    public var canReroll: Bool { rerolled != nil }
    public var canExtend: Bool { extended != nil }
}

extension Adventure {
    /// Most run charge the meter holds, and the most one day adds.
    public static let runChargeLimit = 6
    public static let runChargePerDay = 3
    public static let rerollCost = 2
    public static let fourthChoiceCost = 3
    static let choices = 3

    public var relics: [Relic] { (picks + habitPicks.compactMap(\.relic)).compactMap(Relic.init) }

    /// Families that already gave a relic in this run. Each gives one, so different habits pay best.
    /// An expedition has two weeks, and each family gives one relic in each. `day` says which week is meant.
    public func gaveRelic(_ family: HabitFamily, on day: DayKey? = nil) -> Bool {
        habitPicks.contains { pick in
            guard pick.family == family.rawValue, pick.relic != nil else { return false }
            guard let day, let second = expedition?.secondWeek else { return true }
            return (pick.day >= second) == (day >= second)
        }
    }

    /// Families whose habits were done on a day. They stay, even when the task is undone later.
    public func families(on day: DayKey) -> [HabitFamily] {
        let done = days.first { $0.day == day }?.families ?? []
        return HabitFamily.allCases.filter { done.contains($0.rawValue) }
    }

    /// Run charge a day added to the meter, before the meter's own limit.
    public func runCharge(on day: DayKey) -> Int { min(Self.runChargePerDay, families(on: day).count) }

    /// Counts a family for the day, once.
    mutating func earn(_ family: HabitFamily, on day: DayKey) {
        guard !families(on: day).contains(family) else { return }
        let before = runCharge(on: day)
        withDay(day) { $0.families = ($0.families ?? []).union([family.rawValue]) }
        runCharge = min(Self.runChargeLimit, runCharge + runCharge(on: day) - before)
    }

    /// Ends the run: keeps a record, then starts a weekly run at floor 1.
    mutating func startRun(week: DayKey) {
        let cleared = expedition?.isCleared == true
        history.append(RunRecord(
            week: self.week, floor: floor, bosses: bossesBeaten + (cleared ? 1 : 0), relicNames: relics.map(\.rawValue),
            expeditionNumber: expedition?.number, modifierName: expedition?.modifierName, cleared: cleared))
        self.week = week
        expedition = nil
        floor = 1
        progress = 0
        picks = []
        habitPicks = []
        paidOffers = [:]
    }

    // MARK: Offers

    func offer(_ id: String, family: HabitFamily? = nil, day: DayKey? = nil) -> RelicOffer {
        let owned = relics
        let pool = Relic.allCases.filter { (family == nil || $0.family == family) && ($0.stacks || !owned.contains($0)) }
        func sorted(_ relics: [Relic], _ salt: String) -> [Relic] {
            func score(_ relic: Relic) -> Double {
                let roll = roll("relic.\(id).\(salt).\(relic.rawValue)")
                return relic.isRare ? roll * roll : roll
            }
            return relics.map { ($0, score($0)) }.sorted { $0.1 > $1.1 }.map(\.0)
        }
        // What was paid for stays on the table. A relic that is no longer allowed makes room for the next one.
        let paid = paidOffers[id].map { $0.compactMap(Relic.init) }
        let size = paidOffers[id]?.count ?? Self.choices
        let kept = (paid ?? []).filter(pool.contains)
        let shown = Array((kept + sorted(pool.filter { !kept.contains($0) }, "")).prefix(size))

        let fresh = pool.filter { !shown.contains($0) }
        let salt = shown.map(\.rawValue).joined(separator: ",")
        let next = sorted(fresh, salt)
        return RelicOffer(
            id: id, family: family, day: day, relics: shown,
            // One new relic in four would not be worth the charge.
            rerolled: fresh.count < 2 ? nil : Array((next + sorted(shown, salt)).prefix(shown.count)),
            extended: shown.count > Self.choices || fresh.isEmpty ? nil : shown + next.prefix(1))
    }
}

extension GameState {
    /// What each family needs on a day. Small on purpose.
    public static let glassesForRelic = 3
    public static let breaksForRelic = 3
    public static let stepsForRelic = 3000

    /// Habit families a day earned. A check-in on a rest day counts for the exercise too.
    func habitFamilies(on day: DayKey, calendar: Calendar) -> Set<HabitFamily> {
        func did(_ ids: String...) -> Bool { completions.contains { $0.day == day && ids.contains($0.questID) } }
        var earned: Set<HabitFamily> = []
        if count(Catalog.waterID, on: day) >= Self.glassesForRelic { earned.insert(.water) }
        if count(Catalog.breaksID, on: day) >= Self.breaksForRelic { earned.insert(.movement) }
        if did(Catalog.sleepID, Catalog.checkInID, Catalog.windDownID) { earned.insert(.recovery) }
        if isRestDay(day, calendar: calendar) {
            if bodyLogs.contains(where: { $0.day == day }) { earned.formUnion([.recovery, .mobility, .movement, .strength]) }
            return earned
        }
        // Strength opens in stage 2 and the walk in stage 4, so sports and steps count as well.
        let sport = completions.contains { $0.day == day && $0.session != nil }
        if did("chin-tucks", "neck-reset", "back-core") { earned.insert(.mobility) }
        if did("walk") || sport || (adventure?.steps(on: day) ?? 0) >= Self.stepsForRelic { earned.insert(.movement) }
        if did("strength") || sport { earned.insert(.strength) }
        return earned
    }

    // MARK: Relics

    /// The choice that comes with the run and with each boss, or nil when none is waiting.
    public var runOffer: RelicOffer? {
        guard let hero = adventure, hero.picks.count <= hero.bossesBeaten + hero.extraPicks else { return nil }
        return hero.offer("run.\(hero.runKey).\(hero.picks.count)")
    }

    /// The choice a day's habits earned, one for each family that was done. Only one of them can be picked.
    /// Each day gives one choice at most, and it waits until the run ends.
    public var habitOffers: [RelicOffer] {
        guard let hero = adventure else { return [] }
        let waiting = hero.days.map(\.day).filter { day in
            day >= hero.week && !hero.habitPicks.contains { $0.day == day }
        }
        for day in waiting.sorted() {
            let families = hero.families(on: day).filter { !hero.gaveRelic($0, on: day) }
            if !families.isEmpty { return families.map { hero.offer("habit.\(day.text).\($0.rawValue)", family: $0, day: day) } }
        }
        return []
    }

    /// The same offer as it is now, or nil when it is gone.
    private func current(_ offer: RelicOffer) -> RelicOffer? {
        ([runOffer].compactMap(\.self) + habitOffers).first { $0.id == offer.id }
    }

    @discardableResult
    public mutating func pick(_ relic: Relic, from offer: RelicOffer) -> Bool {
        guard let offer = current(offer), offer.relics.contains(relic) else { return false }
        if let family = offer.family, let day = offer.day {
            adventure?.habitPicks.append(HabitPick(day: day, family: family.rawValue, relic: relic.rawValue))
        } else {
            adventure?.picks.append(relic.rawValue)
        }
        return true
    }

    /// Passes on a day's habit choice. Its families can offer again on another day.
    public mutating func skipHabitOffer(_ offer: RelicOffer) {
        guard let day = current(offer)?.day else { return }
        adventure?.habitPicks.append(HabitPick(day: day))
    }

    /// Swaps the choices for other ones.
    @discardableResult
    public mutating func reroll(_ offer: RelicOffer) -> Bool {
        pay(Adventure.rerollCost, for: offer, showing: current(offer)?.rerolled)
    }

    @discardableResult
    public mutating func addFourthChoice(to offer: RelicOffer) -> Bool {
        pay(Adventure.fourthChoiceCost, for: offer, showing: current(offer)?.extended)
    }

    private mutating func pay(_ cost: Int, for offer: RelicOffer, showing relics: [Relic]?) -> Bool {
        guard let relics, let hero = adventure, hero.runCharge >= cost else { return false }
        adventure?.runCharge -= cost
        adventure?.paidOffers[offer.id] = relics.map(\.rawValue)
        return true
    }
}

extension DayKey {
    var text: String { "\(year)-\(month)-\(day)" }
}
