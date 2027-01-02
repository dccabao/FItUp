# Enemies and bosses: the owner's design

**A proposal, except Act 1's story and boss, which are built (`docs/hero.md`). Build nothing else from it until the owner picks a part.** Shared by the owner on 2027-01-02. This is a condensed version of the whole message. Statuses are in `HANDOFF.md` under "Planned features", today's monsters are in `docs/hero.md`, and the fight rules it builds on are in `docs/combat-and-life-skills.md`. The owner gave no health, damage or odds, so none are filled in here.

**Goal:** enemies teach combat, challenge different builds, and feed gear and life skills. Each has a behavior you recognize, a counter you can read and a useful reward. Fights run by themselves. The player prepares with build, gear, skills, consumables and task perks, and never has to keep tapping to survive.

## Decided by the owner on 2027-01-02

This settles the design. It is not a go-ahead to build.

- **Areas stay.** Today's four areas are places. The five acts are story chapters on top of them, and don't replace them.
- **Acts 1 to 4** each focus on one of today's areas. **Act 5** takes place in the tower. An act may use two areas, or reuse a place with a changed story state.
- **Act names stay, and each story fits its place:**
  1. The First Steps: the edge of the Overgrown Forest.
  2. The Overgrown Road: a road down into the Quiet Crypt, split open by roots.
  3. The Sunken Archive: a ruin under the ice of the Frozen North.
  4. The Broken Sky: ash storms and broken rocks that float over Ember Peak.
  5. The Tower Beyond: a short story tower.
- **Way into Act 5:** beating the Act 4 boss opens the story tower. The endless tower still opens at level 100.
- **Final boss:** The Unfinished King, as the one new enemy. The four dragons guard the way up to him.
- **All 17 monsters stay.** Sort them by what they do in a fight, then place them where that fits the story.
- **Reuse and reframe first.** A new enemy comes only to cover a missing role or story beat, never to fill a slot. So the enemies under "Act 1" to "Act 5" below are ideas for moves, tells, counters and drops, not a list to build.

## Today's 17 monsters in the five acts

A first proposal by Claude, for the owner to change. The Unfinished King comes on top of these as the final boss of Act 5. The name, area, attack and packs come from `Monsters.swift`. Role, act and signature move are proposals. **Keep** means that today's behavior already fits. **Rework** means the same name and art with a new move. The moves reuse ideas from the owner's enemies, named in brackets.

| # | Monster | Kind | Area today | What it does today | Role | Act | Keep or rework | Signature move |
|---|---|---|---|---|---|---|---|---|
| 1 | Couch Slime | Ordinary | Forest | Hops, sometimes in packs of 3 or 5 | Swarm | 1 | Keep | Comes as a pack (Thornlings) |
| 2 | Spore Cap | Ordinary | Forest | Hops | Trickster | 1 | Rework | A spore cloud that applies Slow (Lantern Moth) |
| 3 | Slouch Golem | Boss | Forest | Lunges | Bruiser | 1 | Rework | "Winding Up", then a heavy strike (Brambleback, The Milemarker) |
| 4 | Night Flutter | Ordinary | Forest, Crypt | Flies and swoops, sometimes in packs | Skirmisher | 2 | Rework | Hard to hit in the air, open after a dive (Galehook) |
| 5 | Rattlebones | Ordinary | Crypt, Ember Peak | Lunges, sometimes in packs | Guard | 2 | Rework | "Brace", then it shields an ally (Archive Sentry) |
| 6 | Pale Whisper | Ordinary | Crypt | Flies and swoops | Support | 2 | Rework | Mends or strengthens allies until interrupted (Rune Scribe) |
| 7 | Bone King | Boss | Crypt | Lunges | Guard | 2 | Rework | Calls two Rattlebones, one to protect and one to attack (The Drowned Index) |
| 8 | Frostbound | Ordinary | Frozen North | Lunges, and gets up again in the middle of the fight | Bruiser | 3 | Keep | Gets up once more |
| 9 | Rime Wolf | Ordinary | Frozen North | Lunges, sometimes in packs | Skirmisher | 3 | Rework | Stronger while the pack is together (Packbound) |
| 10 | Snow Brute | Boss | Frozen North | Lunges | Bruiser | 3 | Rework | Charges in a line, and is open after a miss or block (Cloud Ram) |
| 11 | Cinder Imp | Ordinary | Ember Peak | Throws, sometimes in packs | Trickster | 4 | Rework | Thrown embers that apply Burn |
| 12 | Coal Crawler | Ordinary | Ember Peak | Breathes fire | Bruiser | 4 | Rework | "Gathering Charge", then a big breath (Stormglass) |
| 13 | Magma Crab | Boss | Ember Peak | Lunges | Guard | 4 | Rework | A short armor stance, then a weak point (Barkmaw, The Drowned Index) |
| 14 | Moss Dragon | Dragon, boss | Forest | Breath attack | Trickster | 5 | Rework | An announced poison field (Mother of Thorns) |
| 15 | Grave Dragon | Dragon, boss | Crypt | Breath attack | Support | 5 | Rework | Rings in a stronger attack after a countdown (Bellkeeper) |
| 16 | Frost Dragon | Dragon, boss | Frozen North | Breath attack | Trickster | 5 | Rework | A breath that applies Slow (Stormglass) |
| 17 | Ember Dragon | Dragon, boss | Ember Peak | Breath attack | Bruiser | 5 | Rework | A long charge, then a hit that applies Expose (Oathbreaker) |

