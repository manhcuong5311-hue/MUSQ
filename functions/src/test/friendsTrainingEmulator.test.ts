/**
 * "Training together" (friendsTraining.ts) against the Firestore emulator:
 * who holds a copy of what, and that it all goes when sharing is turned
 * off, a friendship ends, someone blocks or an account is deleted. Skipped
 * unless FIRESTORE_EMULATOR_HOST is set; run with
 *   firebase emulators:exec --project demo-musq --only firestore,storage "node --test lib/test/friendsTrainingEmulator.test.js"
 */
import { test, before } from "node:test";
import assert from "node:assert/strict";
import { initializeApp, getApps } from "firebase-admin/app";
import { Timestamp, getFirestore, type Firestore } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/v2/https";
import * as F from "../friends.js";
import * as T from "../friendsTraining.js";
import { deleteFriendsData } from "../friendsAccount.js";
import { pairId } from "../friendsRules.js";
import { CHEERS_PER_FRIEND, TRAINING_PER_DAY } from "../friendsTrainingRules.js";

const ON = !!process.env.FIRESTORE_EMULATOR_HOST;
const NOW = Date.parse("2026-12-14T10:00:00Z");
const DAY = 86_400_000;
const run = Math.random().toString(36).slice(2, 8);
const u = (name: string) => `${name}_${run}`;
let db: Firestore;

/** Photo storage that holds nothing (account deletion asks for it). */
const store = { save: async () => undefined, remove: async () => undefined, removeAll: async () => undefined, list: async () => [] } as never;

async function reason(p: Promise<unknown>): Promise<string> {
  try { await p; } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); }
  return "ok";
}

async function member(name: string, training = true) {
  const uid = u(name);
  await F.profileSet(db, uid, { displayName: `Lifter ${name.slice(0, 8)}`, emoji: "💪", share: { training } }, NOW);
  return uid;
}

async function befriend(a: string, b: string, now = NOW) {
  const code = (await F.sync(db, b, {}, now)).me!.code;
  assert.equal((await F.request(db, a, { code }, now)).status, "sent");
  const incoming = (await F.sync(db, b, {}, now)).incoming;
  await F.respond(db, b, { requestId: incoming[0].id, accept: true }, now);
  return pairId(a, b);
}

const LIVE = {
  day: "2026-12-14", state: "training", plan: { "2026-12-14": ["quads", "glutes"], "2026-12-16": ["chest"] },
  groups: ["quads", "glutes"], exercises: ["Barbell Squat", "Leg Press"], done: ["Barbell Squat"], current: "Leg Press",
  startedAt: "2026-12-14T09:30:00Z",
};
const copy = async (reader: string, pair: string) => (await T.trainingCopyRef(db, reader, pair).get()).data();
const cheers = async (reader: string) => (await db.collection(`friendInbox/${reader}/cheers`).get()).docs.map((d) => d.data());

before(() => {
  if (!ON) return;
  if (getApps().length === 0) initializeApp({ projectId: "demo-musq" });
  db = getFirestore();
});

test("a live workout reaches every friend, with no uid and nothing private", { skip: !ON }, async () => {
  const [a, b, c, x] = [await member("a1"), await member("b1"), await member("c1", false), await member("x1")];
  const ab = await befriend(a, b);
  const ac = await befriend(a, c);
  await T.trainingSet(db, a, { ...LIVE, weight: 120 }, NOW);
  for (const [reader, pair] of [[b, ab], [c, ac]]) {
    const got = (await copy(reader, pair))!;
    assert.equal(got.friendId, pair);
    assert.deepEqual([got.state, got.current, got.done, got.plan["2026-12-16"]], ["training", "Leg Press", ["Barbell Squat"], ["chest"]]);
    assert.equal((got.startedAt as Timestamp).toMillis(), Date.parse(LIVE.startedAt));
    assert.equal((got.updatedAt as Timestamp).toMillis(), NOW);
    assert.ok((got.expireAt as Timestamp).toMillis() > NOW + 7 * DAY);
    assert.ok(!JSON.stringify(got).includes(a), "no uid leaks");
    for (const key of ["uid", "weight", "count", "countDay"]) assert.ok(!(key in got), key);
  }
  assert.equal((await db.collection(`friendInbox/${x}/training`).get()).size, 0, "strangers get nothing");
  // A later post replaces the whole copy.
  await T.trainingSet(db, a, { day: "2026-12-14", state: "done", groups: ["quads"], exercises: ["Leg Press"], done: ["Leg Press"], endedAt: "2026-12-14T10:20:00Z" }, NOW + 1_800_000);
  const later = (await copy(b, ab))!;
  assert.deepEqual([later.state, later.current, later.plan, later.exercises], ["done", null, {}, ["Leg Press"]]);
});

