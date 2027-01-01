import Foundation

public struct Completion: Codable, Hashable, Sendable {
    public let questID: String
    public let day: DayKey
    public let xp: Int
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
    public var intervalMinutes = 60
    public var start = TimeOfDay(10)
    public var end = TimeOfDay(23)
    public init() {}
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
    public var rewards: Rewards

    public init(today: DayKey, seed: UInt64 = .random(in: .min ... .max)) {
        stageStarted = today
        rewards = Rewards(since: today, seed: seed)
    }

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
        let xp = completions.reduce(0) { $0 + $1.xp }
        rewards = try c.decodeIfPresent(Rewards.self, forKey: .rewards)
            ?? Self.firstRewards(stageStarted: stageStarted, clearedDays: clearedDays, level: LevelProgress(totalXP: xp).level)
    }

    // MARK: Quests

    public var unlockedQuests: [Quest] { allQuests.filter { $0.stage <= stage } }

    public func count(_ questID: String, on day: DayKey) -> Int {
        completions.count { $0.questID == questID && $0.day == day }
    }

    public func isDone(_ quest: Quest, on day: DayKey) -> Bool {
        if quest.oneTime { return completions.contains { $0.questID == quest.id } }
        return count(quest.id, on: day) >= quest.target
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

    /// Returns the XP earned, or 0 if the quest is locked, not due or already finished.
    @discardableResult
    public mutating func complete(_ questID: String, on day: DayKey, calendar: Calendar) -> Int {
        guard let quest = quests(on: day, calendar: calendar).first(where: { $0.id == questID }),
              !isDone(quest, on: day) else { return 0 }
        let xp = earnedXP(quest, on: day, calendar: calendar)
        completions.append(Completion(questID: questID, day: day, xp: xp))
        refreshCleared(day, calendar: calendar)
        payLevelUp(on: day)
        return xp
    }

    public mutating func undo(_ questID: String, on day: DayKey, calendar: Calendar) {
        guard let index = completions.lastIndex(where: { $0.questID == questID && $0.day == day }) else { return }
        completions.remove(at: index)
        refreshCleared(day, calendar: calendar)
    }

    /// A day is cleared when at least half of its regular built-in quests are done.
    /// Custom quests only earn XP, so adding them can't make a day harder or skip a stage.
    private mutating func refreshCleared(_ day: DayKey, calendar: Calendar) {
        let due = quests(on: day, calendar: calendar).filter { !$0.oneTime && !$0.isCustom }
        let done = due.count { isDone($0, on: day) }
        if !due.isEmpty && done * 2 >= due.count { clearedDays.insert(day) } else { clearedDays.remove(day) }
    }

    // MARK: Score

    public var totalXP: Int { completions.reduce(0) { $0 + $1.xp } }
    public var level: LevelProgress { LevelProgress(totalXP: totalXP) }
    public func xp(on day: DayKey) -> Int { completions.reduce(0) { $0 + ($1.day == day ? $1.xp : 0) } }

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
        rewards.pulls += 3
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
