# Handoff: what works now and what's next

Updated 2027-01-02, 3:50 PM Manila. Check open pull requests for anything newer.

## Works now (main, with PR 10 and PR 14)
- **Today:** tiny daily tasks, reminders, custom tasks, sports, check-in, weight log.
- **Journey and Progress:** four stages, XP, ranks, streaks, badges, charts.
- **Hero:** five classes, idle fights, weekly runs, monsters and dragons, skills, crits, capes, wings, glow, steps, level 100 tower.
- **Builds and items:** passive trees, active skills, saved builds, inventory, loot chests, item icons, 14 life skills.
- **Fight numbers:** a plain hit shows about a tenth of the hero's power, so 70 became 7. Display only.
- **Wardrobe:** pulls for outfit colors, hair, pets and titles.
- **Sounds:** tasks, reminders, fights and loot.

**On the iPhone:** `4dd55bd`, with PRs 17, 18, 19 and 21. The combat foundation (PR 24) is not on it yet.

## Being tested
- **Gear stats, 7 armor slots and six rarities** (PR 26, merged, not on the iPhone yet): body, arms, head, pants, feet, accessory, and wings or cape, next to the weapon. Epic is now Legendary, and Mythic is Immortal. Rules are in `docs/hero.md`, and the save migration in `Item.swift`.
- **Task perks, combos and Act 1** (bundle 2, PR 27, merged, not on the iPhone yet): seven perks from tasks, four combos, and the story with its boss, the Milemarker. Rules are in `docs/hero.md`, and the choices made are in `docs/combat-and-life-skills.md` and `docs/enemies-and-bosses.md`.
- **Combat foundation** (bundle 1, PR 24, merged, not on the iPhone yet): hero health, lost boss fights that cost nothing, one stat sheet, the order of a hit, and a fight summary. Rules are in `docs/hero.md`, and the choices on the 11 conflicts in `docs/combat-and-life-skills.md`.
- **Delete all progress** (PR 19, merged, on the iPhone): last section in Settings, with two confirmations. It clears everything except reminder, sound and look settings. A new saved setting must be copied in `GameState.startedOver`, or it is reset too.
- **Habit relics, run charge and run history** (PR 18, merged, on the iPhone): the 10 boosts became 25 relics in five habit kinds. Rules are in `docs/hero.md`.
- **14-day expedition** (PR 21, merged, on the iPhone): one modifier, a final boss on day 14, leave any time. Rules are in `docs/hero.md`.

## Next
1. The owner plays and picks the next task, from the planned features below or from play notes.

## Planned features

Every idea the owner has shared that isn't fully built. On 2027-01-02 at noon every name in the owner's design messages in the project chat was checked against this list.

- **Built**: in the app now. **Partly built**: some of it is in the app.
- **Being built, paused by the owner**: started, then stopped. Continue only when the owner says "resume".
- **Parked**: the owner said to park it. Don't build it until the owner asks.
- **Dropped**: the owner took it out of the plan. Don't build it.
- **Not yet decided**: nobody has said build or park. Ask first.
- **Design decided, not when to build**: the owner has settled how it works. Don't build it until the owner asks.

### The roguelike part

The owner added the full design for routes, rewards and risk on 2027-01-02. Rules, build order, acceptance criteria and 6 points to settle first are in [docs/roguelike-runs.md](docs/roguelike-runs.md). Design only: nothing is built, merged or installed until the owner asks.

