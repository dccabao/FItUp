# Combat, items and life skills: the owner's design

**A proposal. Build nothing from it until the owner picks a part.** Shared by the owner on 2027-01-02. This is a condensed version of all 31 sections. The status of each feature is in `HANDOFF.md` under "Planned features", and what the app does today is in `docs/hero.md`. All numbers are starting points to tune.

**Limits:** iPhone, SwiftUI, iOS 18 or later, local save, no accounts or server. Keep today's systems and saves unless a migration is planned on purpose.

**Pillars**
1. Gear, skills and preparation change how a fight plays.
2. The player can see why they won, lost, dodged, blocked, crit or crafted something.
3. Time away pays well, up to a limit.
4. Life skills feed the adventure.
5. Health tasks are bonuses: optional XP or a small temporary perk. Missed tasks, pain, rest, low energy and short sleep never remove combat power or block progress.
6. Depth comes from combinations, not from more grinds and currencies.

## Conflicts to settle with the owner first

1. **Stats.** This design has Power, Focus, Vitality, Precision and Agility. Two older ideas differ: Power, Guard, Speed, Focus and Fortune, and strength, agility, intelligence, luck and crit chance. Pick one set.
2. **The hero can't lose today.** It has no health, and a boss it can't beat waits. Health, armor, shields, healing, blocking and defeat all need new fight rules. Hits taken, misses and heals on the screen are only pictures now.
3. **Evasion, block and defeat must not become a wall.** No fight may require them to go on. If a habit ever gives a dodge, block or shield, it comes on top, so a missed habit leaves the hero as strong as before.
4. **Real tasks gate some progress today.** A boss that is too strong waits for strikes, levels or gear. Gear, gems and potions cost essence, which only real tasks and walking give. This design wants tasks to be bonuses that never block progress, and life skills to be a reliable way to gear. Keep the gate, or soften it?
5. **Time away counts up to 12 hours today.** The design suggests 8, adjustable. That would be a cut. The owner decides.
6. **Crit chance stops at 75% today.** The design suggests 60% with diminishing returns, which weakens some current builds.
7. **Fights run on averages.** Skills already play second by second, but the result is an average. Rolled dodges and blocks, a true log and a "why it ended" line need a real simulation that is still quick for hours away.
8. **Slots and rarities.** Today: 7 slots, and Common, Rare, Epic, Legendary, Mythic. The design: 4 slots, and Uncommon without Mythic. Rarity is saved as a number, so putting Uncommon in the middle would change old items without a migration.
9. **Status effects.** Each class has its own ailment today (bleed, poison, burn, chill, shock). The design has five shared ones, and only Burn is in both.
10. **One name for each thing.** Focus is a stat and the Ranger's resource. Guard is a resource, a skill and an enemy role, next to the Guarded effect. Charge is the Engineer's resource, and the app already has run charge.
11. **Parked parts came back.** Enemy roles, boss phases, status effects, keys and goals are parked, and this design has them again. They stay parked until the owner says otherwise. Since then the owner dropped traits and sets, and picked seven gear slots and six rarities, which settles conflict 8.

### How the combat foundation handled them

Claude's choices for the first bundle (2027-01-02), for the owner to change. What was built is in `docs/hero.md`.

1. **Stats:** this design's five. The older five-stat set is replaced.
2. **Losing:** the hero has health now. A lost fight costs nothing and starts again by itself.
3. **No wall:** a hero without any defense stands exactly as long as before. Defense only adds time, and no habit gives or takes it.
4. **Real tasks:** the gate stays, a little softer, because defense is a second way through.
5. **Time away:** stays 12 hours.
6. **Crit cap:** stays 75%, so no build gets weaker.
7. **Averages:** damage on the boss stays an average. Hits on the hero are played one by one without luck. Dodges, blocks and crits come at a steady pace.
8. **Slots and rarities:** unchanged.
9. **Status effects:** unchanged, each class keeps its ailment.
10. **Names:** Focus is the stat, and the star called Focus is now Resolve. Dodge is the only word for a hit that misses. The class resources still need other names than Focus, Guard and Charge.
11. **Parked parts:** stay parked. Armor uses the power that gear already has, so there are no new stats on gear.

## Combat

**1. Fight cycle.** Ready skill, basic attack, enemy actions with their tells, then damage, healing, shields and effects, then cooldowns and resources, then a short log and the picture. Fights resolve by themselves. Choices come before the fight: skills, gear, consumables and an optional posture. No tapping every few seconds. The summary shows damage dealt and taken, healing, blocks, dodges, crits and the main reason the fight ended. The full log opens on request.

