import FitUpCore
import SwiftUI

/// The active skills under the fight. Tap one to cast it by hand.
struct SkillBar: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let hero: Adventure

    var body: some View {
        let level = store.state.level.level
        let skills = hero.loadout(level: level)
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: 10) {
                ForEach(skills) { skill in
                    let wait = Int(hero.tapReady(skill).timeIntervalSince(timeline.date).rounded(.up))
                    Button { store.tap(skill) } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12).fill(wait > 0 ? Color.track : Color.accentColor.opacity(0.25))
                            Image(systemName: skill.symbol).font(.title3.bold())
                                .foregroundStyle(wait > 0 ? Color.secondary.opacity(0.4) : Color.accentColor)
                            if wait > 0 { Text("\(wait)").font(.headline.monospacedDigit()) }
                        }
                        .frame(height: 48)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(wait > 0)
                    .accessibilityLabel("Cast \(skill.name)")
                    .accessibilityValue(wait > 0 ? "Ready in \(wait) seconds" : "Ready")
                }
            }
            .dynamicTypeSize(...(.xLarge))
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: reduceMotion ? nil : store.taps.last)
    }
}

/// The way into the builds, on the Hero tab.
struct BuildCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let open: () -> Void

    var body: some View {
        let level = store.state.level.level
        let (points, mods) = (hero.freePassives(level: level), hero.usableMods(level: level))
        Button(action: open) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Build: \(hero.build.name)").font(.headline)
                    Text("Pick skills, upgrade them and grow your passive tree.").font(.subheadline).foregroundStyle(.secondary)
                    if points > 0 { Text("^[\(points) passive point](inflect: true) to spend").font(.subheadline.bold()).foregroundStyle(Color.accentColor) }
                    if mods > 0 { Text("^[\(mods) skill upgrade](inflect: true) to choose").font(.subheadline.bold()).foregroundStyle(Color.accentColor) }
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

struct BuildsView: View {
    private enum Page: String, CaseIterable { case skills = "Skills", passives = "Passives" }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var page = Page.skills
    @State private var node: PassiveNode?
    @State private var recipe: BuildRecipe?
    @State private var preparing = false

    var body: some View {
        NavigationStack {
            if let hero = store.state.adventure {
                let level = store.state.level.level
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        BuildPicker(hero: hero, recipe: $recipe, preparing: preparing)
                        Picker("Page", selection: $page) { ForEach(Page.allCases, id: \.self) { Text($0.rawValue) } }
                            .pickerStyle(.segmented)
                        switch page {
                        case .skills: SkillsPage(hero: hero, level: level)
                        case .passives: PassivesPage(hero: hero, level: level, node: $node)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
                .safeAreaInset(edge: .bottom) {
                    if page == .passives, let node { NodePanel(hero: hero, level: level, node: node) }
                }
                .arenaBackground()
                .navigationTitle("Builds")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { dismiss() } }
                .onChange(of: hero.activeBuild) { node = nil }
                .confirmationDialog(
                    "Replace \(hero.build.name)?", isPresented: Binding { recipe != nil } set: { if !$0 { recipe = nil } },
                    titleVisibility: .visible, presenting: recipe
                ) { recipe in
                    Button("Use \(recipe.title(hero.heroClass))") {
                        node = nil
                        preparing = true
                        Task {
                            await store.use(recipe)
                            preparing = false
                        }
                    }
                } message: { recipe in
                    Text("\(recipe.detail) This sets the skills, upgrades and passive points of this build.")
                }
            }
        }
    }
}

private struct BuildPicker: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    @Binding var recipe: BuildRecipe?
    let preparing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(hero.builds.enumerated()), id: \.offset) { index, build in
                let active = index == hero.activeBuild
                Button { store.update { $0.selectBuild(index) } } label: {
                    HStack {
                        Label(build.name, systemImage: active ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(active ? Color.accentColor : .primary)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
            if hero.builds.count < Adventure.buildLimit {
                Button("Add a build", systemImage: "plus") { store.update { $0.selectBuild(hero.builds.count) } }.frame(minHeight: 44)
            }
            Menu {
                ForEach(BuildRecipe.allCases) { option in
                    Button { recipe = option } label: {
                        Text(option.title(hero.heroClass))
                        Text(option.detail)
                    }
                }
            } label: {
                Label(preparing ? "Setting up your build" : "Start from a ready-made build", systemImage: "wand.and.stars").frame(minHeight: 44)
            }
            .disabled(preparing)
        }
        .cardStyle()
    }
}

// MARK: Skills

private struct SkillsPage: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let level: Int

    var body: some View {
        let chosen = hero.loadout(level: level)
        let slots = hero.openSlots(level: level)
        VStack(alignment: .leading, spacing: 12) {
            Text("Active skills, \(chosen.count) of \(slots)").font(.headline).accessibilityAddTraits(.isHeader)
            Text(slots < Adventure.slotCount ? "The next slot opens at level \(Adventure.levelForSlot(slots))."
                : "Your hero casts the first one that is ready. Take skills out and put them back to change the order.")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(Array(chosen.enumerated()), id: \.element.id) { index, skill in
                ActiveSkill(hero: hero, level: level, skill: skill, place: index + 1)
            }
        }
        .cardStyle()

        let pool = hero.heroClass.skills.filter { !chosen.contains($0) }
        VStack(alignment: .leading, spacing: 12) {
            Text("More skills").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(pool) { skill in
                let open = skill.level <= level
                HStack(spacing: 12) {
                    SkillText(skill: skill, symbol: open ? skill.symbol : "lock.fill", note: open ? nil : "Opens at level \(skill.level).")
                    if open {
                        Button("Use") { store.update { $0.toggleSkill(skill) } }
                            .buttonStyle(.bordered).frame(minHeight: 44)
                            .disabled(chosen.count >= slots)
                            .accessibilityLabel("Use \(skill.name)")
                    }
                }
            }
        }
        .cardStyle()
    }
}

