# The hero: an idle RPG fed by real life

**Loop:** the hero fights and gathers by itself, real tasks beat the bosses it can't, bosses drop gear, and gear shows on its body.

- **One level.** The hero's level is the app's level, so the ranks stay as they are and old saves keep theirs. A full day of stage 1 tasks gives about 205 XP. Idle time gives 10 at most and steps 25.
- **Run.** Each Monday starts a new run on floor 1. Floors clear by themselves and every fifth floor is a boss. A run starts with a choice of 1 of 3 relics, and each boss gives another. The new week resets only the floor and relics, and the finished run goes into "Past runs" with its floor, bosses and relics.
- **Expedition.** An optional 14-day run in place of the weekly one, with its own seed. `Expedition.swift`
  - Before the start the player sees one modifier and the final boss. Looking again can't change them, and a modifier never comes twice in a row. The five modifiers are Iron Hides, Treasure Road, Dragon Season, Relic Hoard and Rising Tide.
  - Starting ends the weekly run. Mondays don't reset an expedition, and each kind of habit can give one relic in each of its two weeks.
  - On day 14 a dragon arrives as the final boss, from any floor, and waits with no deadline. Its health is set to the hero's strength at that moment: 450 strike seconds on top of the usual fight, which is most of a full day or about 4 small days. Saved strikes count. A deeper floor gives better loot.
  - Beating it gives a legendary item or better and 3 pulls, then a weekly run starts. Leaving early keeps everything but the relics and the floor.
  - One start a week, so early floors can't be replayed for loot.
- **Habit relics.** Five kinds of habits have five relics each: water (3 glasses), mobility (any neck or back routine), movement (the walk task, 3 movement breaks, 3,000 steps or a sport), strength (the strength session or a sport) and recovery (sleep, check-in or wind down). `Relic.swift` and `WeeklyRun.swift`
  - A day gives one choice of 3 at most. With several kinds done, the player picks which one pays. Each kind gives one relic in a run, so different habits pay best.
  - A choice waits until the run ends. Skipping uses up only that day, so the same kind can offer again later.
  - On rest days a check-in counts for mobility, movement, strength and recovery.
- **Run charge.** Each kind of habit adds 1 to a meter of 6, up to 3 a day. A reroll costs 2 and a fourth choice costs 3, for boss relics too. It carries over to the next run. In code it is `runCharge`, and `charge` is the boss strikes.
- **Monsters.** Five floors share an area: forest, crypt, frozen north, volcano, then again. Each has its own monsters, attacks and boss, and the boss favors one kind of item. Every monster has a weakness to one class, which makes that fight 25% shorter. From floor 10 a boss has a 20% chance to be a dragon, which is tougher and always drops a rare item or better. Slimes, bats, skeletons, wolves and imps sometimes come in packs of 3, and rarely 5. A pack takes as long as one monster, and area skills hit all of it. The monster book counts what was beaten.
- **Strikes.** Each built-in task saves up boss damage and gives essence. A boss that is too strong wins every try until enough strikes are saved or the hero gets stronger. Nothing is lost by missing a day, and unused strikes carry over.
- **Classes.** Warrior, Ranger, Mage, Monk and Engineer, free to change. Two specializations each at level 20, and each one grows into an advanced class at level 50.
- **Loot.** Bosses drop chests, which wait unopened for as long as the player likes, also after time away. The bag holds 60 items. A full bag only stops the opening and never destroys anything. Locked and worn items can't be salvaged, and salvaging a rare or better item asks first. `HeroArt.icon` draws an item from the same sprites the hero wears, and `GoodsArt` has the materials, meals, potions and gems. `InventoryView.swift`
- **Builds.** Each class keeps up to 3 builds. A build holds a specialization, passive points, active skills and their upgrades. Every change is free. Four ready-made builds fill all of it for the current level.
  - **Passive tree.** One point for each level after the first. Every class has its own tree: a first node, four lanes (direct hits, skills, packs and ailments, real life), and a branch for each specialization that ends in a keystone, a strong bonus with a price. `Passives.swift`
  - **Active skills.** Seven for each class, and slots at levels 2, 5, 10 and 20. The hero casts the first ready one by itself. A tap casts it by hand for 3 extra seconds of fighting, then it rests three times as long as usual. Taps can't beat a boss that needs real tasks.
  - **Skill upgrades.** One point for every 3 levels. Each skill has three steps with one choice in each, such as more hits, an ailment, hitting the whole pack or every third cast landing twice. `Skills.swift`
  - **How a fight is worked out.** `Combat.swift` plays a minute of casts and takes the average, one for packs and one for bosses. Wide skills count more on normal floors, and ailments count more against bosses. `everyClassHasSeveralGoodBuilds` checks that all four ready-made builds are worth playing for every class and specialization.