| Feature | Status | What it is |
|---|---|---|
| Weekly run | Built | New run each Monday: floors, a boss every 5 floors, pick 1 of 3 relics at the start and after each boss. Only the floor and relics reset. |
| Run map | Design decided, not when to build | A small branching map over the weekly floors. Shows the next two or three rooms with their reward categories and hazards. While the player is away, the run waits at its last floor and picks nothing. |
| Room types | Design decided, not when to build | Battle, Elite, Treasure, Camp, Event and Boss. |
| Room rewards | Design decided, not when to build | Every room pays something small right away. Elites give 1 of 3 rewards. |
| Camp rooms | Design decided, not when to build | Recover, swap a skill or build, remove a minor effect, or take a few materials. |
| Push your luck | Design decided, not when to build | After a milestone room: bank and go on safely, or take a modifier for a better next reward. |
| Banked rewards | Design decided, not when to build | Room XP and materials are safe at once. A failed push loses only its bonus cache. |
| Boss reward choice and reveal | Design decided, not when to build | Pick 1 of 3 (gear, relic or materials) after a short animation and sound. |
| Loot reveal | Partly built, the rest: design decided | Chests and the stat comparison exist. Left: a skippable reveal with rarity, effect, then Equip, Keep or Salvage. |
| Odds on screen | Partly built, the rest: design decided | The Wardrobe shows its odds. Left: the odds of chests and every other random reward. |
| Run build on screen | Partly built, the rest: design decided | Left: combined relic effects, perks and bosses left, core combat stats, the next threat, and what a choice changed, in one place. |
| Run entry and run end | Partly built, the rest: design decided | Left: what resets at the start, and what was banked, lost and comes next at the end. |
| Expedition routes | Design decided, not when to build | A new route for each expedition, after the weekly run feels good. |
| Run charge | Being tested | Habits fill a small meter. Spend it on a reroll or a fourth choice. |
| Run history | Being tested | Floor, bosses and relics of each finished run. |
| Expeditions | 14 days being tested, 30 days not yet decided | Long runs in place of endless streaks. Each new run has a fresh seed and a new modifier. |
| Run modifiers | Being tested, partly built | Shown before the run begins. An expedition has one of five. Left: several at once, and modifiers for the weekly run, which the roguelike design includes. |
| How a run ends | Being tested | At the final boss, or when the player leaves. A missed day or a bad week never ends it. What was banked stays. |
| Relics | Being tested, partly built | Different habits each offer a relic for the run. Left: more relic ideas, and picking starting relics. The owner's idea: healthy actions draft buffs that last for the run. Examples: Iron Stomach (protein, +15% stamina regen), Clarity (8 hours of sleep, double crit chance on tomorrow's workout). Pick starting relics too. |
| New relics | Design decided, not when to build | Only ones that change how a build plays. Eight examples, such as Bulwark Core and Last Ember. |
| Relic combinations | Design decided, not when to build | Relics that go together give a special effect, shown before the pick. Found ones go into the Compendium. |
| Relic limit | Design decided, not when to build | With too many, the player picks one to replace. The number is open. |
| Habit focus for a run | Not yet decided | The player picks which kind of habit the run favors. |
| Week 2 boss | Being tested | The big fight that closes a 14-day run. |
| Compendium | Records: design decided, not when to build. Pool: not yet decided | Keeps found relics, combinations, enemies and recipes. The older idea that combos join the relic pool for good is still open. |
| Relic bans and rerolls | Rerolls being tested, bans not yet decided | Remove or swap relics the player doesn't want, such as running ones. |

### Kept between runs
| Feature | Status | What it is |
|---|---|---|
| Shards | Not yet decided | Permanent currency (Willpower Shards or Aether) from daily quests and finished runs. Not the same as the Wardrobe's shards. |
| Permanent talent tree | Not yet decided | Spend shards outside runs. Today's passive trees use level points instead. |
| Habit talent paths | Not yet decided | Talent options tied to kinds of habits. Nobody has to do every kind. |
| Grace Period | Not yet decided | Talent: one missed day per run keeps the combo multiplier. Streaks already forgive one missed day in 7. |
| Fast Metabolism | Not yet decided | Talent: one more relic slot for food habits. |
| Second Wind | Not yet decided | Talent: once per run, a failed workout day becomes a "Rest & Recovery" bonus. |
| Classes unlocked by real milestones | Not yet decided | Start as a Novice, then unlock Juggernaut (10 strength sessions), Strider (100,000 lifetime steps) and Monk (14-day sleep and mindfulness run), each with its own relic pool. Today all five classes are open from the start. |
| Ascendancies | Partly built | Specializations at level 20 and advanced classes at 50 exist. Milestone unlocks don't. |
| Specializations you can see | Not yet decided | Levels 20 and 50 change how skills, effects or the hero look. |
| Sanctuary | Not yet decided | A camp, outpost or biome that grows with materials from runs and never goes backward. The Forge unlocks better gear and relics, the Apothecary better recovery. |
| Training area | Not yet decided | Sanctuary room to preview skills and try a build. |
| Collection room | Not yet decided | Sanctuary room that shows relics, enemies, titles, pets and story notes. |

