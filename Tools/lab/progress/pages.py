#!/usr/bin/env python3
"""pages.py <list>...: which Progress pages to shoot, one list per file, $LAB/progress/<list>.json; pictures go beside it.

  main      the front page, a new member's, every inner page, the Sleep page       iPhone 17 Pro (402 pt)
  states    the front page in 40-odd states: no goal, paused, no Apple Health, ...
  inner     the inner pages in the states that change them
  dark      the main pages at night
  ipad      landscape and portrait, new and old members, every inner page
  windows   other iPad sizes: mini, 13 inch, split view, narrow windows
  narrow    375 and 320 pt phones
  history   one exercise's and one workout's page
  years     156 weeks of training
  behind    the pages behind Today: quick log, Food, Balance (behind_dark, behind_375, behind_pad)
  score     "How your score works" in the states that change it, and its inner pages (score_dark, score_pad)
  edits     the small sheets behind the quick log: a night, a bottle, a logged meal, a saved meal
  big       the pages behind Today in large text (xxxl and ax3, 375 pt)
  words     the pages behind Today at 375 pt, for the other languages
  train     the Train tab: the day, a group's list, an exercise, the schedule, the sheets (train_dark, train_375, train_pad, train_big)
  player    the workout player: a set, a rest, the next exercise, a hold, the keys, the end; with the lifter and hidden
            (player_375, player_667, player_dark, player_pad, player_big, player_lb; player_stage waits for the lifter's own picture;
            player_more: 4 to 6 sets, one set and out; player_short: small windows of an iPad)
  lang      in one language, 375 pt: the main pages and the states with words of their own (shoot.sh <lang> lang)

A history is "12w", "w1" (first week), "new", "fri" (one workout, last Friday) or "3y", then "+changes": the harness's
`stores` lists them. shoot.sh writes the lists it needs, so this is run by hand only to look at one."""
import json, os, sys
LAB = os.environ.get("LAB") or sys.exit("LAB?")
PAGES = ["workouts", "strength", "muscles", "weight", "steps", "score", "allWorkouts", "allRecords"]


def shot(name, data="12w", section="home", w=402, h=874, tier="compact", dark=False, scale=2, opt=None):
    d = dict(file=name, data=data, section=section, w=w, h=h, tier=tier, dark=dark, scale=scale)
    return {**d, "opt": opt} if opt else d


def wide(name, data="12w", **o): return shot(name, data, **{**dict(w=1194, h=834, tier="wide"), **o})
def tall(name, data="12w", **o): return shot(name, data, **{**dict(w=834, h=1194, tier="regular"), **o})
def tag(k): return k.replace("12w+", "").replace("+", "_")


STATES = """w1 12w+wk0 12w+wk1 12w+goal3 12w+goal2 12w+goal6+wk0 12w+nogoal 12w+paused 12w+pausedlast 12w+irregular 12w+goalup
 12w+off8 12w+nohealth 12w+hempty 12w+nosleep 12w+nosteps 12w+nights2 12w+nights8 new+hand new+walk 12w+bw 12w+lb 12w+one 12w+noweigh
 12w+stale 12w+weekly 12w+holiday 12w+fast 12w+slow 12w+backup 12w+gain 12w+maintain 12w+reached 12w+weak 12w+full 12w+eatlow
 12w+sleepshort 12w+sixh 12w+steplow 12w+lost fri""".split()
INNER = {"new": PAGES, "w1": PAGES[:4] + ["score"], "12w+paused": ["workouts", "muscles", "score"], "12w+pausedlast": ["muscles", "score"],
         "12w+off8": ["workouts", "muscles"], "12w+irregular": ["workouts"], "12w+nogoal": ["workouts", "muscles"], "12w+goalup": ["workouts"],
         "12w+bw": ["workouts", "strength", "allRecords"], "12w+belt": ["strength"], "12w+lb": ["strength", "weight"], "12w+backup": ["weight"],
         "12w+reached": ["weight"], "12w+one": ["weight"], "12w+stale": ["weight"], "12w+gain": ["weight"], "12w+weekly": ["weight"],
         "12w+holiday": ["weight"], "12w+weak": ["muscles"], "12w+full": ["muscles"], "12w+steplow": ["steps"], "12w+hempty": ["steps"],
         "new+hand": ["steps"], "new+walk": ["steps"], "12w+eatlow": ["score"], "fri": ["workouts", "muscles", "weight"]}
