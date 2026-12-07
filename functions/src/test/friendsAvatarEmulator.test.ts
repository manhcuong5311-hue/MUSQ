/**
 * Profile photos against the Firestore emulator: fan-out to the member and
 * their friends, every list that carries the path, replace and remove,
 * moderation, the daily limit and failures, new friendships, unfriend and
 * block, account deletion, reports and the sweep. Photos go to an
 * in-memory store and moderation is faked. The clock is set years ahead,
 * so the other files' sweeps (which run on today's clock) never touch
 * these photos. Skipped unless FIRESTORE_EMULATOR_HOST is set; run with
 *   firebase emulators:exec --project demo-musq --only firestore "node --test lib/test/friendsAvatarEmulator.test.js"
 */
import { test, before } from "node:test";
import assert from "node:assert/strict";
import { initializeApp, getApps } from "firebase-admin/app";
import { Timestamp, getFirestore, type Firestore } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/v2/https";
import * as F from "../friends.js";
import * as P from "../friendsPhotos.js";
import * as A from "../friendsAvatar.js";
import { deleteFriendsData } from "../friendsAccount.js";
import { AVATARS_PER_DAY, newId } from "../friendsPhotosRules.js";
import { AVATAR_PENDING_MS, avatarPath } from "../friendsAvatarRules.js";
import { fakeJpeg } from "./jpegFixture.js";

const ON = !!process.env.FIRESTORE_EMULATOR_HOST;
let db: Firestore;
const NOW = Date.parse("2031-03-03T10:00:00Z");
const DAY = new Date(NOW).toISOString().slice(0, 10);
const run = Math.random().toString(36).slice(2, 8);
const u = (name: string) => `${name}_${run}`;

const objects = new Map<string, Buffer>();
let moderatedPhotos = 0;
const deps: P.Deps = {
  store: {
    async save(path, jpeg) { objects.set(path, jpeg); },
    async remove(path) { objects.delete(path); },
  },
  async moderate(texts, jpeg) {
    if (jpeg) moderatedPhotos++;
    assert.ok(!jpeg || !jpeg.toString("latin1").includes("GPS"), "moderation sees the stripped photo");
    return texts.some((t) => t.includes("[flag]"));
  },
};
const IMAGE = fakeJpeg(512, 512).toString("base64");

async function reason(p: Promise<unknown>): Promise<string> {
  try { await p; } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); }
  return "ok";
}

async function profile(uid: string) {
  return (await F.profileSet(db, uid, { displayName: `Lifter ${uid.split("_")[0]}`, emoji: "💪" }, NOW)).me;
}

async function befriend(a: string, b: string) {
  const bCode = (await F.sync(db, b, {}, NOW)).me!.code;
  await F.request(db, a, { code: bCode }, NOW);
  const incoming = (await F.sync(db, b, {}, NOW)).incoming;
  await F.respond(db, b, { requestId: incoming.find(() => true)!.id, accept: true }, NOW);
}

/** The friend id `uid` has for the friend named `name`. */
async function friendId(uid: string, name: string) {
  return (await F.sync(db, uid, {}, NOW)).friends.find((f) => f.displayName === `Lifter ${name}`)!.id;
}

async function setPhoto(uid: string, now = NOW, d: P.Deps = deps) {
  const me = (await A.avatarSet(db, uid, { imageBase64: IMAGE }, d, now)).me;
  const path = me.avatarPath!;
  const id = /^friendAvatars\/([0-9a-f]{32})\.jpg$/.exec(path)![1];
  return { me, id, path };
}

const held = (reader: string, id: string) => db.doc(`friendInbox/${reader}/avatars/${id}`).get();
const heldIds = async (reader: string) => (await db.collection(`friendInbox/${reader}/avatars`).get()).docs.map((d) => d.id).sort();
const record = (id: string) => db.doc(`friendAvatars/${id}`).get();
const recipients = async (id: string) => [...((await record(id)).get("recipients") as string[])].sort();
const ownRecords = async (uid: string) => (await db.collection("friendAvatars").where("uid", "==", uid).get()).docs;
const counter = async (uid: string) => (await db.doc(`photoCounters/${uid}`).get()).get("avatars");

