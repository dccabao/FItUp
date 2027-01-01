# F.IT UP

Eff it. Get fit. A SwiftUI habit game for iPhone: daily quests, reminders, XP, streaks and four stages.

- `FitUp.xcodeproj`: the iPhone app, iOS 18 or later. Open it in Xcode 16 or later, pick your team under Signing, and run.
- `FitUpCore`: game rules and reminder planning, no UI. Run `swift test` inside it.
- Player days roll over at 4 AM, and a streak forgives one missed day in any 7.
- Add your own tasks with a schedule, reminder, XP and optional timed steps. They earn XP but don't count toward clearing a day.
- Each day is a run: a finished quest offers 1 of 3 boosts, and a cleared day opens a chest with pulls for avatar items. Pulls are earned only, the odds are shown in the app, and items are cosmetic.
- Data stays on the phone.

General wellness habits only, not medical advice.
