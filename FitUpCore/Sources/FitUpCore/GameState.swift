import Foundation

public struct Completion: Codable, Hashable, Sendable {
    public let questID: String
    public let day: DayKey
    public let xp: Int
    /// Only for sports.
    public var session: SportSession?
}

public struct BodyLog: Codable, Hashable, Sendable {
    public var day: DayKey
    public var neck: Int
    public var shoulders: Int
    public var back: Int
    /// Numbness, tingling, weakness or pain that spreads down an arm or leg.
    public var warningSigns: Bool

    public init(day: DayKey, neck: Int, shoulders: Int, back: Int, warningSigns: Bool) {
        self.day = day
        self.neck = neck
        self.shoulders = shoulders
        self.back = back
        self.warningSigns = warningSigns
    }

    public var worst: Int { max(neck, shoulders, back) }
    public var average: Double { Double(neck + shoulders + back) / 3 }
}

public struct WeightLog: Codable, Hashable, Sendable {
    public var day: DayKey
    public var kilograms: Double
}

public struct BreakSettings: Codable, Hashable, Sendable {
    public var enabled = true
    public var intervalMinutes = 120
    public var start = TimeOfDay(10)
    public var end = TimeOfDay(23)
    public init(intervalMinutes: Int = 120) { self.intervalMinutes = intervalMinutes }
}

public enum StageGate: Equatable, Sendable {
    case needsDays(Int)
    case painTooHigh
    case ready
    case finalStage
}

public enum BodyAdvice: Equatable, Sendable {
    case warningSigns
    case highPain
    case notImproving
}

public struct GameState: Codable, Equatable, Sendable {
    public internal(set) var stage = 1
    public internal(set) var stageStarted: DayKey
    public internal(set) var completions: [Completion] = []
    public internal(set) var clearedDays: Set<DayKey> = []
    public internal(set) var bodyLogs: [BodyLog] = []
    public internal(set) var weightLogs: [WeightLog] = []
    public internal(set) var customQuests: [CustomQuest] = []
    public var remindersOn = false
    public var reminderTimes: [String: TimeOfDay] = [:]
    public var mutedQuests: Set<String> = []
    public var breaks = BreakSettings()
    /// Water, sleep and wind-down reminders are placed around this.
    public var wakeTime = TimeOfDay(8)
    public var waterIntervalMinutes = 120
    /// Nil until the player picks a class.
    public internal(set) var adventure: Adventure?

    public init(today: DayKey) { stageStarted = today }

