# Rules for every session

Read `HANDOFF.md` first. Read `DESIGN.md` before adding or changing a feature, `docs/hero.md` before hero work, and `ASSETS.md` before adding art or sounds.

## Each task
1. One task per session. A new feature gets a new session. Fixes stay in the session that built it.
2. If the request is vague, pick the likeliest exact meaning and say it in one line.
3. Write the code, test it, and open a pull request.
4. In the same pull request, update `HANDOFF.md`, plus `DESIGN.md`, `ASSETS.md` or `docs/hero.md` if they changed. Change only your own lines, because other sessions edit them too.
5. Say what to try on the iPhone in about 10 minutes of play. The owner sends notes back in one message.
6. The task closes when the owner says it's good.

The owner chooses what's next, judges feel, looks and sound, answers design questions and decides merges. A new rule from the owner goes in this file.

## Rules
- **Merging:** only when the owner says so, one pull request at a time. Never automatically.
- **Public repo:** no personal health details, team ids or keys in files, commits or pull requests.
- **Work on the owner's Mac** in `Documents/FItUp`. Another session may be using that checkout, so use a git worktree under `.build/`. No extra copies in Documents.
- **Install** with `scripts/install.sh` when the owner asks. Collect the finished changes first, then build once. Never delete the app from the iPhone, because that erases the progress.
- **Old saves must keep loading.** New saved fields need defaults.
- **Parked and undecided ideas** in `DESIGN.md` and `HANDOFF.md` stay unbuilt until the owner asks.
- **Save tokens:** short replies, direct steps, no subagents unless asked, and a cheaper model for small fixes where you can choose.

## Code
- `FitUpCore`: game rules and sprites, no UI. Test with `swift test` inside it.
- `FitUp`: SwiftUI screens, iOS 18 or later. No outside packages, no server.
- Screens need a simulator check. Passing core tests is not enough.
