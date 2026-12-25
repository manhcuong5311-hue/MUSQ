/**
 * Notifications (friendsPush.ts) against the Firestore emulator, with a
 * sender that only writes down what would go out. Skipped unless
 * FIRESTORE_EMULATOR_HOST is set (see friendsTrainingEmulator.test.ts).
 */
import { test, before, beforeEach, after } from "node:test";
import assert from "node:assert/strict";
import { initializeApp, getApps } from "firebase-admin/app";
import { getFirestore, type Firestore } from "firebase-admin/firestore";
import type { FidMessage } from "firebase-admin/messaging";
import { HttpsError } from "firebase-functions/v2/https";
import * as F from "../friends.js";
import * as P from "../friendsPush.js";
import * as T from "../friendsTraining.js";
import { deleteFriendsData } from "../friendsAccount.js";
import { pairId } from "../friendsRules.js";
import { STARTS_PER_DAY } from "../friendsPushRules.js";

const ON = !!process.env.FIRESTORE_EMULATOR_HOST;
/** 17:00 in Hanoi, 02:00 in Los Angeles. */
const NOW = Date.parse("2026-12-14T10:00:00Z");
const HOUR = 3_600_000;
const run = Math.random().toString(36).slice(2, 8);
const u = (name: string) => `${name}_${run}`;
const VN = "Asia/Ho_Chi_Minh";
let db: Firestore;
let sent: FidMessage[] = [];
let answer: "sent" | "gone" | "failed" = "sent";

const store = { save: async () => undefined, remove: async () => undefined, removeAll: async () => undefined, list: async () => [] } as never;
const fidOf = (name: string) => `fid_${name}_${run}`.padEnd(22, "0");
const bodies = () => sent.map((m) => [m.fid, (m.apns!.payload!.aps.alert as { title: string; body: string }).body]);

async function reason(p: Promise<unknown>): Promise<string> {
  try { await p; } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); }
  return "ok";
}
async function member(name: string) {
  const uid = u(name);
  await F.profileSet(db, uid, { displayName: `Lifter ${name.slice(0, 8)}`, emoji: "🦁", share: { training: true } }, NOW);
  return uid;
}
async function befriend(a: string, b: string) {
  const code = (await F.sync(db, b, {}, NOW)).me!.code;
  await F.request(db, a, { code }, NOW);
  const incoming = (await F.sync(db, b, {}, NOW)).incoming;
  await F.respond(db, b, { requestId: incoming[0].id, accept: true }, NOW);
  return pairId(a, b);
}
const phone = (uid: string, name: string, extra: object = {}) =>
  P.pushSet(db, uid, { fid: fidOf(name), kinds: ["training", "cheer", "nudge"], lang: "vi", timeZone: VN, ...extra }, NOW);
const live = (now = NOW, extra: object = {}) => ({
  day: new Date(now).toISOString().slice(0, 10), state: "training", groups: ["quads", "glutes"], exercises: ["Back Squat"], done: [], current: "Back Squat",
  startedAt: new Date(now - 60_000).toISOString(), ...extra,
});
const device = async (name: string) => (await db.doc(`pushDevices/${fidOf(name)}`).get()).data();

before(() => {
  if (!ON) return;
  if (getApps().length === 0) initializeApp({ projectId: "demo-musq" });
  db = getFirestore();
});
beforeEach(() => {
  sent = [];
  answer = "sent";
  P.setPushSender(async (_db, messages) => { sent.push(...messages); return messages.map(() => answer); });
});
after(() => P.setPushSender(undefined));

