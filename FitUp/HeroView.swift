import FitUpCore
import SwiftUI

/// The player's profile: avatar, pulls and collection.
struct HeroView: View {
    @Environment(GameStore.self) private var store
    @State private var slot = GearSlot.look
    @State private var pulling = false
    @State private var renaming = false
    @State private var newName = ""
    @State private var crafting: Gear?

    private var rewards: Rewards { store.state.rewards }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    profile
                    pullCard
                    collection
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .arenaBackground()
            .navigationTitle("Hero")
        }
        .fullScreenCover(isPresented: $pulling) { RewardView() }
        .alert("Your name", isPresented: $renaming) {
            TextField("Name", text: $newName)
            Button("Save") { store.rename(newName) }
            Button("Cancel", role: .cancel) {}
        }
        .alert(crafting?.name ?? "", isPresented: isCrafting, presenting: crafting) { gear in
            if rewards.canCraft(gear) {
                Button("Craft") { store.craft(gear) }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { gear in
            Text("\(gear.rarity.title). Costs \(gear.rarity.craftCost) shards. You have \(rewards.shards).")
        }
        .sensoryFeedback(.selection, trigger: rewards.equipped)
        .sensoryFeedback(.success, trigger: rewards.owned.count)
    }

    private var isCrafting: Binding<Bool> {
        Binding { crafting != nil } set: { if !$0 { crafting = nil } }
    }

    private var profile: some View {
        let level = store.state.level
        return VStack(spacing: 8) {
            AvatarView(rewards: rewards).frame(width: 180, height: 180)
            Button {
                newName = rewards.name
                renaming = true
            } label: {
                HStack {
                    Text(rewards.name.isEmpty ? "Add your name" : rewards.name).font(.title.bold()).fontDesign(.rounded)
                    Image(systemName: "pencil").foregroundStyle(.secondary).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Changes your name")
            Text(rewards.gear(in: .title).name).font(.headline).foregroundStyle(rewards.gear(in: .title).rarity.color)
            Text("Level \(level.level), \(level.rank)").font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private var pullCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack { pullCount; Spacer(); shardCount }
                VStack(alignment: .leading, spacing: 4) { pullCount; shardCount }
            }
            Button("Pull") { pulling = true }.buttonStyle(PrimaryButtonStyle()).disabled(rewards.pulls == 0)
            Text("Epic or better within ^[\(rewards.epicIn) pull](inflect: true). Legendary within \(rewards.legendaryIn).")
                .font(.subheadline)
            DisclosureGroup("Odds and how to earn pulls") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Rarity.allCases, id: \.self) { rarity in
                        HStack {
                            Text(rarity.title).foregroundStyle(rarity.color).bold()
                            Spacer()
                            Text("\(rarity.percent)%").monospacedDigit()
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Text("Clear a day for a chest with at least 1 pull. Every 7th chest has 2 extra. Level up for 1 pull, at most once a day. A new stage gives 3.")
                    Text("Duplicates become shards, which craft the item you want. Pulls never expire and can't be bought.")
                }
                .font(.subheadline)
                .padding(.top, 8)
            }
            .font(.subheadline.bold())
        }
        .cardStyle()
    }

    private var pullCount: some View {
        Text("^[\(rewards.pulls) pull](inflect: true)").font(.title2.bold().monospacedDigit())
    }

    private var shardCount: some View {
        Label("\(rewards.shards) shards", systemImage: "diamond.fill")
            .font(.headline.monospacedDigit()).foregroundStyle(Color.violet)
    }

    private var collection: some View {
        let items = Gear.all.filter { $0.slot == slot }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Collection, \(Gear.all.count { rewards.owns($0) }) of \(Gear.all.count)")
                .font(.headline).accessibilityAddTraits(.isHeader)
            Picker("Type", selection: $slot) {
                ForEach(GearSlot.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), alignment: .top)], spacing: 12) {
                ForEach(items) { tile($0) }
            }
        }
        .cardStyle()
    }

    private func tile(_ gear: Gear) -> some View {
        let owned = rewards.owns(gear)
        let worn = rewards.gear(in: gear.slot) == gear
        return Button {
            if owned { store.equip(gear) } else { crafting = gear }
        } label: {
            VStack(spacing: 6) {
                Group {
                    if gear.slot == .title {
                        Image(systemName: "quote.bubble.fill").font(.largeTitle).foregroundStyle(gear.rarity.color)
                    } else {
                        AvatarView(rewards: rewards, trying: gear)
                    }
                }
                .frame(width: 72, height: 72)
                .opacity(owned ? 1 : 0.35)
                .overlay(alignment: .bottomTrailing) {
                    if !owned || worn {
                        Image(systemName: worn ? "checkmark.circle.fill" : "lock.circle.fill")
                            .font(.title3)
                            .foregroundStyle(worn ? Color.accentColor : Color.secondary)
                            .background(Color.card, in: .circle)
                    }
                }
                Text(gear.name).font(.caption.bold())
                Text(gear.rarity.title).font(.caption2).foregroundStyle(gear.rarity.color)
            }
            .multilineTextAlignment(.center)
            .padding(8)
            .frame(maxWidth: .infinity)
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(worn ? Color.accentColor : Color.track, lineWidth: 2) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(gear.name), \(gear.rarity.title)")
        .accessibilityValue(worn ? "Equipped" : owned ? "Owned" : "Locked")
        .accessibilityHint(owned ? "Equips it" : "Shows the craft cost")
        .accessibilityAddTraits(.isButton)
    }
}
