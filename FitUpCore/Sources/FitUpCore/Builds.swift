import Foundation

/// One way to play a class: passive points, skills in cast order, and an upgrade path for each skill.
public struct Build: Codable, Equatable, Sendable {
    public internal(set) var name: String
    /// Nil uses the specialization that was chosen at the class change.
    var spec: Int?
    var passives: [String: Int] = [:]
    /// Nil fills the slots with the newest skills, which also covers saves from before builds.
    var skills: [String]?
    /// Chosen upgrades of each skill, one for each step.
    var mods: [String: [String]] = [:]
}

struct BuildShelf: Codable, Equatable, Sendable {
    var active = 0
    var builds: [Build]
}

/// Ready-made builds. A starting point, and a way to play without reading the tree.
public enum BuildRecipe: String, CaseIterable, Identifiable, Sendable {
    case sweeper, slayer, ailment, tasks

    public var id: Self { self }

    public func title(_ heroClass: HeroClass) -> String {
        switch self {
        case .sweeper: "Pack Sweeper"
        case .slayer: "Boss Breaker"
        case .ailment: "\(heroClass.ailment.title) Master"
        case .tasks: "Task Power"
        }
    }

    public var detail: String {
        switch self {
        case .sweeper: "Wide skills that rush through normal floors."
        case .slayer: "Few heavy critical hits for bosses."
        case .ailment: "Many small hits that keep hurting."
        case .tasks: "Every real task lands a bigger strike."
        }
    }
}

extension Adventure {
    public static let buildLimit = 3
    static let slotLevels = [2, 5, 10, 20]
    public static let levelsPerUpgrade = 3
    public static var ranksToContinue: Int { HeroClass.parentRanks }
    public static var pointsToBranch: Int { HeroClass.branchPoints }

    private var shelf: BuildShelf { shelves[heroClass.rawValue] ?? BuildShelf(builds: [Build(name: "Build 1")]) }
    public var builds: [Build] { shelf.builds }
    public var activeBuild: Int { shelf.active }
    public var build: Build { shelf.builds[shelf.active] }

    mutating func changeBuild(_ change: (inout Build) -> Void) {
        var shelf = shelf
        change(&shelf.builds[shelf.active])
        shelves[heroClass.rawValue] = shelf
    }

    mutating func selectBuild(_ index: Int) {
        var shelf = shelf
        if index == shelf.builds.count, index < Self.buildLimit {
            // A new build starts as a copy of the specialization only.
            shelf.builds.append(Build(name: "Build \(index + 1)", spec: build.spec))
        }
        guard shelf.builds.indices.contains(index) else { return }
        shelf.active = index
        shelves[heroClass.rawValue] = shelf
    }

    // MARK: Passive tree

    /// Nil before the class change.
    public func specIndex(level: Int) -> Int? {
        level >= HeroClass.specLevel ? (specs[heroClass.rawValue] == nil ? nil : build.spec ?? specs[heroClass.rawValue]) : nil
    }

    public func passives(level: Int) -> [PassiveNode] { heroClass.passiveNodes(spec: specIndex(level: level)) }
    public func rank(_ node: PassiveNode) -> Int { build.passives[node.id] ?? 0 }
    public func freePassives(level: Int) -> Int { max(0, level - 1 - build.passives.values.reduce(0, +)) }

    /// The way to this node is open, whether or not a point is left.
    public func isOpen(_ node: PassiveNode) -> Bool {
        if node.parents.isEmpty {
            return node.spec == nil || build.passives.filter { !$0.key.hasPrefix("s") }.values.reduce(0, +) >= HeroClass.branchPoints
        }
        return node.parents.contains { (build.passives[$0] ?? 0) >= HeroClass.parentRanks }
    }

    public func canLearn(_ node: PassiveNode, level: Int) -> Bool {
        freePassives(level: level) > 0 && rank(node) < node.maxRank && isOpen(node) && passives(level: level).contains(node)
    }

    func passiveBonuses(level: Int) -> Bonuses {
        guard !build.passives.isEmpty else { return Bonuses() }
        return passives(level: level).reduce(Bonuses()) { total, node in
            let rank = rank(node)
            return rank == 0 ? total : total + node.bonuses * rank
        }
    }

    // MARK: Skills

    public func openSlots(level: Int) -> Int { Self.slotLevels.count { $0 <= level } }
    public static func levelForSlot(_ slot: Int) -> Int { slotLevels[slot] }
    public static var slotCount: Int { slotLevels.count }

