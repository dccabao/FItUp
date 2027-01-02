import FitUpCore
import SwiftUI

/// An item in a frame of its rarity. Worn items also show the glow of their upgrades.
struct ItemIcon: View {
    let hero: Adventure
    let item: Item

    var body: some View {
        PixelCache.item(item, for: hero.heroClass, glow: hero.isEquipped(item) ? hero.look.glow[item.kind] ?? 0 : 0)
            .resizable()
            .scaledToFit()
            .padding(3)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(item.rarity.color.opacity(0.15), in: .rect(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(item.rarity.color, lineWidth: 2) }
            .accessibilityHidden(true)
    }
}

extension Adventure {
    /// Upgrades belong to the slot, so a worn item shows them next to its own power.
    func powerText(_ item: Item) -> String {
        let extra = isEquipped(item) ? 2 * upgradeLevel(item.slot) : 0
        return "\(item.power) power\(extra > 0 ? " +\(extra) from upgrades" : "")"
    }
}

/// The way into the inventory and the chests, on the Hero tab.
struct InventoryCard: View {
    let hero: Adventure
    let openInventory: () -> Void
    let openChests: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if hero.chestCount > 0 {
                Button(action: openChests) {
                    HStack(spacing: 12) {
                        PixelCache.chest(open: false).resizable().scaledToFit().frame(width: 52, height: 44)
                        Text("^[\(hero.chestCount) chest](inflect: true) to open").font(.headline)
                        Spacer(minLength: 0)
                        Text("Open").font(.headline).foregroundStyle(Color.ember)
                    }
                    .frame(minHeight: 48)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                Divider()
            }
            Button(action: openInventory) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        title
                        Spacer()
                        room
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading) { title; room }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .cardStyle()
        .overlay { if hero.chestCount > 0 { RoundedRectangle(cornerRadius: 20).strokeBorder(Color.ember, lineWidth: 2) } }
    }

    private var title: some View { Label("Inventory", systemImage: "backpack.fill").font(.headline) }
    private var room: some View {
        Text("\(hero.bag.count) of \(Adventure.bagLimit)").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
    }
}

// MARK: Inventory

struct InventoryView: View {
    private enum Order: String, CaseIterable { case rarity = "Rarity", power = "Power", newest = "Newest" }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var slot: ItemSlot?
    @State private var order = Order.rarity
    @State private var selected: Item?
    /// Items marked for salvage. Nil outside of that mode.
    @State private var marked: Set<Int>?
    @State private var confirming = false
    @State private var showingChests = false

    var body: some View {
        NavigationStack {
            if let hero = store.state.adventure {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Marking needs the room for the bag.
                        if marked == nil {
                            HeroPortrait(look: hero.look).frame(maxWidth: .infinity).frame(height: 170)
                            worn(hero)
                            if hero.chestCount > 0 {
                                Button { showingChests = true } label: { Text("Open ^[\(hero.chestCount) chest](inflect: true)") }
                                    .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                        filters(hero)
                        bag(hero)
                        materials(hero)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
                .safeAreaInset(edge: .bottom) { if marked != nil { salvageBar(hero) } }
                .arenaBackground()
                .navigationTitle("Inventory")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(marked == nil ? "Salvage" : "Cancel") { marked = marked == nil ? [] : nil }
                    }
                    ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
                }
                .sheet(item: $selected) { ItemSheet(item: $0) }
                .sheet(isPresented: $showingChests) { ChestsView() }
            }
        }
    }