- **Split:** 3, 4, 3, 3 and 4, one monster off the owner's target of 3, 3, 3, 4 and 4. This way Acts 1 to 4 each end with their area's boss, and the dragons fill the tower. Moving one monster from Act 2 to Act 4 would hit the target. Rattlebones fits, because it already appears in Ember Peak.
- **Runs don't change.** In the weekly run, the expedition and the tower, every monster and dragon keeps its place of today. Acts only decide who the story is about.
- **Roles covered:** Swarm, Trickster, Bruiser, Skirmisher, Guard and Support. **Missing:** elites. The elite modifiers below can turn any of these into one, without new art.
- **Act 1 as built (2027-01-02):** the Milemarker is the Slouch Golem with a mile sign in its back, in a story fight of its own. The golem of the runs keeps its old moves. Tools don't exist yet, so the "life skill tool part" is a handle with +10% gathering.
- **Poison** isn't in the five shared status effects, so the Moss Dragon needs point 1 below.

## To settle with the owner first

1. **More effects than the five shared ones.** Poison, Root, Drenched, a staggered hero, cleansing and disrupted resources are in the enemies below but not in that list (Burn, Slow, Expose, Guarded, Marked).
2. **Parked parts.** Enemy roles, boss phases and the five status effects are parked, and this design needs them.
3. **New fight rules come first.** The hero has no health today, fights run on averages, and nothing has a turn, tell, interrupt or target. See conflicts 2 and 7 in `docs/combat-and-life-skills.md`.
4. **Tasks are never needed to beat an enemy.** Today a boss that is too strong waits for strikes from real tasks, a higher level or better gear. That gate has to change or get another way through. See conflict 4 there.
5. **Two counters or one?** Today each monster is weak to one class, which makes the fight 25% shorter. Keep that next to the new counters?
6. **Names and details that clash.** Rifted is an elite modifier and a replay variant. Guarded is a posture and a status effect. Guard is a role and a resource. The loot example gives bark plates to the Brambleback, but its own entry drops tough hide and wood scraps, and bark plates come from the Barkmaw.

## Rules for every enemy

**Each definition has:** role and act, health, damage, armor, evasion, accuracy, resistances, speed, basic attack, special action, triggers and cooldowns, tell (text or icon), status effects and stacking, counters for several builds, XP, loot table, Compendium entry, and any special reward or unlock.

Enemies follow the shared rules for hits, evasion, block, armor, shields, crits and effects. If an attack bypasses block, resists crits or can't be interrupted, its tell or description says so.

