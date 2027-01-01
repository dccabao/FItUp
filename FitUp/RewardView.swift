import FitUpCore
import SwiftUI

/// Full-screen opening of a chest or a pull.
struct RewardView: View {
    private enum Phase: Equatable {
        case chest, chestOpen(ChestReward), ready, charging, revealed(PullResult)
    }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let chest: DayKey?
    @State private var phase: Phase
    @State private var shaking = false
    @State private var burst = Date.distantPast

    /// Without a chest it starts at the pull.
    init(chest: DayKey? = nil) {
        self.chest = chest
        _phase = State(initialValue: chest == nil ? .ready : .chest)
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            center
            Spacer()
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
            switch new {
            case .charging: .impact(weight: .light)
            case .chestOpen: .success
            case .revealed(let result): result.gear.rarity >= .epic ? .success : .impact(weight: .heavy)
            case .chest, .ready: nil
            }
        }
        .task(id: phase) {
            guard phase == .charging else { return }
            shaking = !reduceMotion
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 0.8))
            shaking = false
            guard !Task.isCancelled else { return }
            guard let result = store.pull() else { return dismiss() }
            burst = .now
            phase = .revealed(result)
            AccessibilityNotification.Announcement(
                "\(result.gear.rarity.title). \(result.gear.name). \(outcome(result))").post()
        }
    }

    private var glow: Color {
        switch phase {
        case .revealed(let result): result.gear.rarity.color
        case .chest, .chestOpen: .ember
        case .ready, .charging: .accentColor
        }
    }

    private func outcome(_ result: PullResult) -> String {
        result.isNew ? "New item" : "Duplicate, +\(result.shards) shards"
    }

    @ViewBuilder private var center: some View {
        switch phase {
        case .chest:
            icon("shippingbox.fill", .ember)
            Text("Day cleared").font(.largeTitle.bold()).fontDesign(.rounded)
        case .chestOpen(let reward):
            icon("gift.fill", .ember)
            Text(reward.isBig ? "Big chest!" : "Chest opened").font(.largeTitle.bold()).fontDesign(.rounded)
            Text("^[\(reward.pulls) pull](inflect: true) and \(reward.shards) shards").font(.title3)
        case .ready, .charging:
            icon("seal.fill", .accentColor)
                .rotationEffect(.degrees(shaking ? 7 : 0))
                .scaleEffect(shaking ? 1.15 : 1)
                .animation(shaking ? .easeInOut(duration: 0.07).repeatForever(autoreverses: true) : .default, value: shaking)
            Text("^[\(store.state.rewards.pulls) pull](inflect: true) left").font(.title3.monospacedDigit())
        case .revealed(let result):
            VStack(spacing: 12) {
                if result.gear.slot == .title {
                    Image(systemName: "quote.bubble.fill").font(.system(size: 96)).foregroundStyle(glow).frame(height: 220)
                } else {
                    AvatarView(rewards: store.state.rewards, trying: result.gear).frame(width: 220, height: 220)
                }
                Text(result.gear.rarity.title.uppercased()).font(.headline).foregroundStyle(glow)
                Text(result.gear.name).font(.largeTitle.bold()).fontDesign(.rounded)
                Text("\(result.gear.slot.name). \(outcome(result))").font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            .id(result.number)
        }
    }

    private func icon(_ name: String, _ color: Color) -> some View {
        Image(systemName: name).font(.system(size: 120)).foregroundStyle(color).accessibilityHidden(true)
    }

    @ViewBuilder private var buttons: some View {
        let pulls = store.state.rewards.pulls
        switch phase {
        case .chest:
            Button("Open") {
                guard let chest, let reward = store.openChest(chest) else { return dismiss() }
                burst = .now
                phase = .chestOpen(reward)
            }
            .buttonStyle(PrimaryButtonStyle())
            later("Later")
        case .chestOpen:
            Button("Use a pull") { phase = .charging }.buttonStyle(PrimaryButtonStyle())
            later("Save for later")
        case .ready:
            Button("Pull") { phase = .charging }.buttonStyle(PrimaryButtonStyle()).disabled(pulls == 0)
            later("Close")
        case .charging:
            Button("Pull") {}.buttonStyle(PrimaryButtonStyle()).disabled(true)
            later("Close").hidden()
        case .revealed(let result):
            let worn = store.state.rewards.gear(in: result.gear.slot) == result.gear
            Button(worn ? "Equipped" : "Equip") { store.equip(result.gear) }
                .buttonStyle(PrimaryButtonStyle()).disabled(worn)
            HStack(spacing: 32) {
                later("Done")
                if pulls > 0 { Button("Pull again, \(pulls) left") { phase = .charging }.frame(minHeight: 44) }
            }
            .font(.headline)
        }
    }

    private func later(_ title: String) -> some View {
        Button(title) { dismiss() }.font(.headline).frame(minHeight: 44)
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
