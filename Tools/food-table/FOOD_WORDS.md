# Typed and spoken meals in another language: FoodWords files

`FoodPhraseParser` reads a meal from words, typed or said: "2 eggs and a bowl of rice", "hai quả
trứng và một bát cơm". English and Vietnamese have their words in code (`PhraseLexicon`), and those
never change for a new language. Any other app language reads its meals from one app-only file
(2026-12-15):

```
GymWorkout/Resources/FoodWords-<tag>.json
```

It sits flat in Resources (not in an `.lproj`), and the app target picks it up by itself. `<tag>` is
the app language exactly as `AppLanguage.tag` gives it: `es`, `pt-BR`, `ja`, `ko`, `zh-Hant`. Start
from `FoodWords-template.json` beside this file: it has every key with English examples.

## What a file turns on

A file that reads turns typed and spoken meals on for its language:

- `FoodPhraseParser.supportsLanguage(tag)` becomes true.
- `FoodLanguage.readsTypedMeals` becomes true, so the quick log's Food tab gets its mic, its typed
  examples and its hint that promises whole meals.

So ship a file only once its words are written and its `tests` pass. Don't ship a draft. Without a
file, the language reads meals as English, exactly as before.

A file reads only when both of these hold:

- `"version"` is `1`.
- `"language"` is the tag in its file name.

A copied template (`"language": "<tag>"`) or another language's file never reads. A key the app can't
read counts as empty, and the rest still reads. A debug build prints why a file didn't read.

## How a phrase is read

In a language with a file, a phrase is read with these words:

- The file's words (all the keys below).
- Digits, fractions (`1/2`, `½`) and the unit symbols every language writes: `g`, `gr`, `kg`, `ml`,
  `cl`, `dl`, `l`, `cc`, `oz`, `lb`, `lbs`, `kcal`, `kcals`, `cal`, `cals`. CJK unit signs (`㎏`,
  `㎖`, `㎉`) read as their letters.
- The food table's names in the language (`FoodNames-<tag>.json`, see `README.md`). They rank first.
- The table's English names.
- The table's other names (`aka`), except those that read as Vietnamese. Vietnamese words like "mi",
  "de" and "con" are everyday words in other languages.

Case doesn't matter, and accents don't either unless `marksMatter` is true: "platano" finds
"plátano". The Vietnamese tone rules and word-order guesses never run on another language.

## The keys

Every list is a list of words or phrases of a few words ("un par", "y media"). Write each word in
every form a member types: singular and plural, and both genders.

### The language

| Key | What it says | Example |
| --- | --- | --- |
| `headFirst` | The word a food's name is about comes first ("arroz con pollo"). `false`: last ("fried rice", "鶏の唐揚げ", "삶은 달걀"). | `true` for es, pt, fr; `false` for ja, ko, zh |
| `segment` | Written without spaces. Runs of Han and kana are split into words (below). | `true` for ja, zh |
| `marksMatter` | Accents tell words apart, so "papá" isn't "papa". Leave `false` unless they really do. | `false` |
| `particles` | Endings glued onto a word (Korean). See below. | `["을", "를", "랑"]` |
| `elisions` | Words cut short before an apostrophe (French). See below. | fr `["d’", "l’", "j’", "qu’"]` |
| `speechLocales` | The dictation locales the words were written for, best first. VoiceInput doesn't use them yet: the mic follows the app language. | `["es-ES", "es-MX"]` |

### Amounts

