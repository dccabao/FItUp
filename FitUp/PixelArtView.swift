import FitUpCore
import SwiftUI

/// Turns pixel art into images once and keeps them.
@MainActor
enum PixelCache {
    private struct HeroKey: Hashable { let look: HeroLook, pose: HeroPose, job: LifeSkill?, shine: Bool }
    private struct EnemyKey: Hashable { let kind: EnemyKind, frame: Int, style: EnemyArt.Style }
    private static var images: [AnyHashable: Image] = [:]

    static func hero(_ look: HeroLook, _ pose: HeroPose, job: LifeSkill? = nil, shine: Bool = false) -> Image {
        image(HeroKey(look: look, pose: pose, job: job, shine: shine)) { HeroArt.image(look, pose, job: job, shine: shine) }
    }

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
            let crop = CGRect(x: 3, y: 1, width: 34, height: 34)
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

/// The fight, drawn from the real progress of the run.
struct BattleScene: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size = CGSize(width: 104, height: 52)
    private static let ground: CGFloat = 46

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
    }

    private func draw(_ hero: Adventure, level: Int, stuck: Bool, time: Double, in context: GraphicsContext) {
        if let job = hero.activity.skill { return drawJob(job, hero: hero, time: time, in: context) }

        // How far into the current enemy. The first part of each one is the walk to it.
        let enemies = hero.isBossFight ? 1 : Double(Adventure.enemiesPerFloor)
        let total = hero.fightProgress * enemies
        let fight = total.truncatingRemainder(dividingBy: 1)
        let walkPart = 0.3
        let walked = stuck ? 1 : min(1, fight / walkPart)
        let walking = walked < 1
        let steps = Double((hero.inTower ? hero.towerFloor : hero.floor) * Adventure.enemiesPerFloor) + total.rounded(.down) + walked
        let gap: CGFloat = 64
        backdrop(hero.area, distance: reduceMotion ? 0 : steps * gap, in: context)

        let beat = reduceMotion || walking ? 0 : time.truncatingRemainder(dividingBy: 1)
        // Every fourth beat the enemy hits back.
        let hitsBack = !walking && !reduceMotion && Int(time) % 4 == 3 && (0.15..<0.4).contains(beat)
        // Skills take turns, one every fourth beat.
        let skills = hero.heroClass.unlockedSkills(level: level)
        let casting = !walking && !reduceMotion && Int(time) % 4 == 1 && !skills.isEmpty
        let skill = casting ? skills[Int(time) / 4 % skills.count] : nil
        let pose: HeroPose = if walking { Int(time * 6) % 2 == 0 ? .walk : .idle }
            else if hitsBack { .hurt }
            else if casting { .win }
            else if (0.5..<0.7).contains(beat) { .windup }
            else if (0.7..<0.9).contains(beat) { .strike }
            else { beat < 0.25 ? .idle : .breathe }
        // Where the enemy stands. Every melee weapon reaches about 42 pixels when the hero lunges.
        let near: CGFloat = hero.isBossFight ? 62 : 64
        let blow = hitsBack ? sin((beat - 0.15) / 0.25 * .pi) : 0
        let look = hero.look
        // Strong glow pulses twice a second.
        let shine = look.shimmers && !reduceMotion && Int(time * 4) % 2 == 0
        let enemyHit = casting ? beat >= 0.6 && Int(beat * 12) % 2 == 0 : look.heroClass.isRanged ? (0.82..<0.95).contains(beat) : (0.72..<0.88).contains(beat)
        draw(PixelCache.hero(look, pose, shine: shine), x: pose == .strike && !look.heroClass.isRanged ? near - 42 : 6, in: context)

        let kind = hero.enemy
        let body = EnemyArt.size(kind)
        var (x, y) = (near + gap * (1 - walked) + (enemyHit ? 2 : 0), Self.ground - body.height + 1)
        if kind.flies { y -= 10 + (reduceMotion ? 0 : sin(time * 4)) }
        switch kind.attack {
        case .lunge: x -= 16 * blow
        case .hop: (x, y) = (x - 16 * blow, y - 12 * blow)
        case .swoop: (x, y) = (x - 20 * blow, y + 6 * blow)
        case .throwing, .breath: x -= 3 * blow
        }
        var monster = context
        // Sinks into the snow once until only the head shows, then climbs out again.
        let down = kind.risesAgain && !walking && !reduceMotion && (0.6..<0.72).contains(fight)
        if down {
            let depth = min(1, (fight - 0.6) / 0.02, (0.72 - fight) / 0.05)
            monster.clip(to: Path(CGRect(x: 0, y: 0, width: Self.size.width, height: Self.ground + 1)))
            y += (body.height * 0.6 * depth).rounded()
        }
        monster.draw(PixelCache.enemy(kind, frame: reduceMotion ? 0 : Int(time * 2) % 2, style: enemyHit && !down ? .hurt : .normal), in: CGRect(
            x: x, y: y, width: body.width, height: body.height))
        if hitsBack { drawShot(kind, from: CGPoint(x: x, y: y + body.height * 0.4), flown: (beat - 0.15) / 0.25, in: context) }

        if let skill {
            SkillArt.draw(skill.effect, at: CGPoint(x: near + body.width / 2, y: y + body.height / 2), ground: Self.ground, beat: beat, in: context)
        }

        if look.heroClass.isRanged, pose == .strike, beat < 0.82 {
            let magic = look.heroClass == .mage
            let flown = (beat - 0.7) / 0.12
            // From the bow or staff down to the body, so a low slime is not shot over.
            let target = kind.flies ? 15 : min(body.height * 0.45, 13)
            context.fill(
                Path(CGRect(x: 38 + (near - 38) * flown, y: Self.ground - 13 + (13 - target) * flown, width: magic ? 4 : 8, height: magic ? 4 : 1)),
                with: .color(magic ? .purple : .white))
        }

        guard !walking else { return }
        let health = stuck ? 1 : 1 - (fight - walkPart) / (1 - walkPart)
        let barWidth: CGFloat = hero.isBossFight ? 36 : 22
        let bar = CGRect(x: near + (body.width - barWidth) / 2, y: 4, width: barWidth, height: 3)
        context.fill(Path(bar), with: .color(.black.opacity(0.5)))
        context.fill(Path(CGRect(x: bar.minX, y: bar.minY, width: bar.width * health, height: bar.height)), with: .color(.red))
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
            x: (job == .logging ? 52 : 56) + (hit ? 1 : 0), y: Self.ground - art.height + 1, width: art.width, height: art.height))
        draw(PixelCache.hero(hero.look, pose, job: job), x: pose == .strike ? (job == .logging ? 21 : 16) : 10, in: context)
        guard (0.7..<1).contains(beat) else { return }
        // Chips fly off.
        let flight = (beat - 0.7) / 0.3
        let start = job == .logging ? CGPoint(x: 62, y: Self.ground - 8) : CGPoint(x: 58, y: Self.ground - 14)
        for chip in 0..<3 {
            let side = CGFloat(chip - 1) * 6 - 4
            let up = 14 * flight * (1.2 - flight) + CGFloat(chip) * 2
            context.fill(Path(CGRect(x: start.x + side * flight, y: start.y - up, width: 2, height: 2)),
                         with: .color(job == .logging ? .brown : .cyan))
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
