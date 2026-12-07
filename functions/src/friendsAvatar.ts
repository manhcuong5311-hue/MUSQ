/**
 * MUSQ Friends profile photos (owner 2026-12-05: "Phần bạn bè chưa để ảnh cá
 * nhân được, thêm phần để avt riêng"): a member may set a photo of their own
 * as their Friends avatar. They and their friends see it wherever the emoji
 * circle shows; the emoji stays, for everyone else (people with a pending
 * request either way, a friend of a friend under a photo post) and while
 * the photo loads or can't be had.
 *
 * Writes go through two callables, with the same sign-in, Sign in with
 * Apple and App Check checks as friends.ts:
 * - friendsAvatarSet {imageBase64}: the photo is checked (JPEG, square,
 *   64-512 px, ≤ 300 KB; metadata stripped again, friendsAvatarRules.ts),
 *   counted (10 a UTC day in photoCounters "avatars", committed on its own,
 *   so a refused photo counts too and the moderator can't be spammed),
 *   moderated by OpenAI BEFORE anyone else can see it, stored, and made the
 *   member's photo; the one it replaces is taken back and deleted.
 * - friendsAvatarRemove {}: takes the photo down (never capped).
 * Both return {me} as friendsProfileSet does, with me.avatarPath set
 * ("friendAvatars/{id}.jpg") or null.
 *
 * Photos: Cloud Storage friendAvatars/{avatarId}.jpg, one private object
 * per photo with a new random id each time, so the path is also the
 * version and a cached photo never goes stale; written only by the server
 * (image/jpeg, "private, no-store", no download token). storage.rules lets
 * a signed-in member read one only while their own inbox holds it
 * (friendInbox/{uid}/avatars/{avatarId}). The server keeps that copy for
 * the owner and each friend (at most 51, like posts) and changes it on a
 * new photo, removal, a new friendship (friends.ts request/respond, in
 * their transaction), unfriend and block (friendsPhotos.ts cleanup jobs)
 * and account deletion (deletePhotoData), so access follows at once. The
 * app reads with its ID token, never getDownloadURL.
 *
 * Firestore (server-only unless marked readable):
 * - friendProfiles/{uid}.avatarId: the member's photo now (absent: none)
 * - friendAvatars/{avatarId}: uid, imagePath, side (px), createdAt,
 *   recipients [uid] (who holds a copy now), state "pending" | "active" |
 *   "retired", cleanupAt (pending: when an upload a call never finished is
 *   given up; retired: when it was taken down). The record is written
 *   before the file and deleted only after it, so no file outlives its
 *   record: friendsPhotoSweep deletes the copies, the file and the record
 *   of every one whose cleanupAt has passed, and clears the profile's
 *   avatarId when it still names it.
 *   To take a reported photo down by hand (friendReports.subjectAvatarPath
 *   names it): set cleanupAt (type timestamp) to the current time on
 *   friendAvatars/{id} in the Firestore console; the sweep does the rest
 *   within 10 minutes (copies, file, record, and the profile's avatarId).
 * - photoCounters/{uid}.avatars: photos set today (friendsPhotos.ts)
 * READABLE by request.auth.uid == {uid} (firestore.rules):
 * - friendInbox/{uid}/avatars/{avatarId}: AvatarCopy, one for each profile
 *   photo the member may see (their own and their friends')
 *
 * AvatarCopy {
 *   id: string (avatarId, 32 hex), authorId: string ("me" | the friend id,
 *   the friendship's id, = Friend.id), isMine: bool,
 *   imagePath: string ("friendAvatars/{id}.jpg"), side: int (px),
 *   updatedAt: Timestamp (when it was set)
 * }
 * No uid in it. The callables that return friends carry the same path:
 * friendsSync me.avatarPath, friends[].avatarPath, inbox[].fromAvatarPath;
 * friendsFeed items[].avatarPath; friendsProfileSet me.avatarPath. Requests
 * carry none (not friends yet), nor do photo posts and comments (copies
 * frozen when written): the app finds their author's photo by authorId.
 *
 * Nothing here holds Apple Health data. Profile photos are seen only by
 * the member and their friends.
 */