| Key | What it says | Example (es) |
| --- | --- | --- |
| `units` | Unit words by family. The family decides how a food is counted (list below). | `{"glass": ["vaso", "vasos", "taza", "tazas"]}` |
| `unitsBeforeNumber` | Units said before their number. They must be in `units` too. | ja `["大さじ", "小さじ"]` ("大さじ2") |
| `unitsAfterFood` | Units said after their food with no number, one of them. They must be in `units` too. See below. | id `["semangkuk", "sepiring", "sebutir"]` ("bakso semangkuk") |
| `countAfter` | A count in words right after its food, with no unit. Always so where `headFirst` is `false`. See below. | id `true` ("telur dua") |
| `weights` | Weight and volume words and their grams. ml counts as grams. | `{"gramo": 1, "kilo": 1000, "litro": 1000}` |
| `numbers` | Number words and their values, and phrases of a few words. | `{"dos": 2, "veintidós": 22, "cien": 100, "un par": 2, "media docena": 6}` |
| `multipliers` | Words that multiply the number before them. Alone they count once ("docena": 12). | `{"mil": 1000, "docena": 12, "docenas": 12}` |
| `numberJoiners` | Words inside a number, never "and" there. | `["y"]` ("treinta y dos") |
| `fractions` | Words that divide the number before them, by their denominator. Alone they count one part. | `{"medio": 2, "media": 2, "tercio": 3, "cuarto": 4, "cuartos": 4}` |
| `halfAfter` | Half more after a number or a unit. | `["y medio", "y media"]`; ja `["半"]` |
| `links` | Between an amount and its food, like English "of". | `["de", "del"]` ("200 g de arroz") |
| `inNames` | Between two numbers of a name, like "3 in 1". | `["en"]` ("café 3 en 1") |
| `kcal` | Energy words. The symbols above always read. | `["caloría", "calorías"]` |
| `protein`, `fat`, `carbs` | Macro words ("40 g de proteína"). | `["proteína", "proteínas"]` |

Unit families: `bowl`, `plate`, `serving`, `glass` (cups and mugs too), `handful`, `tbsp`, `tsp`,
`spoon`, `pot`, `pan`, `basket` (amounts); `fruit`, `piece`, `slice`, `roll`, `skewer`, `stick`, `can`,
`bottle`, `box`, `pack`, `bar`, `ball`, `loaf`, `tuber`, `ear`, `whole`, `chunk`, `jar`, `shaker`,
`segment`, `pair`, `bunch`, `block`, `scoop`, `shot`, `fillet`, `wedge` (counted). A word may sit in
two families of the same kind. "杯" in `bowl` and in `glass` fits rice by the bowl and milk by the
glass.

### Numbers in words

Each word's value comes from the file. A number is read word by word:

- A value word adds to what's before it when it fits under that number's last place: "treinta" | "dos"
  is 32, "doscientos" | "cincuenta" is 250. "dos" | "tres" is two numbers.
- A multiplier multiplies everything before it while that's smaller ("ciento veinte" | "mil" is 120,000;
  "二" | "十" is 20). Otherwise it multiplies only the last value word ("一万" | "二" | "千" is 12,000).
- A joiner inside a number (`numberJoiners`) joins only before a word that fits. "veinte y treinta"
  stays two numbers, and its "y" is "and".
- A fraction word divides: "tres cuartos" is 0.75, "un cuarto" 0.25, "medio" alone 0.5.
- A half after: "dos y medio" is 2.5, "una docena y media" 18, "1個半" 1.5.

So list the words a language builds numbers from, not every number. Some languages write a compound
number as one word: Korean "열두" (12) or Spanish "veintidós". List those whole: `"열두": 12`.

### Joining and leaving out

| Key | What it says | Example (es) |
| --- | --- | --- |
| `and` | Joins two foods. | `["y", "e", "más", "o", "luego"]` |
| `with` | Joins a dish's parts. When the words together are exactly a name, it's one dish ("café con leche"). | `["con"]` |
| `verbs` | Eating and drinking. Mid-phrase, they start another food. | `["comí", "tomé", "bebí"]` |
| `negations.verb` | Before a verb, leaves out what follows. | `["no", "nunca"]` ("no comí arroz") |
| `negations.alone` | Leaves out what follows by itself. Write it after "and" too, or that "and" stays in the name of the food before it. | `["me salté"]`; de `["keine", "und keine"]` |
| `negations.meal` | Leaves out a meal word right after it. | `["sin"]` ("sin desayuno") |
| `negations.after` | After the food, leaves out what came before it, back to the last "and", "but" or verb. | ja `["食べなかった"]`; ko `["안 먹었어"]` |
| `negatedVerbs` | The verbs `negations.verb` takes. | `["comí", "comer"]` |
| `meals` | The meals `negations.meal` leaves out. | `["desayuno", "almuerzo", "cena"]` |
| `contrasts` | Where what wasn't eaten ends. | `["pero", "sino"]` |
| `leadJoiners` | Joiners that are only fillers at the start of a phrase. | `["y luego"]` |
| `modifiers` | Words that only change a dish, which its name may not have. Before them is enough for a match. | `["sin", "extra", "poco"]` ("café sin azúcar") |

