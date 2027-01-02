import Foundation

/// A temporary bonus from real tasks. It lasts for a number of boss fights, never for hours.
/// Saves hold the raw values, so never rename a case.
public enum Perk: String, CaseIterable, Identifiable, Sendable {
    // One kind of task each
    case quickstep, training, readyGuard, clearFocus, trailSense, rested, recovery
    // Two different tasks on the same day
    case ironStart, easyStride, freshLegs, softLanding

    public static let tasks: [Perk] = [.quickstep, .training, .readyGuard, .clearFocus, .trailSense, .rested, .recovery]
    public static let combos: [Perk] = [.ironStart, .easyStride, .freshLegs, .softLanding]

    public var id: Self { self }

    public var title: String {
        switch self {
        case .quickstep: "Quickstep"
        case .training: "Training"
        case .readyGuard: "Ready Guard"
        case .clearFocus: "Clear Focus"
        case .trailSense: "Trail Sense"
        case .rested: "Rested"
        case .recovery: "Recovery"
        case .ironStart: "Iron Start"
        case .easyStride: "Easy Stride"
        case .freshLegs: "Fresh Legs"
        case .softLanding: "Soft Landing"
        }
    }

    public var symbol: String {
        switch self {
        case .quickstep: "figure.walk"
        case .training: "dumbbell.fill"
        case .readyGuard: "shield.lefthalf.filled"
        case .clearFocus: "drop.fill"
        case .trailSense: "map.fill"
        case .rested: "moon.zzz.fill"
        case .recovery: "heart.fill"
        case .ironStart: "bolt.shield.fill"
        case .easyStride: "leaf.fill"
        case .freshLegs: "hare.fill"
        case .softLanding: "bandage.fill"
        }
    }

    /// The two task perks behind a combo. Empty for the task perks themselves.
    public var parts: [Perk] {
        switch self {
        case .ironStart: [.training, .readyGuard]
        case .easyStride: [.trailSense, .clearFocus]
        case .freshLegs: [.quickstep, .rested]
        case .softLanding: [.recovery, .readyGuard]
        default: []
        }
    }

    /// What earns it on a day.
    public var task: String {
        switch self {
        case .quickstep: "a movement break"
        case .training: "a strength session or any sport"
        case .readyGuard: "chin tucks, a neck reset or back and core"
        case .clearFocus: "\(GameState.glassesForRelic) glasses of water"
        case .trailSense: "a walk or \(GameState.stepsForRelic) steps"
        case .rested: "8 hours of sleep"
        case .recovery: "a body check-in"
        default: parts.map(\.task).joined(separator: " and ")
        }
    }

    /// Only things that always help, so a perk can never make a fight worse.
    var bonuses: Bonuses {
        switch self {
        case .quickstep: Bonuses(sidesteps: 2)
        case .training: Bonuses(boss: 25)
        case .readyGuard: Bonuses(shield: 30)
        case .clearFocus: Bonuses(power: 10, skill: 25)
        case .trailSense: Bonuses(luck: 40)
        case .rested: Bonuses(power: 10, luck: 10, vitality: 10)
        case .recovery: Bonuses(vitality: 10, recovery: 2)
        case .ironStart: Bonuses(shield: 40, stagger: 3)
        case .easyStride: Bonuses(sidesteps: 1)
        case .freshLegs: Bonuses(power: 5, haste: 30)
        case .softLanding: Bonuses(vitality: 10, recovery: 4)
        }
    }

    /// Boss fights it lasts.
    public var fights: Int { self == .ironStart ? 1 : 3 }

    /// Extra pieces for the next gathering trip.
    var haul: Double { self == .trailSense ? 20 : self == .easyStride ? 40 : 0 }

    public var detail: String {
        let gathering = haul > 0 ? ". Gathering finds half as much again, up to \(Int(haul)) extra pieces" : ""
        let text = bonuses.summary
        return "\(text.prefix(1).uppercased())\(text.dropFirst()), for \(fights == 1 ? "1 boss fight" : "\(fights) boss fights")\(gathering)"
    }
}

