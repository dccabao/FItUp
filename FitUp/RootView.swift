import SwiftUI

enum Appearance: String, CaseIterable, Identifiable {
    case dark = "Dark", light = "Light", system = "System"
    var id: Self { self }
    var scheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}

struct RootView: View {
    enum Screen { case today, hero, journey, progress, settings }

    @Environment(GameStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appearance") private var appearance = Appearance.dark
    @State private var screen = Screen.today

    /// Chests to open, or a mark when a choice is waiting.
    private var heroBadge: Text? {
        let chests = store.state.adventure?.chestCount ?? 0
        return chests > 0 ? Text("\(chests)") : store.heroNeedsYou ? Text("!") : nil
    }

    var body: some View {
        TabView(selection: $screen) {
            Tab("Today", systemImage: "bolt.fill", value: .today) { TodayView() }
            Tab("Hero", systemImage: "shield.fill", value: .hero) { HeroView() }
                .badge(heroBadge)
            Tab("Journey", systemImage: "map.fill", value: .journey) { JourneyView() }
            Tab("Progress", systemImage: "chart.bar.fill", value: .progress) { ProgressTab() }
            Tab("Settings", systemImage: "gearshape.fill", value: .settings) { SettingsView { screen = .today } }
        }
        .overlay(alignment: .top) { CelebrationOverlay() }
        .preferredColorScheme(appearance.scheme)
        .onChange(of: store.questToOpen, initial: true) { _, id in
            if id != nil { screen = .today }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            store.syncReminders()
            // Also catches the 4 AM rollover while the app stays open.
            while !Task.isCancelled {
                store.refreshDay()
                store.syncAdventure()
                await store.refreshSteps()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }
}

struct CelebrationOverlay: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let party = store.celebration {
                HStack(spacing: 14) {
                    Image(systemName: party.newLevel != nil ? "crown.fill" : party.dayCleared ? "trophy.fill" : "sparkles")
                        .font(.title)
                        .symbolEffect(.bounce, options: .nonRepeating, value: party.id)
                    VStack(alignment: .leading) {
                        Text(party.headline).font(.title2.bold())
                        Text(party.subtitle).font(.subheadline)
                    }
                }
                .foregroundStyle(Color.onAccent)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.accentColor, in: .rect(cornerRadius: 24))
                .shadow(color: .black.opacity(0.3), radius: 16, y: 6)
                .padding(.horizontal)
                .onTapGesture { store.celebration = nil }
                .accessibilityElement(children: .combine)
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                .id(party.id)
            }
        }
        .animation(.spring(duration: 0.4), value: store.celebration)
        .sensoryFeedback(trigger: store.celebration) { _, new in
            guard let new else { return nil }
            return new.newLevel != nil || new.dayCleared ? .success : .impact(weight: .medium)
        }
        .task(id: store.celebration) {
            guard let party = store.celebration else { return }
            AccessibilityNotification.Announcement("\(party.headline) \(party.subtitle)").post()
            try? await Task.sleep(for: .seconds(2.5))
            if store.celebration == party { store.celebration = nil }
        }
    }
}