import { FieldValue, Timestamp, getFirestore, type DocumentData, type DocumentReference, type DocumentSnapshot, type Firestore, type Transaction } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { REGION } from "./config.js";
import { OPENAI_API_KEY } from "./openai.js";
import { Reason } from "./reasons.js";
import { pairId } from "./friendsRules.js";
import { MAX_RECIPIENTS, newId } from "./friendsPhotosRules.js";
import { AVATAR_PENDING_MS, avatarPath, isAvatarId, readAvatarPhoto } from "./friendsAvatarRules.js";
// Only used inside functions: friends.ts and friendsPhotos.ts import this
// module for their hooks, so nothing of theirs may run while it loads.
import { meOf, readProfile, requireFriendsUser } from "./friends.js";
import { firebaseStore, forEachLimited, giveBack, openAIModerator, takeUnit, type Deps, type PhotoStore } from "./friendsPhotos.js";

/** Collection names (repeated here so this module needs nothing from
 *  friends.ts or friendsPhotos.ts while it loads). */
export const ACOL = {
  avatars: "friendAvatars",
  profiles: "friendProfiles",
  friendships: "friendships",
  inbox: "friendInbox",
} as const;

/** How many photos a cleanup works on at once. */
const PARALLEL = 12;

// MARK: - Records and copies

type State = "pending" | "active" | "retired";

interface AvatarRecord {
  id: string;
  uid: string;
  imagePath: string;
  side: number;
  createdAt: Timestamp;
  recipients: string[];
  state: State;
  cleanupAt: Timestamp | null;
}

const obj = (data: unknown) => (data && typeof data === "object" ? data : {}) as Record<string, unknown>;
const strings = (v: unknown): string[] => (Array.isArray(v) ? v.filter((x): x is string => typeof x === "string" && x.length > 0) : []);

const recordRef = (db: Firestore, id: string) => db.doc(`${ACOL.avatars}/${id}`);
const profileRef = (db: Firestore, uid: string) => db.doc(`${ACOL.profiles}/${uid}`);
export const inboxAvatarRef = (db: Firestore, reader: string, id: string) => db.doc(`${ACOL.inbox}/${reader}/avatars/${id}`);

function readRecord(snap: DocumentSnapshot): AvatarRecord | undefined {
  if (!snap.exists) return undefined;
  const d = snap.data() as DocumentData;
  const cleanupAt = d.cleanupAt instanceof Timestamp ? d.cleanupAt : null;
  const state: State = d.state === "pending" || d.state === "active" || d.state === "retired" ? d.state : cleanupAt ? "retired" : "active";
  return {
    id: snap.id, uid: typeof d.uid === "string" ? d.uid : "", imagePath: typeof d.imagePath === "string" ? d.imagePath : avatarPath(snap.id),
    side: typeof d.side === "number" ? d.side : 0, createdAt: d.createdAt instanceof Timestamp ? d.createdAt : Timestamp.fromMillis(0),
    recipients: strings(d.recipients), state, cleanupAt,
  };
}

/** Live: the member's photo now, shown to its recipients. */
const isLive = (rec: AvatarRecord | undefined): rec is AvatarRecord => !!rec && rec.state === "active" && !rec.cleanupAt;

/** The photo as `reader` holds it (no uid: "me", or the friend id). */
function avatarCopy(rec: AvatarRecord, reader: string): DocumentData {
  return {
    id: rec.id,
    ...(reader === rec.uid ? { authorId: "me", isMine: true } : { authorId: pairId(reader, rec.uid), isMine: false }),
    imagePath: rec.imagePath, side: rec.side, updatedAt: rec.createdAt,
  };
}

/** Takes a photo back from every reader and marks it for deletion (in the
 *  transaction; the file and the record go after it, removeRetired or the
 *  sweep). Safe to repeat. */
function retire(db: Firestore, tx: Transaction, rec: AvatarRecord, now: number) {
  for (const r of rec.recipients) tx.delete(inboxAvatarRef(db, r, rec.id));
  tx.update(recordRef(db, rec.id), { recipients: [], state: "retired", cleanupAt: rec.cleanupAt ?? Timestamp.fromMillis(now) });
}

