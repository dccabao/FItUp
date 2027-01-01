import FitUpCore
import SwiftUI

/// Turns pixel art into images once and keeps them.
@MainActor
enum PixelCache {
    private struct HeroKey: Hashable { let look: HeroLook, pose: HeroPose, job: LifeSkill? }
    private struct EnemyKey: Hashable { let kind: EnemyKind, zone: Int, frame: Int, hurt: Bool }
    private static var images: [AnyHashable: Image] = [:]

    static func hero(_ look: HeroLook, _ pose: HeroPose, job: LifeSkill? = nil) -> Image {
        image(HeroKey(look: look, pose: pose, job: job)) { HeroArt.image(look, pose, job: job) }
    }

    static func job(_ job: LifeSkill) -> Image { image(job) { JobArt.image(job) } }

    static func enemy(_ kind: EnemyKind, zone: Int, frame: Int, hurt: Bool) -> Image {
        image(EnemyKey(kind: kind, zone: zone, frame: frame, hurt: hurt)) {
            EnemyArt.image(kind, zone: zone, frame: frame, hurt: hurt)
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
            let crop = CGRect(x: 6, y: 5, width: 30, height: 30)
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
                draw(hero, stuck: hero.isStuck(level: level), time: timeline.date.timeIntervalSinceReferenceDate, in: context)
            }
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityHidden(true)
    }

    private func draw(_ hero: Adventure, stuck: Bool, time: Double, in context: GraphicsContext) {
        if let job = hero.activity.skill { return drawJob(job, hero: hero, time: time, in: context) }

        // How far into the current enemy. The first part of each one is the walk to it.
        let enemies = hero.isBossFloor ? 1 : Double(Adventure.enemiesPerFloor)
        let total = hero.progress * enemies
        let fight = total.truncatingRemainder(dividingBy: 1)
        let walkPart = 0.3
        let walked = stuck ? 1 : min(1, fight / walkPart)
        let walking = walked < 1
        let steps = Double(hero.floor * Adventure.enemiesPerFloor) + total.rounded(.down) + walked
        let gap: CGFloat = 64
        backdrop(zone: hero.zone, distance: reduceMotion ? 0 : steps * gap, in: context)

        let beat = reduceMotion || walking ? 0 : time.truncatingRemainder(dividingBy: 1)
        // Every fourth beat the enemy hits back.
        let hitsBack = !walking && !reduceMotion && Int(time) % 4 == 3 && (0.15..<0.4).contains(beat)
        let pose: HeroPose = if walking { Int(time * 6) % 2 == 0 ? .walk : .idle }
            else if hitsBack { .hurt }
            else if (0.5..<0.7).contains(beat) { .windup }
            else if (0.7..<0.9).contains(beat) { .strike }
            else { beat < 0.25 ? .idle : .breathe }
        // Where the enemy stands. Every melee weapon reaches about 42 pixels when the hero lunges.
        let near: CGFloat = hero.isBossFloor ? 62 : 64
        let look = hero.look
        let enemyHit = look.heroClass.isRanged ? (0.82..<0.95).contains(beat) : (0.72..<0.88).contains(beat)
        draw(PixelCache.hero(look, pose), x: pose == .strike && !look.heroClass.isRanged ? near - 42 : 6, in: context)

        let kind = hero.enemy
        let body = EnemyArt.size(kind)
        let x = near + gap * (1 - walked) + (hitsBack ? -16 : 0) + (enemyHit ? 2 : 0)
        context.draw(PixelCache.enemy(kind, zone: hero.zone, frame: reduceMotion ? 0 : Int(time * 2) % 2, hurt: enemyHit), in: CGRect(
            x: x, y: Self.ground - body.height - (kind == .bat ? 10 : 0) + 1, width: body.width, height: body.height))

        if look.heroClass.isRanged, pose == .strike, beat < 0.82 {
            let magic = look.heroClass == .mage
            let flown = (beat - 0.7) / 0.12
            // From the bow or staff down to the body, so a low slime is not shot over.
            let target: CGFloat = switch kind {
            case .slime: 6
            case .bat: 15
            case .golem: 12
            }
            context.fill(
                Path(CGRect(x: 38 + (near - 38) * flown, y: Self.ground - 13 + (13 - target) * flown, width: magic ? 4 : 8, height: magic ? 4 : 1)),
                with: .color(magic ? .purple : .white))
        }

        guard !walking else { return }
        let health = stuck ? 1 : 1 - (fight - walkPart) / (1 - walkPart)
        let barWidth: CGFloat = hero.isBossFloor ? 36 : 22
        let bar = CGRect(x: near + (body.width - barWidth) / 2, y: 4, width: barWidth, height: 3)
        context.fill(Path(bar), with: .color(.black.opacity(0.5)))
        context.fill(Path(CGRect(x: bar.minX, y: bar.minY, width: bar.width * health, height: bar.height)), with: .color(.red))
    }

    private func drawJob(_ job: LifeSkill, hero: Adventure, time: Double, in context: GraphicsContext) {
        backdrop(zone: 0, distance: 0, in: context)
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
    private func backdrop(zone: Int, distance: Double, in context: GraphicsContext) {
        let skies: [(UInt32, UInt32, UInt32, UInt32)] = [
            (0x2C3E63, 0x2A4A6B, 0x24506A, 0x2F7A57), (0x1F2A52, 0x263564, 0x2B3F7A, 0x3C5FA0), (0x4A2A3C, 0x5C333B, 0x6E3B3A, 0x9A5A3A),
            (0x2B1F4A, 0x35285C, 0x40306E, 0x5E4796), (0x3A3550, 0x4A4055, 0x5A4A5A, 0x8A7350), (0x35203F, 0x46284D, 0x58305A, 0x7E4470),
        ]
        let (sky, far, near, grass) = skies[zone % skies.count]
        context.fill(Path(CGRect(origin: .zero, size: Self.size)), with: .color(Color(hex: sky)))
        hills(color: far, shift: distance * 0.2, base: 20, seed: zone + 3, in: context)
        hills(color: near, shift: distance * 0.5, base: 9, seed: zone, in: context)
        context.fill(Path(CGRect(x: 0, y: Self.ground, width: Self.size.width, height: 6)), with: .color(Color(hex: grass)))
        // Tufts on the road
        let first = Int(distance / 13)
        for tuft in first...(first + 9) {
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
