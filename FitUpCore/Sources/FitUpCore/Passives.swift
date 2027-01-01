/// One step of a passive tree. Each level gives one point, and a point buys one rank.
public struct PassiveNode: Identifiable, Equatable, Sendable {
    /// Place in the tree. Saves use it, so don't reorder.
    public let id: String
    public let name: String
    /// For each rank.
    public let bonuses: Bonuses
    public let maxRank: Int
    public let row: Int
    /// From 0 on the left to 3 on the right. Halves sit between two lanes.
    public let lane: Double
    /// One of these needs `parentRanks` before this node opens. Empty for the first node and for a branch.
    public let parents: [String]
    /// Set for the branch of a specialization.
    public let spec: Int?

    public var isKeystone: Bool { maxRank == 1 }
}

extension HeroClass {
    static let parentRanks = 3
    /// Points in the class part before a specialization branch opens.
    static let branchPoints = 10

    private typealias Step = (name: String, bonuses: Bonuses)

    /// Built once, because every frame of a fight reads them.
    private static let trees: [HeroClass: [[PassiveNode]]] = Dictionary(uniqueKeysWithValues: allCases.map {
        ($0, [$0.makeNodes(spec: nil), $0.makeNodes(spec: 0), $0.makeNodes(spec: 1)])
    })

    public func passiveNodes(spec: Int?) -> [PassiveNode] { Self.trees[self]![spec.map { $0 + 1 } ?? 0] }

    private func makeNodes(spec: Int?) -> [PassiveNode] {
        let (root, lanes, branches) = passiveNames
        var nodes = [PassiveNode(id: "root", name: root.name, bonuses: root.bonuses, maxRank: 5, row: 0, lane: 1.5, parents: [], spec: nil)]
        for (lane, steps) in lanes.enumerated() {
            for (row, step) in steps.enumerated() {
                nodes.append(PassiveNode(
                    id: "\(lane).\(row)", name: step.name, bonuses: step.bonuses, maxRank: row == 2 ? 5 : 8, row: row + 1, lane: Double(lane),
                    parents: [row == 0 ? "root" : "\(lane).\(row - 1)"], spec: nil))
            }
        }
        guard let spec else { return nodes }
        for (index, step) in branches[spec].enumerated() {
            // The branch starts in the middle, splits into two sides and meets again at the keystone.
            let (row, lane, parents): (Int, Double, [Int]) = switch index {
            case 0: (4, 1.5, [])
            case 1: (5, 0.75, [0])
            case 2: (5, 2.25, [0])
            case 3: (6, 0.75, [1])
            case 4: (6, 2.25, [2])
            default: (7, 1.5, [3, 4])
            }
            nodes.append(PassiveNode(
                id: "s\(spec).\(index)", name: step.name, bonuses: step.bonuses, maxRank: index == 5 ? 1 : index > 2 ? 6 : 8,
                row: row, lane: lane, parents: parents.map { "s\(spec).\($0)" }, spec: spec))
        }
        return nodes
    }