SPEAKS = """12w+wk0 12w+nogoal 12w+paused 12w+hempty+eatlow 12w+nohealth+backup w1 12w+nights2+fast 12w+off8 12w+weak+steplow+slow 12w+irregular
 12w+goal2 12w+nights8+full+gain""".split()
bench, dip = "exercise.Barbell Bench Press", "exercise.Assisted Dip"
# The pages behind Today (2026-12-24): quick log, Food, Balance.
WORDS = {"vi": "một tô phở bò tái và hai quả trứng luộc"}.get(os.environ.get("WORDS", "vi"), "2 eggs and a bowl of rice")
BEHIND = [("water", "12w+water4", "quick.water", 1100, None), ("walk", "12w+walked", "quick.steps", 900, None), ("log_food", "12w+fed2+saved+offer", "quick.food", 1100, None),
          ("log_words", "12w+fed1", f"quick.food={WORDS}", 900, None), ("log_meal", "12w+fed1", f"quick.food={WORDS}", 1200, "meal"),
          ("food", "12w+fed2", "food", 1300, None), ("food_new", "new", "food", 1100, None), ("macro", "12w+fed2", "macro.protein", 620, None),
          ("balance", "12w+fed2", "balance", 2300, None), ("balance_new", "new", "balance", 1900, None), ("checkin", "12w", "checkin", 700, None)]
SCORES = [("score", "12w+fed2", "balance", 1700, None), ("score_ask", "12w+fed2", "balance.ask", 1000, None), ("score_ask_sleep", "12w+fed2", "balance.ask", 1000, "sleep"),
          ("score_details", "12w", "balance.details", 1900, None), ("score_paused", "12w+paused", "balance", 1500, None), ("score_pausedlast", "12w+pausedlast", "balance", 1500, None),
          ("score_w1", "w1", "balance", 1700, None), ("score_new", "new", "balance", 1700, None), ("score_nosleep", "12w+nosleep", "balance", 1700, None),
          ("score_nohealth", "12w+nohealth", "balance", 1700, None), ("score_eatlow", "12w+eatlow", "balance", 1700, None), ("score_short", "12w+sleepshort", "balance", 1700, None),
          ("score_full", "12w+full", "balance", 1700, None), ("score_weak", "12w+weak", "balance", 1700, None), ("checkin_sleep", "12w+nosleep", "checkin.sleep", 700, None)]
EDITS = [("edit_sleep", "12w+nosleep", "edit.sleep", 800, None), ("edit_bottle", "12w", "edit.bottle", 800, None), ("edit_bottle_new", "12w", "edit.bottle", 800, "new"),
         ("edit_meal", "12w+fed2", "edit.meal", 1000, None), ("edit_saved", "12w+fed2", "edit.saved", 1000, None)]
# The Train tab (2026-12-24).
TRAIN = [("train", "12w", "train", 1500, None), ("train_new", "new", "train", 1500, None), ("train_plan", "12w+plan", "train", 1500, None),
         ("train_going", "12w+going", "train", 1500, None), ("train_rest", "12w+going+resting", "train", 874, None), ("train_done", "12w+trained", "train", 1700, None),
         ("train_off", "12w+restday", "train", 1500, None), ("train_sched", "12w+sched", "train", 1500, None), ("train_sched_going", "12w+sched+going", "train", 1500, None), ("train_past", "12w", "train", 1500, "day-1"), ("train_ahead", "12w", "train", 1500, "day1"),
         ("preset", "12w", "preset.quads", 1200, None), ("preset_new", "new", "preset.chest", 1100, None), ("preset_going", "12w+going", "preset.quads", 1500, "line"),
         ("preset_plan", "12w+plan+mypreset", "preset.quads", 1400, "bars"), ("preset_abs", "12w+plan", "preset.abs", 1500, "compact"),
         ("preset_past", "12w", "preset.quads", 1300, "day-2"), ("preset_order", "12w+plan", "preset.quads", 874, "reorder"), ("detail", "12w+going", "detail", 1500, None),
         ("schedule", "12w", "schedule", 1300, None), ("schedule_date", "12w", "schedule", 1100, "date"), ("schedule_custom", "12w", "schedule", 1900, "custom"),
         ("recovery_back", "12w", "recovery.back", 640, None), ("recovery_quads", "12w", "recovery.quads", 560, None), ("picker", "12w", "picker.quads", 1000, None),
         ("target", "12w", "target.quads", 440, None), ("target_time", "12w", "target.abs", 440, None)]
