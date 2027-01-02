import FitUpCore
import SwiftUI

/// Plays the sounds of the fight while its picture is on the screen.
struct FightSounds: ViewModifier {
    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var showing = false

    /// Moments within each second when something can sound, in step with the picture.
    private enum Moment: Double, CaseIterable {
        case foe = 0.15, attack = 0.52, skill = 0.6, critical = 0.72
    }

    /// Which enemy the hero stands in front of.
    private struct Enemy: Equatable {
        let inTower: Bool
        let inStory: Bool
        let floor: Int
        let number: Int
        let isDragon: Bool
        /// Gets its own arrival and defeat.
        let isSpecial: Bool

        init(_ hero: Adventure) {
            inTower = hero.inTower
            inStory = hero.inStory
            floor = hero.inTower ? hero.towerFloor : hero.floor
            number = hero.isBossFight ? 0 : Int(hero.fightProgress * Double(Adventure.enemiesPerFloor))
            isDragon = hero.enemy.isDragon
            isSpecial = isDragon || (hero.isBossFight && !inTower)
        }

        /// False after a new run or a walk into the tower.
        func comes(after other: Enemy) -> Bool {
            inTower == other.inTower && inStory == other.inStory && (floor, number) > (other.floor, other.number)
        }
    }

    func body(content: Content) -> some View {
        content
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                showing = true
                defer { showing = false }
                await SoundPlayer.shared.prepare()
                await follow()
            }
            .onChange(of: store.state.adventure?.chestCount ?? 0) { old, new in
                // The other tabs stay quiet. What is inside stays a surprise until the chest is opened.
                if showing, new > old { SoundPlayer.shared.playFight("loot", volume: 0.9, always: true) }
            }
    }

    private func follow() async {
        var last: Enemy?
        while !Task.isCancelled {
            let now = Date.now.timeIntervalSinceReferenceDate
            let second = now.rounded(.down)
            let (moment, time) = Moment.allCases.map { ($0, second + $0.rawValue) }.first { $0.1 > now + 0.01 }
                ?? (.foe, second + 1 + Moment.foe.rawValue)
            try? await Task.sleep(for: .seconds(time - now))
            guard !Task.isCancelled else { return }
            // Worked out for the planned time, so a late wake-up can't slip into the next second.
            last = play(moment, at: Date(timeIntervalSinceReferenceDate: time + 0.001), last: last)
        }
    }

    /// Returns the enemy of this moment, or nil while the hero is gathering.
    private func play(_ moment: Moment, at date: Date, last: Enemy?) -> Enemy? {
        let sounds = SoundPlayer.shared
        let level = store.state.level.level
        guard let hero = store.state.adventure(at: date, level: level) else { return nil }
        let second = Int(date.timeIntervalSinceReferenceDate)

        if let job = hero.activity.skill {
            if moment == .critical { sounds.playFight("gather-\(job.rawValue)-\(take(second))", volume: 0.5) }
            return nil
        }

        let enemy = Enemy(hero)
        if let last, enemy != last, enemy.comes(after: last) {
            // Every enemy in the tower is a boss, so only dragons are special there.
            sounds.playFight(last.isDragon ? "fall-dragon" : last.isSpecial ? "fall-boss" : "fall-\(take(second))",
                             volume: last.isSpecial ? 1 : 0.5, always: last.isSpecial)
            if enemy.isSpecial { sounds.playFight(enemy.isDragon ? "boss-dragon" : "boss", volume: 0.9, always: true) }
        }

        // Nobody hits anything on the way to the next enemy.
        guard hero.isStuck(level: level) || BattleScene.fight(hero) >= BattleScene.walkPart(hero)
            || store.isTapped(hero, time: date.timeIntervalSinceReferenceDate) else { return enemy }
        let blow = store.blow(hero, second: second, level: level)
        switch moment {
        case .foe:
            if blow.monsterAttacks, blow.taken != nil { sounds.playFight("foe-\(hero.enemy.attack)", volume: 0.4) }
        case .attack:
            // No damage while the hero is down.
            if blow.skill == nil, !blow.damage.isEmpty { sounds.playFight("hit-\(hero.heroClass.rawValue)-\(take(second))", volume: 0.6) }
        case .skill:
            if let skill = blow.skill { sounds.playFight("skill-\(skill.effect)", volume: 0.7) }
        case .critical:
            if blow.isCritical { sounds.playFight(SoundEffect.crit.rawValue, volume: 0.7) }
        }
        return enemy
    }

    /// One of three takes, never the same twice in a row.
    private func take(_ second: Int) -> Int { second % 3 + 1 }
}