- **Boss fights and health.** A boss hits every 3 seconds for a tenth of the usual health at the hero's level, so a hero without any defense stands 30 seconds, the limit from before health. Defense only adds time, so nobody is weaker than before. After 30 seconds each hit is 20% stronger than the last, so no defense holds forever. `Fight.swift`
  - **Win or lose.** The hero wins when the boss falls before the health runs out, saved strikes included. A lost fight takes nothing, shows one hint, and starts again by itself. On normal floors the hero recovers faster than it is hurt and can't fall.
  - **Order of a hit.** Dodge, block (60% less), armor or resistance, shield, health. Magic, fire and breath meet resistance, and all other hits meet armor. Both stop at 60%.
  - **No luck.** A 25% block stops every fourth hit, so the result is the same on the screen and after hours away. Damage on the boss still comes from the average below.
  - **One stat sheet.** `HeroStats` in `Fight.swift` holds every number of the hero. The fight, the hero screen, item cards and comparisons use the same functions. The formulas are under "Combat formulas" below.
  - **Class defenses.** Warrior blocks 25%, Ranger dodges more, Mage starts with a shield of 20% health, Monk heals 2% every 3 seconds, Engineer has more armor. Bulwark and Ironpalm have more health, also as advanced classes. Aura skills heal 4%.
  - **Summary.** The Hero screen shows the last boss that fell, or the fight that is being lost: damage, strikes, crits, misses, healing, blocks, dodges, why it ended, and where the boss's hits went. Only the last win is saved.
- **Task perks.** Seven perks, one for each kind of task. `Perks.swift`
  - A task saves its perk once a day, up to 3 of each, and they never run out. The app says "saved", because run charge and strikes already use the word charge.
  - The player starts a perk. It lasts for 3 beaten bosses, in the run, the tower or the story. Time and lost fights use up nothing.

  | Perk | From | What it does |
  |---|---|---|
  | Quickstep | A movement break | Dodges 2 boss hits for sure |
  | Training | The strength session or a sport | +25% boss damage |
  | Ready Guard | Any neck or back routine | A shield of 30% health |
  | Clear Focus | 3 glasses of water | +10% power, +25% skill damage |
  | Trail Sense | The walk task or 3,000 steps | +40% loot luck, and 20 extra pieces while gathering |
  | Rested | 8 hours of sleep, claimed by the player | +10% power, health and loot luck |
  | Recovery | A body check-in, whatever the answer | +10% health, and 2% back every 3 seconds |

  - **Combos** need two tasks on the same day. Today shows a combo when one task is missing, and the player picks one a day. Yesterday's choice still waits. Iron Start (Training and Ready Guard) lasts one boss: a shield of 40%, and the boss misses its first 3 hits. Easy Stride (Trail Sense and Clear Focus): 1 sure dodge and 40 extra pieces. Fresh Legs (Quickstep and Rested): +5% power, skills 30% faster. Soft Landing (Recovery and Ready Guard): +10% health, and 4% back every 3 seconds.
  - On a rest day a check-in also gives Ready Guard, Trail Sense and Training, and exercise is never suggested.
  - `noPerkEverMakesAFightWorse` checks every perk. The final boss of an expedition and the Milemarker are measured without perks, so a perk can't make them tougher.
- **Story, Act 1: The First Steps.** Chapters on top of the forest, and runs don't change. Beating 20 Couch Slimes, 10 Spore Caps and a Slouch Golem opens the boss. Everything beaten before counts. `Story.swift`
  - **The Milemarker** is the Slouch Golem with a road sign in its back, so there are still 17 monsters. A try lasts about half a minute, then the hero goes back to the run, win or lose. Losing costs nothing.
  - Each phase is a third of its health. Planted: a hit twice as hard every 6 seconds, announced 3 seconds before. Crossroads: a red post makes hits 30% stronger and a blue one halves the hero's damage, until the hero knocks them down, faster with pack skills. Open Road: a weaker hit every 2 seconds, and 25% more damage taken.
  - Its health is 36 seconds of the hero's own damage at the first try, without relics, meals or perks, and stays that way. `theMilemarkerFallsWithoutRealTasks` checks that every class can win without any task.
  - The reward is one of a rare weapon, a rare chest piece, or a tool handle with +10% gathering for good.
