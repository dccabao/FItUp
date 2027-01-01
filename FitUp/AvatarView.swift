import FitUpCore
import SwiftUI

extension Rarity {
    var color: Color {
        switch self {
        case .common: .secondary
        case .rare: .sky
        case .epic: .violet
        case .legendary: .ember
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// The player's avatar, drawn in code on a 100 by 100 canvas.
struct AvatarView: View {
    var look: String
    var hat: String
    var frame: String
    var scene: String

    /// What the player wears, or how it would look with `trying` on.
    init(rewards: Rewards, trying: Gear? = nil) {
        func id(_ slot: GearSlot) -> String { trying?.slot == slot ? trying!.id : rewards.gear(in: slot).id }
        look = id(.look)
        hat = id(.hat)
        frame = id(.frame)
        scene = id(.scene)
    }

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            context.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
            context.scaleBy(x: side / 100, y: side / 100)
            let pen = AvatarPen(context: context)
            pen.scene(scene)
            pen.look(look)
            pen.hat(hat)
            pen.frame(frame)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private struct AvatarPen {
    let context: GraphicsContext

    // MARK: Shapes

    private func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double? = nil) -> Path {
        let ry = ry ?? rx
        return Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    private func box(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius)
    }

    private func poly(_ points: (Double, Double)...) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    private func arc(_ x: Double, _ y: Double, _ radius: Double, _ from: Double, _ to: Double) -> Path {
        Path { path in
            path.addArc(center: CGPoint(x: x, y: y), radius: radius, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
        }
    }

    private func star(_ x: Double, _ y: Double, _ radius: Double) -> Path {
        Path { path in
            path.addLines((0..<10).map { i in
                let angle = Double(i) * .pi / 5 - .pi / 2
                let r = i.isMultiple(of: 2) ? radius : radius * 0.45
                return CGPoint(x: x + cos(angle) * r, y: y + sin(angle) * r)
            })
            path.closeSubpath()
        }
    }

    private func fill(_ path: Path, _ hex: UInt32, _ opacity: Double = 1) {
        context.fill(path, with: .color(Color(hex: hex).opacity(opacity)))
    }

    private func line(_ path: Path, _ hex: UInt32, _ width: Double, dash: [CGFloat] = []) {
        context.stroke(path, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash))
    }

    private func gradient(_ path: Path, _ colors: [UInt32]) {
        context.fill(path, with: .linearGradient(
            Gradient(colors: colors.map { Color(hex: $0) }), startPoint: CGPoint(x: 30, y: 8), endPoint: CGPoint(x: 70, y: 92)))
    }

    /// Runs `draw` once per step around the center.
    private func around(_ count: Int, _ draw: (AvatarPen) -> Void) {
        for i in 0..<count {
            var turned = context
            turned.translateBy(x: 50, y: 50)
            turned.rotate(by: .degrees(Double(i) * 360 / Double(count)))
            turned.translateBy(x: -50, y: -50)
            draw(AvatarPen(context: turned))
        }
    }

    // MARK: Scene

    func scene(_ id: String) {
        let disc = oval(50, 50, 42)
        var clipped = context
        clipped.clip(to: disc)
        let inside = AvatarPen(context: clipped)
        switch id {
        case "scene.mint": gradient(disc, [0x9BE8C4, 0x2E9E83])
        case "scene.dusk": gradient(disc, [0x4B3F8F, 0xF08A6B])
        case "scene.grid":
            gradient(disc, [0x1A1033, 0x3A1466])
            for i in 0...6 {
                let x = Double(i) * 14 + 8
                inside.line(poly((50 + (x - 50) * 0.35, 46), (50 + (x - 50) * 2, 94)), 0xE85BD0, 0.8)
            }
            for y in [46.0, 52, 60, 71, 84] { inside.line(poly((5, y), (95, y)), 0x5BD9E8, 0.8) }
        case "scene.ocean":
            gradient(disc, [0x2D9CDB, 0x0B2A5B])
            for (x, y, r) in [(22.0, 38.0, 3.0), (78, 30, 4), (84, 52, 2.5), (18, 60, 2), (70, 20, 2)] {
                inside.line(oval(x, y, r), 0xBFE9FF, 1)
            }
        case "scene.aurora":
            gradient(disc, [0x07142B, 0x123A4A])
            for (i, color) in [0x3DF2B0, 0x4FC3F7, 0xB57BFF].enumerated() {
                let y = 20 + Double(i) * 8
                let band = Path { path in
                    path.move(to: CGPoint(x: 2, y: y + 8))
                    path.addCurve(to: CGPoint(x: 98, y: y), control1: CGPoint(x: 32, y: y - 18), control2: CGPoint(x: 62, y: y + 24))
                }
                inside.context.stroke(band, with: .color(Color(hex: UInt32(color)).opacity(0.55)), lineWidth: 6)
            }
        case "scene.nebula":
            gradient(disc, [0x12042E, 0x5B1A78, 0xFF7A59])
            inside.fill(oval(28, 34, 18, 10), 0xFF9FE5, 0.25)
            inside.fill(oval(74, 30, 14, 9), 0x8AD8FF, 0.3)
            for (x, y, r) in [(20.0, 26.0, 2.5), (80, 42, 3), (66, 15, 2), (15, 54, 1.8), (36, 16, 1.5), (86, 62, 1.8)] {
                inside.fill(star(x, y, r), 0xFFFFFF)
            }
        default: gradient(disc, [0x4A5475, 0x262C42])
        }
    }

    // MARK: Look

    func look(_ id: String) {
        var clipped = context
        clipped.clip(to: oval(50, 50, 42))
        AvatarPen(context: clipped).character(id)
    }

    private func eyes(_ hex: UInt32 = 0x1B1B2A) {
        for x in [41.0, 59] {
            fill(oval(x, 55, 3.4, 4.2), hex)
            fill(oval(x + 1.2, 53.4, 1.2), 0xFFFFFF)
        }
    }

    private func smile(_ hex: UInt32 = 0x1B1B2A, y: Double = 61) { line(arc(50, y, 5, 25, 155), hex, 1.8) }

    private func character(_ id: String) {
        switch id {
        case "look.cat":
            fill(oval(50, 94, 27, 18), 0x6B7187)
            fill(poly((28, 48), (29, 24), (47, 36)), 0x6B7187)
            fill(poly((72, 48), (71, 24), (53, 36)), 0x6B7187)
            fill(poly((32, 42), (32, 30), (41, 36)), 0xF5A9B8)
            fill(poly((68, 42), (68, 30), (59, 36)), 0xF5A9B8)
            fill(oval(50, 56, 25, 22), 0x7F869E)
            fill(oval(50, 65, 11, 8), 0xE9ECF5)
            eyes()
            fill(poly((47.5, 61), (52.5, 61), (50, 64)), 0xF5A9B8)
            smile(y: 63)
            for y in [62.0, 66] {
                line(poly((24, y - 1), (35, y)), 0xE9ECF5, 1)
                line(poly((76, y - 1), (65, y)), 0xE9ECF5, 1)
            }
        case "look.bot":
            fill(box(30, 80, 40, 24, 8), 0x8D99AE)
            fill(box(20, 50, 8, 14, 3), 0x5C677D)
            fill(box(72, 50, 8, 14, 3), 0x5C677D)
            fill(box(26, 35, 48, 42, 12), 0xB8C4D6)
            fill(box(32, 44, 36, 20, 8), 0x1B2238)
            fill(oval(42, 54, 4), 0x5BE7E0)
            fill(oval(58, 54, 4), 0x5BE7E0)
            for x in [42.0, 50, 58] { line(poly((x, 69), (x, 72)), 0x5C677D, 2) }
        case "look.fox":
            fill(oval(50, 94, 26, 18), 0xD9622B)
            fill(poly((27, 50), (25, 21), (47, 37)), 0xE8743B)
            fill(poly((73, 50), (75, 21), (53, 37)), 0xE8743B)
            fill(poly((31, 42), (29, 28), (40, 36)), 0x3A2230)
            fill(poly((69, 42), (71, 28), (60, 36)), 0x3A2230)
            fill(oval(50, 55, 25, 21), 0xE8743B)
            fill(oval(37, 66, 11, 9), 0xFFF3E6)
            fill(oval(63, 66, 11, 9), 0xFFF3E6)
            fill(poly((38, 60), (62, 60), (50, 78)), 0xFFF3E6)
            eyes()
            fill(oval(50, 70, 3.2, 2.6), 0x3A2230)
        case "look.owl":
            fill(oval(50, 92, 28, 20), 0x5A4580)
            fill(poly((28, 46), (26, 27), (44, 36)), 0x6E569B)
            fill(poly((72, 46), (74, 27), (56, 36)), 0x6E569B)
            fill(oval(50, 57, 25, 23), 0x6E569B)
            for x in [39.0, 61] {
                fill(oval(x, 54, 11), 0xF4E9D8)
                fill(oval(x, 54, 6.5), 0xF2B134)
                fill(oval(x, 54, 3.6), 0x1B1B2A)
                fill(oval(x + 1.5, 52.3, 1.3), 0xFFFFFF)
            }
            fill(poly((46, 61), (54, 61), (50, 69)), 0xF08A3C)
        case "look.ghost":
            let sheet = Path { path in
                path.move(to: CGPoint(x: 26, y: 88))
                path.addLine(to: CGPoint(x: 26, y: 55))
                path.addArc(center: CGPoint(x: 50, y: 55), radius: 24, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                path.addLine(to: CGPoint(x: 74, y: 88))
                for x in [66.0, 58, 50, 42, 34, 26] {
                    path.addQuadCurve(to: CGPoint(x: x, y: 86), control: CGPoint(x: x + 4, y: x.truncatingRemainder(dividingBy: 16) == 2 ? 78 : 92))
                }
                path.closeSubpath()
            }
            gradient(sheet, [0xFFFFFF, 0xC9D6FF])
            eyes(0x39406B)
            fill(oval(35, 62, 4, 2.4), 0xFFB3C7, 0.8)
            fill(oval(65, 62, 4, 2.4), 0xFFB3C7, 0.8)
            fill(oval(50, 64, 2.6, 3.2), 0x39406B)
        case "look.dragon":
            fill(oval(50, 94, 27, 18), 0x1F8A70)
            fill(poly((32, 42), (24, 22), (43, 35)), 0xF6D186)
            fill(poly((68, 42), (76, 22), (57, 35)), 0xF6D186)
            fill(oval(50, 54, 25, 21), 0x2BB08E)
            fill(poly((45, 35), (50, 25), (55, 35)), 0xF08A3C)
            fill(oval(50, 67, 17, 11), 0x8FE3C0)
            eyes()
            fill(oval(45, 64, 1.5), 0x1F5D4C)
            fill(oval(55, 64, 1.5), 0x1F5D4C)
            smile(0x1F5D4C, y: 68)
            fill(poly((44, 72.5), (47, 73), (45.5, 76)), 0xFFFFFF)
        case "look.cosmo":
            let head = oval(50, 56, 25, 23)
            fill(head, 0x8AD8FF, 0.35)
            gradient(oval(50, 95, 26, 18), [0x2B1B6B, 0x8E3BD1])
            gradient(oval(50, 56, 23, 21), [0x1B1147, 0x6D2FC0, 0xFF6FB5])
            for (x, y, r) in [(35.0, 45.0, 1.8), (62, 41, 2.2), (69, 60, 1.6), (33, 66, 1.4), (52, 73, 1.6), (48, 92, 1.8)] {
                fill(star(x, y, r), 0xFFF3B0)
            }
            for x in [41.0, 59] { fill(star(x, 56, 6), 0xFFFFFF) }
            smile(0xFFFFFF, y: 63)
        default:
            fill(oval(50, 94, 26, 18), 0x4C9F50)
            line(arc(56, 36, 7, 175, 250), 0x3B7F3F, 2.5)
            fill(oval(44, 27, 8, 4.5), 0x8BD450)
            fill(oval(59, 26, 8, 4.5), 0xA6E36A)
            fill(oval(50, 56, 25, 22), 0x6CC070)
            fill(oval(36, 63, 4, 2.6), 0xF59E9E, 0.7)
            fill(oval(64, 63, 4, 2.6), 0xF59E9E, 0.7)
            eyes()
            smile()
        }
    }

    // MARK: Hat

    func hat(_ id: String) {
        switch id {
        case "hat.cap":
            fill(Path { path in
                path.addArc(center: CGPoint(x: 50, y: 41), radius: 21, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                path.closeSubpath()
            }, 0xE0475B)
            fill(box(58, 37, 30, 6, 3), 0xB52F45)
            fill(oval(50, 20, 2.5), 0xB52F45)
        case "hat.beanie":
            fill(oval(50, 17, 5), 0xFFFFFF)
            fill(Path { path in
                path.addArc(center: CGPoint(x: 50, y: 41), radius: 22, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                path.closeSubpath()
            }, 0x3E7CB1)
            fill(box(26, 35, 48, 9, 4), 0xF2F4F8)
        case "hat.headphones":
            line(arc(50, 52, 27, 185, 355), 0x20243A, 5)
            fill(box(18, 47, 10, 18, 5), 0xFF5E7E)
            fill(box(72, 47, 10, 18, 5), 0xFF5E7E)
        case "hat.wizard":
            fill(poly((31, 39), (54, 2), (69, 39)), 0x4A3AA7)
            fill(oval(50, 39, 28, 5), 0x35297D)
            fill(star(51, 25, 5), 0xFFD65C)
            fill(star(42, 33, 2.5), 0xFFD65C)
            fill(star(59, 34, 2), 0xFFD65C)
        case "hat.halo":
            line(oval(50, 21, 17, 5), 0xFFF0B3, 5)
            line(oval(50, 21, 17, 5), 0xFFC93C, 2.5)
        case "hat.crown":
            fill(poly((31, 39), (28, 17), (40, 28), (50, 11), (60, 28), (72, 17), (69, 39)), 0xFFC93C)
            fill(box(31, 34, 38, 6, 2), 0xE09F1F)
            fill(oval(50, 29, 3), 0xE0475B)
            fill(oval(39, 37, 1.8), 0x5BD9E8)
            fill(oval(61, 37, 1.8), 0x5BD9E8)
        default: break
        }
    }

    // MARK: Frame

    func frame(_ id: String) {
        switch id {
        case "frame.dashes":
            line(oval(50, 50, 45), 0x7CD992, 3.5, dash: [7, 7.1])
        case "frame.double":
            line(oval(50, 50, 43), 0x6CB2FF, 1.8)
            line(oval(50, 50, 47.5), 0x6CB2FF, 1.8)
        case "frame.beads":
            line(oval(50, 50, 44), 0x2C5E9E, 2)
            around(20) { $0.fill(oval(50, 5, 2.8), 0x8CC8FF) }
        case "frame.spikes":
            around(16) { $0.fill(poly((45.5, 8), (50, 0), (54.5, 8)), 0xB57BFF) }
            line(oval(50, 50, 42.5), 0x7A3FC4, 3)
        case "frame.solar":
            around(12) { pen in
                pen.fill(poly((43, 9), (47, 0), (57, 8)), 0xFF7A1A)
                pen.fill(poly((48, 9), (52, 2.5), (57, 9)), 0xFFC93C)
            }
            line(oval(50, 50, 42.5), 0xFFC93C, 3.5)
        default:
            line(oval(50, 50, 43.5), 0x8C95B3, 3)
        }
    }
}