# What changed with the small faults of 2026-12-24: a group done, one ended early, a workout finished with groups left, a sore knee.
TRAIN_MORE = [("preset_done", "12w+plan+group1", "preset.quads", 1300, None), ("preset_early", "12w+plan+group1+early", "preset.quads", 1300, None),
              ("train_group1", "12w+plan+group1", "train", 1500, None), ("train_left", "12w+plan+group1+left", "train", 1900, None),
              ("picker_knee", "12w+knee", "picker.quads", 4200, None), ("preset_knee", "12w+knee+plan", "preset.quads", 1200, None)]
# The workout player (2026-12-24): what LabTrain.player does first, in words. Without "hide", the lifter's place holds him loading;
# player_stage waits until he has moved and stands still, a picture by then.
PLAYER = [("set", "12w+plan", "player.quads", ""), ("going", "12w+going", "player.quads", ""), ("rest", "12w+going", "player.quads", "rest"),
          ("next", "12w+plan", "player.quads", "next"), ("fix", "12w+going", "player.quads", "fix"), ("keys", "12w+going", "player.quads", "keys"),
          ("many", "12w+going", "player.quads", "sets7"), ("abs", "12w+plan", "player.abs", ""), ("abs_rest", "12w+plan", "player.abs", "rest"), ("abs_keys", "12w+plan", "player.abs", "keys"),
          ("timed", "12w+plan", "player.abs", "as:Plank"), ("hold", "12w+plan", "player.abs", "as:Plank,hold"), ("new", "new+plan", "player.quads", "")]
FINISH = [("finish", "12w+plan", "player.quads", "finish")]
def plays(jobs, **o): return [shot(k, d, section=x, opt=p, **{**dict(h=874), **o}) for k, d, x, p in jobs]
HIDDEN = [(k + "_hidden", d, x, ("hide," + p).rstrip(",")) for k, d, x, p in PLAYER]
FEW = ("going", "rest", "next", "keys", "abs", "hold", "going_hidden", "rest_hidden", "next_hidden", "keys_hidden", "abs_hidden", "hold_hidden", "finish")
# The lifter in the player's band, for lifts of every shape: tall, wide, lying, on the floor, in a machine.
LIFTS = [["Barbell Bench Press", "Lat Pulldown", "Deadlift", "Pull-Up", "Cable Crossover"],
         ["Plank", "Barbell Hip Thrust", "Barbell Overhead Press", "Seated Cable Row", "Leg Extension"],
         ["Barbell Curl", "Lying Leg Curl", "Standing Calf Raise", "Dumbbell Lateral Raise", "Hanging Leg Raise"]]
def lifts(names, **o):
    return [{**shot(n.replace(" ", "_"), "12w+plan", section="player.quads", opt=f"still,as:{n}", **{**dict(h=874), **o}), "wait": 10.5} for n in names]
SOME = [j for j in PLAYER + HIDDEN + FINISH if j[0] in FEW]
MORE = [("four", "12w+going", "player.quads", "sets4"), ("four_new", "12w+plan", "player.quads", "sets4"), ("four_fix", "12w+going", "player.quads", "sets4,fix"),
        ("four_hidden", "12w+going", "player.quads", "hide,sets4"), ("four_fix_hidden", "12w+going", "player.quads", "hide,sets4,fix"), ("four_rest_hidden", "12w+going", "player.quads", "hide,sets4,rest"),
        ("five_hidden", "12w+going", "player.quads", "hide,sets5"), ("six_hidden", "12w+going", "player.quads", "hide,sets6"), ("end1", "12w+plan", "player.quads", "end1")]
