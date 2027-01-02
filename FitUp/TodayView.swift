import FitUpCore
import SwiftUI

struct TodayView: View {
    @Environment(GameStore.self) private var store
    @State private var routine: Quest?
    @State private var form: Quest?
    @State private var editing: TaskEdit?
    @State private var showingTasks = false

    var body: some View {
        let quests = store.quests
        let core = store.state.coreQuests(on: store.today, calendar: store.calendar)
        let bonus = quests.filter { !core.contains($0) }
        let left = bonus.filter { !store.state.isDone($0, on: store.today) }
        let paused = left.filter { store.state.isPaused($0, on: store.today, calendar: store.calendar) }
        let due = left.filter { !paused.contains($0) }
        let done = bonus.filter { store.state.isDone($0, on: store.today) }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    PlayerCard()
                    if let advice = store.advice { AdviceBanner(advice: advice) }
                    if store.saveFailed { SaveFailedCard() }

                    header("Today's \(core.count)")
                    Text(coreStatus(core)).font(.subheadline).foregroundStyle(.secondary)
                    ForEach(core) { row($0) }
                    ComboCard()

                    if !due.isEmpty {
                        header("Bonus")
                        Text("Optional. Skip these and the day still counts.").font(.subheadline).foregroundStyle(.secondary)
                        ForEach(due) { row($0) }
                    }
                    if !paused.isEmpty {
                        header("Paused")
                        Text("Exercises rest while you have warning signs. The day counts without them.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        ForEach(paused) { row($0).disabled(true).opacity(0.6) }
                    }
                    if !done.isEmpty {
                        header("Bonus done")
                        ForEach(done) { row($0) }
                    }
                    if let next = store.state.nextOpening {
                        Label("\(next.quest.title) opens after ^[\(next.daysLeft) more cleared day](inflect: true).", systemImage: "lock.fill")
                            .font(.footnote).foregroundStyle(.secondary).padding(.top, 8)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
                .animation(.snappy, value: due)
            }
            .arenaBackground()
            .navigationTitle("Today")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    if !store.state.customQuests.isEmpty {
                        Button("My tasks", systemImage: "list.bullet") { showingTasks = true }
                    }
                    Button("New task", systemImage: "plus") { editing = .new }.disabled(!store.state.canAddCustom)
                }
            }
        }
        .fullScreenCover(item: $routine) { RoutineView(quest: $0) }
        .sheet(item: $form) { quest in
            switch quest.kind {
            case .weighIn: WeightSheet()
            case .sport: SportLogView(quest: quest)
            default: CheckInView()
            }
        }
        .sheet(item: $editing) { TaskEditor(quest: $0.quest, isNew: $0.isNew) }
        .sheet(isPresented: $showingTasks) { MyTasksView() }
        .onChange(of: store.questToOpen, initial: true) { _, id in
            guard let id else { return }
            store.questToOpen = nil
            store.refreshDay()
            // Opening a habit from a notification must not complete it by itself.
            if let quest = store.quests.first(where: { $0.id == id }),
               !store.state.isDone(quest, on: store.today), !quest.isOneTap,
               !store.state.isPaused(quest, on: store.today, calendar: store.calendar) { open(quest) }
        }
    }

    private func coreStatus(_ core: [Quest]) -> String {
        if store.state.clearedDays.contains(store.today) { return "Day cleared. GG." }
        let enough = core.count { store.state.isEnough($0, on: store.today) }
        return "\(enough) of \(core.count) done. Finish them to clear the day."
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.title3.bold()).padding(.top, 8).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func row(_ quest: Quest) -> some View {
        let row = QuestRow(quest: quest) { open(quest) }
        if quest.isCustom {
            row.contextMenu {
                Button("Edit task", systemImage: "pencil") { editing = store.edit(quest.id) }
            }
        } else {
            row
        }
    }

    private func open(_ quest: Quest) {
        switch quest.kind {
        case .checkIn, .weighIn, .sport: form = quest
        case .routine where !quest.steps.isEmpty: routine = quest
        case .routine, .habit, .breaks: store.complete(quest)
        }
    }
}

extension Quest {
    /// Finished with one tap on its row, without another screen.
    var isOneTap: Bool {
        switch kind {
        case .habit, .breaks: true
        case .routine(let steps): steps.isEmpty
        case .checkIn, .weighIn, .sport: false
        }
    }
}

private struct PlayerCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let level = store.state.level
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { avatar; title(level); Spacer(); streak }
                VStack(alignment: .leading, spacing: 8) { avatar; title(level); streak }
            }
            MeterBar(fraction: level.fraction)
            Text("\(level.xpIntoLevel) / \(level.xpForNext) XP to level \(level.level + 1)")
                .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
        }
        .cardStyle()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level.level), \(level.rank)")
        .accessibilityValue("\(level.xpIntoLevel) of \(level.xpForNext) XP. Streak \(store.streak) days.")
    }

    private func title(_ level: LevelProgress) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("LEVEL \(level.level)").font(.caption.bold()).foregroundStyle(Color.accentColor)
            Text(level.rank).font(.title.bold()).fontDesign(.rounded)
        }
    }

    /// The same hero as in the fights, wearing the same gear.
    @ViewBuilder
    private var avatar: some View {
        if let look = store.state.adventure?.look { HeroPortrait(look: look).frame(width: 64, height: 64) }
    }

    private var streak: some View {
        Label("^[\(store.streak) day](inflect: true)", systemImage: "flame.fill")
            .font(.headline)
            .foregroundStyle(store.streak > 0 ? Color.ember : Color.secondary)
            .fixedSize()
    }
}

