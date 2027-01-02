# Handoff: what works now and what's next

Updated 2027-01-02, 3:30 PM Manila. Check open pull requests for anything newer.

## Works now (main, with PR 10 and PR 14)
- **Today:** tiny daily tasks, reminders, custom tasks, sports, check-in, weight log.
- **Journey and Progress:** four stages, XP, ranks, streaks, badges, charts.
- **Hero:** five classes, idle fights, weekly runs, monsters and dragons, skills, crits, capes, wings, glow, steps, level 100 tower.
- **Builds and items:** passive trees, active skills, saved builds, inventory, loot chests, item icons, 14 life skills.
- **Fight numbers:** a plain hit shows about a tenth of the hero's power, so 70 became 7. Display only.
- **Wardrobe:** pulls for outfit colors, hair, pets and titles.
- **Sounds:** tasks, reminders, fights and loot.

**On the iPhone:** `bd99537`, with PR 17.

## Being tested
- **Task perks, combos and Act 1** (bundle 2, not merged): seven perks from tasks, four combos, and the story with its boss, the Milemarker. Rules are in `docs/hero.md`, and the choices made are in `docs/combat-and-life-skills.md` and `docs/enemies-and-bosses.md`.
- **Combat foundation** (bundle 1, PR 24, merged, not on the iPhone yet): hero health, lost boss fights that cost nothing, one stat sheet, the order of a hit, and a fight summary. Rules are in `docs/hero.md`, and the choices on the 11 conflicts in `docs/combat-and-life-skills.md`.
- **Delete all progress** (PR 19, merged, not on the iPhone yet): last section in Settings, with two confirmations. It clears everything except reminder, sound and look settings. A new saved setting must be copied in `GameState.startedOver`, or it is reset too.
- **Habit relics, run charge and run history** (PR 18, merged, not on the iPhone yet): the 10 boosts became 25 relics in five habit kinds. Rules are in `docs/hero.md`.
- **14-day expedition** (PR 21, merged): one modifier, a final boss on day 14, leave any time. Rules are in `docs/hero.md`.

## Next
1. The owner plays and picks the next task, from the planned features below or from play notes.

## Planned features

Every idea the owner has shared that isn't fully built, checked on 2027-01-02 against the owner's own messages and the code.

- **Built**: in the app now. **Partly built**: some of it is in the app.
- **Parked**: the owner said to park it. Don't build it until the owner asks.
- **Not yet decided**: nobody has said build or park. Ask first.

### The roguelike part
| Feature | Status | What it is |
|---|---|---|
| Weekly run | Built | New run each Monday: floors, a boss every 5 floors, pick 1 of 3 relics at the start and after each boss. Only the floor and relics reset. |
| Run charge | Being tested | Habits fill a small meter. Spend it on a reroll or a fourth choice. |
| Run history | Being tested | Floor, bosses and relics of each finished run. |
| Expeditions | 14 days being tested, 30 days not yet decided | Long runs in place of endless streaks. Each new run has a fresh seed and a new modifier. |
| How a run ends | Being tested | At the final boss, or when the player leaves. A missed day or a bad week never ends it. What was banked stays. |
| Relics | Being tested, partly built | Different habits each offer a relic for the run. Left: more relic ideas, and picking starting relics. The owner's idea: healthy actions draft buffs that last for the run. Examples: Iron Stomach (protein, +15% stamina regen), Clarity (8 hours of sleep, double crit chance on tomorrow's workout). Pick starting relics too. |
| Week 2 boss | Being tested | The big fight that closes a 14-day run. |
| Compendium | Not yet decided | Combos found in a run join the relic pool for good. |
| Relic bans and rerolls | Rerolls being tested, bans not yet decided | Remove or swap relics the player doesn't want, such as running ones. |