/// A perk the player started.
struct ActivePerk: Codable, Equatable, Sendable {
    let name: String
    /// Boss fights left.
    var fights: Int
    /// Extra pieces left to gather.
    var haul: Double

    var perk: Perk? { Perk(rawValue: name) }
}

/// A combo that one more task today would open.
public struct ComboHint: Equatable, Identifiable, Sendable {
    public let combo: Perk
    public let missing: Perk
    public var id: Perk { combo }
}

/// Combos that two finished tasks opened. The player picks one.
public struct ComboOffer: Equatable, Sendable {
    public let day: DayKey
    public let combos: [Perk]
}

extension Adventure {
    /// Most of one perk that can be saved up. A full one costs nothing, the task still gives everything else.
    public static let perkLimit = 3
    /// Extra share of a gathering trip with a perk.
    static let haulShare = 0.5

    public func saved(_ perk: Perk) -> Int { savedPerks[perk.rawValue] ?? 0 }

    /// Fights left and extra pieces left, or nil when the perk isn't on.
    public func active(_ perk: Perk) -> (fights: Int, haul: Int)? {
        perks.first { $0.name == perk.rawValue }.map { ($0.fights, Int($0.haul.rounded(.up))) }
    }

    public func canStart(_ perk: Perk) -> Bool { saved(perk) > 0 && active(perk) == nil }

    /// The task perks a day earned. They stay, even when the task is undone later.
    public func earnedPerks(on day: DayKey) -> [Perk] {
        let earned = days.first { $0.day == day }?.perks ?? []
        return Perk.tasks.filter { earned.contains($0.rawValue) }
    }

    var perkBonuses: Bonuses {
        perks.filter { $0.fights > 0 }.compactMap { $0.perk?.bonuses }.reduce(Bonuses(), +)
    }

    /// Each kind of task gives its perk once a day.
    mutating func earn(_ perk: Perk, on day: DayKey) {
        guard !earnedPerks(on: day).contains(perk) else { return }
        withDay(day) { $0.perks = ($0.perks ?? []).union([perk.rawValue]) }
        // Rested waits until the player claims it.
        if perk == .rested { restedWaiting = min(Self.perkLimit, restedWaiting + 1) } else { save(perk) }
    }

    mutating func save(_ perk: Perk) { savedPerks[perk.rawValue] = min(Self.perkLimit, saved(perk) + 1) }

    mutating func start(_ perk: Perk) {
        guard canStart(perk) else { return }
        savedPerks[perk.rawValue] = saved(perk) - 1
        perks.append(ActivePerk(name: perk.rawValue, fights: perk.fights, haul: perk.haul))
    }

    /// A beaten boss uses up one fight of each perk. A lost try uses up nothing.
    mutating func bossFell() {
        for index in perks.indices { perks[index].fights = max(0, perks[index].fights - 1) }
        dropSpentPerks()
    }

    /// Extra pieces on top of what a gathering job found.
    mutating func extraHaul(for amount: Double) -> Double {
        var extra = 0.0
        for index in perks.indices {
            let part = min(amount * Self.haulShare, perks[index].haul)
            perks[index].haul -= part
            extra += part
        }
        dropSpentPerks()
        return extra
    }

    private mutating func dropSpentPerks() { perks.removeAll { $0.fights == 0 && $0.haul < 0.001 } }
}

