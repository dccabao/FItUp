import FitUpCore
import SwiftUI

/// Sends the hero to fight, gather or refine.
struct ActivityMenu: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        Menu {
            button(.fighting, "Fight", "bolt.fill")
            if store.state.isEndgame || hero.inTower { button(.tower, "Climb the tower", "building.columns.fill") }
            if hero.storyBossIsOpen { button(.story, "Fight the \(Act1.bossName)", "signpost.right.fill") }
            ForEach([LifeSkill.Kind.gathering, .refining]) { kind in
                Section(kind.title) {
                    ForEach(LifeSkill.allCases.filter { $0.kind == kind }) { job in
                        button(Activity(rawValue: job.rawValue)!, job.title, job.symbol).disabled(!hero.canWork(job))
                    }
                }
            }
        } label: {
            HStack {
                Label(hero.activity.title, systemImage: hero.activity.skill?.symbol ?? "bolt.fill").font(.headline)
                Spacer(minLength: 0)
                Text("Change").font(.subheadline)
                Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Color.track, in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .accessibilityLabel("What your hero does")
        .accessibilityValue(hero.activity.title)
    }

    private func button(_ activity: Activity, _ title: String, _ symbol: String) -> some View {
        Button { store.update { $0.send(to: activity) } } label: {
            Label(title, systemImage: hero.activity == activity ? "checkmark" : symbol)
        }
    }
}

/// "25 ingots an hour, 40 ore left".
struct WorkText: View {
    let hero: Adventure
    let job: LifeSkill
    let level: Int

    var body: some View {
        let rate = Int(hero.workPerHour(job, level: level))
        if let source = job.source {
            Text("\(rate) \(job.products) an hour, \(Int(hero.amount(source))) \(source.title.lowercased()) left to use")
        } else {
            Text("\(rate) \(job.products) an hour")
        }
    }
}

private extension LifeSkill {
    var products: String {
        Material.allCases.filter { $0.job == self && $0 != .gem }.map { $0.title.lowercased() }.joined(separator: " and ")
    }

    var about: String {
        switch self {
        case .weaponsmithing: "Weapons. A better smith makes rarer ones."
        case .armoring: "Armor, boots and capes."
        case .jewelcrafting: "Gems go into a gear slot and stay there when you change the item."
        case .cooking: "One meal at a time, for about 8 hours."
        case .alchemy: "One potion at a time, for about 4 hours."
        default: ""
        }
    }
}

/// A pixel picture at the size of the text next to it.
struct GoodsIcon: View {
    let image: Image
    @ScaledMetric private var size = 24.0

    var body: some View { image.resizable().scaledToFit().frame(width: size, height: size).accessibilityHidden(true) }
}

struct MaterialGrid: View {
    let hero: Adventure

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .leading)], alignment: .leading, spacing: 10) {
            ForEach(Material.allCases) { material in
                line(PixelCache.goods(material), "\(Int(hero.amount(material))) \(material.title.lowercased())")
            }
            line(PixelCache.essence, "\(hero.essence) essence")
        }
        .font(.subheadline.bold().monospacedDigit())
    }

    private func line(_ image: Image, _ text: String) -> some View {
        HStack(spacing: 8) {
            GoodsIcon(image: image)
            Text(text)
        }
        .accessibilityElement(children: .combine)
    }
}

struct WorkshopCard: View {
    let hero: Adventure
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Workshop").font(.headline)
                    Text("\(Int(hero.wood)) wood, \(Int(hero.ore)) ore, \(hero.essence) essence").font(.subheadline.bold().monospacedDigit())
                    ForEach(hero.activeBrews, id: \.brew) { BrewLine(brew: $0.brew, seconds: $0.seconds) }
                    Text("Craft gear, gems, meals and potions.").font(.subheadline).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .contentShape(.rect)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

struct BrewLine: View {
    let brew: Brew
    let seconds: Double

    var body: some View {
        let time = Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
        HStack(spacing: 8) {
            GoodsIcon(image: PixelCache.goods(brew))
            Text("\(brew.title), \(time) left").font(.subheadline).foregroundStyle(Color.accentColor)
        }
    }
}

/// Text with a button next to it, or below it at very large text sizes.
/// A row that turns into a column at the largest text sizes.
struct ButtonRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder let content: Content

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        layout { content }
    }
}