    private func worn(_ hero: Adventure) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44, maximum: 60), spacing: 8)], spacing: 8) {
            ForEach(ItemSlot.allCases) { slot in
                if let item = hero.item(in: slot) {
                    Button { selected = item } label: { ItemIcon(hero: hero, item: item).aspectRatio(1, contentMode: .fit) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Worn \(slot.title): \(item.name(for: hero.heroClass)), \(item.rarity.title)")
                } else {
                    RoundedRectangle(cornerRadius: 10).strokeBorder(Color.track, style: StrokeStyle(lineWidth: 2, dash: [4]))
                        .aspectRatio(1, contentMode: .fit)
                        .accessibilityElement()
                        .accessibilityLabel("No \(slot.noun)")
                }
            }
        }
        .cardStyle()
    }

    private func filters(_ hero: Adventure) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack { slotPicker; Spacer(); orderPicker }
            VStack(alignment: .leading) { slotPicker; orderPicker }
        }
    }

    private var slotPicker: some View {
        Picker("Type", selection: $slot) {
            Text("All types").tag(ItemSlot?.none)
            ForEach(ItemSlot.allCases) { Text($0.title).tag(ItemSlot?.some($0)) }
        }
        .frame(minHeight: 44)
    }

    private var orderPicker: some View {
        Picker("Sort by", selection: $order) { ForEach(Order.allCases, id: \.self) { Text($0.rawValue) } }.frame(minHeight: 44)
    }

    private func items(_ hero: Adventure) -> [Item] {
        hero.bag.filter { (slot == nil || $0.slot == slot) && !hero.isEquipped($0) }.sorted { a, b in
            switch order {
            case .rarity: (a.rarity.rawValue, a.power, a.id) > (b.rarity.rawValue, b.power, b.id)
            case .power: (a.power, a.id) > (b.power, b.id)
            case .newest: a.id > b.id
            }
        }
    }

    private func bag(_ hero: Adventure) -> some View {
        let items = items(hero)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                CardTitle("Bag")
                Spacer()
                Text("\(hero.bag.count) of \(Adventure.bagLimit)").font(.subheadline.monospacedDigit())
                    .foregroundStyle(hero.bagRoom == 0 ? Color.ember : .secondary)
            }
            if hero.bagRoom == 0 { Text("Your bag is full. Salvage a few items to open more chests.").font(.subheadline) }
            if items.isEmpty { Text("No spare items here. Bosses drop chests.").font(.subheadline).foregroundStyle(.secondary) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 10)], spacing: 10) {
                ForEach(items) { item in cell(item, hero) }
            }
        }
        .cardStyle()
    }

    private func cell(_ item: Item, _ hero: Adventure) -> some View {
        let locked = hero.isLocked(item)
        let change = item.power - (hero.item(in: item.slot)?.power ?? 0)
        let isMarked = marked?.contains(item.id) == true
        return Button {
            guard marked != nil else { return selected = item }
            guard !locked else { return }
            if isMarked { marked?.remove(item.id) } else { marked?.insert(item.id) }
        } label: {
            VStack(spacing: 4) {
                ItemIcon(hero: hero, item: item).aspectRatio(1, contentMode: .fit)
                    .overlay(alignment: .topTrailing) {
                        if locked || isMarked {
                            Image(systemName: locked ? "lock.fill" : "checkmark.circle.fill").font(.caption.bold())
                                .foregroundStyle(locked ? Color.primary : .ember).padding(3).background(Color.card, in: .circle).padding(2)
                        }
                    }
                Label("\(item.power)", systemImage: change > 0 ? "arrow.up" : "bolt.fill").font(.caption.bold().monospacedDigit())
                    .foregroundStyle(change > 0 ? Color.accentColor : .secondary)
                    // The number has to fit under its picture.
                    .dynamicTypeSize(...(.xxLarge))
            }
            .opacity(marked != nil && locked ? 0.4 : 1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name(for: hero.heroClass)), \(item.rarity.title), \(item.power) power\(locked ? ", locked" : "")")
        .accessibilityValue(change > 0 ? "\(change) stronger than yours" : "")
        .accessibilityAddTraits(isMarked ? .isSelected : [])
    }

    private func materials(_ hero: Adventure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            CardTitle("Materials")
            MaterialGrid(hero: hero)
            ForEach(hero.activeBrews, id: \.brew) { BrewLine(brew: $0.brew, seconds: $0.seconds) }
        }
        .cardStyle()
    }

    private func salvageBar(_ hero: Adventure) -> some View {
        let chosen = hero.bag.filter { marked?.contains($0.id) == true && !hero.isLocked($0) && !hero.isEquipped($0) }
        let gain = chosen.reduce(0) { $0 + $1.salvage }
        let precious = chosen.count { $0.rarity >= .rare }
        return VStack(spacing: 8) {
            Button("Mark all commons no stronger than yours") {
                let weak = items(hero).filter { $0.rarity == .common && !hero.isLocked($0) && $0.power <= hero.item(in: $0.slot)?.power ?? 0 }
                marked?.formUnion(weak.map(\.id))
            }
            .frame(minHeight: 44)
            Button(chosen.isEmpty ? "Tap items to mark them" : "Salvage \(chosen.count) for \(gain) wood and \(gain) ore") {
                if precious > 0 { confirming = true } else { salvage(chosen) }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(chosen.isEmpty)
        }
        .padding()
        .background(.regularMaterial)
        .confirmationDialog("Salvage \(precious) rare or better item\(precious == 1 ? "" : "s")?", isPresented: $confirming, titleVisibility: .visible) {
            Button(chosen.count == 1 ? "Salvage it" : "Salvage all \(chosen.count)", role: .destructive) { salvage(chosen) }
        } message: {
            Text(chosen.count == 1 ? "You can't get it back." : "You can't get them back.")
        }
    }

    private func salvage(_ items: [Item]) {
        store.update { $0.salvage(items) }
        marked = nil
    }
}