extension GameState {
    /// Task perks a day earned. On a rest day a check-in counts for the exercise too, as it does for strikes.
    func taskPerks(on day: DayKey, calendar: Calendar) -> Set<Perk> {
        func did(_ ids: String...) -> Bool { completions.contains { $0.day == day && ids.contains($0.questID) } }
        var earned: Set<Perk> = []
        if did(Catalog.breaksID) { earned.insert(.quickstep) }
        if count(Catalog.waterID, on: day) >= Self.glassesForRelic { earned.insert(.clearFocus) }
        if did(Catalog.sleepID) { earned.insert(.rested) }
        // Any answer counts, so there is never a reason to report more pain.
        let checkedIn = bodyLogs.contains { $0.day == day }
        if checkedIn { earned.insert(.recovery) }
        if isRestDay(day, calendar: calendar) {
            if checkedIn { earned.formUnion([.readyGuard, .trailSense, .training]) }
            return earned
        }
        if did("chin-tucks", "neck-reset", "back-core") { earned.insert(.readyGuard) }
        if did("walk") || (adventure?.steps(on: day) ?? 0) >= Self.stepsForRelic { earned.insert(.trailSense) }
        if did("strength") || completions.contains(where: { $0.day == day && $0.session != nil }) { earned.insert(.training) }
        return earned
    }

    /// The perk a quest gives, or nil for none.
    public func perk(for quest: Quest) -> Perk? {
        if quest.kind == .sport { return .training }
        return switch quest.id {
        case Catalog.breaksID: .quickstep
        case Catalog.waterID: .clearFocus
        case Catalog.sleepID: .rested
        case Catalog.checkInID: .recovery
        case "chin-tucks", "neck-reset", "back-core": .readyGuard
        case "walk": .trailSense
        case "strength": .training
        default: nil
        }
    }

    public mutating func startPerk(_ perk: Perk) { adventure?.start(perk) }

    /// Takes the Rested perk of a night with 8 hours. It waits as long as the player likes.
    public mutating func claimRested() {
        guard let hero = adventure, hero.restedWaiting > 0, hero.saved(.rested) < Adventure.perkLimit else { return }
        adventure?.restedWaiting -= 1
        adventure?.save(.rested)
    }

    // MARK: Combos

    /// The choice of a day with two different tasks done, or nil. Each day gives one combo.
    /// Yesterday's choice still waits, for tasks done late in the evening.
    public func comboOffer(today: DayKey, calendar: Calendar) -> ComboOffer? {
        guard let hero = adventure else { return nil }
        for day in [today.adding(-1, calendar: calendar), today] where !hero.tookCombo(on: day) {
            let earned = hero.earnedPerks(on: day)
            let open = Perk.combos.filter { $0.parts.allSatisfy(earned.contains) && hero.saved($0) < Adventure.perkLimit }
            if !open.isEmpty { return ComboOffer(day: day, combos: open) }
        }
        return nil
    }

    @discardableResult
    public mutating func claimCombo(_ combo: Perk, from offer: ComboOffer, today: DayKey, calendar: Calendar) -> Bool {
        guard comboOffer(today: today, calendar: calendar) == offer, offer.combos.contains(combo) else { return false }
        adventure?.withDay(offer.day) { $0.combo = combo.rawValue }
        adventure?.save(combo)
        return true
    }

    /// Combos that one more task would open today. Exercise is never suggested on a rest day.
    public func comboHints(today: DayKey, calendar: Calendar) -> [ComboHint] {
        guard let hero = adventure, !hero.tookCombo(on: today) else { return [] }
        let earned = hero.earnedPerks(on: today)
        return Perk.combos.compactMap { combo in
            let missing = combo.parts.filter { !earned.contains($0) }
            guard missing.count == 1, hero.saved(combo) < Adventure.perkLimit, canEarn(missing[0], on: today, calendar: calendar) else { return nil }
            return ComboHint(combo: combo, missing: missing[0])
        }
    }

    private func canEarn(_ perk: Perk, on day: DayKey, calendar: Calendar) -> Bool {
        let rest = isRestDay(day, calendar: calendar)
        return switch perk {
        case .readyGuard, .trailSense: !rest
        // Strength opens in stage 2 and isn't due every day. A sport the player added works too.
        case .training: !rest && quests(on: day, calendar: calendar).contains { self.perk(for: $0) == .training && !isDone($0, on: day) }
        default: true
        }
    }
}

extension Adventure {
    func tookCombo(on day: DayKey) -> Bool { days.contains { $0.day == day && $0.combo != nil } }
}