### Habits that work together
| Feature | Status | What it is |
|---|---|---|
| Habit combos | Not yet decided, combo perks being tested | Different habits boost each other, so the week becomes a build. |
| Circadian | Not yet decided | Water plus early sunlight multiplies step rewards. |
| Early Bird | Not yet decided | 8 hours of sleep plus a morning walk gives a relic. |
| Hybrid Class | Not yet decided | Mobility plus strength training opens its own talent tree. |
| Ready Stance | Not yet decided | Mobility plus strength on one day gives a shield. Close to the strength and mobility combo perk. |
| Recovery path | Not yet decided | Rest, sleep check-ins and light mobility open defense or healing options. |
| Consistency path | Not yet decided | A varied set of habits gives an all-round bonus. |
| Reward shown before a task | Partly built | The XP shows before a task. Left: the perk or relic it gives, and a short payoff after it. |

### Rest and recovery
| Feature | Status | What it is |
|---|---|---|
| Campfire actions | Not yet decided | Rest days, stretching and sleep goals boost the next heavy session. |
| Rest bonus | Not yet decided | A rest day makes the next chosen activity more rewarding. |
| Lighter task swaps | Not yet decided | Offer a lighter task or a skip when a task doesn't suit the day. Nothing is lost. |
| Recovery quests | Not yet decided | Recovering can give a small bonus or another quest. It never locks one. |
| Check-in privacy | Built | Pain and health answers stay on the iPhone, apart from game content. |
| Fatigue, Morale and Injury Risk | Not yet decided, bonuses only | Recovering gives a bonus. Pushing hard never cuts XP. |
| Sprain | Not yet decided, bonuses only | Recovering gives a bonus. It never locks quests. |
| Juggernaut's sleep rule | Not yet decided, bonuses only | Good sleep gives a bonus. Short sleep costs nothing. |

**Decided by the owner on 2027-01-02:** these are recovery bonuses only, with no penalties. That settles how they work, not when to build them.

### With other people and outdoors

**Parked by the owner on 2027-01-02**, all of it.

| Feature | Status | What it is |
|---|---|---|
| Squad raids | Parked | 2 to 4 friends share a weekly boss or base defense, each at their own time. Needs a server. |
| Squad roles | Parked | Tank (lifting), Scout (steps and cardio), Cleric (sleep, water, mindfulness). |
| GPS territory | Parked | Walking a loop claims blocks for a faction, like Agawan Base or Ingress. Needs location access and a server. |
| Supply caches | Parked | Loot left on a route, collected by walking past it the next day. |
| Shared rewards | Parked | Everyone who helps gets a reward. Missing a day is never punished. |
| Location privacy | Parked | Location sharing is opt-in and approximate, with a clear way to delete the history. |
| Solo first | Parked | A rule for all of these: the game stays fully playable without other people or location. |
| Strider's GPS mana | Parked | Outdoor distance powers passive buffs for the rest of the day. |
| Roguelike MMO | Online part parked | The owner asked for it "if possible". The solo part is built. The online part needs a server and accounts. |

### Combat, items and life skills (the owner's design of 2027-01-02)