    // Missing keys fall back to defaults, so a save from an older version still loads.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stageStarted = try c.decode(DayKey.self, forKey: .stageStarted)
        stage = try c.decodeIfPresent(Int.self, forKey: .stage) ?? 1
        completions = try c.decodeIfPresent([Completion].self, forKey: .completions) ?? []
        clearedDays = try c.decodeIfPresent(Set<DayKey>.self, forKey: .clearedDays) ?? []
        bodyLogs = try c.decodeIfPresent([BodyLog].self, forKey: .bodyLogs) ?? []
        weightLogs = try c.decodeIfPresent([WeightLog].self, forKey: .weightLogs) ?? []
        customQuests = try c.decodeIfPresent([CustomQuest].self, forKey: .customQuests) ?? []
        remindersOn = try c.decodeIfPresent(Bool.self, forKey: .remindersOn) ?? false
        reminderTimes = try c.decodeIfPresent([String: TimeOfDay].self, forKey: .reminderTimes) ?? [:]
        mutedQuests = try c.decodeIfPresent(Set<String>.self, forKey: .mutedQuests) ?? []
        breaks = try c.decodeIfPresent(BreakSettings.self, forKey: .breaks) ?? BreakSettings()
        // Versions before the water reminders asked for a break every hour. Keep that only if it was chosen.
        if !c.contains(.wakeTime), breaks == BreakSettings(intervalMinutes: 60) { breaks = BreakSettings() }
        wakeTime = try c.decodeIfPresent(TimeOfDay.self, forKey: .wakeTime) ?? TimeOfDay(8)
        waterIntervalMinutes = try c.decodeIfPresent(Int.self, forKey: .waterIntervalMinutes) ?? 120
        adventure = try c.decodeIfPresent(Adventure.self, forKey: .adventure)
    }

    /// The same settings with no progress. Everything that isn't copied here goes, so new saved progress is reset by default.
    public func startedOver(today: DayKey) -> GameState {
        var fresh = GameState(today: today)
        fresh.remindersOn = remindersOn
        // Custom tasks go, so their reminder choices go too.
        let builtIn = Set(Catalog.quests.map(\.id))
        fresh.reminderTimes = reminderTimes.filter { builtIn.contains($0.key) }
        fresh.mutedQuests = mutedQuests.intersection(builtIn)
        fresh.breaks = breaks
        fresh.wakeTime = wakeTime
        fresh.waterIntervalMinutes = waterIntervalMinutes
        return fresh
    }

    // MARK: Quests

    public var unlockedQuests: [Quest] { allQuests.filter { $0.stage <= stage && isOpen($0) } }

    /// A quest that was done before stays open, so an update never takes one away.
    private func isOpen(_ quest: Quest) -> Bool {
        quest.stage < stage || clearedDays.count >= quest.opensAfter || completions.contains { $0.questID == quest.id }
    }

    /// The next bonus quest in this stage and the cleared days left until it opens.
    public var nextOpening: (quest: Quest, daysLeft: Int)? {
        Catalog.quests.filter { $0.stage == stage && !isOpen($0) }
            .min { $0.opensAfter < $1.opensAfter }
            .map { ($0, $0.opensAfter - clearedDays.count) }
    }

    public func count(_ questID: String, on day: DayKey) -> Int {
        completions.count { $0.questID == questID && $0.day == day }
    }

    public func isDone(_ quest: Quest, on day: DayKey) -> Bool {
        if quest.oneTime { return completions.contains { $0.questID == quest.id } }
        return count(quest.id, on: day) >= quest.target
    }

    /// The few quests that clear the day. Bonus and custom quests only earn XP, so they can't make a day harder. Exercises are left out while there are warning signs.
    public func coreQuests(on day: DayKey, calendar: Calendar) -> [Quest] {
        quests(on: day, calendar: calendar).filter { $0.isCore && !isPaused($0, on: day, calendar: calendar) }
    }

    /// Guided routines and sports rest while there are warning signs. Setting up the desk is not exercise.
    public func isPaused(_ quest: Quest, on day: DayKey, calendar: Calendar) -> Bool {
        (quest.kind == .sport || !quest.steps.isEmpty) && quest.id != Catalog.deskSetupID
            && advice(today: day, calendar: calendar) == .warningSigns
    }

    /// Enough of this quest is done for the day to count.
    public func isEnough(_ quest: Quest, on day: DayKey) -> Bool {
        count(quest.id, on: day) >= quest.minimum ?? quest.target
    }

    /// Quests to show for a day. A one-time quest stays visible only until the day it is finished.
    public func quests(on day: DayKey, calendar: Calendar) -> [Quest] {
        unlockedQuests.filter { quest in
            if quest.oneTime {
                return !completions.contains { $0.questID == quest.id && $0.day != day }
            }
            return quest.isScheduled(on: day, calendar: calendar)
        }
    }

    /// Returns the XP earned, or 0 if the quest is locked, paused, not due or already finished. Sports use `logSport`.
    @discardableResult
    public mutating func complete(_ questID: String, on day: DayKey, calendar: Calendar) -> Int {
        guard let quest = quests(on: day, calendar: calendar).first(where: { $0.id == questID }), quest.kind != .sport,
              !isDone(quest, on: day), !isPaused(quest, on: day, calendar: calendar) else { return 0 }
        let xp = reward(for: quest, on: day)
        completions.append(Completion(questID: questID, day: day, xp: xp))
        if meetsCore(day, calendar: calendar) { clearedDays.insert(day) }
        return xp
    }

    /// XP for doing the quest once now. Custom tasks share a daily limit, so levels can't be farmed with them.
    /// For a sport this is the most it can still give today.
    public func reward(for quest: Quest, on day: DayKey) -> Int {
        guard quest.isCustom else { return quest.xp }
        if quest.kind == .sport { return max(0, SportSession.dailyXPLimit - sportXP(on: day)) }
        let earned = completions.reduce(0) {
            $0 + ($1.day == day && $1.session == nil && $1.questID.hasPrefix(CustomQuest.idPrefix) ? $1.xp : 0)
        }
        return min(quest.xp, max(0, CustomQuest.dailyXPLimit - earned))
    }

    public mutating func undo(_ questID: String, on day: DayKey, calendar: Calendar) {
        guard let index = completions.lastIndex(where: { $0.questID == questID && $0.day == day }) else { return }
        completions.remove(at: index)
        if !meetsCore(day, calendar: calendar) { clearedDays.remove(day) }
    }

    private func meetsCore(_ day: DayKey, calendar: Calendar) -> Bool {
        coreQuests(on: day, calendar: calendar).allSatisfy { isEnough($0, on: day) }
    }

    // MARK: Score

    public var totalXP: Int { completions.reduce(0) { $0 + $1.xp } + (adventure?.earnedXP ?? 0) }
    public var level: LevelProgress { LevelProgress(totalXP: totalXP) }
    public func xp(on day: DayKey) -> Int { 
        completions.reduce(0) { $0 + ($1.day == day ? $1.xp : 0) } + (adventure?.earnedXP(on: day) ?? 0)
    }

    /// Cleared days in a row. One missed day is forgiven in any 7 days, and today never breaks a streak.
    public func streak(today: DayKey, calendar: Calendar) -> Int {
        guard let first = clearedDays.min() else { return 0 }
        var day = clearedDays.contains(today) ? today : today.adding(-1, calendar: calendar)
        var total = 0
        var lastForgiven: DayKey?
        while day >= first {
            if clearedDays.contains(day) {
                total += 1
            } else {
                if let last = lastForgiven, day.days(until: last, calendar: calendar) < 7 { break }
                lastForgiven = day
            }
            day = day.adding(-1, calendar: calendar)
        }
        return total
    }

    // MARK: Stages

    public var clearedInStage: Int { clearedDays.count { $0 >= stageStarted } }

    public func gate(today: DayKey, calendar: Calendar) -> StageGate {
        guard let needed = Catalog.stage(stage).daysToClear else { return .finalStage }
        if clearedInStage < needed { return .needsDays(needed - clearedInStage) }
        if let log = bodyLogs.last, log.day.days(until: today, calendar: calendar) <= 3,
           log.warningSigns || log.worst >= 7 { return .painTooHigh }
        return .ready
    }

    @discardableResult
    public mutating func advanceStage(today: DayKey, calendar: Calendar) -> Bool {
        guard gate(today: today, calendar: calendar) == .ready else { return false }
        stage += 1
        adventure?.wardrobe.pulls += Wardrobe.stagePulls
        // Today already counted for the old stage.
        stageStarted = today.adding(1, calendar: calendar)
        return true
    }

    // MARK: Body

    public mutating func log(_ entry: BodyLog, calendar: Calendar) {
        bodyLogs.removeAll { $0.day == entry.day }
        bodyLogs.append(entry)
        bodyLogs.sort { $0.day < $1.day }
        complete(Catalog.checkInID, on: entry.day, calendar: calendar)
        // A corrected check-in can change what the day needs.
        if meetsCore(entry.day, calendar: calendar) { clearedDays.insert(entry.day) }
    }

    public mutating func logWeight(_ kilograms: Double, on day: DayKey, calendar: Calendar) {
        weightLogs.removeAll { $0.day == day }
        weightLogs.append(WeightLog(day: day, kilograms: kilograms))
        weightLogs.sort { $0.day < $1.day }
        complete(Catalog.weighInID, on: day, calendar: calendar)
    }

    public func advice(today: DayKey, calendar: Calendar) -> BodyAdvice? {
        guard let latest = bodyLogs.last, latest.day.days(until: today, calendar: calendar) <= 3 else { return nil }
        if latest.warningSigns { return .warningSigns }
        if latest.worst >= 8 { return .highPain }
        guard bodyLogs.count >= 6, bodyLogs[0].day.days(until: today, calendar: calendar) >= 14 else { return nil }
        let before = bodyLogs.prefix(3).map(\.average).reduce(0, +) / 3
        let now = bodyLogs.suffix(3).map(\.average).reduce(0, +) / 3
        return now >= 3 && now > before - 1 ? .notImproving : nil
    }
}
