/**
 * The Friends push words (data/pushText.json, 2026-12-15): English and
 * Vietnamese exactly as build 1.7 (2) gets them (v17Reference.ts), the same
 * placeholders in every language, a gap read as English, and a phone's
 * language tag read as before.
 */
import { test } from "node:test";
import assert from "node:assert/strict";
import { PUSH_TEXT, cheerBody, nudgeBody, partsText, readLang, startBody, storedLang, type PushTable, type ReaderDay } from "../friendsPushRules.js";
import { NUDGE_KINDS, REACTIONS } from "../friendsRules.js";
import { matchLanguage } from "../input.js";
import * as v17 from "./v17Reference.js";

const OLD: v17.PushLang[] = ["en", "vi"];
const PARTS = ["chest", "back", "shoulders", "arms", "legs", "abs"];
/** A muscle group of each part, as the app sends them. */
const GROUP: Record<string, string> = { chest: "chest", back: "back", shoulders: "shoulders", arms: "triceps", legs: "glutes", abs: "abs" };
const AWAY: ReaderDay = { parts: [], live: false };

/** Every order of every set of distinct parts: 1,957 lists. */
const orders = (left: string[]): string[][] =>
  [[], ...left.flatMap((p) => orders(left.filter((q) => q !== p)).map((rest) => [p, ...rest]))];
/** Every set of parts, in PARTS order: 64. */
const subsets = (all: string[]): string[][] => all.reduce<string[][]>((sets, p) => [...sets, ...sets.map((s) => [...s, p])], [[]]);

test("every start, cheer and nudge reads as build 1.7 (2) gets it, for every mix of parts", () => {
  const lists = orders(PARTS);
  assert.equal(lists.length, 1957);
  // The reader at it too (their parts don't count then), or each set of
  // parts they train today.
  const readers = [{ parts: PARTS, live: true }, ...subsets(PARTS).map((parts) => ({ parts, live: false }))];
  let checked = 0;
  for (const lang of OLD) {
    for (const parts of lists) {
      assert.equal(partsText(parts, lang), v17.partsText(parts, lang));
      const groups = parts.map((p) => GROUP[p]);
      for (const reader of readers) {
        assert.equal(startBody(lang, groups, reader), v17.startBody(lang, groups, reader), `${lang} ${parts} ${JSON.stringify(reader)}`);
        checked++;
      }
    }
    // Groups as the app sends them: several of one part, and ones no part has.
    for (const groups of [["quads", "glutes", "hamstrings", "calves", "adductors"], ["biceps", "triceps", "forearms", "chest"], ["neck", "cardio"], ["abs", "abs", "back"]]) {
      for (const reader of readers) assert.equal(startBody(lang, groups, reader), v17.startBody(lang, groups, reader));
    }
    for (const emoji of REACTIONS) assert.equal(cheerBody(lang, emoji), v17.cheerBody(lang, emoji));
    for (const kind of NUDGE_KINDS) assert.equal(nudgeBody(lang, kind), v17.nudgeBody(lang, kind));
  }
  assert.equal(checked, 2 * 1957 * 65);
});

