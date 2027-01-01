import FitUpCore
import SwiftUI

struct CheckInView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var neck = 0.0
    @State private var shoulders = 0.0
    @State private var back = 0.0
    @State private var warningSigns = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PainSlider(title: "Neck", value: $neck)
                    PainSlider(title: "Shoulders", value: $shoulders)
                    PainSlider(title: "Back", value: $back)
                } header: {
                    Text("Pain right now")
                } footer: {
                    Text("0 is no pain, 10 is the worst you can imagine.")
                }
                .listRowBackground(Color.card)

                Section {
                    Toggle("Numbness, tingling, weakness, or pain spreading into an arm or leg", isOn: $warningSigns)
                }
                .listRowBackground(Color.card)

                if warningSigns {
                    Section { AdviceBanner(advice: .warningSigns).listRowInsets(EdgeInsets()) }
                        .listRowBackground(Color.clear)
                }
            }
            .arenaBackground()
            .navigationTitle("Body check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.checkIn(neck: Int(neck), shoulders: Int(shoulders), back: Int(back), warningSigns: warningSigns)
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            guard let last = store.state.bodyLogs.last else { return }
            neck = Double(last.neck)
            shoulders = Double(last.shoulders)
            back = Double(last.back)
            // Ask about warning signs fresh each day, but keep them when editing today's answer.
            warningSigns = last.day == store.today && last.warningSigns
        }
    }
}

private struct PainSlider: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading) {
            LabeledContent(title) {
                Text(Int(value), format: .number).font(.title2.bold().monospacedDigit()).foregroundStyle(.primary)
            }
            .accessibilityHidden(true)
            Slider(value: $value, in: 0...10, step: 1) { Text(title) }
                .accessibilityLabel("\(title) pain")
                .accessibilityValue("\(Int(value)) out of 10")
        }
        .sensoryFeedback(.selection, trigger: value)
    }
}

struct WeightSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @State private var kilograms: Double?

    private var valid: Double? { kilograms.flatMap { (20...400).contains($0) ? $0 : nil } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("Weight", value: $kilograms, format: .number.precision(.fractionLength(0...1)))
                            .keyboardType(.decimalPad)
                            .focused($focused)
                            .font(.title.bold())
                        Text("kg").foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("The trend matters, not one number.")
                }
                .listRowBackground(Color.card)
            }
            .arenaBackground()
            .navigationTitle("Weigh-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        // The field commits its number when it loses focus.
                        focused = false
                        Task {
                            guard let valid else { return }
                            store.logWeight(valid)
                            dismiss()
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear { focused = true }
    }
}