/** An upload record as avatarSet writes it before saving the file. */
async function pendingUpload(uid: string, cleanupAt: number) {
  const id = newId();
  await db.doc(`friendAvatars/${id}`).set({
    uid, imagePath: avatarPath(id), side: 512, createdAt: Timestamp.fromMillis(NOW), recipients: [], state: "pending",
    cleanupAt: Timestamp.fromMillis(cleanupAt),
  });
  objects.set(avatarPath(id), fakeJpeg(512, 512, false));
  return id;
}

before(() => {
  if (!ON) return;
  if (getApps().length === 0) initializeApp({ projectId: "demo-musq" });
  db = getFirestore();
});

test("a profile photo reaches the member and their friends only, with no uid", { skip: !ON }, async () => {
  const [a, b, c, d] = [u("pa"), u("pb"), u("pc"), u("pd")];
  for (const x of [a, b, c, d]) await profile(x);
  await befriend(a, b);
  await befriend(a, c);
  const seen = moderatedPhotos;
  const { me, id, path } = await setPhoto(a);
  assert.equal(moderatedPhotos, seen + 1, "moderated before anyone sees it");
  assert.equal(path, `friendAvatars/${id}.jpg`);
  assert.equal(me.displayName, "Lifter pa");
  assert.equal(me.emoji, "💪");
  const stored = objects.get(path)!.toString("latin1");
  assert.ok(!stored.includes("GPS") && !stored.includes("APPENDED"));
  const [ca, cb, cc, cd] = await Promise.all([held(a, id), held(b, id), held(c, id), held(d, id)]);
  assert.ok(ca.exists && cb.exists && cc.exists);
  assert.equal(cd.exists, false);
  assert.equal(ca.get("authorId"), "me");
  assert.equal(ca.get("isMine"), true);
  assert.equal(cb.get("authorId"), await friendId(b, "pa"));
  assert.equal(cb.get("isMine"), false);
  assert.equal(cb.get("id"), id);
  assert.equal(cb.get("imagePath"), path);
  assert.equal(cb.get("side"), 512);
  assert.equal(cb.get("updatedAt").toMillis(), NOW);
  for (const snap of [ca, cb, cc]) for (const x of [a, b, c, d]) assert.ok(!JSON.stringify(snap.data()).includes(x), "no uid in readable docs");
  const rec = await record(id);
  assert.equal(rec.get("state"), "active");
  assert.equal(rec.get("cleanupAt"), undefined);
  assert.deepEqual(await recipients(id), [a, b, c].sort());
  assert.equal((await db.doc(`friendProfiles/${a}`).get()).get("avatarId"), id);
  // Every list that shows a friend carries the path.
  const syncA = await F.sync(db, a, {}, NOW);
  assert.equal(syncA.me!.avatarPath, path);
  const syncB = await F.sync(db, b, {}, NOW);
  assert.equal(syncB.me!.avatarPath, null);
  assert.equal(syncB.friends.find((f) => f.displayName === "Lifter pa")!.avatarPath, path);
  await F.post(db, a, { events: [{ kind: "water", day: DAY }] }, NOW);
  const items = (await F.feed(db, b, {}, NOW)).items;
  assert.equal(items.find((i) => i.friendId !== "me")!.avatarPath, path);
  await F.nudge(db, a, { friendId: await friendId(a, "pb"), kind: "cheer" }, NOW);
  assert.equal((await F.sync(db, b, {}, NOW)).inbox[0].fromAvatarPath, path);
  // Editing the profile keeps the photo.
  assert.equal((await F.profileSet(db, a, { displayName: "Lifter pa", emoji: "🔥" }, NOW)).me.avatarPath, path);
  // Requests show the emoji only: d isn't a friend yet.
  await F.request(db, d, { code: syncA.me!.code }, NOW);
  const incoming = (await F.sync(db, a, {}, NOW)).incoming;
  assert.equal(incoming.length, 1);
  assert.equal("avatarPath" in incoming[0], false);
  assert.ok(!JSON.stringify(await F.sync(db, d, {}, NOW)).includes(id));
});