    private var passiveNames: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        switch self {
        case .warrior: warriorPassives
        case .ranger: rangerPassives
        case .mage: magePassives
        case .monk: monkPassives
        case .engineer: engineerPassives
        }
    }

    private var warriorPassives: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        let lanes: [[Step]] = [
            [("Sharp Steel", Bonuses(crit: 1)), ("Giant's Bane", Bonuses(boss: 3)), ("Killing Weight", Bonuses(critDamage: 6))],
            [("Drilled Arms", Bonuses(skill: 3)), ("War Rhythm", Bonuses(haste: 2)), ("Last Word", Bonuses(skill: 5))],
            [("Long Reach", Bonuses(area: 5)), ("Open Wounds", Bonuses(ailment: 6)), ("Crowd Breaker", Bonuses(area: 6, ailment: 6))],
            [("Morning Drill", Bonuses(charge: 4)), ("Forced March", Bonuses(speed: 3)), ("Spoils", Bonuses(luck: 4))],
        ]
        let branches: [[Step]] = [
            [
                ("Wall of Iron", Bonuses(power: 2)),
                ("Steady Blade", Bonuses(basic: 5)),
                ("Hold the Line", Bonuses(boss: 3)),
                ("Old Scars", Bonuses(power: 3)),
                ("Duty", Bonuses(charge: 5)),
                ("Unbroken Line", Bonuses(basic: 240, skill: -40)),
            ],
            [
                ("Hot Blood", Bonuses(critDamage: 4)),
                ("Cruel Edge", Bonuses(crit: 1)),
                ("Deep Cuts", Bonuses(ailment: 6)),
                ("Trophy Rack", Bonuses(boss: 4)),
                ("Frenzy", Bonuses(haste: 3)),
                ("Red Harvest", Bonuses(power: -10, critDamage: 90)),
            ],
        ]
        return (("Battle Born", Bonuses(power: 2)), lanes, branches)
    }

    private var rangerPassives: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        let lanes: [[Step]] = [
            [("Keen Eye", Bonuses(crit: 1)), ("Soft Spot", Bonuses(critDamage: 4)), ("Big Game", Bonuses(boss: 5))],
            [("Quick Draw", Bonuses(haste: 2)), ("Full Quiver", Bonuses(skill: 3)), ("Never Empty", Bonuses(haste: 4))],
            [("Bitter Root", Bonuses(ailment: 7)), ("Wide Net", Bonuses(area: 5)), ("Creeping Venom", Bonuses(ailment: 9))],
            [("Long Stride", Bonuses(speed: 3)), ("Daily Hunt", Bonuses(charge: 4)), ("Lucky Feather", Bonuses(luck: 4))],
        ]
        let branches: [[Step]] = [
            [
                ("Set the Trap", Bonuses(area: 4)),
                ("Nightshade", Bonuses(ailment: 6)),
                ("Herd Sense", Bonuses(speed: 4)),
                ("Barbed Wire", Bonuses(skill: 4)),
                ("Scavenger", Bonuses(luck: 5)),
                ("The Whole Herd", Bonuses(boss: -15, area: 110, ailment: 40)),
            ],
            [
                ("Held Breath", Bonuses(crit: 1)),
                ("Cold Aim", Bonuses(critDamage: 5)),
                ("Patience", Bonuses(skill: 3)),
                ("Heart Seeker", Bonuses(boss: 4)),
                ("Clean Shot", Bonuses(basic: 7)),
                ("One Arrow", Bonuses(skill: 200, solo: 1)),
            ],
        ]
        return (("Trail Sense", Bonuses(power: 2)), lanes, branches)
    }

    private var magePassives: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        let lanes: [[Step]] = [
            [("Overload", Bonuses(crit: 1)), ("Focus Lens", Bonuses(critDamage: 4)), ("Titan Hex", Bonuses(boss: 5))],
            [("Deep Study", Bonuses(skill: 3)), ("Quick Words", Bonuses(haste: 2)), ("True Names", Bonuses(skill: 5))],
            [("Kindling", Bonuses(ailment: 5)), ("Ripple", Bonuses(area: 5)), ("Wildfire", Bonuses(area: 5, ailment: 6))],
            [("Small Rituals", Bonuses(charge: 5)), ("Tailwind", Bonuses(speed: 3)), ("Curiosity", Bonuses(luck: 4))],
        ]
        let branches: [[Step]] = [
            [
                ("Warm Hands", Bonuses(charge: 4)),
                ("Slow Burn", Bonuses(ailment: 6)),
                ("Ember Rain", Bonuses(area: 5)),
                ("White Heat", Bonuses(skill: 4)),
                ("Hearth Light", Bonuses(charge: 6)),
                ("Living Fire", Bonuses(skill: -25, ailment: 130)),
            ],
            [
                ("Ink and Gold", Bonuses(skill: 3)),
                ("Margin Notes", Bonuses(haste: 2)),
                ("Sharp Runes", Bonuses(crit: 1)),
                ("Sealed Page", Bonuses(boss: 4)),
                ("Rare Finds", Bonuses(luck: 5)),
                ("The Open Book", Bonuses(critDamage: -20, skill: 15, haste: 35)),
            ],
        ]
        return (("Inner Spark", Bonuses(power: 2)), lanes, branches)
    }

    private var monkPassives: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        let lanes: [[Step]] = [
            [("Pressure Point", Bonuses(crit: 1)), ("Hard Knuckles", Bonuses(basic: 5)), ("Shatter Stone", Bonuses(critDamage: 6))],
            [("Flowing Form", Bonuses(haste: 2)), ("Clear Mind", Bonuses(skill: 3)), ("Perfect Form", Bonuses(skill: 5))],
            [("Cold River", Bonuses(ailment: 5)), ("Circling Wind", Bonuses(area: 5)), ("Deep Winter", Bonuses(area: 5, ailment: 6))],
            [("Kind Routine", Bonuses(charge: 5)), ("Light Feet", Bonuses(speed: 3)), ("Mountain Heart", Bonuses(boss: 5))],
        ]
        let branches: [[Step]] = [
            [
                ("Quiet Water", Bonuses(charge: 5)),
                ("Undertow", Bonuses(ailment: 6)),
                ("Second Wind", Bonuses(haste: 2)),
                ("Still Surface", Bonuses(skill: 4)),
                ("Daily Vow", Bonuses(charge: 6)),
                ("Bound by Habit", Bonuses(power: -10, charge: 70)),
            ],
            [
                ("Iron Skin", Bonuses(power: 2)),
                ("Bare Hands", Bonuses(basic: 6)),
                ("Weak Stance", Bonuses(crit: 1)),
                ("Body Blow", Bonuses(boss: 4)),
                ("Follow Through", Bonuses(critDamage: 6)),
                ("Empty Hand", Bonuses(basic: 240, haste: -30)),
            ],
        ]
        return (("Centered", Bonuses(power: 2)), lanes, branches)
    }

    private var engineerPassives: (root: Step, lanes: [[Step]], branches: [[Step]]) {
        let lanes: [[Step]] = [
            [("Fine Tuning", Bonuses(crit: 1)), ("Stress Test", Bonuses(boss: 3)), ("Breaking Point", Bonuses(critDamage: 6))],
            [("Oiled Gears", Bonuses(haste: 2)), ("Bigger Charge", Bonuses(skill: 3)), ("Overdrive", Bonuses(haste: 4))],
            [("Shrapnel", Bonuses(area: 5)), ("Live Wire", Bonuses(ailment: 5)), ("Chain Reaction", Bonuses(area: 6, ailment: 6))],
            [("Strong Back", Bonuses(gather: 5)), ("Daily Maintenance", Bonuses(charge: 4)), ("Spare Parts", Bonuses(luck: 4))],
        ]
        let branches: [[Step]] = [
            [
                ("Pocket Tools", Bonuses(gather: 5)),
                ("Spring Loaded", Bonuses(haste: 2)),
                ("Static Field", Bonuses(ailment: 6)),
                ("Salvage Eye", Bonuses(luck: 5)),
                ("Fast Hands", Bonuses(speed: 5)),
                ("Clockwork Heart", Bonuses(basic: -40, haste: 70)),
            ],
            [
                ("Heavy Parts", Bonuses(boss: 3)),
                ("Thick Powder", Bonuses(skill: 3)),
                ("Weak Seams", Bonuses(critDamage: 5)),
                ("Long Fuse", Bonuses(area: 6)),
                ("Counterweight", Bonuses(power: 3)),
                ("The Big Button", Bonuses(skill: 200, solo: 1)),
            ],
        ]
        return (("Workshop Habits", Bonuses(power: 2)), lanes, branches)
    }
}