test("nothing is taken while the switch is off, or without a profile", { skip: !ON }, async () => {
  const off = await member("off", false);
  assert.equal(await reason(T.trainingSet(db, off, LIVE, NOW)), "failed-precondition:friends-training-off");
  assert.equal(await reason(T.trainingSet(db, u("nobody"), LIVE, NOW)), "failed-precondition:friends-profile-required");
  assert.equal((await db.doc(`friendTraining/${off}`).get()).exists, false);
});

test("turning the switch off takes everything back; other switches don't", { skip: !ON }, async () => {
  const [a, b] = [await member("a2"), await member("b2")];
  const ab = await befriend(a, b);
  await T.trainingSet(db, a, LIVE, NOW);
  await T.trainingSet(db, b, LIVE, NOW);
  // An older app saves its own switches: training stays on and shared.
  await F.profileSet(db, a, { displayName: "A", emoji: "💪", share: { workouts: false, water: false, meals: false, goal: false } }, NOW);
  assert.equal((await copy(b, ab))?.state, "training");
  const saved = await F.profileSet(db, a, { displayName: "A", emoji: "💪", share: { training: false } }, NOW);
  assert.equal(saved.me.share.training, false);
  assert.equal(await copy(b, ab), undefined);
  assert.equal((await db.doc(`friendTraining/${a}`).get()).exists, false);
  assert.equal((await copy(a, ab))?.state, "training", "the friend's own stays");
});

test("hiding today takes the day's workout out of the feed too, and nothing else", { skip: !ON }, async () => {
  const [a, b] = [await member("hide1"), await member("hide2")];
  const ab = await befriend(a, b);
  await T.trainingSet(db, a, LIVE, NOW);
  const workout = { title: "Legs", minutes: 40, sets: 12, groups: ["quads"] };
  await F.post(db, a, { events: [
    { kind: "workout", day: "2026-12-14", data: workout }, { kind: "pr", day: "2026-12-14", data: { exercise: "Leg Press", kg: 120 } },
    { kind: "water", day: "2026-12-14", data: {} }, { kind: "workout", day: "2026-12-13", data: workout },
  ] }, NOW);
  await F.post(db, b, { events: [{ kind: "workout", day: "2026-12-14", data: workout }] }, NOW);
  const seen = async (uid: string) => (await db.collection("friendEvents").where("uid", "==", uid).get()).docs
    .map((d) => `${d.get("kind")} ${d.get("day")}`).sort();
  assert.equal((await seen(a)).length, 4);
  // Off, or anything but true: the feed is left alone.
  await T.trainingSet(db, a, { ...LIVE, hidesToday: "yes" }, NOW);
  assert.equal((await seen(a)).length, 4);
  await T.trainingSet(db, a, { day: "2026-12-14", state: "none", plan: { "2026-12-16": ["chest"] }, hidesToday: true }, NOW);
  assert.deepEqual(await seen(a), ["water 2026-12-14", "workout 2026-12-13"]);
  assert.deepEqual(await seen(b), ["workout 2026-12-14"], "a friend's own stays");
  const got = (await copy(b, ab))!;
  assert.deepEqual([got.state, got.exercises, Object.keys(got.plan)], ["none", [], ["2026-12-16"]]);
  assert.ok(!("hidesToday" in got), "a friend can't tell it was hidden");
});

test("a new friendship gives each the other's copy, unless it has run out", { skip: !ON }, async () => {
  const [a, b, c] = [await member("a3"), await member("b3"), await member("c3", false)];
  await T.trainingSet(db, a, LIVE, NOW);
  const ab = await befriend(a, b);
  assert.equal((await copy(b, ab))?.state, "training");
  assert.equal(await copy(a, ab), undefined, "b shared nothing yet");
  // Asked both ways: the second request accepts, with copies too.
  const codeA = (await F.sync(db, a, {}, NOW)).me!.code;
  const codeC = (await F.sync(db, c, {}, NOW)).me!.code;
  await F.request(db, a, { code: codeC }, NOW);
  assert.equal((await F.request(db, c, { code: codeA }, NOW)).status, "accepted");
  assert.equal((await copy(c, pairId(a, c)))?.state, "training");
  const d = await member("d3");
  const ad = await befriend(a, d, NOW + 9 * DAY);
  assert.equal(await copy(d, ad), undefined, "nine days old");
});

