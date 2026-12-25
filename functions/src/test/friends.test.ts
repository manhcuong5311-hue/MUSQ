import { test } from "node:test";
import assert from "node:assert/strict";
import { HttpsError } from "firebase-functions/v2/https";
import {
  AVATAR_EMOJIS, CODE_ALPHABET, DEFAULT_SHARE, NUDGES_PER_DAY, afterCursor, boardWeek, decodeCursor, encodeCursor,
  eventId, feedOrder, isObjectionable, newCode, nudgeCheck, pairId, parseDay, readAvatar, readCode, readDisplayName,
  readEvent, readEvents, readId, readNudgeKind, readReaction, readReportReason, readShare, readWeek, requestId,
} from "../friendsRules.js";

const NOW = Date.parse("2026-11-28T10:00:00Z");
const DAY = 24 * 60 * 60 * 1000;
const code = (fn: () => unknown) => {
  try { fn(); } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); }
  return "ok";
};

test("friend codes: 6 unambiguous characters, typed or pasted any way", () => {
  for (let i = 0; i < 200; i++) {
    const c = newCode();
    assert.match(c, /^[A-Z2-9]{6}$/);
    assert.ok(![...c].some((ch) => "ILO01".includes(ch)));
  }
  assert.equal(CODE_ALPHABET.length, 31);
  assert.equal(readCode("ab2c-d3"), "AB2CD3");
  assert.equal(readCode(" AB2 CD3 "), "AB2CD3");
  assert.equal(readCode("Add me on MUSQ: https://musq.app/f/AB2CD3"), "AB2CD3");
  assert.equal(code(() => readCode("ABCDE")), "not-found:friends-not-found");
  assert.equal(code(() => readCode("ABCDEI")), "not-found:friends-not-found");
  assert.equal(code(() => readCode(42)), "invalid-argument:code invalid");
});

test("ids are opaque, symmetric for a pair and directional for requests", () => {
  assert.equal(pairId("a", "b"), pairId("b", "a"));
  assert.notEqual(requestId("a", "b"), requestId("b", "a"));
  assert.match(pairId("uidA", "uidB"), /^[0-9a-f]{32}$/);
  assert.ok(!pairId("uidA", "uidB").includes("uidA"));
  assert.equal(eventId("u", "workout", "2026-11-28", "Push Day"), eventId("u", "workout", "2026-11-28", "push day"));
  assert.equal(code(() => readId("me")), "invalid-argument:id invalid");
  assert.equal(readId(pairId("a", "b")), pairId("a", "b"));
});

test("display names: trimmed, 1–24 characters, no links, contacts or banned words", () => {
  assert.equal(readDisplayName("  Sam   Nguyen \n"), "Sam Nguyen");
  assert.equal(readDisplayName("Trần Văn Lớn"), "Trần Văn Lớn");
  assert.equal(readDisplayName("Lon ton"), "Lon ton");
  assert.equal(readDisplayName("💪".repeat(24)), "💪".repeat(24));
  assert.equal(readDisplayName("🇻🇳".repeat(24)), "🇻🇳".repeat(24), "a flag is one character, as in the app");
  assert.equal(code(() => readDisplayName("🇻🇳".repeat(25))), "invalid-argument:friends-name-invalid");
  assert.equal(readDisplayName("김예슬 K.Y.S"), "김예슬 K.Y.S");
  assert.equal(readDisplayName("Sam 🏋️\u200D♂️"), "Sam 🏋️\u200D♂️", "a joined emoji stays whole");
  assert.equal(readDisplayName("S\u200Dam\u200B"), "Sam");
  assert.equal(readDisplayName("a" + "\u0316".repeat(190)), "a" + "\u0316".repeat(4), "no pile of marks");
  for (const bad of ["TheRapist", "SamRapist", "PedoSam", "SamPedo", "Pedobear"]) assert.equal(isObjectionable(bad), true, bad);
  for (const fine of ["TherapistSam", "PhysioTherapist", "THERAPIST", "SamTorpedo", "SanPedro", "PEDOMETER"]) assert.equal(isObjectionable(fine), false, fine);
  for (const bad of ["", "   ", "x".repeat(25), "visit musq.com", "www.x", "a@b.co", "call 0912 345 678", "F.u.c.k you", "sh1t", "b1tch", "shit", "thằng lồn", "Đm mày", "​"]) {
    assert.equal(code(() => readDisplayName(bad)), "invalid-argument:friends-name-invalid", bad);
  }
  assert.equal(code(() => readDisplayName(7)), "invalid-argument:friends-name-invalid");
  assert.equal(isObjectionable("Dickson"), false);
  assert.equal(isObjectionable("Essex lifter"), false);
});

