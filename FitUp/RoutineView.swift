import FitUpCore
import SwiftUI

/// Runs on end dates, so the countdown stays right after the app was in the background.
struct RoutineClock: Equatable {
    let durations: [TimeInterval]
    private(set) var index = 0
    private(set) var started = false
    private var end: Date?
    private var left: TimeInterval

    init(steps: [ExerciseStep]) {
        durations = steps.map { TimeInterval(max(1, $0.seconds)) }
        left = durations.first ?? 0
    }

    var isRunning: Bool { end != nil }
    var isFinished: Bool { index >= durations.count }

    func remaining(at now: Date) -> TimeInterval { max(0, end?.timeIntervalSince(now) ?? left) }

    func fraction(at now: Date) -> Double { isFinished ? 0 : remaining(at: now) / durations[index] }

    mutating func play(at now: Date) {
        guard !isFinished, end == nil else { return }
        started = true
        end = now.addingTimeInterval(left)
    }

    mutating func pause(at now: Date) {
        left = remaining(at: now)
        end = nil
    }

    mutating func skip(at now: Date) { moveOn(from: now) }

    /// May pass several steps at once after a long time in the background.
    mutating func tick(at now: Date) {
        while let end, now >= end { moveOn(from: end) }
    }

    private mutating func moveOn(from date: Date) {
        index += 1
        left = isFinished ? 0 : durations[index]
        end = isRunning && !isFinished ? date.addingTimeInterval(left) : nil
    }
}

struct RoutineView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var clock: RoutineClock
    let quest: Quest

    init(quest: Quest) {
        self.quest = quest
        _clock = State(initialValue: RoutineClock(steps: quest.steps))
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                ScrollView {
                    VStack(spacing: 20) {
                        if let advice = store.advice, advice != .notImproving { AdviceBanner(advice: advice) }
                        if clock.isFinished { finished } else { step(quest.steps[clock.index], now: context.date) }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: context.date) { _, now in clock.tick(at: now) }
            }
            .arenaBackground()
            .safeAreaInset(edge: .bottom) { controls.padding().background(Color.arena) }
            .navigationTitle(quest.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: clock.index)
        .onChange(of: clock.index) { SoundPlayer.shared.play(clock.isFinished ? .finish : .step) }
        .onChange(of: clock.isRunning) { _, running in UIApplication.shared.isIdleTimerDisabled = running }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func step(_ step: ExerciseStep, now: Date) -> some View {
        let seconds = Int(clock.remaining(at: now).rounded(.up))
        return VStack(spacing: 20) {
            Text("Step \(clock.index + 1) of \(quest.steps.count)")
                .font(.subheadline.bold()).foregroundStyle(Color.accentColor)
            VStack(spacing: 6) {
                Text(step.name).font(.largeTitle.bold()).fontDesign(.rounded)
                if !step.dose.isEmpty { Text(step.dose).font(.title3) }
            }
            ZStack {
                Circle().stroke(Color.track, lineWidth: 16)
                Circle().trim(from: 0, to: clock.fraction(at: now))
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: clock.fraction(at: now))
                Text(Duration.seconds(seconds), format: .time(pattern: .minuteSecond))
                    .font(.largeTitle.bold().monospacedDigit())
            }
            .frame(width: 220, height: 220)
            .padding(8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Time left")
            .accessibilityValue("\(seconds) seconds")
            .accessibilityAddTraits(.updatesFrequently)
            if !step.cue.isEmpty { Text(step.cue).font(.title3).foregroundStyle(.secondary) }
            if clock.index + 1 < quest.steps.count {
                Text("Next: \(quest.steps[clock.index + 1].name)").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
    }

    private var finished: some View {
        VStack(spacing: 16) {
            Image(systemName: "trophy.fill").font(.system(size: 90)).foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text("Routine complete").font(.largeTitle.bold()).fontDesign(.rounded)
            Text("Claim your XP.").font(.title3).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(.top, 60)
    }

    @ViewBuilder private var controls: some View {
        if clock.isFinished {
            Button("Finish, +\(quest.xp) XP") {
                store.complete(quest)
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
        } else {
            VStack(spacing: 8) {
                Button(clock.isRunning ? "Pause" : clock.started ? "Resume" : "Start",
                       systemImage: clock.isRunning ? "pause.fill" : "play.fill") {
                    if clock.isRunning { clock.pause(at: .now) } else { clock.play(at: .now) }
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Skip step", systemImage: "forward.fill") { clock.skip(at: .now) }
                    .font(.headline)
                    .frame(minHeight: 44)
            }
        }
    }
}
