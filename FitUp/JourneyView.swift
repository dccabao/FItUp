import FitUpCore
import SwiftUI

struct JourneyView: View {
    @Environment(GameStore.self) private var store
    @State private var confirming = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Catalog.stages) { card($0) }
                    Text("A day is cleared when you finish the short daily list on Today. Bonus quests only add XP.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .arenaBackground()
            .navigationTitle("Journey")
        }
        .sensoryFeedback(.success, trigger: store.state.stage)
    }

    private func card(_ stage: Stage) -> some View {
        let current = store.state.stage
        let locked = stage.id > current
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Image(systemName: locked ? "lock.fill" : stage.symbol)
                    .font(.title2)
                    .foregroundStyle(locked ? Color.secondary : stage.id == current ? Color.onAccent : Color.accentColor)
                    .frame(width: 54, height: 54)
                    .background(stage.id == current ? Color.accentColor : Color.track, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("STAGE \(stage.id)\(stage.id < current ? ", CLEARED" : locked ? ", LOCKED" : "")")
                        .font(.caption.bold()).foregroundStyle(locked ? Color.secondary : Color.accentColor)
                    Text(stage.title).font(.title3.bold())
                    Text(stage.goal).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            if stage.id == current { progress(stage) }
        }
        .cardStyle()
        .overlay {
            if stage.id == current { RoundedRectangle(cornerRadius: 20).strokeBorder(Color.accentColor, lineWidth: 2) }
        }
    }

    @ViewBuilder private func progress(_ stage: Stage) -> some View {
        if let needed = stage.daysToClear {
            let cleared = min(store.state.clearedInStage, needed)
            MeterBar(fraction: Double(cleared) / Double(needed))
            Text("\(cleared) of \(needed) days cleared").font(.subheadline.bold().monospacedDigit())
        } else {
            Text("^[\(store.state.clearedInStage) day](inflect: true) cleared").font(.subheadline.bold())
        }
        switch store.gate {
        case .needsDays(let days):
            Text("^[\(days) more day](inflect: true) to open the next stage.").font(.subheadline).foregroundStyle(.secondary)
        case .painTooHigh:
            Label("Your last check-in is too rough to level up the training. Let it calm down first, then check in again.",
                  systemImage: "heart.slash.fill")
                .font(.subheadline).foregroundStyle(Color.ember)
        case .ready:
            Button("Start stage \(stage.id + 1)") { confirming = true }
                .buttonStyle(PrimaryButtonStyle())
                .confirmationDialog("Start \(Catalog.stage(stage.id + 1).title)?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Start stage \(stage.id + 1)") { store.startNextStage() }
                } message: {
                    Text("New quests are added to your day. You cannot go back a stage.")
                }
        case .finalStage:
            Text("Final stage. Keep the run going.").font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
