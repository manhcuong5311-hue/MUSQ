/**
 * MUSQ Friends push notifications (owner 2026-12-14), through Firebase Cloud
 * Messaging: a friend started training, cheered or nudged, on phones where
 * the app isn't open. friendsPushRules.ts has who hears what, when and how
 * it reads.
 *
 * Callable (the same sign-in and App Check checks as friends.ts):
 * - friendsPushSet {fid, kinds, lang, timeZone}: this phone, by its Firebase
 *   installation id, and the kinds switched on there. No kinds (all off, or
 *   signing out) forgets the phone.
 *
 * Firestore (server-only):
 * - pushDevices/{fid}: uid, kinds, lang, timeZone, updatedAt, expireAt (+60
 *   days). Keyed by the phone, so it follows whoever signed in there last.
 *   lang is the tag the phone sent ("vi", "pt-BR"; "en" or "vi" in docs
 *   from before 2026-12-15), matched to a text table on each send.
 * - pushCounters/{uid}: announced (the last day of theirs whose workout
 *   friends were told of), day and starts (their own day and how many
 *   "training" notifications they got that day), expireAt (+3 days)
 * - pushOutbox/{auto}: emulator only, what would have gone out.
 *
 * Sending needs the app's APNs key in the Firebase console (Project settings
 * › Cloud Messaging). Without it nothing arrives and "push not sent"
 * (messaging/third-party-auth-error) is logged. A notification that can't be
 * sent never fails the call it belongs to.
 */
import { Timestamp, getFirestore, type DocumentReference, type Firestore } from "firebase-admin/firestore";
import { getMessaging, type FidMessage } from "firebase-admin/messaging";
import { logger } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { REGION, inEmulator } from "./config.js";
import { Reason } from "./reasons.js";
import { MAX_FRIENDS, type NudgeKind, type Reaction } from "./friendsRules.js";
import type { Training } from "./friendsTrainingRules.js";
import {
  DEVICE_TTL_MS, MAX_DEVICES, STARTS_PER_DAY, apnsOf, cheerBody, isQuiet, localTime, nudgeBody, readFid, readKinds, readLang,
  readTimeZone, readerDay, startBody, storedLang, type PushKind, type PushLang, type PushNote,
} from "./friendsPushRules.js";
// Only used inside functions: friends.ts imports this module for its hooks,
// so nothing of it may run while this one loads.
import { readProfile, requireFriendsUser, type Profile } from "./friends.js";

const DAY_MS = 24 * 60 * 60 * 1000;
/** The call waiting on a notification goes on without it after this. */
const SEND_WAIT_MS = 8000;

export const PCOL = {
  devices: "pushDevices",
  counters: "pushCounters",
  outbox: "pushOutbox",
  profiles: "friendProfiles",
  friendships: "friendships",
  training: "friendTraining",
} as const;

const obj = (data: unknown) => (data && typeof data === "object" ? data : {}) as Record<string, unknown>;
const ms = (t: unknown): number => (t instanceof Timestamp ? t.toMillis() : 0);

export const pushCounterRef = (db: Firestore, uid: string): DocumentReference => db.doc(`${PCOL.counters}/${uid}`);
export const COUNTER_TTL_MS = 3 * DAY_MS;

// MARK: - Phones

export async function pushSet(db: Firestore, uid: string, data: unknown, now = Date.now()) {
  const d = obj(data);
  const ref = db.doc(`${PCOL.devices}/${readFid(d.fid)}`);
  const kinds = readKinds(d.kinds);
  await db.runTransaction(async (tx) => {
    if (kinds.length === 0) {
      // Someone else may have signed in on this phone since: theirs stays.
      if ((await tx.get(ref)).get("uid") === uid) tx.delete(ref);
      return;
    }
    const [profile, mine] = await Promise.all([
      tx.get(db.doc(`${PCOL.profiles}/${uid}`)), tx.get(db.collection(PCOL.devices).where("uid", "==", uid)),
    ]);
    if (!profile.exists) throw new HttpsError("failed-precondition", Reason.friendProfile);
    const others = mine.docs.filter((doc) => doc.id !== ref.id).sort((a, b) => ms(b.get("updatedAt")) - ms(a.get("updatedAt")));
    for (const doc of others.slice(MAX_DEVICES - 1)) tx.delete(doc.ref);
    tx.set(ref, {
      uid, kinds, lang: storedLang(d.lang), timeZone: readTimeZone(d.timeZone),
      updatedAt: Timestamp.fromMillis(now), expireAt: Timestamp.fromMillis(now + DEVICE_TTL_MS),
    });
  });
  return {};
}