**2. Stats.** Keep the sheet short, with one name for each idea.
- Shown: Power (physical damage), Focus (magic or skill damage, maybe resource recovery), Vitality (health), Precision (hitting and crit chance), Agility (evasion and attack tempo).
- Derived: accuracy, evasion, block chance, block strength, armor (physical), resistance (elements and effects), crit chance, crit damage, attack speed, skill haste, tenacity (shorter or weaker control effects). Show one only if it helps a choice.

**3. Evasion and dodge.** Evasion is passive, and the hit misses ("Evaded"). Dodge is a skill or a limited resource against an announced attack, or a short window ("Dodged"). Evasion has diminishing returns. Some boss attacks are hard to evade but can be blocked or softened. An evasion build gives up some damage, armor or resource.
`hit chance = clamp(attacker accuracy - defender evasion + 85%, 10%, 98%)`, shown rounded.

**4. Block.** Needs a shield, or an item, skill or class feature that grants it. Order: the attack hits, roll block unless the attack bypasses it, reduce by block strength, apply armor and resistance, take the rest from the shield or health. A block can give a little Guard or stagger an enemy. Big boss hits still do part of their damage. A Guard skill can make a block better or certain for a short time. No endless block loop.

**5. Armor and shields.** `damage reduction = armor / (armor + level-scaled constant)`. Ordinary hits keep a minimum damage. Shields go before health and show their source and what is left. Damage over time says whether armor or resistance counts. Healing never revives unless a skill says so. The full log shows base damage, bonuses, mitigation and the final number.

**6. Crits.** 1.5x damage, usual cap 60%, diminishing returns near it. Skills and relics never pass the cap silently. Clear animation and log entry. Crit is never the only good build. Some enemies resist crits and say so. One or two build paths react to crits, such as a little resource or a mark.

**7. Stagger and tells.** Strong hits fill a stagger bar, and a full one briefly stops an interruptible enemy. Bosses resist it and have clear phases. Big attacks show "Charging", "Aiming" or an icon. Builds answer by dodging, blocking, interrupting or taking a softened hit. A missed tap is never fatal: without a reactive skill, the passive build decides.

**8. Resources and skills.** One resource for each class at most.

| Class | Resource | Gained by | Spent on |
|---|---|---|---|
| Warrior | Guard | Blocking | Counters |
| Ranger | Focus | Attacks | Precise skills |
| Mage | Mana | Time | Spells |
| Monk | Flow | Varied attacks | Finishers |
| Engineer | Charge | Gadgets | Devices |

A skill shows what it does, its cooldown or cost, when it fires, whether it is automatic, passive or tapped, and its effect at the current level. Random effects have limits and are described.

**9. Status effects.** Burn (damage over time), Slow (slower actions), Expose (takes more damage), Guarded (takes less), Marked (next hit gets a bonus), for heroes and enemies. Each has an icon, duration, short text and one shared rule for refreshing, stacking or growing. Repeated log entries are combined.

**10. Enemy roles.** Bruiser (slow, strong, with a tell), Skirmisher (quick, fragile), Support (improves others), Guard (protects a stronger one), Trickster (effects, or disrupts a resource), Swarm (many weak ones, good for area damage), Elite (one special rule, better loot), Boss (phases, tells, resistances, unique reward). Each has at least one useful counter and no hidden immunity.

**11. Defeat.** It ends the fight and shows what happened. XP, materials, gear and permanent progress stay. The next try offers a hint: change an item, pick another skill or craft something. Recovery can give a bonus or another activity, and never locks quests or punishes a pain report. Tougher rules only in optional challenges.

## Items

**12. Slots.** Weapon, armor, two accessories. Looks stay separate from combat gear where practical. The current wardrobe and items remain the base.

**13. Item.** Name, icon, rarity, level requirement, category, one main stat (or a few), an optional trait, where it comes from, upgrade level, and a comparison with what is worn. Complex effects are for named items, sets and the endgame.

**14. Stat families.**
- Offense: Power, Focus, Precision, attack speed, skill haste.
- Defense: Vitality, armor, resistance, block chance, block strength.
- Utility: evasion, resource recovery, status duration, gathering yield, crafting efficiency.
- Special: one named effect, such as a short shield after a dodge.

Plain text: "Evasion +3%", "First block each fight restores 5 Guard."

**15. Rarity.** Common: base stats. Uncommon: a small trait. Rare: a stronger trait or a focused mix. Epic: a distinctive effect. Legendary: a named effect for a playstyle, not just a big number. A level-up doesn't make old items useless, and favorites can be upgraded up to a fair cap.