private struct SkillText: View {
    let skill: Skill
    let symbol: String
    var note: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.title3.bold()).foregroundStyle(note == nil ? Color.accentColor : .secondary)
                .dynamicTypeSize(...(.large)).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(skill.name).font(.headline)
                Text([note, skill.detail].compactMap(\.self).joined(separator: " ")).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A skill in a slot, with its three upgrade steps.
private struct ActiveSkill: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let level: Int
    let skill: Skill
    let place: Int

    var body: some View {
        let mods = hero.mods(of: skill)
        let free = hero.freeMods(level: level)
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(skill.tiers.enumerated()), id: \.offset) { step, options in
                    Text("Step \(step + 1)").font(.caption.bold()).foregroundStyle(.secondary)
                    ForEach(options) { mod in row(mod, on: mods.contains(mod)) }
                }
                if free == 0, mods.count < skill.tiers.count {
                    Text("You get one upgrade for every \(Adventure.levelsPerUpgrade) levels.").font(.footnote).foregroundStyle(.secondary)
                }
                Button("Take out of this build", systemImage: "minus.circle") { store.update { $0.toggleSkill(skill) } }.frame(minHeight: 44)
            }
            .padding(.top, 8)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                SkillText(skill: skill, symbol: skill.symbol)
                Text(mods.isEmpty ? (free > 0 ? "Upgrade ready" : "No upgrades yet") : mods.map { $0.title(hero.heroClass) }.joined(separator: ", "))
                    .font(.caption.bold()).foregroundStyle(mods.isEmpty && free == 0 ? Color.secondary : .accentColor)
                    .padding(.leading, 44)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Color.primary)
        }
        .padding(12)
        .background(Color.track, in: .rect(cornerRadius: 14))
        .accessibilityHint("Skill \(place) in cast order")
    }

    private func row(_ mod: SkillMod, on: Bool) -> some View {
        let open = hero.canChoose(mod, for: skill, level: level)
        return Button { store.update { $0.choose(mod, for: skill) } } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: on ? "checkmark.circle.fill" : mod.symbol).foregroundStyle(on ? Color.accentColor : .secondary)
                    .dynamicTypeSize(...(.large)).frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mod.title(hero.heroClass)).font(.subheadline.bold())
                    Text(mod.detail(hero.heroClass)).font(.caption).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
            .opacity(open ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!open)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: Passive tree

private struct PassivesPage: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let level: Int
    @Binding var node: PassiveNode?

    var body: some View {
        let free = hero.freePassives(level: level)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("^[\(free) point](inflect: true) left").font(.headline)
                Spacer()
                Button("Reset", systemImage: "arrow.counterclockwise") { store.update { $0.resetPassives() } }
                    .frame(minHeight: 44)
                    .disabled(free == level - 1)
            }
            Text("Each level gives one point. Resetting is free.").font(.subheadline).foregroundStyle(.secondary)
            if let spec = hero.specIndex(level: level) {
                Picker("Specialization", selection: Binding { spec } set: { index in
                    store.update { $0.respecialize(index) }
                    node = nil
                }) {
                    ForEach(Array(hero.heroClass.specializations.enumerated()), id: \.offset) { Text($1.name).tag($0) }
                }
                .pickerStyle(.segmented)
            } else {
                Text("A new branch opens with your class change at level \(HeroClass.specLevel).").font(.subheadline).foregroundStyle(.secondary)
            }
            PassiveTree(hero: hero, level: level, selected: $node)
        }
        .cardStyle()
    }
}

