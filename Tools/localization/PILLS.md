# Cue pills in other languages (2026-12-15)

The labels on the 3D trainer ("Keep wrists stacked") sit at hand-placed
points in `Models/SampleData.swift`. Every language shares those points, and
the layout was checked by eye in English and Vietnamese only. A longer
translation pushes its pill toward the lifter, the next pill or the buttons.

**English and Vietnamese are never changed**: their pills are drawn as they
always were, one line at their own width (`CalloutPill` in
`DesignSystem/Components.swift`, guarded by `AppLanguage.isReviewed`).

Any other language is fitted to the English pill (`PillFitter`, same file).
The cap is 1.10 × the English pill's width, at least 96 pt, and the words take
the first of:

1. one line at 12 pt;
2. one line smaller, in 0.5 pt steps down to 10.5 pt;
3. two centered lines at 12 pt (the pill grows about 7 pt up and 7 pt down);
4. too long: two lines that may shrink to 0.8. `pills.py` reports it as an error.

`pills.py` runs the same rule through CoreText (`measure_text.swift` holds a
copy of `PillFitter`: change both together).

## Before shipping a language

```
python3 Tools/localization/content.py check --lang es    # every string translated
python3 Tools/localization/pills.py check --lang es       # must exit 0
```

`check` places every pill of every lift on the iPhone 17 Pro (382×655), a
mini (355×~600) and an SE (355×~520), 74 pt shorter under a stance picker,
and compares each with English on the same phone. Errors: a label too long
for two lines; pills closer than 4 pt, a pill under the round buttons or too
big for the 8 pt margins, where English is clean; a mistake-banner title that
truncates, or an x-ray caption over two lines, where English doesn't.
Warnings: a pill on the muscle legend, a line broken inside a word.

When it flags something:

- **Shorten the flagged label first.** Most problems come from two-line
  pills, which are 14 pt taller. Shorter words that fit one line, or shrink,
  fix them.
- **Never move a label point for one language.** The point is shared: moving it
  undoes the English layout that was checked on every lift. Move one only when
  every language checks clean there, and re-check English with the lab's
  `Tools/lab/label_space_1023/check_layout.py`.
- Then look at the flagged lifts on a simulator in that language
  (`-AppleLanguages "(es)"`). CoreText on the Mac is within about 2–4 pt of
  the phone. Japanese phrase breaks and Korean word breaks may differ from it.

`check` sees rectangles only. Faces, fists, dots and leaders need
`check_layout.py`: `pills.py check --lang es --widths widths.json` writes the
language's pill widths and heights for it. The mini and SE heights are
estimates, and the legend uses each lift's own muscles, not a stance's.

Options: `--table FILE` tries a translation batch that is not merged yet (a
`.strings` file or JSON `{English: words}`); `--pills today` draws the
language as English and Vietnamese are drawn; `--bold` measures with Bold
Text; `--json OUT` writes every fit and problem.

## For translators

```
python3 Tools/localization/pills.py budget --out pill_budget.json [--lang es]
```

This gives each English label's room: `one_line_pt` and `shrunk_pt`, with
about as many Latin characters (`latin_chars`, about 6 pt each) or CJK glyphs
(`cjk_glyphs`, 10.4–11.9 pt) as fit. Put the budget into each translation
batch. Aim for one line. Shrinking is fine. Past `shrunk_pt` the pill wraps:
that's allowed, but write a terser label before accepting it. One English
label has one translation in the whole app, so it must fit every lift that
uses it.

## Numbers on 2026-12-15

| | one line | shrunk | two lines | too long | 17 Pro: new <4 pt / buttons | pills >20 pt toward the lifter |
|---|---|---|---|---|---|---|
| English | 2,474 | 0 | 0 | 0 | 0 / 0 | 0 |
| Vietnamese, as drawn | 2,474 | – | – | – | 6 / 0 | 335 (max 65 pt) |
| Vietnamese, rule as a dry run | 1,700 | 425 | 349 | 0 | 20 / 11 | 4 (max 24 pt) |

Vietnamese as drawn already has two Snatch-Grip Deadlift pills closer than
4 pt ("Cầm rộng kiểu snatch", "Thanh trên giữa bàn chân") on every phone.
In the dry run, 60 of the 69 pairs closer than 4 pt (all phones) and 19 of
the 24 pills under the buttons involve a two-line pill.
