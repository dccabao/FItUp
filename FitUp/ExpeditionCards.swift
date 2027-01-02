import FitUpCore
import SwiftUI

/// The expedition that is on, or the offer to start one.
struct ExpeditionCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    @State private var confirming = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if hero.onExpedition { current } else if let plan = store.state.nextExpedition { offer(plan) }
        }
        .cardStyle()
    }

    // MARK: On the road

    @ViewBuilder
    private var current: some View {
        let day = hero.expeditionDay(today: store.today, calendar: store.calendar)
        CardTitle("Expedition, day \(day) of \(Adventure.expeditionDays)")
        MeterBar(fraction: Double(day) / Double(Adventure.expeditionDays), color: .ember)
        if let modifier = hero.expeditionModifier { ModifierRow(modifier: modifier) }
        if let boss = hero.finalBoss {
            BossRow(boss: boss, detail: hero.finalBossIsHere
                ? "The final boss is here. It waits as long as you need, and every real task lands a strike."
                : "Final boss, arrives on day \(Adventure.expeditionDays). Strikes you save until then count.")
        }
        Text("A missed day never ends the expedition.").font(.subheadline).foregroundStyle(.secondary)
        Button("Leave early") { confirming = true }
            .buttonStyle(.bordered).frame(minHeight: 44)
            .confirmationDialog("Leave the expedition?", isPresented: $confirming, titleVisibility: .visible) {
                Button("Leave and keep everything earned") { store.update { $0.leaveExpedition(on: store.today) } }
                Button("Stay", role: .cancel) {}
            } message: {
                Text("You keep your gear, chests, materials, strikes and run charge. The relics of this run end, and a weekly run starts on floor 1.")
            }
    }

    // MARK: Before the start

    @ViewBuilder
    private func offer(_ plan: ExpeditionPlan) -> some View {
        let isOpen = store.state.canStartExpedition(on: store.today, calendar: store.calendar)
        CardTitle("\(Adventure.expeditionDays)-day expedition")
        Text("One long run in place of the weekly one. Every kind of habit can give two relics, one in each week.")
            .font(.subheadline).foregroundStyle(.secondary)
        ModifierRow(modifier: plan.modifier)
        BossRow(boss: plan.boss, detail: "Final boss. Drops an epic item or better and \(Adventure.expeditionPulls) pulls.")
        if isOpen {
            Button("Start expedition", systemImage: "map.fill") { confirming = true }
                .buttonStyle(PrimaryButtonStyle())
                .confirmationDialog("Start the expedition?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Start on floor 1") {
                        store.update { _ = $0.startExpedition(on: store.today, calendar: store.calendar) }
                    }
                    Button("Not now", role: .cancel) {}
                } message: {
                    Text("This week's run ends and goes into Past runs. Its relics end too. Gear, chests, strikes and run charge stay.")
                }
        } else {
            Text("You can start the next one on Monday.").font(.subheadline.bold())
        }
    }
}

/// Shown once after the final boss fell, also when that happened while the app was closed.
struct ExpeditionResultCard: View {
    @Environment(GameStore.self) private var store
    let run: RunRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Expedition complete!", systemImage: "trophy.fill").font(.headline).foregroundStyle(Color.ember)
                .accessibilityAddTraits(.isHeader)
            Text("The final boss fell. You reached floor \(run.floor) and beat ^[\(run.bosses) boss](inflect: true).").font(.subheadline)
            Text("An epic or better item waits in your chests, and you got \(Adventure.expeditionPulls) pulls.").font(.subheadline)
            Button("Nice") { store.update { $0.dismissExpeditionResult() } }.buttonStyle(PrimaryButtonStyle())
        }
        .cardStyle()
    }
}

private struct ModifierRow: View {
    let modifier: ExpeditionModifier

    var body: some View {
        ChoiceRow(symbol: modifier.symbol, title: modifier.title, detail: modifier.detail, color: .violet)
            .accessibilityElement(children: .combine)
    }
}

private struct BossRow: View {
    let boss: EnemyKind
    let detail: String

    var body: some View {
        let size = EnemyArt.size(boss)
        HStack(spacing: 12) {
            PixelCache.enemy(boss, style: .normal)
                .resizable()
                .aspectRatio(size.width / size.height, contentMode: .fit)
                .frame(width: 72)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(boss.title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
