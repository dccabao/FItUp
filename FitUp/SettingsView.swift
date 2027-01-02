import FitUpCore
import SwiftUI

struct SettingsView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.openURL) private var openURL
    @AppStorage("appearance") private var appearance = Appearance.dark
    @AppStorage(SoundPlayer.settingKey) private var soundEffects = true
    @AppStorage(SoundPlayer.fightVolumeKey) private var fightVolume = SoundPlayer.fightVolumeDefault
    @State private var blocked = false
    @State private var resetStep: ResetStep?
    /// Runs after all progress is deleted.
    private let onReset: () -> Void

    init(onReset: @escaping () -> Void) { self.onReset = onReset }

    private enum ResetStep { case explain, confirm, failed }

    private func showing(_ step: ResetStep) -> Binding<Bool> {
        Binding { resetStep == step } set: { if !$0, resetStep == step { resetStep = nil } }
    }

    private var remindersOn: Binding<Bool> {
        Binding { store.state.remindersOn } set: { on in
            Task { blocked = await !store.setReminders(on) }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Reminders", isOn: remindersOn)
                } footer: {
                    Text("Hold a reminder to mark it done or snooze it for 10 minutes.")
                }
                .listRowBackground(Color.card)

                if store.state.remindersOn {
                    day
                    water
                    breaks
                    Section {
                        ForEach(store.state.unlockedQuests.filter { $0.kind != .breaks && $0.id != Catalog.waterID && !$0.oneTime }) {
                            QuestReminderRow(quest: $0)
                        }
                    } header: {
                        Text("Quests")
                    } footer: {
                        let dropped = store.state.droppedReminders(today: store.today, calendar: store.calendar)
                        if dropped > 0 {
                            Text("Too many reminders for iOS: ^[\(dropped) reminder](inflect: true) will not go off. Switch some off, or use every day instead of single days.")
                        }
                    }
                    .listRowBackground(Color.card)
                }

                Section {
                    Toggle("Sound effects", isOn: $soundEffects)
                        .onChange(of: soundEffects) { SoundPlayer.shared.play(.task) }
                    if soundEffects {
                        VStack(alignment: .leading) {
                            Text("Hero fight volume").accessibilityHidden(true)
                            Slider(value: $fightVolume, in: 0...1) {
                                Text("Hero fight volume")
                            } minimumValueLabel: {
                                Image(systemName: "speaker.slash.fill").accessibilityHidden(true)
                            } maximumValueLabel: {
                                Image(systemName: "speaker.wave.3.fill").accessibilityHidden(true)
                            } onEditingChanged: { editing in
                                if !editing { SoundPlayer.shared.playFight("hit-warrior-1", volume: 0.6) }
                            }
                        }
                    }
                } footer: {
                    Text("If you hear nothing, turn off silent mode on your iPhone. Your music keeps playing. Reminder sounds are set in iPhone Settings.")
                }
                .listRowBackground(Color.card)

                Section("Look") {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
                .listRowBackground(Color.card)

                Section("About") {
                    Text("General wellness habits only, not medical advice. Your data stays on this iPhone.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Color.card)

                reset
            }
            .arenaBackground()
            .navigationTitle("Settings")
            .animation(.default, value: store.state.remindersOn)
        }
        .alert("Notifications are off", isPresented: $blocked) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Allow notifications for F.IT UP, then switch reminders on again.")
        }
    }

    private var reset: some View {
        Section {
            Button("Delete all progress", role: .destructive) { resetStep = .explain }
                .alert("Delete all progress?", isPresented: showing(.explain)) {
                    Button("Continue", role: .destructive) { resetStep = .confirm }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("You lose your hero, gear, pulls, builds, chests, life skills, XP, streaks and history. Your sports, custom tasks, check-ins and weight log go too. This can't be undone.")
                }
        } header: {
            Text("Start over")
        } footer: {
            Text("Starts the app from day one. Reminder, sound and look settings stay.")
        }
        .listRowBackground(Color.card)
        .alert("Are you sure?", isPresented: showing(.confirm)) {
            Button("Delete everything", role: .destructive) {
                if store.startOver() { onReset() } else { resetStep = .failed }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All your progress will be gone for good. This can't be undone.")
        }
        .alert("Nothing was deleted", isPresented: showing(.failed)) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The app could not save the change. Free some space on your iPhone, then try again.")
        }
    }

    private var day: some View {
        Section {
            DatePicker("I wake up at", selection: store.binding(\.wakeTime).asDate, displayedComponents: .hourAndMinute)
        } footer: {
            Text("Water, sleep and wind-down reminders follow this time.")
        }
        .listRowBackground(Color.card)
    }

    private var waterOn: Binding<Bool> {
        Binding { !store.state.mutedQuests.contains(Catalog.waterID) } set: { on in
            store.update {
                if on { $0.mutedQuests.remove(Catalog.waterID) } else { $0.mutedQuests.insert(Catalog.waterID) }
            }
        }
    }

    private var water: some View {
        Section {
            Toggle("Drink water", isOn: waterOn)
            if waterOn.wrappedValue {
                Picker("Every", selection: store.binding(\.waterIntervalMinutes)) {
                    ForEach([60, 90, 120, 180], id: \.self) { Text("\($0) min").tag($0) }
                }
            }
        } header: {
            Text("Water")
        } footer: {
            if waterOn.wrappedValue {
                Text("^[\(store.state.waterTimes.count) reminder](inflect: true) a day, from 30 minutes after you wake up.")
            }
        }
        .listRowBackground(Color.card)
    }

    private var breaks: some View {
        Section {
            Toggle("Movement breaks", isOn: store.binding(\.breaks.enabled))
            if store.state.breaks.enabled {
                Picker("Every", selection: store.binding(\.breaks.intervalMinutes)) {
                    ForEach([30, 45, 60, 90, 120], id: \.self) { Text("\($0) min").tag($0) }
                }
                DatePicker("From", selection: store.binding(\.breaks.start).asDate, displayedComponents: .hourAndMinute)
                DatePicker("Until", selection: store.binding(\.breaks.end).asDate, displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Breaks")
        } footer: {
            if store.state.breaks.enabled {
                Text("^[\(store.state.breakTimes.count) reminder](inflect: true) a day. The window can run past midnight.")
            }
        }
        .listRowBackground(Color.card)
    }
}

private struct QuestReminderRow: View {
    @Environment(GameStore.self) private var store
    let quest: Quest

    private var isOn: Binding<Bool> {
        Binding {
            store.state.reminderTime(for: quest) != nil && !store.state.mutedQuests.contains(quest.id)
        } set: { on in
            store.update {
                if on {
                    $0.mutedQuests.remove(quest.id)
                    if $0.reminderTime(for: quest) == nil { $0.reminderTimes[quest.id] = TimeOfDay(12) }
                } else {
                    $0.mutedQuests.insert(quest.id)
                }
            }
        }
    }

    private var time: Binding<TimeOfDay> {
        Binding { store.state.reminderTime(for: quest) ?? TimeOfDay(12) } set: { value in
            store.update { $0.reminderTimes[quest.id] = value }
        }
    }

    var body: some View {
        VStack(alignment: .leading) {
            Toggle(quest.title, isOn: isOn)
            if isOn.wrappedValue {
                DatePicker("Time", selection: time.asDate, displayedComponents: .hourAndMinute)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(quest.title) time")
            }
        }
    }
}

extension Binding where Value == TimeOfDay {
    @MainActor var asDate: Binding<Date> {
        Binding<Date> {
            Calendar.current.date(bySettingHour: wrappedValue.hour, minute: wrappedValue.minute, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            wrappedValue = TimeOfDay(parts.hour ?? 0, parts.minute ?? 0)
        }
    }
}