test("replace and remove: the old photo leaves every reader at once, with its file", { skip: !ON }, async () => {
  const [a, b] = [u("ra"), u("rb")];
  for (const x of [a, b]) await profile(x);
  await befriend(a, b);
  const first = await setPhoto(a);
  const second = await setPhoto(a, NOW + 1000);
  assert.notEqual(second.id, first.id);
  for (const x of [a, b]) {
    assert.equal((await held(x, first.id)).exists, false);
    assert.equal((await held(x, second.id)).exists, true);
  }
  assert.equal((await record(first.id)).exists, false);
  assert.equal(objects.has(first.path), false);
  assert.ok(objects.has(second.path));
  assert.equal((await F.sync(db, b, {}, NOW)).friends[0].avatarPath, second.path);
  // Remove: never counted, safe to repeat.
  assert.equal((await A.avatarRemove(db, a, {}, deps, NOW + 2000)).me.avatarPath, null);
  for (const x of [a, b]) assert.deepEqual(await heldIds(x), []);
  assert.equal((await record(second.id)).exists, false);
  assert.equal(objects.has(second.path), false);
  assert.equal((await db.doc(`friendProfiles/${a}`).get()).get("avatarId"), undefined);
  assert.equal((await A.avatarRemove(db, a, {}, deps, NOW + 3000)).me.avatarPath, null);
  assert.equal(await counter(a), 2);
  assert.equal((await F.sync(db, b, {}, NOW)).friends[0].avatarPath, null);
  assert.equal((await ownRecords(a)).length, 0);
  assert.equal(await reason(A.avatarRemove(db, u("noprofile"), {}, deps, NOW)), "failed-precondition:friends-profile-required");
});

test("moderation, the daily limit and failures leave nothing behind", { skip: !ON }, async () => {
  const a = u("ma");
  await profile(a);
  assert.equal(await reason(A.avatarSet(db, u("noprofile"), { imageBase64: IMAGE }, deps, NOW)), "failed-precondition:friends-profile-required");
  assert.equal(await reason(A.avatarSet(db, a, { imageBase64: fakeJpeg(1080, 1350).toString("base64") }, deps, NOW)), "invalid-argument:image must be square");
  assert.equal(await reason(A.avatarSet(db, a, {}, deps, NOW)), "invalid-argument:image missing");
  assert.equal((await db.doc(`photoCounters/${a}`).get()).exists, false, "bad input isn't counted");
  // A flagged photo: refused and counted; nothing stored or shown.
  const files = objects.size;
  const flagged: P.Deps = { ...deps, moderate: async (_texts, jpeg) => !!jpeg };
  assert.equal(await reason(A.avatarSet(db, a, { imageBase64: IMAGE }, flagged, NOW)), "failed-precondition:friends-avatar-not-allowed");
  assert.equal(objects.size, files);
  assert.equal((await ownRecords(a)).length, 0);
  assert.equal(await counter(a), 1);
  // Moderation down: refused, the unit given back.
  const down: P.Deps = { ...deps, moderate: async () => { throw new HttpsError("unavailable", "ai-unavailable"); } };
  assert.equal(await reason(A.avatarSet(db, a, { imageBase64: IMAGE }, down, NOW)), "unavailable:ai-unavailable");
  assert.equal(await counter(a), 1);
  // Storage down: refused, the upload record gone, the unit given back.
  const broken: P.Deps = { ...deps, store: { ...deps.store, async save() { throw new Error("storage down"); } } };
  assert.match(await reason(A.avatarSet(db, a, { imageBase64: IMAGE }, broken, NOW)), /storage down/);
  assert.equal((await ownRecords(a)).length, 0);
  assert.equal(await counter(a), 1);
  assert.equal((await db.doc(`friendProfiles/${a}`).get()).get("avatarId"), undefined);
  // 10 a UTC day, refused ones included; only the last photo is kept.
  const paths: string[] = [];
  for (let i = 1; i < AVATARS_PER_DAY; i++) paths.push((await setPhoto(a, NOW + i)).path);
  assert.equal(await reason(A.avatarSet(db, a, { imageBase64: IMAGE }, deps, NOW + 100)), "resource-exhausted:friends-avatar-limit");
  const own = await ownRecords(a);
  assert.equal(own.length, 1);
  assert.equal(own[0].id, (await db.doc(`friendProfiles/${a}`).get()).get("avatarId"));
  assert.deepEqual(paths.filter((p) => objects.has(p)), [avatarPath(own[0].id)]);
  // A new UTC day starts over.
  assert.ok((await setPhoto(a, NOW + 86400000)).id);
});

test("an upload that ends after the account went leaves nothing", { skip: !ON }, async () => {
  const a = u("ga");
  await profile(a);
  const files = objects.size;
  const racing: P.Deps = {
    ...deps,
    store: { ...deps.store, async save(path, jpeg) { objects.set(path, jpeg); await db.doc(`friendProfiles/${a}`).delete(); } },
  };
  assert.equal(await reason(A.avatarSet(db, a, { imageBase64: IMAGE }, racing, NOW)), "failed-precondition:friends-profile-required");
  assert.equal(objects.size, files);
  assert.equal((await ownRecords(a)).length, 0);
});

