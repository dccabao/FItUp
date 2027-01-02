import FitUpCore
import SwiftUI

/// Full-screen opening of pulls, one after another.
struct PullView: View {
    private enum Phase: Equatable {
        case charging, revealed(PullResult)
    }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.charging
    @State private var shaking = false
    @State private var burst = Date.distantPast

    var body: some View {
        VStack(spacing: 16) {
            ViewThatFits(in: .vertical) {
                center
                ScrollView { center }
            }
            .frame(maxHeight: .infinity)
            buttons
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack {
                Color.arena
                RadialGradient(colors: [glow.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 380)
                if !reduceMotion { Sparks(start: burst, color: glow) }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
        }
        .animation(.spring(duration: 0.45, bounce: 0.4), value: phase)
        .sensoryFeedback(trigger: phase) { _, new in
            guard case .revealed(let result) = new else { return .impact(weight: .light) }
            return result.cosmetic.rarity >= .legendary ? .success : .impact(weight: .heavy)
        }
        .task(id: phase) {
            guard phase == .charging else { return }
            shaking = !reduceMotion
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 0.8))
            shaking = false
            guard !Task.isCancelled else { return }
            guard let result = store.update({ $0.pull() }) else { return dismiss() }
            burst = .now
            phase = .revealed(result)
            SoundPlayer.shared.play(result.cosmetic.rarity >= .legendary ? .levelUp : .badge)
            AccessibilityNotification.Announcement(
                "\(result.cosmetic.rarity.title). \(result.cosmetic.name). \(outcome(result))").post()
        }
    }

    private var glow: Color {
        if case .revealed(let result) = phase { result.cosmetic.rarity.color } else { .accentColor }
    }

    private func outcome(_ result: PullResult) -> String {
        result.isNew ? "New!" : "Duplicate, +\(result.shards) shards"
    }

    @ViewBuilder private var center: some View {
        switch phase {
        case .charging:
            Image(systemName: "gift.fill")
                .font(.system(size: 120)).foregroundStyle(Color.accentColor)
                .rotationEffect(.degrees(shaking ? 7 : 0))
                .scaleEffect(shaking ? 1.15 : 1)
                .animation(shaking ? .easeInOut(duration: 0.07).repeatForever(autoreverses: true) : .default, value: shaking)
                .accessibilityLabel("Opening")
        case .revealed(let result):
            VStack(spacing: 12) {
                if let hero = store.state.adventure {
                    HeroPortrait(look: hero.look(trying: result.cosmetic)).frame(width: 240, height: 240)
                }
                Text(result.cosmetic.rarity.title.uppercased()).font(.headline).foregroundStyle(glow)
                Text(result.cosmetic.name).font(.largeTitle.bold()).fontDesign(.rounded)
                Text("\(result.cosmetic.slot.title). \(outcome(result))").font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            .id(result.number)
        }
    }

    @ViewBuilder private var buttons: some View {
        if case .revealed(let result) = phase, let wardrobe = store.state.adventure?.wardrobe {
            let worn = wardrobe.cosmetic(in: result.cosmetic.slot) == result.cosmetic
            Button(worn ? "Wearing it" : "Wear it") { store.update { $0.wear(result.cosmetic) } }
                .buttonStyle(PrimaryButtonStyle()).disabled(worn)
            HStack(spacing: 32) {
                Button("Done") { dismiss() }.frame(minHeight: 44)
                if wardrobe.pulls > 0 {
                    Button("Pull again, \(wardrobe.pulls) left") { phase = .charging }.frame(minHeight: 44)
                }
            }
            .font(.headline)
        }
    }
}

/// A short burst of sparks from the center.
private struct Sparks: View {
    let start: Date
    let color: Color
    private let length = 1.4

    var body: some View {
        TimelineView(.animation(paused: start == .distantPast)) { timeline in
            Canvas { context, size in
                let age = timeline.date.timeIntervalSince(start)
                guard age >= 0, age < length else { return }
                let progress = age / length
                for i in 0..<70 {
                    // The golden angle spreads the sparks evenly.
                    let angle = Double(i) * 2.399963
                    let speed = 120 + Double(i * 53 % 200)
                    let distance = speed * (1 - pow(1 - progress, 3))
                    let x = size.width / 2 + cos(angle) * distance
                    let y = size.height / 2 + sin(angle) * distance + 140 * progress * progress
                    let side = Double(3 + i % 5) * (1 - progress * 0.5)
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: side, height: side)),
                        with: .color((i.isMultiple(of: 3) ? Color.white : color).opacity(1 - progress)))
                }
            }
        }
    }
}
