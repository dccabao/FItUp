import FitUpCore
import SwiftUI

/// How the last boss fight went, or the one the hero keeps losing.
struct FightSummaryCard: View {
    let fight: FightSummary
    /// What to change before the next try.
    let hint: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                CardTitle("\(fight.won ? "Beat" : "Lost to") the \(fight.bossTitle)")
                Text(fight.act != nil ? "Act 1" : fight.inTower ? "Tower \(fight.floor)" : "Floor \(fight.floor)").font(.caption).foregroundStyle(.secondary)
            }
            Text(fight.ending).font(.subheadline)
            if let hint {
                Label(hint, systemImage: "lightbulb.fill").font(.subheadline.bold()).foregroundStyle(Color.ember)
            }
            if !fight.perks.isEmpty {
                Label("Perks: \(fight.perks.map(\.title).joined(separator: ", "))", systemImage: "sparkles")
                    .font(.subheadline.bold()).foregroundStyle(Color.accentColor)
            }
            VStack(spacing: 8) {
                StatRow("Damage dealt", "\(fight.dealt)")
                if fight.strikes > 0 { StatRow("Strikes from real tasks", "\(fight.strikes)") }
                StatRow("Critical hits", "\(fight.crits)")
                if let misses = fight.misses { StatRow("Misses", "\(misses)") }
                StatRow("Damage taken", "\(fight.taken)")
                StatRow("Healing", "\(fight.healed)")
                StatRow("Blocks", "\(fight.blocks) of \(fight.hits) hits")
                StatRow("Dodges", "\(fight.dodges) of \(fight.hits) hits")
                StatRow("Health left", "\(fight.heroHealthLeft) of \(fight.heroHealth)")
            }
            DisclosureGroup {
                VStack(spacing: 8) {
                    StatRow("All hits together", "\(fight.incoming)")
                    StatRow("1. Dodged", less(fight.dodged))
                    StatRow("2. Blocked", less(fight.blocked))
                    StatRow(fight.isMagic ? "3. Resistance" : "3. Armor", less(fight.resisted))
                    StatRow("4. Shield", less(fight.shielded))
                    StatRow("5. Taken from health", "\(fight.taken)")
                }
                .padding(.top, 8)
            } label: {
                Text("Where the boss's hits went").multilineTextAlignment(.leading)
            }
            .font(.subheadline.bold())
            .frame(minHeight: 44)
        }
        .cardStyle()
    }

    private func less(_ amount: Int) -> String { amount > 0 ? "-\(amount)" : "0" }
}

struct StatRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: String
    let value: String
    let detail: String?

    init(_ title: String, _ value: String, detail: String? = nil) { (self.title, self.value, self.detail) = (title, value, detail) }

    var body: some View {
        // At the largest text sizes the value goes below, so no word breaks.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(detail == nil ? .subheadline : .subheadline.bold())
                if let detail { Text(detail).font(.caption).foregroundStyle(.secondary) }
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Text(value).font(.subheadline.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
