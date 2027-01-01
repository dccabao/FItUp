import Foundation

public struct PlannedReminder: Hashable, Identifiable, Sendable {
    public let id: String
    public let questID: String
    public let title: String
    public let body: String
    public let time: TimeOfDay
    /// Nil repeats every day.
    public let weekday: Int?
}

extension GameState {
    /// iOS keeps at most 64 pending notifications per app. This leaves room for snoozes.
    public static let reminderLimit = 60

    public func reminderTime(for quest: Quest) -> TimeOfDay? {
        if let chosen = reminderTimes[quest.id] { return chosen }
        switch quest.id {
        case Catalog.sleepID: return TimeOfDay(minutes: bedtime.minutes - 30)
        case Catalog.windDownID: return TimeOfDay(minutes: bedtime.minutes - 90)
        default: return quest.reminder
        }
    }

    /// 8 hours before waking up.
    public var bedtime: TimeOfDay { TimeOfDay(minutes: wakeTime.minutes - 8 * 60) }

    /// Starts 30 minutes after waking and stops at least 2 hours before bedtime.
    public var waterTimes: [TimeOfDay] {
        stride(from: 30, through: 14 * 60, by: max(30, waterIntervalMinutes))
            .map { TimeOfDay(minutes: wakeTime.minutes + $0) }
    }

    public var reminderPlan: [PlannedReminder] {
        guard remindersOn else { return [] }
        var plan: [PlannedReminder] = []
        for quest in unlockedQuests where !mutedQuests.contains(quest.id) {
            guard let time = reminderTime(for: quest) else { continue }
            let days: [Int?] = quest.weekdays.isEmpty ? [nil] : quest.weekdays.sorted()
            for weekday in days {
                // Times before the 4 AM rollover belong to the night of the scheduled day.
                let fireDay = weekday.map { time.hour < DayKey.rolloverHour ? $0 % 7 + 1 : $0 }
                plan.append(PlannedReminder(
                    id: "quest.\(quest.id).\(weekday ?? 0)", questID: quest.id, title: quest.title,
                    body: quest.id == Catalog.sleepID
                        ? "Finish up now. Lights out in 30 minutes gives you 8 hours."
                        : "\(quest.detail) +\(quest.xp) XP", time: time, weekday: fireDay))
            }
        }
        if !mutedQuests.contains(Catalog.waterID) {
            plan += waterTimes.map {
                PlannedReminder(
                    id: "water.\($0.minutes)", questID: Catalog.waterID, title: "Refill your mana",
                    body: "Drink a glass of water. +5 XP", time: $0, weekday: nil)
            }
        }
        for time in breakTimes.prefix(Self.reminderLimit - plan.count) {
            plan.append(PlannedReminder(
                id: "break.\(time.minutes)", questID: Catalog.breaksID, title: "Respawn your back",
                body: "Stand up and walk for 2 minutes. In a match? Go right after it. +5 XP", time: time, weekday: nil))
        }
        return plan
    }

    /// The window may cross midnight, for example 2 PM to 1 AM.
    public var breakTimes: [TimeOfDay] {
        guard breaks.enabled else { return [] }
        let step = max(30, breaks.intervalMinutes)
        var length = breaks.end.minutes - breaks.start.minutes
        if length <= 0 { length += 1440 }
        return stride(from: step, through: min(length, 1439), by: step).map { TimeOfDay(minutes: breaks.start.minutes + $0) }
    }
}