test("a phone registers, changes hands, and is forgotten only by its owner", { skip: !ON }, async () => {
  const [a, b] = [await member("reg_a"), await member("reg_b")];
  await phone(a, "p1", { kinds: ["training", "ads"], lang: "vi-VN" });
  // The tag as sent, matched to a text table on each send (2026-12-15).
  assert.deepEqual([(await device("p1"))!.uid, (await device("p1"))!.kinds, (await device("p1"))!.lang], [a, ["training"], "vi-VN"]);
  await phone(b, "p1");
  assert.equal((await device("p1"))!.uid, b, "the phone follows who signed in last");
  await phone(a, "p1", { kinds: [] });
  assert.equal((await device("p1"))!.uid, b, "a late sign-out of the earlier account changes nothing");
  await phone(b, "p1", { kinds: [] });
  assert.equal(await device("p1"), undefined);
  assert.equal(await reason(phone(u("nobody"), "p2")), "failed-precondition:friends-profile-required");
  assert.equal(await reason(P.pushSet(db, a, { fid: "../x", kinds: ["training"] }, NOW)), "invalid-argument:fid invalid");
  for (let i = 0; i < 12; i++) await P.pushSet(db, a, { fid: fidOf(`many${i}`), kinds: ["cheer"] }, NOW + i);
  const left = await db.collection("pushDevices").where("uid", "==", a).get();
  assert.equal(left.size, 10);
  assert.ok(!left.docs.some((d) => [fidOf("many0"), fidOf("many1")].includes(d.id)), "the oldest go");
});

test("a start reaches friends once a day, in their language, beside their own day", { skip: !ON }, async () => {
  const [a, same, other, en, off] = [await member("st_a"), await member("st_same"), await member("st_other"), await member("st_en"), await member("st_off")];
  const pair = await befriend(a, same);
  await befriend(a, other); await befriend(a, en); await befriend(a, off);
  await phone(a, "st_a"); await phone(same, "st_same"); await phone(other, "st_other");
  await phone(en, "st_en", { lang: "en", timeZone: "Europe/Paris" }); await phone(off, "st_off", { kinds: ["cheer"] });
  await T.trainingSet(db, same, { day: "2026-12-14", state: "none", plan: { "2026-12-14": ["hamstrings"] } }, NOW);
  await T.trainingSet(db, a, live(), NOW);
  assert.deepEqual(bodies().sort(), [
    [fidOf("st_en"), "Training legs now."],
    [fidOf("st_other"), "Đang tập chân."],
    [fidOf("st_same"), "Đang tập chân, giống bạn hôm nay."],
  ].sort());
  const toSame = sent.find((m) => m.fid === fidOf("st_same"))!;
  assert.equal((toSame.apns!.payload!.aps.alert as { title: string }).title, "🦁 Lifter st_a");
  assert.equal(toSame.apns!.headers!["apns-collapse-id"], `friends.training.${pair}`);
  assert.ok(!JSON.stringify(sent).includes(a), "no uid leaves the server");
  // The next set, the finish, a second go and the switch off and on: no more.
  sent = [];
  await T.trainingSet(db, a, live(NOW + 600_000), NOW + 600_000);
  await T.trainingSet(db, a, { ...live(), state: "done", endedAt: new Date(NOW + HOUR).toISOString() }, NOW + HOUR);
  await F.profileSet(db, a, { displayName: "Lifter st_a", emoji: "🦁", share: { training: false } }, NOW + HOUR);
  await F.profileSet(db, a, { displayName: "Lifter st_a", emoji: "🦁", share: { training: true } }, NOW + HOUR);
  await T.trainingSet(db, a, live(NOW + HOUR), NOW + HOUR);
  assert.deepEqual(bodies(), []);
  // The friend starts too, while this one is at it.
  await T.trainingSet(db, same, live(NOW + HOUR), NOW + HOUR);
  assert.deepEqual(bodies(), [[fidOf("st_a"), "Đang tập chân cùng lúc với bạn."]]);
  // Tomorrow is another workout.
  sent = [];
  await T.trainingSet(db, a, live(NOW + 24 * HOUR), NOW + 24 * HOUR);
  assert.equal(sent.length, 3);
});

