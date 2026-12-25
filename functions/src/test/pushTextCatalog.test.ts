/**
 * Dev only: the push words the app shows too, the 7 part names
 * (bodyPart.*) and the 4 nudge messages (FriendNudgeKind.message), must be
 * its String Catalog's, in every language both have (2026-12-15). Skipped
 * where the app's sources aren't, as in a deploy.
 */
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { PUSH_TEXT, type PushTable } from "../friendsPushRules.js";

/** From lib/test/: GymWorkout/Localization/ at the repository's root. */
const CATALOG = join(__dirname, "..", "..", "..", "GymWorkout", "Localization", "Localizable.xcstrings");

/** Each shared string: its catalog key, and where pushText.json has it. */
const SHARED: [string, (table: PushTable) => string][] = [
  ["bodyPart.chest", (t) => t.parts.chest],
  ["bodyPart.back", (t) => t.parts.back],
  ["bodyPart.shoulders", (t) => t.parts.shoulders],
  ["bodyPart.arms", (t) => t.parts.arms],
  ["bodyPart.legs", (t) => t.parts.legs],
  ["bodyPart.abs", (t) => t.parts.abs],
  ["bodyPart.all", (t) => t.parts.all],
  ["Time to train! 💪", (t) => t.nudge.train],
  ["Drink some water 💧", (t) => t.nudge.water],
  ["Log your meal 🍽️", (t) => t.nudge.meal],
  ["You've got this 🔥", (t) => t.nudge.cheer],
];

interface Catalog {
  sourceLanguage: string;
  strings: Record<string, { localizations?: Record<string, { stringUnit?: { value?: string } }> }>;
}

test("the push words the app shows too are its String Catalog's", { skip: existsSync(CATALOG) ? false : "the app's String Catalog isn't here" }, (t) => {
  const catalog = JSON.parse(readFileSync(CATALOG, "utf8")) as Catalog;
  for (const [lang, table] of Object.entries(PUSH_TEXT)) {
    for (const [key, pick] of SHARED) {
      const entry = catalog.strings[key];
      assert.ok(entry, `"${key}" is no longer in the catalog`);
      // The source language's text is the key unless the entry has its own.
      const value = entry.localizations?.[lang]?.stringUnit?.value ?? (lang === catalog.sourceLanguage ? key : undefined);
      if (value === undefined && lang !== "en" && lang !== "vi") {
        t.diagnostic(`${lang}: the app has no "${key}" yet`);
        continue;
      }
      assert.equal(pick(table), value, `${lang} "${key}"`);
    }
  }
});
