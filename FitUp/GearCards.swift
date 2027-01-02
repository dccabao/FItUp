import FitUpCore
import SwiftUI

/// What an item gives by itself. Two columns, or one at the largest text sizes.
struct ItemFactList: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let hero: Adventure
    let item: Item

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .topLeading), count: typeSize.isAccessibilitySize ? 1 : 2)
        VStack(alignment: .leading, spacing: 8) {
            Text("This item").font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                ForEach(item.facts(for: hero.heroClass)) { fact in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(fact.name).font(.caption).foregroundStyle(.secondary)
                        Text(fact.value).font(.subheadline.bold().monospacedDigit())
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            let upgrade = hero.isEquipped(item) ? hero.upgradeLevel(item.slot) : 0
            if upgrade > 0 {
                Text("+\(upgrade) upgrades add \(2 * upgrade) Power\(item.kind == .weapon ? "" : item.weight == nil ? " and resistance" : " and Armor"). They stay with the slot.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.track.opacity(0.4), in: .rect(cornerRadius: 12))
    }
}

/// Lines of the hero's stat sheet, before and after.
struct StatChangeList: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: String
    let changes: [StatChange]
    var note: String?

    /// Before equipping, or what a worn item adds.
    init(hero: Adventure, item: Item, level: Int) {
        let worn = hero.isEquipped(item)
        changes = worn ? hero.effect(ofWorn: item, level: level) : hero.changes(wearing: item, level: level)
        title = changes.isEmpty ? "No change for your hero" : worn ? "What it does for your hero" : "If you equip it"
        if hero.wastesArmor(wearing: item, level: level) { note = "Your damage reduction is at its limit, so Armor changes nothing here." }
    }

    init(title: String, changes: [StatChange]) { (self.title, self.changes) = (title, changes) }

    var body: some View {
        // At the largest text sizes the numbers go below the name, so nothing breaks in the middle.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
            ForEach(changes) { change in
                layout {
                    Text(change.name)
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    // One text, so both numbers shrink together.
                    Text("\(Text("\(change.beforeText) → \(change.afterText)").foregroundStyle(.secondary))  \(Text(change.difference).bold().foregroundStyle(change.isBetter ? Color.accentColor : .ember))")
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .font(.subheadline.monospacedDigit())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(change.name), \(change.beforeText) to \(change.afterText)")
            }
            if let note { Text(note).font(.caption).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.track.opacity(0.4), in: .rect(cornerRadius: 12))
    }
}

/// The main results of an item in a line or two, each in its own color. The item sheet has the rest.
struct KeyChangesText: View {
    let changes: [StatChange]

    var body: some View {
        let key = changes.filter(\.isKey)
        if key.isEmpty {
            Text(changes.isEmpty ? "No change for your hero" : "Only small changes").foregroundStyle(.secondary)
        } else {
            key.enumerated().reduce(Text("")) { line, next in
                // The name and its number stay on one line.
                let words = next.element.text.replacing(" ", with: "\u{00A0}")
                return Text("\(line)\(next.offset > 0 ? "  " : "")\(Text(words).foregroundStyle(next.element.isBetter ? Color.accentColor : .ember))")
            }
        }
    }
}

/// Shown once to a hero from before weapons had a tempo and armor had a weight.
struct GearNewsCard: View {
    @Environment(GameStore.self) private var store
    let hero: Adventure

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Your gear does more now")
            Text("Weapons are fast, balanced or slow, and armor is light, medium or heavy. Yours are balanced and medium. Every item, look and upgrade is still here, and no stat went down.")
                .font(.subheadline)
            let changes = hero.gearNewsChanges(level: store.state.level.level)
            if !changes.isEmpty { StatChangeList(title: "Your hero, before and after", changes: changes) }
            Button("Got it") { store.update { $0.dismissGearNews() } }.buttonStyle(PrimaryButtonStyle())
        }
        .cardStyle()
    }
}

/// The stat sheet of the hero. It has the same numbers that the fight uses.
struct StatsCard: View {
    let hero: Adventure
    let level: Int

    var body: some View {
        let stats = hero.stats(level: level)
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Stats")
            ForEach(StatGroup.allCases) { group in
                if group != .attributes { Divider() }
                Text(group.title).font(.subheadline.bold()).foregroundStyle(Color.accentColor).accessibilityAddTraits(.isHeader)
                VStack(spacing: 10) {
                    ForEach(stats.lines.filter { $0.group == group && $0.isShown }) { line in
                        if line.name == "HP" {
                            // Goes down and up with the boss fight above.
                            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                                let now = hero.moment(at: timeline.date.timeIntervalSinceReferenceDate, level: level).hero
                                StatRow(line.name, "\(Int((now * line.value).rounded())) of \(line.text)", detail: line.detail)
                            }
                        } else {
                            StatRow(line.name, line.text, detail: line.detail)
                        }
                    }
                }
            }
        }
        .cardStyle()
    }
}