/** Deletes a retired photo's file, then its record. Never throws: what
 *  fails is left to friendsPhotoSweep (the record's cleanupAt). */
async function removeRetired(db: Firestore, store: PhotoStore, id: string) {
  try {
    const snap = await recordRef(db, id).get();
    const rec = readRecord(snap);
    if (!rec || rec.state !== "retired" || rec.recipients.length > 0) return;
    await store.remove(rec.imagePath);
    await snap.ref.delete();
  } catch (error) {
    logger.warn("friends avatar cleanup left for the sweep", { error: String(error) });
  }
}

/** A failed set: its file and pending record go, unless the transaction
 *  made it the member's photo after all (a commit whose answer was lost).
 *  Never throws: the sweep deletes a pending record's file at cleanupAt. */
async function abandon(store: PhotoStore, ref: DocumentReference, imagePath: string) {
  try {
    const rec = readRecord(await ref.get());
    if (rec && rec.state !== "pending") return;
    await store.remove(imagePath);
    if (rec) await ref.delete();
  } catch (error) {
    logger.warn("friends avatar upload left for the sweep", { error: String(error) });
  }
}

// MARK: - Handlers (db, uid, data, deps, now) → result

export async function avatarSet(db: Firestore, uid: string, data: unknown, deps: Deps, now = Date.now()) {
  const photo = readAvatarPhoto(obj(data).imageBase64);
  if (!(await profileRef(db, uid).get()).exists) throw new HttpsError("failed-precondition", Reason.friendProfile);
  await takeUnit(db, uid, "avatars", now);
  let flagged: boolean;
  try {
    flagged = await deps.moderate([], photo.jpeg);
  } catch (error) {
    await giveBack(db, uid, "avatars", now);
    throw error;
  }
  if (flagged) {
    logger.info("friends avatar rejected by moderation");
    throw new HttpsError("failed-precondition", Reason.avatarRejected);
  }
  const id = newId();
  const imagePath = avatarPath(id);
  const ref = recordRef(db, id);
  // The record goes first, pending: if this call dies before the
  // transaction below, the sweep deletes the file with it at cleanupAt.
  await ref.set({
    uid, imagePath, side: photo.side, createdAt: Timestamp.fromMillis(now), recipients: [], state: "pending",
    cleanupAt: Timestamp.fromMillis(now + AVATAR_PENDING_MS),
  });
  let outcome: { me: ReturnType<typeof meOf>; retired?: string; recipients: number };
  try {
    await deps.store.save(imagePath, photo.jpeg);
    outcome = await db.runTransaction(async (tx) => {
      const [profileSnap, pendingSnap] = await Promise.all([tx.get(profileRef(db, uid)), tx.get(ref)]);
      const profile = readProfile(profileSnap);
      if (!profile) throw new HttpsError("failed-precondition", Reason.friendProfile);
      const pending = readRecord(pendingSnap);
      if (!pending || pending.uid !== uid || pending.state !== "pending") throw new HttpsError("aborted", "try again");
      const old = profile.avatarId && profile.avatarId !== id ? readRecord(await tx.get(recordRef(db, profile.avatarId))) : undefined;
      const friendships = await tx.get(db.collection(ACOL.friendships).where("uids", "array-contains", uid).limit(MAX_RECIPIENTS + 10));
      const others = [...new Set(friendships.docs.flatMap((doc) => strings(doc.get("uids")).filter((u) => u !== uid)))];
      // Friends deleting their account (profile gone) don't get it.
      const profiles = others.length ? await tx.getAll(...others.map((o) => profileRef(db, o))) : [];
      const recipients = [uid, ...profiles.filter((p) => p.exists).map((p) => p.id)].slice(0, MAX_RECIPIENTS);
      const live: AvatarRecord = { ...pending, recipients, state: "active", cleanupAt: null };
      tx.update(ref, { recipients, state: "active", cleanupAt: FieldValue.delete() });
      for (const r of recipients) tx.set(inboxAvatarRef(db, r, id), avatarCopy(live, r));
      if (old) retire(db, tx, old, now);
      tx.update(profileSnap.ref, { avatarId: id });
      return { me: meOf({ ...profile, avatarId: id }), retired: old?.id, recipients: recipients.length };
    });
  } catch (error) {
    await abandon(deps.store, ref, imagePath);
    if (!(error instanceof HttpsError)) await giveBack(db, uid, "avatars", now);
    throw error;
  }
  if (outcome.retired) await removeRetired(db, deps.store, outcome.retired);
  logger.info("friends avatar set", { avatarId: id, recipients: outcome.recipients });
  return { me: outcome.me };
}

