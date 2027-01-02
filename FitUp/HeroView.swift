import FitUpCore
import SwiftUI

struct HeroView: View {
    @Environment(GameStore.self) private var store
    @State private var choosingClass = false
    @State private var slot: ItemSlot?
    @State private var showingMonsters = false
    @State private var showingBuilds = false
    @State private var showingInventory = false
    @State private var showingChests = false
    @State private var showingWorkshop = false
    @State private var showingWardrobe = false
    @State private var showingHistory = false

    /// One of the big screens is open on top of the fight.
    private var coversFight: Bool { showingWardrobe || showingInventory || showingChests || showingBuilds || showingWorkshop }

    var body: some View {
        NavigationStack {
            Group {
                if let hero = store.state.adventure { adventure(hero) } else { ClassPicker() }
            }
            .arenaBackground()
            .navigationTitle("Hero")
            .toolbar {
                if store.state.adventure != nil {
                    Button("Wardrobe", systemImage: "gift.fill") { showingWardrobe = true }
                    Button("Monsters", systemImage: "book.closed.fill") { showingMonsters = true }
                    Button("Change class", systemImage: "arrow.triangle.2.circlepath") { choosingClass = true }
                }
            }
        }
        .sheet(isPresented: $choosingClass) {
            NavigationStack {
                ClassPicker { choosingClass = false }
                    .arenaBackground()
                    .navigationTitle("Change class")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { Button("Cancel") { choosingClass = false } }
            }
        }
        .sheet(item: $slot) { SlotSheet(slot: $0) }
        .sheet(isPresented: $showingInventory) { InventoryView() }
        .sheet(isPresented: $showingChests) { ChestsView() }
        .sheet(isPresented: $showingBuilds) { BuildsView() }
        .sheet(isPresented: $showingWorkshop) { WorkshopView() }
        .sheet(isPresented: $showingMonsters) { MonsterBook() }
        .sheet(isPresented: $showingWardrobe) { WardrobeView() }
        .sheet(isPresented: $showingHistory) { RunHistoryView() }
        // So the fight behind them doesn't talk over a pull, a chest or the anvil.
        .onChange(of: coversFight) { SoundPlayer.shared.isFightPaused = coversFight }
        .task {
            // Keeps the numbers in step with the fight while this screen is open.
            while !Task.isCancelled {
                store.syncAdventure()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func adventure(_ hero: Adventure) -> some View {
        ScrollView {
            VStack(spacing: 12) {
                if let run = hero.expeditionResult { ExpeditionResultCard(run: run) }
                BattleCard(hero: hero)
                if hero.gearNews { GearNewsCard(hero: hero) }
                // A fresh win in the story comes first, also when the run waits at a boss it is losing to.
                if hero.storyRewardWaits {
                    if let fight = hero.lastFight, fight.act != nil { FightSummaryCard(fight: fight, hint: nil) }
                    StoryCard(hero: hero)
                } else if let fight = hero.isStuck(level: store.state.level.level) ? hero.fightSummary(level: store.state.level.level) : hero.lastFight {
                    FightSummaryCard(fight: fight, hint: fight.won ? nil : hero.defeatHint(level: store.state.level.level))
                }
                ComboCard()
                PerksCard(hero: hero)
                if !hero.storyRewardWaits { StoryCard(hero: hero) }
                InventoryCard(hero: hero, openInventory: { showingInventory = true }, openChests: { showingChests = true })
                if hero.wardrobe.pulls > 0 {
                    Button("Use ^[\(hero.wardrobe.pulls) pull](inflect: true)", systemImage: "gift.fill") { showingWardrobe = true }
                        .buttonStyle(PrimaryButtonStyle())
                }
                if store.state.canSpecialize { SpecializationCard(hero: hero) }
                if let offer = store.state.runOffer { RunOfferCard(offer: offer) }
                let found = store.state.habitOffers
                if !found.isEmpty { HabitOfferCard(offers: found) }
                RunCard(hero: hero) { showingHistory = true }
                ExpeditionCard(hero: hero)
                StatsCard(hero: hero, level: store.state.level.level)
                BuildCard(hero: hero) { showingBuilds = true }
                GearCard(hero: hero) { slot = $0 }
                if hero.freeStars(level: store.state.level.level) > 0 || StarPerk.allCases.contains(where: { hero.stars(in: $0) > 0 }) {
                    StarsCard(hero: hero)
                }
                WorkshopCard(hero: hero) { showingWorkshop = true }
                TrailCard(hero: hero)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }
}

extension Rarity {
    var color: Color {
        switch self {
        case .common: .secondary
        case .uncommon: .leaf
        case .rare: .sky
        case .legendary: .ember
        case .ancient: .danger
        case .immortal: .violet
        }
    }
}

struct CardTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.headline).accessibilityAddTraits(.isHeader) }
}

// MARK: Class

private struct ClassPicker: View {
    @Environment(GameStore.self) private var store
    var done: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your hero fights on its own. Real tasks and steps make it stronger. You can change class any time and keep your level and gear.")
                    .foregroundStyle(.secondary)
                ForEach(HeroClass.allCases) { heroClass in
                    Button {
                        store.chooseClass(heroClass)
                        done()
                    } label: {
                        HStack(spacing: 14) {
                            HeroPortrait(look: look(heroClass)).frame(width: 84, height: 84)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(heroClass.title).font(.title3.bold())
                                Text(heroClass.detail).font(.subheadline).foregroundStyle(.secondary)
                                Text("Level 20: \(heroClass.specializations.map(\.name).joined(separator: " or "))")
                                    .font(.caption.bold()).foregroundStyle(Color.accentColor)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .cardStyle()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private func look(_ heroClass: HeroClass) -> HeroLook {
        HeroLook(heroClass: heroClass, gear: store.state.adventure?.look.gear ?? [.weapon: .traveler])
    }
}

private struct SpecializationCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Class change!")
            ForEach(Array(hero.heroClass.specializations.enumerated()), id: \.offset) { index, spec in
                Button { store.update { $0.specialize(index) } } label: {
                    ChoiceRow(symbol: "crown.fill", title: spec.name,
                              detail: "\(spec.bonuses.summary). Becomes \(spec.advancedName) at level \(HeroClass.advancedLevel).", color: .ember)
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle()
    }
}

struct ChoiceRow: View {
    let symbol: String
    let title: String
    let detail: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            // Stays small at large text sizes, so the words keep the room.
            Image(systemName: symbol).font(.title3.bold()).foregroundStyle(color).dynamicTypeSize(...(.large)).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.track, in: .rect(cornerRadius: 14))
        .contentShape(.rect)
    }
}

// MARK: Fight

private struct BattleCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        let level = store.state.level.level
        let stuck = hero.isStuck(level: level)
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack { name(level); Spacer(); floor(.trailing) }
                VStack(alignment: .leading, spacing: 8) { name(level); floor(.leading) }
            }
            BattleScene()
            if hero.inStory { StoryTell() }
            if hero.activity.skill == nil {
                if !hero.loadout(level: level).isEmpty { SkillBar(hero: hero) }
                let weak = hero.enemy.weakTo.map(\.title).joined(separator: " and ")
                Text("\(hero.area.title). \(hero.inFinalFight ? "The final boss! " : hero.enemy.isDragon ? "A rare dragon! " : "")\(hero.enemyTitle) is weak to \(weak).")
                    .font(.subheadline.bold())
            }
            ActivityMenu(hero: hero)
            status(level: level, stuck: stuck)
        }
        .cardStyle()
    }

    @ViewBuilder
    private func status(level: Int, stuck: Bool) -> some View {
        if let job = hero.activity.skill {
            let skill = hero.skill(job)
            MeterBar(fraction: skill.fraction)
            WorkText(hero: hero, job: job, level: level).font(.subheadline.bold())
            Text("\(job.title) level \(skill.level). The run waits on floor \(hero.floor) until your hero is back.")
                .font(.subheadline).foregroundStyle(.secondary)
        } else if hero.inStory {
            MeterBar(fraction: hero.bossReadiness(level: level), color: stuck ? .ember : .accentColor)
            Text(stuck
                ? "The \(hero.enemyTitle) looks too strong this time. If your hero falls, nothing is lost, and the run goes on."
                : "Your hero can win this one.")
                .font(.subheadline)
        } else if hero.isBossFight {
            let ready = hero.bossReadiness(level: level)
            MeterBar(fraction: ready, color: stuck ? .ember : .accentColor)
            Text(stuck
                ? "The \(hero.enemy.title) is too strong, \(Int(ready * 100))% ready. Your hero falls, rests and tries again, and a lost fight costs nothing. Every real task lands a strike, even a glass of water."
                : "Boss fight! Your hero can win this one.")
                .font(.subheadline)
            if hero.inTower {
                Text("Every \(Adventure.towerChestEvery)th floor has a chest, and every \(Adventure.towerImmortalEvery)th holds an immortal item. The tower never resets and never ends.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        } else {
            MeterBar(fraction: hero.progress)
            Text("Next boss on floor \((hero.floor / Adventure.bossEvery + 1) * Adventure.bossEvery). Your hero keeps fighting while the app is closed.")
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private func name(_ level: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("LEVEL \(level)").font(.caption.bold()).foregroundStyle(Color.accentColor)
            Text(hero.title(level: level)).font(.title2.bold()).fontDesign(.rounded)
            let worn = hero.wardrobe.cosmetic(in: .title)
            if !worn.isStarter { Text(worn.name).font(.subheadline.bold()).foregroundStyle(worn.rarity.color) }
            Label("\(hero.power(level: level)) power", systemImage: "bolt.fill").font(.subheadline.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }

    private func floor(_ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(hero.inStory ? "Act 1" : hero.inTower ? "Tower \(hero.towerFloor)" : hero.inFinalFight ? "Final boss" : "Floor \(hero.floor)").font(.title3.bold().monospacedDigit())
            if !hero.inTower, !hero.inStory {
                Text("Best \(hero.bestFloor)").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                Text(hero.onExpedition
                    ? "Day \(hero.expeditionDay(today: store.today, calendar: store.calendar)) of \(Adventure.expeditionDays)"
                    : "New run every Monday")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Endgame

private struct StarsCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        let free = hero.freeStars(level: store.state.level.level)
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Stars")
            Text(free > 0 ? "^[\(free) star](inflect: true) to spend" : "Each new level gives one more star.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(StarPerk.allCases) { perk in
                Button { store.update { $0.spendStar(on: perk) } } label: {
                    ChoiceRow(symbol: perk.symbol, title: "\(perk.title) \(hero.stars(in: perk))",
                              detail: "\(perk.bonuses.summary) for each star", color: .ember)
                }
                .buttonStyle(.plain)
                .disabled(free == 0)
            }
        }
        .cardStyle()
    }
}

// MARK: Monsters

private struct MonsterBook: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let hero = store.state.adventure
        let met = EnemyKind.allCases.count { (hero?.beatenCount($0) ?? 0) > 0 }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(met) of \(EnemyKind.allCases.count) found").foregroundStyle(.secondary)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12, alignment: .top)], spacing: 12) {
                        ForEach(EnemyKind.allCases) { MonsterCell(kind: $0, count: hero?.beatenCount($0) ?? 0) }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .arenaBackground()
            .navigationTitle("Monsters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

private struct MonsterCell: View {
    let kind: EnemyKind
    let count: Int

    var body: some View {
        let size = EnemyArt.size(kind)
        VStack(spacing: 6) {
            PixelCache.enemy(kind, style: count > 0 ? .normal : .shadow)
                .resizable()
                .frame(width: size.width * 2.5, height: size.height * 2.5)
                .frame(height: 84, alignment: .bottom)
            Text(count > 0 ? kind.title : "???").font(.subheadline.bold())
            Text(count > 0 ? "\(count) beaten" : "Not met yet").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            if count > 0 {
                Text("Weak to \(kind.weakTo.map(\.title).joined(separator: ", "))").font(.caption).foregroundStyle(Color.accentColor)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

// MARK: Gear

private struct ItemRow: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let item: Item
    var canSalvage = false
    let open: () -> Void

    var body: some View {
        let worn = hero.isEquipped(item)
        VStack(alignment: .leading, spacing: 8) {
            // The text gets the full width, and the buttons go below it.
            Button(action: open) {
                HStack(alignment: .top, spacing: 12) {
                    ItemIcon(hero: hero, item: item).frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name(for: hero.heroClass)).font(.subheadline.bold())
                        Text("\(item.rarity.title), \(hero.powerText(item))").font(.caption).foregroundStyle(item.rarity.color)
                        if let category = item.category(for: hero.heroClass) { Text(category).font(.caption).foregroundStyle(.secondary) }
                        if !worn { KeyChangesText(changes: hero.changes(wearing: item, level: store.state.level.level)).font(.caption.bold()) }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: worn ? "checkmark" : "chevron.right").font(.caption.bold()).foregroundStyle(worn ? Color.accentColor : .secondary)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows all stats")
            if !worn {
                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    if canSalvage, !hero.isLocked(item) {
                        Button { store.update { $0.salvage(item) } } label: {
                            Image(systemName: "hammer").frame(width: 44, height: 44).contentShape(.rect)
                        }
                        .accessibilityLabel("Salvage for \(item.salvage) wood and \(item.salvage) ore")
                    }
                    Button("Equip") { store.update { $0.equip(item) } }.buttonStyle(.bordered).frame(minHeight: 44)
                }
            }
        }
    }
}

extension Adventure {
    /// For example "Heavy armor. Armor +18, Vitality +4", with the upgrades of a worn item. Power stands next to it already.
    func details(_ item: Item) -> String {
        let facts = item.facts(for: heroClass, upgrades: isEquipped(item) ? upgradeLevel(item.slot) : 0).filter { $0.name != "Power" }.map(\.text).joined(separator: ", ")
        return (item.category(for: heroClass).map { "\($0). " } ?? "") + facts
    }
}

private struct GearCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let open: (ItemSlot) -> Void

    var body: some View {
        let level = store.state.level.level
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Gear")
            HeroPortrait(look: hero.look).frame(height: 180)
            ForEach(ItemSlot.allCases) { slot in
                HStack(spacing: 8) {
                    Button { open(slot) } label: {
                        HStack {
                            if let item = hero.item(in: slot) {
                                ItemIcon(hero: hero, item: item).frame(width: 48, height: 48)
                            } else {
                                RoundedRectangle(cornerRadius: 10).fill(Color.track).frame(width: 48, height: 48)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(slot.title).font(.caption2.bold()).foregroundStyle(.secondary)
                                if let item = hero.item(in: slot) {
                                    Text("\(item.name(for: hero.heroClass))\(hero.upgradeLevel(slot) > 0 ? " +\(hero.upgradeLevel(slot))" : "")")
                                        .font(.subheadline.bold())
                                    Text("\(item.rarity.title), \(item.power + 2 * hero.upgradeLevel(slot)) power")
                                        .font(.caption).foregroundStyle(item.rarity.color)
                                    Text(hero.details(item)).font(.caption).foregroundStyle(.secondary)
                                } else {
                                    Text("No \(slot.noun) yet").font(.subheadline.bold())
                                    Text(slot == .back ? "Bosses drop capes, and dragons drop wings" : "Bosses drop \(slot.dropsAsPair ? "them" : "it")").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(hero.item(in: slot) == nil)
                    Button { store.update { _ = $0.upgrade(slot) } } label: {
                        Image(systemName: "arrow.up.circle.fill").font(.title2).frame(width: 44, height: 44)
                    }
                    .disabled(!hero.canUpgrade(slot, level: level))
                    .accessibilityLabel("Upgrade \(slot.noun)")
                    .accessibilityHint(cost(slot))
                }
            }
            if let next = ItemSlot.allCases.filter({ hero.item(in: $0) != nil }).min(by: { hero.upgradeLevel($0) < hero.upgradeLevel($1) }) {
                Text("Upgrades glow from +5, brighter at +10, and pulse at +15. Crafting: the next \(next.noun) upgrade needs \(cost(next)).")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .cardStyle()
    }

    private func cost(_ slot: ItemSlot) -> String {
        let cost = hero.upgradeCost(slot)
        return "\(cost.wood) wood, \(cost.ore) ore and \(cost.essence) essence"
    }
}

private struct SlotSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let slot: ItemSlot
    @State private var selected: Item?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let hero = store.state.adventure {
                    VStack(spacing: 12) {
                        HeroPortrait(look: hero.look).frame(height: 200)
                        if let worn = hero.item(in: slot) {
                            VStack(alignment: .leading, spacing: 12) {
                                CardTitle("You wear")
                                ItemRow(hero: hero, item: worn) { selected = worn }
                            }
                            .cardStyle()
                        }
                        let spare = hero.bag.filter { $0.slot == slot && !hero.isEquipped($0) }.sorted { $0.power > $1.power }
                        VStack(alignment: .leading, spacing: 12) {
                            CardTitle("In your bag")
                            if spare.isEmpty { Text("Nothing else for this slot yet.").font(.subheadline).foregroundStyle(.secondary) }
                            ForEach(spare) { item in ItemRow(hero: hero, item: item, canSalvage: true) { selected = item } }
                        }
                        .cardStyle()
                        Text("Tap an item for all its stats. Upgrades stay with the slot when you swap. The hammer turns an item into wood and ore.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                }
            }
            .arenaBackground()
            .sheet(item: $selected) { ItemSheet(item: $0) }
            .navigationTitle(slot.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

// MARK: Camp and trail

private struct TrailCard: View {
    @Environment(GameStore.self) private var store
    @Environment(\.openURL) private var openURL
    let hero: Adventure

    var body: some View {
        let steps = hero.steps(on: store.today)
        let goal = Adventure.stepsPerChest * Adventure.chestsPerDay
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Trail")
            if store.state.isRestDay(store.today, calendar: store.calendar) {
                Text("Rest day. Do a body check-in and your hero gets the trail and exercise rewards without any walking.")
                    .font(.subheadline)
            } else {
                switch store.stepAccess {
                case .on:
                    MeterBar(fraction: Double(steps) / Double(goal))
                    Text("\(steps) steps, \(hero.trailChests(on: store.today)) of \(Adventure.chestsPerDay) chests today").font(.subheadline.bold().monospacedDigit())
                    Text("A chest every \(Adventure.stepsPerChest) steps. After \(goal) you are done, no need for more.")
                        .font(.subheadline).foregroundStyle(.secondary)
                case .notAsked:
                    Text("Let your iPhone count steps and walking finds chests.").font(.subheadline)
                    Button("Count my steps") { Task { await store.turnOnSteps() } }.buttonStyle(PrimaryButtonStyle())
                case .blocked:
                    Text("Step counting is off. Turn on Motion & Fitness for F.IT UP in Settings.").font(.subheadline)
                    Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }.frame(minHeight: 44)
                case .unavailable:
                    Text("This device can't count steps.").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .cardStyle()
    }
}