The rules, numbers, suggested order and 11 conflicts to settle first are in [docs/combat-and-life-skills.md](docs/combat-and-life-skills.md). Health tasks stay bonus-only in all of it: a missed task, pain, rest or short sleep never removes combat power. "Partly built" means the rest is not yet decided.

The design also repeats ideas that have a row elsewhere in this list: Sanctuary, Compendium, comfort options, the dropped traits and sets, and the parked enemy roles and boss phases, status effects, keys, goals and weekly challenges. Those keep their status.

**Combat**
| Feature | Status | What it is |
|---|---|---|
| Fight cycle | Partly built, being tested | Boss hits are played one by one. Left: enemy tells, resources and effects in one cycle. |
| Fight summary and log | Summary being tested, log not yet decided | Damage, healing, blocks, dodges, crits and why the fight ended. Left: the full log on request. |
| Combat posture | Not yet decided | An optional stance, picked before the fight. |
| Power, Focus, Vitality, Precision, Agility | Being tested | The five main stats of this design, as one sheet. |
| Derived combat values | Partly built, being tested | Dodge, block, armor, resistance, shield and recovery. Left: accuracy for the hero, attack speed, tenacity. |
| Evasion | Being tested | Passive chance that a hit misses, with diminishing returns. The app calls it dodge. Never needed to go on. |
| Dodge | Not yet decided, conflict | A skill or limited resource against an announced attack. Same rule as evasion. |
| Block and Guard skill | Partly built, being tested | The Warrior blocks every fourth hit. Left: shields as items and a Guard skill. |
| Health, armor, resistance, shields and healing | Being tested | In boss fights. Normal floors can't be lost. |
| Crit rules | Partly built, conflict | Left: cap of 60% (75% today), diminishing returns, enemies that resist crits, builds that react to crits. |
| Stagger and interrupts | Not yet decided | Strong hits briefly stop an enemy. Bosses resist it. |
| Class resources | Not yet decided | Guard, Focus, Mana, Flow and Charge, one for each class. |
| Class hooks | Not yet decided | What makes each class play differently: counters, marks and traps, elements, combos and timing, gadgets and turrets. |
| Zen bursts | Not yet decided | The Monk turns rest days and low-stress habits into strong hits. |
| Damage, defense and utility paths | Partly built | Three ways to build each class. Four ready-made builds exist. |
| Cross-class builds | Not yet decided | Optional paths that mix two classes, once the basics are clear. |
| Full skill details | Partly built | Left: cost, what makes it fire, automatic or tapped, effect at the current level. |
| Shared status effect rules | Parked, with the five status effects | Icon, duration and one stacking rule for all. Repeated log lines are combined. |
| Elite enemies | Not yet decided | One special rule and better loot. |
| Enemy traits | Not yet decided | Armor, swarm, flying or elemental resistance, introduced one at a time. Packs are built. |
| Swarms | Built | Packs of 3 or 5, and area skills hit all of them. |
| Enemy counters | Partly built | Each monster shows the class it is weak to. Left: counters by build, and visible resistances. |
| Defeat with a hint | Being tested | A lost fight costs nothing and suggests one change. |
| Challenge fights and rematches | Not yet decided | Optional, with tougher rules. |

**Items and loot**
| Feature | Status | What it is |
|---|---|---|
| Item details | Partly built | Left: level requirement, category and where it comes from. |
| Stats on gear | Being tested | The five stats of the hero's sheet on every kind of gear. |
| Seven gear slots | Being tested | Head, body, arms, pants, feet, accessory, and wings or cape, next to the weapon. |
| Item stat families | Partly built, being tested | Gear has Power, Focus, Vitality, Precision and Agility. Left: attack speed, block, resistance and gathering on gear. |
| Named item effects | Not yet decided | Such as a short shield after a dodge. |
| Six rarities, and a role for each | Partly built, being tested | Common, Uncommon, Rare, Legendary, Ancient and Immortal. A second stat starts at Rare. Left: effects for the top rarities. |
| Favorite items stay useful | Partly built | Upgrades exist, but belong to the slot and not to the item. |
| Looks apart from combat gear | Partly built | The Wardrobe has outfit colors, hair, pets and titles. Each item saves its look apart from its power and rarity. Left: picking how worn gear looks. |
| Drops from ordinary enemies | Not yet decided | Materials and sometimes gear. Only bosses drop loot today. |
| Elite drops | Not yet decided | Better materials or a focused item. |
| Boss reward choice | Design decided, not when to build | See "The roguelike part". Today a boss drops one chest. |
| Salvage into fitting materials | Partly built | Everything gives wood and ore today. |
| Material details | Not yet decided | Where a material comes from and what it is for. |

