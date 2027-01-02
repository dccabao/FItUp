import FitUpCore
import SwiftUI

/// Act 1: where the story is, the fight against its boss, and the reward.
struct StoryCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                CardTitle("Act 1: \(Act1.title)")
                Text(Act1.place).font(.caption).foregroundStyle(.secondary)
            }
            if let chapter = hero.storyChapter {
                page(chapter.title, chapter.text)
                let done = hero.count(chapter)
                MeterBar(fraction: Double(done) / Double(chapter.goal), color: .ember)
                Text("\(chapter.enemy.title): \(done) of \(chapter.goal) beaten").font(.subheadline.bold().monospacedDigit())
                Text("Your hero meets them in the forest, all by itself.").font(.subheadline).foregroundStyle(.secondary)
            } else if !hero.storyBeaten {
                page("The \(Act1.bossName)", Act1.bossText)
                if hero.inStory {
                    Text("The fight is on.").font(.subheadline.bold())
                } else {
                    Button("Fight the \(Act1.bossName)") { store.update { $0.send(to: .story) } }.buttonStyle(PrimaryButtonStyle())
                    if let last = hero.lastFight, last.act != nil, !last.won {
                        Text("Last try: \(last.ending)").font(.subheadline)
                        Label(hero.defeatHint(level: store.state.level.level), systemImage: "lightbulb.fill")
                            .font(.subheadline.bold()).foregroundStyle(Color.ember)
                    }
                    Text("One try takes about half a minute, or less for a strong hero. Losing costs nothing, and the run goes on after it.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(BossPhase.allCases, id: \.self) { page($0.title, $0.detail) }
                    }
                    .padding(.top, 8)
                } label: {
                    Text("How it fights").multilineTextAlignment(.leading)
                }
                .font(.subheadline.bold()).frame(minHeight: 44)
            } else {
                page("The road is open", Act1.ending)
                if hero.storyRewardWaits {
                    Text("Pick one reward").font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                    ForEach(StoryReward.allCases) { reward in
                        Button { store.update { $0.pickStoryReward(reward) } } label: {
                            ChoiceRow(symbol: reward.symbol, title: reward.title, detail: reward.detail, color: .ember)
                        }
                        .buttonStyle(.plain)
                    }
                } else if let reward = hero.pickedStoryReward {
                    Label("You took: \(reward.title)", systemImage: reward.symbol).font(.subheadline.bold()).foregroundStyle(Color.ember)
                }
            }
            let past = Act1.chapters.filter { $0.id < hero.storyChapter?.id ?? .max }
            if !past.isEmpty {
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(past) { page($0.title, $0.text) }
                        if hero.storyBeaten { page("The \(Act1.bossName)", Act1.bossText) }
                    }
                    .padding(.top, 8)
                } label: {
                    Text("The story so far").multilineTextAlignment(.leading)
                }
                .font(.subheadline.bold()).frame(minHeight: 44)
            }
        }
        .cardStyle()
    }

    private func page(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.bold())
            Text(text).font(.subheadline).fontWeight(.regular)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The phase of the story boss and what it does next. It changes on whole seconds, like the picture.
struct StoryTell: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: 1)) { timeline in
            let level = store.state.level.level
            if let hero = store.state.adventure(at: timeline.date, level: level), hero.inStory {
                let moment = hero.moment(at: timeline.date.timeIntervalSinceReferenceDate, level: level)
                VStack(alignment: .leading, spacing: 2) {
                    Text(moment.story?.phase.title ?? "Your hero is down").font(.headline).foregroundStyle(Color.ember)
                    Text(moment.story.map { "\($0.tell)." } ?? "It gets up and goes back to the run.").font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