interface Device { ref: DocumentReference; uid: string; lang: PushLang; timeZone: string }

/** The phones of `uids` that want `kind`. */
async function devicesOf(db: Firestore, uids: string[], kind: PushKind, now: number): Promise<Device[]> {
  const chunks: string[][] = [];
  for (let i = 0; i < uids.length; i += 30) chunks.push(uids.slice(i, i + 30));
  const snaps = await Promise.all(chunks.map((chunk) => db.collection(PCOL.devices).where("uid", "in", chunk).get()));
  return snaps.flatMap((snap) => snap.docs)
    .filter((doc) => ms(doc.get("expireAt")) > now && readKinds(doc.get("kinds")).includes(kind))
    .map((doc) => ({ ref: doc.ref, uid: String(doc.get("uid")), lang: readLang(doc.get("lang")), timeZone: readTimeZone(doc.get("timeZone")) }));
}

/** deleteAccount, once the profile is gone (so no phone can register): the
 *  member's phones and counter. */
export async function deletePushData(db: Firestore, uid: string): Promise<void> {
  const devices = await db.collection(PCOL.devices).where("uid", "==", uid).select().get();
  await Promise.all([...devices.docs.map((doc) => doc.ref.delete()), pushCounterRef(db, uid).delete()]);
}

// MARK: - Sending

type PushResult = "sent" | "gone" | "failed";
type Sender = (db: Firestore, messages: FidMessage[]) => Promise<PushResult[]>;

const firebaseSender: Sender = async (_db, messages) => {
  const { responses } = await getMessaging().sendEach(messages);
  const failures: Record<string, number> = {};
  const results = responses.map((r): PushResult => {
    if (r.success) return "sent";
    const code = r.error?.code ?? "unknown";
    // The app was deleted, or the phone unregistered.
    if (code.endsWith("not-registered")) return "gone";
    failures[code] = (failures[code] ?? 0) + 1;
    return "failed";
  });
  if (Object.keys(failures).length > 0) logger.warn("push not sent", { failures });
  return results;
};

/** The emulator has no push service: the messages wait to be looked at. */
const outboxSender: Sender = async (db, messages) => {
  await Promise.all(messages.map((m) => db.collection(PCOL.outbox).add({ at: Timestamp.now(), message: JSON.stringify(m) })));
  return messages.map(() => "sent");
};

let sender: Sender | undefined;
/** Tests: what sends instead. */
export function setPushSender(value: Sender | undefined): void { sender = value; }

/** Sends one notification to each phone; the members it reached. */
async function send(db: Firestore, items: { device: Device; note: PushNote }[], now: number): Promise<Set<string>> {
  const reached = new Set<string>();
  if (items.length === 0) return reached;
  const messages = items.map(({ device, note }) => ({
    fid: device.ref.id, apns: apnsOf(note, isQuiet(localTime(now, device.timeZone).minute), now),
  }));
  const results = await (sender ?? (inEmulator() ? outboxSender : firebaseSender))(db, messages);
  const gone: DocumentReference[] = [];
  items.forEach(({ device }, i) => {
    if (results[i] === "sent") reached.add(device.uid);
    if (results[i] === "gone") gone.push(device.ref);
  });
  await Promise.all(gone.map((ref) => ref.delete()));
  return reached;
}

/** Runs a notification so that nothing about it fails or holds up the call
 *  it belongs to; `fallback` when it didn't go out. */
async function quietly<T>(what: PushKind, fallback: T, work: () => Promise<T>): Promise<T> {
  let timer: NodeJS.Timeout | undefined;
  const late = new Promise<T>((resolve) => {
    timer = setTimeout(() => { logger.warn("push slow", { what }); resolve(fallback); }, SEND_WAIT_MS);
  });
  const task = work().catch((error: unknown) => {
    logger.warn("push failed", { what, error: error instanceof Error ? error.message : String(error) });
    return fallback;
  });
  try {
    return await Promise.race([task, late]);
  } finally {
    clearTimeout(timer);
  }
}

const titleOf = (p: Profile) => `${p.emoji} ${p.displayName}`;