**Life skills and crafting**
| Feature | Status | What it is |
|---|---|---|
| Mastery tracks and perks | Not yet decided | Milestones and small perks for each life skill, never a must. |
| Life skill journal | Not yet decided | Recipes, materials and milestones found so far. |
| Life skill unlocks | Not yet decided | Conditions to open a skill or activity. All 14 are open today. |
| Tools | Not yet decided | Made and upgraded. They change success, speed or yield. |
| Stations | Not yet decided | Forge, workbench, kitchen and alchemy station. |
| More gathering finds | Not yet decided | Seeds, rare plants, stone, crystals, resin, bait, trapping. |
| Scavenging and exploring | Not yet decided | Relic fragments, scrap and regional finds. |
| More refining | Not yet decided | Cord, plant extracts and creature components. |
| More things to craft | Not yet decided | Accessories, tools, Sanctuary upgrades, cosmetics, decorations, collection items. |
| Dyes and scrolls | Not yet decided | Made from enemy drops: dyes from glowdust and ink, scrolls from ink. |
| Special monster parts | Not yet decided | Fights give parts for stronger recipes. |
| Idle activity details | Partly built | Items an hour show. Left: place, needs, time for each action, space, offline limit. |
| Offline limit | Not yet decided, conflict | The design suggests 8 hours, adjustable. It is 12 today. A product decision for the owner. |
| Welcome-back summary | Not yet decided | Time counted, XP, materials and interruptions in one card. |
| Clear stops | Partly built | A full bag only stops opening chests and crafting gear, and says so. Left: saying why a job ended. |
| Location tiers | Not yet decided | Safe places for basics, advanced ones for rare finds. |
| Speed, yield or rare finds | Not yet decided | A choice for each gathering job. |
| Rich, depleted or hazardous spots | Not yet decided | Optional changes to a gathering place. |
| Discoveries | Not yet decided | Rare finds unlock recipes, journal entries or areas. |
| Regional materials | Not yet decided | A few known materials for each region. |
| Work that goes on offline | Built | A job runs up to the offline limit. Yields are averages, so bad luck can't block it. |
| Recipe unlocks | Not yet decided | By level, discovery, rewards or quests. All recipes are open today. |
| Standard or exceptional quality | Not yet decided | A small bonus or a look, never needed. |
| Recipe mastery | Not yet decided | Repeats give efficiency or a look. |
| Batch crafting | Partly built | Refining runs in bulk. Left: crafting several at once. |
| Favorite recipes | Not yet decided | Pin the ones used most. |
| Full recipe preview | Partly built | Cost and effect show. Left: odds and quality. |
| Recipe tree | Partly built | The chain from raw to refined to gear exists. Left: a picture of it, and parts won in fights. |
| Prestige recipes | Not yet decided | Long optional recipes. |
| Looks and titles from life skills | Not yet decided | Collection rewards. |
| Gear without real tasks | Not yet decided, conflict | The design wants life skills to be a reliable way to gear. Crafting costs essence today, which only real tasks and walking give. |
| Healing and defense consumables | Partly built | Meals and potions for attack and gathering exist. These two need hero health first. |
| Auto-use settings | Not yet decided | Safe rules for using consumables by themselves. |
| Inventory extras | Partly built | Locking, bulk salvage with a review, capacity and unlimited materials exist. Left: grouping materials and pinning. |

