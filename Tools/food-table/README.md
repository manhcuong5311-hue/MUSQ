# MUSQ food table tools

- `SPEC.md`: how to write a group file in `src/` (numbers, recipes, names, size words).
- `build.py`: checks the group files and compiles `FoodTable.json`, the one table the app
  (`GymWorkout/Resources/FoodTable.json`) and the meal scan server (`functions/src/data/foodTable.json`)
  read. It also makes and checks the food names in a third language (below).
- `find.py`: searches the USDA rows in `usda/`.

```
python3 -I build.py check src/vn-street-home.json   # check one group, print every item
python3 -I build.py compile                         # check all of src/, write both FoodTable.json
python3 -I build.py names-template es               # write GymWorkout/Resources/FoodNames-es.json to translate
python3 -I build.py names-check es                  # check it against the table
```

## Food names in a third language (2026-12-15)

`FoodTable.json` has each food's English and Vietnamese name and size word (`en`, `vi`), and it stays
as it is: a third language doesn't change the table or its version. Its names go in an app-only file,
one per language:

```
GymWorkout/Resources/FoodNames-<tag>.json
```

It sits flat in Resources (not in an `.lproj`), and the app target picks it up by itself. `<tag>` is
the app language exactly as `AppLanguage.tag` gives it: `es`, `pt-BR`, `ja`, `ko`, `zh-Hant`. Nothing
ships for English or Vietnamese, and none ships yet for any other language.

### The file

```json
{
  "version": 1,
  "language": "es",
  "sizes": {
    "egg": {"one": "huevo", "other": "huevos"},
    "bowl": {"one": "tazón", "other": "tazones"}
  },
  "foods": {
    "egg_boiled": {"name": "Huevo duro", "aka": ["huevo cocido"]},
    "us.hamburger": {"name": "Hamburguesa", "aka": []}
  }
}
```

- `version`: always 1. The app doesn't read any other version.
- `language`: the tag, the same as in the file's name.
- `foods`: by table id (the `id` in `FoodTable.json`).
  - `name`: the food's name in the language. It has at most 80 characters and is unique in the file,
    so names tell foods apart.
  - `aka`: other names people use, which the food search also finds. Leave the list empty when
    there are none.
- `sizes`: by the table's English size word (`size.en`, for example "egg", "bowl", "slice"). Each one
  gives the forms that follow a count in the language, by plural category:
  - `one` and `other` for most languages.
  - `other` only for Japanese, Korean and Chinese.

  A size word is one plain noun phrase: letters, spaces and hyphens, at most 20 characters, with no
  number, unit or second thing. The app writes the amount before it ("2 huevos", "½ tazón").

Anything left out, empty, or still starting with `[translate]` shows in English. A file can therefore
ship half done, and the app is never worse than English.

### How the app uses it

These are the app files involved:

- `GymWorkout/Services/FoodNames.swift` reads the file once, off the main thread.
- `GymWorkout/Services/FoodLanguage.swift` sets the food language.
- `FoodTable.swift` looks names up.

In the app:

- The **food language** (`FoodLanguage.tag`) is `vi` or `en` as always. It is another app language
  only while that language's file ships and reads, and `en` otherwise.
- **Names and size words**:
  - English and Vietnamese come from the table, exactly as before.
  - Any other language uses its file, falling back to English.
  - In an app language without a file, the food search, the meal editor and the saved meals read
    in English.
- **Search** finds a food by its name and `aka` in the language too, as well as by its English and
  Vietnamese names. The grey second line under a result shows the English name when it differs.
- **Country** beside a dish ("Japón") comes from the system in the app language, with or without a
  file. China is the String Catalog's "China", because the system says "China mainland".
- **Meal scan**: the server names foods in the app's language (`locale` is `AppLanguage.tag`). A food
  that matches a table entry by the same unit shows the file's name when there is one. Size words
  are never mixed: an English size word never sits beside a translated name. When there is no
  translated word, the amount uses the scan's own portion words or the piece count.
- **Emoji**: English and Vietnamese still read the food's name for its emoji (a banana is 🍌). Other
  languages use the table entry's emoji, then its category's, then the plate.

### Plural forms

The app picks a size word's form with `FoodLanguage.pluralCategory`, for the amounts it shows
(½, ¾, 1, 1½, 2…). `build.py` (`plural_categories`) asks for the same forms. Change both together.