async function profileOf(db: Firestore, uid: string): Promise<Profile | undefined> {
  return readProfile(await db.doc(`${PCOL.profiles}/${uid}`).get());
}

// MARK: - What friends hear about

/** `uid` started the day's workout: tells each friend who wants to know,
 *  hasn't muted them and isn't asleep, STARTS_PER_DAY at most. */
export function notifyStart(db: Firestore, uid: string, training: Training, now: number): Promise<number> {
  return quietly("training", 0, async () => {
    const [me, friendships] = await Promise.all([
      profileOf(db, uid),
      db.collection(PCOL.friendships).where("uids", "array-contains", uid).limit(MAX_FRIENDS + 10).get(),
    ]);
    if (!me) return 0;
    const pairOf = new Map<string, string>();
    for (const doc of friendships.docs) {
      const other = (doc.get("uids") as string[]).find((u) => u !== uid);
      const mutedBy = doc.get("mutedBy");
      if (other && !(Array.isArray(mutedBy) && mutedBy.includes(other))) pairOf.set(other, doc.id);
    }
    const devices = (await devicesOf(db, [...pairOf.keys()], "training", now))
      .filter((device) => !isQuiet(localTime(now, device.timeZone).minute));
    const readers = [...new Set(devices.map((device) => device.uid))];
    if (readers.length === 0) return 0;
    const [counters, trainings] = await Promise.all([
      db.getAll(...readers.map((reader) => pushCounterRef(db, reader))),
      db.getAll(...readers.map((reader) => db.doc(`${PCOL.training}/${reader}`))),
    ]);
    const dayOf = new Map<string, { day: string; starts: number }>();
    const items = devices.flatMap((device) => {
      const i = readers.indexOf(device.uid);
      const { day } = localTime(now, device.timeZone);
      const starts = counters[i].get("day") === day && typeof counters[i].get("starts") === "number" ? (counters[i].get("starts") as number) : 0;
      if (starts >= STARTS_PER_DAY) return [];
      dayOf.set(device.uid, { day, starts });
      const pair = pairOf.get(device.uid)!;
      const reader = readerDay(trainings[i].data(), ms(trainings[i].get("updatedAt")), day, now);
      return [{
        device,
        note: {
          kind: "training" as const, id: `friends.training.${pair}`, friendId: pair, title: titleOf(me),
          body: startBody(device.lang, training.groups, reader),
        },
      }];
    });
    const reached = await send(db, items, now);
    await Promise.all([...reached].map((reader) => {
      const { day, starts } = dayOf.get(reader)!;
      return pushCounterRef(db, reader).set({ day, starts: starts + 1, expireAt: Timestamp.fromMillis(now + COUNTER_TTL_MS) }, { merge: true });
    }));
    return reached.size;
  });
}

/** Something a friend sent one member; whether a phone of theirs took it. */
function notifyOne(db: Firestore, from: string, to: string, note: Pick<PushNote, "kind" | "id" | "friendId">,
                   body: (lang: PushLang) => string, now: number): Promise<boolean> {
  return quietly(note.kind, false, async () => {
    const [sentBy, devices] = await Promise.all([profileOf(db, from), devicesOf(db, [to], note.kind, now)]);
    if (!sentBy) return false;
    const items = devices.map((device) => ({ device, note: { ...note, title: titleOf(sentBy), body: body(device.lang) } }));
    return (await send(db, items, now)).size > 0;
  });
}

/** One per friend in Notification Center, the latest. */
export const notifyCheer = (db: Firestore, from: string, to: string, pair: string, emoji: Reaction, now: number) =>
  notifyOne(db, from, to, { kind: "cheer", id: `friends.cheer.${pair}`, friendId: pair }, (lang) => cheerBody(lang, emoji), now);

/** The id is the one the app gives its own notification of the same nudge. */
export const notifyNudge = (db: Firestore, from: string, to: string, pair: string, nudgeId: string, kind: NudgeKind, now: number) =>
  notifyOne(db, from, to, { kind: "nudge", id: `friends.nudge.${nudgeId}`, friendId: pair }, (lang) => nudgeBody(lang, kind), now);

// MARK: - Callable

export const friendsPushSet = onCall({ region: REGION, timeoutSeconds: 20, memory: "256MiB", maxInstances: 10, concurrency: 40 }, async (req) => {
  const uid = await requireFriendsUser(req);
  return pushSet(getFirestore(), uid, req.data);
});
