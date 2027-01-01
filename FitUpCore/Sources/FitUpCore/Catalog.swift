public enum Catalog {
    public static let breaksID = "breaks"
    public static let checkInID = "check-in"
    public static let weighInID = "weigh-in"
    public static let deskSetupID = "desk-setup"
    public static let waterID = "water"
    public static let sleepID = "sleep"
    public static let windDownID = "wind-down"

    public static let stages: [Stage] = [
        Stage(id: 1, title: "Fix the base", goal: "Calm down neck, shoulder and back pain.", symbol: "figure.mind.and.body", daysToClear: 7),
        Stage(id: 2, title: "Build strength", goal: "Three short full-body sessions a week.", symbol: "dumbbell.fill", daysToClear: 14),
        Stage(id: 3, title: "Recharge", goal: "Better sleep and steadier energy.", symbol: "moon.zzz.fill", daysToClear: 14),
        Stage(id: 4, title: "Cut and condition", goal: "Lose fat slowly and move more.", symbol: "flame.fill", daysToClear: nil),
    ]

    public static let quests: [Quest] = [
        // The daily core: tiny on purpose. Reaching each `minimum` clears the day, the rest is bonus.
        Quest(id: waterID, title: "Drink water", detail: "8 glasses of about 250 ml through the day.", symbol: "drop.fill", kind: .habit, stage: 1, xp: 5, target: 8, minimum: 3),
        Quest(id: "chin-tucks", title: "Chin tucks", detail: "5 reps. Under a minute.", symbol: "figure.cooldown", kind: .routine([
            ExerciseStep("Chin tucks", dose: "5 reps, hold 5 seconds", cue: "Slide your head straight back. Do not tilt it up or down.", seconds: 40),
        ]), stage: 1, xp: 15, minimum: 1, reminder: TimeOfDay(11)),
        Quest(id: breaksID, title: "Movement breaks", detail: "Stand and walk for 2 minutes. Between matches is perfect.", symbol: "figure.walk", kind: .breaks, stage: 1, xp: 5, target: 6, minimum: 1),

        // Bonus from day one
        Quest(id: sleepID, title: "Sleep 8 hours", detail: "Tick it after you wake up.", symbol: "bed.double.fill", kind: .habit, stage: 1, xp: 30),

        // Stage 1 bonus. The longer routines open after a few cleared days.
        Quest(id: deskSetupID, title: "Set up your base", detail: "One-time quest. Fix the desk once and your neck gets help all day.", symbol: "desktopcomputer", kind: .routine([
            ExerciseStep("Raise your chair", dose: "2-4 cm", cue: "Hips slightly above knees, feet flat on the floor.", seconds: 60),
            ExerciseStep("Raise your monitor", dose: "Top third at eye level", cue: "Use books or a box if you have no stand.", seconds: 120),
            ExerciseStep("Pull in keyboard and mouse", dose: "Elbows by your sides", cue: "Shoulders stay relaxed, no reaching.", seconds: 60),
        ]), stage: 1, xp: 100, oneTime: true),
        Quest(id: checkInID, title: "Body check-in", detail: "Rate your neck, shoulders and back.", symbol: "heart.text.square.fill", kind: .checkIn, stage: 1, xp: 10, reminder: TimeOfDay(10)),
        Quest(id: "neck-reset", title: "Neck and shoulder reset", detail: "About 4 minutes.", symbol: "figure.flexibility", kind: .routine([
            ExerciseStep("Chin tucks", dose: "10 reps, hold 5 seconds", cue: "Slide your head straight back. Do not tilt it up or down.", seconds: 70),
            ExerciseStep("Shoulder blade squeezes", dose: "10 reps, hold 5 seconds", cue: "Pull the blades back and down. Keep your neck relaxed.", seconds: 70),
            ExerciseStep("Doorway chest stretch", dose: "30 seconds, twice", cue: "Forearms on the frame and lean in gently.", seconds: 70),
        ]), stage: 1, xp: 40, opensAfter: 3, reminder: TimeOfDay(15)),
        Quest(id: "back-core", title: "Back and core", detail: "About 4 minutes.", symbol: "figure.core.training", kind: .routine([
            ExerciseStep("Cat-cow", dose: "10 slow reps", cue: "Move with your breath and stay in a comfortable range.", seconds: 60),
            ExerciseStep("Dead bugs, set 1", dose: "6 per side", cue: "Keep your lower back gently pressed down.", seconds: 60),
            ExerciseStep("Rest", dose: "30 seconds", cue: "Breathe slowly.", seconds: 30),
            ExerciseStep("Dead bugs, set 2", dose: "6 per side", cue: "Slow beats fast.", seconds: 60),
        ]), stage: 1, xp: 40, opensAfter: 5, reminder: TimeOfDay(20)),

        // Stage 2
        Quest(id: "strength", title: "Full-body strength", detail: "2 sets each. Stop about 3 reps before failure.", symbol: "dumbbell.fill", kind: .routine([
            ExerciseStep("Incline push-ups", dose: "2 sets of 8-12", cue: "Hands on a sturdy desk or counter, body in one line.", seconds: 180),
            ExerciseStep("Chest-supported rows", dose: "2 sets of 8-12", cue: "Chest stays on the bench. Pull your elbows back.", seconds: 180),
            ExerciseStep("Light shoulder press", dose: "2 sets of 8-12", cue: "Ribs down. Skip it if your neck complains.", seconds: 180),
            ExerciseStep("Dead bugs", dose: "2 sets of 8 per side", cue: "Keep your lower back gently pressed down.", seconds: 150),
        ]), stage: 2, xp: 80, weekdays: [2, 4, 6], reminder: TimeOfDay(17)),

        // Stage 3
        Quest(id: "caffeine", title: "Caffeine before 2 PM", detail: "Last energy drink or coffee before 2 PM.", symbol: "cup.and.saucer.fill", kind: .habit, stage: 3, xp: 20, reminder: TimeOfDay(13, 30)),
        Quest(id: windDownID, title: "Wind down", detail: "Last match done, lights low, same bedtime as yesterday.", symbol: "moon.stars.fill", kind: .habit, stage: 3, xp: 30),

        // Stage 4
        Quest(id: "walk", title: "20-minute walk", detail: "Easy pace. Split it in two if your feet hurt.", symbol: "figure.walk.motion", kind: .habit, stage: 4, xp: 40, reminder: TimeOfDay(18)),
        Quest(id: "protein", title: "Protein at every meal", detail: "Eggs, chicken, fish, tofu or milk. No crash dieting.", symbol: "fork.knife", kind: .habit, stage: 4, xp: 20, reminder: TimeOfDay(12)),
        Quest(id: weighInID, title: "Weekly weigh-in", detail: "Same time, before eating. The trend matters, not one number.", symbol: "scalemass.fill", kind: .weighIn, stage: 4, xp: 20, weekdays: [1], reminder: TimeOfDay(9)),
    ]

    public static func quest(_ id: String) -> Quest? { quests.first { $0.id == id } }
    public static func stage(_ id: Int) -> Stage { stages[min(max(id, 1), stages.count) - 1] }
}
