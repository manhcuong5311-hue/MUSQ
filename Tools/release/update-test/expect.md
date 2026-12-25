# After 1.7 (seeded) → 1.8: what must be there

Seed: `Seed17.swift` in this folder; its head says where to call it and how to launch.
Before installing 1.8, copy `Library/Caches/seed17-summary.txt` out of the app's container: it has 1.7's own counts and what 1.7 says each day from -13 to +14 is. Where a number below says "summary", compare with it. Same day for both launches. Apple Health not connected.

## Files
1. `Application Support/Workouts/` and `Daily/`: no `*.corrupt-*` file after 1.8's first launch.
2. `Daily/meal-photos/`: 1 jpg. `Daily/saved-meal-photos/`: 1 jpg. Same names as before.

## No onboarding
3. 1.8 opens on Today. Profile: Alex, male, 178 cm (5′ 10″), 172 lb, goal build muscle, target 180 lb, born 1994, on my feet a lot, 4 days a week, 18 % body fat.
4. Weights in lb, rest timer 1:30. Chest Press Machine keeps its own rest of 2:00, Lat Pulldown its Off.

## Training
5. 28 sessions: 27 completed, today's open. The day 5 days ago has none. One week (the one 28 days ago) is empty and paused.
6. Today: the same groups and exercises as the summary, exactly half the sets ticked (rounded down), not completed. Start / Continue opens on the first exercise with sets left, not on the first of the list.
7. All sets done and total volume in lb: as in the summary.
8. Split Custom, 3 days in this order: "Chest & arms day", Pull, Legs. In English the renamed one reads as typed. Training weekdays: today's, and those of +2, +3 and +5 days.
9. 5 saved exercises: Back Squat, Barbell Hip Thrust, Dumbbell Lateral Raise, Lat Pulldown, Plank.
10. 2 chest presets. Preset 1: Barbell Bench Press 5 × 5–8 and Cable Fly 3 × 12–15. Preset 2: the first two of Basic.

## Dates set by hand, then saved as Weekly (the one to look at)
11. 1.7 ignored them: +1 rest, +2 training, +9 training (summary).
12. 1.8 as the code stands reads them: +1 "Old legs" (quads, hamstrings, glutes), +2 rest, +9 rest, on Train's strip and on Today.
13. Streak in 1.7: 4 days (day 5 ago missed its workout). In 1.8 as the code stands: day 5 ago is whole, day 6 ago is orange for a missed workout, streak 5.
14. If the old dates are dropped on update instead, 12 and 13 must read as 1.7 did.

## Food, water, body
15. 29 meals: 3 on each of the last 9 days, 1 snack two days ago, 1 breakfast today. Today 520 kcal, yesterday 1,850 kcal, two days ago 2,030 kcal.
16. Today's breakfast "Banana pancakes" shows its picture (orange, letter B) and its two foods.
17. My meals, 2: "Chicken rice" 650 kcal without a photo, "Sunday pho" 477 kcal with one (green, letter P). 9 lunches count as logged from Chicken rice.
18. Water today 1,300 of 2,400 ml (the member's own target), 74 entries in 21 days. 3 bottles: Glass 250, Bottle 500, "Gym flask" 650 ml; Gym flask is the default.
19. 19 weigh-ins, the latest yesterday, 171.9 lb.
20. 14 nights: last night 7 h 00, the three before 7 h 20, 7 h 40, 8 h 00. 15 estimates, 4 eating check-ins (11 to 14 days ago).
21. 2 walks by hand: 3,500 steps yesterday, 6,000 four days ago.
22. Calories and protein of the plan: as in the summary.

## Settings
23. Steps goal 9,500; sleep goal 7 h 30.
24. Reminders on (unless SEED17_QUIET=1): water 9 to 21 every 3 h, weigh-in 6:45, check-in 21:00, bedtime 22:30.
25. Nudges on, "Records and streaks" off, the others on.
26. Equipment: Small gym, missing ones hidden; the first-open equipment sheet does not come back.
27. Foundations: 4 lessons done (mo_dau, squat, gong_bung, hip_hinge), next is hip_hinge_cong_lung.
28. Model colour Light, exercise chart Bars, key tips off, Lock Screen style Glass. Balance: volume Maintain, eating scored, calories shown.
29. The goal, Apple Health, reminder and Foundations cards the member closed stay closed on Today.

## New in 1.8, right for this member
30. Today: calories, water and steps on top; the line has sleep, weigh-in, breakfast, lunch, workout, dinner.
31. No trace of the old Progress section, Train card colours or "Balance on Today" choices, and no error from them.

Known limits of the seed: a finished workout's "completed at" is the moment of seeding, as when a member finishes an old day late; no goal photo, coach chat, account or purchase is seeded (they need the server).
