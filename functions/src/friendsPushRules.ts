/**
 * MUSQ Friends push notifications (owner 2026-12-14: a friend's workout or
 * cheer should reach a phone that's in a pocket): the pure rules, with no
 * Firestore or Firebase Cloud Messaging, for who hears about what, when and
 * in which words.
 *
 * - training: a friend started a workout. Once a day per friend, at most
 *   STARTS_PER_DAY in all, never at night.
 * - cheer: a friend cheered (friendsCheer). At night it arrives silently.
 * - nudge: a friend nudged (friendsNudge). At night it arrives silently.
 *
 * The words are the app's own (its Localizable.xcstrings), in the language
 * the phone says it uses: the app may not be running to choose them.
 */
import { HttpsError } from "firebase-functions/v2/https";
import type { ApnsConfig } from "firebase-admin/messaging";
import type { NudgeKind, Reaction } from "./friendsRules.js";
import type { Training } from "./friendsTrainingRules.js";

const MINUTE_MS = 60 * 1000;
const HOUR_MS = 60 * MINUTE_MS;
const DAY_MS = 24 * HOUR_MS;

export const PUSH_KINDS = ["training", "cheer", "nudge"] as const;
export type PushKind = (typeof PUSH_KINDS)[number];
export type PushLang = "en" | "vi";

/** Phones per member; a new one takes the place of the one unused longest. */
export const MAX_DEVICES = 10;
/** A phone that hasn't opened MUSQ for this long gets nothing more (the app
 *  registers again every week it's used). */
export const DEVICE_TTL_MS = 60 * DAY_MS;

/** "A friend is training" notifications per member and day. */
export const STARTS_PER_DAY = 3;
/** A workout first heard of later than this after its first set (the phone
 *  was offline) is no news any more. */
export const START_WINDOW_MS = 30 * MINUTE_MS;
/** As in the app (FriendTraining.liveFor). */
const LIVE_MS = 35 * MINUTE_MS;

// MARK: - What a phone registers

/** A Firebase installation id (22 URL-safe characters today). */
export function readFid(value: unknown): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{16,64}$/.test(value)) throw new HttpsError("invalid-argument", "fid invalid");
  return value;
}

/** The kinds switched on; one this build doesn't know is dropped. */
export function readKinds(value: unknown): PushKind[] {
  return Array.isArray(value) ? PUSH_KINDS.filter((kind) => value.includes(kind)) : [];
}

export const readLang = (value: unknown): PushLang => (typeof value === "string" && /^vi\b/i.test(value) ? "vi" : "en");

/** An IANA time zone, "UTC" for one that isn't. */
export function readTimeZone(value: unknown): string {
  if (typeof value !== "string" || value.length > 64) return "UTC";
  try {
    new Intl.DateTimeFormat("en-CA", { timeZone: value });
    return value;
  } catch {
    return "UTC";
  }
}

// MARK: - When

/** The phone's own day ("yyyy-MM-dd") and minute of the day. */
export function localTime(now: number, timeZone: string): { day: string; minute: number } {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit", hourCycle: "h23",
  }).formatToParts(now);
  const part = (type: string) => parts.find((p) => p.type === type)?.value ?? "0";
  return { day: `${part("year")}-${part("month")}-${part("day")}`, minute: Number(part("hour")) * 60 + Number(part("minute")) };
}

/** 22:30 to 7:30, the app's own quiet hours until it knows how a member
 *  sleeps. Those it works out then come from Apple Health, so they stay on
 *  the phone. */
export const isQuiet = (minute: number): boolean => minute >= 22 * 60 + 30 || minute < 7 * 60 + 30;

/** Whether this post is the first friends hear of the day's workout.
 *  `announced`: the last day of theirs that was already told. */
export function startsNow(training: Training, announced: unknown, now: number): boolean {
  return training.state === "training" && announced !== training.day
    && training.startedAt !== null && now - training.startedAt <= START_WINDOW_MS;
}

// MARK: - Words

/** The app's BodyPart: what a sentence about a day names. */
const PART_OF: Record<string, string> = {
  chest: "chest", back: "back", shoulders: "shoulders", abs: "abs",
  biceps: "arms", triceps: "arms", forearms: "arms",
  glutes: "legs", quads: "legs", hamstrings: "legs", calves: "legs", adductors: "legs",
};
const PART_NAMES: Record<PushLang, Record<string, string>> = {
  en: { chest: "chest", back: "back", shoulders: "shoulders", arms: "arms", legs: "legs", abs: "abs", all: "full body" },
  vi: { chest: "ngực", back: "lưng", shoulders: "vai", arms: "tay", legs: "chân", abs: "bụng", all: "toàn thân" },
};