/// One item next to the one that is worn.
private struct ItemSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let item: Item
    @State private var confirming = false

    var body: some View {
        if let hero = store.state.adventure {
            let worn = hero.item(in: item.slot)
            let locked = hero.isLocked(item)
            ScrollView {
                VStack(spacing: 12) {
                    ItemIcon(hero: hero, item: item).frame(width: 80, height: 80)
                    ItemText(hero: hero, item: item)
                    if let worn, worn != item {
                        HStack(spacing: 12) {
                            ItemIcon(hero: hero, item: worn).frame(width: 44, height: 44)
                            Text("You wear \(worn.name(for: hero.heroClass)), \(hero.powerText(worn))").font(.subheadline)
                            Spacer(minLength: 0)
                        }
                    }
                    if !hero.isEquipped(item) {
                        StatChangeList(hero: hero, item: item)
                    }
                    ButtonRow {
                        Button(locked ? "Unlock" : "Lock", systemImage: locked ? "lock.open.fill" : "lock.fill") { store.update { $0.toggleLock(item) } }
                        if !hero.isEquipped(item) {
                            Button("Salvage", systemImage: "hammer.fill") {
                                if item.rarity >= .rare { confirming = true } else { salvage() }
                            }
                            .disabled(locked)
                        }
                    }
                    .frame(minHeight: 44)
                    Text("Salvage gives \(item.salvage) wood and \(item.salvage) ore. Locked items can't be salvaged.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding(24)
            }
            // Always in sight, however long the list above is.
            .safeAreaInset(edge: .bottom) {
                if !hero.isEquipped(item) {
                    Button("Equip") {
                        store.update { $0.equip(item) }
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(Color.card)
                }
            }
            // The comparison needs the full height to show before Equip.
            .presentationDetents(hero.isEquipped(item) ? [.medium, .large] : [.large])
            .presentationBackground(Color.card)
            .confirmationDialog("Salvage this \(item.rarity.title.lowercased()) item?", isPresented: $confirming, titleVisibility: .visible) {
                Button("Salvage", role: .destructive) { salvage() }
            } message: {
                Text("You can't get it back.")
            }
        }
    }

    private func salvage() {
        store.update { $0.salvage(item) }
        dismiss()
    }
}

/// The stat sheet before and after, shown before equipping.
private struct StatChangeList: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let hero: Adventure
    let item: Item

    var body: some View {
        // At the largest text sizes the numbers go below the name, so nothing breaks in the middle.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())
        let changes = hero.changes(wearing: item, level: store.state.level.level)
        VStack(alignment: .leading, spacing: 6) {
            Text(changes.isEmpty ? "No change for your hero" : "If you equip it").font(.subheadline.bold())
            ForEach(changes) { change in
                layout {
                    Text(change.name)
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    // One text, so both numbers shrink together.
                    let after = Text("\(change.afterText) \(Image(systemName: change.isBetter ? "arrow.up" : "arrow.down"))").bold()
                        .foregroundStyle(change.isBetter ? Color.accentColor : .ember)
                    Text("\(Text("\(change.beforeText) →").foregroundStyle(.secondary)) \(after)")
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                }
                .font(.subheadline.monospacedDigit())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(change.name), \(change.beforeText) to \(change.afterText)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.track.opacity(0.4), in: .rect(cornerRadius: 12))
    }
}

private struct ItemText: View {
    let hero: Adventure
    let item: Item
    /// The item worn before this one came in.
    var before: Int?

    var body: some View {
        let change = item.power - (before ?? hero.item(in: item.slot)?.power ?? 0)
        VStack(spacing: 4) {
            Text(item.rarity.title.uppercased()).font(.caption.bold()).foregroundStyle(item.rarity.color)
            Text(item.name(for: hero.heroClass)).font(.title2.bold()).fontDesign(.rounded)
            Text("\(hero.powerText(item)), \(item.statText)").font(.subheadline)
            if change != 0 {
                Text(change > 0 ? "\(change) stronger than yours" : "\(-change) weaker than yours").font(.subheadline.bold())
                    .foregroundStyle(change > 0 ? Color.accentColor : .secondary)
            }
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Chests

/// Opens chests one by one with a reveal, or all at once.
struct ChestsView: View {
    private enum Step: Equatable { case closed, shaking, open(Item), all([Item]) }

    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = Step.closed
    /// Power of the gear in that slot before the chest was opened.
    @State private var before = 0
    @State private var burst = false

    var body: some View {
        NavigationStack {
            if let hero = store.state.adventure {
                ScrollView {
                    VStack(spacing: 20) {
                        switch step {
                        case .closed, .shaking: closed(hero)
                        case .open(let item): opened(item, hero)
                        case .all(let items): everything(items, hero)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                }
                .safeAreaInset(edge: .bottom) { buttons(hero).padding().background(.regularMaterial) }
                .arenaBackground()
                .navigationTitle(hero.chestCount > 0 ? "\(hero.chestCount) left" : "Chests")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { dismiss() } }
                .sensoryFeedback(trigger: step) { _, new in
                    switch new {
                    case .closed: nil
                    case .shaking: .impact(weight: .light)
                    case .open(let item): item.rarity >= .legendary ? .success : .impact(weight: .heavy)
                    case .all: .success
                    }
                }
            }
        }
    }

    private func closed(_ hero: Adventure) -> some View {
        Button(action: openOne) {
            PixelCache.chest(open: false).resizable().scaledToFit().frame(width: 220, height: 180)
                .phaseAnimator([0.0, -6, 6, -4, 4, 0], trigger: step == .shaking) { chest, angle in
                    chest.rotationEffect(.degrees(reduceMotion || step != .shaking ? 0 : angle))
                } animation: { _ in .linear(duration: 0.07) }
        }
        .buttonStyle(.plain)
        .disabled(hero.chestCount == 0 || hero.bagRoom == 0)
        .accessibilityLabel("Open a chest")
    }

    private func opened(_ item: Item, _ hero: Adventure) -> some View {
        VStack(spacing: 20) {
            ZStack {
                if !reduceMotion {
                    Rays().fill(item.rarity.color.opacity(0.35)).frame(width: 280, height: 280)
                        .rotationEffect(.degrees(burst ? 40 : 0)).scaleEffect(burst ? 1 : 0.2)
                }
                PixelCache.chest(open: true).resizable().scaledToFit().frame(width: 130, height: 106).offset(y: 86)
                ItemIcon(hero: hero, item: item).frame(width: 120, height: 120)
                    .background(Color.card, in: .rect(cornerRadius: 10))
                    .scaleEffect(burst || reduceMotion ? 1 : 0.3)
                    .offset(y: burst || reduceMotion ? -24 : 70)
            }
            .frame(height: 280)
            .onAppear { withAnimation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.4)) { burst = true } }
            ItemText(hero: hero, item: item, before: before)
            // One short text, so it fits above the buttons.
            let changes = hero.changes(wearing: item, level: store.state.level.level).map(\.text).joined(separator: ", ")
            Text(hero.isEquipped(item) ? "Your hero wears it now." : changes.isEmpty ? "No change for your hero" : "If you equip it: \(changes)")
                .font(.subheadline).multilineTextAlignment(.center)
        }
    }

    private func everything(_ items: [Item], _ hero: Adventure) -> some View {
        VStack(spacing: 16) {
            Text("You got ^[\(items.count) item](inflect: true)").font(.title3.bold())
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 12) {
                ForEach(items.sorted { ($0.rarity.rawValue, $0.power) > ($1.rarity.rawValue, $1.power) }) { item in
                    VStack(spacing: 4) {
                        ItemIcon(hero: hero, item: item).aspectRatio(1, contentMode: .fit)
                        Text("\(item.power)").font(.caption.bold().monospacedDigit())
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(item.name(for: hero.heroClass)), \(item.rarity.title), \(item.power) power")
                }
            }
        }
    }

    @ViewBuilder
    private func buttons(_ hero: Adventure) -> some View {
        VStack(spacing: 8) {
            if hero.chestCount > 0, hero.bagRoom == 0 {
                Text("Your bag is full. Salvage a few items in the inventory first. The chests wait for you.").font(.subheadline)
            }
            // Side by side, so the item above keeps the room on a small iPhone.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 32) { extraButtons(hero) }
                VStack(spacing: 8) { extraButtons(hero) }
            }
            if hero.chestCount > 0, hero.bagRoom > 0 {
                Button(step == .closed || step == .shaking ? "Open" : "Open the next one", action: openOne)
                    .buttonStyle(PrimaryButtonStyle()).disabled(step == .shaking)
            } else {
                Button("Done") { dismiss() }.buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    @ViewBuilder
    private func extraButtons(_ hero: Adventure) -> some View {
        if case .open(let item) = step, !hero.isEquipped(item) {
            Button("Equip") { store.update { $0.equip(item) } }.buttonStyle(.bordered).frame(minHeight: 44)
        }
        if hero.chestCount > 1, hero.bagRoom > 0 {
            Button("Open all") {
                let items = store.update { $0.openChests(.max) }
                play(items.map(\.rarity).max() ?? .common)
                step = .all(items)
            }
            .frame(minHeight: 44).disabled(step == .shaking)
        }
    }

    private func openOne() {
        guard step != .shaking else { return }
        step = .shaking
        Task {
            if !reduceMotion { try? await Task.sleep(for: .seconds(0.45)) }
            let worn = store.state.adventure
            guard let item = store.update({ $0.openChests() }).first else { return step = .closed }
            before = worn?.item(in: item.slot)?.power ?? 0
            burst = false
            play(item.rarity)
            step = .open(item)
        }
    }

    private func play(_ rarity: Rarity) {
        SoundPlayer.shared.playFight(rarity >= .legendary ? "loot-rare" : "loot", volume: 0.9, always: true, overPause: true)
    }
}

/// Light beams behind a reveal.
private struct Rays: Shape {
    func path(in rect: CGRect) -> Path {
        let (center, radius, count) = (CGPoint(x: rect.midX, y: rect.midY), rect.width / 2, 12)
        return Path { path in
            for ray in 0..<count {
                let (from, to) = (Double(ray) / Double(count) * 2 * .pi, (Double(ray) + 0.5) / Double(count) * 2 * .pi)
                path.move(to: center)
                path.addLine(to: CGPoint(x: center.x + radius * cos(from), y: center.y + radius * sin(from)))
                path.addLine(to: CGPoint(x: center.x + radius * cos(to), y: center.y + radius * sin(to)))
                path.closeSubpath()
            }
        }
    }
}