**World, goals and tuning**
| Feature | Status | What it is |
|---|---|---|
| Unlocks by level, skill and story | Not yet decided | No single activity has to be maxed for the main adventure. |
| Region bundles | Partly built | Areas have their own monsters, boss and usual loot. Left: materials, a station or recipes, a story find, a reason to return. |
| More Sanctuary rooms | Not yet decided | Workshop, Library, Garden and Notice board, next to the Forge and Apothecary. |
| Wider Compendium | Partly built | The monster book exists. Left: materials, recipes, relics and combos. |
| Short and long goals | Parked, with active goals | From crafting one item to finishing an act. |
| Side goals | Not yet decided | Optional: finish a build, find a relic pair, explore a route. |
| Clear stopping points | Not yet decided | The app shows when it is a good moment to stop. Stopping never costs anything. |
| Balance checks | Partly built | A test compares the four ready-made builds. Left: defense, evasion and crit builds, and rewards for each hour. |
| Limits on stacking | Partly built | Crit has a cap. Left: limits on shields, dodge, resources and every other stat that stacks. |
| Combat trace for developers | Not yet decided | Shows how each number was worked out. |
| Five answers for each action | Not yet decided | What can I do, what does it cost, what might I get, why did it happen, what next. |

### Task perks (the owner's message of 2027-01-02)

Real tasks give strong perks, and the hero still progresses without them. Details and what to settle are under "Task perks" in [docs/combat-and-life-skills.md](docs/combat-and-life-skills.md). **Decided by the owner on 2027-01-02:** these perks replace the older task buffs, and habit relics and run charge stay next to them. Being tested with Act 1 as bundle 2, except the milestone rewards.

| Feature | Status | What it is |
|---|---|---|
| Quickstep | Being tested | Movement break: dodge one attack or a short evasion window. |
| Training | Being tested | Strength session: more damage or stagger for the next boss or some fights. |
| Ready Guard | Being tested | Mobility session: start fights with a shield or better block. |
| Clear Focus | Being tested | Water goal: skill damage, resource recovery or cooldowns. |
| Trail Sense | Being tested | Walk or steps goal: accuracy, loot or the next gathering trip. |
| Rested | Being tested | Sleep check-in: an optional all-round bonus. Short sleep costs nothing. |
| Recovery | Being tested | Pain check-in or rest day: defense, healing or the next return to training. |
| Combo perks | Being tested, overlaps habit combos | Four pairs of tasks with their own perk, shown before the second task. |
| Claim a perk | Being tested | The player picks one when several are ready. |
| Perks last for fights | Being tested | A number of fights or activities, never hours. |
| Saved perk charges | Being tested | Each perk keeps a few charges for a boss. |
| Milestone rewards | Not yet decided | Now and then a relic, a look, a talent option or lore, for totals such as 10 strength sessions or 100,000 steps. |

### Enemies and bosses (the owner's design of 2027-01-02)

**Decided by the owner on 2027-01-02:** today's four areas stay, and the five acts are story chapters on top of them, and the act stories fit those places. Beating the Act 4 boss opens a story tower for Act 5, while the endless tower stays at level 100. All 17 monsters stay, and The Unfinished King is the one new enemy, as the final boss. Being tested as bundle 2, except the milestone rewards.

Every enemy, boss phase, counter and drop, with 6 points to settle first, is in [docs/enemies-and-bosses.md](docs/enemies-and-bosses.md). No health task is ever needed to beat an enemy. The boss reward choice, elite drops, fight log and loss hint already have rows above.