test("the word filter reads one word at a time, so ordinary text in every app language passes", () => {
  for (const fine of [
    // Banned letters across two words, or inside an ordinary one.
    "¡Por nada!", "8 horas por noche", "3x por noite", "Obrigado por nos motivar", "Equipe do João", "Felipe dos Santos",
    "Felipe Domínguez", "Giuseppe Donati", "Philippe Dore", "Jump rope done", "Hope Donovan", "Thanks to my therapist",
    "Dal fisioterapista oggi", "Pedoman latihan", "New pedometer!", "Torpedo squats", "Zu wenig Geräte frei", "Ich esse wenig, gerne mehr",
    "Avec un thé vert", "J'ai fait ça avec un ami", "Rosa D'Acunto", "Anna Cuntrera", "Vincenzo Cuntò", "White hit Leroy", "Sexólogo", "Fromage râpé", "Dickson", "Shiitake",
    "Torpedoförmig", "Danke für den Ansporn!", "Das spornt mich an", "Vorrei proporne un altro", "Footing à Pornic", "Semi de Pornichet",
    "Scunthorpe Utd", "Rosa Cuntín", "Ambil rapornya anak dulu", "Kompornya rusak", "They sniggered at my form",
    // No space after the full stop.
    "Listo.Me duele todo", "Fatto.Io domani riposo",
    // Digits that only look like letters.
    "53x push-ups", "5 3 x 100 kg", "5.3 x 90 kg", "3x5", "5x5x5",
  ]) assert.equal(isObjectionable(fine), false, fine);
  for (const bad of [
    "fuck", "F.u.c.k you", "f u c k", "f_u-ck", "motherfucker", "fuckyou", "FUCK!", "sh1t", "sh!t", "Holy shit!", "s h i t", "b1tch", "p0rn",
    "pornstar", "gay porn", "n1gg3r", "niggas", "cunt", "cunts", "stupidcunt", "cunt/you", "faggots", "Hitler", "nazi!", "rapist", "Rapists", "pedo",
    "pedophile", "pedofilo", "slut", "thằng lồn", "Đm mày", "đồ con chó",
    // Cut by a space, or grown into a longer word.
    "fu ck you", "FU CK", "ni gger", "Hit Ler", "you cuntbag", "cunting idiot", "foodporn",
  ]) assert.equal(isObjectionable(bad), true, bad);
  // German "dick" (fat), Italian and Spanish "rape" (turnip tops, monkfish),
  // walnuts, a dog, "no problem" in Mexico, Friday in Brazil, kisses:
  // OpenAI's moderation judges them in captions and comments, not in names.
  for (const text of ["Ich war mal dick", "Orecchiette con cime di rape", "Rape a la plancha", "Sữa chua với hạt óc chó", "Chạy bộ với con chó nhà mình",
    "No hay pedo", "Treino seg, qua e sex", "Proud of you xxx"]) {
    assert.equal(isObjectionable(text), true, text);
    assert.equal(isObjectionable(text, true), false, text);
  }
  assert.equal(isObjectionable("what a shit day", true), true);
  for (const insult of ["thằng chó", "đồ con chó", "đồ óc chó", "thằng óc chó", "lũ óc chó"]) assert.equal(isObjectionable(insult, true), true, insult);
});

test("a workout's numbers aren't a phone number, and a set isn't an email", () => {
  for (const fine of [
    "Bench 100 kg 5x5, squat 140 kg 3x5", "5x100kg, 3x120kg", "Squat 100/110/120", "Squat 100 110 120", "100-110-120 kg",
    "Bench 60 80 100 102.5", "135 185 225 275 315", "97.5-100-102.5", "Bodyweight 84 82 81 79", "12-10-8-8-6", "15-12-10-8", "20 40 60 80",
    "5x5@140kg", "5x3@RPE8", "5x5 @ 140kg", "@sam nice", "1000 kcal, 180 g protein", "1800-2000 kcal", "8432/10000 steps", "10000-12000 steps",
    "142/210/60", "Run 5.02 km in 24:31", "06.30-07.15", "24/12/2026", "24.12.2026", "2026-12-24", "PR 24.12.2026: 140 kg", "2026 2027",
    "1.234.567 kg", "Supino 4x8 80kg, 3x10 60kg", "300 500 1000 m",
    "5x5@bw", "Top set@RPE9, back off 3x5", "10k@threshold", "gym@home", "5x5@100kg.Then rest", "(@sam)", "謝謝@sam", "健身房@信義",
  ]) assert.equal(isObjectionable(fine), false, fine);
  for (const bad of [
    "0912345678", "call 0912 345 678", "0912.345.678", "0912-345-678", "0912/345/678", "+84 912 345 678", "+1 555 123 4567", "(555) 123-4567",
    "555-123-4567", "555 123 4567", "555-1234", "06 12 34 56 78", "+33 6 12 34 56 78", "010-1234-5678", "090-1234-5678", "0812-3456-7890",
    "11 91234-5678", "(11) 91234-5678", "612 345 678", "333 123 4567", "0171 1234567", "a@b.co", "sam@gmail.com", "sam@gmail", "mail sam.n@outlook",
    "123@gmail", "123456@qq", "9sam9@hotmail", "_sam@gmail", "sam@mail.example", "ig:@sam", "Zalo:@samfit",
  ]) assert.equal(isObjectionable(bad), true, bad);
});