export async function avatarRemove(db: Firestore, uid: string, _data: unknown, deps: Deps, now = Date.now()) {
  const outcome = await db.runTransaction(async (tx) => {
    const snap = await tx.get(profileRef(db, uid));
    const profile = readProfile(snap);
    if (!profile) throw new HttpsError("failed-precondition", Reason.friendProfile);
    if (!profile.avatarId) return { me: meOf(profile), retired: undefined };
    const old = readRecord(await tx.get(recordRef(db, profile.avatarId)));
    if (old) retire(db, tx, old, now);
    tx.update(snap.ref, { avatarId: FieldValue.delete() });
    return { me: meOf({ ...profile, avatarId: undefined }), retired: old?.id };
  });
  if (outcome.retired) {
    await removeRetired(db, deps.store, outcome.retired);
    logger.info("friends avatar removed");
  }
  return { me: outcome.me };
}

// MARK: - Hooks (friends.ts, friendsPhotos.ts)

export interface AvatarOwner { uid: string; avatarId?: string }

/** A new friendship (friends.ts request and respond, in their
 *  transaction): reads both photo records now, since a transaction reads
 *  before it writes, and returns the writes that give each the other's
 *  photo, to run with the friendship's own writes. */
export async function prepareAvatarLink(db: Firestore, tx: Transaction, a: AvatarOwner, b: AvatarOwner): Promise<() => void> {
  const sides = [[a, b], [b, a]].filter(([owner]) => isAvatarId(owner.avatarId));
  if (sides.length === 0) return () => undefined;
  const snaps = await tx.getAll(...sides.map(([owner]) => recordRef(db, owner.avatarId!)));
  const writes: (() => void)[] = [];
  sides.forEach(([owner, reader], i) => {
    const rec = readRecord(snaps[i]);
    if (!isLive(rec) || rec.uid !== owner.uid) return;
    writes.push(() => {
      tx.set(inboxAvatarRef(db, reader.uid, rec.id), avatarCopy(rec, reader.uid));
      tx.update(snaps[i].ref, { recipients: FieldValue.arrayUnion(reader.uid) });
    });
  });
  return () => { for (const write of writes) write(); };
}

/** Unfriend or block (friendsPhotos.ts runCleanup, so friendsPhotoSweep
 *  finishes it when the call can't): each loses the other's photo. Nothing
 *  when they're friends again by then (the copies they hold are current). */
export async function unlinkAvatars(db: Firestore, a: string, b: string): Promise<void> {
  const fid = pairId(a, b);
  await db.runTransaction(async (tx) => {
    if ((await tx.get(db.doc(`${ACOL.friendships}/${fid}`))).exists) return;
    const held = (await Promise.all([a, b].map(async (reader) => {
      const snap = await tx.get(db.collection(`${ACOL.inbox}/${reader}/avatars`).where("authorId", "==", fid));
      return snap.docs.map((doc) => ({ reader, ref: doc.ref, id: doc.id }));
    }))).flat();
    if (held.length === 0) return;
    const records = await tx.getAll(...held.map((h) => recordRef(db, h.id)));
    held.forEach((h, i) => {
      tx.delete(h.ref);
      if (records[i].exists) tx.update(records[i].ref, { recipients: FieldValue.arrayRemove(h.reader) });
    });
  });
}

