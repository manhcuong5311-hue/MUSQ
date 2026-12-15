/**
 * MUSQ Friends "training together" (owner 2026-12-14: friends far apart
 * should still see when they train the same thing): the pure rules, with no
 * Firestore, for what a member's app sends about their training.
 *
 * Only what the member plans and does in MUSQ: muscle groups per day,
 * exercise names, and that a workout is going on or done. Never weights,
 * reps, places or Apple Health data: whatever else a client sends is
 * dropped here.
 */
import { HttpsError } from "firebase-functions/v2/https";
import { MUSCLE_GROUPS, isObjectionable, parseDay, readReaction, shortText, type Reaction } from "./friendsRules.js";

const DAY_MS = 24 * 60 * 60 * 1000;

/** Days of the plan one post may carry (today and the week after). */
export const PLAN_DAYS = 8;
export const MAX_EXERCISES = 30;
export const MAX_GROUPS = 12;
/** A day's updates per member: one per exercise and per start or finish is
 *  10-20, so this only stops a runaway client. */
export const TRAINING_PER_DAY = 300;
/** How long friends keep a copy that isn't refreshed. */
export const TRAINING_TTL_MS = PLAN_DAYS * DAY_MS;

export const CHEERS_PER_FRIEND = 5;
export const CHEERS_PER_DAY = 60;
export const CHEER_TTL_MS = DAY_MS;

export const TRAINING_STATES = ["none", "training", "done"] as const;
export type TrainingState = (typeof TRAINING_STATES)[number];

export interface Training {
  /** The member's own days ("yyyy-MM-dd") and the groups planned on each. */
  plan: Record<string, string[]>;
  /** The member's own day that everything below is about. */
  day: string;
  state: TrainingState;
  /** The groups and exercises of that day's workout, in its order. */
  groups: string[];
  exercises: string[];
  /** The ones of `exercises` already done. */
  done: string[];
  /** The exercise they're on, while training. */
  current: string | null;
  startedAt: number | null;
  endedAt: number | null;
}

const obj = (data: unknown) => (data && typeof data === "object" && !Array.isArray(data) ? data : {}) as Record<string, unknown>;

function readGroups(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return [...new Set(value.filter((g): g is string => typeof g === "string" && MUSCLE_GROUPS.has(g)))].slice(0, MAX_GROUPS);
}

/** Exercise names as the app's catalog spells them. The app sends only
 *  catalog names; one that reads as a link, contact details or abuse is
 *  dropped all the same. */
function readNames(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  const names = value.slice(0, MAX_EXERCISES * 2).flatMap((n) => {
    const name = shortText(n, 60);
    return name && !isObjectionable(name) ? [name] : [];
  });
  return [...new Set(names)].slice(0, MAX_EXERCISES);
}

/** A time the app sends (ISO 8601), within the last day and never ahead. */
function readTime(value: unknown, now: number): number | null {
  if (typeof value !== "string" || value.length > 40) return null;
  const t = Date.parse(value);
  if (!Number.isFinite(t) || t < now - DAY_MS) return null;
  return Math.min(t, now);
}

/** Days around now a plan may hold: the member's calendar can be a day
 *  either side of UTC's. */
function inRange(day: string, now: number): boolean {
  const t = parseDay(day);
  return t !== undefined && t >= now - 2 * DAY_MS && t <= now + (PLAN_DAYS + 1) * DAY_MS;
}

export function readTraining(value: unknown, now: number): Training {
  const d = obj(value);
  if (typeof d.day !== "string" || parseDay(d.day) === undefined) throw new HttpsError("invalid-argument", "day invalid");
  const dayMs = parseDay(d.day)!;
  if (dayMs < now - 2 * DAY_MS || dayMs > now + DAY_MS) throw new HttpsError("invalid-argument", "day invalid");

  const plan: Record<string, string[]> = {};
  for (const [day, groups] of Object.entries(obj(d.plan)).slice(0, 40)) {
    if (Object.keys(plan).length >= PLAN_DAYS) break;
    const read = readGroups(groups);
    if (read.length > 0 && inRange(day, now)) plan[day] = read;
  }

  const state = TRAINING_STATES.find((s) => s === d.state) ?? "none";
  const exercises = readNames(d.exercises);
  const done = readNames(d.done).filter((name) => exercises.includes(name));
  const current = state === "training" ? readNames([d.current])[0] ?? null : null;
  return {
    plan, day: d.day, state, groups: readGroups(d.groups), exercises, done,
    current: current !== null && exercises.includes(current) ? current : null,
    startedAt: state === "none" ? null : readTime(d.startedAt, now),
    endedAt: state === "done" ? readTime(d.endedAt, now) : null,
  };
}

/** "Hide today" is on: `day` is the member's today and nothing of it may be
 *  seen, also not in the feed. The app already leaves it out of the rest. */
export const readHides = (value: unknown): boolean => obj(value).hidesToday === true;

// MARK: - Cheers

export function readCheer(value: unknown): Reaction {
  const emoji = readReaction(value);
  if (!emoji) throw new HttpsError("invalid-argument", "emoji invalid");
  return emoji;
}

/** Whether a sender may cheer `pair` again today (their counter doc, reset
 *  each UTC day): "ok", or which limit is hit. */
export function cheerCheck(counter: { day?: unknown; total?: unknown; pairs?: unknown } | undefined, pair: string, today: string): "ok" | "pair" | "total" {
  if (!counter || counter.day !== today) return "ok";
  const sent = obj(counter.pairs)[pair];
  if (typeof sent === "number" && sent >= CHEERS_PER_FRIEND) return "pair";
  return typeof counter.total === "number" && counter.total >= CHEERS_PER_DAY ? "total" : "ok";
}
