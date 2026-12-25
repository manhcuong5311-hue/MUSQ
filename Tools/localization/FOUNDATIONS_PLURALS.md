# Foundations: counts and plural forms (2026-12-15)

The Foundations course reads its words from the table `Foundations`, keyed
by the English text (`FT("…")` → `Foundations.text`). Vietnamese is
`GymWorkout/Localization/vi.lproj/Foundations.strings`, written by
`khoa_cho_app.py` (edit there, never the keys). English has no `.strings`:
a key is its own English.

## Counts

Every key with a count has English plural forms in
`GymWorkout/Localization/en.lproj/Foundations.stringsdict`, under the same
English key, and the screens format it with

    String.localizedStringWithFormat(FT("%d exercises"), n)

`FT` returns the stringsdict's format with its plural rules attached, and
`localizedStringWithFormat` picks the form and writes the number in the
locale's digits. Use it for any new count line too (`String(format:)` also
picks the form, but never groups digits).

The 13 count keys: `%d PARTS · %@`, `%d exercises`, `%d exercises in the
app use this move`, `%d min · %d/%d lessons`, `%d sec`, `%d/%d lessons`,
`About %d min left`, `FREE · %d LESSONS · %d MIN`, `Finish the %d free
lessons to earn it. Tips don't count.`, `LESSON %d · %d PARTS`, `Learn it in
%d seconds`, `TIP · %d PARTS`, `Ten moves behind %d exercises.`

English and Vietnamese read exactly as before: no count is 1 today (parts
4–10, 13 free lessons, clips 25–53 s, a group tile 5 or more, 270 lifts
covered), and grouping only shows from 1,000 up, which no count reaches.
Vietnamese has one form, so it needs no stringsdict.

## A new language

1. `<lang>.lproj/Foundations.strings` with every key, from the same tool.
2. Where the language has plural forms (es and pt-BR: one/other; ru, pl:
   one/few/many/other), `<lang>.lproj/Foundations.stringsdict`: copy the
   English file and translate each form. Japanese, Korean and Chinese
   need none; the `.strings` value is enough.
3. Keep the `%d` and `%@` in their order, or number them (`%2$d`). Inside
   a form, the number is that form's own argument (`%d`, or `%3$d` in a key
   with several).
4. `Tip: %@` keeps a bare `%@`: a locked tip blurs whatever stands there.
