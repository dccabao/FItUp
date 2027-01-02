import FitUpCore
import SwiftUI

/// Turns pixel art into images once and keeps them.
@MainActor
enum PixelCache {
    private struct HeroKey: Hashable { let look: HeroLook, pose: HeroPose, job: LifeSkill?, shine: Bool }
    private struct EnemyKey: Hashable { let kind: EnemyKind, frame: Int, style: EnemyArt.Style }
    private struct ItemKey: Hashable { let kind: ItemKind, look: GearLook, heroClass: HeroClass, glow: Int }
    private struct NumberKey: Hashable { let text: String, style: NumberArt.Style }
    private static var images: [AnyHashable: Image] = [:]

    static func hero(_ look: HeroLook, _ pose: HeroPose, job: LifeSkill? = nil, shine: Bool = false) -> Image {
        image(HeroKey(look: look, pose: pose, job: job, shine: shine)) { HeroArt.image(look, pose, job: job, shine: shine) }
    }

    static func number(_ text: String, _ style: NumberArt.Style) -> (image: Image, size: CGSize) {
        let art = NumberArt.image(text, style)
        return (image(NumberKey(text: text, style: style)) { art }, CGSize(width: art.width, height: art.height))
    }

    static var burst: Image { image("burst") { NumberArt.burst } }

    static func item(_ item: Item, for heroClass: HeroClass, glow: Int = 0) -> Image {
        image(ItemKey(kind: item.kind, look: item.look, heroClass: heroClass, glow: glow)) {
            HeroArt.icon(item.kind, item.look, heroClass, glow: glow)
        }
    }

    static func goods(_ material: Material) -> Image { image(material) { GoodsArt.image(material) } }
    static func goods(_ brew: Brew) -> Image { image(brew) { GoodsArt.image(brew) } }
    static func goods(_ gem: GemKind) -> Image { image(gem) { GoodsArt.image(gem) } }
    static var essence: Image { image("essence") { GoodsArt.essence } }

    static func chest(open: Bool) -> Image { image(open ? "open chest" : "chest") { HeroArt.chest(open: open) } }

    static func job(_ job: LifeSkill) -> Image { image(job) { JobArt.image(job) } }

    static func enemy(_ kind: EnemyKind, frame: Int = 0, style: EnemyArt.Style = .normal) -> Image {
        image(EnemyKey(kind: kind, frame: frame, style: style)) {
            EnemyArt.image(kind, frame: frame, style: style)
        }
    }