| Role | What it does | What it rewards |
|---|---|---|
| Bruiser | Slow, heavy hits | Block or dodge |
| Skirmisher | Fast, low health | Evasion, accuracy, quick damage |
| Support | Buffs allies | Picking targets, interrupts |
| Guard | Protects another enemy | Focused damage, stagger, area attacks |
| Trickster | An effect, or disrupts a resource | Resistance, cleanse |
| Swarm | Several fragile enemies | Area damage, sustain |
| Elite | A normal role, one visible modifier, better loot | |
| Boss | Phases, tells, a memorable reward | |

Roles can mix, but each enemy has one main identity. No fight stacks several counters without a fair answer.

**The five acts below are the owner's first version.** Since the decision above they are ideas for moves and rewards, and today's monsters come first.

## Act 1: The First Steps

A road frontier where strange rifts change familiar creatures. Teaches the core rules one at a time.

| Enemy | Role | Behavior and tell | Counters | Drops |
|---|---|---|---|---|
| Roadside Nibbler | Skirmisher | Quick bite, low health. Sometimes Feint, a short tell before a faster follow-up. | Evasion, block, burst | Common hides, basic food |
| Brambleback | Bruiser | Slow shoulder strike, "Winding Up". High health, modest armor. | Block, dodge, stagger before the strike | Tough hide, wood scraps for early armor |
| Lantern Moth | Trickster | Low damage. A dust cloud applies Slow. | Resistance, cleanse, beat it before the cloud | Glowdust for early focus items and dyes |
| Hedgeward | Guard | Thorn shield on the weakest enemy, for a few turns or until interrupted | Target it, stagger, area damage | Thorn fiber, small chance of a shield part |
| **Elite:** Rift-Touched Brambleback | Bruiser | Brambleback, plus an announced Rift Pulse that gives a small shield for a moment | Break the shield or wait | Guaranteed uncommon material, chance of a named early item |

**Boss: The Milemarker.** A walking stone sign moved by the rift. It blocks the road and tests whether the player reads tells.
1. Planted: slow hammer strikes with clear windups.
2. Crossroads: two signposts. One buffs the boss, one shields it.
3. Open Road: more strikes, less defense.

Counters: block or dodge heavy hits, interrupt the Support post, area damage or focus. Reward, pick one: a weapon, a guard item or a life skill tool part.

## Act 2: The Overgrown Road

A living forest. Brings poison, swarms, and enemies that reward cleanse or resistance.

| Enemy | Role | Behavior and tell | Counters | Drops |
|---|---|---|---|---|
| Sapspitter | Ranged Trickster | "Drawing Sap", then Expose or mild damage over time | Evade, block, resistance, cleanse, interrupt | Resin, alchemy ingredients |
| Rootsnare | Guard | Roots the hero briefly (slower actions) and protects a ranged ally meanwhile | Stagger, resistance, a skill that clears control | Root fiber for armor and tool handles |
| Barkmaw | Bruiser | Slow bite, then a short bark-plated stance that changes its icon | Wait, focus damage, stagger | Bark plates for defensive gear |
| Thornlings | Swarm | Three or more. A small bonus while several are left. | Area attacks, chain skills, sustain | Small bundles of herbs and thorns |
| **Elite:** Hollow Treant | Bruiser and Guard | Barkmaw armor and Rootsnare control in a shown cycle, never both at once | | A rare wood, one guaranteed crafting part |

**Boss: Mother of Thorns.** A huge forest creature that guards an old trail shrine.
1. Seed: summons Thornlings.
2. Bloom: an announced field attack with poison.
3. Wither: loses armor, strikes faster.

Counters: area damage, resistance or dodge for poison, burst during Wither. Reward, pick one: a gathering-yield tool upgrade, a poison-resist item or a nature skill relic.

## Act 3: The Sunken Archive

A flooded ruin where constructs defend knowledge. Brings armor, traps and picking targets.

