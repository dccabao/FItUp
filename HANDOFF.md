# Handoff: what works now and what's next

Updated 2027-01-02, 11:15 AM Manila. Check open pull requests for anything newer.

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
- **Delete all progress** (PR 19, merged): last section in Settings, with two confirmations. It clears everything except reminder, sound and look settings. A new saved setting must be copied in `GameState.startedOver`, or it is reset too.
- **Habit relics, run charge and run history** (PR 18, merged): the 10 boosts became 25 relics in five habit kinds. Rules are in `docs/hero.md`.
- **14-day expedition** (PR 21, not merged): one modifier, a final boss on day 14, leave any time. Rules are in `docs/hero.md`.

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
| Habit combos | Not yet decided | Different habits boost each other, so the week becomes a build. |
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

### Parked by the owner
| Feature | Status | What it is |
|---|---|---|
| Stats on gear | Parked | Strength, agility, intelligence, luck and crit chance on weapons, armor and jewelry. |
| Five stats | Parked | Power, Guard, Speed, Focus, Fortune. Overlaps with the row above, so pick one. |
| Task buffs | Parked | Momentum, Training, Quickstep, Focus, Guard, Rested. |
| Weekly consistency reward | Parked | Choose coins, materials or a cosmetic token. |
| Task swaps and flexible weekly goals | Parked | Trade a task for another one, and set goals by the week. |
| Gear slots, traits and sets | Parked | Weapon, armor and two accessories, one trait each, bonuses at 2 and 4 pieces: Trailblazer, Ironbark, Scholar, Duelist, Wayfarer. |
| The owner's five classes | Parked | Vanguard, Striker, Ranger, Mystic, Warden. The app has Warrior, Ranger, Mage, Monk, Engineer. |
| Signature skill | Parked | A build of one passive path, 2 active skills and 1 signature. The app has up to 4 active skills. |
| Enemy roles and boss phases | Parked | Bruiser, Skirmisher, Support, Guard, Trickster, and bosses that signal their attacks. |
| Five status effects | Parked | Burn, Slow, Expose, Guarded, Marked, the same for hero and enemies, with icons and turns left. |
| Story Acts 1-5 | Parked | The First Steps, The Overgrown Road, The Sunken Archive, The Broken Sky, The Tower Beyond. Each has a boss, a reward choice, side rooms and a hub change. |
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

## For the next build
- Nothing yet. Add notes from playing here.

## Known problems
- The glow on a raised epic or legendary sword is cut off at the tip.
- Armor hides new hair in fights.
- iOS logs an audio warning at each sound, because sounds start on the main thread. Fix it only if fights stutter on the iPhone.

## Waiting on the owner
- Notes from playing the newest build.
- The open questions under "Planned features".