### Kept between runs
| Feature | Status | What it is |
|---|---|---|
| Shards | Not yet decided | Permanent currency (Willpower Shards or Aether) from daily quests and finished runs. Not the same as the Wardrobe's shards. |
| Permanent talent tree | Not yet decided | Spend shards outside runs. Today's passive trees use level points instead. |
| Grace Period | Not yet decided | Talent: one missed day per run keeps the combo multiplier. Streaks already forgive one missed day in 7. |
| Fast Metabolism | Not yet decided | Talent: one more relic slot for food habits. |
| Second Wind | Not yet decided | Talent: once per run, a failed workout day becomes a "Rest & Recovery" bonus. |
| Classes unlocked by real milestones | Not yet decided | Start as a Novice, then unlock Juggernaut (10 strength sessions), Strider (100,000 lifetime steps) and Monk (14-day sleep and mindfulness run), each with its own relic pool. Today all five classes are open from the start. |
| Ascendancies | Partly built | Specializations at level 20 and advanced classes at 50 exist. Milestone unlocks don't. |
| Sanctuary | Not yet decided | A camp, outpost or biome that grows with materials from runs and never goes backward. The Forge unlocks better gear and relics, the Apothecary better recovery. |

### Habits that work together
| Feature | Status | What it is |
|---|---|---|
| Habit combos | Not yet decided, combo perks being tested | Different habits boost each other, so the week becomes a build. |
| Circadian | Not yet decided | Water plus early sunlight multiplies step rewards. |
| Early Bird | Not yet decided | 8 hours of sleep plus a morning walk gives a relic. |
| Hybrid Class | Not yet decided | Mobility plus strength training opens its own talent tree. |

### Rest and recovery
| Feature | Status | What it is |
|---|---|---|
| Campfire actions | Not yet decided | Rest days, stretching and sleep goals boost the next heavy session. |
| Fatigue, Morale and Injury Risk | Not yet decided, bonuses only | Recovering gives a bonus. Pushing hard never cuts XP. |
| Sprain | Not yet decided, bonuses only | Recovering gives a bonus. It never locks quests. |
| Juggernaut's sleep rule | Not yet decided, bonuses only | Good sleep gives a bonus. Short sleep costs nothing. |

**Decided by the owner on 2027-01-02:** these are recovery bonuses only, with no penalties. That settles how they work, not when to build them.

### With other people and outdoors
| Feature | Status | What it is |
|---|---|---|
| Squad raids | Not yet decided | 2 to 4 friends share a weekly boss or base defense, each at their own time. Needs a server. |
| Squad roles | Not yet decided | Tank (lifting), Scout (steps and cardio), Cleric (sleep, water, mindfulness). |
| GPS territory | Not yet decided | Walking a loop claims blocks for a faction, like Agawan Base or Ingress. Needs location access and a server. |
| Supply caches | Not yet decided | Loot left on a route, collected by walking past it the next day. |
| Strider's GPS mana | Not yet decided | Outdoor distance powers passive buffs for the rest of the day. |
| Roguelike MMO | Not yet decided | The owner asked for it "if possible". The solo part is built. The online part needs a server and accounts. |

### Combat, items and life skills (the owner's design of 2027-01-02)

The rules, numbers, suggested order and 11 conflicts to settle first are in [docs/combat-and-life-skills.md](docs/combat-and-life-skills.md). Health tasks stay bonus-only in all of it: a missed task, pain, rest or short sleep never removes combat power. "Partly built" means the rest is not yet decided.

The design also repeats ideas that have a row elsewhere in this list: Sanctuary, Compendium, comfort options, and the parked gear slots, traits and sets, enemy roles and boss phases, status effects, keys, goals and weekly challenges. Those keep their status.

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
| Full skill details | Partly built | Left: cost, what makes it fire, automatic or tapped, effect at the current level. |
| Shared status effect rules | Parked, with the five status effects | Icon, duration and one stacking rule for all. Repeated log lines are combined. |
| Elite enemies | Not yet decided | One special rule and better loot. |
| Swarms | Built | Packs of 3 or 5, and area skills hit all of them. |
| Enemy counters | Partly built | Each monster shows the class it is weak to. Left: counters by build, and visible resistances. |
| Defeat with a hint | Being tested | A lost fight costs nothing and suggests one change. |
| Challenge fights and rematches | Not yet decided | Optional, with tougher rules. |