**16. Sets.** Dropped by the owner on 2027-01-02, traits too. Kept here as a record. 2 pieces give a small steady bonus and 4 a playstyle effect. Mixed gear stays good, each set suits at least one build, all effects show before equipping, and no bonus needs a certain habit every day. Themes: Trailblazer (mobility, evasion), Ironbark (blocking, shields), Scholar (resources, cooldowns), Duelist (precision, counters), Wayfarer (exploring, gathering finds).

**17. Loot.** Ordinary enemies: common materials, sometimes gear. Elites: better materials or a focused drop. Bosses: a guaranteed choice of useful rewards. Life skills: a reliable way to gear and consumables. Duplicates: salvage. Chests: earned keys or another clear way. A material shows where it comes from and what it is for. No currency without a use.

## Life skills

**18. Model.** Keep all 14. Each has a level and XP, mastery or milestones, active or idle activities, inputs and outputs, a tool or station if needed, unlock conditions, a journal, and a use in combat, crafting, exploring or the Sanctuary. None goes dead after its first recipes.

**19. Families.** Where the 14 fit today:

| Family | Skills today | New ideas in the design |
|---|---|---|
| Gathering | Logging, mining, fishing, harvesting, skinning | Seeds, rare plants, stone, crystals, resin, bait, trapping, scavenging (relic fragments, scrap, regional finds) |
| Refining | Smelting, woodworking, leatherworking, weaving | Cord, plant extracts, creature components |
| Crafting | Weaponsmithing, armoring, jewelcrafting, cooking, alchemy | Accessories, tools, Sanctuary upgrades, cosmetics, decorations, collection items |

Refining works in batches and never needs a click for each piece. Monsters give special parts, and life skills give the reliable base and upgrades.

**20. What an idle activity shows.** Name and place, needed level and tools, time for each action, items for each hour or batch, space needed, whether it goes on offline, the most time that counts, and what happens when the bag is full or something is missing. Coming back shows one summary: time counted, XP, materials and interruptions. A full bag stops safely and says why. Days away never count without a limit.

**21. Gathering depth.** Safe and advanced places, a choice of speed, yield or rare chance, tools that change success, speed or yield, rich, depleted or hazardous spots, finds that unlock recipes, journal entries or areas, a few known materials for each region, and work that goes on up to the offline limit. Luck evens out, the expected yield shows, and bad luck never blocks core progress.

**22. Crafting depth.** Recipes unlock by level, discovery, rewards or quests. Stations: forge, workbench, kitchen, alchemy. Quality: standard or exceptional, where exceptional is a small bonus or a look. Mastery gives efficiency, a look or a choice of trait. Also salvage into fitting materials, batches, favorite recipes, and a preview of inputs, outputs, odds and quality. No useless recipes.

**23. Chains.** Gather, refine, craft, use it in a fight or the Sanctuary, win a special part, make something stronger. A recipe tree shows this. Core gear takes few steps, and prestige recipes can take more.

**24. Rewards.** XP, materials, recipes, small mastery perks, looks and titles, Sanctuary materials, combat support. Perks widen choices and are never a must. A player who only fights still gets ordinary gear.

**25. Consumables.** Healing, temporary defense, temporary offense or focus, and one for gathering or exploring. Crafted, found or earned. Each says what it does and whether it is used by itself. Auto-use is safe by default and can be changed.

**26. Inventory.** Materials grouped by type with amounts. Pin, favorite or protect items. Bulk salvage with a review. Show the capacity and what happens when it is full. Maybe separate room for materials. Extend today's inventory, don't add a second one.

## World and progression

**27. Unlocks.** A mix of player level, life skill level and story. The main adventure never needs one maxed activity. A new region brings a few materials, one or two enemy behaviors, a station or recipe family, a story or collection find, and a reason to return.

**28. Sanctuary.** Never goes backward. Forge (upgrades, advanced recipes), Apothecary (consumables, recovery items), Workshop (tools, life skill upgrades), Library or Compendium (recipes, enemies, relic combos), Garden or Camp (decorations, optional passive bonuses), Notice board (a few goals, weekly challenges). Grows with run materials, shows its benefits and is never a chore.

**29. Goals.** Short: craft an item, beat an enemy, finish a batch. Long: finish an act, master a skill, complete a set, find a relic combo. Weekly: flexible, with a choice of reward. Optional challenge fights and rematches. The Compendium records materials, recipes, enemies, relics and combos. Core progress never depends on a streak.

## Tuning and presentation