    /// Skills in the order the hero prefers them.
    public func loadout(level: Int) -> [Skill] {
        let open = heroClass.unlockedSkills(level: level)
        let slots = openSlots(level: level)
        guard let chosen = build.skills else { return Array(open.suffix(slots)) }
        return Array(chosen.compactMap { name in open.first { $0.name == name } }.prefix(slots))
    }

    public func mods(of skill: Skill) -> [SkillMod] { (build.mods[skill.name] ?? []).compactMap(SkillMod.init) }

    /// Points count only for skills in a slot, so swapping a skill never wastes any.
    public func freeMods(level: Int) -> Int {
        max(0, level / Self.levelsPerUpgrade - loadout(level: level).reduce(0) { $0 + mods(of: $1).count })
    }

    /// Free upgrades that still fit in the chosen skills.
    public func usableMods(level: Int) -> Int {
        min(freeMods(level: level), loadout(level: level).reduce(0) { $0 + $1.tiers.count - mods(of: $1).count })
    }

    /// A step opens once the step before it has a choice. Changing a choice is free.
    public func canChoose(_ mod: SkillMod, for skill: Skill, level: Int) -> Bool {
        guard let tier = skill.tiers.firstIndex(where: { $0.contains(mod) }) else { return false }
        let chosen = mods(of: skill).count
        return tier < chosen || (tier == chosen && freeMods(level: level) > 0)
    }

    // MARK: Ready-made builds

    /// Tries thousands of combinations, so the app works it out in the background.
    public func recipe(_ recipe: BuildRecipe, level: Int) -> Build {
        var trial = self
        trial.changeBuild { $0 = Build(name: recipe.title(heroClass), spec: $0.spec, skills: []) }
        func score(_ hero: Adventure) -> Double {
            let all = hero.bonuses(level: level)
            let (floors, bosses) = (hero.damage(level: level), hero.bossDamage(level: level))
            return switch recipe {
            case .sweeper: floors * Double(100 + all.speed)
            case .slayer, .ailment: bosses
            case .tasks: bosses * pow(Double(100 + all.charge) / 100, 1.3)
            }
        }

        let wanted: [SkillMod] = switch recipe {
        case .sweeper: [.splinter, .lasting, .precise, .wide, .echo]
        case .slayer: [.heavy, .lasting, .precise, .slayer]
        case .ailment: [.splinter, .quick, .ailment, .slayer]
        case .tasks: [.quick, .precise, .slayer]
        }
        func addMod() {
            guard trial.freeMods(level: level) > 0 else { return }
            for skill in trial.loadout(level: level) {
                let step = trial.mods(of: skill).count
                guard step < skill.tiers.count, let mod = wanted.first(where: skill.tiers[step].contains) else { continue }
                trial.changeBuild { $0.mods[skill.name, default: []].append(mod.rawValue) }
                return
            }
        }

        // Fill the slots one at a time with whatever helps most.
        for _ in 0..<openSlots(level: level) {
            let options = heroClass.unlockedSkills(level: level).filter { !trial.loadout(level: level).contains($0) }.map { skill in
                var next = trial
                next.changeBuild {
                    $0.skills?.append(skill.name)
                    $0.mods[skill.name] = skill.tiers.compactMap { tier in wanted.first(where: tier.contains)?.rawValue }
                }
                return (skill, score(next))
            }
            guard let best = options.max(by: { $0.1 < $1.1 }) else { break }
            trial.changeBuild { $0.skills?.append(best.0.name) }
        }
        while trial.freeMods(level: level) > 0 {
            let before = trial.freeMods(level: level)
            addMod()
            if trial.freeMods(level: level) == before { break }
        }

        // Each point goes where it helps most, or toward a deeper node that helps more.
        let nodes = passives(level: level)
        while trial.freePassives(level: level) > 0 {
            let now = score(trial)
            var gains: [String: Double] = [:]
            for node in nodes.reversed() {
                var gain = 0.0
                if trial.rank(node) < node.maxRank {
                    var next = trial
                    next.changeBuild { $0.passives[node.id, default: 0] += 1 }
                    gain = score(next) - now
                }
                let deeper = nodes.filter { $0.parents.contains(node.id) && !trial.isOpen($0) }.compactMap { gains[$0.id] }.max() ?? 0
                // A keystone counts for the few points on the way to it.
                gains[node.id] = max(node.isKeystone && !trial.isOpen(node) ? gain / 4 : gain, trial.rank(node) < node.maxRank ? deeper * 0.9 : 0)
            }
            guard let best = nodes.filter({ trial.canLearn($0, level: level) }).max(by: { gains[$0.id] ?? 0 < gains[$1.id] ?? 0 }) else { break }
            // Two at a time where possible, which is quicker and ends up the same.
            let ranks = min(trial.freePassives(level: level), best.maxRank - trial.rank(best), 2)
            trial.changeBuild { $0.passives[best.id, default: 0] += ranks }
        }
        return trial.build
    }

