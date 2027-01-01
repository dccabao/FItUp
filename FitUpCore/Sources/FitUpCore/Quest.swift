import Foundation

public struct TimeOfDay: Hashable, Codable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(_ hour: Int, _ minute: Int = 0) {
        self.hour = hour
        self.minute = minute
    }

    public var minutes: Int { hour * 60 + minute }

    public init(minutes: Int) {
        let wrapped = ((minutes % 1440) + 1440) % 1440
        self.init(wrapped / 60, wrapped % 60)
    }
}

public struct ExerciseStep: Hashable, Sendable {
    public let name: String
    public let dose: String
    public let cue: String
    public let seconds: Int

    public init(_ name: String, dose: String, cue: String, seconds: Int) {
        self.name = name
        self.dose = dose
        self.cue = cue
        self.seconds = seconds
    }
}

public struct Quest: Identifiable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Guided routine with a timer for each step.
        case routine([ExerciseStep])
        /// One tap when it is done.
        case habit
        /// Movement breaks, counted up to `target`.
        case breaks
        case checkIn
        case weighIn
        /// Finished by logging minutes and effort.
        case sport
    }

    public let id: String
    public let title: String
    public let detail: String
    public let symbol: String
    public let kind: Kind
    public let stage: Int
    public let xp: Int
    public var target = 1
    /// Count that is enough to clear the day. Nil means the quest is a bonus.
    public var minimum: Int?
    /// Cleared days needed before this quest shows up in its own stage.
    public var opensAfter = 0
    /// Calendar weekdays (1 = Sunday). Empty means every day.
    public var weekdays: Set<Int> = []
    public var oneTime = false
    public var reminder: TimeOfDay?

    public var isCore: Bool { minimum != nil }

    public var steps: [ExerciseStep] {
        if case .routine(let steps) = kind { steps } else { [] }
    }

    public func isScheduled(on day: DayKey, calendar: Calendar) -> Bool {
        weekdays.isEmpty || weekdays.contains(day.weekday(calendar: calendar))
    }
}

public struct Stage: Identifiable, Hashable, Sendable {
    public let id: Int
    public let title: String
    public let goal: String
    public let symbol: String
    /// Cleared days needed before the next stage opens. Nil on the last stage.
    public let daysToClear: Int?
}