### Words around the food

| Key | What it says | Example (es) |
| --- | --- | --- |
| `fillers` | Who ate, when, about how much: never the food. | `["yo", "hoy", "ayer", "de", "un poco de", "más o menos"]` |
| `stopwords` | Left out of every name and phrase before they're compared. | `["de", "con", "y", "a", "el", "la"]` |
| `dateWords` | After these, a number is a date. | `["día"]` |
| `dayParts` | After a number said at a time. | `["de la mañana", "de la tarde"]` |
| `timeUnits`, `hourUnits` | After a number, a time or a duration, and the hour of a time. | `["h", "hora", "horas", "min"]`, `["h", "hora"]` |
| `timeBefore` | Before a number, a time of day. | `["a las", "sobre las"]` |
| `currencies` | After a number, money. | `["euro", "euros", "pesos"]` |

Verbs, negated verbs, meals, contrasts, date words, day parts and time words count as fillers too, as
in English. Put the word that links a time to a food in `fillers` too, as English has "of".

An everyday word that the table has as an English other name goes in `fillers` too: Indonesian "mandi"
(a bath, "habis mandi") is an other name of the rice dish. Alone it's no food then, and a name with
it still reads ("nasi mandi").

### Matching names

| Key | What it says | Example (es) |
| --- | --- | --- |
| `plurals` | Plural endings and their singular ones, `[plural, singular]`. English's (-s, -es, -ies) are tried too on words in plain Latin letters. | `[["es", ""], ["s", ""], ["ces", "z"]]` |
| `synonyms` | An everyday word the names say another way. | `{"jugo": "zumo"}` |
| `spellings` | A word written another way, read as the names write it before anything else. | ja `{"ごはん": "ご飯", "たまご": "卵"}` |
| `plainWords` | Words that say a food is the plain kind. Among equal matches, the name with nothing else wins ("huevo" is "Huevo cocido"). | `["cocido", "natural", "entero", "blanco"]` |
| `friedWords` | Words of a fried, battered or crispy food. | `["frito", "frita", "rebozado"]` |
| `usual` | What a bare word usually means, by table id, where the table has several equals. | `{"café": "black_coffee"}` |
| `compoundEnds` | Ends of words written together that say what the food is. See below. | de `["Brötchen", "Semmel", "Bier"]` |

### Japanese and Chinese (`segment`)

A run of Han and kana is split into words before it's read, the longest known word first. Known words
are these:

- the table's names in the language, split once by the system's tokenizer for the language,
- and every word of this file.

A one-character word ("と", "个") counts only between known words or at the run's ends, so it never
cuts an unknown word apart. What no known word covers goes to the system's tokenizer. So list the
language's short words: counters ("個", "本", "杯"), particles as `fillers` ("を", "は"), and joiners
("と", "や"). A number in Han characters is read character by character ("二十三": "二", "十", "三"):
list the digits in `numbers` and "十", "百", "千", "万" in `multipliers`. Names whose food word comes
last ("ゆで卵") are matched head last, so set `headFirst` to `false`.

### Korean particles (`particles`)

Korean writes spaces but glues particles on ("밥을", "우유랑"). A particle comes off only when what's
before it is a word the parser knows and the whole word isn't one. "오이" (cucumber) stays whole.
Counts glued together ("두개", "한공기") come apart into their number and unit. A particle is a filler,
or a joiner when `and` lists it too ("랑", "와", "과", "하고").

