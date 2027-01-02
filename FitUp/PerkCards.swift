import FitUpCore
import SwiftUI

/// What today's tasks opened or are one task away from: a night to claim, a combo to pick, and combos in reach.
/// Empty when there is nothing to show.
struct ComboCard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if let hero = store.state.adventure {
            let offer = store.state.comboOffer(today: store.today, calendar: store.calendar)
            let hints = store.state.comboHints(today: store.today, calendar: store.calendar)
            let canClaimRest = hero.restedWaiting > 0 && hero.saved(.rested) < Adventure.perkLimit
            if offer != nil || !hints.isEmpty || canClaimRest {
                VStack(alignment: .leading, spacing: 12) {
                    if canClaimRest { rested }
                    if let offer { choice(offer) }
                    if !hints.isEmpty {
                        CardTitle(offer == nil ? "One task from a combo" : "Or one more task opens")
                        ForEach(hints) { hint in
                            PerkRow(perk: hint.combo, note: "Still needs \(hint.missing.task).")
                        }
                        Text("Optional. You get one combo a day.").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .cardStyle()
                .sensoryFeedback(.impact(weight: .medium), trigger: offer)
            }
        }
    }

    @ViewBuilder
    private var rested: some View {
        CardTitle("You slept 8 hours")
        PerkRow(perk: .rested)
        Button("Claim Rested") { store.update { $0.claimRested() } }.buttonStyle(PrimaryButtonStyle())
    }

    @ViewBuilder
    private func choice(_ offer: ComboOffer) -> some View {
        CardTitle(offer.combos.count > 1 ? "Pick one combo" : "Combo ready")
        if offer.day != store.today { Text("From yesterday's tasks.").font(.subheadline).foregroundStyle(.secondary) }
        ForEach(offer.combos) { combo in
            Button {
                store.update { _ = $0.claimCombo(combo, from: offer, today: store.today, calendar: store.calendar) }
            } label: {
                ChoiceRow(symbol: combo.symbol, title: combo.title, detail: combo.detail, color: .violet)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Saves it for a boss")
        }
    }
}

/// The saved perks. The player starts them, so they can wait for a boss.
struct PerksCard: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var textSize
    let hero: Adventure

    var body: some View {
        let owned = Perk.allCases.filter { hero.saved($0) > 0 || hero.active($0) != nil }
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Perks")
            Text(owned.isEmpty ? "Real tasks save perks for your hero. Start one when a boss is hard."
                : "Start one when a boss is hard. Only a beaten boss uses it up, never time or a lost fight.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(owned) { row($0) }
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Each task saves its perk once a day, up to \(Adventure.perkLimit) of each.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ForEach(Perk.tasks) { PerkRow(perk: $0, note: "From \($0.task).") }
                    Text("Combos").font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                    ForEach(Perk.combos) { PerkRow(perk: $0, note: "From \($0.parts.map(\.title).joined(separator: " and ")) on the same day.") }
                }
                .padding(.top, 8)
            } label: {
                Text("All perks and how to get them").multilineTextAlignment(.leading)
            }
            .font(.subheadline.bold())
            .frame(minHeight: 44)
        }
        .cardStyle()
    }

    @ViewBuilder
    private func row(_ perk: Perk) -> some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            PerkRow(perk: perk, note: status(perk))
            if hero.active(perk) == nil {
                Button("Start") { store.update { $0.startPerk(perk) } }
                    .buttonStyle(.bordered).frame(minHeight: 44)
                    .accessibilityLabel("Start \(perk.title)")
            }
        }
    }

    private func status(_ perk: Perk) -> String {
        let saved = "\(hero.saved(perk)) of \(Adventure.perkLimit) saved"
        guard let on = hero.active(perk) else { return saved }
        var left: [String] = []
        if on.fights > 0 { left.append(on.fights == 1 ? "1 boss fight" : "\(on.fights) boss fights") }
        if on.haul > 0 { left.append(on.haul == 1 ? "1 extra piece" : "\(on.haul) extra pieces") }
        return "On, \(left.joined(separator: " and ")) left. \(saved)"
    }
}

private struct PerkRow: View {
    let perk: Perk
    var note: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: perk.symbol).font(.headline).foregroundStyle(perk.parts.isEmpty ? Color.accentColor : .violet)
                .dynamicTypeSize(...(.large)).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(perk.title).font(.subheadline.bold())
                Text(perk.detail).font(.caption).foregroundStyle(.secondary)
                if let note { Text(note).font(.caption.bold()) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