/** Account deletion (friendsPhotos.ts deletePhotoData, so the account job
 *  repeats it): the member's photos taken back from every reader, their
 *  files and records deleted, and their uid taken off every photo they
 *  could see. An upload still pending is left to the sweep (cleanupAt), so
 *  a call still saving its file can't leave it behind. Their own inbox goes
 *  with deletePhotoData. Call after the profile is gone. `complete`: false
 *  when the deadline stopped it (every step can be repeated). */
export async function deleteAvatarData(db: Firestore, uid: string, store: PhotoStore, deadline = Infinity): Promise<{ count: number; complete: boolean }> {
  let count = 0;
  const now = Date.now();
  const own = await db.collection(ACOL.avatars).where("uid", "==", uid).get();
  const complete = await forEachLimited(own.docs, PARALLEL, async (doc) => {
    const taken = await db.runTransaction(async (tx) => {
      const rec = readRecord(await tx.get(doc.ref));
      if (!rec || (rec.state === "pending" && (rec.cleanupAt?.toMillis() ?? 0) > now)) return undefined;
      retire(db, tx, rec, now);
      return rec;
    });
    if (!taken) return;
    await store.remove(taken.imagePath);
    await doc.ref.delete();
    count++;
  }, deadline);
  // Array removes: safe to repeat, no transaction needed.
  const seen = await db.collection(ACOL.avatars).where("recipients", "array-contains", uid).select().get();
  const writer = db.bulkWriter();
  const failures: unknown[] = [];
  for (const doc of seen.docs) {
    void writer.update(doc.ref, { recipients: FieldValue.arrayRemove(uid) }).catch((error: { code?: number }) => {
      if (error?.code !== 5) failures.push(error); // NOT_FOUND: deleted meanwhile
    });
  }
  await writer.close();
  if (failures.length > 0) throw failures[0];
  return { count, complete };
}

/** friendsPhotoSweep's part: every photo whose cleanupAt has passed
 *  (replaced, removed, an upload never finished, or set by hand to take a
 *  reported photo down): copies taken back, the profile's avatarId cleared
 *  when it still names it, then the file and the record. How many went. */
export async function sweepAvatars(db: Firestore, store: PhotoStore, now = Date.now(), deadline = Infinity): Promise<number> {
  const due = await db.collection(ACOL.avatars).where("cleanupAt", "<=", Timestamp.fromMillis(now)).limit(200).get();
  let removed = 0;
  await forEachLimited(due.docs, PARALLEL, async (doc) => {
    const rec = await db.runTransaction(async (tx) => {
      const fresh = readRecord(await tx.get(doc.ref));
      if (!fresh || !fresh.cleanupAt || fresh.cleanupAt.toMillis() > now) return undefined;
      const profile = fresh.uid ? await tx.get(profileRef(db, fresh.uid)) : undefined;
      retire(db, tx, fresh, now);
      if (profile?.exists && profile.get("avatarId") === fresh.id) tx.update(profile.ref, { avatarId: FieldValue.delete() });
      return fresh;
    });
    if (!rec) return;
    await store.remove(rec.imagePath);
    await doc.ref.delete();
    removed++;
  }, deadline);
  return removed;
}

// MARK: - Callables

type Handler = (db: Firestore, uid: string, data: unknown, deps: Deps) => Promise<unknown>;

function callable(handler: Handler, options: { secrets?: boolean; timeoutSeconds?: number } = {}) {
  return onCall({
    region: REGION, timeoutSeconds: options.timeoutSeconds ?? 30, memory: "256MiB", maxInstances: 10, concurrency: 40,
    ...(options.secrets ? { secrets: [OPENAI_API_KEY] } : {}),
  }, async (req) => {
    const uid = await requireFriendsUser(req);
    return handler(getFirestore(), uid, req.data, { store: firebaseStore(), moderate: openAIModerator });
  });
}

export const friendsAvatarSet = callable((db, uid, data, deps) => avatarSet(db, uid, data, deps), { secrets: true, timeoutSeconds: 60 });
export const friendsAvatarRemove = callable((db, uid, data, deps) => avatarRemove(db, uid, data, deps));