| Feature | Status | What it is |
|---|---|---|
| Role for every enemy | Not yet decided, overlaps parked enemy roles | Bruiser, Skirmisher, Support, Guard, Trickster, Swarm, Elite and Boss, each with fair counters. |
| Tells and boss phases | Partly built, being tested with the Milemarker | A text or icon before a big attack, and bosses that change in three phases. |
| Enemy status effects | Not yet decided, overlaps parked status effects | Expose, Slow and Marked, plus Poison, Root, Drenched and cleansing, which are new. |
| Enemy data sheet | Not yet decided | Role, act, fight values, attacks, tells, counters and loot for each enemy. No hidden rule breaks. |
| Map of today's 17 monsters | Proposed, waits for the owner | Role, act and signature move for each one. Split 3, 4, 3, 3, 4, with the dragons in Act 5. |
| Act 1: The First Steps | Story and boss being tested, the rest not yet decided | Ideas for moves and rewards: Roadside Nibbler, Brambleback, Lantern Moth, Hedgeward. Elite: Rift-Touched Brambleback. Boss: The Milemarker. |
| Act 2: The Overgrown Road | Design decided, not when to build | Ideas for moves and rewards: Sapspitter, Rootsnare, Barkmaw, Thornlings. Elite: Hollow Treant. Boss: Mother of Thorns. |
| Act 3: The Sunken Archive | Design decided, not when to build | Ideas for moves and rewards: Archive Sentry, Ink Wisp, Floodbound, Rune Scribe. Elite: Archive Custodian. Boss: The Drowned Index. |
| Act 4: The Broken Sky | Design decided, not when to build | Ideas for moves and rewards: Galehook, Stormglass, Cloud Ram, Kite Warden. Elite: Tempest Harrier. Boss: The Skybound Colossus. |
| Act 5: The Tower Beyond | Design decided, not when to build | Ideas for moves and rewards: Oathbreaker, Mirror Shade, Bellkeeper, Crown Guard. Elite: Twin Echoes. Final boss: The Unfinished King. |
| What every act has | Design decided, not when to build | A short story beat, a mechanic, a boss, a reward choice, optional side rooms with lore, and a lasting change to the Sanctuary. Scenes can be skipped. |
| Act mechanics | Not yet decided | Act 1 the run loop and the first relic, Act 2 roots, poison, swarms and a new route, Act 3 traps, armor, puzzle fights and the Compendium, Act 4 flyers, weather hazards and split battles, Act 5 rematches and build checks. |
| Rival, ally and ending | Not yet decided | The rival appears in Act 1, an ally may join in Act 4, and Act 5 ends with the main threat and a choice of ending reward. |
| Elite modifiers | Not yet decided | Armored, Frenzied, Siphoning, Rifted, Packbound, Quickened. One for each elite at first. |
| Replay variants | Not yet decided | Veteran, Rifted, challenge bosses, a daily or weekly enemy, and named rematches. |
| Act materials | Not yet decided | Each act has its own material family that combines with life skill materials. |
| Rare drops that unlock things | Not yet decided | A recipe, look, title or Sanctuary decoration. Never needed for a must-have upgrade. |
| Reward record for each enemy | Not yet decided | XP, amounts, odds, recipe links, first-discovery and completion rewards. |
| Next enemy action | Design decided, not when to build | The fight view shows what the enemy does next. Also in the roguelike design. |
| Defensive skills by themselves | Not yet decided | Block, heal and interrupt skills fire when their conditions are met. |
| Three postures | Not yet decided | Balanced, Guarded or Aggressive, set before the fight. Details for "Combat posture" above. |
| Enemy pages in the Compendium | Partly built | The owner also calls it the bestiary. Art, silhouettes and times beaten exist in the monster book. Left: act, role, tells, hints about behavior and drops, recipe links, rewards. |
| Checklist for new enemies | Not yet decided | Eight questions to answer before adding one. |