**Items and loot**
| Feature | Status | What it is |
|---|---|---|
| Item details | Partly built | Left: level requirement, category and where it comes from. |
| Item stat families | Parked, with stats on gear | Offense, defense, utility and special. |
| Named item effects | Not yet decided, overlaps parked traits | Such as a short shield after a dodge. |
| Uncommon, and a role for each rarity | Not yet decided, conflict | Rarity adds effects, not only numbers. Uncommon needs a save migration. |
| Favorite items stay useful | Partly built | Upgrades exist, but belong to the slot and not to the item. |
| Set preview and set rules | Parked, with gear sets | All effects show before equipping, and no bonus needs a daily habit. |
| Looks apart from combat gear | Partly built | The Wardrobe has outfit colors, hair, pets and titles. Left: picking how worn gear looks. |
| Drops from ordinary enemies | Not yet decided | Materials and sometimes gear. Only bosses drop loot today. |
| Elite drops | Not yet decided | Better materials or a focused item. |
| Boss reward choice | Not yet decided | Pick one of several useful rewards. Today a boss drops one chest. |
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
| Recipe mastery | Not yet decided | Repeats give efficiency, a look or a choice of trait. |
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
| Balance checks | Partly built | A test compares the four ready-made builds. Left: defense, evasion and crit builds, and rewards for each hour. |
| Limits on stacking | Partly built | Crit has a cap. Left: limits on shields, dodge, resources and every other stat that stacks. |
| Combat trace for developers | Not yet decided | Shows how each number was worked out. |
| Five answers for each action | Not yet decided | What can I do, what does it cost, what might I get, why did it happen, what next. |

### Task perks (the owner's message of 2027-01-02)

Real tasks give strong perks, and the hero still progresses without them. Details and what to settle are under "Task perks" in [docs/combat-and-life-skills.md](docs/combat-and-life-skills.md). **Decided by the owner on 2027-01-02:** these perks replace the parked task buffs, and habit relics and run charge stay next to them. Being tested as bundle 2, except the milestone rewards.

| Feature | Status | What it is |
|---|---|---|
| Quickstep | Being tested | Movement break: dodge one attack or a short evasion window. Needs hero health. |
| Training | Being tested | Strength session: more damage or stagger for the next boss or some fights. |
| Ready Guard | Being tested | Mobility session: start fights with a shield or better block. Needs hero health. |
| Clear Focus | Being tested | Water goal: skill damage, resource recovery or cooldowns. |
| Trail Sense | Being tested | Walk or steps goal: accuracy, loot or the next gathering trip. |
| Rested | Being tested | Sleep check-in: an optional all-round bonus. Short sleep costs nothing. |
| Recovery | Being tested | Pain check-in or rest day: defense, healing or the next return to training. |
| Combo perks | Being tested | Four pairs of tasks with their own perk, shown before the second task. |
| Claim a perk | Being tested | The player picks one when several are ready. |
| Perks last for fights | Being tested | A number of fights or activities, never hours. |
| Saved perk charges | Being tested | Each perk keeps a few charges for a boss. |
| Milestone rewards | Not yet decided | Now and then a relic, a look or a talent option. |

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
| Act 2: The Overgrown Road | Not yet decided, overlaps parked story acts | Ideas for moves and rewards: Sapspitter, Rootsnare, Barkmaw, Thornlings. Elite: Hollow Treant. Boss: Mother of Thorns. |
| Act 3: The Sunken Archive | Not yet decided, overlaps parked story acts | Ideas for moves and rewards: Archive Sentry, Ink Wisp, Floodbound, Rune Scribe. Elite: Archive Custodian. Boss: The Drowned Index. |
| Act 4: The Broken Sky | Not yet decided, overlaps parked story acts | Ideas for moves and rewards: Galehook, Stormglass, Cloud Ram, Kite Warden. Elite: Tempest Harrier. Boss: The Skybound Colossus. |
| Act 5: The Tower Beyond | Not yet decided, overlaps parked story acts | Ideas for moves and rewards: Oathbreaker, Mirror Shade, Bellkeeper, Crown Guard. Elite: Twin Echoes. Final boss: The Unfinished King. |
| Elite modifiers | Not yet decided | Armored, Frenzied, Siphoning, Rifted, Packbound, Quickened. One for each elite at first. |
| Replay variants | Not yet decided | Veteran, Rifted, challenge bosses, a daily or weekly enemy, and named rematches. |
| Act materials | Not yet decided | Each act has its own material family that combines with life skill materials. |
| Rare drops that unlock things | Not yet decided | A recipe, look, title or Sanctuary decoration. Never needed for a must-have upgrade. |
| Reward record for each enemy | Not yet decided | XP, amounts, odds, recipe links, first-discovery and completion rewards. |
| Next enemy action | Not yet decided | The fight view shows what the enemy does next. |
| Defensive skills by themselves | Not yet decided | Block, heal and interrupt skills fire when their conditions are met. |
| Three postures | Not yet decided | Balanced, Guarded or Aggressive, set before the fight. Details for "Combat posture" above. |
| Enemy pages in the Compendium | Partly built | Art, silhouettes and times beaten exist in the monster book. Left: act, role, tells, drops with hints, recipe links, rewards. |
| Checklist for new enemies | Not yet decided | Eight questions to answer before adding one. |