test("a phone's language: kept as sent, and read at each send as before", () => {
  // What a phone sends goes out in the same words as before: the old
  // server stored readLang's answer and read it again at each send.
  const sent = [
    "en", "vi", "vi-VN", "VI", "en-US", "en-GB", "fr", "fr-CA", "de", "ja", "ko", "es", "es-419", "pt", "pt-BR", "zh-Hans", "zh-Hant", "zh-TW",
    "Base", "video", "", " vi", undefined, null, 7, "x".repeat(200), "<script>alert(1)</script>",
  ];
  // Except a language whose table came after build 1.7 (2): it reads as
  // itself. Only an app that has the language sends its tag (the app sends
  // Bundle.main.preferredLocalizations.first), so 1.7 phones never do.
  const added = Object.keys(PUSH_TEXT).filter((lang) => !(OLD as string[]).includes(lang));
  for (const tag of sent) {
    assert.equal(readLang(storedLang(tag)), matchLanguage(storedLang(tag), added) ?? v17.readLang(v17.readLang(tag)), String(tag));
  }
  // Docs stored before 2026-12-15 hold "en" or "vi".
  assert.deepEqual(["en", "vi"].map(readLang), ["en", "vi"]);
  // Stored: the tag itself when it looks like one, else "en".
  assert.deepEqual(["vi", "vi-VN", "pt-BR", "zh-Hant", "zh-Hant-TW", "es-419", "pt_BR", "en-US-POSIX"].map(storedLang),
    ["vi", "vi-VN", "pt-BR", "zh-Hant", "zh-Hant-TW", "es-419", "pt-BR", "en-US-POSIX"]);
  for (const bad of [undefined, null, 7, "", "Base", "x".repeat(200), "vi;drop", "a", "vi-", "-vi", "vi--VN", "<b>", "zh-Hant-TW-x", "vi VN", "vi-VN-a1-b2-c3"]) {
    assert.equal(storedLang(bad), "en", String(bad));
  }
  // Read: the table of the language, by the AI's rules; English when it has none.
  const has = (lang: string) => (lang in PUSH_TEXT ? lang : "en");
  assert.deepEqual(
    ["vi", "vi-VN", "vi_VN", "VI", "en", "en-AU", "fr", "video", "zh-Hans", "zh-TW", "pt", "pt-BR", "es-419", undefined, 7, "x".repeat(200), "<script>"].map(readLang),
    ["vi", "vi", "vi", "vi", "en", "en", has("fr"), "en", "en", has("zh-Hant"), has("pt-BR"), has("pt-BR"), has("es"), "en", "en", "en", "en"],
  );
  // Once those tables are in: pt is pt-BR, Taiwan's Chinese is zh-Hant, Simplified is still English.
  const later = [...Object.keys(PUSH_TEXT), "es", "pt-BR", "ja", "ko", "zh-Hant", "de", "fr", "it", "id"];
  assert.deepEqual(["pt", "pt-PT", "zh-TW", "zh-HK", "zh-Hant-TW", "zh-Hans", "zh-CN", "zh", "es-419", "ja-JP", "de-DE", "de-AT", "de-CH", "fr-FR", "fr-CA", "fr-BE", "fr-CH", "it-IT", "it-CH", "id-ID", "in", "in-ID", "ms-MY"].map((tag) => matchLanguage(tag, later) ?? "en"),
    ["pt-BR", "pt-BR", "zh-Hant", "zh-Hant", "zh-Hant", "en", "en", "en", "es", "ja", "de", "de", "de", "fr", "fr", "fr", "fr", "it", "it", "id", "id", "id", "en"]);
});

