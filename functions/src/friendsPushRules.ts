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
 * The words are in the language the phone says it uses, since the app may
 * not be running to choose them: one table per language in
 * data/pushText.json (2026-12-15), English for a language with none. In
 * each, 11 strings are the app's own too (Localizable.xcstrings): the 7
 * part names (bodyPart.*) and the 4 nudge messages
 * (FriendNudgeKind.message); pushTextCatalog.test.ts checks they still
 * match. The start and cheer sentences are only here.
 */
import { HttpsError } from "firebase-functions/v2/https";
import type { ApnsConfig } from "firebase-admin/messaging";
import type { NudgeKind, Reaction } from "./friendsRules.js";
import type { Training } from "./friendsTrainingRules.js";
import { matchLanguage } from "./input.js";
import pushText from "./data/pushText.json";

const MINUTE_MS = 60 * 1000;
const HOUR_MS = 60 * MINUTE_MS;
const DAY_MS = 24 * HOUR_MS;

export const PUSH_KINDS = ["training", "cheer", "nudge"] as const;
export type PushKind = (typeof PUSH_KINDS)[number];
/** A language with a table in data/pushText.json ("en", "vi", ...). */
export type PushLang = string;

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

/** The tag a phone registers, kept as sent when it looks like one ("vi",
 *  "pt-BR", "zh-Hant"; "_" read as "-"), else "en", and matched to a table
 *  on each send (readLang), so a table added later reaches phones without
 *  waiting for them to register again (2026-12-15). Older docs hold "en"
 *  or "vi", which read as before. */
export function storedLang(value: unknown): string {
  if (typeof value !== "string") return "en";
  const tag = value.replace(/_/g, "-");
  return /^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8}){0,3}$/.test(tag) ? tag : "en";
}

/** The table for a language tag, by the AI's rules (input.ts
 *  matchLanguage): vi-VN is vi, and pt is pt-BR once there's a pt-BR table.
 *  English for a language with no table, Simplified Chinese included. */
export const readLang = (value: unknown): PushLang => matchLanguage(value, LANGS) ?? "en";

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

/** A part's name, and "all" for five parts or more. */
type PartName = "chest" | "back" | "shoulders" | "arms" | "legs" | "abs" | "all";
/** The start sentences (startBody): the reader trains now too (live),
 *  every part named is one they train today (same), some are (shared), or
 *  none (plain); "NoParts" when the friend shares no parts. */
type StartCase = "plain" | "plainNoParts" | "live" | "liveNoParts" | "same" | "shared";

/** One language's words. Templates are whole sentences with {parts},
 *  {shared} and {emoji}, so a language can put them where it needs.
 *  `list` joins part names: the words between two, between the first ones
 *  and before the last ("A and B", "A, B, and C"), or "intl" for
 *  Intl.ListFormat in the table's language (as the app's .list format). */
export interface PushTable {
  list: { two: string; middle: string; last: string } | string;
  parts: Record<PartName, string>;
  start: Record<StartCase, string>;
  cheer: string;
  nudge: Record<NudgeKind, string>;
}

/** Typed, so the build fails when a language misses a string. */
export const PUSH_TEXT: Readonly<Record<string, PushTable>> & { readonly en: PushTable } = pushText;
const LANGS = Object.keys(PUSH_TEXT);

const tableOf = (lang: PushLang): Partial<PushTable> => (Object.hasOwn(PUSH_TEXT, lang) ? PUSH_TEXT[lang] : PUSH_TEXT.en);

/** A string of `lang`'s table, or English's when that one has none: a gap
 *  never throws or sends an empty notification. */
function word(lang: PushLang, pick: (table: Partial<PushTable>) => unknown): string {
  const own = pick(tableOf(lang));
  if (typeof own === "string" && own !== "") return own;
  const english = pick(PUSH_TEXT.en);
  return typeof english === "string" ? english : "";
}

/** A template with its {parts}, {shared} or {emoji} filled in. */
const fill = (template: string, values: Record<string, string>): string =>
  template.replace(/\{(\w+)\}/g, (whole, key: string) => (Object.hasOwn(values, key) ? values[key] : whole));

/** Names joined as `lang`'s table says. */
function joined(names: string[], lang: PushLang): string {
  const list = tableOf(lang).list;
  if (typeof list === "string") {
    try {
      return new Intl.ListFormat(lang, { type: "conjunction" }).format(names);
    } catch {
      // A tag Intl can't read: the English words between them, below.
    }
  }
  const between = (key: "two" | "middle" | "last") => word(lang, (t) => (typeof t.list === "object" ? t.list?.[key] : undefined));
  if (names.length < 2) return names.join("");
  if (names.length === 2) return `${names[0]}${between("two")}${names[1]}`;
  return `${names.slice(0, -1).join(between("middle"))}${between("last")}${names[names.length - 1]}`;
}

export function partsOf(groups: unknown): string[] {
  if (!Array.isArray(groups)) return [];
  return [...new Set(groups.flatMap((g) => (typeof g === "string" && g in PART_OF ? [PART_OF[g]] : [])))];
}

/** "chest and arms"; "full body" from five parts up, as in the app. */
export function partsText(parts: string[], lang: PushLang): string {
  const name = (part: string) => word(lang, (t) => t.parts?.[part as PartName]);
  if (parts.length >= 5) return name("all");
  return joined(parts.map(name), lang);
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
  const sentence: StartCase = reader.live ? (what ? "live" : "liveNoParts")
    : same ? "same"
    : shared.length > 0 ? "shared"
    : what ? "plain" : "plainNoParts";
  return fill(word(lang, (t) => t.start?.[sentence]), { parts: what, shared: shared.length > 0 ? partsText(shared, lang) : "" });
}

export const cheerBody = (lang: PushLang, emoji: Reaction): string => fill(word(lang, (t) => t.cheer), { emoji });

/** FriendNudgeKind.message in the app. */
export const nudgeBody = (lang: PushLang, kind: NudgeKind): string => word(lang, (t) => t.nudge?.[kind]);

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