**30. Balance.** Test offense, defense, evasion, crit and balanced builds. No endless shields, dodge or resource, and no guaranteed crits. Caps or diminishing returns on everything that stacks. Each build has a strength and a price. Compare rewards for each hour across fighting, gathering, refining and crafting. Time estimates are true. Time away feels good but doesn't replace playing. Developers can inspect the combat math.

**31. Explanations.** Each main action answers: What can I do? What does it cost? What might I get? Why did this happen? What can I try next? A clean summary first, details on request.

## Task perks (the owner's second message, 2027-01-02)

**Principle:** health tasks give real advantages in fights and life skills. Rest and missed tasks never remove power or block progress, and the hero can still progress on a day without the task.

| Task | Perk, on top of XP | What it does |
|---|---|---|
| Movement break | Quickstep | Dodge one attack, or a strong evasion window |
| Strength session | Training | More damage or stagger for the next boss or a set number of fights |
| Mobility session | Ready Guard | Start fights with a real shield or a better block |
| Water goal | Clear Focus | Skill damage, resource recovery or cooldowns for some fights |
| Walk or steps goal | Trail Sense | First-hit accuracy, loot discovery or the next gathering trip |
| Sleep check-in | Rested | An all-round bonus, if the player claims it. Short sleep only gives no bonus. |
| Pain check-in or rest day | Recovery | For choosing a fitting lighter activity: defense, healing, or the next return to training |

- **Combos** for two different tasks:
  - Strength and mobility: the next boss fight starts with a shield and bonus stagger.
  - Walk and water: more gathering yield and a little evasion.
  - Movement breaks and sleep check-in: faster skill recovery in the next run.
  - Rest and mobility: stronger healing or defense for the next session.
- The combo shows before the second task. With several ready, the player picks which perk to claim.
- **Length:** a number of fights or activities, never real-time hours, so nobody has to keep the app open.
- **Each task gives** XP at once, one charge toward its perk, something visible in the next fight or activity, and now and then a milestone reward: a relic, a look or a talent option.
- **Saving up:** each perk keeps a small number of charges, so they can wait for a boss.

**Decided by the owner on 2027-01-02:** these perks replace the older task buffs (Momentum, Training, Quickstep, Focus, Guard, Rested). Habit relics and run charge stay as they are. Perks help the next fights, and relics last the whole run.

**Built on 2027-01-02, with these choices by Claude for the owner to change:**
- One fight is one beaten boss. Ordinary monsters would use a perk up in minutes, and lost tries are free.
- The player starts each perk, so none is wasted while away.
- Each task gives its perk once a day, 3 saved at most.
- Stagger means that the boss misses its first hits. There is no stagger bar.
- Gathering perks give a fixed number of extra pieces, so they don't count hours.
- A sport gives Training, because the strength session opens in stage 2.
- Not built: the milestone rewards now and then.

**What was open before building**
1. **Hero health first.** Quickstep, Ready Guard, stagger and healing need the new fight rules from conflict 2. Training, Clear Focus and Trail Sense mostly fit today's fights.
2. **What is one fight?** The hero beats 20 monsters or packs a floor, also while away, so a perk counted in normal fights could be gone before the player looks. Counting bosses, or using a perk only when the player picks it, avoids that.
3. **Names.** Charge would mean perk charges, run charge and the Engineer's resource. Clear Focus and Ready Guard repeat the names in conflict 10.

## The owner's suggested order

1. **Combat foundation:** stat sheet, order of damage, hit, evasion, block, armor, shields, crits, logs and summaries. Test with typical builds against ordinary enemies and a boss.
2. **Items:** item data, slots, comparisons, traits, salvage, upgrade materials, and a few items that prove different builds work. One or two sets only after single effects are clear.
3. **Life skill audit and idle rules:** the 14 skills, recipes, data and screens. The same XP, durations, requirements, outputs, offline limit and full-bag behavior for all. One full chain from gathering to crafting before more recipes.
4. **Crafting and economy:** previews, batches, salvage, clear uses, crafted things that matter in fights, balanced rewards for each hour, mastery.
5. **World:** region materials, unlocks, stations, Sanctuary, Compendium, more enemy roles and bosses, optional goals and challenges.
6. **Polish:** animation controls, log, comparisons, sounds, accessibility, offline summaries, capacity, save reliability, migrations, the cut-off weapon glow and the covered hair.

## Guardrails

- A proposal until the owner chooses what to build.
- App behavior and local progress survive every migration.
- Health details stay private and on the device.
- Never punish rest, missed days, pain reports, low energy or short sleep.
- No currency, stat or life skill step without a clear use.
- Named games are only genre references. Names, content and effects are original.
