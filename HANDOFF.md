# Handoff: what works now and what's next

Updated 2027-01-02, 10:30 AM Manila. Check open pull requests for anything newer.

## Works now (main, `f2e994a`)
- **Today:** tiny daily tasks, reminders, custom tasks, sports, check-in, weight log.
- **Journey and Progress:** four stages, XP, ranks, streaks, badges, charts.
- **Hero:** five classes, idle fights, weekly runs, monsters and dragons, skills, crits, capes, wings, glow, steps, level 100 tower.
- **Wardrobe:** pulls for outfit colors, hair, pets and titles.
- **Sounds:** tasks, reminders, fights and loot.

**On the iPhone:** the same, `f2e994a`.

## Being tested
- **PR 10:** builds, inventory, loot chests, item icons and 14 life skills. All of it was tried in the simulator. The pull request says what is left to check.
- **Smaller fight numbers (built on PR 10):** damage, healing and damage taken show at a seventh of before, so a plain hit is about the hero's power. Fights take as long as before.

## Next
1. The owner decides on merging PR 10, then main goes on the iPhone.
2. The owner plays and picks the next task.

## For the next build
- Nothing yet. Add notes from playing here.

## Known problems
- The glow on a raised epic or legendary sword is cut off at the tip.
- Armor hides new hair in fights.
- iOS logs an audio warning at each sound, because sounds start on the main thread. Fix it only if fights stutter on the iPhone.

## Waiting on the owner
- Merging is paused. Resume it?
- Should tested updates merge and install by themselves?
