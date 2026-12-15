/**
 * MUSQ Friends "training together" (owner 2026-12-14): a member who turned
 * "My plan and live workouts" on (share.training, off until they choose)
 * shows their friends which muscle groups they train on the coming days,
 * today's exercises, and when they are training now. The friends' apps put
 * their avatar on the same day, muscle group or exercise, live.
 *
 * Callables (the same sign-in and App Check checks as friends.ts):
 * - friendsTrainingSet {plan, day, state, groups, exercises, done, current,
 *   startedAt, endedAt, hidesToday}: replaces what friends see. Refused
 *   while the switch is off. friendsTrainingRules.ts says what is kept;
 *   there is no field for weights, reps or places. With hidesToday, the
 *   feed items about that day's workout go as well.
 * - friendsCheer {friendId, emoji}: one of the feed's four reactions,
 *   popping up on the friend's screen (5 a friend, 60 in all, per UTC day).
 *   Someone who muted the sender never gets it, and the sender never knows.
 * The first post of a day's workout and each cheer also go out as a
 * notification, for a friend whose app isn't open (friendsPush.ts).
 *
 * Firestore (server-only unless marked readable):
 * - friendTraining/{uid}: the member's Training as last sent, uid,
 *   updatedAt, expireAt (+8 days), countDay and count (updates that UTC day).
 *   Absent while the switch is off.
 * - cheerCounters/{uid}: day (UTC), total, pairs {friend id: n}, expireAt
 * READABLE by request.auth.uid == {uid} (firestore.rules):
 * - friendInbox/{uid}/training/{friend id}: TrainingCopy of one friend
 * - friendInbox/{uid}/cheers/{id}: {id, fromId (friend id), emoji,
 *   createdAt, expireAt (+1 day)}
 *
 * A copy's id is the friendship's id (= Friend.id in the app), so it carries
 * no uid and unfriending deletes it in the same batch as the friendship. A
 * new friendship copies both ways in its own transaction.
 */
import { Timestamp, getFirestore, type DocumentData, type DocumentReference, type Firestore, type Transaction } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { REGION } from "./config.js";
import { Reason } from "./reasons.js";
import { EVENT_SHARE, MAX_FRIENDS, pairId, readId, utcDay, type EventKind } from "./friendsRules.js";
import {
  CHEER_TTL_MS, TRAINING_PER_DAY, TRAINING_TTL_MS, cheerCheck, readCheer, readHides, readTraining, type Training,
} from "./friendsTrainingRules.js";
import { startsNow } from "./friendsPushRules.js";
// Only used inside functions: friends.ts imports these modules for its
// hooks, so nothing of them may run while this one loads.
import { COUNTER_TTL_MS, notifyCheer, notifyStart, pushCounterRef } from "./friendsPush.js";
import { readProfile, requireFriendsUser } from "./friends.js";

const DAY_MS = 24 * 60 * 60 * 1000;

export const TCOL = {
  training: "friendTraining",
  counters: "cheerCounters",
  profiles: "friendProfiles",
  friendships: "friendships",
  inbox: "friendInbox",
  events: "friendEvents",
} as const;

const obj = (data: unknown) => (data && typeof data === "object" ? data : {}) as Record<string, unknown>;
const ms = (t: unknown): number => (t instanceof Timestamp ? t.toMillis() : 0);
const stamp = (t: number | null) => (t === null ? null : Timestamp.fromMillis(t));

const trainingRef = (db: Firestore, uid: string) => db.doc(`${TCOL.training}/${uid}`);
/** Where `reader` holds the copy of the friend behind `pair`. */
export const trainingCopyRef = (db: Firestore, reader: string, pair: string) => db.doc(`${TCOL.inbox}/${reader}/training/${pair}`);
const cheersOf = (db: Firestore, reader: string) => db.collection(`${TCOL.inbox}/${reader}/cheers`);

const friendshipsOf = (db: Firestore, uid: string) =>
  db.collection(TCOL.friendships).where("uids", "array-contains", uid).limit(MAX_FRIENDS + 10);
const otherOf = (uids: unknown, uid: string): string | undefined =>
  Array.isArray(uids) ? uids.find((u): u is string => typeof u === "string" && u !== uid) : undefined;

function fields(training: Training, now: number): DocumentData {
  return {
    ...training, startedAt: stamp(training.startedAt), endedAt: stamp(training.endedAt),
    updatedAt: Timestamp.fromMillis(now), expireAt: Timestamp.fromMillis(now + TRAINING_TTL_MS),
  };
}

