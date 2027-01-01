import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Manila")!; return c }()
private let start = cal.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 9))!

/// A hero at this level, with a specialization when the level allows one.
private func hero(_ heroClass: HeroClass, level: Int, spec: Int = 0) -> GameState {
    var s = GameState(today: DayKey(start, calendar: cal))
    s.chooseClass(heroClass, now: start, calendar: cal, seed: 7)
    let day = DayKey(start, calendar: cal).adding(-1, calendar: cal)
    while s.level.level < level { s.adventure!.days.append(HeroDay(day: day, trailChests: 10)) }
    s.specialize(spec)
    return s
}

@Test func treesAreWellFormed() {
    for heroClass in HeroClass.allCases {
        #expect(heroClass.skills.count == 7 && Set(heroClass.skills.map(\.name)).count == 7)
        let nodes = heroClass.passiveNodes(spec: 0) + heroClass.passiveNodes(spec: 1).filter { $0.spec != nil }
        #expect(nodes.count == 25 && Set(nodes.map(\.id)).count == 25 && Set(nodes.map(\.name)).count == 25)
        #expect(nodes.allSatisfy { node in !node.bonuses.summary.isEmpty && node.parents.allSatisfy { id in nodes.contains { $0.id == id } } })
        for skill in heroClass.skills { #expect(Set(skill.tiers.joined()).count == skill.tiers.joined().count) }
    }
}

@Test func passivePointsFollowTheTree() {
    var s = hero(.warrior, level: 30)
    let nodes = s.adventure!.passives(level: 30)
    func node(_ id: String) -> PassiveNode { nodes.first { $0.id == id }! }
    #expect(s.adventure!.freePassives(level: 30) == 29)
    let before = s.adventure!.power(level: 30)
    #expect(!s.adventure!.canLearn(node("0.0"), level: 30) && !s.adventure!.canLearn(node("s0.0"), level: 30))
    for _ in 0..<9 { s.learn(node("root")) }
    #expect(s.adventure!.rank(node("root")) == 5 && s.adventure!.power(level: 30) > before)
    for _ in 0..<5 { s.learn(node("0.0")) }
    #expect(s.adventure!.canLearn(node("s0.0"), level: 30) && s.adventure!.canLearn(node("0.1"), level: 30))
    #expect(!s.adventure!.canLearn(node("s0.5"), level: 30))
    for _ in 0..<8 { s.learn(node("s0.0")) }
    s.respecialize(1)
    #expect(s.adventure!.title(level: 30) == "Reaver" && s.adventure!.freePassives(level: 30) == 19)
    s.respecialize(0)
    s.resetPassives()
    #expect(s.adventure!.freePassives(level: 30) == 29 && s.adventure!.power(level: 30) == before)
}

@Test func skillsSlotsAndUpgrades() {
    var s = hero(.ranger, level: 9)
    let skills = HeroClass.ranger.skills
    #expect(s.adventure!.loadout(level: 9).map(\.name) == ["Snare Bomb", "Arrow Rain"])
    s.toggleSkill(skills[0]) // both slots are full
    #expect(!s.adventure!.loadout(level: 9).contains(skills[0]))
    s.toggleSkill(skills[1]); s.toggleSkill(skills[0])
    #expect(s.adventure!.loadout(level: 9) == [skills[2], skills[0]])
    #expect(s.adventure!.freeMods(level: 9) == 3)
    s.choose(.ailment, for: skills[0]) // the first step comes first
    #expect(s.adventure!.mods(of: skills[0]).isEmpty)
    for mod in [SkillMod.splinter, .ailment, .wide] { s.choose(mod, for: skills[0]) }
    #expect(s.adventure!.mods(of: skills[0]) == [.splinter, .ailment, .wide] && s.adventure!.freeMods(level: 9) == 0)
    s.choose(.quick, for: skills[0])
    #expect(s.adventure!.mods(of: skills[0]) == [.quick, .ailment, .wide])
    s.choose(.wide, for: skills[0])
    #expect(s.adventure!.freeMods(level: 9) == 1)
    s.choose(.heavy, for: skills[2])
    // Swapping a skill out and back can't create points.
    s.toggleSkill(skills[0]); s.toggleSkill(skills[1]); s.choose(.heavy, for: skills[1]); s.choose(.precise, for: skills[1])
    s.toggleSkill(skills[1]); s.toggleSkill(skills[0])
    #expect(s.adventure!.loadout(level: 9).reduce(0) { $0 + s.adventure!.mods(of: $1).count } <= 3)

    let blows = (0..<60).map { s.adventure!.blow(second: $0, level: 9) }
    #expect(blows.contains { $0.ailment != nil } && blows.contains { $0.skill == skills[0] })
}

@Test func buildsAreKeptApartAndSaved() throws {
    var s = hero(.mage, level: 40)
    s.use(.ailment)
    let first = s.adventure!.build
    #expect(first.name == "Burn Master" && s.adventure!.freePassives(level: 40) == 0)
    s.selectBuild(1)
    #expect(s.adventure!.builds.count == 2 && s.adventure!.freePassives(level: 40) == 39)
    s.selectBuild(2); s.selectBuild(3)
    #expect(s.adventure!.builds.count == 3 && s.adventure!.activeBuild == 2)
    s.selectBuild(0)
    #expect(s.adventure!.build == first)
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
    s.chooseClass(.monk, now: start, calendar: cal)
    #expect(s.adventure!.builds.count == 1)
}

@Test func tappingHelpsALittle() {
    var s = hero(.engineer, level: 12)
    let skill = s.adventure!.loadout(level: 12)[0]
    let before = s.adventure!.progress
    #expect(s.tap(skill, now: start) != nil)
    #expect(s.adventure!.progress > before)
    #expect(s.tap(skill, now: start.addingTimeInterval(5)) == nil)
    #expect(s.tap(skill, now: start.addingTimeInterval(60)) != nil)
    // A boss that needs real tasks stays put.
    s.adventure!.floor = 60
    s.adventure!.progress = 0
    #expect(s.tap(skill, now: start.addingTimeInterval(120)) != nil)
    #expect(s.adventure!.floor == 60 && s.adventure!.progress == 0)
}

/// Every ready-made build has to be best or close to it at its own job, and none may be useless elsewhere.
@Test(arguments: HeroClass.allCases) func everyClassHasSeveralGoodBuilds(heroClass: HeroClass) {
    do {
        for spec in 0...1 {
            for level in [30, 60, 100] {
                let plain = hero(heroClass, level: level, spec: spec)
                let none = plain.adventure!
                var floors: [BuildRecipe: Double] = [:], bosses: [BuildRecipe: Double] = [:], strikes: [BuildRecipe: Double] = [:]
                for recipe in BuildRecipe.allCases {
                    var s = plain
                    s.use(recipe)
                    let a = s.adventure!
                    #expect(a.freePassives(level: level) == 0)
                    floors[recipe] = a.damage(level: level) * Double(100 + a.bonuses(level: level).speed) / (none.damage(level: level) * Double(100 + none.bonuses(level: level).speed))
                    bosses[recipe] = a.bossDamage(level: level) / none.bossDamage(level: level)
                    strikes[recipe] = bosses[recipe]! * Double(100 + a.bonuses(level: level).charge) / Double(100 + none.bonuses(level: level).charge)
                }
                // Each leads at its own job, give or take, and all of them beat spending nothing by far.
                let best = (floors.values.max()!, bosses.values.max()!, strikes.values.max()!)
                #expect(floors[.sweeper]! == best.0 && bosses[.slayer]! >= best.1 * 0.85)
                #expect(bosses[.ailment]! >= best.1 * 0.6 && strikes[.tasks]! >= best.2 * 0.8, "\(heroClass) \(spec) \(level)")
                #expect(floors.values.min()! > 1.4 && bosses.values.min()! > 2)
            }
        }
    }
}

/// Every keystone has a price, but a build around it has to keep up with the ready-made boss build.
@Test(arguments: HeroClass.allCases) func keystonesAreWorthIt(heroClass: HeroClass) {
    let level = 60
    for spec in 0...1 {
        var s = hero(heroClass, level: level, spec: spec)
        s.use(.slayer)
        let best = s.adventure!
        var trial = best
        trial.changeBuild {
            $0.passives = ["root": 5, "0.0": 5, "s\(spec).0": 4, "s\(spec).1": 4, "s\(spec).3": 4, "s\(spec).5": 1]
        }
        while trial.freePassives(level: level) > 0 {
            let now = trial
            let options = now.passives(level: level).filter { now.canLearn($0, level: level) }.map { node in
                var next = now
                let ranks = min(3, node.maxRank - now.rank(node), now.freePassives(level: level))
                next.changeBuild { $0.passives[node.id, default: 0] += ranks }
                return next
            }
            trial = options.max { $0.bossDamage(level: level) < $1.bossDamage(level: level) }!
        }
        #expect(trial.build.passives["s\(spec).5"] == 1)
        #expect(trial.bossDamage(level: level) > best.bossDamage(level: level) * 0.7, "\(heroClass) \(spec)")
    }
}