test("avatars and reactions come from fixed lists, with or without the variation selector", () => {
  assert.equal(AVATAR_EMOJIS.length, 24);
  assert.equal(readAvatar("🏋"), "🏋️");
  assert.equal(readAvatar("🦁"), "🦁");
  assert.equal(code(() => readAvatar("🍆")), "invalid-argument:emoji invalid");
  assert.equal(readReaction("❤"), "❤️");
  assert.equal(readReaction(null), null);
  assert.equal(code(() => readReaction("😀")), "invalid-argument:emoji invalid");
  assert.equal(readNudgeKind("cheer"), "cheer");
  assert.equal(code(() => readNudgeKind("hey")), "invalid-argument:kind invalid");
  assert.equal(readReportReason("abusive name"), "abusive name");
  assert.equal(readReportReason("abusive-name"), "abusive name");
  assert.equal(readReportReason("inappropriate photo"), "inappropriate photo");
  assert.equal(readReportReason("inappropriate-photo"), "inappropriate photo");
  assert.equal(code(() => readReportReason("bad")), "invalid-argument:reason invalid");
});

test("share toggles default to workouts and water on; meals, goal and training off", () => {
  assert.deepEqual(readShare(undefined), { workouts: true, water: true, meals: false, goal: false, training: false });
  assert.deepEqual(readShare({ meals: true, water: "yes" }), { workouts: true, water: true, meals: true, goal: false, training: false });
  assert.deepEqual(readShare({ workouts: false }, { ...DEFAULT_SHARE, goal: true }), { workouts: false, water: true, meals: false, goal: true, training: false });
});

test("days are real yyyy-MM-dd dates", () => {
  assert.equal(parseDay("2026-11-28"), Date.parse("2026-11-28T00:00:00Z"));
  assert.equal(parseDay("2026-02-30"), undefined);
  assert.equal(parseDay("2026-1-5"), undefined);
  assert.equal(parseDay(20261128), undefined);
});

test("events keep only each kind's small fields", () => {
  assert.deepEqual(readEvent({ kind: "workout", day: "2026-11-28", data: { title: " Push  Day ", minutes: 52.4, sets: 18, kcal: 400, photo: "x" } }, NOW),
    { kind: "workout", day: "2026-11-28", key: "", data: { title: "Push Day", minutes: 52, sets: 18 } });
  assert.deepEqual(readEvent({ kind: "workout", day: "2026-11-28", data: { title: "go to evil.com" } }, NOW)?.data, { title: "Workout", sets: 0 });
  assert.deepEqual(readEvent({ kind: "workout", day: "2026-11-28", data: { title: "Push", minutes: 0, sets: 3 } }, NOW)?.data,
    { title: "Push", sets: 3 }, "no minutes rather than 0 min");
  assert.deepEqual(readEvent({ kind: "workout", day: "2026-11-28", data: { title: "Push", groups: ["chest", "chest", "triceps", "evil.com", 3] } }, NOW)?.data,
    { title: "Push", sets: 0, groups: ["chest", "triceps"] });
  assert.deepEqual(readEvent({ kind: "water", day: "2026-11-28", data: { ml: 3000 } }, NOW)?.data, {});
  assert.deepEqual(readEvent({ kind: "meals", day: "2026-11-28", data: { count: 3, kcal: 2000 } }, NOW)?.data, { count: 3 });
  assert.equal(readEvent({ kind: "meals", day: "2026-11-28", data: { count: 0 } }, NOW), undefined);
  assert.deepEqual(readEvent({ kind: "pr", day: "2026-11-28", data: { exercise: "Bench Press", kg: 82.53 } }, NOW)?.data, { exercise: "Bench Press", kg: 82.5 });
  assert.equal(readEvent({ kind: "pr", day: "2026-11-28", data: { exercise: "Bench", kg: 5000 } }, NOW), undefined);
  assert.deepEqual(readEvent({ kind: "streak", day: "2026-11-28", data: { days: 7 } }, NOW)?.data, { days: 7 });
  assert.equal(readEvent({ kind: "steps", day: "2026-11-28", data: {} }, NOW), undefined);
  assert.equal(readEvent({ kind: "water", day: "2026-11-01", data: {} }, NOW), undefined, "too old");
  assert.equal(readEvent({ kind: "water", day: "2026-11-30", data: {} }, NOW), undefined, "future");
});