/** What a friend reads: the stored training without the uid or counters. */
function copyOf(stored: DocumentData, pair: string): DocumentData {
  const { uid: _uid, countDay: _day, count: _count, ...rest } = stored;
  return { ...rest, friendId: pair };
}

// MARK: - Handlers

export async function trainingSet(db: Firestore, uid: string, data: unknown, now = Date.now()) {
  const training = readTraining(data, now);
  const today = utcDay(now);
  const begins = await db.runTransaction(async (tx) => {
    const ref = trainingRef(db, uid);
    const [profileSnap, current, friendships, pushCounter] = await Promise.all([
      tx.get(db.doc(`${TCOL.profiles}/${uid}`)), tx.get(ref), tx.get(friendshipsOf(db, uid)), tx.get(pushCounterRef(db, uid)),
    ]);
    const profile = readProfile(profileSnap);
    if (!profile) throw new HttpsError("failed-precondition", Reason.friendProfile);
    if (!profile.share.training) throw new HttpsError("failed-precondition", Reason.trainingOff);
    const count = current.get("countDay") === today && typeof current.get("count") === "number" ? (current.get("count") as number) : 0;
    if (count >= TRAINING_PER_DAY) throw new HttpsError("resource-exhausted", Reason.trainingLimit);
    const stored = { ...fields(training, now), uid, countDay: today, count: count + 1 };
    tx.set(ref, stored);
    for (const doc of friendships.docs) {
      const other = otherOf(doc.get("uids"), uid);
      if (other) tx.set(trainingCopyRef(db, other, doc.id), copyOf(stored, doc.id));
    }
    // Kept apart from the training, which the switch takes away: off and on
    // again doesn't tell friends twice.
    const starts = startsNow(training, pushCounter.get("announced"), now);
    if (starts) tx.set(pushCounter.ref, { announced: training.day, expireAt: Timestamp.fromMillis(now + COUNTER_TTL_MS) }, { merge: true });
    return starts;
  });
  if (readHides(data)) await deleteWorkoutEvents(db, uid, training.day);
  if (begins) await notifyStart(db, uid, training, now);
  return {};
}

/** The day's workout, records and streak in the feed; its water and meals
 *  stay, they have switches of their own. */
async function deleteWorkoutEvents(db: Firestore, uid: string, day: string): Promise<void> {
  const snap = await db.collection(TCOL.events).where("uid", "==", uid).where("day", "==", day).select("kind").get();
  await Promise.all(snap.docs.filter((doc) => EVENT_SHARE[doc.get("kind") as EventKind] === "workouts").map((doc) => doc.ref.delete()));
}

export async function cheer(db: Firestore, uid: string, data: unknown, now = Date.now()) {
  const d = obj(data);
  const id = readId(d.friendId, "friendId");
  const emoji = readCheer(d.emoji);
  const today = utcDay(now);
  const reader = await db.runTransaction(async (tx) => {
    const [friendship, counterSnap] = await Promise.all([
      tx.get(db.doc(`${TCOL.friendships}/${id}`)), tx.get(db.doc(`${TCOL.counters}/${uid}`)),
    ]);
    const uids = friendship.get("uids");
    const other = Array.isArray(uids) && uids.includes(uid) ? otherOf(uids, uid) : undefined;
    if (!friendship.exists || !other) throw new HttpsError("not-found", Reason.friendNotFound);
    // Gone (deleting their account): nothing more goes to them.
    if (!(await tx.get(db.doc(`${TCOL.profiles}/${other}`))).exists) throw new HttpsError("not-found", Reason.friendNotFound);
    const counter = counterSnap.data();
    const check = cheerCheck(counter, id, today);
    if (check !== "ok") throw new HttpsError("resource-exhausted", Reason.cheerLimit);
    const sameDay = counter?.day === today;
    const pairs = sameDay ? obj(counter?.pairs) : {};
    tx.set(counterSnap.ref, {
      day: today,
      total: (sameDay && typeof counter?.total === "number" ? counter.total : 0) + 1,
      pairs: { ...pairs, [id]: (typeof pairs[id] === "number" ? (pairs[id] as number) : 0) + 1 },
      expireAt: Timestamp.fromMillis(now + 2 * DAY_MS),
    });
    // Muted: counted and accepted, never delivered, so muting never shows.
    const mutedBy = friendship.get("mutedBy");
    if (Array.isArray(mutedBy) && mutedBy.includes(other)) return undefined;
    const ref = cheersOf(db, other).doc();
    tx.set(ref, {
      id: ref.id, fromId: id, emoji, createdAt: Timestamp.fromMillis(now), expireAt: Timestamp.fromMillis(now + CHEER_TTL_MS),
    });
    return other;
  });
  if (reader) await notifyCheer(db, uid, reader, id, emoji, now);
  return {};
}

