import FitUpCore
import SwiftUI

/// Warm-up tips before a sport, and the minutes and effort after it.
struct SportLogView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var minutes = 30
    @State private var effort = Effort.moderate
    let quest: Quest

    private var session: SportSession { SportSession(minutes: minutes, effort: effort) }

    var body: some View {
        NavigationStack {
            Form {
                if let advice = store.advice {
                    Section { AdviceBanner(advice: advice).listRowInsets(EdgeInsets()) }
                        .listRowBackground(Color.clear)
                }

                Section {
                    DisclosureGroup {
                        ForEach(SportSession.warmUp, id: \.self) { step in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(step.name), \(step.dose)")
                                Text(step.cue).font(.subheadline).foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    } label: {
                        Label("Warm up for 5 minutes", systemImage: "flame.fill")
                    }
                } header: {
                    Text("Before you play")
                } footer: {
                    Text("Stop if something hurts, or if you feel dizzy or have chest pain. Get help right away for chest pain.")
                }
                .listRowBackground(Color.card)

                Section {
                    Stepper(value: $minutes, in: SportSession.minutesRange, step: 5) {
                        LabeledContent("Minutes", value: "\(minutes)")
                    }
                    Picker("Effort", selection: $effort) {
                        ForEach(Effort.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    LabeledContent("XP", value: "+\(store.state.reward(for: session, on: store.today))")
                } header: {
                    Text("After you play")
                } footer: {
                    Text("\(effort.detail) Sports give up to \(SportSession.dailyXPLimit) XP a day together, so there is no need to overdo it.")
                }
                .listRowBackground(Color.card)
            }
            .arenaBackground()
            .navigationTitle(quest.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        store.logSport(quest, session)
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            guard let last = store.state.lastSession(quest.id) else { return }
            minutes = last.minutes
            effort = last.effort
        }
    }
}