private struct SaveFailedCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Progress could not be saved", systemImage: "externaldrive.badge.exclamationmark").font(.headline)
            Text("Free up some space on your iPhone, then try again.").font(.subheadline)
            Button("Try again") { store.save() }
        }
        .cardStyle()
    }
}

struct QuestRow: View {
    @Environment(GameStore.self) private var store
    let quest: Quest
    let action: () -> Void

    var body: some View {
        let count = store.state.count(quest.id, on: store.today)
        let done = store.state.isDone(quest, on: store.today)
        let canEdit = quest.kind == .checkIn || quest.kind == .weighIn
        let session = store.state.session(quest.id, on: store.today)
        // A finished sport shows what it earned, because that depends on the minutes.
        let xp = !done ? store.state.reward(for: quest, on: store.today)
            : session == nil ? quest.xp : store.state.earned(quest.id, on: store.today)

        HStack(spacing: 8) {
            Button(action: action) {
                HStack(spacing: 14) {
                    Image(systemName: done ? "checkmark" : quest.symbol)
                        .font(.title3.bold())
                        .foregroundStyle(done ? Color.onAccent : Color.accentColor)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge) // The circle does not grow with the text size.
                        .frame(width: 46, height: 46)
                        .background(done ? Color.accentColor : Color.track, in: .circle)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title).font(.headline)
                        if !done && !quest.detail.isEmpty {
                            Text(quest.detail).font(.subheadline).foregroundStyle(.secondary)
                        }
                        if let session {
                            Text("\(session.minutes) min, \(session.effort.title.lowercased())").font(.subheadline).foregroundStyle(.secondary)
                        }
                        if quest.target > 1 {
                            MeterBar(fraction: Double(count) / Double(quest.target))
                            Text("\(count)/\(quest.target)\(goalNote(count: count, done: done))").font(.caption.bold().monospacedDigit())
                        }
                        Text(xpNote(xp, done: done))
                            .font(.caption.bold()).foregroundStyle(Color.accentColor)
                        if let perkNote {
                            Label(perkNote.text, systemImage: perkNote.symbol).font(.caption.bold()).foregroundStyle(Color.violet)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(done && !canEdit)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(quest.title)
            .accessibilityAddTraits(done && !canEdit ? [] : .isButton)
            .accessibilityValue(value(count: count, done: done, xp: xp))
            .accessibilityHint(done ? "" : quest.detail)

            if count > 0 {
                Button { store.undo(quest) } label: {
                    Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44).contentShape(.rect)
                }
                .foregroundStyle(.secondary)
                .accessibilityLabel("Undo \(quest.title)")
            }
        }
        .cardStyle()
        .sensoryFeedback(.impact(weight: .light), trigger: count) { old, new in
            quest.id == Catalog.waterID && new > old && !done
        }
    }

    /// The perk this task still gives today. Nil without a hero.
    private var perkNote: (text: String, symbol: String)? {
        guard let hero = store.state.adventure, let perk = store.state.perk(for: quest),
              !hero.earnedPerks(on: store.today).contains(perk) else { return nil }
        // On rest days the exercise perks come from the check-in.
        if store.state.isRestDay(store.today, calendar: store.calendar), [.readyGuard, .training, .trailSense].contains(perk) { return nil }
        let when = quest.id == Catalog.waterID ? " at \(GameState.glassesForRelic) glasses" : ""
        return ("+1 \(perk.title)\(when)", perk.symbol)
    }

    /// Tells how little is needed on quests where the minimum is below the full target.
    private func goalNote(count: Int, done: Bool) -> String {
        guard let minimum = quest.minimum, minimum < quest.target, !done else { return "" }
        return count >= minimum ? ", enough for today" : ", \(minimum - count) more is enough"
    }

    private func xpNote(_ xp: Int, done: Bool) -> String {
        if xp == 0 { return quest.kind == .sport ? "Sport XP is full for today" : "Task XP is full for today" }
        if quest.kind == .sport && !done { return "Up to +\(xp) XP" }
        return quest.target > 1 ? "+\(xp) XP each" : "+\(xp) XP"
    }

    private func value(count: Int, done: Bool, xp: Int) -> String {
        var parts = [done ? "Done" : quest.kind == .sport ? "Up to \(xp) XP" : "\(xp) XP"]
        if let session = store.state.session(quest.id, on: store.today) {
            parts.append("\(session.minutes) minutes, \(session.effort.title.lowercased())")
        }
        if quest.target > 1 { parts.append("\(count) of \(quest.target)\(goalNote(count: count, done: done))") }
        if let perkNote { parts.append(perkNote.text) }
        return parts.joined(separator: ", ")
    }
}