// MARK: - Hooks (friends.ts, friendsAccount.ts)

/** A new friendship: reads both members' training in the transaction (call
 *  it before any write) and returns what gives each the other's copy. */
export async function prepareTrainingLink(db: Firestore, tx: Transaction, a: string, b: string, now: number): Promise<() => void> {
  const [ofA, ofB] = await Promise.all([tx.get(trainingRef(db, a)), tx.get(trainingRef(db, b))]);
  const pair = pairId(a, b);
  return () => {
    for (const [snap, reader] of [[ofA, b], [ofB, a]] as const) {
      const stored = snap.data();
      if (stored && ms(stored.expireAt) > now) tx.set(trainingCopyRef(db, reader, pair), copyOf(stored, pair));
    }
  };
}

/** What goes with a friendship when it ends (unfriend, block): both copies
 *  and the cheers waiting either way. For the batch that deletes it. */
export async function trainingBetween(db: Firestore, a: string, b: string): Promise<DocumentReference[]> {
  const pair = pairId(a, b);
  const cheers = await Promise.all([a, b].map((reader) => cheersOf(db, reader).where("fromId", "==", pair).select().get()));
  return [trainingCopyRef(db, a, pair), trainingCopyRef(db, b, pair), ...cheers.flatMap((snap) => snap.docs.map((doc) => doc.ref))];
}

/** Takes back all a member shared here (the switch turned off, or their
 *  account going): every friend's copy, then the record. */
export async function dropTraining(db: Firestore, uid: string): Promise<void> {
  await db.runTransaction(async (tx) => {
    const friendships = await tx.get(friendshipsOf(db, uid));
    for (const doc of friendships.docs) {
      const other = otherOf(doc.get("uids"), uid);
      if (other) tx.delete(trainingCopyRef(db, other, doc.id));
    }
    tx.delete(trainingRef(db, uid));
  });
}

/** deleteAccount, after the member's friendships are gone (so no friend's
 *  app can write to them any more): the copies and cheers they held, and
 *  their cheer counter. */
export async function deleteTrainingInbox(db: Firestore, uid: string): Promise<number> {
  const [copies, cheers] = await Promise.all([
    db.collection(`${TCOL.inbox}/${uid}/training`).select().get(), cheersOf(db, uid).select().get(),
  ]);
  const writer = db.bulkWriter();
  const failures: unknown[] = [];
  for (const doc of [...copies.docs, ...cheers.docs]) void writer.delete(doc.ref).catch((error: unknown) => failures.push(error));
  void writer.delete(db.doc(`${TCOL.counters}/${uid}`)).catch((error: unknown) => failures.push(error));
  await writer.close();
  if (failures.length > 0) throw failures[0];
  return copies.size + cheers.size;
}

/** The cheers a member sent that still wait in their friends' inboxes
 *  (deleteAccount, while the friendships are still there). */
export async function deleteSentCheers(db: Firestore, uid: string): Promise<void> {
  const friendships = await friendshipsOf(db, uid).get();
  await Promise.all(friendships.docs.map(async (doc) => {
    const other = otherOf(doc.get("uids"), uid);
    if (!other) return;
    const sent = await cheersOf(db, other).where("fromId", "==", doc.id).select().get();
    await Promise.all(sent.docs.map((d) => d.ref.delete()));
  }));
}

// MARK: - Callables

type Handler = (db: Firestore, uid: string, data: unknown) => Promise<unknown>;

function callable(handler: Handler) {
  return onCall({ region: REGION, timeoutSeconds: 20, memory: "256MiB", maxInstances: 10, concurrency: 40 }, async (req) => {
    const uid = await requireFriendsUser(req);
    return handler(getFirestore(), uid, req.data);
  });
}

export const friendsTrainingSet = callable(trainingSet);
export const friendsCheer = callable(cheer);