LISTS = {
    "player": plays(PLAYER + HIDDEN + FINISH),
    "player_stage": [{**j, "wait": 21} for j in plays(PLAYER[:2] + PLAYER[7:8])],
    **{f"player_lifts{i + 1}": lifts(names) for i, names in enumerate(LIFTS)},
    **{f"player_lifts{i + 1}_667": lifts(names, w=375, h=667) for i, names in enumerate(LIFTS)},
    "player_375": plays(PLAYER + HIDDEN + FINISH, w=375, h=812),
    "player_667": plays(SOME, w=375, h=667),
    "player_dark": plays(SOME, dark=True),
    "player_more": plays(MORE, w=375, h=812),
    "player_short": [{**j, "file": f"{j['file']}_{w}"} for w, h in ((597, 417), (683, 512)) for j in plays(SOME[:6] + SOME[-1:], w=w, h=h)],
    "player_lb": plays([(k, d + "+lb", x, p) for k, d, x, p in SOME], w=375, h=812),
    # A cover fills the window: the 84 pt the harness takes for the side bar are added.
    "player_pad": [wide(k, d, section=x, opt=p, w=1278) for k, d, x, p in SOME] + [tall(k + "_tall", d, section=x, opt=p, w=918) for k, d, x, p in SOME],
    "player_big": [{**j, "text": t, "file": f"{j['file']}_{t}"} for t in ("xxxl", "ax3") for j in plays(SOME, w=375, h=812)],
    "train_more": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in TRAIN_MORE],
    "train_flow": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in [TRAIN[0]] + TRAIN_MORE[:1]],
    "train_look": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in TRAIN if k in ("train", "train_going", "train_done", "train_new", "train_sched")],
    "train": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in TRAIN],
    "train_plans": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in TRAIN if k in ("train_off", "train_sched", "train_sched_going")],
    "train_dark": [shot(k, d, section=x, h=h, opt=o, dark=True) for k, d, x, h, o in TRAIN],
    "train_375": [shot(k, d, section=x, w=375, h=h, opt=o) for k, d, x, h, o in TRAIN],
    "train_pad": [wide(k, d, section=x, opt=o) for k, d, x, h, o in TRAIN if k in ("train", "train_going", "train_new", "preset", "preset_going", "detail")]
            + [tall(k + "_tall", d, section=x, opt=o) for k, d, x, h, o in TRAIN if k in ("train", "train_going", "preset_going", "detail")]
            + [wide(k, d, section=x, opt=o, w=704) for k, d, x, h, o in TRAIN if k in ("schedule", "schedule_date", "picker")],
    "train_big": [{**shot(f"{k}_{t}", d, section=x, w=375, h=1700, opt=o), "text": t} for t in ("xxxl", "ax3") for k, d, x, h, o in TRAIN
                  if k in ("train", "train_going", "preset", "preset_going", "detail", "schedule", "recovery_back", "target")],
    "main": [shot("home", scale=3), shot("home_long", h=1150), shot("new", "new", scale=3)] + [shot(p, section=f"page.{p}", h=1500) for p in PAGES]
            + [shot("lifted", section="page.workouts", h=1200, opt="lifted"), shot("muscles30", section="page.muscles", h=1500, opt="month"),
               shot("chest", section="page.muscles", h=1100, opt="chest"), shot("steps30", section="page.steps", h=1000, opt="month"),
               shot("sleep30", section="pillar.sleep", h=1000, opt="month"), shot("sleep", section="pillar.sleep", h=2000)],
    "states": [shot(tag(k), k, h=1150, scale=1.5) for k in STATES],
    "inner": [shot(f"{p}_{tag(k)}", k, section=f"page.{p}", h=1100, scale=1.5) for k, names in INNER.items() for p in names],
    "dark": [shot("home", dark=True, scale=3), shot("new", "new", dark=True)] + [shot(p, section=f"page.{p}", h=1500, dark=True) for p in PAGES]
            + [shot("sleep", section="pillar.sleep", h=2000, dark=True), wide("ipad", dark=True)],
    "ipad": [wide("wide"), wide("wide_new", "new"), wide("wide_nohealth", "12w+nohealth"), wide("wide_hempty", "12w+hempty"), wide("wide_nogoal", "12w+nogoal"),
             tall("tall"), tall("tall_new", "new"), tall("tall_nohealth", "12w+nohealth")]
            + [wide(f"wide_{p}", section=f"page.{p}") for p in PAGES] + [tall(f"tall_{p}", section=f"page.{p}") for p in PAGES[:4]],
    "windows": [tall("narrow", w=600, h=1100), tall("half", w=678, h=1024), wide("open_11", w=1018), tall("open_mini", w=957, h=744), wide("mini_wide", w=1133, h=744),
                tall("mini_tall", w=744, h=1133), wide("13_wide", w=1366, h=1024), wide("13_tall", w=1024, h=1366), wide("13_muscles", section="page.muscles", w=1366, h=1024),
                tall("mini_muscles", section="page.muscles", w=744, h=1133), tall("mini_workouts", section="page.workouts", w=744, h=1133)],
    "narrow": [shot("home", w=375, h=812), shot("home_long", w=375, h=1150), shot("new", "new", w=375, h=812), shot("home_320", w=320, h=568),
               shot("hempty_320", "12w+hempty", w=320, h=1150), shot("score_320", section="page.score", w=320, h=900)] + [shot(p, section=f"page.{p}", w=375, h=1400) for p in PAGES],
    "history": [shot("bench", section=bench, h=1300), shot("pullup", section="exercise.Pull-Up", h=1100), shot("rdl_lb", "12w+lb", section="exercise.Romanian Deadlift", h=1100),
                shot("dip", "12w+extra", section=dip, h=1100), shot("plank", "12w+extra", section="exercise.Plank", h=1100), shot("once", "12w+extra", section="exercise.Hammer Curl", h=1100),
                shot("never", section="exercise.Bulgarian Split Squat (Dumbbell)", h=700), shot("workout0", section="session.0", h=1400), shot("workout1", section="session.1", h=1300),
                shot("workout_open", "12w+doing", section="session.0", h=1400), shot("workout_bw", "12w+bw", section="session.2", h=1300), shot("workout_gone", section="session.999", h=700),
                wide("wide_bench", section=bench), wide("wide_workout", section="session.0"), tall("tall_workout", section="session.0")],
    "behind": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in BEHIND],
    "behind_dark": [shot(k, d, section=x, h=h, opt=o, dark=True) for k, d, x, h, o in BEHIND],
    "behind_375": [shot(k, d, section=x, w=375, h=h, opt=o) for k, d, x, h, o in BEHIND],
    "behind_pad": [shot(k, d, section=x, w=704, h=min(h, 1000), tier="regular", opt=o) for k, d, x, h, o in BEHIND if x != "food"]
            + [wide("food", "12w+fed2", section="food"), tall("food_tall", "12w+fed2", section="food")],
    "score": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in SCORES],
    "edits": [shot(k, d, section=x, h=h, opt=o) for k, d, x, h, o in EDITS],
    "score_dark": [shot(k, d, section=x, h=h, opt=o, dark=True) for k, d, x, h, o in SCORES[:6]],
    "score_pad": [wide("wide", "12w+fed2", section="balance", w=704), wide("ask", "12w+fed2", section="balance.ask", w=704), wide("details", section="balance.details", w=704)],
    "big": [{**shot(f"{k}_{t}", d, section=x, w=375, h=1500, opt=o), "text": t} for t in ("xxxl", "ax3") for k, d, x, h, o in BEHIND if k not in ("balance_new", "log_words")],
    "words": [shot(k, d, section=x, w=375, h=min(h, 1500), opt=o) for k, d, x, h, o in BEHIND if k not in ("food_new", "log_words")]
             + [shot(k, d, section=x, w=375, h=1500, opt=o) for k, d, x, h, o in SCORES if k in ("score_ask", "score_w1", "score_paused", "checkin_sleep")],
    "years": [shot("home", "3y", h=1150), shot("workouts", "3y", section="page.workouts", h=1300), shot("strength", "3y", section="page.strength", h=1100),
              shot("records", "3y", section="page.allRecords", h=1300), shot("workout", "3y", section="session.500", h=1100), shot("bench", "3y", section=bench, h=1300)],
    "lang": [shot("home", w=375, h=1150), shot("new", "new", w=375, h=1150)] + [shot(p, section=f"page.{p}", w=375, h=1150) for p in PAGES[:6]]
            + [shot("bench", section=bench, w=375, h=1150), shot("dip", "12w+extra", section=dip, w=375, h=1150), shot("workout", section="session.0", w=375, h=1150)]
            + [shot(tag(k), k, w=375, h=900) for k in SPEAKS]
            + [shot("score_pausedlast", "12w+pausedlast", section="page.score", w=375, h=900), shot("workouts_nogoal", "12w+nogoal", section="page.workouts", w=375, h=900),
               shot("weight_fast", "12w+fast", section="page.weight", w=375, h=900), shot("steps_new", "new", section="page.steps", w=375, h=900),
               shot("muscles_full", "12w+full", section="page.muscles", w=375, h=1150), shot("lifted", section="page.workouts", w=375, h=900, opt="lifted"), wide("wide")],
}


def write(name, out):
    """The list for one run; `out` is the folder its pictures go to."""
    os.makedirs(out, exist_ok=True)
    # Pages with the same settings side by side: the harness opens six of them at a time.
    jobs = sorted(LISTS[name], key=lambda d: (d["tier"] != "compact", d.get("text") or "", d.get("opt") or ""))
    path = f"{out}.json"
    json.dump([{**d, "file": f"{out}/{d['file']}.png"} for d in jobs], open(path, "w"), indent=1)
    return path


if __name__ == "__main__":
    out = None
    names = sys.argv[1:]
    if "--out" in names: i = names.index("--out"); out = names[i + 1]; del names[i:i + 2]
    for name in names: print(write(name, out or f"{LAB}/progress/{name}"), len(LISTS[name]))