### Parked by the owner
| Feature | Status | What it is |
|---|---|---|
| Stats on gear | Parked | Strength, agility, intelligence, luck and crit chance on weapons, armor and jewelry. |
| Five stats | Parked | Power, Guard, Speed, Focus, Fortune. Overlaps with the row above, so pick one. |
| Task buffs | Replaced by task perks | The older list: Momentum, Training, Quickstep, Focus, Guard, Rested. |
| Weekly consistency reward | Parked | Choose coins, materials or a cosmetic token. |
| Task swaps and flexible weekly goals | Parked | Trade a task for another one, and set goals by the week. |
| Gear slots, traits and sets | Parked | Weapon, armor and two accessories, one trait each, bonuses at 2 and 4 pieces: Trailblazer, Ironbark, Scholar, Duelist, Wayfarer. |
| The owner's five classes | Parked | Vanguard, Striker, Ranger, Mystic, Warden. The app has Warrior, Ranger, Mage, Monk, Engineer. |
| Signature skill | Parked | A build of one passive path, 2 active skills and 1 signature. The app has up to 4 active skills. |
| Enemy roles and boss phases | Parked, except the Milemarker's phases | Bruiser, Skirmisher, Support, Guard, Trickster, and bosses that signal their attacks. |
| Five status effects | Parked | Burn, Slow, Expose, Guarded, Marked, the same for hero and enemies, with icons and turns left. |
| Story Acts 1-5 | Act 1 being tested, acts 2 to 5 parked | The First Steps, The Overgrown Road, The Sunken Archive, The Broken Sky, The Tower Beyond. Each has a boss, a reward choice, side rooms and a hub change. |
| Coins, tokens and keys | Parked | Each reward gets one clear use. Materials and chests are built. |
| Active goals and weekly challenges | Parked | A few goals on screen, and challenges with a choice of reward. |
| Comfort options | Parked, partly built | Reduce Motion and sound controls work. A switch to skip fight animations doesn't exist. |
| A game-like interface | Parked | The whole app looks and feels like a game, with backgrounds. |

### Suggested by Claude, not asked for
| Feature | Status | What it is |
|---|---|---|
| Checked tasks | Not yet decided | The owner asked how to verify tasks. Ideas: full XP only for a finished timer, Apple Health, a camera rep counter. |
| Background music | Not yet decided | With its own off switch. |
| "Hide helmet" switch | Not yet decided | Shows the hair that armor covers in fights. |
| Sure crit after a real task | Not yet decided | The next hit is always critical. |
| TestFlight | Not yet decided | Updates without a cable. Needs the paid Apple account. |

### Open questions for the owner
1. Keep merges case by case? That is how it works now: nothing merges until the owner says so.
2. Which theme for expeditions: dark fantasy, post-apocalyptic, sci-fi or cozy/anime? The first one uses today's forest, crypt, north and volcano.
3. Combat, items and life skills: which part comes first, and do the parked parts that came back in it stay parked? The 11 conflicts are at the top of `docs/combat-and-life-skills.md`.
4. Enemies and bosses: is the map of the 17 monsters right? It is in `docs/enemies-and-bosses.md`, with the other points.

## For the next build
- Nothing yet. Add notes from playing here.

## Known problems
- The glow on a raised epic or legendary sword is cut off at the tip.
- Armor hides new hair in fights.
- At the largest text size, the button that changes what the hero does breaks words.
- iOS logs an audio warning at each sound, because sounds start on the main thread. Fix it only if fights stutter on the iPhone.

## Waiting on the owner
- Notes from playing the newest build.
- The open questions under "Planned features".