    // MARK: Tapping

    /// Seconds of fighting that a tapped skill adds.
    static let tapSeconds = 3.0
    static let tapRest = 3.0

    public func tapReady(_ skill: Skill) -> Date { taps[skill.name] ?? .distantPast }
}

extension GameState {
    @discardableResult
    public mutating func learn(_ node: PassiveNode) -> Bool {
        guard let hero = adventure, hero.canLearn(node, level: level.level) else { return false }
        adventure?.changeBuild { $0.passives[node.id, default: 0] += 1 }
        return true
    }

    /// Gives every passive point back. Free, as often as the player likes.
    public mutating func resetPassives() { adventure?.changeBuild { $0.passives = [:] } }

    public mutating func selectBuild(_ index: Int) { adventure?.selectBuild(index) }

    /// Puts a skill last in the cast order, or takes it out.
    public mutating func toggleSkill(_ skill: Skill) {
        guard let hero = adventure, skill.level <= level.level else { return }
        var chosen = hero.loadout(level: level.level).map(\.name)
        if let index = chosen.firstIndex(of: skill.name) {
            chosen.remove(at: index)
        } else if chosen.count < hero.openSlots(level: level.level) {
            chosen.append(skill.name)
        } else {
            return
        }
        // Upgrades come along only as far as the points reach.
        adventure?.changeBuild { $0.skills = chosen }
        trimMods(of: skill)
    }

    private mutating func trimMods(of skill: Skill) {
        guard let hero = adventure else { return }
        let spent = hero.loadout(level: level.level).reduce(0) { $0 + hero.mods(of: $1).count }
        let over = spent - level.level / Adventure.levelsPerUpgrade
        guard over > 0 else { return }
        adventure?.changeBuild { $0.mods[skill.name] = $0.mods[skill.name]?.dropLast(over) }
    }

    /// Chooses an upgrade. Choosing the last one again takes it back.
    public mutating func choose(_ mod: SkillMod, for skill: Skill) {
        guard let hero = adventure, let tier = skill.tiers.firstIndex(where: { $0.contains(mod) }),
              hero.loadout(level: level.level).contains(skill), hero.canChoose(mod, for: skill, level: level.level) else { return }
        var chosen = hero.mods(of: skill)
        if tier == chosen.count { chosen.append(mod) }
        else if chosen[tier] != mod { chosen[tier] = mod }
        else if tier == chosen.count - 1 { chosen.removeLast() }
        adventure?.changeBuild { $0.mods[skill.name] = chosen.map(\.rawValue) }
    }

    /// Swaps the specialization of this build. Points in the old branch come back.
    public mutating func respecialize(_ index: Int) {
        guard let hero = adventure, let old = hero.specIndex(level: level.level), old != index,
              hero.heroClass.specializations.indices.contains(index) else { return }
        adventure?.changeBuild { build in
            build.spec = index
            build.passives = build.passives.filter { !$0.key.hasPrefix("s") }
        }
    }

    public mutating func use(_ recipe: BuildRecipe) {
        guard let build = adventure?.recipe(recipe, level: level.level) else { return }
        replaceBuild(with: build)
    }

    public mutating func replaceBuild(with build: Build) { adventure?.changeBuild { $0 = build } }

    /// A tap on a skill during a fight: a few extra seconds of fighting. It can't beat a boss that needs real tasks.
    public mutating func tap(_ skill: Skill, now: Date) -> [AdventureEvent]? {
        let level = level.level
        guard var hero = adventure, hero.activity.skill == nil, hero.loadout(level: level).contains(skill), hero.tapReady(skill) <= now else { return nil }
        hero.taps[skill.name] = now.addingTimeInterval(skill.cooldown * Adventure.tapRest)
        let events = hero.advance(Adventure.tapSeconds, level: level)
        adventure = hero
        return events
    }
}
