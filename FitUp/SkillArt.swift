import FitUpCore
import SwiftUI

/// Blocky effects for the skills. A cast lasts one beat: the hero raises the weapon, then the effect lands.
enum SkillArt {
    static func draw(_ effect: Skill.Effect, at target: CGPoint, ground: CGFloat, beat: Double, in context: GraphicsContext) {
        func block(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
            // Whole pixels keep it in the same style as the sprites.
            context.fill(Path(CGRect(x: x.rounded(), y: y.rounded(), width: width, height: height)), with: .color(color))
        }
        /// Goes from 0 to 1 while the effect travels, then stays at 1 for the impact.
        let travel = min(1, max(0, (beat - 0.25) / 0.35))
        let impact = max(0, (beat - 0.6) / 0.4)
        guard beat >= 0.25 else {
            // Gathering energy over the hero's head
            for spark in 0..<4 { block(26 + CGFloat(spark * 7 % 11) - 4, 14 - CGFloat(beat * 20) + CGFloat(spark * 3), 1, 1, .white) }
            return
        }

        func burst(_ colors: [Color]) {
            guard impact > 0 else { return }
            for piece in 0..<8 {
                let angle = Double(piece) / 8 * 2 * .pi
                let reach = 4 + 12 * impact
                block(target.x + cos(angle) * reach, target.y + sin(angle) * reach * 0.8, 2, 2, colors[piece % colors.count])
            }
        }

        switch effect {
        case .slashWave:
            let x = 34 + (target.x - 34) * travel
            for row in -6...6 {
                let curve = CGFloat(36 - row * row) / 8
                block(x + curve, target.y + CGFloat(row), 3, 1, .white)
                block(x + curve - 3, target.y + CGFloat(row), 3, 1, .cyan.opacity(0.7))
            }
            burst([.white, .cyan])
        case .spikes:
            for spike in 0..<6 where travel > Double(spike) / 6 {
                let x = 36 + CGFloat(spike) * (target.x - 30) / 6
                let height = CGFloat(5 + spike * 2) * (1 - impact * 0.6)
                block(x, ground - height, 4, height, .brown)
                block(x + 1, ground - height - 2, 2, 2, .orange)
            }
        case .aura:
            for ring in 0..<3 {
                let rise = (beat * 2 + Double(ring) / 3).truncatingRemainder(dividingBy: 1)
                block(14, ground - 30 * rise, 22, 1, .yellow.opacity(1 - rise))
                block(18, ground - 30 * rise - 2, 14, 1, .white.opacity(0.8 - 0.8 * rise))
            }
        case .meteor:
            if impact == 0 {
                let (x, y) = (target.x + 24 * (1 - travel), target.y * travel - 4)
                for tail in 1...4 { block(x + CGFloat(tail * 3), y - CGFloat(tail * 3), 4, 4, tail > 2 ? .red.opacity(0.6) : .orange) }
                block(x - 3, y - 3, 7, 7, .orange)
                block(x - 1, y - 1, 3, 3, .yellow)
            }
            burst([.orange, .yellow, .red])
        case .volley:
            for shot in 0..<3 {
                let own = min(1, max(0, travel * 1.4 - Double(shot) * 0.2))
                guard own > 0, own < 1 else { continue }
                block(36 + (target.x - 36) * own, target.y - 5 + CGFloat(shot * 5), 7, 1, .white)
                block(34 + (target.x - 36) * own, target.y - 5 + CGFloat(shot * 5), 2, 1, .yellow)
            }
            burst([.white, .yellow])
        case .rain:
            for drop in 0..<9 {
                let fall = (beat * 2.5 + Double(drop * 4 % 9) / 9).truncatingRemainder(dividingBy: 1)
                block(target.x - 14 + CGFloat(drop) * 3.5, ground * fall - 5, 1, 5, .white)
            }
        case .lightning:
            // A new zigzag every few frames
            let seed = Int(beat * 12)
            var x = target.x
            for step in 0..<Int(target.y / 4) {
                x += CGFloat((step * 5 + seed * 3) % 7 - 3)
                block(x, CGFloat(step * 4), 2, 5, step % 3 == 0 ? .white : .yellow)
            }
            burst([.yellow, .white])
        case .frostRing:
            let reach = 6 + 12 * max(travel, impact)
            for piece in 0..<14 {
                let angle = Double(piece) / 14 * 2 * .pi
                block(target.x + cos(angle) * reach, target.y + sin(angle) * reach * 0.6, 2, 3, piece % 2 == 0 ? .cyan : .white)
            }
        case .bomb:
            if impact == 0 {
                let y = target.y - 24 * sin(travel * .pi)
                block(34 + (target.x - 34) * travel, y, 5, 5, .black)
                block(36 + (target.x - 34) * travel, y - 2, 1, 2, .orange)
            }
            burst([.orange, .red, .yellow])
        case .beam:
            let width = (target.x - 36) * travel
            block(36, target.y - 3, width, 6, .yellow.opacity(0.5 * (1 - impact)))
            block(36, target.y - 1, width, 2, .white.opacity(1 - impact * 0.7))
            burst([.white, .yellow])
        }
    }
}
