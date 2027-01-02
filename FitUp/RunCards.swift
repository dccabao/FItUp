import FitUpCore
import SwiftUI

/// The choice that comes with the run and with each boss.
struct RunOfferCard: View {
    let offer: RelicOffer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Pick a relic for this run")
            RelicChoices(offer: offer)
        }
        .cardStyle()
    }
}

/// The choice a day's habits earned. With several kinds of habits done, the player picks which one pays.
struct HabitOfferCard: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var textSize
    let offers: [RelicOffer]
    @State private var chosen: String?

    var body: some View {
        if let offer = offers.first(where: { $0.id == chosen }) ?? offers.first {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack { CardTitle("Your habits found a relic"); Spacer(); skip(offer) }
                    VStack(alignment: .leading, spacing: 4) { CardTitle("Your habits found a relic"); skip(offer) }
                }
                Text(offers.count > 1 ? "Choose a habit, then one relic." : "Choose one relic.")
                    .font(.subheadline).foregroundStyle(.secondary)
                if offers.count > 1 {
                    // One below the other at the largest text sizes, so the words don't break.
                    LazyVGrid(columns: [textSize.isAccessibilitySize ? GridItem() : GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
                        ForEach(offers) { tab($0, isOn: $0.id == offer.id) }
                    }
                } else if let family = offer.family {
                    Label(family.title, systemImage: family.symbol).font(.subheadline.bold()).foregroundStyle(Color.accentColor)
                }
                RelicChoices(offer: offer)
            }
            .cardStyle()
        }
    }

    private func skip(_ offer: RelicOffer) -> some View {
        Button("Skip") { store.update { $0.skipHabitOffer(offer) } }
            .frame(minHeight: 44)
            .accessibilityHint("These habits can offer relics again on another day")
    }

    @ViewBuilder
    private func tab(_ offer: RelicOffer, isOn: Bool) -> some View {
        if let family = offer.family {
            Button { chosen = offer.id } label: {
                Label(family.title, systemImage: family.symbol)
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(isOn ? Color.onAccent : Color.primary)
                    .background(isOn ? Color.accentColor : Color.track, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
    }
}

private struct RelicChoices: View {
    @Environment(GameStore.self) private var store
    let offer: RelicOffer

    var body: some View {
        let charge = store.state.adventure?.runCharge ?? 0
        VStack(alignment: .leading, spacing: 12) {
            ForEach(offer.relics) { relic in
                Button { store.update { _ = $0.pick(relic, from: offer) } } label: {
                    ChoiceRow(symbol: relic.symbol, title: relic.title, detail: relic.detail,
                              color: relic.isRare ? .violet : .accentColor)
                }
                .buttonStyle(.plain)
            }
            if offer.canReroll || offer.canExtend {
                // The meter itself is in the run card below.
                Text("You have \(charge) run charge").font(.subheadline).foregroundStyle(.secondary)
                ViewThatFits(in: .horizontal) {
                    HStack { spending(charge) }
                    VStack(alignment: .leading) { spending(charge) }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: offer)
    }

    @ViewBuilder
    private func spending(_ charge: Int) -> some View {
        if offer.canReroll {
            Button("Reroll for \(Adventure.rerollCost)", systemImage: "arrow.triangle.2.circlepath") {
                store.update { _ = $0.reroll(offer) }
            }
            .buttonStyle(.bordered).frame(minHeight: 44)
            .disabled(charge < Adventure.rerollCost)
        }
        if offer.canExtend {
            Button("4th choice for \(Adventure.fourthChoiceCost)", systemImage: "plus") {
                store.update { _ = $0.addFourthChoice(to: offer) }
            }
            .buttonStyle(.bordered).frame(minHeight: 44)
            .disabled(charge < Adventure.fourthChoiceCost)
        }
    }
}

private struct RunChargeMeter: View {
    let charge: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Run charge \(charge) of \(Adventure.runChargeLimit)").font(.subheadline.bold().monospacedDigit())
            MeterBar(fraction: Double(charge) / Double(Adventure.runChargeLimit), color: .sky)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Today's habits, the run charge and the relics of this run.
struct RunCard: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var textSize
    let hero: Adventure
    let openHistory: () -> Void

    var body: some View {
        let today = hero.families(on: store.today)
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("This run")
            RunChargeMeter(charge: hero.runCharge)
            Text("Each kind of habit adds 1, up to \(Adventure.runChargePerDay) a day. Spend it on relic choices.")
                .font(.subheadline).foregroundStyle(.secondary)
            if store.state.isRestDay(store.today, calendar: store.calendar) {
                Text("Rest day. A body check-in counts for all the exercise.").font(.subheadline)
            }
            ForEach(HabitFamily.allCases) { row($0, done: today.contains($0)) }
            Text(hero.onExpedition
                ? "Each kind gives one relic in each of the two weeks, with one choice a day at most."
                : "Each kind gives one relic in a run, with one choice a day at most.")
                .font(.subheadline).foregroundStyle(.secondary)
            if !hero.relics.isEmpty {
                Text("Relics").font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                ForEach(Array(hero.relics.enumerated()), id: \.offset) { _, relic in
                    Label("\(relic.title): \(relic.detail)", systemImage: relic.symbol).font(.subheadline)
                }
            }
            if !hero.history.isEmpty {
                Button("Past runs", systemImage: "clock.arrow.circlepath", action: openHistory).buttonStyle(.bordered).frame(minHeight: 44)
            }
        }
        .cardStyle()
    }

    private func row(_ family: HabitFamily, done: Bool) -> some View {
        let found = hero.gaveRelic(family, on: store.today) ? Text("Relic found").font(.caption.bold()).foregroundStyle(Color.violet) : nil
        return HStack(spacing: 12) {
            Image(systemName: done ? "checkmark.circle.fill" : family.symbol)
                .foregroundStyle(done ? Color.accentColor : .secondary)
                .dynamicTypeSize(...(.large)).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(family.title).font(.subheadline.bold())
                Text(family.detail).font(.caption).foregroundStyle(.secondary)
                if textSize.isAccessibilitySize { found }
            }
            Spacer(minLength: 0)
            if !textSize.isAccessibilitySize { found }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? "Done today" : "")
    }
}

struct RunHistoryView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    // Two runs can start on the same day, so the place in the list is the id.
                    ForEach(Array((store.state.adventure?.history ?? []).enumerated().reversed()), id: \.offset) { _, run in card(run) }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .arenaBackground()
            .navigationTitle("Past runs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func card(_ run: RunRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            let start = run.week.date(calendar: store.calendar).formatted(.dateTime.month().day().year())
            CardTitle(run.isExpedition ? "Expedition from \(start)" : "Run from \(start)")
            if run.isExpedition {
                Label(run.isCleared ? "Final boss beaten" : "Left early", systemImage: run.isCleared ? "trophy.fill" : "map.fill")
                    .font(.subheadline.bold()).foregroundStyle(run.isCleared ? Color.ember : .secondary)
            }
            if let modifier = run.modifier { Label(modifier.title, systemImage: modifier.symbol).font(.subheadline) }
            Text("Floor \(run.floor), ^[\(run.bosses) boss](inflect: true) beaten").font(.subheadline.bold().monospacedDigit())
            if run.relics.isEmpty {
                Text("No relics").font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(Array(run.relics.enumerated()), id: \.offset) { _, relic in
                    Label(relic.title, systemImage: relic.symbol).font(.subheadline)
                }
            }
        }
        .cardStyle()
    }
}