test("no start at night, for a muted friend, for an old phone, or past the day's few", { skip: !ON }, async () => {
  const reader = await member("cap_reader");
  await phone(reader, "cap_reader");
  const friends: string[] = [];
  for (let i = 0; i < STARTS_PER_DAY + 1; i++) { const f = await member(`cap_${i}`); await befriend(f, reader); friends.push(f); }
  for (const f of friends) await T.trainingSet(db, f, live(), NOW);
  assert.equal(sent.length, STARTS_PER_DAY, "then no more that day");
  assert.equal((await db.doc(`pushCounters/${reader}`).get()).get("starts"), STARTS_PER_DAY);

  const [a, asleep, muted, gone] = [await member("no_a"), await member("no_sleep"), await member("no_muted"), await member("no_gone")];
  await befriend(a, asleep); const m = await befriend(a, muted); await befriend(a, gone);
  await phone(asleep, "no_sleep", { timeZone: "America/Los_Angeles" }); await phone(muted, "no_muted");
  await P.pushSet(db, gone, { fid: fidOf("no_gone"), kinds: ["training"], timeZone: VN }, NOW - 61 * 24 * HOUR);
  await F.mute(db, muted, { friendId: m, muted: true });
  sent = [];
  await T.trainingSet(db, a, live(), NOW);
  assert.deepEqual(bodies(), []);
});

test("cheers and nudges reach the phone, silently at night, and never a muted one's", { skip: !ON }, async () => {
  const [a, b, c] = [await member("ch_a"), await member("ch_b"), await member("ch_c")];
  const ab = await befriend(a, b);
  const ac = await befriend(a, c);
  await phone(b, "ch_b"); await phone(c, "ch_c", { timeZone: "America/Los_Angeles", lang: "en" });
  await T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW);
  await T.cheer(db, a, { friendId: ac, emoji: "👏" }, NOW);
  assert.deepEqual(bodies(), [[fidOf("ch_b"), "Đang cổ vũ bạn 💪"], [fidOf("ch_c"), "Cheering you on 👏"]]);
  assert.deepEqual(sent.map((m) => m.apns!.payload!.aps["interruption-level"]), ["active", "passive"]);
  sent = [];
  await F.nudge(db, a, { friendId: ab, kind: "train" }, NOW);
  assert.deepEqual(bodies(), [[fidOf("ch_b"), "Đến giờ tập rồi! 💪"]]);
  const inbox = (await F.sync(db, b, {}, NOW)).inbox;
  assert.deepEqual(inbox.map((n) => [n.kind, n.pushed]), [["train", true]]);
  assert.equal(sent[0].apns!.headers!["apns-collapse-id"], `friends.nudge.${inbox[0].id}`);
  // Nothing took it: the app says so itself when it opens.
  answer = "failed";
  await F.nudge(db, b, { friendId: ab, kind: "water" }, NOW);
  assert.deepEqual((await F.sync(db, a, {}, NOW)).inbox.map((n) => n.pushed), [false]);
  answer = "sent";
  sent = [];
  await F.mute(db, b, { friendId: ab, muted: true });
  await T.cheer(db, a, { friendId: ab, emoji: "🔥" }, NOW);
  assert.deepEqual(bodies(), []);
});

test("a phone that's gone is forgotten; a sender that fails or throws fails nothing else", { skip: !ON }, async () => {
  const [a, b] = [await member("ga_a"), await member("ga_b")];
  const ab = await befriend(a, b);
  await phone(b, "ga_b");
  P.setPushSender(async () => { throw new Error("no key"); });
  assert.equal(await reason(T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW)), "ok");
  assert.equal((await db.collection(`friendInbox/${b}/cheers`).get()).size, 1);
  assert.ok(await device("ga_b"));
  P.setPushSender(async (_db, messages) => messages.map(() => "gone"));
  await T.cheer(db, a, { friendId: ab, emoji: "💪" }, NOW);
  assert.equal(await device("ga_b"), undefined);
});

test("deleting the account forgets its phones and counter", { skip: !ON }, async () => {
  const [a, b] = [await member("del_a"), await member("del_b")];
  await befriend(a, b);
  await phone(a, "del_a"); await phone(b, "del_b");
  await T.trainingSet(db, a, live(), NOW);
  assert.ok((await db.doc(`pushCounters/${a}`).get()).exists);
  await deleteFriendsData(db, a, store);
  assert.equal(await device("del_a"), undefined);
  assert.equal((await db.doc(`pushCounters/${a}`).get()).exists, false);
  assert.ok(await device("del_b"));
  assert.equal(await reason(phone(a, "del_a")), "failed-precondition:friends-profile-required");
});