export function partsOf(groups: unknown): string[] {
  if (!Array.isArray(groups)) return [];
  return [...new Set(groups.flatMap((g) => (typeof g === "string" && g in PART_OF ? [PART_OF[g]] : [])))];
}

/** "chest and arms"; "full body" from five parts up, as in the app. */
export function partsText(parts: string[], lang: PushLang): string {
  const names = PART_NAMES[lang];
  if (parts.length >= 5) return names.all;
  return new Intl.ListFormat(lang, { type: "conjunction" }).format(parts.map((p) => names[p]));
}

/** What the reader trains on their own day, from what they share themself
 *  (nothing is known of someone who shares nothing), and whether they are at
 *  it right now. */
export interface ReaderDay { parts: string[]; live: boolean }

export function readerDay(stored: { plan?: unknown; day?: unknown; state?: unknown; groups?: unknown } | undefined,
                          updatedAt: number, day: string, now: number): ReaderDay {
  if (!stored) return { parts: [], live: false };
  const live = stored.state === "training" && now - updatedAt < LIVE_MS;
  const plan = (stored.plan && typeof stored.plan === "object" ? stored.plan : {}) as Record<string, unknown>;
  const worked = live || (stored.state === "done" && stored.day === day) ? partsOf(stored.groups) : [];
  return { parts: [...new Set([...worked, ...partsOf(plan[day])])], live };
}

/** "Training legs now, same as you today." */
export function startBody(lang: PushLang, groups: string[], reader: ReaderDay): string {
  const parts = partsOf(groups);
  const what = partsText(parts, lang);
  const shared = parts.filter((p) => reader.parts.includes(p));
  const same = parts.length > 0 && shared.length === parts.length;
  if (lang === "vi") {
    const doing = what ? `Đang tập ${what}` : "Đang tập";
    if (reader.live) return `${doing} cùng lúc với bạn.`;
    if (same) return `${doing}, giống bạn hôm nay.`;
    return shared.length > 0 ? `${doing}. Hôm nay bạn cũng tập ${partsText(shared, lang)}.` : `${doing}.`;
  }
  const doing = what ? `Training ${what} now` : "Training now";
  if (reader.live) return `${doing}, at the same time as you.`;
  if (same) return `${doing}, same as you today.`;
  return shared.length > 0 ? `${doing}. You train ${partsText(shared, lang)} today too.` : `${doing}.`;
}

export const cheerBody = (lang: PushLang, emoji: Reaction): string =>
  (lang === "vi" ? `Đang cổ vũ bạn ${emoji}` : `Cheering you on ${emoji}`);

/** FriendNudgeKind.message in the app. */
const NUDGE_TEXT: Record<PushLang, Record<NudgeKind, string>> = {
  en: { train: "Time to train! 💪", water: "Drink some water 💧", meal: "Log your meal 🍽️", cheer: "You've got this 🔥" },
  vi: { train: "Đến giờ tập rồi! 💪", water: "Uống nước đi nào 💧", meal: "Ghi bữa ăn nhé 🍽️", cheer: "Bạn làm được mà 🔥" },
};
export const nudgeBody = (lang: PushLang, kind: NudgeKind): string => NUDGE_TEXT[lang][kind];

// MARK: - The notification

export interface PushNote {
  kind: PushKind;
  /** The notification's id on the phone (64 bytes at most): a newer one
   *  with the same id takes the older one's place. */
  id: string;
  title: string;
  body: string;
  /** The friend it's about (Friend.id in the app). */
  friendId: string;
}

/** Where a tap opens the app (NudgeRoute): the day's friends and the cheer
 *  itself are on Train, nudges on Friends. */
const ROUTE: Record<PushKind, string> = { training: "train", cheer: "train", nudge: "friends" };
/** How long Apple keeps trying a phone that's off: a start is old news soon. */
const KEEP_MS: Record<PushKind, number> = { training: 45 * MINUTE_MS, cheer: 12 * HOUR_MS, nudge: DAY_MS };

/** A start lights up the screen without a sound; what a friend sent the
 *  member themself also plays one, except at night, when it only waits in
 *  Notification Center. */
export function apnsOf(note: PushNote, quiet: boolean, now: number): ApnsConfig {
  return {
    headers: {
      "apns-push-type": "alert",
      "apns-priority": quiet ? "5" : "10",
      "apns-expiration": String(Math.floor((now + KEEP_MS[note.kind]) / 1000)),
      "apns-collapse-id": note.id,
    },
    payload: {
      aps: {
        alert: { title: note.title, body: note.body },
        ...(note.kind === "training" || quiet ? {} : { sound: "default" }),
        threadId: "friends",
        "interruption-level": quiet ? "passive" : "active",
      },
      push: note.kind,
      route: ROUTE[note.kind],
      friendId: note.friendId,
    },
  };
}
