/** The notification rules (friendsPushRules.ts): who hears what, when, and in which words. */
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  apnsOf, cheerBody, isQuiet, localTime, nudgeBody, partsOf, partsText, readFid, readKinds, readLang, readTimeZone, readerDay,
  startBody, startsNow,
} from "../friendsPushRules.js";
import { readTraining } from "../friendsTrainingRules.js";
import { NUDGE_KINDS } from "../friendsRules.js";

const NOW = Date.parse("2026-12-14T10:00:00Z");
const MINUTE = 60_000;
const AWAY = { parts: [], live: false };

test("what a phone registers is checked", () => {
  assert.equal(readFid("dIsVQ2QVRT-TW7L6VfeAMh"), "dIsVQ2QVRT-TW7L6VfeAMh");
  for (const bad of [undefined, 7, "", "short", "a/b/c/d/e/f/g/h/i/j/k", "x".repeat(65)]) assert.throws(() => readFid(bad), /fid invalid/);
  assert.deepEqual(readKinds(["nudge", "training", "ads", "training"]), ["training", "nudge"]);
  assert.deepEqual([readKinds(undefined), readKinds("training"), readKinds([])], [[], [], []]);
  assert.deepEqual(["vi", "vi-VN", "en", "fr", "it", "it-IT", "id", "in-ID", "nl", undefined, "video"].map(readLang), ["vi", "vi", "en", "fr", "it", "it", "id", "id", "en", "en", "en"]);
  assert.deepEqual(["Asia/Ho_Chi_Minh", "Mars/Base", 7, "x".repeat(70)].map(readTimeZone), ["Asia/Ho_Chi_Minh", "UTC", "UTC", "UTC"]);
});

test("the phone's own day and night", () => {
  assert.deepEqual(localTime(NOW, "Asia/Ho_Chi_Minh"), { day: "2026-12-14", minute: 17 * 60 });
  assert.deepEqual(localTime(NOW, "America/Los_Angeles"), { day: "2026-12-14", minute: 2 * 60 });
  assert.deepEqual(localTime(Date.parse("2026-12-14T17:05:00Z"), "Asia/Ho_Chi_Minh"), { day: "2026-12-15", minute: 5 });
  assert.deepEqual([0, 449, 450, 1349, 1350, 1439].map(isQuiet), [true, true, false, false, true, true]);
});

test("a workout is announced once, on its first set", () => {
  const post = (extra: object) => readTraining({ day: "2026-12-14", state: "training", groups: ["quads"], startedAt: "2026-12-14T09:58:00Z", ...extra }, NOW);
  assert.equal(startsNow(post({}), undefined, NOW), true);
  assert.equal(startsNow(post({}), "2026-12-13", NOW), true);
  assert.equal(startsNow(post({}), "2026-12-14", NOW), false, "told already");
  assert.equal(startsNow(post({ state: "done", endedAt: "2026-12-14T09:59:00Z" }), undefined, NOW), false);
  assert.equal(startsNow(post({ state: "none" }), undefined, NOW), false);
  assert.equal(startsNow(post({ startedAt: "2026-12-14T09:20:00Z" }), undefined, NOW), false, "old news");
  assert.equal(startsNow(post({ startedAt: undefined }), undefined, NOW), false);
});

test("parts of the body as the app names them", () => {
  assert.deepEqual(partsOf(["quads", "glutes", "biceps", "??", 3]), ["legs", "arms"]);
  assert.equal(partsText(["chest", "shoulders", "arms"], "vi"), "ngực, vai và tay");
  assert.equal(partsText(["chest", "arms"], "en"), "chest and arms");
  assert.equal(partsText(["chest", "back", "shoulders", "arms", "legs"], "vi"), "toàn thân");
  assert.equal(partsText([], "vi"), "");
});

