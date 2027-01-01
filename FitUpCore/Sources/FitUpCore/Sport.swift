import Foundation

public enum Sport: String, CaseIterable, Codable, Identifiable, Sendable {
    case pickleball, basketball, badminton, volleyball, running, cycling, swimming, boxing, gym
    /// Any sport that is not in the list. The player gives it a name.
    case other

    public var id: Self { self }

    public var title: String { self == .other ? "Other sport" : rawValue.capitalized }

    /// SF Symbol name.
    public var symbol: String {
        switch self {
        case .pickleball: "figure.pickleball"
        case .basketball: "figure.basketball"
        case .badminton: "figure.badminton"
        case .volleyball: "figure.volleyball"
        case .running: "figure.run"
        case .cycling: "figure.outdoor.cycle"
        case .swimming: "figure.pool.swim"
        case .boxing: "figure.boxing"
        case .gym: "dumbbell.fill"
        case .other: "sportscourt.fill"
        }
    }
}

public enum Effort: String, CaseIterable, Codable, Identifiable, Sendable {
    case easy, moderate, hard

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    public var detail: String {
        switch self {
        case .easy: "You can chat the whole time."
        case .moderate: "You can talk, but not sing."
        case .hard: "You can only say a few words."
        }
    }

    /// Close together on purpose, so going harder is never the way to win.
    var xpPer10Minutes: Int {
        switch self {
        case .easy: 12
        case .moderate: 15
        case .hard: 17
        }
    }
}

/// How long and how hard one sport session was.
public struct SportSession: Codable, Hashable, Sendable {
    public static let minutesRange = 5...240
    /// XP that all sports together can give in a day. An easy 50 minutes reaches it, so longer or harder gives no more.
    public static let dailyXPLimit = 60

    public static let warmUp = [
        ExerciseStep("Walk or jog in place", dose: "2 min", cue: "Start slow until you feel warm.", seconds: 120),
        ExerciseStep("Arm circles", dose: "30 sec each way", cue: "Small to big, shoulders relaxed.", seconds: 60),
        ExerciseStep("Leg swings", dose: "30 sec per leg", cue: "Hold on to something.", seconds: 60),
        ExerciseStep("Practice moves", dose: "1 min", cue: "Play at half speed first.", seconds: 60),
    ]

    public let minutes: Int
    public let effort: Effort

    public init(minutes: Int, effort: Effort) {
        self.minutes = minutes.clamped(to: Self.minutesRange)
        self.effort = effort
    }

    /// Before the daily limit.
    var xp: Int { minutes * effort.xpPer10Minutes / 10 }
}

extension CustomQuest {
    public init(sport: Sport) {
        self.init(title: sport == .other ? "" : sport.title, symbol: sport.symbol)
        self.sport = sport
    }
}

extension GameState {
    /// XP from sports on a day.
    public func sportXP(on day: DayKey) -> Int {
        completions.reduce(0) { $0 + ($1.day == day && $1.session != nil ? $1.xp : 0) }
    }

    /// XP this session would earn now.
    public func reward(for session: SportSession, on day: DayKey) -> Int {
        min(session.xp, max(0, SportSession.dailyXPLimit - sportXP(on: day)))
    }

    /// Finishes a sport quest. Returns the XP earned, or 0 if it is not due, paused, already done or over the daily limit.
    @discardableResult
    public mutating func logSport(_ questID: String, _ session: SportSession, on day: DayKey, calendar: Calendar) -> Int {
        guard let quest = quests(on: day, calendar: calendar).first(where: { $0.id == questID }), quest.kind == .sport,
              !isDone(quest, on: day), !isPaused(quest, on: day, calendar: calendar) else { return 0 }
        let xp = reward(for: session, on: day)
        completions.append(Completion(questID: questID, day: day, xp: xp, session: session))
        return xp
    }

    public func earned(_ questID: String, on day: DayKey) -> Int {
        completions.reduce(0) { $0 + ($1.questID == questID && $1.day == day ? $1.xp : 0) }
    }

    public func session(_ questID: String, on day: DayKey) -> SportSession? {
        completions.last { $0.questID == questID && $0.day == day }?.session
    }

    /// The newest session of this quest, as a starting point for the next one.
    public func lastSession(_ questID: String) -> SportSession? {
        completions.last { $0.questID == questID && $0.session != nil }?.session
    }
}
