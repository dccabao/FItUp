import FitUpCore
import SwiftUI

/// Adds a new task, or edits one the player made before.
struct TaskEditor: View {
    private enum Schedule: String, CaseIterable, Identifiable {
        case daily = "Every day", days = "Some days", once = "Once"
        var id: Self { self }
    }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: CustomQuest
    @State private var schedule: Schedule
    @State private var confirmingDelete = false
    private let original: CustomQuest
    private let isNew: Bool

    init(quest: CustomQuest, isNew: Bool) {
        original = quest
        self.isNew = isNew
        _draft = State(initialValue: quest)
        _schedule = State(initialValue: Self.schedule(of: quest))
    }

    private static func schedule(of quest: CustomQuest) -> Schedule {
        quest.oneTime ? .once : quest.weekdays.isEmpty ? .daily : .days
    }

    private var canSave: Bool { draft.isValid && (schedule != .days || !draft.weekdays.isEmpty) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if isNew { ideas }
                    basics
                    icons
                    scheduleSection
                    reminder
                    if draft.sport == nil { steps }
                    if !isNew {
                        Section {
                            Button("Delete task", role: .destructive) { confirmingDelete = true }
                                .confirmationDialog("Delete this task?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                                    Button("Delete", role: .destructive) {
                                        store.update { $0.deleteCustom(original.id) }
                                        dismiss()
                                    }
                                } message: {
                                    Text("You keep the XP you already earned.")
                                }
                        }
                    }
                }
                .listRowBackground(Color.card)
            }
            .arenaBackground()
            .navigationTitle(isNew ? "New task" : "Edit task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(!canSave) }
            }
        }
        // A swipe down must not throw away typed changes.
        .interactiveDismissDisabled(draft != original || schedule != Self.schedule(of: original))
    }

    private func save() {
        var quest = draft
        quest.oneTime = schedule == .once
        if schedule != .days { quest.weekdays = [] }
        let isNew = isNew
        store.update { state in
            if isNew { state.addCustom(quest) } else { state.updateCustom(quest) }
        }
        dismiss()
    }

    // MARK: Sections

    private var ideas: some View {
        Section {
            Menu {
                ForEach(CustomQuest.templates) { idea in
                    Button(idea.title, systemImage: idea.symbol) { start(from: idea) }
                }
            } label: {
                menuLabel("Start from an idea", symbol: "lightbulb.fill")
            }
            Menu {
                ForEach(Sport.allCases) { sport in
                    Button(sport.title, systemImage: sport.symbol) { start(from: CustomQuest(sport: sport)) }
                }
            } label: {
                menuLabel("Add a sport", symbol: "sportscourt.fill")
            }
        }
    }

    /// Without the frame only the words open the menu, not the rest of the row.
    private func menuLabel(_ title: String, symbol: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).frame(minWidth: 26).accessibilityHidden(true)
            // A plain label gets cut off here at large text sizes.
            Text(title).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(.rect)
    }

    private func start(from idea: CustomQuest) {
        draft = idea
        schedule = Self.schedule(of: idea)
    }

    private var basics: some View {
        Section {
            TextField(draft.sport == nil ? "Name" : "Sport", text: $draft.title)
            TextField("Note (optional)", text: $draft.detail, axis: .vertical)
            if draft.sport == nil {
                Stepper(value: $draft.xp, in: CustomQuest.xpRange, step: 5) {
                    LabeledContent("XP", value: "+\(draft.xp)")
                }
            }
        } footer: {
            if draft.sport == nil {
                Text("Your tasks earn XP. Only built-in quests count toward clearing a day.")
            } else {
                Text("After you play, log your minutes and effort. Sports give up to \(SportSession.dailyXPLimit) XP a day together and don't count toward clearing a day.")
            }
        }
    }

    private var icons: some View {
        Section("Icon") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 8) {
                ForEach(draft.sport == nil ? CustomQuest.symbols : Sport.allCases.map(\.symbol), id: \.self) { symbol in
                    let selected = draft.symbol == symbol
                    Button { draft.symbol = symbol } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 18)) // The circle does not grow with the text size.
                            .frame(width: 44, height: 44)
                            .foregroundStyle(selected ? Color.onAccent : Color.accentColor)
                            .background(selected ? Color.accentColor : Color.track, in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var scheduleSection: some View {
        Section("Schedule") {
            Picker("Repeat", selection: $schedule) {
                ForEach(Schedule.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            if schedule == .days { WeekdayPicker(selection: $draft.weekdays) }
            if schedule != .once && draft.sport == nil {
                Stepper(value: $draft.target, in: CustomQuest.targetRange) {
                    LabeledContent("Times a day", value: "\(draft.target)")
                }
            }
        }
    }

    private var reminder: some View {
        Section {
            Toggle("Reminder", isOn: Binding {
                draft.reminder != nil
            } set: {
                draft.reminder = $0 ? TimeOfDay(12) : nil
            })
            if draft.reminder != nil {
                DatePicker("Time", selection: Binding {
                    draft.reminder ?? TimeOfDay(12)
                } set: {
                    draft.reminder = $0
                }.asDate, displayedComponents: .hourAndMinute)
            }
        } footer: {
            if draft.reminder != nil && !store.state.remindersOn {
                Text("Reminders are off. Switch them on in Settings to get this one.")
            }
        }
    }

    private var steps: some View {
        let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return Section {
            ForEach($draft.steps) { $step in
                row {
                    TextField("Step name", text: $step.name)
                    Picker("Length", selection: $step.seconds) {
                        ForEach(Self.lengths(including: step.seconds), id: \.self) { Text(Self.label($0)).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
            }
            .onDelete { draft.steps.remove(atOffsets: $0) }
            .onMove { draft.steps.move(fromOffsets: $0, toOffset: $1) }
            Button("Add step", systemImage: "plus") { draft.steps.append(CustomStep()) }
        } header: {
            Text("Timed steps (optional)")
        } footer: {
            Text("With steps, the task opens as a guided routine with a timer. Swipe a step to delete it.")
        }
    }

    private static func lengths(including current: Int) -> [Int] {
        Set([10, 15, 20, 30, 45, 60, 90, 120, 180, 300, 600, 900, 1200, 1800, current]).sorted()
    }

    private static func label(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))
    }
}

private struct WeekdayPicker: View {
    @Binding var selection: Set<Int>

    /// 1 = Sunday, starting on the first day of the week for this phone.
    private var days: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    var body: some View {
        let calendar = Calendar.current
        HStack(spacing: 4) {
            ForEach(days, id: \.self) { day in
                let selected = selection.contains(day)
                Button {
                    if selected { selection.remove(day) } else { selection.insert(day) }
                } label: {
                    Text(calendar.veryShortStandaloneWeekdaySymbols[day - 1])
                        .font(.subheadline.bold())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selected ? Color.onAccent : Color.primary)
                        .background(selected ? Color.accentColor : Color.track, in: .rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.standaloneWeekdaySymbols[day - 1])
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

/// Every task the player made, including ones not due today.
struct MyTasksView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing: TaskEdit?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.state.customQuests) { quest in
                        Button { editing = store.edit(quest.id) } label: {
                            HStack(spacing: 14) {
                                Image(systemName: quest.symbol).foregroundStyle(Color.accentColor).frame(width: 28)
                                VStack(alignment: .leading) {
                                    Text(quest.title).font(.headline)
                                    Text(summary(quest)).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { store.state.customQuests[$0].id }
                        store.update { state in ids.forEach { state.deleteCustom($0) } }
                    }
                    .onMove { offsets, target in
                        guard let from = offsets.first else { return }
                        let id = store.state.customQuests[from].id
                        store.update { $0.moveCustom(id, to: target > from ? target - 1 : target) }
                    }
                } footer: {
                    Text("\(store.state.customQuests.count) of \(CustomQuest.maxCount) tasks. Deleting one keeps the XP it earned.")
                }
                .listRowBackground(Color.card)
            }
            .arenaBackground()
            .navigationTitle("My tasks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItemGroup(placement: .primaryAction) {
                    EditButton()
                    Button("New task", systemImage: "plus") { editing = .new }.disabled(!store.state.canAddCustom)
                }
            }
        }
        .sheet(item: $editing) { TaskEditor(quest: $0.quest, isNew: $0.isNew) }
    }

    private func summary(_ quest: CustomQuest) -> String {
        let symbols = Calendar.current.shortStandaloneWeekdaySymbols
        let when = quest.oneTime ? "Once" : quest.weekdays.isEmpty ? "Every day"
            : quest.weekdays.sorted().map { symbols[$0 - 1] }.joined(separator: ", ")
        if quest.sport != nil { return "\(when) · XP by minutes" }
        let xp = quest.target > 1 ? "+\(quest.xp) XP, \(quest.target) times" : "+\(quest.xp) XP"
        return "\(when) · \(xp)"
    }
}

/// What the editor sheet was opened for.
struct TaskEdit: Identifiable {
    let quest: CustomQuest
    let isNew: Bool
    var id: String { quest.id }

    static var new: TaskEdit { TaskEdit(quest: CustomQuest(), isNew: true) }
}

extension GameStore {
    func edit(_ id: String) -> TaskEdit? { state.customQuest(id).map { TaskEdit(quest: $0, isNew: false) } }
}