private struct PassiveTree: View {
    let hero: Adventure
    let level: Int
    @Binding var selected: PassiveNode?

    private static let rowHeight: CGFloat = 92

    var body: some View {
        let nodes = hero.passives(level: level)
        let rows = (nodes.map(\.row).max() ?? 0) + 1
        GeometryReader { space in
            let center = { (node: PassiveNode) in
                CGPoint(x: space.size.width * (node.lane + 0.5) / 4, y: Self.rowHeight * (CGFloat(node.row) + 0.5))
            }
            Canvas { context, _ in
                for node in nodes {
                    for parent in nodes where node.parents.contains(parent.id) {
                        var line = Path()
                        line.move(to: center(parent))
                        line.addLine(to: center(node))
                        let lit = hero.rank(parent) >= Adventure.ranksToContinue
                        context.stroke(line, with: .color(lit ? Color.accentColor : Color.secondary.opacity(0.35)), lineWidth: lit ? 4 : 2)
                    }
                }
            }
            ForEach(nodes) { node in
                NodeButton(hero: hero, level: level, node: node, selected: selected == node) { selected = node }
                    .position(center(node))
            }
        }
        .frame(height: Self.rowHeight * CGFloat(rows))
        .dynamicTypeSize(...(.large))
    }
}

private struct NodeButton: View {
    let hero: Adventure
    let level: Int
    let node: PassiveNode
    let selected: Bool
    let select: () -> Void

    var body: some View {
        let rank = hero.rank(node)
        let ready = hero.canLearn(node, level: level)
        let color: Color = node.isKeystone ? .ember : node.spec == nil ? .accentColor : .violet
        Button(action: select) {
            VStack(spacing: 2) {
                Image(systemName: node.isKeystone ? "crown.fill" : node.bonuses.symbol)
                    .font(.title3.bold())
                    .foregroundStyle(rank > 0 ? Color(uiColor: .systemBackground) : ready ? color : .secondary)
                    .frame(width: 50, height: 50)
                    .background(rank > 0 ? color : Color.track, in: shape)
                    // A checkmark picture would be read as selected.
                    .accessibilityHidden(true)
                    .overlay { shape.strokeBorder(selected ? Color.primary : ready ? color : .clear, lineWidth: selected ? 3 : 2) }
                Text("\(rank)/\(node.maxRank)").font(.caption.bold().monospacedDigit()).foregroundStyle(rank > 0 ? Color.primary : .secondary)
                    .padding(.horizontal, 4)
                    .background(Color.card, in: .capsule)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(node.name), rank \(rank) of \(node.maxRank)")
        .accessibilityValue("\(hero.isOpen(node) ? "" : "Locked. ")\(node.bonuses.summary)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var shape: some InsettableShape { RoundedRectangle(cornerRadius: node.isKeystone ? 10 : 25) }
}

/// What the chosen node does, with the button to buy a rank.
private struct NodePanel: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure
    let level: Int
    let node: PassiveNode

    var body: some View {
        let rank = hero.rank(node)
        VStack(alignment: .leading, spacing: 8) {
            Text("\(node.name), \(rank) of \(node.maxRank)").font(.headline)
            Text("\(node.bonuses.summary)\(node.maxRank > 1 ? " for each point" : "")").font(.subheadline)
            if !hero.isOpen(node) {
                Text(node.parents.isEmpty ? "Needs \(Adventure.pointsToBranch) points in the tree above."
                    : "Needs \(Adventure.ranksToContinue) points in a node that leads here.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Button { store.update { _ = $0.learn(node) } } label: {
                Text(rank == node.maxRank ? "Full" : hero.isOpen(node) && hero.freePassives(level: level) == 0 ? "No points left" : "Add a point").frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!hero.canLearn(node, level: level))
        }
        .padding()
        .background(.regularMaterial)
        .sensoryFeedback(.impact(weight: .light), trigger: rank)
    }
}

private extension Bonuses {
    /// Picture of the strongest part.
    var symbol: String {
        let parts: [(Int, String)] = [
            (boss, "hammer.fill"), (crit * 3, "scope"), (critDamage, "burst.fill"), (skill, "sparkles"), (haste * 2, "timer"),
            (area, "circle.hexagongrid.fill"), (ailment, "flame.fill"), (basic, "hand.raised.fill"), (charge, "checkmark.seal.fill"),
            (gather, "leaf.fill"), (luck, "dice.fill"), (speed, "hare.fill"), (power * 2, "bolt.fill"),
        ]
        return parts.max { $0.0 < $1.0 }!.1
    }
}
