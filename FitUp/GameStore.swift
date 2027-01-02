import FitUpCore
import Observation
import SwiftUI

struct Celebration: Equatable, Identifiable {
    let id = UUID()
    let xp: Int
    let title: String
    let newLevel: Int?
    let dayCleared: Bool

    var headline: String {
        if let newLevel { return "Level \(newLevel)!" }
        return dayCleared ? "Day cleared!" : "+\(xp) XP"
    }

    var subtitle: String {
        newLevel == nil && !dayCleared ? title : "\(title), +\(xp) XP"
    }
}

@MainActor @Observable
final class GameStore {
    static let shared = GameStore(file: SaveFile(url: .applicationSupportDirectory.appending(path: "save.json")))

    private(set) var state: GameState
    private(set) var today: DayKey
    private(set) var saveFailed = false
    var celebration: Celebration?
    /// Quest to open after a tap on its notification.
    var questToOpen: String?
    /// The latest casts by hand, one for each second.
    private(set) var taps: [Tap] = []
    private(set) var stepAccess = StepCounter.access

    @ObservationIgnored private let file: SaveFile

    init(file: SaveFile) {
        self.file = file
        let today = DayKey(.now, calendar: Self.calendar)
        self.today = today
        state = file.load() ?? GameState(today: today)
    }

    /// Saved days are Gregorian, whatever calendar the phone shows.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }

    var calendar: Calendar { Self.calendar }

    // MARK: Changes

    /// Every change goes through here, so it is saved and the reminders follow it.
    @discardableResult
    func update<T>(_ change: (inout GameState) -> T) -> T {
        var next = state
        // Time that already passed counts with the old gear, then the change gets its rewards.
        next.syncAdventure(now: .now, calendar: calendar)
        let result = change(&next)
        next.syncAdventure(now: .now, calendar: calendar)
        guard next != state else { return result }
        let remindersChanged = plan(for: next) != plan(for: state)
        state = next
        save()
        if remindersChanged { syncReminders() }
        return result
    }

    func binding<Value>(_ keyPath: WritableKeyPath<GameState, Value> & Sendable) -> Binding<Value> {
        Binding {
            self.state[keyPath: keyPath]
        } set: { value in
            self.update { $0[keyPath: keyPath] = value }
        }
    }