/** A table's strings by path, and the placeholders of one. */
const strings = (table: PushTable): Record<string, unknown> => ({
  cheer: table.cheer,
  ...Object.fromEntries(Object.entries(table.start ?? {}).map(([k, v]) => [`start.${k}`, v])),
  ...Object.fromEntries(Object.entries(table.nudge ?? {}).map(([k, v]) => [`nudge.${k}`, v])),
  ...Object.fromEntries(Object.entries(table.parts ?? {}).map(([k, v]) => [`parts.${k}`, v])),
});
const placeholders = (text: string) => [...text.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort();

test("every language has every string, with English's placeholders, and words between part names", () => {
  const english = strings(PUSH_TEXT.en);
  assert.deepEqual(Object.keys(PUSH_TEXT.en.nudge).sort(), [...NUDGE_KINDS].sort());
  assert.deepEqual(Object.keys(PUSH_TEXT.en.parts).sort(), [...PARTS, "all"].sort());
  // Where English has them.
  assert.deepEqual(Object.entries(english).filter(([, v]) => placeholders(String(v)).length > 0).map(([k, v]) => [k, placeholders(String(v))]), [
    ["cheer", ["emoji"]], ["start.plain", ["parts"]], ["start.live", ["parts"]], ["start.same", ["parts"]], ["start.shared", ["parts", "shared"]],
  ]);
  for (const [lang, table] of Object.entries(PUSH_TEXT)) {
    // A tag a phone sends, stored and read back as itself.
    assert.doesNotThrow(() => Intl.getCanonicalLocales(lang), lang);
    assert.equal(storedLang(lang), lang);
    assert.equal(readLang(lang), lang);
    const own = strings(table);
    assert.deepEqual(Object.keys(own).sort(), Object.keys(english).sort(), lang);
    for (const [key, value] of Object.entries(own)) {
      assert.ok(typeof value === "string" && value.trim() !== "" && value === value.trim(), `${lang} ${key}: "${value}"`);
      assert.deepEqual(placeholders(value), placeholders(String(english[key])), `${lang} ${key}`);
    }
    if (typeof table.list === "string") {
      assert.equal(table.list, "intl", lang);
    } else {
      for (const key of ["two", "middle", "last"] as const) assert.ok(typeof table.list[key] === "string" && table.list[key] !== "", `${lang} list.${key}`);
    }
  }
  // English and Vietnamese join names in their own words, as the app's
  // list format does today (with Node's, the old server's, too).
  assert.deepEqual([PUSH_TEXT.en.list, PUSH_TEXT.vi.list], [{ two: " and ", middle: ", ", last: ", and " }, { two: " và ", middle: ", ", last: " và " }]);
  for (const lang of OLD) {
    for (const n of [2, 3, 4]) {
      const names = PARTS.slice(0, n);
      assert.equal(partsText(names, lang), new Intl.ListFormat(lang, { type: "conjunction" }).format(names.map((p) => partsText([p], lang))));
    }
  }
});

test("a gap in a table reads as English and never throws; \"intl\" joins names in the table's language", () => {
  const tables = PUSH_TEXT as unknown as Record<string, unknown>;
  const english = (groups: string[], reader = AWAY) => startBody("en", groups, reader);
  try {
    tables.es = {
      list: "intl",
      parts: { chest: "pecho", back: "espalda", shoulders: "hombros", arms: "brazos", legs: "", abs: "abdomen", all: "cuerpo completo" },
      start: { plain: "Entrena {parts} ahora.", plainNoParts: "Entrena ahora." },
      cheer: "",
      nudge: { train: "¡Hora de entrenar! 💪" },
    };
    assert.equal(partsText(["chest", "back", "arms"], "es"), "pecho, espalda y brazos");
    assert.equal(startBody("es", ["chest", "biceps"], AWAY), "Entrena pecho y brazos ahora.");
    assert.equal(startBody("es", ["chest", "back", "shoulders", "abs", "quads"], AWAY), "Entrena cuerpo completo ahora.");
    // A missing name, sentence or nudge: English's.
    assert.equal(partsText(["chest", "legs"], "es"), "pecho y legs");
    assert.equal(startBody("es", ["chest"], { parts: ["chest"], live: false }), "Training pecho now, same as you today.");
    assert.equal(cheerBody("es", "🔥"), "Cheering you on 🔥");
    assert.equal(nudgeBody("es", "train"), "¡Hora de entrenar! 💪");
    assert.equal(nudgeBody("es", "water"), "Drink some water 💧");
    // A table that isn't one at all.
    tables.ko = { list: 7, parts: null, start: "x", cheer: 3 };
    assert.equal(startBody("ko", ["chest", "back", "biceps"], { parts: ["back"], live: false }), english(["chest", "back", "biceps"], { parts: ["back"], live: false }));
    assert.equal(cheerBody("ko", "👏"), "Cheering you on 👏");
    // "intl" with a tag Intl can't read: English's words between the names.
    tables["a b"] = { ...(tables.es as object), parts: PUSH_TEXT.en.parts };
    assert.equal(partsText(["chest", "back", "arms"], "a b"), "chest, back, and arms");
  } finally {
    delete tables.es;
    delete tables.ko;
    delete tables["a b"];
  }
  // A language with no table, or a name no table can have: English.
  for (const lang of ["nl", "es", "constructor", "__proto__", "toString", ""]) {
    assert.equal(startBody(lang, ["quads"], AWAY), english(["quads"]), lang);
    assert.equal(nudgeBody(lang, "meal"), "Log your meal 🍽️", lang);
    assert.equal(cheerBody(lang, "❤️"), "Cheering you on ❤️", lang);
  }
});