test("a new friendship shares both photos; unfriend and block take them back", { skip: !ON }, async () => {
  const [a, b, c] = [u("la"), u("lb"), u("lc")];
  for (const x of [a, b, c]) await profile(x);
  const pa = await setPhoto(a);
  const pb = await setPhoto(b);
  const pc = await setPhoto(c);
  assert.deepEqual(await heldIds(a), [pa.id]);
  // Accepting a request: each gets the other's photo.
  await befriend(a, b);
  assert.deepEqual(await heldIds(a), [pa.id, pb.id].sort());
  assert.deepEqual(await heldIds(b), [pa.id, pb.id].sort());
  const fromA = await held(b, pa.id);
  assert.equal(fromA.get("authorId"), await friendId(b, "la"));
  assert.equal(fromA.get("isMine"), false);
  assert.deepEqual(await recipients(pa.id), [a, b].sort());
  // Asking each other: the second request accepts, and links too.
  const codeA = (await F.sync(db, a, {}, NOW)).me!.code;
  const codeC = (await F.sync(db, c, {}, NOW)).me!.code;
  assert.equal((await F.request(db, c, { code: codeA }, NOW)).status, "sent");
  assert.equal((await F.request(db, a, { code: codeC }, NOW)).status, "accepted");
  assert.ok((await held(a, pc.id)).exists);
  assert.ok((await held(c, pa.id)).exists);
  assert.equal((await held(c, pb.id)).exists, false, "a friend's friend sees the emoji");
  // Unfriend: each loses the other's photo at once.
  await F.remove(db, a, { friendId: await friendId(a, "lb") }, NOW);
  assert.equal((await held(a, pb.id)).exists, false);
  assert.equal((await held(b, pa.id)).exists, false);
  assert.deepEqual(await recipients(pa.id), [a, c].sort());
  assert.deepEqual(await recipients(pb.id), [b]);
  // Block: the same.
  await F.block(db, c, { friendId: await friendId(c, "la") }, NOW);
  assert.deepEqual(await heldIds(a), [pa.id]);
  assert.deepEqual(await heldIds(c), [pc.id]);
  assert.deepEqual(await recipients(pc.id), [c]);
  // Friends again: back, and a new photo reaches them too.
  const codeB = (await F.sync(db, b, {}, NOW)).me!.code;
  assert.equal((await F.request(db, a, { code: codeB }, NOW)).status, "sent");
  const incoming = (await F.sync(db, b, {}, NOW)).incoming;
  await F.respond(db, b, { requestId: incoming[0].id, accept: true }, NOW);
  assert.deepEqual(await heldIds(a), [pa.id, pb.id].sort());
  assert.deepEqual(await heldIds(b), [pa.id, pb.id].sort());
  const pb2 = await setPhoto(b, NOW + 1000);
  assert.deepEqual(await heldIds(a), [pa.id, pb2.id].sort());
  assert.equal((await held(a, pb2.id)).get("authorId"), await friendId(a, "lb"));
});

test("an unfriend the sweep finishes, and an old job for friends again", { skip: !ON }, async () => {
  const [a, b] = [u("ja"), u("jb")];
  for (const x of [a, b]) await profile(x);
  await befriend(a, b);
  const pa = await setPhoto(a);
  const pb = await setPhoto(b);
  // Friends (again) by the time the job runs: their copies stay.
  await A.unlinkAvatars(db, a, b);
  assert.ok((await held(b, pa.id)).exists);
  assert.ok((await held(a, pb.id)).exists);
  // As if friendsRemove had timed out right after its commit.
  await db.doc(`friendships/${await friendId(a, "jb")}`).delete();
  const jobRef = P.cleanupRef(db, "unlink", a, b);
  const job = P.cleanupJob("unlink", a, b, NOW);
  await jobRef.set(job);
  assert.equal(await P.settleCleanup(db, jobRef, job, deps.store, Date.now() - 1), false, "a deadline already past keeps the job");
  assert.ok((await held(b, pa.id)).exists);
  assert.equal(await P.settleCleanup(db, jobRef, job, deps.store, Date.now() + 60_000), true);
  assert.equal((await jobRef.get()).exists, false);
  assert.deepEqual(await heldIds(a), [pa.id]);
  assert.deepEqual(await heldIds(b), [pb.id]);
  assert.deepEqual(await recipients(pa.id), [a]);
  // Safe to repeat.
  await A.unlinkAvatars(db, b, a);
  assert.deepEqual(await heldIds(a), [pa.id]);
});

