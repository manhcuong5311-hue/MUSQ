/** The pure rules of "training together" (friendsTrainingRules.ts). */
import { test } from "node:test";
import assert from "node:assert/strict";
import { HttpsError } from "firebase-functions/v2/https";
import { DEFAULT_SHARE, readShare } from "../friendsRules.js";
import {
  CHEERS_PER_DAY, CHEERS_PER_FRIEND, MAX_EXERCISES, PLAN_DAYS, cheerCheck, readCheer, readTraining,
} from "../friendsTrainingRules.js";

const NOW = Date.parse("2026-12-14T10:00:00Z");
const code = (fn: () => unknown) => { try { fn(); } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); } return "ok"; };

test("sharing training is off until the member turns it on, and old apps leave it alone", () => {
  assert.equal(DEFAULT_SHARE.training, false);
  assert.equal(readShare(undefined).training, false);
  // A profile saved before this switch existed.
  assert.equal(readShare({ workouts: true, water: true, meals: true, goal: true }).training, false);
  const on = readShare({ training: true });
  assert.equal(on.training, true);
  // An older app saves its four switches: the fifth stays as it was.
  assert.equal(readShare({ workouts: false, water: true, meals: false, goal: false }, on).training, true);
});

test("a live workout keeps only the fields friends may see", () => {
  const t = readTraining({
    day: "2026-12-14", state: "training", groups: ["quads", "glutes", "quads", "wings"],
    exercises: ["Barbell Squat", "Leg Press"], done: ["Barbell Squat", "Bench Press"], current: "Leg Press",
    startedAt: "2026-12-14T09:30:00Z", endedAt: "2026-12-14T09:40:00Z",
    weight: 120, reps: 5, calories: 300, gym: "Home", plan: { "2026-12-14": ["quads"], "2026-12-16": ["chest", "triceps"] },
  }, NOW);
  assert.deepEqual(t, {
    plan: { "2026-12-14": ["quads"], "2026-12-16": ["chest", "triceps"] }, day: "2026-12-14", state: "training",
    groups: ["quads", "glutes"], exercises: ["Barbell Squat", "Leg Press"], done: ["Barbell Squat"], current: "Leg Press",
    startedAt: Date.parse("2026-12-14T09:30:00Z"), endedAt: null,
  });
  assert.ok(!/120|300|Home/.test(JSON.stringify({ ...t, startedAt: null })));
});

test("the state decides which times and which current exercise count", () => {
  const base = { day: "2026-12-14", exercises: ["Leg Press"], current: "Leg Press", startedAt: "2026-12-14T09:00:00Z", endedAt: "2026-12-14T09:50:00Z" };
  const none = readTraining({ ...base, state: "none" }, NOW);
  assert.deepEqual([none.startedAt, none.endedAt, none.current], [null, null, null]);
  const done = readTraining({ ...base, state: "done" }, NOW);
  assert.deepEqual([done.startedAt, done.endedAt, done.current], [Date.parse(base.startedAt), Date.parse(base.endedAt), null]);
  assert.equal(readTraining({ ...base, state: "flying" }, NOW).state, "none");
  // Not one of the day's exercises, a time ahead, a time days ago, junk.
  assert.equal(readTraining({ ...base, state: "training", current: "Curl" }, NOW).current, null);
  assert.equal(readTraining({ ...base, state: "training", startedAt: "2026-12-14T11:00:00Z" }, NOW).startedAt, NOW);
  assert.equal(readTraining({ ...base, state: "training", startedAt: "2026-12-10T09:00:00Z" }, NOW).startedAt, null);
  assert.equal(readTraining({ ...base, state: "training", startedAt: 5 }, NOW).startedAt, null);
});

test("the plan holds real groups on real days near today", () => {
  const plan: Record<string, unknown> = {
    "2026-12-01": ["chest"], "2026-12-13": ["back"], "2026-13-40": ["chest"], "today": ["chest"],
    "2026-12-15": ["nothing"], "2026-12-17": "chest", "2027-01-20": ["chest"], "2026-12-18": ["calves", 4, "calves"],
  };
  assert.deepEqual(readTraining({ day: "2026-12-14", plan }, NOW).plan, { "2026-12-13": ["back"], "2026-12-18": ["calves"] });
  const many = Object.fromEntries(Array.from({ length: 10 }, (_, i) => [`2026-12-${13 + i}`, ["chest"]]));
  assert.equal(Object.keys(readTraining({ day: "2026-12-14", plan: many }, NOW).plan).length, PLAN_DAYS);
  assert.deepEqual(readTraining({ day: "2026-12-14", plan: ["chest"] }, NOW).plan, {});
});

test("the day must be the member's today, give or take a time zone", () => {
  assert.equal(code(() => readTraining({ day: "2026-12-13" }, NOW)), "ok");
  assert.equal(code(() => readTraining({ day: "2026-12-15" }, NOW)), "ok");
  for (const day of ["2026-12-11", "2026-12-17", "14/12/2026", "2026-02-30", 5, undefined]) {
    assert.equal(code(() => readTraining({ day }, NOW)), "invalid-argument:day invalid", String(day));
  }
  assert.equal(code(() => readTraining(null, NOW)), "invalid-argument:day invalid");
});

test("exercise names are cleaned, capped and screened", () => {
  const t = readTraining({
    day: "2026-12-14",
    exercises: ["  Leg   Press ", "Leg Press", "", 4, "call me 0901234567", "visit spam.com", "Cable‮Fly", "x".repeat(90)],
  }, NOW);
  assert.deepEqual(t.exercises, ["Leg Press", "CableFly", "x".repeat(60)]);
  const many = Array.from({ length: 80 }, (_, i) => `Lift ${i}`);
  assert.equal(readTraining({ day: "2026-12-14", exercises: many }, NOW).exercises.length, MAX_EXERCISES);
});

test("a cheer is one of the four reactions, a few per friend a day", () => {
  assert.equal(readCheer("💪"), "💪");
  assert.equal(readCheer("❤"), "❤️");
  for (const bad of ["🍕", null, undefined, 3, "hello"]) assert.match(code(() => readCheer(bad)), /^invalid-argument/);
  const day = "2026-12-14";
  assert.equal(cheerCheck(undefined, "p", day), "ok");
  assert.equal(cheerCheck({ day, total: 4, pairs: { p: CHEERS_PER_FRIEND - 1 } }, "p", day), "ok");
  assert.equal(cheerCheck({ day, total: 5, pairs: { p: CHEERS_PER_FRIEND } }, "p", day), "pair");
  assert.equal(cheerCheck({ day, total: 5, pairs: { p: CHEERS_PER_FRIEND } }, "q", day), "ok");
  assert.equal(cheerCheck({ day, total: CHEERS_PER_DAY, pairs: {} }, "q", day), "total");
  assert.equal(cheerCheck({ day: "2026-12-13", total: 999, pairs: { p: 99 } }, "p", day), "ok");
});