- **Critical hits.** 5% chance for 150% damage to start with. Rangers, gloves, wings, some skills, relics and stars add to it. Fights run on averages, and `Combat.swift` turns them into the numbers on the screen, the same for the picture, the sound and the buzz. A plain hit shows about a tenth of the hero's power, and never less than 1. Reduce Motion keeps the numbers still and turns the shaking and buzzing off.
- **Gear.** A weapon and seven pieces of armor: head, body, arms, pants, feet, accessory, and wings or cape. Upgraded gear glows from +5, stronger at +10, and pulses at +15. Crafting upgrades the slot, so swapping items loses nothing. `Item.swift`
  - **Rarities.** Common, Uncommon, Rare, Legendary, Ancient and Immortal, with odds of 48/28/15/7/2 before luck. Immortal comes only from the tower. Weapons are bigger from Legendary on.
  - **Attributes.** Every item has Power. It also has Focus, Vitality, Precision or Agility, for 2, 3, 4, 8, 9 or 10 points by rarity, and a second one at half the points from Rare on. Helmets give Focus, body and pants Vitality, gloves Precision, boots and wings Agility. Weapons, amulets and capes differ from item to item. Wings also add crit damage.
  - **Weapons** are fast, balanced or slow, and each class has its own name for them, such as Shortsword, Sword and Greatsword. Fast ones suit builds around normal hits, slow ones builds around skills. Every rarity can be any of the three.
  - **Armor weight.** Head, body, arms, pants and feet are light, medium or heavy. Light gives up armor for Evasion and movement speed, and heavy does the opposite. The accessory and the wings or cape have no weight and give resistance.
  - There are no gear sets and no traits.
  - **Capes and wings** share a slot, and each keeps its own way to drop: capes from any boss, wings only from dragons.
  - **Comparing.** Every place with an Equip button shows what the item gives and what changes on the hero's stat sheet first. A worn item shows what it adds.
  - **Looks** are saved apart from rarity and power (`GearLook`), and fights never read them.
  - **Old saves.** The five old rarities were saved as numbers and the new ones are saved by name. Common and Rare stay, Epic becomes Legendary, Legendary stays and Mythic becomes Immortal. Old items keep their power and look. A hero with both a cape and wings keeps the stronger one on, the higher upgrade and the better gem. The other upgrade and gem are paid back.
  - **Saves from before cadence and weight.** Old weapons become balanced and old armor medium, which fight as they always did. Armor is the old one or more: body armor gets the new 1.5, and old boots keep 1 in place of 0.7. Nothing else on an item changes. The Hero tab shows the stat sheet before and after, once.
- **Life skills.** Fourteen, each with its own level. One job at a time, and the run waits meanwhile, which fits a boss that is still too strong. Time away counts up to 12 hours. `LifeSkills.swift`
  - **Gathering:** logging, mining (sometimes a gem), fishing, harvesting, skinning.
  - **Refining:** smelting, woodworking, leatherworking and weaving turn two raw pieces into one. With nothing left to refine, the hero goes back to the fight.
  - **Crafting** happens at once: weapons, armor, amulets, gems, meals and potions. Crafted gear gets better and rarer with the craft's level, but never passes the best floor, and wings and immortal items stay loot. A gem belongs to the slot, like an upgrade. One meal and one potion can be active.
  - **Real life:** gear, gems and potions cost essence, which only real tasks and walking give. Each trail chest makes the hero work 10% faster that day.
- **Steps.** Core Motion's pedometer, so no HealthKit, watch or paid Apple account. A chest every 1,000 steps, 5 at most.

- **Endgame, from level 100.** The endless tower is a separate climb of bosses and dragons that never resets. It uses the same strikes, so real tasks still decide how far the hero gets. Every fifth floor drops a legendary item, and every tenth an immortal one, a rarity found nowhere else. Every level from 100 on gives a star for a permanent bonus.
- **Level curve.** A level costs 500 XP at most, which puts level 100 at about 46,000 XP: under 8 months at 200 XP a day. Saves can only move up from this.
- **Pulls.** Each cleared day gives a pull, and every seventh one gives 2 more. A new level gives one, once a day at most, and a new stage gives 3. Pulls give looks only: outfit colors, hair, pets and titles. Odds are 60/27/10/3 for Common, Rare, Legendary and Ancient, with a legendary or better within 10 pulls and an ancient within 40. Duplicates become shards, which craft any look.

## Combat formulas