    private static func image(_ key: some Hashable, _ draw: () -> PixelImage) -> Image {
        if let found = images[key] { return found }
        if images.count > 300 { images = [:] }
        let art = draw()
        let cgImage = CGImage(
            width: art.width, height: art.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: art.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: CGDataProvider(data: Data(art.rgba) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        let image = Image(decorative: cgImage, scale: 1).interpolation(.none)
        images[key] = image
        return image
    }
}

/// The hero standing still, cropped to the body.
struct HeroPortrait: View {
    let look: HeroLook
    var pose = HeroPose.idle

    var body: some View {
        Canvas { context, size in
            // The body sits in this part of the picture.
            let crop = CGRect(x: 3, y: 1, width: 34, height: 35)
            let pixel = min(size.width / crop.width, size.height / crop.height)
            context.draw(PixelCache.hero(look, pose), in: CGRect(
                x: size.width / 2 - crop.midX * pixel, y: size.height - crop.maxY * pixel,
                width: CGFloat(HeroArt.width) * pixel, height: CGFloat(HeroArt.height) * pixel))
        }
        .background(Color.track, in: .rect(cornerRadius: 14))
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}

extension Adventure {
    /// Counts every monster of a run, so the scene can tell them apart.
    var enemyNumber: Int {
        (inTower ? towerFloor : floor) * Self.enemiesPerFloor + (isBossFight ? 0 : Int(fightProgress * Double(Self.enemiesPerFloor)))
    }
}

/// The fight, drawn from the real progress of the run.
struct BattleScene: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size = CGSize(width: 104, height: 52)
    private static let ground: CGFloat = 46

    @State private var crits = 0

    var body: some View {
        let level = store.state.level.level
        TimelineView(.animation(minimumInterval: reduceMotion ? 2 : 1 / 12)) { timeline in
            Canvas { context, size in
                guard let hero = store.state.adventure(at: timeline.date, level: level) else { return }
                context.scaleBy(x: size.width / Self.size.width, y: size.height / Self.size.height)
                draw(hero, level: level, stuck: hero.isStuck(level: level), time: timeline.date.timeIntervalSinceReferenceDate, in: context)
            }
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityHidden(true)
        .sensoryFeedback(.impact(weight: .medium), trigger: crits)
        .modifier(FightSounds())
        .task(id: reduceMotion) {
            // Buzzes on critical hits. It stops when the Hero tab is closed.
            while !Task.isCancelled, !reduceMotion {
                let now = Date.now.timeIntervalSinceReferenceDate
                let hit = now.rounded(.down) + 0.72
                try? await Task.sleep(for: .seconds(hit > now ? hit - now : hit + 1 - now))
                guard !Task.isCancelled, landsCritical(at: .now) else { continue }
                crits += 1
            }
        }
    }

    private func landsCritical(at date: Date) -> Bool {
        let level = store.state.level.level
        guard let hero = store.state.adventure(at: date, level: level), hero.activity.skill == nil,
              hero.isStuck(level: level) || Self.fight(hero) >= Self.walkPart(hero) || store.isTapped(hero, time: date.timeIntervalSinceReferenceDate)
        else { return false }
        return blow(hero, second: Int(date.timeIntervalSinceReferenceDate), level: level).isCritical
    }

    private func blow(_ hero: Adventure, second: Int, level: Int) -> Blow { store.blow(hero, second: second, level: level) }

    /// The first part of each enemy is the walk to it.
    static func walkPart(_ hero: Adventure) -> Double { hero.isBossFight ? 0.1 : 0.3 }

    /// How far into the current enemy, from 0 to 1.
    static func fight(_ hero: Adventure) -> Double {
        (hero.fightProgress * (hero.isBossFight ? 1 : Double(Adventure.enemiesPerFloor))).truncatingRemainder(dividingBy: 1)
    }

    private func draw(_ hero: Adventure, level: Int, stuck: Bool, time: Double, in context: GraphicsContext) {
        if let job = hero.activity.skill { return drawJob(job, hero: hero, time: time, in: context) }

        let fight = Self.fight(hero)
        let walkPart = Self.walkPart(hero)
        // Real health of both sides in a boss fight.
        let moment = hero.moment(at: time, level: level)
        let walked = stuck || store.isTapped(hero, time: time) ? 1 : min(1, fight / walkPart)
        let walking = walked < 1
        let down = moment.isDown && !walking
        let steps = Double(hero.enemyNumber) + walked
        let gap: CGFloat = 64

        let beat = reduceMotion || walking ? 0 : time.truncatingRemainder(dividingBy: 1)
        let blow = blow(hero, second: Int(time), level: level)
        var context = context
        if blow.isCritical, !walking, (0.72..<0.9).contains(beat) {
            context.translateBy(x: Int(time * 12) % 2 == 0 ? 1 : -1, y: 0)
        }
        backdrop(hero.area, distance: reduceMotion ? 0 : steps * gap, in: context)

        // A miss still shows the attack, but the hero doesn't flinch.
        let hitsBack = !walking && !reduceMotion && blow.monsterAttacks && (0.15..<0.4).contains(beat)
        // The build decides which skill is cast in which second.
        let skill = walking || reduceMotion || down ? nil : blow.skill
        let casting = skill != nil
        let pose: HeroPose = if down { .hurt }
            else if walking { Int(time * 6) % 2 == 0 ? .walk : .idle }
            else if hitsBack, blow.taken != nil { .hurt }
            else if casting { .win }
            // A slow weapon rests in some seconds, and a fast one strikes twice in others.
            else if !blow.isMiss, blow.damage.isEmpty { beat < 0.25 ? .idle : .breathe }
            else if blow.damage.count > 1, (0.4..<0.5).contains(beat) || (0.6..<0.7).contains(beat) { .windup }
            else if blow.damage.count > 1, (0.5..<0.6).contains(beat) { .strike }
            else if (0.5..<0.7).contains(beat) { .windup }
            else if (0.7..<0.9).contains(beat) { .strike }
            else { beat < 0.25 ? .idle : .breathe }
        // Where the enemy stands. Every melee weapon reaches about 42 pixels when the hero lunges.
        // Packs stand closer, so the last one still fits in the picture.
        let pack = hero.packSize
        let near: CGFloat = hero.isBossFight ? 62 : pack == 5 ? 50 : pack == 3 ? 56 : 64
        let swing = hitsBack ? sin((beat - 0.15) / 0.25 * .pi) : 0
        let look = hero.look
        // Strong glow pulses twice a second.
        let shine = look.shimmers && !reduceMotion && Int(time * 4) % 2 == 0
        let enemyHit = down || blow.damage.isEmpty ? false : casting ? beat >= 0.6 && Int(beat * 12) % 2 == 0 : look.heroClass.isRanged ? (0.82..<0.95).contains(beat) : (0.72..<0.88).contains(beat)
        if down {
            // Lies on the back until the next try, on top of the cape and wings. They would reach below the picture.
            var body = look
            body.gear[.cape] = nil
            body.gear[.wings] = nil
            var fallen = context
            fallen.translateBy(x: 24, y: Self.ground - 6)
            fallen.rotate(by: .degrees(-90))
            fallen.draw(PixelCache.hero(body, pose), in: CGRect(
                x: -18, y: -18, width: CGFloat(HeroArt.width), height: CGFloat(HeroArt.height)))
        } else {
            draw(PixelCache.hero(look, pose, shine: shine), x: pose == .strike && !look.heroClass.isRanged ? near - 42 : 6, in: context)
        }

        let kind = hero.enemy
        let body = EnemyArt.size(kind)
        var (x, y) = (near + gap * (1 - walked) + (enemyHit ? 2 : 0), Self.ground - body.height + 1)
        if kind.flies { y -= 10 + (reduceMotion ? 0 : sin(time * 4)) }
        switch kind.attack {
        case .lunge: x -= 16 * swing
        case .hop: (x, y) = (x - 16 * swing, y - 12 * swing)
        case .swoop: (x, y) = (x - 20 * swing, y + 6 * swing)
        case .throwing, .breath: x -= 3 * swing
        }
        if let story = moment.story, !walking {
            // Leans back before a heavy strike.
            if story.isWindingUp, !hitsBack { x += CGFloat(4 - story.nextHit) }
            drawSigns(story, boss: CGPoint(x: x, y: y), in: context)
        }
        // The front ones of a pack fall first, and the rest step up.
        let health = hero.isBossFight ? moment.boss : 1 - (max(fight, walkPart) - walkPart) / (1 - walkPart)
        let standing = health * Double(pack)
        let alive = max(1, Int(standing.rounded(.up)))
        let spacing = min(pack == 5 ? 10 : 15, (Self.size.width - 2 - near - body.width) / CGFloat(max(1, pack - 1)))
        // Right after one falls, its place is empty for a moment.
        let stepUp = alive < pack ? spacing * max(0, 1 - (Double(alive) - standing) / 0.25) : 0
        for member in (0..<alive).reversed() {
            let front = member == 0
            let hit = enemyHit && (front || (skill != nil && blow.hitsPack))
            // Members stand a little apart in depth and don't move in step.
            let spot = CGPoint(x: (front ? x : near + gap * (1 - walked) + spacing * CGFloat(member)) + stepUp, y: (front ? y : Self.ground - body.height + 1 - (kind.flies ? 10 : 0)) - CGFloat(member % 2) * 2)
            drawMonster(kind, at: spot, size: body, frame: reduceMotion ? 0 : (Int(time * 2) + member) % 2, hit: hit,
                        rise: kind.risesAgain && !walking && !reduceMotion ? fight : nil, in: context)
        }
        if hitsBack { drawShot(kind, from: CGPoint(x: x, y: y + body.height * 0.4), flown: (beat - 0.15) / 0.25, in: context) }

        if let skill {
            SkillArt.draw(skill.effect, at: CGPoint(x: near + body.width / 2, y: y + body.height / 2), ground: Self.ground, beat: beat, in: context)
        }

        // The first shot of a fast weapon leaves sooner.
        let shot = beat < 0.65 ? 0.5 : 0.7
        if look.heroClass.isRanged, pose == .strike, (beat - shot) < 0.12 {
            let magic = look.heroClass == .mage
            let flown = (beat - shot) / 0.12
            // From the bow or staff down to the body, so a low slime is not shot over.
            let target = kind.flies ? 15 : min(body.height * 0.45, 13)
            context.fill(
                Path(CGRect(x: 38 + (near - 38) * flown, y: Self.ground - 13 + (13 - target) * flown, width: magic ? 4 : 8, height: magic ? 4 : 1)),
                with: .color(magic ? .purple : .white))
        }

        guard !walking else { return }
        let barWidth: CGFloat = hero.isBossFight ? 36 : 22
        let bar = CGRect(x: near + (body.width - barWidth) / 2, y: 4, width: barWidth, height: 3)
        context.fill(Path(bar), with: .color(.black.opacity(0.5)))
        context.fill(Path(CGRect(x: bar.minX, y: bar.minY, width: bar.width * health, height: bar.height)), with: .color(.red))
        if hero.isBossFight {
            let own = CGRect(x: 6, y: 4, width: 36, height: 3)
            context.fill(Path(own), with: .color(.black.opacity(0.5)))
            context.fill(Path(CGRect(x: own.minX, y: own.minY, width: own.width * moment.hero, height: own.height)), with: .color(.green))
            // The shield lies on top of the health.
            context.fill(Path(CGRect(x: own.minX, y: own.minY, width: own.width * min(1, moment.shield), height: 1)), with: .color(.cyan))
        }
        drawNumbers(blow, previous: self.blow(hero, second: Int(time) - 1, level: level), beat: reduceMotion ? 0.8 : beat,
                    over: CGPoint(x: near + body.width / 2, y: max(14, y)),
                    others: (1..<max(1, alive)).map { near + body.width / 2 + spacing * CGFloat($0) }, in: context)
    }

    /// The mile sign in the golem's back, the two signposts, and a warning before a heavy strike.
    private func drawSigns(_ story: StoryMoment, boss: CGPoint, in context: GraphicsContext) {
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ hex: UInt32) {
            context.fill(Path(CGRect(x: x, y: y, width: width, height: height)), with: .color(Color(hex: hex)))
        }
        func sign(_ x: CGFloat, top: CGFloat, bottom: CGFloat, width: CGFloat, color: UInt32) {
            box(x + width / 2 - 1, top, 2, bottom - top, 0x8A5A35)
            box(x - 1, top, width + 2, 7, 0x1B1830)
            box(x, top + 1, width, 5, color)
            box(x + 2, top + 3, width - 4, 1, 0x1B1830)
        }
        sign(boss.x + 11, top: boss.y - 9, bottom: boss.y + 4, width: 13, color: 0xB9BDCE)
        if story.banner { sign(48, top: Self.ground - 15, bottom: Self.ground + 1, width: 8, color: 0xFF6B5E) }
        if story.ward { sign(94, top: Self.ground - 15, bottom: Self.ground + 1, width: 8, color: 0x6CB2FF) }
        if story.isWindingUp {
            box(53, 15, 4, 11, 0x1B1830)
            box(54, 16, 2, 5, 0xFFE14D)
            box(54, 23, 2, 2, 0xFFE14D)
        }
    }

    /// `rise` is how far into the fight, for monsters that go down once and come back.
    private func drawMonster(
        _ kind: EnemyKind, at spot: CGPoint, size: (width: Double, height: Double), frame: Int, hit: Bool, rise: Double?, in context: GraphicsContext
    ) {
        var (monster, y, down) = (context, spot.y, false)
        // Sinks into the snow until only the head shows, then climbs out again.
        if let rise, (0.6..<0.72).contains(rise) {
            down = true
            monster.clip(to: Path(CGRect(x: 0, y: 0, width: Self.size.width, height: Self.ground + 1)))
            y += (size.height * 0.6 * min(1, (rise - 0.6) / 0.02, (0.72 - rise) / 0.05)).rounded()
        }
        monster.draw(PixelCache.enemy(kind, frame: frame, style: hit && !down ? .hurt : .normal),
                     in: CGRect(x: spot.x, y: y, width: size.width, height: size.height))
    }

    /// Damage jumps off the target, arcs and fades. Numbers live for most of a second, so they can run into the next beat.
    private func drawNumbers(_ blow: Blow, previous: Blow, beat: Double, over target: CGPoint, others: [CGFloat], in context: GraphicsContext) {
        func number(_ text: String, _ style: NumberArt.Style, x: CGFloat, y: CGFloat, age: Double, scale: CGFloat = 1, pop: CGFloat = 0.8, drift: CGFloat = 8, burst: Bool = true) {
            guard (0..<0.8).contains(age) else { return }
            let life = age / 0.8
            let art = PixelCache.number(text, style)
            // Up fast, then down, and sideways all the way.
            let rise = reduceMotion ? 4 : 30 * life * (1 - life) * 1.6
            // Starts big and snaps to its size.
            let size = scale * (reduceMotion ? 1 : 1 + pop * max(0, 1 - age / 0.12))
            // Stays inside the picture, star included.
            let halfHeight = (style == .critical ? 21 * 0.8 : art.size.height) * size / 2
            let center = CGPoint(x: min(x + (reduceMotion ? 0 : drift * life), Self.size.width - art.size.width * size / 2), y: max(halfHeight, y - rise))
            var layer = context
            layer.opacity = reduceMotion ? 1 : min(1, (1 - life) * 2.5)
            if style == .critical, burst {
                layer.draw(PixelCache.burst, in: CGRect(
                    x: center.x - 15.5 * size * 0.8, y: center.y - 10.5 * size * 0.8, width: 31 * size * 0.8, height: 21 * size * 0.8))
            }
            layer.draw(art.image, in: CGRect(
                x: center.x - art.size.width * size / 2, y: center.y - art.size.height * size / 2,
                width: art.size.width * size, height: art.size.height * size))
        }

        for (blow, late) in [(previous, 1.0), (blow, 0.0)] {
            if reduceMotion, late > 0 { continue }
            // Low and behind, so it never covers a hit.
            if let ailment = blow.ailment {
                number(NumberArt.text(ailment), .ailment, x: target.x + 14, y: min(target.y + 22, Self.ground), age: beat + late - 0.35, scale: 0.9, pop: 0.2, drift: 4)
            }
            if blow.isMiss {
                number("MISS", .miss, x: target.x, y: target.y + 2, age: beat + late - 0.72)
            } else if blow.skill != nil {
                let hitsPack = blow.hitsPack && !others.isEmpty
                if hitsPack {
                    // One number on each of the pack, in two rows so neighbors don't cover each other.
                    for (index, x) in ([target.x] + others).enumerated() {
                        number(NumberArt.text(blow.damage[index % blow.damage.count]), .normal, x: x, y: target.y + (index % 2 == 0 ? 8 : -1),
                               age: beat + late - 0.6 - Double(index) * 0.05, pop: 0.2, drift: 2)
                    }
                } else if blow.damage.count > 1 {
                    for (index, damage) in blow.damage.enumerated() {
                        number(NumberArt.text(damage), .normal, x: target.x - 6 + CGFloat(index * 6), y: target.y + CGFloat(index * 2),
                               age: beat + late - 0.6 - Double(index) * 0.1, drift: CGFloat(index * 6 - 6))
                    }
                }
                // The sum sits on top of the small hits.
                number(NumberArt.text(blow.damage.reduce(0, +)), blow.isCritical ? .critical : .total, x: target.x, y: target.y - (hitsPack ? 14 : 6),
                       age: beat + late - 0.88, scale: 1.4, drift: 0)
            } else {
                for (index, damage) in blow.damage.reversed().enumerated() {
                    // The first of two hits lands a bit sooner, and its number stands a bit to the side.
                    number(NumberArt.text(damage), blow.isCritical ? .critical : .normal, x: target.x - CGFloat(index * (blow.isCritical ? 16 : 9)), y: target.y + 2 - CGFloat(index * (blow.isCritical ? 9 : 5)),
                           age: beat + late - 0.72 + 0.2 * Double(index), scale: blow.isCritical ? 1.5 : 1, burst: index == 0)
                }
            }
            if blow.monsterAttacks {
                // Zero means the shield took all of it, and its bar shows that.
                if blow.taken != 0 {
                    number(blow.taken.map(NumberArt.text) ?? "DODGE", blow.taken == nil ? .miss : .taken, x: 24, y: 18, age: beat + late - 0.3, drift: -8)
                }
                if blow.isBlocked { number("BLOCK", .miss, x: 24, y: 28, age: beat + late - 0.3, drift: 4) }
            }
            if let healed = blow.healed { number(NumberArt.text(healed), .healed, x: 24, y: 16, age: beat + late - 0.5, drift: 0) }
        }
    }

    /// Thrown fire and dragon breath.
    private func drawShot(_ kind: EnemyKind, from mouth: CGPoint, flown: Double, in context: GraphicsContext) {
        switch kind.attack {
        case .lunge, .hop, .swoop: break
        case .throwing:
            let center = CGPoint(x: mouth.x - 30 * flown, y: mouth.y - 8 * sin(flown * .pi))
            context.fill(Path(CGRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)), with: .color(.orange))
            context.fill(Path(CGRect(x: center.x - 1, y: center.y - 1, width: 2, height: 2)), with: .color(.yellow))
        case .breath:
            let colors: [Color] = switch kind {
            case .frostDragon: [.cyan, .white]
            case .graveDragon: [.purple, .mint]
            case .mossDragon: [.green, .yellow]
            default: [.orange, .yellow]
            }
            // A cone of blocks that widens toward the hero.
            for column in 0..<Int(11 * flown) {
                let rows = 1 + column / 3
                let top = mouth.y + CGFloat(column) * 0.6 - CGFloat(rows - 1) * 1.5
                for row in 0..<rows {
                    // Stays above the road.
                    let y = min(top + CGFloat(row) * 3, Self.ground - 3)
                    context.fill(Path(CGRect(x: mouth.x - 3 - CGFloat(column) * 3, y: y, width: 3, height: 3)),
                                 with: .color(colors[(column + row) % 2]))
                }
            }
        }
    }

    private func drawJob(_ job: LifeSkill, hero: Adventure, time: Double, in context: GraphicsContext) {
        backdrop(.forest, distance: 0, in: context)
        let beat = reduceMotion ? 0 : time.truncatingRemainder(dividingBy: 1)
        let pose: HeroPose = (0.4..<0.7).contains(beat) ? .windup : (0.7..<0.95).contains(beat) ? .strike : .idle
        let hit = (0.7..<0.8).contains(beat)
        let art = JobArt.size(job)
        context.draw(PixelCache.job(job), in: CGRect(
            // Only what gets struck shakes.
            x: (job == .logging ? 52 : 54) + (hit && Self.chips(job) != nil ? 1 : 0), y: Self.ground - art.height + 1, width: art.width, height: art.height))
        draw(PixelCache.hero(hero.look, pose, job: job), x: pose == .strike ? (job == .logging ? 21 : 16) : 10, in: context)
        if job == .smelting, !reduceMotion {
            // Smoke from the chimney.
            for puff in 0..<3 {
                let age = (time / 2 + Double(puff) / 3).truncatingRemainder(dividingBy: 1)
                context.fill(Path(CGRect(x: 63 + 3 * sin(age * 5), y: Self.ground - 16 - 18 * age, width: 3, height: 3)), with: .color(.white.opacity(0.5 * (1 - age))))
            }
        }
        guard (0.7..<1).contains(beat), let color = Self.chips(job) else { return }
        let flight = (beat - 0.7) / 0.3
        if job == .fishing {
            // A fish jumps out of the pond and falls back in.
            let jump = 4 * flight * (1 - flight)
            var air = context
            air.clip(to: Path(CGRect(x: 0, y: 0, width: 104, height: Self.ground - 3)))
            air.draw(PixelCache.goods(.fish), in: CGRect(x: 60 + 4 * flight, y: Self.ground - 4 - 18 * jump, width: 12, height: 12))
        }
        // Chips fly off.
        let start = switch job {
        case .logging: CGPoint(x: 62, y: Self.ground - 8)
        case .fishing: CGPoint(x: 66, y: Self.ground - 5)
        default: CGPoint(x: 58, y: Self.ground - 14)
        }
        for chip in 0..<3 {
            let side = CGFloat(chip - 1) * 6 - 4
            let up = 14 * flight * (1.2 - flight) + CGFloat(chip) * 2
            context.fill(Path(CGRect(x: start.x + side * flight, y: start.y - up, width: 2, height: 2)),
                         with: .color(color))
        }
    }

    private static func chips(_ job: LifeSkill) -> Color? {
        switch job {
        case .logging, .woodworking, .leatherworking: .brown
        case .mining, .fishing: .cyan
        case .harvesting: .green
        case .smelting: .orange
        case .skinning, .weaving, .weaponsmithing, .armoring, .jewelcrafting, .cooking, .alchemy: nil
        }
    }

    private func draw(_ hero: Image, x: CGFloat, in context: GraphicsContext) {
        context.draw(hero, in: CGRect(
            x: x, y: Self.ground - CGFloat(HeroArt.height) + 2, width: CGFloat(HeroArt.width), height: CGFloat(HeroArt.height)))
    }

    /// Far hills move slower than the road, which gives the scroll some depth.
    private func backdrop(_ area: Area, distance: Double, in context: GraphicsContext) {
        let (sky, far, near, road): (UInt32, UInt32, UInt32, UInt32) = switch area {
        case .forest: (0x2C3E63, 0x2A4A6B, 0x24506A, 0x2F7A57)
        case .crypt: (0x1E1A33, 0x2A2546, 0x352F57, 0x4A4560)
        case .north: (0x34507A, 0x6C8DB4, 0x9DB9D6, 0xE3EEF7)
        case .volcano: (0x3A1A28, 0x54222B, 0x3B1F29, 0x6B3A33)
        }
        context.fill(Path(CGRect(origin: .zero, size: Self.size)), with: .color(Color(hex: sky)))
        hills(color: far, shift: distance * 0.2, base: 20, seed: area.rawValue + 3, in: context)
        hills(color: near, shift: distance * 0.5, base: 9, seed: area.rawValue, in: context)

        // Things along the way: bushes, gravestones, icicle rocks or lava vents
        let first = Int(distance * 0.8 / 31)
        for number in first...(first + 4) {
            let x = Double(number * 31 + number * 11 % 9) - distance * 0.8
            let height = CGFloat(7 + number * 5 % 4)
            let (body, top): (UInt32, UInt32) = switch area {
            case .forest: (0x1F5B45, 0x3F9A52)
            case .crypt: (0x5B5772, 0x7C7896)
            case .north: (0x6FA9D4, 0xFFFFFF)
            case .volcano: (0x2A1620, 0xFF7A2E)
            }
            context.fill(Path(CGRect(x: x, y: Self.ground - height, width: 6, height: height)), with: .color(Color(hex: body)))
            context.fill(Path(CGRect(x: x + 1, y: Self.ground - height - 1, width: 4, height: 2)), with: .color(Color(hex: top)))
        }

        context.fill(Path(CGRect(x: 0, y: Self.ground, width: Self.size.width, height: 6)), with: .color(Color(hex: road)))
        let tufts = Int(distance / 13)
        for tuft in tufts...(tufts + 9) {
            let x = Double(tuft * 13 + tuft * 7 % 5) - distance
            context.fill(Path(CGRect(x: x, y: Self.ground + 2, width: 3, height: 1)), with: .color(.black.opacity(0.25)))
        }
    }

    private func hills(color: UInt32, shift: Double, base: CGFloat, seed: Int, in context: GraphicsContext) {
        let width = 4.0
        let first = Int(shift / width)
        for column in first...(first + 27) {
            let height = base + CGFloat((column * 7 + seed * 5) % 9) + CGFloat(column % 5)
            context.fill(Path(CGRect(x: Double(column) * width - shift, y: Self.ground - height, width: width + 0.3, height: height)),
                         with: .color(Color(hex: color)))
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