| Enemy | Role | Behavior and tell | Counters | Drops |
|---|---|---|---|---|
| Archive Sentry | Guard | Protects the ally with the most damage. "Brace" before a heavy block stance. | Stagger, a skill that bypasses it, attack it first | Metal fragments, old mechanisms |
| Ink Wisp | Trickster | Applies Marked to the hero. Floats away from direct attacks, moderate evasion. | Cleanse, accuracy, area skill | Ink essence for scrolls and dyes |
| Floodbound | Bruiser | Slow hits fill a Drenched meter. When full, skills slow down briefly. | Block, evade, interrupt the buildup | Waterlogged alloy, salvage |
| Rune Scribe | Support | Repairs or buffs constructs unless interrupted. Low health, modest evasion. | Attack it first, ranged skill, stagger before the cast ends | Rune scraps for skill upgrades and recipes |
| **Elite:** Archive Custodian | Changes | Rotates between Guard, Support and a short area attack. An icon shows the next mode. | | A rare mechanism, chance of a defensive accessory |

**Boss: The Drowned Index.** A guardian of shelves, chains and floating stone tablets.
1. Catalog: two Sentries. One protects, one attacks.
2. Flood Record: an announced wave that can be blocked or evaded.
3. Redacted: one of the boss's abilities is off for a while, and a weak point opens.

Counters: remove the Sentries, answer the wave, hit the weak point. Reward, pick one: a skill-book part, a focus item, or a recipe that turns archive materials into advanced gear.

## Act 4: The Broken Sky

Floating ruins and unstable weather. Brings flyers, hazards, and enemies that change speed and accuracy.

| Enemy | Role | Behavior and tell | Counters | Drops |
|---|---|---|---|---|
| Galehook | Skirmisher | Fast dive. More evasion in the air, easier to hit for a moment after landing. | Accuracy, area attacks, wait for the landing | Feathered scales, air-silk |
| Stormglass | Ranged Trickster | "Gathering Charge", then lightning. A hit can apply Slow. | Block with resistance, dodge, interrupt | Charged crystal for tools and focus gear |
| Cloud Ram | Bruiser | Charges in a straight line and can stagger the hero. Vulnerable after a miss or block. | Block or dodge, then strike | Horn, hide, a heavy armor material |
| Kite Warden | Support | Gives flyers nearby accuracy or speed, and moves between actions | Ranged focus, area damage, interrupt | Sailcloth, wind-touched fiber |
| **Elite:** Tempest Harrier | Skirmisher and Trickster | Galehook's evasion with Stormglass's charge. Always lands after the charged dive, and the opening shows clearly. | | Rare air-silk, guaranteed charged crystal |

**Boss: The Skybound Colossus.** A giant broken guardian driven by a storm engine.
1. Updraft: summons Kite Wardens and attacks from the air.
2. Lightning Rod: a major attack with a clear tell. Block, dodge or interrupt.
3. Grounded: the engine breaks. No more evasion, but hard melee hits.

Counters: beat the Support, answer the charge, deal damage while it is grounded. Reward, pick one: an agility item, a storm recipe or an upgrade for a favorite combat skill.

## Act 5: The Tower Beyond

Tests learned skills by combining known roles. One new mechanic at most. It gets harder through combinations and timing.

| Enemy | Role | Behavior and tell | Counters | Drops |
|---|---|---|---|---|
| Oathbreaker | Bruiser | A long "Oath Strike" charge. Heavy hits apply Expose. | Dodge, a strong block, interrupt | Tower alloy, oath-marked material |
| Mirror Shade | Trickster | Copies the hero's last skill, weaker. Never passives, healing items or boss-only abilities. | Vary the skills, use the copy's cooldown | Mirror shard for advanced accessories |
| Bellkeeper | Support | A bell strengthens enemies after a visible countdown. It can be interrupted or destroyed. | Target the Bellkeeper or the bell in time | Resonant metal, skill-tuning parts |
| Crown Guard | Guard | Takes hits aimed at the boss or elite. Its shield drops after a block, a stagger or a short time. | Stagger, area damage, use the gap | Crown plate, defensive gear materials |
| **Elite:** Twin Echoes | Guard and Trickster | Two enemies share one health pool. Beating or disabling one changes the other. | Damage and control, or focus one early | A choice of rare material, chance of a named accessory |