The code is in `Combat.swift` (damage), `Fight.swift` (defense and the stat sheet) and `Item.swift` (what an item gives). "Points" are the sum over all worn items. Percent bonuses come from classes, passives, relics, gems, meals, perks and stars. They all add up before they are used.

**Attributes**

| Attribute | One point gives |
|---|---|
| Power | 1 power of the hero, before percent bonuses |
| Vitality | 1% health |
| Precision | 1% crit chance and 0.5% accuracy |
| Agility | 1% attack speed, 1% skill speed, 1% movement speed and 1 evasion point |
| Focus | 1% skill damage, and 0.5% damage of normal hits with a magic weapon. Cooldowns belong to Agility, because faster skills made some older builds weaker |

**Offense**

- Hero power = (8 + 4 × level + power of all gear + 2 for each upgrade) × (1 + power bonuses)
- Physical or magic attack = hero power ÷ 9 × weapon hit × (1 + normal hit bonuses) × (1 + Focus ÷ 200, only for magic). The Mage's weapons are magic, all others physical.
- Base damage of a weapon = its power ÷ 9 × weapon hit
- Attack speed = weapon attacks a second × (1 + Agility%), 2.5 at most. A skill takes the place of the normal attack in its second.
- Accuracy = 90% + Precision ÷ 2, 100% at most. It counts for normal hits and skills, not for ailments and skills cast by hand. The ÷ 9 in place of ÷ 10 makes up for the usual misses, so nobody got weaker when accuracy came in.
- Crit chance = 5% + Precision + crit bonuses, 75% at most. Crit damage = 150% + bonuses.
- Skill damage = weapon skill × (1 + Focus + skill bonuses). Each skill has its own base on top.
- Cooldown = the skill's own ÷ (1 + Agility + skill speed bonuses), 2 seconds at least. Cooldown reduction = 1 − 1 ÷ that sum.
- Boss damage a second = the average of a minute of all this, with crits, misses, ailments and boss bonuses.

| Weapon | Attacks a second | Weapon hit | Weapon skill |
|---|---|---|---|
| Fast | 1.5 | 0.75 | 0.92 |
| Balanced | 1 | 1 | 1 |
| Slow | 0.6 | 1.6 | 1.08 |

**Defense**

- Health = (50 + 5 × level) × (1 + Vitality + health bonuses)
- Armor of an item = its power × 1.5 for body, 0.7 for feet, 1 for head, arms and pants × 0.7 for light, 1 for medium, 1.3 for heavy. Each upgrade adds 2.
- Damage reduction = Armor ÷ (Armor + 20 + 4 × level), 60% at most. Armor bonuses are a percent of 20 + 4 × level. So the same armor does less at a higher level, and each point does a bit less than the one before.
- Resistance = R ÷ (R + 10 + 2 × level), 60% at most, where R is the power and upgrades of the accessory and the wings or cape. It covers magic, fire and breath.
- Evasion points = Agility + dodge bonuses + armor weight. Chance to dodge a boss = 5% + 100 × points ÷ (100 + points), from 2% to 90%. Other monsters miss 10% more often.
- Block only comes from a class, skill or other bonus, 60% at most. A blocked hit does 60% less.

**Movement and weight**

- Movement speed = 100% + Agility + speed bonuses + armor weight, 30% at least. Normal floors take that much less time. It does nothing against a boss.
- Light: +1 evasion point and +2% movement for each piece, and twice that for body and feet. Heavy: the same with a minus. Medium: nothing.

## Guard rails

- Steps, tasks and idle XP all have a daily limit.
- Custom tasks give XP only, up to 100 a day together.
- Sports give up to 60 XP a day together, which also turns into strikes and essence. On a rest day they give the hero nothing.
- On high-pain or warning-sign days, exercise and steps give the hero nothing. A check-in gives rest rewards instead.
- An undone task never pays twice, also for relics and run charge.
- Relics and run charge are bonus only. A missed day, pain or bad sleep takes nothing away. No relic heals or shields yet.
- Pulls can't be bought, never expire and never give power.

## Art

Sprites are text in `HeroArt.swift` and `EnemyArt.swift`, all original. The hero is drawn in layers with shared anchor points, so a new item is one new sprite and works in every pose. To see everything as one sheet, run the `drawSheet` test with `ART_SHEET` set to a file path.

## Later

- **Known flaw:** the glow of a legendary or better sword is cut off at the tip when it is raised or swung, because the hero picture (48 by 36) ends there.
- Multiplayer needs a server and accounts.