| Language | Forms in the file | "one" is used for |
|---|---|---|
| English (the app's own words, not this file) | | up to 1: "¾ egg", "1 egg", "1½ eggs" |
| Spanish `es` | one, other | exactly 1: "1 huevo", "½ huevos", "2 huevos" |
| Portuguese `pt-BR` | one, other | below 2 (whole part 0 or 1): "½ ovo", "1½ ovo", "2 ovos" |
| Japanese, Korean, Chinese `ja`, `ko`, `zh-Hant` | other | never: one form for every amount |
| any other language | one, other | as English, up to 1 |

A language with more forms (Russian, Polish, Arabic) needs `pluralCategory` and `plural_categories`
extended first. Until then, the app uses its `other` form for every amount above one.

Japanese, Korean and Chinese counters follow the number with a space, as in "2 個". Check this reads
right before shipping, or ask for the amount format to change.

### Adding a language

1. Run `python3 -I build.py names-template <tag>`.
   - This writes `GymWorkout/Resources/FoodNames-<tag>.json` with every food and size word in English
     after `[translate]`.
   - Pass `--out FILE` to write it somewhere else first, so a draft doesn't ship with the next build.
   - Running it again over an existing file keeps what's translated, adds the foods the table has
     gained and drops the ones it lost.
2. Translate each word after `[translate]`, then remove the mark. Leave a food out (or keep it marked)
   to show its English name. Write names the way a menu in that country would: the dish as people
   order it, with no portion, number or brand.
3. Run `python3 -I build.py names-check <tag> [FILE]` until it shows no errors.
   - **Errors** (these stop it shipping): wrong version or language, ids the table hasn't got, empty,
     long or repeated names, size words that can't follow a count, missing or extra plural forms.
   - **Warnings**: other names that are empty or marked, a name left in English, and two size words
     sharing a form with different plurals. It also counts what is still marked or left out.
4. Run it again whenever `compile` changes the table. That way new foods get a line and removed ones
   go away.

The meal scan server doesn't read these files. It names foods itself in the app's language
(`functions/src/meal.ts`).

### Typed and spoken meals in a third language

Reading a meal from words ("2 eggs and a bowl of rice") needs the language's phrase words. Today
those are English and Vietnamese, in `FoodPhraseParser`.

`FoodLanguage.readsTypedMeals` is true for English, for Vietnamese, and for any language that ships
`GymWorkout/Resources/FoodWords-<tag>.json`. That file's format belongs to `FoodPhraseParser`. Where
`readsTypedMeals` is false, the quick log's Food tab has:

- no mic,
- no typed example meals,
- no hint that promises whole meals.

A food's name typed there still lists its matches, and English and Vietnamese are unchanged.

### Water and walk words (`QuickLogParser`)

The water and walk logs read English and Vietnamese words only in an English or Vietnamese app. In
any other app language they read digits and unit symbols only:

- `500 ml`, `1.5 l`, `16 oz`, `16 fl oz`,
- `2 km`, `1 mi`, `30 min`, `1 h`,
- `650 kcal`, `40 g`,
- `5k`, and `2 x 500 ml`,
- since 2026-12-23, those units and steps spelled out in the nine other languages, as dictation writes
  them ("30 minutos", "2公里", "5000 pas"),
- since 2026-12-24, a half after a unit ("1 hora y media", "1시간 반", "1 setengah jam") and an hour's
  bare minutes ("1 h 30", "1h30").

This way nothing is guessed from English words the member never used. To read a language's own words,
a translator would list the following for `QuickLogParser`, which has them for English and Vietnamese
today:

- **Water**:
  - words that say the phrase is about water ("agua", "beber", "vaso").
  - words allowed in plain water ("water", "still", "filtered", "drank", "a", "of"). Without these,
    "a glass of water" would read as a drink to log as food.
- **Units**:
  - millilitre, litre and ounce words ("mililitro", "litro", "onza");
  - container words with their usual size (glass or cup 250 ml, bottle 500 ml);
  - the words allowed between a container and its size ("de", "agua").
- **Walk**:
  - step words ("pasos");
  - minute and hour words ("minuto", "hora");
  - kilometre and mile words;
  - words before a time of day ("a las", "desde", "hasta");
  - words after one ("de la mañana", "pm");
  - "and" between hours and minutes.
- **Food**:
  - calorie words ("calorías");
  - gram words;
  - protein, fat and carb names;
  - "and";
  - filler words that start a meal's name ("comí", "un", "una").
- **Numbers**:
  - number words one to ten;
  - "thousand";
  - halves ("medio", "y medio");
  - simple fractions ("un cuarto");
  - "a/an" before a unit ("una hora" → 1 hour).

The Water and Walk tab examples ("Say or type “2 glasses”", "Say or type “walked 30 minutes”") are
catalog strings. Until a language has its words, translate them with a digits-and-units example such
as “500 ml” and “30 min”.