### Parked by the owner
| Feature | Status | What it is |
|---|---|---|
| Weekly consistency reward | Parked | Choose coins, materials or a cosmetic token. |
| Task swaps and flexible weekly goals | Parked | Trade a task for another one, and set goals by the week. |
| The owner's five classes | Parked | Vanguard, Striker, Ranger, Mystic, Warden. The app has Warrior, Ranger, Mage, Monk, Engineer. |
| Signature skill | Parked | A build of one passive path, 2 active skills and 1 signature. The app has up to 4 active skills. |
| Enemy roles and boss phases | Parked, except the Milemarker's phases | Bruiser, Skirmisher, Support, Guard, Trickster, and bosses that signal their attacks. |
| Five status effects | Parked | Burn, Slow, Expose, Guarded, Marked, the same for hero and enemies, with icons and turns left. |
| Coins, tokens and keys | Parked | Each reward gets one clear use. Materials and chests are built. |
| Active goals and weekly challenges | Parked | A few goals on screen, and challenges with a choice of reward. |
| A game-like interface | Parked | The whole app looks and feels like a game, with backgrounds. |

### Comfort and polish

Section 14 of the owner's design. **Parked:** the owner answered "yes" on 2027-01-02 when asked if "park" covered it.

| Feature | Status | What it is |
|---|---|---|
| Skip fight animations | Parked | A switch. It doesn't exist yet. |
| Reduce Motion and sound controls | Built | They stay easy to find. |
| Reduced flashes | Parked | Fewer bright flashes in fights. |
| Text size | Parked, partly built | The iPhone's text size works, with a cap in some places. |
| High contrast and clear icon labels | Parked | Easier to read. |
| Background music | Parked | With its own off switch. |
| "Hide helmet" switch | Parked | Shows the hair that armor covers in fights. |
| Clearer fight feedback | Parked | Skill damage, healing and level effects are easy to see. |
| Visual and sound fixes | Parked | The cropped sword glow, covered hair and audio warning under "Known problems". |

### Dropped or replaced
| Feature | Status | What it is |
|---|---|---|
| Gear traits and sets | Dropped | One trait for each item, bonuses at 2 and 4 pieces, and a set preview: Trailblazer, Ironbark, Scholar, Duelist, Wayfarer. The owner wrote "Gear sets and traits go" on 2027-01-02, read as "remove them". |
| Collection rewards | Dropped with sets | A title, visual effect or lore entry for finishing a set. |
| Older task buffs | Replaced by task perks | Momentum, Training, Quickstep, Focus, Guard, Rested. |
| Older five stats | Replaced by the combat foundation | Power, Guard, Speed, Focus, Fortune. The app uses Power, Focus, Vitality, Precision and Agility. |

### Suggested by Claude, not asked for
| Feature | Status | What it is |
|---|---|---|
| Checked tasks | Not yet decided | The owner asked how to verify tasks. Ideas: full XP only for a finished timer, Apple Health, a camera rep counter. |
| Sure crit after a real task | Not yet decided | The next hit is always critical. |
| TestFlight | Not yet decided | Updates without a cable. Needs the paid Apple account. |

### Open questions for the owner
1. Keep merges case by case? That is how it works now: nothing merges until the owner says so.
2. Which theme for expeditions: dark fantasy, post-apocalyptic, sci-fi or cozy/anime? The first one uses today's forest, crypt, north and volcano.
3. Combat, items and life skills: which part comes first, and do enemy roles, boss phases, status effects, keys and goals, which are parked but came back in it, stay parked? The 11 conflicts are at the top of `docs/combat-and-life-skills.md`.
4. Which habits are at the core of a run: workouts, steps, food, sleep or your own?
5. Enemies and bosses: is the map of the 17 monsters right? It is in `docs/enemies-and-bosses.md`, with the other points.
6. Roguelike runs: the 6 points at the end of `docs/roguelike-runs.md`. The biggest is whether run bosses can fall without real tasks.

## For the next build
- Nothing yet. Add notes from playing here.

## Known problems
- The glow on a raised legendary or better sword is cut off at the tip.
- Armor hides new hair in fights.
- At the largest text size, the button that changes what the hero does breaks words.
- iOS logs an audio warning at each sound, because sounds start on the main thread. Fix it only if fights stutter on the iPhone.

## Waiting on the owner
- Notes from playing the newest build.
- The open questions under "Planned features".
