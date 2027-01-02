# Assets: where art and sounds come from

Everything is original and made in code. Nothing is downloaded, so there is nothing to license.

| What | Where | Made by |
|---|---|---|
| Hero, gear, hair, outfits | `FitUpCore/Sources/FitUpCore/HeroArt.swift` | Sprites written as text |
| Monsters, bosses, dragons | `EnemyArt.swift`, `MonsterSprites.swift` (same folder) | Sprites written as text |
| Materials, meals, potions, gems | `GoodsArt.swift` (same folder) | Sprites written as text |
| Pets | `PetArt.swift` (same folder) | Sprites written as text |
| The Milemarker's sign and signposts | `drawSigns` in `FitUp/PixelArtView.swift` | Drawn in code |
| Skill effects | `FitUp/SkillArt.swift` | Drawn in code |
| All sounds | `FitUp/Sounds/*.wav` | `python3 scripts/make_sounds.py` |
| App icon | `FitUp/Assets.xcassets/AppIcon.appiconset/icon.png` | Made for this app by Claude |
| Small interface icons | SF Symbols | Apple, for use in apps on Apple devices |

## Rules
- Never copy art, sounds or names from Dota or other games.
- To change a sound, edit the script and run it again. Don't edit the wav files.
- To see all hero art as one picture, run the `drawSheet` test with `ART_SHEET` set to a `.ppm` path.

## Files from outside
None yet. For each one, add the file, the link, the author, the license and the date.