test("what a start says, beside the reader's own day", () => {
  const legs = ["quads", "glutes"];
  const both = ["chest", "triceps"];
  assert.equal(startBody("vi", legs, AWAY), "Đang tập chân.");
  assert.equal(startBody("vi", legs, { parts: ["legs"], live: false }), "Đang tập chân, giống bạn hôm nay.");
  assert.equal(startBody("vi", both, { parts: ["chest", "shoulders"], live: false }), "Đang tập ngực và tay. Hôm nay bạn cũng tập ngực.");
  assert.equal(startBody("vi", legs, { parts: ["back"], live: true }), "Đang tập chân cùng lúc với bạn.");
  assert.equal(startBody("vi", [], AWAY), "Đang tập.");
  assert.equal(startBody("en", legs, AWAY), "Training legs now.");
  assert.equal(startBody("en", legs, { parts: ["legs", "abs"], live: false }), "Training legs now, same as you today.");
  assert.equal(startBody("en", both, { parts: ["chest"], live: false }), "Training chest and arms now. You train chest today too.");
  assert.equal(startBody("en", [], { parts: ["legs"], live: true }), "Training now, at the same time as you.");
});

test("the reader's day comes from what they share", () => {
  const plan = { "2026-12-14": ["back"], "2026-12-15": ["chest"] };
  assert.deepEqual(readerDay(undefined, 0, "2026-12-14", NOW), AWAY);
  assert.deepEqual(readerDay({ plan, day: "2026-12-14", state: "none", groups: [] }, NOW, "2026-12-14", NOW), { parts: ["back"], live: false });
  assert.deepEqual(readerDay({ plan, day: "2026-12-14", state: "training", groups: ["quads"] }, NOW - 5 * MINUTE, "2026-12-14", NOW), { parts: ["legs", "back"], live: true });
  assert.deepEqual(readerDay({ plan, day: "2026-12-14", state: "training", groups: ["quads"] }, NOW - 50 * MINUTE, "2026-12-14", NOW), { parts: ["back"], live: false }, "no news for a while");
  assert.deepEqual(readerDay({ day: "2026-12-13", state: "done", groups: ["quads"] }, NOW, "2026-12-14", NOW), AWAY, "yesterday's workout");
});

test("every cheer and nudge has words in both languages", () => {
  assert.equal(cheerBody("vi", "💪"), "Đang cổ vũ bạn 💪");
  assert.equal(cheerBody("en", "👏"), "Cheering you on 👏");
  for (const kind of NUDGE_KINDS) for (const lang of ["en", "vi"] as const) assert.ok(nudgeBody(lang, kind).length > 5);
  assert.equal(nudgeBody("vi", "train"), "Đến giờ tập rồi! 💪");
});

test("the notification: quiet at night, no sound for a start, gone once it's old", () => {
  const note = { kind: "training" as const, id: `friends.training.${"a".repeat(32)}`, title: "🦁 Alex", body: "Đang tập chân.", friendId: "a".repeat(32) };
  const day = apnsOf(note, false, NOW);
  assert.ok(Buffer.byteLength(day.headers!["apns-collapse-id"]) <= 64);
  assert.equal(day.headers!["apns-expiration"], String((NOW + 45 * MINUTE) / 1000));
  assert.equal(day.payload!.aps["interruption-level"], "active");
  assert.ok(!("sound" in day.payload!.aps));
  assert.deepEqual([day.payload!.push, day.payload!.route, day.payload!.friendId], ["training", "train", note.friendId]);
  const cheer = { ...note, kind: "cheer" as const };
  assert.equal(apnsOf(cheer, false, NOW).payload!.aps.sound, "default");
  const night = apnsOf(cheer, true, NOW);
  assert.ok(!("sound" in night.payload!.aps));
  assert.deepEqual([night.payload!.aps["interruption-level"], night.headers!["apns-priority"]], ["passive", "5"]);
  assert.equal(apnsOf({ ...note, kind: "nudge" }, false, NOW).payload!.route, "friends");
});