test("events the share toggles don't allow are dropped, repeats collapse", () => {
  const events = [
    { kind: "workout", day: "2026-11-28", data: { title: "Legs", minutes: 40, sets: 12 } },
    { kind: "workout", day: "2026-11-28", data: { title: "Legs · Back", minutes: 45, sets: 14 } },
    { kind: "meals", day: "2026-11-28", data: { count: 2 } },
    { kind: "water", day: "2026-11-28" },
    { kind: "pr", day: "2026-11-28", data: { exercise: "Squat", kg: 100 } },
  ];
  const all = readEvents(events, DEFAULT_SHARE, NOW);
  assert.deepEqual(all.map((e) => e.kind), ["workout", "water", "pr"]);
  assert.equal(all[0].data.minutes, 45);
  assert.deepEqual(readEvents(events, { workouts: false, water: false, meals: true, goal: false, training: false }, NOW).map((e) => e.kind), ["meals"]);
  assert.equal(code(() => readEvents(new Array(21).fill(events[3]), DEFAULT_SHARE, NOW)), "invalid-argument:too many events");
  assert.deepEqual(readEvents(undefined, DEFAULT_SHARE, NOW), []);
});

test("the week keeps goal % only with goal sharing and is bounded", () => {
  const week = { weekStart: "2026-11-23", workouts: 3, streak: 5, goalPct: 42 };
  assert.deepEqual(readWeek(week, DEFAULT_SHARE, NOW), { ...week, goalPct: null });
  assert.deepEqual(readWeek(week, { ...DEFAULT_SHARE, goal: true }, NOW), week);
  assert.equal(code(() => readWeek({ ...week, goalPct: 140 }, { ...DEFAULT_SHARE, goal: true }, NOW)), "invalid-argument:week invalid");
  assert.equal(code(() => readWeek({ ...week, weekStart: "2026-10-01" }, DEFAULT_SHARE, NOW)), "invalid-argument:week invalid");
  assert.equal(code(() => readWeek({ ...week, workouts: -1 }, DEFAULT_SHARE, NOW)), "invalid-argument:week invalid");
});

test("the board hides old weeks, stale streaks and what sharing hides", () => {
  const week = { weekStart: "2026-11-23", workouts: 3, streak: 5, goalPct: 42 };
  const share = { ...DEFAULT_SHARE, goal: true };
  assert.deepEqual(boardWeek(week, NOW - DAY, share, NOW), { workouts: 3, streak: 5, goalPct: 42 });
  assert.deepEqual(boardWeek(week, NOW - 4 * DAY, share, NOW), { workouts: 3, streak: 0, goalPct: 42 });
  assert.deepEqual(boardWeek(week, NOW, share, NOW + 9 * DAY), { workouts: 0, streak: 0, goalPct: null });
  assert.deepEqual(boardWeek(week, NOW, { ...share, workouts: false, goal: false }, NOW), { workouts: 0, streak: 0, goalPct: null });
  assert.deepEqual(boardWeek(undefined, undefined, share, NOW), { workouts: 0, streak: 0, goalPct: null });
});

test("nudges: one per friend a day, 20 a day in all, reset each day", () => {
  assert.equal(nudgeCheck(undefined, "p", "2026-11-28"), "ok");
  assert.equal(nudgeCheck({ day: "2026-11-28", total: 1, pairs: ["p"] }, "p", "2026-11-28"), "pair");
  assert.equal(nudgeCheck({ day: "2026-11-28", total: 1, pairs: ["p"] }, "q", "2026-11-28"), "ok");
  assert.equal(nudgeCheck({ day: "2026-11-28", total: NUDGES_PER_DAY, pairs: [] }, "q", "2026-11-28"), "total");
  assert.equal(nudgeCheck({ day: "2026-11-27", total: NUDGES_PER_DAY, pairs: ["p"] }, "p", "2026-11-28"), "ok");
});

test("feed cursor round-trips and pages without skipping ties", () => {
  const id = pairId("a", "b");
  assert.deepEqual(decodeCursor(encodeCursor(NOW, id)), { ms: NOW, id });
  assert.equal(decodeCursor(undefined), undefined);
  assert.equal(code(() => decodeCursor("nope")), "invalid-argument:before invalid");
  const items = [{ ms: 5, id: "b" }, { ms: 5, id: "a" }, { ms: 6, id: "c" }, { ms: 4, id: "d" }].sort(feedOrder);
  assert.deepEqual(items.map((i) => i.id), ["c", "b", "a", "d"]);
  const cursor = items[1];
  assert.deepEqual(items.filter((i) => afterCursor(i, cursor)).map((i) => i.id), ["a", "d"]);
});
