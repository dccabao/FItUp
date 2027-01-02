# F.IT UP

Eff it. Get fit. A SwiftUI habit game for iPhone: daily quests, reminders, XP, streaks and four stages.

- `FitUp.xcodeproj`: the iPhone app, iOS 18 or later. Open it in Xcode 16 or later, pick your team under Signing, and run.
- `FitUpCore`: game rules and reminder planning, no UI. Run `swift test` inside it.
- `scripts/install.sh`: builds the app and puts it on your iPhone, over cable or Wi-Fi. Progress is kept.
- `scripts/make_sounds.py`: generates the app's sounds in `FitUp/Sounds`. They are original, made from sine waves.
- Player days roll over at 4 AM, and a streak forgives one missed day in any 7.
- Add your own tasks with a schedule, reminder, XP and optional timed steps. They earn XP but don't count toward clearing a day.
- Add sports too. Log minutes and effort for up to 60 XP a day.
- Pick one of five classes and your hero fights on its own. Real tasks and steps (up to 5,000 a day) make it stronger. See `docs/hero.md`.
- Data stays on the phone.
- Project notes: `DESIGN.md` (what it should be), `HANDOFF.md` (what works and what's next), `CLAUDE.md` (rules for Claude), `ASSETS.md` (art and sounds).

General wellness habits only, not medical advice.
