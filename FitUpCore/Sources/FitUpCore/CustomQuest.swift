import Foundation

/// One timed step of a custom guided routine.
public struct CustomStep: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var seconds: Int

    public init(id: UUID = UUID(), name: String = "", seconds: Int = 30) {
        self.id = id
        self.name = name
        self.seconds = seconds
    }
}

/// A task the player made. Add, change and delete it through `GameState`.
public struct CustomQuest: Codable, Hashable, Identifiable, Sendable {
    public static let idPrefix = "custom-"
    public static let maxCount = 30
    public static let maxTitleLength = 60
    public static let xpRange = 5...50
    /// XP that all custom tasks together, without sports, can give in a day.
    public static let dailyXPLimit = 100
    public static let targetRange = 1...10
    public static let stepSecondsRange = 5...1800

    public let id: String
    public var title: String
    public var detail: String
    /// SF Symbol name.
    public var symbol: String
    /// Earned each time it is done.
    public var xp: Int
    /// Times per day.
    public var target: Int
    /// Calendar weekdays (1 = Sunday). Empty means every day.
    public var weekdays: Set<Int>
    public var oneTime: Bool
    public var reminder: TimeOfDay?
    /// With steps it opens as a guided routine. Without steps it is one tap.
    public var steps: [CustomStep]
    /// Set for a sport, which earns XP by minutes and effort in place of `xp`.
    public internal(set) var sport: Sport?

    public init(
        title: String = "", detail: String = "", symbol: String = "star.fill", xp: Int = 20, target: Int = 1,
        weekdays: Set<Int> = [], oneTime: Bool = false, reminder: TimeOfDay? = nil, steps: [CustomStep] = []
    ) {
        id = Self.idPrefix + UUID().uuidString
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.xp = xp
        self.target = target
        self.weekdays = weekdays
        self.oneTime = oneTime
        self.reminder = reminder
        self.steps = steps
    }

    public var isValid: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// Trimmed and kept within limits, so any input is safe to store.
    var normalized: CustomQuest {
        var q = self
        q.title = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxTitleLength))
        q.detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        q.xp = xp.clamped(to: Self.xpRange)
        q.target = oneTime || sport != nil ? 1 : target.clamped(to: Self.targetRange)
        q.weekdays = weekdays.intersection(1...7)
        // Every day is stored as empty, which needs one reminder instead of seven.
        if oneTime || q.weekdays.count == 7 { q.weekdays = [] }
        q.steps = sport != nil ? [] : steps.compactMap { step in
            let name = step.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            return CustomStep(id: step.id, name: name, seconds: step.seconds.clamped(to: Self.stepSecondsRange))
        }
        return q
    }

    var quest: Quest {
        let routine = steps.map { ExerciseStep($0.name, dose: Self.duration($0.seconds), cue: "", seconds: $0.seconds) }
        return Quest(
            id: id, title: title, detail: detail, symbol: symbol, kind: sport != nil ? .sport : routine.isEmpty ? .habit : .routine(routine),
            stage: 1, xp: xp, target: target, weekdays: weekdays, oneTime: oneTime, reminder: reminder)
    }

    static func duration(_ seconds: Int) -> String {
        let (m, s) = (seconds / 60, seconds % 60)
        return m == 0 ? "\(s) sec" : s == 0 ? "\(m) min" : "\(m) min \(s) sec"
    }

    /// Starting points for the add screen. Each access makes fresh ids.
    public static var templates: [CustomQuest] {
        [
            CustomQuest(title: "Rest your eyes", detail: "Look at something far away for 20 seconds.", symbol: "eye.fill", xp: 5, target: 4),
            CustomQuest(title: "Wrist and hand stretch", detail: "Good before the first match.", symbol: "hand.raised.fill", xp: 15, reminder: TimeOfDay(15), steps: [
                CustomStep(name: "Wrist circles"),
                CustomStep(name: "Palm up stretch, left"),
                CustomStep(name: "Palm up stretch, right"),
                CustomStep(name: "Open and close your hands"),
            ]),
            CustomQuest(title: "Get some daylight", detail: "10 minutes outside.", symbol: "sun.max.fill", xp: 20, reminder: TimeOfDay(8)),
            CustomQuest(title: "Read", detail: "10 pages.", symbol: "book.fill", xp: 20, reminder: TimeOfDay(21)),
            CustomQuest(title: "Clean your desk", detail: "5 minutes.", symbol: "sparkles", xp: 20, weekdays: [7], reminder: TimeOfDay(10)),
        ]
    }

    /// SF Symbols for the icon picker.
    public static let symbols = [
        "star.fill", "drop.fill", "eye.fill", "hand.raised.fill", "sun.max.fill", "moon.fill", "book.fill", "bed.double.fill",
        "figure.walk", "figure.run", "figure.flexibility", "dumbbell.fill", "fork.knife", "cup.and.saucer.fill", "pills.fill",
        "leaf.fill", "heart.fill", "brain.head.profile", "shower.fill", "sparkles", "music.note", "phone.fill", "cart.fill",
        "gamecontroller.fill",
    ]
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self { min(max(self, range.lowerBound), range.upperBound) }
}

extension Quest {
    public var isCustom: Bool { id.hasPrefix(CustomQuest.idPrefix) }
}

extension GameState {
    /// Built-in quests from every stage, then the player's own.
    public var allQuests: [Quest] { Catalog.quests + customQuests.map(\.quest) }

    public func quest(_ id: String) -> Quest? { allQuests.first { $0.id == id } }

    public var canAddCustom: Bool { customQuests.count < CustomQuest.maxCount }

    /// The quest as the edit screen should show it, with any reminder change made in Settings.
    public func customQuest(_ id: String) -> CustomQuest? {
        guard var found = customQuests.first(where: { $0.id == id }) else { return nil }
        found.reminder = mutedQuests.contains(id) ? nil : reminderTimes[id] ?? found.reminder
        return found
    }

    /// Returns false if the title is empty, the list is full or the quest was already added.
    @discardableResult
    public mutating func addCustom(_ quest: CustomQuest) -> Bool {
        guard quest.isValid, canAddCustom, !customQuests.contains(where: { $0.id == quest.id }) else { return false }
        customQuests.append(quest.normalized)
        return true
    }

    /// XP already earned keeps its old value.
    @discardableResult
    public mutating func updateCustom(_ quest: CustomQuest) -> Bool {
        guard quest.isValid, let index = customQuests.firstIndex(where: { $0.id == quest.id }) else { return false }
        customQuests[index] = quest.normalized
        // The saved quest now holds the reminder choice.
        reminderTimes[quest.id] = nil
        mutedQuests.remove(quest.id)
        return true
    }

    /// Removes the quest and its reminder. XP already earned stays.
    public mutating func deleteCustom(_ id: String) {
        guard let index = customQuests.firstIndex(where: { $0.id == id }) else { return }
        customQuests.remove(at: index)
        reminderTimes[id] = nil
        mutedQuests.remove(id)
    }

    public mutating func moveCustom(_ id: String, to position: Int) {
        guard let index = customQuests.firstIndex(where: { $0.id == id }) else { return }
        let quest = customQuests.remove(at: index)
        customQuests.insert(quest, at: position.clamped(to: 0...customQuests.count))
    }
}