    func save() {
        do {
            try file.save(state)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }

    /// Deletes all progress for good and keeps the settings. Returns false when it could not be saved, and then nothing is deleted.
    func startOver() -> Bool {
        let now = DayKey(.now, calendar: calendar)
        let fresh = state.startedOver(today: now)
        do { try file.save(fresh) } catch { return false }
        try? file.deleteBackups()
        today = now
        state = fresh
        saveFailed = false
        celebration = nil
        questToOpen = nil
        taps = []
        ReminderCenter.shared.sync(state, plan: plan(for: state), startingOver: true)
        return true
    }

    func syncReminders() { ReminderCenter.shared.sync(state, plan: plan(for: state)) }

    private func plan(for state: GameState) -> [PlannedReminder] {
        state.reminderPlan(today: DayKey(.now, calendar: calendar), calendar: calendar)
    }

    func refreshDay() {
        let now = DayKey(.now, calendar: calendar)
        guard now != today else { return }
        today = now
        // Exercise reminders come back once an old warning lapses.
        syncReminders()
    }

    // MARK: Play

    var quests: [Quest] { state.quests(on: today, calendar: calendar) }
    var streak: Int { state.streak(today: today, calendar: calendar) }
    var gate: StageGate { state.gate(today: today, calendar: calendar) }
    var advice: BodyAdvice? { state.advice(today: today, calendar: calendar) }

    func complete(_ quest: Quest) {
        let last = state.count(quest.id, on: today) + 1 >= quest.target
        // A glass of water is a quick tap. Only the last one gets the banner.
        celebrating(quest.target > 1 && last ? "\(quest.title), \(quest.target) of \(quest.target)" : quest.title,
                    quiet: quest.id == Catalog.waterID && !last) {
            $0.complete(quest.id, on: self.today, calendar: self.calendar)
        }
    }

    func logSport(_ quest: Quest, _ session: SportSession) {
        celebrating(quest.title) { $0.logSport(quest.id, session, on: self.today, calendar: self.calendar) }
    }

    func undo(_ quest: Quest) {
        refreshDay()
        celebration = nil
        update { $0.undo(quest.id, on: today, calendar: calendar) }
    }

    func checkIn(neck: Int, shoulders: Int, back: Int, warningSigns: Bool) {
        celebrating("Body check-in") {
            $0.log(BodyLog(day: self.today, neck: neck, shoulders: shoulders, back: back, warningSigns: warningSigns),
                   calendar: self.calendar)
        }
        // Warning signs can change which reminders should go off.
        syncReminders()
    }

    func logWeight(_ kilograms: Double) {
        celebrating("Weigh-in") { $0.logWeight(kilograms, on: self.today, calendar: self.calendar) }
    }

    func startNextStage() {
        refreshDay()
        if update({ $0.advanceStage(today: today, calendar: calendar) }) { SoundPlayer.shared.play(.badge) }
    }

    /// The "Done" button on a notification. It counts for the day the reminder was delivered.
    func completeFromNotification(_ questID: String, delivered: Date) {
        refreshDay()
        let day = DayKey(delivered, calendar: calendar)
        update { _ = $0.complete(questID, on: day, calendar: calendar) }
    }

    /// A quiet change shows no banner, unless it raised the level or cleared the day.
    private func celebrating(_ title: String, quiet: Bool = false, _ change: (inout GameState) -> Void) {
        refreshDay()
        // Idle XP up to now must not show up as part of this task.
        syncAdventure()
        let before = state
        update(change)
        let earned = state.totalXP - before.totalXP
        guard earned > 0 else { return }
        let party = Celebration(
            xp: earned, title: title,
            newLevel: state.level.level > before.level.level ? state.level.level : nil,
            dayCleared: state.clearedDays.contains(today) && !before.clearedDays.contains(today))
        if !quiet || party.newLevel != nil || party.dayCleared { celebration = party }
        let effect = sound(for: party, since: before)
        SoundPlayer.shared.play(effect, volume: quiet && effect == .task ? 0.4 : 1)
    }

    /// One sound for each change, for the biggest thing that happened.
    private func sound(for party: Celebration, since before: GameState) -> SoundEffect {
        if state.level.rank != before.level.rank { return .rankUp }
        if party.newLevel != nil { return .levelUp }
        let newBadge = state.badges.count(where: \.earned) > before.badges.count(where: \.earned)
        return newBadge || party.dayCleared ? .badge : .task
    }

    // MARK: Hero

    var heroNeedsYou: Bool { state.adventure?.expeditionResult != nil || state.runOffer != nil || state.adventure?.storyRewardWaits == true
        || state.comboOffer(today: today, calendar: calendar) != nil || !state.habitOffers.isEmpty || state.canSpecialize || (state.adventure?.freeStars(level: state.level.level) ?? 0) > 0
        || (state.adventure?.freePassives(level: state.level.level) ?? 0) > 0 }

    /// Moves the hero up to now. Time is replayed from the last save, so only real events need a new one.
    func syncAdventure() {
        var next = state
        let events = next.syncAdventure(now: .now, calendar: calendar)
        guard next != state else { return }
        state = next
        if !events.isEmpty { save() }
    }

    func chooseClass(_ heroClass: HeroClass) {
        update { $0.chooseClass(heroClass, now: .now, calendar: self.calendar) }
    }

    /// A skill cast by hand, and the second of the fight in which it shows.
    struct Tap: Equatable {
        let skill: Skill
        let second: Int
        /// The monster it lands on, which the scene keeps in reach.
        let enemy: Int?
    }

    func tap(_ skill: Skill) {
        let now = Date.now
        guard update({ $0.tap(skill, now: now) }) != nil else { return }
        // Quick taps line up, so every cast shows.
        let second = max(Int(now.timeIntervalSinceReferenceDate), taps.last?.second ?? 0) + 1
        let hero = state.adventure(at: Date(timeIntervalSinceReferenceDate: Double(second)), level: state.level.level)
        taps = taps.suffix(3) + [Tap(skill: skill, second: second, enemy: hero?.enemyNumber)]
    }

    /// A cast by hand needs its monster in reach, so that one skips the rest of its walk.
    func isTapped(_ hero: Adventure, time: Double) -> Bool {
        taps.contains { $0.second == Int(time) || (Double($0.second) <= time && $0.enemy == hero.enemyNumber) }
    }

    /// What this second of the fight shows and sounds like, casts by hand included.
    func blow(_ hero: Adventure, second: Int, level: Int) -> Blow {
        hero.blow(second: second, level: level, tapped: taps.first { $0.second == second }?.skill)
    }

    /// Works out a ready-made build without freezing the screen. Drops it when the player moved on meanwhile.
    func use(_ recipe: BuildRecipe) async {
        guard let hero = state.adventure else { return }
        let level = state.level.level
        let build = await Task.detached(priority: .userInitiated) { hero.recipe(recipe, level: level) }.value
        guard let now = state.adventure, now.heroClass == hero.heroClass, now.activeBuild == hero.activeBuild, now.build == hero.build else { return }
        update { $0.replaceBuild(with: build) }
    }

    /// Asks for Motion access the first time.
    func turnOnSteps() async {
        await readSteps()
        stepAccess = StepCounter.access
    }

    func refreshSteps() async {
        stepAccess = StepCounter.access
        if stepAccess == .on { await readSteps() }
    }

    private func readSteps() async {
        guard state.adventure != nil else { return }
        // The iPhone keeps a week of steps, so days without opening the app still count.
        for back in 0..<7 {
            let day = today.adding(-back, calendar: calendar)
            guard let steps = await StepCounter.steps(on: day, calendar: calendar) else { continue }
            var next = state
            next.recordSteps(steps, on: day)
            if next != state { update { $0.recordSteps(steps, on: day) } }
        }
    }

    // MARK: Reminders

    /// Returns false when notifications are blocked for the app.
    func setReminders(_ on: Bool) async -> Bool {
        if on {
            guard await ReminderCenter.shared.requestPermission() else { return false }
        }
        update { $0.remindersOn = on }
        return true
    }
}
