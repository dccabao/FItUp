import FitUpCore
import SwiftUI

/// Today's run: pick boosts, then open the chest.
struct RunCard: View {
    @Environment(GameStore.self) private var store
    @State private var opening: ChestToOpen?
    @State private var confirming = false

    private struct ChestToOpen: Identifiable {
        let day: DayKey
        var id: DayKey { day }
    }

    var body: some View {
        let run = store.run
        let offer = store.boostOffer
        let waiting = store.state.waitingChests
        let chestToday = waiting.contains(store.today)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today's run").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                if !run.chestOpened {
                    Text("\(run.picks.count)/\(Rewards.picksPerDay) boosts")
                        .font(.caption.bold().monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            if !run.boosts.isEmpty { held(run.boosts) }

            if run.chestOpened {
                message("Run complete. See you tomorrow.")
            } else if let offer {
                Text("Pick a boost").font(.title3.bold()).foregroundStyle(Color.ember)
                ForEach(offer) { boost in
                    Button { withAnimation(.snappy) { store.pick(boost) } } label: { BoostRow(boost: boost) }
                        .buttonStyle(.plain)
                }
            } else if store.isRestDay {
                message("Rest day. Check in and you get your exercise boosts without the exercise.")
            } else if !chestToday {
                message("Finish a quest to pick a boost. Clear the day to open the chest.")
            }

            if let old = waiting.first(where: { $0 < store.today }) {
                chestButton("Open an earlier chest") { opening = ChestToOpen(day: old) }
            }
            if chestToday {
                chestButton("Open today's chest") {
                    if run.picks.count < Rewards.picksPerDay && hasQuestsLeft { confirming = true } else { openToday() }
                }
                .confirmationDialog("Open it now?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Open chest") { openToday() }
                } message: {
                    Text("This ends today's boosts. The chest also waits for you if you leave it.")
                }
            }
        }
        .cardStyle()
        .sensoryFeedback(.impact(weight: .heavy), trigger: run.picks.count)
        .fullScreenCover(item: $opening) { RewardView(chest: $0.day) }
    }

    private var hasQuestsLeft: Bool {
        store.quests.contains { !$0.isCustom && !store.state.isDone($0, on: store.today) }
    }

    private func openToday() { opening = ChestToOpen(day: store.today) }

    private func message(_ text: String) -> some View {
        Text(text).font(.subheadline).foregroundStyle(.secondary)
    }

    private func chestButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: "shippingbox.fill", action: action).buttonStyle(PrimaryButtonStyle())
    }

    private func held(_ boosts: [Boost]) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(boosts.enumerated()), id: \.offset) { _, boost in
                Image(systemName: boost.symbol)
                    .font(.headline)
                    .foregroundStyle(boost.isRare ? Color.violet : Color.sky)
                    .frame(width: 40, height: 40)
                    .background(Color.track, in: .circle)
                    .transition(.scale)
                    .accessibilityLabel("\(boost.title), \(boost.detail)")
            }
        }
    }
}

private struct BoostRow: View {
    let boost: Boost

    var body: some View {
        let color = boost.isRare ? Color.violet : Color.sky
        HStack(spacing: 14) {
            Image(systemName: boost.symbol).font(.title2).foregroundStyle(color).frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(boost.title).font(.headline)
                Text(boost.detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(minHeight: 56)
        .background(color.opacity(0.14), in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(color, lineWidth: boost.isRare ? 2 : 1) }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