### French elisions (`elisions`)

French glues a word cut short onto the next with an apostrophe: "d’eau", "l’huile", "qu’un". The
names write them apart ("Jus d’orange" is "jus", "d", "orange"), so a typed word comes apart the same
way when what's before its apostrophe is in `elisions`: "un pot d’houmous" reads as "un pot d houmous".
Write each with or without its apostrophe ("d’" or "d"), and put the ones that are only fillers in
`stopwords` or `fillers` too ("d", "l"). Either apostrophe reads (’ and '). The file's own phrases come
apart the same way: "j’ai pas" is "j", "ai", "pas". A word not listed keeps its apostrophe out and stays
whole ("aujourd’hui").

### Compounds (`compoundEnds`)

German writes a compound as one word: "Käsebrötchen", "Leberkässemmel", "Weißbier". The names can't
have them all, so a word that ends in one of `compoundEnds`, with three letters or more before it,
reads as its longest such end: "Käsebrötchen" as "Brötchen", "Leberkässemmeln" as "Semmeln". It never
does for a word a name has outside its parentheses ("Milchbrötchen", "Apfelsaft" keep their own foods),
nor for a word of this file ("Abendbrot"). Write every form, singular and plural.

List only ends that say what the food is, and that read well alone: "Brötchen", "Bier", "Wurst". Leave
out ends a word only looks like ("Käse": Leberkäse is no cheese), and ends whose word alone finds the
wrong kind ("Salat": Kartoffelsalat isn't a green salad). A non-food word with a listed end reads as that
food ("Hinweis" as "Eis"), so check the list against everyday words.

### Counts after the food (`countAfter`, `unitsAfterFood`)

Where the food's word comes last (`headFirst` false), a number word that ends a food is its count:
"사과 하나". Where it comes first, a number word after food words stays in the name ("arroz tres
delicias"), unless `countAfter` is `true`: Indonesian says "telur dua" (two eggs). Then a number word
right after a food word, where the food ends (the phrase ends, or "and" or a word that's no food comes
next), is the count: "telur dua", "kurma dua belas", "telurnya dua" ("-nya" comes off by `plurals`).
After a filler or a time word it isn't ("telur jam dua"), and a food word after it keeps it in the name
("nasi goreng dua telur"). Digits after a food ("telur 2") and a number with its unit ("telur dua
butir") read in every language.

`unitsAfterFood` reads a unit after its food the way one before it reads ("semangkuk bakso"): "bakso
semangkuk", "nasinya sepiring", where the food ends as above. List only words that say one of the unit
(Indonesian "se-": "semangkuk", "sebutir"). Leave out bare units that make a name after a food: "teh
botol" (bottled tea) and "susu kotak" (boxed milk) are foods.

### Tests

```json
"tests": [
  {"phrase": "dos huevos y un plátano", "foods": [{"id": "egg_boiled", "count": 2}, {"id": "banana", "count": 1}]},
  {"phrase": "200 g de arroz", "foods": [{"id": "vn.com_trang", "grams": 200}]}
]
```

Each test is a phrase and the foods it must give, in order. `id` is the table id; `count`, `grams`,
`kcal` and `name` (the food's words as read, "Kaffee" of "ein Kaffee und keine Milch") are checked when
given. In a debug build, `FoodPhraseParser.checkWords("<tag>")` returns what
failed, nothing when all held. Write tests for the language's numbers, units, joiners and negations
before shipping.

## Limits

- Like English, a half said after a food isn't read: "un plátano y medio" is one banana.
- A time said in words needs a day part after it ("a las ocho de la mañana"). Digits always read
  ("a las 8"). English is the same.
- Simplified and Traditional Chinese characters are different words. A `zh-Hans` file needs names
  written in Simplified.
- English and Vietnamese never read a file, even one named `FoodWords-en.json` or `FoodWords-vi.json`.