**Final boss: The Unfinished King.** A guardian that tries to force the world into one unchanging pattern.
1. Decree: predictable heavy attacks, the last check of tell and answer.
2. Edict: one support enemy and one guard. Their actions show and can be interrupted.
3. Unraveling: loses armor, gains speed and repeats a shorter attack cycle.
4. Final window: after a major attack is missed or blocked, the boss is exposed for a moment.

Counters: answer the tell, disable the support, handle the guard, use the window. Reward, pick one: a legendary item with a clear build use, a life skill mastery reward, or a look and title package.

## Elites and replay

**Elite modifiers,** one for each elite at first. Later, never several that punish the same build.
- Armored: extra armor, weak to stagger or focus damage.
- Frenzied: faster below half health.
- Siphoning: heals a little on a hit.
- Rifted: a short shield on a visible timer.
- Packbound: stronger while an ally is left.
- Quickened: shorter cooldowns, less health.

**Variants,** optional, after the base acts are understood.
- Veteran: one extra trait, shown before entry.
- Rifted: changed behavior and better materials.
- Challenge boss: a changed attack cycle and a reward choice.
- Daily or weekly enemy: an optional fight with a rotating modifier.
- Named rematches: the same boss with one new pattern.

Modifiers combine known rules and never hide bigger stats. The modifier and the reward always show before the fight.

## Loot and life skills

- Common enemies give materials for ordinary recipes. Each act brings its own material family. Elites give rare parts or a focused gear drop. Bosses offer a choice.
- Drops combine with life skill materials and never replace life skills. No drop without a use, and no must-have upgrade behind a rare drop.
- Rare drops can unlock a recipe, look, title or Sanctuary decoration.
- Example: an enemy drops bark plates, logging and refining make the frame, crafting makes a defensive item, and it helps against Act 2's bruisers.
- **Kept for each enemy:** XP, common materials and amounts, rare drops and odds, a first-discovery reward if any, recipe links, the Compendium completion reward, and whether it appears in a run, a story act or a challenge.

## How fights read

- A tell leaves time to understand the attack, in the log or the animation. The fight view shows the enemy's next action.
- Equipped defensive skills fire by themselves when their conditions are met.
- **Posture,** optional, set before the fight. Balanced: ordinary skill use. Guarded: prefers block, healing and interrupts. Aggressive: prefers damage and stagger.
- A quick fight sums up repeated attacks in the log.
- Every counter can be solved with what the player has unlocked.
- A loss gives one short explanation and a few possible preparations.

## Compendium

Each discovered enemy shows its name, art or silhouette, act, role, known attacks and tells, known materials and recipe links, times beaten, elite or boss status, and a small discovery or mastery reward. Drops not found yet show as hints.

## Before adding an enemy

1. What role does it teach or test?
2. What is its signature move?
3. What does its tell look or read like?
4. What are at least two fair counters?
5. What happens without a special counter?
6. Does its loot lead to a useful recipe, build or collection?
7. Is it a new decision, or only new stats?
8. Does the fight summary make the result clear?

## The owner's suggested order

1. Check the 17 monsters and map them to roles and acts.
2. Keep those that already fit. Rename or redesign only after checking art, references and progress.
3. Build one example of each core role.
4. Add tells and the full log.
5. Build the Act 1 boss as the first complete boss.
6. Add the Act 2 status and swarm enemies.
7. Add later acts from known roles, with a new mechanic only when needed.
8. Add elites, challenge variants, the Compendium and rare rewards once ordinary fights read well.

## Guardrails

- This proposes design and doesn't approve code changes.
- Names, looks, lore and behavior are original.
- Reuse current systems and keep local progress.
- Behavior over big health and damage numbers.
- No drops without a use.
- No health task is ever needed to beat an enemy.