test("account deletion takes the photo from every friend; reports keep no path", { skip: !ON }, async () => {
  const [a, b, c] = [u("da"), u("db"), u("dc")];
  for (const x of [a, b, c]) await profile(x);
  await befriend(a, b);
  await befriend(b, c);
  const pa = await setPhoto(a);
  const pb = await setPhoto(b);
  // b reports a's photo: the report names it, for the owner.
  await F.report(db, b, { friendId: await friendId(b, "da"), reason: "inappropriate-photo" }, NOW);
  const reportRef = (await db.collection("friendReports").where("subject", "==", a).get()).docs[0].ref;
  assert.equal((await reportRef.get()).get("subjectAvatarPath"), pa.path);
  assert.equal((await reportRef.get()).get("reason"), "inappropriate photo");
  // An upload still running when the account goes (its call then fails:
  // no profile) is left to the sweep.
  const running = await pendingUpload(a, NOW + AVATAR_PENDING_MS);
  await deleteFriendsData(db, a, deps.store);
  assert.equal((await record(pa.id)).exists, false);
  assert.equal(objects.has(pa.path), false);
  assert.equal((await held(b, pa.id)).exists, false);
  assert.deepEqual(await heldIds(a), []);
  assert.deepEqual(await recipients(pb.id), [b, c].sort());
  assert.equal((await db.doc(`photoCleanups/account-${a}`).get()).exists, false);
  const about = await reportRef.get();
  assert.equal(about.get("reason"), "inappropriate photo");
  for (const field of ["subject", "subjectName", "subjectEmoji", "subjectAvatarPath"]) assert.equal(about.get(field), undefined, field);
  assert.ok((await record(running)).exists, "left for the sweep");
  await A.sweepAvatars(db, deps.store, NOW + AVATAR_PENDING_MS + 1000);
  assert.equal((await record(running)).exists, false);
  assert.equal(objects.has(avatarPath(running)), false);
  assert.equal((await ownRecords(a)).length, 0);
  // b and c carry on.
  assert.ok((await held(c, pb.id)).exists);
  assert.equal((await F.sync(db, c, {}, NOW)).friends[0].avatarPath, pb.path);
});

test("the sweep: a photo taken down by hand, and uploads that never finished", { skip: !ON }, async () => {
  const [a, b] = [u("sa"), u("sb")];
  for (const x of [a, b]) await profile(x);
  await befriend(a, b);
  const pa = await setPhoto(a);
  // Taken down by hand (the Firestore console): cleanupAt set to now.
  await db.doc(`friendAvatars/${pa.id}`).update({ cleanupAt: Timestamp.fromMillis(NOW + 1000) });
  // An upload whose call died before its transaction, and one still running.
  const stale = await pendingUpload(a, NOW - 1000);
  const fresh = await pendingUpload(a, NOW + AVATAR_PENDING_MS);
  assert.ok((await A.sweepAvatars(db, deps.store, NOW + 2000)) >= 2);
  assert.equal((await record(pa.id)).exists, false);
  assert.equal(objects.has(pa.path), false);
  for (const x of [a, b]) assert.deepEqual(await heldIds(x), []);
  assert.equal((await db.doc(`friendProfiles/${a}`).get()).get("avatarId"), undefined);
  assert.equal((await F.sync(db, b, {}, NOW)).friends[0].avatarPath, null);
  assert.equal((await record(stale)).exists, false);
  assert.equal(objects.has(avatarPath(stale)), false);
  assert.ok((await record(fresh)).exists, "a call still running keeps its upload");
  assert.ok(objects.has(avatarPath(fresh)));
  await A.sweepAvatars(db, deps.store, NOW + AVATAR_PENDING_MS + 1);
  assert.equal((await record(fresh)).exists, false);
  assert.equal(objects.has(avatarPath(fresh)), false);
  assert.equal((await ownRecords(a)).length, 0);
  // A new photo after a take-down works as usual.
  const next = await setPhoto(a, NOW + 5000);
  assert.ok((await held(b, next.id)).exists);
});