test("unfriending and blocking take both copies and waiting cheers", { skip: !ON }, async () => {
  for (const how of ["remove", "block"] as const) {
    const [a, b, c] = [await member(`a4${how}`), await member(`b4${how}`), await member(`c4${how}`)];
    const ab = await befriend(a, b);
    const ac = await befriend(a, c);
    for (const who of [a, b, c]) await T.trainingSet(db, who, LIVE, NOW);
    await T.cheer(db, a, { friendId: ab, emoji: "🔥" }, NOW);
    await T.cheer(db, b, { friendId: ab, emoji: "👏" }, NOW);
    await T.cheer(db, c, { friendId: ac, emoji: "💪" }, NOW);
    await F[how](db, a, { friendId: ab }, NOW);
    assert.equal(await copy(a, ab), undefined);
    assert.equal(await copy(b, ab), undefined);
    assert.deepEqual(await cheers(b), []);
    assert.deepEqual((await cheers(a)).map((c2) => c2.fromId), [ac], "the other friend's stays");
    assert.equal((await copy(a, ac))?.state, "training");
    // Later posts don't reach them any more, and neither do cheers.
    await T.trainingSet(db, a, LIVE, NOW + 1000);
    assert.equal(await copy(b, ab), undefined);
    assert.equal(await reason(T.cheer(db, b, { friendId: ab, emoji: "👏" }, NOW)), "not-found:friends-not-found");
  }
});

test("a cheer arrives with the friend's id, is counted, and a mute hides it quietly", { skip: !ON }, async () => {
  const [a, b, x] = [await member("a5"), await member("b5"), await member("x5")];
  const ab = await befriend(a, b);
  assert.equal(await reason(T.cheer(db, x, { friendId: ab, emoji: "💪" }, NOW)), "not-found:friends-not-found");
  assert.equal(await reason(T.cheer(db, a, { friendId: ab, emoji: "🍕" }, NOW)), "invalid-argument:emoji invalid");
  for (let i = 0; i < CHEERS_PER_FRIEND; i++) await T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW + i);
  assert.equal(await reason(T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW)), "resource-exhausted:friends-cheer-limit");
  const got = await cheers(b);
  assert.equal(got.length, CHEERS_PER_FRIEND);
  assert.deepEqual(Object.keys(got[0]).sort(), ["createdAt", "emoji", "expireAt", "fromId", "id"]);
  assert.equal(got[0].fromId, ab);
  assert.ok(!JSON.stringify(got).includes(a), "no uid leaks");
  // The next UTC day starts over; b muted a: accepted, never delivered.
  await F.mute(db, b, { friendId: ab, muted: true });
  assert.equal(await reason(T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW + DAY)), "ok");
  assert.equal((await cheers(b)).length, CHEERS_PER_FRIEND);
});

test("a runaway app is stopped for the day", { skip: !ON }, async () => {
  const a = await member("a6");
  await T.trainingSet(db, a, LIVE, NOW);
  await db.doc(`friendTraining/${a}`).update({ count: TRAINING_PER_DAY });
  assert.equal(await reason(T.trainingSet(db, a, LIVE, NOW)), "resource-exhausted:friends-training-limit");
  assert.equal(await reason(T.trainingSet(db, a, { ...LIVE, day: "2026-12-15" }, NOW + DAY)), "ok");
});

test("deleting an account leaves no trace of it in anyone's inbox", { skip: !ON }, async () => {
  const [a, b, c] = [await member("a7"), await member("b7"), await member("c7")];
  const ab = await befriend(a, b);
  const bc = await befriend(b, c);
  for (const who of [a, b, c]) await T.trainingSet(db, who, LIVE, NOW);
  await T.cheer(db, a, { friendId: ab, emoji: "🔥" }, NOW);
  await T.cheer(db, b, { friendId: ab, emoji: "👏" }, NOW);
  await T.cheer(db, c, { friendId: bc, emoji: "💪" }, NOW);
  await deleteFriendsData(db, a, store);
  assert.equal(await copy(b, ab), undefined);
  assert.deepEqual((await cheers(b)).map((d) => d.fromId), [bc]);
  assert.equal((await copy(b, bc))?.state, "training", "others' copies stay");
  for (const path of [`friendInbox/${a}/training`, `friendInbox/${a}/cheers`]) assert.equal((await db.collection(path).get()).size, 0, path);
  for (const path of [`friendTraining/${a}`, `cheerCounters/${a}`]) assert.equal((await db.doc(path).get()).exists, false, path);
});
