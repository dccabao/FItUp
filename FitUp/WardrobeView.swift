import FitUpCore
import SwiftUI

/// Pulls, and the looks they gave.
struct WardrobeView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var slot = CosmeticSlot.outfit
    @State private var pulling = false
    @State private var crafting: Cosmetic?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let hero = store.state.adventure {
                    VStack(spacing: 12) {
                        HeroPortrait(look: hero.look).frame(height: 180)
                        pullCard(hero.wardrobe)
                        collection(hero)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
            .arenaBackground()
            .navigationTitle("Wardrobe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .fullScreenCover(isPresented: $pulling) { PullView() }
        .alert(crafting?.name ?? "", isPresented: isCrafting, presenting: crafting) { cosmetic in
            if store.state.adventure?.wardrobe.canCraft(cosmetic) == true {
                Button("Craft") {
                    store.update { if $0.craft(cosmetic) { $0.wear(cosmetic) } }
                }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { cosmetic in
            Text("\(cosmetic.rarity.title). Comes from pulls, or craft it for \(cosmetic.rarity.craftShards) shards. You have \(store.state.adventure?.wardrobe.shards ?? 0).")
        }
        .sensoryFeedback(.selection, trigger: store.state.adventure?.look)
    }

    private var isCrafting: Binding<Bool> {
        Binding { crafting != nil } set: { if !$0 { crafting = nil } }
    }

    private func pullCard(_ wardrobe: Wardrobe) -> some View {
        let pulls = Text("^[\(wardrobe.pulls) pull](inflect: true)").font(.title2.bold().monospacedDigit())
        let shards = Label("\(wardrobe.shards) shards", systemImage: "diamond.fill")
            .font(.headline.monospacedDigit()).foregroundStyle(Color.violet)
        return VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack { pulls; Spacer(); shards }
                VStack(alignment: .leading, spacing: 4) { pulls; shards }
            }
            if wardrobe.pulls > 0 {
                Button("Pull") { pulling = true }.buttonStyle(PrimaryButtonStyle())
            } else {
                Text("Clear today's tasks to earn the next one.").font(.subheadline).foregroundStyle(.secondary)
            }
            Text("Legendary or better within ^[\(wardrobe.legendaryIn) pull](inflect: true). Ancient within \(wardrobe.ancientIn).")
                .font(.subheadline)
            DisclosureGroup("Odds and how to earn pulls") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Rarity.allCases.filter { $0.pullPercent > 0 }, id: \.self) { rarity in
                        HStack {
                            Text(rarity.title).foregroundStyle(rarity.color).bold()
                            Spacer()
                            Text("\(rarity.pullPercent)%").monospacedDigit()
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Text("A cleared day gives 1 pull, and every 7th cleared day gives 2 more. A new level gives 1, once a day at most. A new stage gives 3.")
                    Text("Duplicates become shards, which craft the look you want. Pulls give looks only, never expire and can't be bought.")
                }
                .font(.subheadline)
                .padding(.top, 8)
            }
            .font(.subheadline.bold())
        }
        .cardStyle()
    }

    private func collection(_ hero: Adventure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Looks, \(Cosmetic.all.count { hero.wardrobe.owns($0) }) of \(Cosmetic.all.count)")
                .font(.headline).accessibilityAddTraits(.isHeader)
            Picker("Type", selection: $slot) {
                ForEach(CosmeticSlot.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 140 : 96), alignment: .top)], spacing: 12) {
                ForEach(Cosmetic.all.filter { $0.slot == slot }) { tile($0, hero: hero) }
            }
        }
        .cardStyle()
    }

    private func tile(_ cosmetic: Cosmetic, hero: Adventure) -> some View {
        let owned = hero.wardrobe.owns(cosmetic)
        let worn = hero.wardrobe.cosmetic(in: cosmetic.slot) == cosmetic
        return Button {
            if owned { store.update { $0.wear(cosmetic) } } else { crafting = cosmetic }
        } label: {
            VStack(spacing: 6) {
                Group {
                    if cosmetic.slot == .title {
                        Image(systemName: "quote.bubble.fill").font(.largeTitle).foregroundStyle(cosmetic.rarity.color)
                    } else {
                        HeroPortrait(look: hero.look(trying: cosmetic))
                    }
                }
                .frame(width: 76, height: 76)
                .opacity(owned ? 1 : 0.5)
                .overlay(alignment: .bottomTrailing) {
                    if !owned || worn {
                        Image(systemName: worn ? "checkmark.circle.fill" : "lock.circle.fill")
                            .font(.title3)
                            // Stays small at large text sizes, so it never covers the hero.
                            .dynamicTypeSize(...(.large))
                            .foregroundStyle(worn ? Color.accentColor : Color.secondary)
                            .background(Color.card, in: .circle)
                    }
                }
                Text(cosmetic.name).font(.caption.bold())
                Text(cosmetic.isStarter ? "Basic" : cosmetic.rarity.title).font(.caption2).foregroundStyle(cosmetic.rarity.color)
            }
            .multilineTextAlignment(.center)
            .padding(8)
            .frame(maxWidth: .infinity)
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(worn ? Color.accentColor : Color.track, lineWidth: 2) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(cosmetic.name), \(cosmetic.rarity.title)")
        .accessibilityValue(worn ? "Wearing it" : owned ? "Owned" : "Locked")
        .accessibilityHint(owned ? "Wears it" : "Shows the craft cost")
        .accessibilityAddTraits(.isButton)
    }
}