struct WorkshopView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var made: Item?

    var body: some View {
        NavigationStack {
            if let hero = store.state.adventure {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        materials(hero)
                        jobs(hero)
                        if hero.bagRoom == 0 { Text("Your bag is full, so there is no room for new gear.").font(.subheadline.bold()) }
                        ForEach(LifeSkill.allCases.filter { $0.kind == .crafting }) { skill in
                            CraftCard(hero: hero, skill: skill, made: $made)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
                .arenaBackground()
                .navigationTitle("Workshop")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { dismiss() } }
                .alert(
                    made.map { "\($0.rarity.title)! \($0.name(for: hero.heroClass))" } ?? "", isPresented: Binding { made != nil } set: { if !$0 { made = nil } },
                    presenting: made
                ) { item in
                    Button("Equip") { store.update { $0.equip(item) } }
                    Button("Keep in bag", role: .cancel) {}
                } message: { item in
                    let changes = hero.changes(wearing: item, level: store.state.level.level).map(\.text).joined(separator: ", ")
                    Text("\(item.power) power. \(hero.details(item)). \(hero.isEquipped(item) ? "You are wearing it." : changes.isEmpty ? "No change for your hero." : "If you equip it: \(changes).")")
                }
                .sensoryFeedback(.success, trigger: made) { $1 != nil }
            }
        }
    }

    private func materials(_ hero: Adventure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Materials")
            MaterialGrid(hero: hero)
            Text("Essence only comes from real tasks and walking. Each trail chest also makes your hero work \(Adventure.gatherPercentPerChest)% faster that day.")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .cardStyle()
    }

    private func jobs(_ hero: Adventure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Gather and refine")
            Text("One job at a time. The fight waits meanwhile, and starts again when there is nothing left to refine.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(LifeSkill.allCases.filter { $0.kind != .crafting }) { job in
                let skill = hero.skill(job)
                let active = hero.activity.skill == job
                ButtonRow {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("\(job.title) \(skill.level)", systemImage: job.symbol).font(.subheadline.bold())
                        Text(job.source.map { "2 \($0.title.lowercased()) for each of the \(job.products)" } ?? "Gives \(job.products)\(job == .mining ? ", and sometimes gems" : "")")
                            .font(.caption).foregroundStyle(.secondary)
                        MeterBar(fraction: skill.fraction)
                    }
                    Button(active ? "Stop" : "Go") { store.update { $0.send(to: active ? .fighting : Activity(rawValue: job.rawValue)!) } }
                        .buttonStyle(.bordered).frame(minHeight: 44)
                        .disabled(!active && !hero.canWork(job))
                        .accessibilityLabel(active ? "Stop \(job.title)" : "Start \(job.title)")
                }
            }
        }
        .cardStyle()
    }
}

private struct CraftCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let skill: LifeSkill
    @Binding var made: Item?
    @State private var slot = ItemSlot.weapon

    var body: some View {
        let level = hero.skill(skill)
        VStack(alignment: .leading, spacing: 12) {
            Label("\(skill.title) \(level.level)", systemImage: skill.symbol).font(.headline).accessibilityAddTraits(.isHeader)
            MeterBar(fraction: level.fraction)
            Text(skill.about).font(.subheadline).foregroundStyle(.secondary)
            if skill == .jewelcrafting {
                Picker("Slot", selection: $slot) { ForEach(ItemSlot.allCases) { Text($0.title).tag($0) } }
                Text(hero.gem(in: slot).map { "The slot holds a \($0.kind.title.lowercased()): \($0.bonuses.summary)" } ?? "This slot has no gem yet.")
                    .font(.subheadline.bold())
            }
            ForEach(recipes) { recipe in row(recipe) }
        }
        .cardStyle()
    }

    private var recipes: [Recipe] {
        switch skill {
        case .weaponsmithing: [.gear(.weapon)]
        // Wings only come from dragons.
        case .armoring: ItemKind.allCases.filter { ![.weapon, .wings, .amulet].contains($0) }.map { .gear($0) }
        case .jewelcrafting: [.gear(.amulet)] + GemKind.allCases.map { .gem($0, slot) }
        default: Brew.allCases.filter { $0.skill == skill }.map { .brew($0) }
        }
    }

    private func icon(_ recipe: Recipe) -> Image? {
        switch recipe {
        // The rarity is a surprise, so gear shows its plainest look.
        case .gear(let kind): PixelCache.item(Item(preview: kind), for: hero.heroClass)
        case .brew(let brew): PixelCache.goods(brew)
        case .gem(let kind, _): PixelCache.goods(kind)
        }
    }

    private func row(_ recipe: Recipe) -> some View {
        let (title, detail): (String, String) = switch recipe {
        case .gear(let kind): (kind == .weapon ? hero.heroClass.weapon(.balanced) : kind.title, "As strong as loot from floor \(hero.craftFloor(skill))")
        case .brew(let brew): (brew.title, brew.bonuses.summary)
        case .gem(let kind, _): (kind.title, SetGem.preview(kind, tier: hero.gemTier))
        }
        let cost = recipe.materials.map { $0.material == .gem && $0.amount == 1 ? "1 gem" : "\($0.amount) \($0.material.title.lowercased())" } + (recipe.essence > 0 ? ["\(recipe.essence) essence"] : [])
        let setsGem = if case .gem = recipe { true } else { false }
        return ButtonRow {
            if let icon = icon(recipe) { GoodsIcon(image: icon) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold())
                Text(detail).font(.caption)
                Text(cost.joined(separator: ", ")).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(setsGem ? "Set" : "Make") {
                made = store.update { $0.craft(recipe) }
                SoundPlayer.shared.playFight("craft", volume: 0.8, always: true, overPause: true)
            }
                .buttonStyle(.bordered).frame(minHeight: 44)
                .disabled(!hero.canCraft(recipe))
                .accessibilityLabel(setsGem ? "Set \(title) into the \(slot.noun) slot" : "Make \(title)")
        }
    }
}
