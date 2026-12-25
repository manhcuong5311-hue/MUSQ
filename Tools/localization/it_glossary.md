# Italian (it) style and glossary (2026-12-20)

Rules every Italian string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`it.lproj/Content.strings`),
the Foundations course (`it.lproj/Foundations.strings` plus
`it.lproj/Foundations.stringsdict` for its 13 count keys), the widgets,
InfoPlist, the friends' push texts, and the food names and words. English is
the source. There is no Italian site yet (musq-site has es, ja, ko, pt, vi,
zh): the words below are this glossary's own, checked against Apple's Italian
support pages and Italian fitness apps (sources at the end), and the earlier
rounds' lessons are written in as Italian rules.

Italian of Italy, written so Ticino reads it too: no regional words in the
UI; regional food words (brioche, cocomero, arancina) only as other names of
the foods.

The 183 muscle and equipment names of the data, in their three casings, are in
`it_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang it OUT.json BATCH.json`.

Allowed loanwords: workout, fitness, cardio, core, stretching, coach, coaching, personal trainer, squat, curl, crunch, dip, plank, burpee, kettlebell, landmine, split, setup, hip thrust, face pull, good morning, kickback, leg curl, leg extension, leg press, lat machine, french press, pushdown, step-up, box, rack, timer, preset, sprint, drop set, rest-pause, superset, safety bar, smoothie, whey, brunch, account, in, all, more

(The last four: "account" is Italian too, and Apple's own Italian writes
"Apple Account"; "in" is the Italian preposition; "all" is what the checker
reads in "all’inizio" when it splits at the apostrophe; "more" is the plural
of "mora". Every other loanword is used only where this glossary puts it:
riscaldamento, defaticamento, serie, ripetizioni, allenamento come first.)

```loanwords
# Gym words Italian gyms and fitness apps really use (Freeletics, Technogym, NTC Italian pages)
workout, fitness, cardio, core, stretching, coach, coaching, personal trainer
# Lower-case movement and equipment words Italian gyms keep in English
squat, curl, crunch, dip, plank, burpee, kettlebell, landmine, split, setup
hip thrust, face pull, good morning, kickback, leg curl, leg extension, leg press
lat machine, french press, pushdown, step-up, box, rack, timer, preset, sprint
drop set, rest-pause, superset, safety bar
# Food words Italian menus write in English
smoothie, whey, brunch
# Italian words the checker's English lists also hold
account, in, all, more
```

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or changed. Italian may
   put an article or a preposition before one, always masculine, chosen by how
   the English sounds: "il Back Squat", "il Romanian Deadlift", "lo Split
   Squat", "lo Skull Crusher", "l’Arnold Press", "l’Hip Thrust"; "del / dello
   / dell’", "al / allo / all’", "nel / sul" the same way ("Come eseguire il
   Barbell Bench Press", "la discesa dell’Overhead Press"). The name itself
   stays whole after the apostrophe. A lower-case movement word in running
   English is not a name and is translated ("keep the squat upright" → "tieni
   il busto eretto durante lo squat"; see "Movement words").
2. **Muscles**: anatomical names in coaching text ("grande pettorale", "gran
   dorsale", "retto dell’addome", "ischiocrurali"); the short labels below
   for muscle groups and parts (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar (no article, no
   preposition, no agreement, no possessive): "In recupero: Petto, Schiena",
   "Oggi: Petto, Addome e core. Si parte!", "Anche Alex si allena oggi:
   Gambe". Not "Il tuo petto sta recuperando", not "Alex ha allenato le
   gambe".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ (masculine: "MUSQ calcola…", "il coach di
   MUSQ"), Premium, Pro ("MUSQ Pro", "passa a Pro"). No Italian ending on
   them.
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set, in the same order unless they are numbered; number
   them as soon as the Italian order differs. `%%` only where the English has
   it. Keep every U+00A0 the English has (between a number and its unit),
   `**bold**` pairs, line breaks, `{parts}`-style placeholders, and `%@ + %@`
   exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it), in Latin
   characters. Italian runs 20–30 % longer than English: shorten before
   anything else.

## Address form: "tu", everywhere

- **MUSQ says "tu" everywhere**: coaching, buttons, settings, errors,
  notifications, the paywall, the FAQ, the privacy lines, the legal and
  subscription lines. Imperative in the tu form ("Tieni la schiena dritta.",
  "Piega le ginocchia.", "Aggiungi un pasto", "Riprova più tardi"), "ti",
  "te", "tuo / tua / tuoi / tue" only where a possessive is needed. Never
  "Lei", "Suo", "La preghiamo", never "voi" / "vostro": one register in the
  whole app.
- **Apple's own Italian UI and support pages use "tu"** ("Assicurati di
  indossare il tuo Apple Watch", "Tocca…", "Disattiva “Consenti notifiche”"),
  and so do the Italian store pages of Freeletics ("Allenati dove e quando
  vuoi…", "Il tuo personal trainer è pronto"), Nike Training Club ("Allenati
  come vuoi e raggiungi i tuoi obiettivi") and Technogym ("Affidati a
  Technogym AI Coach…", "Scegli tra oltre 1.000 workout"). MUSQ matches them:
  a coach talking to one member during a set. Apple's names keep Apple's
  words (“Consenti notifiche”, “Accedi con Apple”); MUSQ's own sentence
  around them says "tu" too ("Attiva “Consenti notifiche” in Impostazioni").
- **No gender for the member** (see "Italian style"): Italian participles and
  adjectives agree, and MUSQ does not know the member's gender.

## Italian style

**Register by kind of string** (the batch item's `kind`):

| kind | Italian form | Example |
|---|---|---|
| sentence, text, setup step, cue line | full sentence, tu-imperative or plain description | "Stenditi sulla panca piana, con gli occhi sotto il bilanciere." |
| button | short imperative (Apple's form) | Salva, Fine, Modifica, Aggiungi, Registra, Elimina, Annulla, Chiudi, Riprova, Continua |
| title, label, eyebrow, segment, tab, badge | noun phrase, sentence case (UPPER where the English is) | "Muscoli coinvolti", "ERRORE COMUNE", "Registrazione rapida" |
| pill (label on the model) | noun phrase or infinitive, no article where it can go | "Schiena dritta", "Gomiti stretti", "Ginocchia morbide", "Spingere con i talloni" |
| cue title (the ERRORE COMUNE banner) | noun phrase naming the thing | "Traiettoria del bilanciere", "Posizione dei gomiti" |
| common mistake, mistake badge | what the model shows: infinitive or noun phrase, never "tu", never advice | "Incurvare la zona lombare in discesa", "GINOCCHIA CHE CEDONO VERSO L’INTERNO" |
| voiceover | short spoken phrase, no symbols that read badly | "Apre le domande di Chiedi a MUSQ" |
| notification | short sentence, tu | "È ora di allenarsi! 💪" |
| permission (InfoPlist) | one or two sentences saying what MUSQ uses and why, MUSQ as subject | "MUSQ legge i passi e il sonno da Salute per…" |

- **Coaching voice**: the tu-imperative, short and direct, as an Italian
  coach says it: "Tieni", "Scendi", "Risali", "Spingi", "Tira", "Contrai gli
  addominali", "Porta i gomiti indietro", "Tocca". Reflexive verbs with the
  pronoun attached: "Stenditi sulla panca", "Siediti", "Mettiti in piedi",
  "Inclina il busto in avanti" (not "Inclinati": it is the trunk that leans).
  One imperative per verb in every batch (Tieni, never "Mantieni" in one batch
  and "Tieni" in the next for the same English "keep"; "keep" → tieni,
  "hold" → tieni / mantieni la posizione, "stay" → resta, "brace" → contrai).
- **Articles, not possessives**, for the body: "piega le ginocchia", "tieni
  la schiena dritta", "stringi le scapole" (never "piega le tue ginocchia").
  A possessive only where the English needs to tell two people apart (a
  friend's lift) or where the number is the member's own ("Il tuo peso").
- **Mistakes** (common-mistake text, badge captions) describe what the model
  shows, as an infinitive phrase or a noun phrase, the same form in all of a
  lift's cues: "Incurvare la zona lombare in discesa", "Ginocchia che cedono
  verso l’interno…", "Il bacino sale per primo." Never advice ("Non…",
  "Evita di…") and never "tu".
- **Pills** (labels on the model): a noun phrase or an infinitive, no article
  where it can go: "Schiena dritta", "Gomiti stretti", "Ginocchia morbide",
  "Spingere con i talloni". Never a tu-imperative sentence, never a lone
  adjective that could describe the reader ("Dritto", "Pronto", "Fermo").
- **Setup steps, cue lines, "Il modo giusto"**: full sentences in the
  tu-imperative or plain descriptive Italian.
- **Buttons**: the short imperative, as iOS writes its own (Salva, Fine,
  Modifica, Aggiungi, Registra, Elimina, Annulla, Chiudi, Riprova, Continua,
  Condividi, Salta, OK). Infinitives only where the English is a noun-like
  label ("Eliminare “%@”?" in a confirmation title).
- **No gender for the member.** No adjective or participle that agrees with
  the reader: not pronto/pronta, seduto/seduta, sdraiato/sdraiata,
  inclinato/inclinata, connesso/connessa, iscritto/iscritta, sicuro/sicura,
  stanco/stanca, solo/sola, benvenuto/benvenuta, impegnato/impegnata,
  allenato/allenata. Rephrase with a noun, a verb, an invariable adjective,
  or make the word agree with a body part or a thing:
  - "Tutto pronto", "È tutto pronto per domani" (not "Sei pronto!")
  - "Ti diamo il benvenuto in MUSQ" (Apple's own form; not "Benvenuto")
  - "Busto eretto", "Tieni il busto eretto", "Siediti con il busto eretto"
    (not "Stai dritto")
  - "Corpo fermo", "senza muoverti" (not "Resta fermo")
  - "in posizione seduta", "in posizione supina", "Stenditi sulla schiena"
    (not "Seduto:", "Sdraiato")
  - "Busto inclinato in avanti" (not "Inclinato in avanti")
  - "Accesso effettuato", "Connessione riuscita" (not "Sei connesso")
  - "quando hai poco tempo" (not "quando sei impegnato")
  - "Confermi?" (not "Sei sicuro?")
  Adjectives that do not change with gender are fine ("stabile", "forte",
  "veloce", "in piedi", "in ginocchio", "capace", "felice"). Verbs with
  "avere" keep the participle invariable ("Hai completato…", "Alex ha
  completato…"); verbs with "essere" agree ("sei arrivato"), so avoid them
  for the member and for a friend. MUSQ speaking of itself is masculine. A
  friend's gender is unknown: use the name ("%@ è tra i tuoi amici", not "il
  tuo amico %@"); generic plurals are fine ("Aggiungi amici").
- **Case**: sentence case for titles, buttons, tabs, labels and chips
  ("Aggiungi un pasto", "Muscoli coinvolti", "La mia attrezzatura"); UPPER
  CASE only where the English is upper case ("COMMON MISTAKE" → "ERRORE
  COMUNE"), with the accents ("È", "PIÙ", "ATTIVITÀ"). Never Title Case
  ("Aggiungi Un Pasto" is wrong). Lower case after a colon unless a label or a
  name follows. Weekdays and months are lower case ("lunedì", "marzo"): a
  weekday the app fills in goes in a label slot ("Nessuna registrazione:
  mercoledì"); the app capitalises one that starts a line
  (`String.sentenceStart`).
- **No translationese**: Italian word order, Italian verbs; no "è importante
  che" chains, no "il tuo" where Italian uses the article, no passive where an
  active verb reads ("MUSQ calcola", not "viene calcolato da MUSQ"). "Your X"
  is left out where Italian doesn't need it ("Obiettivo di passi", not "Il
  tuo obiettivo di passi").

## Typography and punctuation

- **Quotes**: “ ” (U+201C U+201D) for the English “ ”, with no space inside,
  as Apple's Italian pages write UI names ("Disattiva “Consenti notifiche”").
  ‘ ’ only for a quote inside a quote. No « » in this app (one style only).
  Button and tab names quoted in a sentence take “ ” ("Tocca “Aggiungi”",
  "nella sezione “Oggi”").
- **The apostrophe is ’ (U+2019) everywhere**: l’app, un’ora, d’acqua,
  dell’anca, all’inizio, po’ ("un po’", never "un pò"), di’ (say!). Never the
  straight ' in app text. "un" before a masculine word takes no apostrophe
  ("un altro", "un esercizio"); "un’" only before a feminine word ("un’altra",
  "un’ora"); "qual è" takes none.
- **Accents**: è (is), é in perché, poiché, affinché, né, sé, ventitré; à, ì,
  ò, ù at the end of a word (più, già, così, attività, lunedì, tiramisù).
  Accented capitals always: "È", never "E'" or "E’" ("È ora di allenarsi").
- **Elision before a placeholder**: never elide into `%@` ("dell’%@" is
  wrong): the word in it may start with a consonant or a vowel and have any
  gender. Put the placeholder after a colon or in “ ” ("Esercizio: %@",
  "Allenamento di “%@”"), or use a preposition with no article ("di %@",
  "con %@").
- **No space before : ; ! ?** (Italian is not French): "Serie: 3", "Tutto
  pronto?", "Si parte!".
- **Kept as the English has them**: · › → … × / – —, "%@ · %@". A dash inside
  a running sentence becomes a comma, a colon or parentheses, or " – " with
  spaces; "%1$@ — %2$@" in a label keeps " — ".
- **Ellipsis**: the single character … as in the English.

## Numbers and units

- **Decimal comma** in written copy: 2,5 kg; IMC 18,5–24,9; 0,8 g per kg.
- **Thousands**: a point from five digits, as the it_IT number formatter
  writes them (checked on this Mac 2026-12-20: 4000, 10.000, 1.234.567):
  "4000 passi", "10.000 passi". Never a comma (the checker errors on
  "4,000"); "4.000" with four digits is a warning (the formatter writes 4000).
- **Percent**: glued, as the formatter writes it ("25%"); `%%` stays `%%`
  ("80%%").
- **Units**: kg, lb, g, cm, m, km, mi, ml, l, kcal, h, min, s, as in English,
  always after a space (a U+00A0 where the English has one): "5 kg", "30 min",
  "2 km", "500 ml"; degrees glued ("45°"). Words are translated: steps →
  passi, reps → ripetizioni ("rip." only where a unit must be short), sets →
  serie. Clock times are the app's (`%@`); written ones as the formatter
  writes them ("alle 21:30").
- **Ranges**: the en dash as in English ("8–12", "2,5–5 kg") in labels; "da 8
  a 12" in a sentence where it reads better.
- **"~" for "about"** is "ca." in a label, "circa" in a sentence ("~500
  kcal" → "circa 500 kcal"); never a bare ~. Before a date "stima: %@",
  never "circa 17 feb".
- **Numbers the app formats** at run time (`%@` filled by a formatter,
  `%lld`) follow the it locale by themselves: leave the placeholder.
- **Placeholders that hold a device** ("your %@", "this %@" = iPhone or
  iPad): "il tuo %@", "sul tuo %@" (both names are masculine). **A time**:
  "alle %@", "prima delle %@", "dalle %@". **A count of days**: "%lld g" only
  where the English writes "d".

## How specifiers move with the word order

Italian mostly keeps the English order, but possessives, "ago" and some
labels flip. Keep every specifier, and number them when the order changes:

| English | it |
|---|---|
| Set %lld of %lld | Serie %1$lld di %2$lld (same order: plain %lld also fine) |
| %1$@ of %2$lld sets this week | %1$@ di %2$lld serie questa settimana |
| %@'s %@ (Alex's workout) | %2$@ di %1$@ (numbered: the order flips) |
| %@ ago; in %@ | %@ fa; tra %@ |
| %@ — from your steps: %lld a day over %lld days | %1$@ — dai tuoi passi: %2$lld al giorno in %3$lld giorni |
| Delete %@? | Eliminare “%@”? |
| Start %@ (Today's session button) | Inizia: %@ |
| %@ + %lld more | %1$@ + altri %2$lld |
| %lld sets · %lld min | %#@sets@ · %2$lld min (a substitution keeps its name) |
| %@ day (a split's day; a day the member named) | Giorno %@ |
| %lld of %lld are there | %1$lld su %2$lld ci sono |

## Plural forms (one and other; 0 takes other)

String Catalog plurals in Italian are **one + other** ("many", for a million
and up, is accepted equal to "other", never needed; add it only if Xcode asks
for it). In Italian **"one" is exactly 1** (CLDR: i = 1 and v = 0): 0, 2 and
up and every decimal take "other" ("0 giorni", "2 giorni", "1,5 kg"). So:

- The "other" form must read with 0: "%lld giorni", "%lld domande rimaste
  oggi" ("0 domande rimaste oggi" reads).
- **No "zero" forms** (Italian needs none).
- Where a fixed sentence around the number reads wrong with 0 or 1 ("Ancora
  %lld serie!" with 0), use a label form ("Serie rimaste: %lld") or a wording
  that reads with every count.
- **"serie" is invariable** ("1 serie", "3 serie"): the forms differ only in
  the words that agree ("1 serie completata" / "3 serie completate"); write
  both forms all the same. "%lld amico" / "%lld amici", "%lld ripetizione" /
  "%lld ripetizioni", "%lld lezione" / "%lld lezioni".
- The Foundations count keys (13, `FOUNDATIONS_PLURALS.md`) take one + other
  too; the merge writes `it.lproj/Foundations.stringsdict`.
- Food size words are not String Catalog plurals: the app uses "one" up to 1
  ("½ uovo", "1 uovo") and "other" above it ("1½ uova", "2 uova").

## iOS and Apple names

Apple's own Italian names, as iOS and Apple Support (Italia) write them.

| English | it |
|---|---|
| Settings (iOS) | Impostazioni ("Impostazioni di iOS" where it could be read as MUSQ's) |
| Settings › MUSQ | Impostazioni › MUSQ |
| the Health app | l’app Salute |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| the Sleep app (Watch); Sleep Focus | l’app Sonno; full immersion Sonno |
| Apple Watch, Watch | Apple Watch (in full where the English says Watch) |
| iPhone, iPad, App Store, Siri, Dynamic Island | kept |
| Apple Account | Apple Account (Apple's Italian keeps the English name: "accedi al tuo Apple Account") |
| Sign in with Apple | Accedi con Apple (the button and the sentences naming it) |
| Allow Notifications (the iOS switch) | “Consenti notifiche” |
| Notification Center; banners; Show Previews | Centro Notifiche; banner; “Mostra anteprime” |
| Lock Screen; Home Screen | schermata di blocco; schermata Home (lower case "schermata", as Apple writes it) |
| Live Activities | attività in tempo reale |
| Restore Purchases | Ripristina acquisti |
| Photos (app), Camera | Foto, Fotocamera ("Salva in Foto") |
| Active energy | Energia attiva |
| Dictation | Dettatura |
| Delete (button) | Elimina ("Eliminare “%@”?") |
| Done (button closing a sheet) | Fine (the iOS system button) |
| Cancel; Edit; Save; Share; Close; Back | Annulla; Modifica; Salva; Condividi; Chiudi; Indietro |
| Play (VoiceOver, the play button) | Riproduci |
| Sleep stages Awake / REM / Core / Deep | Veglia / REM / Principale / Profondo (Apple's Italian: "le ore … in Veglia, REM, Principale o Profondo"); in a sentence: veglia, fase REM, sonno principale, sonno profondo. Awake is **Veglia**, not "Sveglio" (it agrees, and Apple does not write it) |
| Activity rings Move / Exercise / Stand | Movimento / Esercizio / In piedi (Apple's Italian ring names: "l’anello rosso Movimento", "l’anello verde Esercizio", "l’anello blu “In piedi”") |
| Tap (instruction) | Tocca |

## Tabs, features and brands

| English | it |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs: tab.*) | Oggi · Allenamento · Esercizi · Progressi · Profilo (at 10 pt semibold: 23.6, 62.8, 39.3, 47.6, 33.0 pt, inside the 66 pt tab; "Allenamento" is 11 characters, the most a tab takes, the same as French "Aujourd’hui"; if a shorter Train tab is wanted, "Allenati" is 38.1 pt) |
| Friends (tab.friends, the feature) | Amici (28.0 pt) |
| a tab in a sentence | la sezione “Oggi” ("nella sezione “Oggi”"; a bare "oggi" reads as "today"); the same for “Allenamento”, “Progressi”. Never "scheda" for a tab: in Italian gyms "scheda" is the workout plan |
| Scan (tab button: scan a meal) | Scansiona (51.5 pt) |
| Log (tab button: log food by words); log (verb) | Registra (41.8 pt); registrare ("Registra cosa hai mangiato"); a log (noun) → registro; logged → registrato / aggiunto |
| record (audio) | never "registrare" (that is Log): "MUSQ non salva né invia mai l’audio" |
| Rate (the app, a reply) | Valuta (never "Registra") |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Passa a Pro / Passa a Premium |
| Free (the free plan, a price) | Gratis (invariable) |
| free trial | prova gratuita |
| subscription; subscribe; yearly / monthly | abbonamento; abbonarsi; annuale / mensile |
| %@/year, %@/month | %@/anno, %@/mese |
| Renews at %@ a year / a month | Si rinnova a %@ all’anno / al mese |
| cancel (a subscription); until cancelled; Cancel anytime | disdire; fino alla disdetta; Disdici quando vuoi. Apple's button stays “Annulla abbonamento”; the Cancel button stays Annulla |
| a subscription that is on | attivo ("Pro annuale attivo"); a switch that is on → attivato |
| AI, AI coach | IA, coach IA |
| Ask MUSQ (the chat, its title and buttons) | Chiedi a MUSQ |
| Ask MUSQ about your training (the bar on Today: one line, 15 pt) | Hai domande? Chiedi a MUSQ (30 characters are the most the bar holds; not "chiedere su"; MUSQ always stays in it) |
| Ask about training (chat field); Ask about your training (title) | Chiedi sull’allenamento; Fai una domanda sull’allenamento |
| Ask AI to improve (button, max 28) | Chiedi consiglio all’IA (never "Fai migliorare l’IA") |
| meal scan; scan a meal; a scan (one use) | scansione del pasto; scansionare un pasto ("Scansiona un pasto", 18); una scansione |
| Read this meal (button); read (the AI reads the photo) | Analizza questo pasto; analizzare |
| Quick log | Registrazione rapida |
| My meals (saved meals) | I miei pasti |
| Food (page title, quick-log tile); one food | Cibo; alimento ("un alimento") |
| food table (MUSQ's food list) | elenco degli alimenti |
| Goal (what the member aims for; the Goal page) | Obiettivo; pagina Obiettivo |
| goal photo | foto obiettivo |
| goal, target (a number: steps, protein, weekly sets) | obiettivo ("obiettivo di passi", "obiettivo di proteine") |
| Aim for %lld g | Punta a %lld g |
| Balance (Eat · Sleep · Train) | Equilibrio (Pasti · Sonno · Allenamento); eyebrow EQUILIBRIO. Nouns, because the "Sleep" key is also the Sleep sheet's title and a Health settings row, and "Train" is also the friends' nudge and a button: all read as nouns. "Alimentazione" does not fit the Eat key (max 9) |
| Strong · On track · Building · Getting going (Balance words) | Al top · In linea · In crescita · Ai primi passi |
| On plan · Needs attention · Off plan (Eat ring) | Nel piano · Da migliorare · Fuori piano |
| Well rested · A bit short · Short on sleep (Sleep ring) | Sonno ristoratore · Un po’ poco · Poco sonno |
| On track · Building · Falling behind (Train ring) | In linea · In crescita · In ritardo; in a sentence "sulla buona strada" ("restare in linea" is staying slim) |
| Check in (Balance button); a check-in | Fai il punto; un punto ("il punto del giorno") |
| Sunday check-in (Goal) | bilancio della domenica |
| Your journey | Il tuo percorso |
| Foundations (the x-ray course); lesson | Fondamenti; lezione |
| training tips; key tips (what is free) | consigli di allenamento; consigli chiave |
| x-ray, in x-ray | raggi X; "ai raggi X" in a title ("Setup del Deadlift ai raggi X"), "a raggi X" for a thing (modello, demo, lezione) |
| cue (tip on the model); FORM CUES | indicazione; INDICAZIONI (max 17: "INDICAZIONI TECNICHE" is 20) |
| pill (label on the model) | etichetta |
| common mistake; COMMON MISTAKE | errore comune; ERRORE COMUNE |
| Do this instead; Why it matters | Il modo giusto; Perché è importante |
| ghost (the mistake drawn on the model) | fantasma ("arti fantasma") |
| the model, the 3D model (the figure) | il modello ("Sul modello si illuminano i glutei"); "modello 3D" for the file |
| Model color (Settings) | Colore del modello |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | Modello a raggi X; IMPOSSIBILE CARICARE IL MODELLO 3D |
| NO MODEL YET; MODEL ONLY · NO COACHING YET | 3D IN ARRIVO; SOLO 3D · INDICAZIONI IN ARRIVO |
| Setup (tab, drawer, eyebrow) | Setup; SETUP (max 11: "Preparazione" is 12; Italian gyms say "il setup") |
| cheer (friends: button, verb); a cheer; Cheers (setting) | Incoraggia; un incoraggiamento; Incoraggiamenti |
| nudge (friends) | spintarella ("una spintarella", "dare una spintarella"); button and label "Spintarella" |
| nudge (a reminder notification) | promemoria |
| friend code; friend profile | codice amico; profilo amico |
| feed | attività ("Attività degli amici") |
| streak | giorni di fila ("%lld giorni di fila", label "Giorni di fila: %lld"); never "serie" (that is a set) |
| due | da fare ("Da fare oggi") |
| so far | finora |
| typed in by hand | inserito a mano |
| within 24 hours | entro 24 ore |
| your OK; the doctor's OK | il tuo consenso; il via libera del medico |
| score (a pillar's or Balance's 0–100 number) | punteggio ("Punteggio Pasti %lld", "Nessun punteggio"); "not a medical score" → "non è un punteggio medico" |
| … is paused for now. Try again later. | … è in pausa per ora. Riprova più tardi. |
| Sign in to … (generic) | Accedi per … ("Accedi per usare Amici."); the Apple button keeps “Accedi con Apple” |
| worked out on the device and never saved | calcolato sul dispositivo, mai salvato |
| About right (eating against the plan) | Nel piano |
| card (a Today or Train card) | riquadro ("Colori dei riquadri Allenamento"); never "scheda" |
| double-tap to reset (the view) | tocca due volte per ripristinare |
| Teal (colour option, max 10) | Ottanio |
| Light (model colour) | Chiaro |
| muscle group; group (Train cards, presets, recovery colours) | gruppo muscolare; gruppo |
| Recomp (goal) | Ricomposizione (14 characters: the max-13 label takes "Ricomp.") |
| Finish your plan (button; hints) | Completa il piano (hints name the button: "Tocca “Completa il piano” per…") |
| daily activity (onboarding, the calorie plan) | attività quotidiana |
| Mostly sitting · On my feet a lot · Heavy physical work | Lavoro sedentario · Spesso in piedi · Lavoro fisico pesante (no "seduto": it agrees) |
| See plans / See Plans (button) | Vedi i piani |
| Not done (a status) | Non fatto (with Fatto) |
| Hidden / Shown (a card's place; VoiceOver values of key tips and of what friends see: one key) | Non visibile / Visibile (no gender) |
| last night (sleep) | la notte scorsa |
| wind-down (reminder, notification) | rilassamento prima di dormire |
| Connect (Apple Health); Connected / Not connected | Collega; Collegato / Non collegato (Apple Health is masculine); "Check your connection" (the network) → "Controlla la connessione" |
| Hold (stretch type); Hold %lld s; hold times; Longest hold | Tenuta; Tieni %lld s; tempi di tenuta; Tenuta più lunga |
| recovery estimates | stime di recupero |
| trend (weight, body measures) | andamento ("In aumento." / "In calo.") |
| progress chart; history (an exercise's) | grafico dei progressi; cronologia |
| round (of a split) | giro |
| the quick log's Walk tile, named in a sentence | “Camminata” |
| a Foundations line whose English is a pill's | the pill's words |
| TARGET (eyebrow over the target-weight wheel) | OBIETTIVO |
| %lld to go (steps, workouts left) | Ancora %lld (lower-case "ancora %lld" after a separator) |
| pinch to zoom | pizzica per ingrandire |

## Training terms

| English | it |
|---|---|
| set, sets | serie (invariable: "3 serie da 10"; "3 × 10" stays) |
| rep, reps | ripetizione, ripetizioni; "rip." only where a unit must be short; never "reps" (a checker warning) |
| warm-up; warm-up set | riscaldamento; serie di riscaldamento (never "warm-up") |
| cool-down | defaticamento (never "cool-down") |
| rest (between sets); rest day; rest timer | recupero ("90 s di recupero"); giorno di riposo; timer di recupero |
| Rest (status, a day without training) | Riposo |
| workout (one session logged); session (a training session) | allenamento (both: one Italian word); "sessione" only for a sign-in session |
| training (the activity) | allenamento |
| split (training split); SPLIT | split ("programma split"); SPLIT |
| preset; Preset 2 | preset (invariable, masculine: "il preset"); Preset 2 |
| plan (calorie plan, training plan, subscription plan) | piano ("piano calorico", "piano di allenamento", "Vedi i piani") |
| goal | obiettivo |
| personal record; PR (tag, eyebrow) | record personale; RECORD ("Nuovo record!"); never "PR" in Italian text |
| volume (weight × reps) | volume |
| tempo; pace | tempo ("tempo 3-1-1"); ritmo ("ritmo controllato") |
| effective sets | serie effettive |
| deload | settimana di scarico |
| superset; drop set | superserie; drop set |
| 1RM, RIR, RPE | kept |
| form, technique | esecuzione ("buona esecuzione"), tecnica; CORRECT FORM (eyebrow, badge) → ESECUZIONE CORRETTA |
| range of motion, full range | ampiezza del movimento, ampiezza completa |
| lockout, lock out (the top of a lift) | chiusura, chiudere ("chiusura in alto"); a locked joint → bloccato ("ginocchia bloccate") |
| eccentric / concentric | fase eccentrica / concentrica (or la discesa / la salita) |
| pause | pausa |
| momentum, swing | slancio, oscillazione ("Oscillazione del busto") |
| brace (the core); brace your trunk | core attivo (noun, pills); the cue title Core Bracing "Attivazione del core"; "contrai gli addominali" (sentences, one form in every batch); staying braced → "mantieni il core attivo". Never "irrigidisciti", never "blocca il tronco" |
| squeeze (glutes) | stringi i glutei |
| glutes squeezed (a state: pills, comparisons) | glutei contratti ("Glutei contratti, senza cedere", "Con i glutei contratti"); never "glutei stretti" |
| neutral spine / grip | colonna neutra / presa neutra |
| hip hinge; hinge at the hips | cerniera dell’anca; "piegati sulle anche", "porta il bacino indietro" |
| hips: the joint (hinge, extension, "hips through") | anche ("estendi le anche") |
| hips: the body (sit back, sag, rise, lift off the seat) | bacino / glutei ("porta indietro i glutei", "il bacino cede", "il bacino si stacca dal sedile") |
| hips: level, square, rotation, one side dropping | bacino ("bacino in piano" for level, "bacino allineato" for square, "il bacino ruota", "un lato del bacino scende") |
| hip width | larghezza delle anche ("piedi alla larghezza delle anche") |
| shoulder blades, scapula | scapole ("scapola" also in anatomical names) |
| retract / depress / protract / elevate (shoulder blades) | avvicinare / abbassare / allontanare / alzare le scapole ("addurre" only where the English is anatomical) |
| pinch (the shoulder blades); impingement | stringere le scapole; conflitto ("conflitto alla spalla", as Italian physios say it) |
| torso, trunk | busto (its angle: eretto, inclinato), tronco (braced, turning) |
| lower back; upper back; mid-back | zona lombare (Lombari in short labels); parte alta della schiena (Schiena alta in short labels); parte centrale della schiena |
| chest up, proud chest | petto aperto |
| flat back; straight back | schiena piatta (every "flat back": "Schiena piatta", "Cerniera, schiena piatta"); "straight back" → schiena dritta |
| square (hips, shoulders, chest) | frontale, allineato ("bacino allineato", "spalle frontali") |
| knees caving in; knees out | ginocchia che cedono verso l’interno; ginocchia verso l’esterno |
| knee(s) tracking over the toes; knee over toes | ginocchio / ginocchia in asse con le punte ("Ginocchio in asse" where the pill is short); "Knee over toes" → "Ginocchio sopra le punte" |
| toes out, toes turned out | punte in fuori ("punte leggermente in fuori", "punte più in fuori"); never "punte aperte" |
| stretch (the muscle lengthening: deep stretch, stretch position) | allungamento, allungare ("Allungamento completo in alto", "SPALLE TROPPO ALLUNGATE"); never "stiramento", which reads as a muscle strain ("riflesso di stiramento", the physiology term, stays) |
| shrug, shrugging (the mistake) | alzare le spalle ("Alzare le spalle verso le orecchie"); pills "senza scrollare"; the exercise, or a row that turns into one → scrollata |
| lean forward (setup step: the torso) | "Inclina il busto in avanti"; the whole body back against a wall → "Inclinati all’indietro" |
| arch (of the foot) | arco plantare |
| heel, toes, mid-foot, balls of the feet | tallone, punte dei piedi, centro del piede, avampiede |
| overhand / underhand / neutral / mixed / hook grip | presa prona / supina / neutra / mista / a uncino |
| grip (the hold) | presa |
| unrack / rerack | staccare il bilanciere dal rack / riappoggiarlo sul rack |
| stabilizers | stabilizzatori |
| primary / secondary (muscle) | principale / secondario |
| HIGH / MODERATE / LOW ACTIVATION | ATTIVAZIONE ALTA / MODERATA / BASSA |
| Muscles Worked | Muscoli coinvolti |
| variation; stance (the picker) | variante; posizione |
| working arm / leg / elbow / shoulder / foot / knee | il braccio / la gamba / il gomito / la spalla / il piede / il ginocchio che lavora (cue titles "Gamba che lavora") |
| standing leg | gamba d’appoggio |
| lean back (pills) | inclinarsi indietro ("Senza inclinarsi indietro", "Busto un po’ indietro"); never "arretrare" (that is a step back) |
| spine long | colonna allungata |
| neck long | collo allungato |
| ribs down | costole basse (never "costole dentro") |
| elbows tucked (in); ELBOWS TUCKED; tuck your elbows | gomiti stretti; GOMITI STRETTI; "Tieni i gomiti stretti ai fianchi" ("pinned" → aderente) |
| chest square | petto frontale |
| hips up (bridge, hip thrust, plank); Hips up, no sag | bacino alto; "Bacino alto, stabile" |
| shoulders back; shoulders down (pills) | spalle indietro; spalle basse |
| back on (the) pad | schiena contro lo schienale ("Zona lombare contro lo schienale"); "Back flat on the pad" → "Schiena aderente allo schienale" |
| X Path (cue title) | Traiettoria del bilanciere / del manubrio / del kettlebell |
| X Position (cue title) | Posizione del / della / dei / delle X ("Posizione dei polsi"), never the bare body part |
| Top / Bottom of the Rep (cue titles) | In cima alla ripetizione / In fondo alla ripetizione |
| mistake badges (UPPER CASE, English -ING) | a noun phrase, one shape per lift: "TRAZIONE DIETRO LA NUCA", "OSCILLAZIONE ALL’INDIETRO", "SQUAT INVECE DELLA CERNIERA" |
| controlled | controllato ("discesa controllata") |
| at the bottom / at the top | in basso / in alto (of the movement); "a terra" only for the floor |
| partway; halfway | in parte; a metà (never mixed) |
| under (a number) | meno di (never "al massimo", that is "or less") |
| rounding vs arching (the back) | incurvare ("schiena curva") vs inarcare ("schiena inarcata"); never mixed |
| bounce; rock | rimbalzo, rimbalzare; dondolare |
| strict (no swing) | senza slancio |
| width (grip, stance) | larga / stretta ("presa larga", "piedi larghi"); "lontano" only for distance |

**Movement words** (when they are not an exercise's name): squat → squat,
deadlift → stacco (stacco da terra), Romanian deadlift → stacco rumeno,
stiff-leg → a gambe tese, lunge → affondo, walking lunge → affondi in
camminata, plank → plank (core attivo for the effort), push-up → piegamento
sulle braccia ("piegamenti"), pull-up → trazione alla sbarra, chin-up →
trazione a presa supina, dip → dip ("dip alle parallele"), row → rematore,
bench press → panca piana, overhead press → lento avanti, press (generic) →
spinta, curl → curl, leg curl → leg curl, leg extension → leg extension, leg
press → leg press (pressa), fly → croci, raise → alzata (lateral raise →
alzate laterali), pulldown → lat machine ("tirata alla lat machine"),
pushdown → pushdown al cavo, skull crusher → french press, shrug → scrollata
di spalle, carry → camminata con carico (farmer's carry → camminata del
contadino), extension → estensione, kickback → kickback, hip thrust → hip
thrust, bridge → ponte (glute bridge → ponte per i glutei), step-up →
step-up, crunch → crunch, face pull → face pull, good morning → good morning.
Push → spingere; pull → tirare. A capitalised name in the English ("Push
Press", "Lat Pulldown") is a name and stays.

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Italian coaches say exactly that with "ginocchia morbide" (the
owner's pill example); never "ginocchia molli", "rilassate" or "deboli",
never "gomiti morbidi" (not an Italian cue).

| English | it |
|---|---|
| soft knees, knees unlocked (sentence) | ginocchia leggermente flesse, senza bloccare le ginocchia |
| Knees soft, Soft knees (pill) | Ginocchia morbide; "Senza bloccare" where only that fits one line |
| Soft knees, fixed | Ginocchia morbide, ferme |
| soft elbows (sentence) | gomiti leggermente flessi |
| Soft, fixed elbow(s) (pill) | Gomiti flessi, fermi |
| Soft elbow bend (pill); knees bent (pill) | Gomiti un po’ flessi; Ginocchia flesse ("flesso", never "piegato", for a joint in a pill) |
| Arms long, elbows soft | Braccia tese, senza bloccare |
| the elbows soften / the knees soften into a bend | i gomiti si sbloccano / le ginocchia si flettono piano |
| arms long, legs long | braccia tese, gambe tese (never "braccia lunghe") |
| tall (stand tall, sit tall, stay tall) | busto eretto ("Siediti con il busto eretto"; pill "Busto eretto"); never "alto" |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | it | English | it |
|---|---|---|---|
| Chest | Petto | Abs & Core | Addome e core |
| Back | Schiena | Glutes | Glutei |
| Shoulders | Spalle | Quads | Quadricipiti |
| Biceps | Bicipiti | Hamstrings | Femorali |
| Triceps | Tricipiti | Calves | Polpacci |
| Forearms | Avambracci | Adductors | Adduttori |

"Quadricipiti" is 12 characters and the Quads key's `max` is 11 (the
formula's, from the English 5 letters): the checker errors on it (tested
2026-12-20). The group card (`MuscleGroupCard`, lineLimit 1, shrinks to 0.85)
holds 15 characters (French "Ischio-jambiers"), and the same key is read in
"CONSIGLIATI PER %@" and in Today's greeting, where an abbreviation reads
badly. Write "Quadricipiti" and list the item in the review notes as the one
accepted length error, for the owner to raise that `max` to 12; if a check
must exit 0 first, "Quadricip." (10) is the fallback. No Italian word for the
quads is shorter; never "Quad". "Abs" next to one other group (muscleGroup.abs.pair) → "Addome". In
a sentence "pettorali", "femorali", "glutei" as plain nouns.

**Library filter**: All → Tutti; Chest → Petto; Back → Schiena; Shoulders →
Spalle; Arms → Braccia; Legs → Gambe; Core → Addome.

**Muscle parts** (labels): Front delts → Spalle anteriori; Side delts →
Spalle laterali; Rear delts → Spalle posteriori (deltoide anteriore /
laterale / posteriore in coaching text); Lats → Dorsali; Upper back →
Schiena alta; Lower back → Lombari; Traps → Trapezi; Obliques → Obliqui.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all, lower case in a
sentence after a colon: petto, schiena, spalle, braccia, gambe, addome, corpo
intero. bodyPart.label.*: Petto, Schiena, Spalle, Braccia, Gambe, Addome,
Corpo intero.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`it_names.json`):

| English | it | English | it |
|---|---|---|---|
| Pectoralis Major | Grande pettorale | Upper / Middle / Lower Pectoralis | Pettorale superiore / medio / inferiore |
| pectoralis minor | piccolo pettorale | Serratus Anterior | Dentato anteriore |
| Anterior / Lateral / Posterior Deltoid | Deltoide anteriore / laterale / posteriore | Rotator Cuff | Cuffia dei rotatori |
| Supraspinatus / Infraspinatus / Subscapularis | Sovraspinato / Sottospinato / Sottoscapolare | Teres Major / Minor | Grande rotondo / Piccolo rotondo |
| Latissimus Dorsi | Gran dorsale | Rhomboids | Romboidi |
| Trapezius; Upper / Middle / Lower Trapezius | Trapezio; trapezio superiore / medio / inferiore | Levator Scapulae | Elevatore della scapola |
| Erector Spinae | Erettori spinali | quadratus lumborum | quadrato dei lombi |
| Biceps Brachii | Bicipite brachiale | Triceps Brachii; long head | Tricipite brachiale; capo lungo del tricipite |
| Brachialis | Brachiale | Brachioradialis | Brachioradiale |
| Forearm / Wrist / Finger Flexors | Flessori dell’avambraccio / del polso / delle dita | Wrist Extensors; Extensor Digitorum | Estensori del polso; Estensore delle dita |
| Flexor Digitorum Superficialis / Profundus | Flessore superficiale / profondo delle dita | Flexor Pollicis Longus | Flessore lungo del pollice |
| flexor / extensor carpi radialis | flessore / estensore radiale del carpo | pronator teres; supinator | pronatore rotondo; supinatore |
| Rectus Abdominis | Retto dell’addome | Transverse Abdominis | Trasverso dell’addome |
| Obliques | Obliqui | Hip Flexors | Flessori dell’anca |
| Gluteus Maximus / Medius / Minimus | Grande / Medio / Piccolo gluteo | deep hip rotators | rotatori profondi dell’anca |
| Quadriceps; rectus femoris | Quadricipite; retto femorale | Hamstrings | Ischiocrurali |
| Adductors; Adductor Magnus / Longus | Adduttori; grande / lungo adduttore | gracilis; pectineus | gracile; pettineo |
| Gastrocnemius | Gastrocnemio | Soleus | Soleo |
| Tibialis Anterior / Posterior | Tibiale anteriore / posteriore | Fibularis Longus; peroneals | Peroneo lungo; peronei |
| toe flexors / extensors | flessori / estensori delle dita del piede | neck flexors; thumb flexors | flessori del collo; flessori del pollice |

The hamstrings are **Ischiocrurali** where the English is anatomical (the
activation rows, the primary-muscle tags, coaching that names the muscle) and
**Femorali** in group labels, chips and prose after the first anatomical
mention. In prose, after the first anatomical mention, the common words read
better: pettorali, dorsali, trapezi, deltoidi (spalle), glutei, femorali,
quadricipiti, polpacci, addominali, obliqui, avambracci, lombari. Bracing is
"contrai gli addominali" in sentences and "core attivo" in pills; "il core"
is a noun where the English names it ("il core lavora"); in UPPER tags with
another group it is CORE ("PRESA + CORE", "SPALLE + CORE"). Wrist is "polso", never "carpo"
outside the anatomical names.

## Equipment and the library

Tags under titles and in library rows are the UPPER CASE forms of
`it_names.json`: BILANCIERE, MANUBRIO, CAVO, MACCHINA, CORPO LIBERO,
KETTLEBELL, PANCA, ELASTICO, DISCO, BILANCIERE EZ, BILANCIERE ESAGONALE,
SAFETY BAR, LANDMINE, CORDE NAVALI, CINTURA, CINTURA PER ZAVORRA, CORDA PER
SALTARE, PALLA MEDICA, FITBALL, BOX PLIOMETRICO, VOGATORE, SLITTA, DISCHI
SCORREVOLI, RUOTA ADDOMINALE, RULLO PER POLSI, ASCIUGAMANO.

**BODYWEIGHT is CORPO LIBERO**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Senza attrezzi".
Keep the two apart.

In prose: bilanciere, manubrio ("il manubrio", "i manubri"), kettlebell
(masculine everywhere: "il kettlebell", "un kettlebell", "swing con il
kettlebell"), disco, cavo ("al cavo alto / basso", "ai cavi" for the
station), maniglia (handle), corda, barra dritta, triangolo (V-bar), pacco
pesi (weight stack), macchina, multipower (Smith machine in prose: "al
multipower"; a name with "Smith Machine" stays), panca piana / inclinata /
declinata, panca Scott (preacher bench), rack, ganci (J-hooks), fermi di
sicurezza (safety pins; SAFETY BAR is the squat bar), rullo (leg pad, leg
roller), schienale (back pad), pedana (footplate), carrello (the leg press or
hack squat carriage, never "slitta": SLITTA is the push sled), sedile,
elastico, miniband (mini band), perno (machine pivot), box (masculine: "il
box"). "bell" alone is the kettlebell.

| English | it |
|---|---|
| Equipment; My equipment | Attrezzatura; La mia attrezzatura |
| Beginner / Intermediate / Advanced | Principiante / Intermedio / Avanzato (a level: "livello principiante"; they agree with "livello", never with the member) |
| Stance (picker) | Posizione |
| Standard / Wide / Narrow / High / Low (stance options) | Standard / Larga / Stretta / Alta / Bassa (agree with "posizione") |
| Staggered; Kneeling; Standing | Sfalsata; In ginocchio; In piedi |
| Upright; Bent-Over; Side Lean; Forward Lean | Busto eretto; Busto flesso; Inclinazione laterale; Busto in avanti |
| High Bar / Low Bar | Bilanciere alto / Bilanciere basso |
| Rope; V-Bar | Corda; Triangolo |
| pad (arm, chest, thigh, knee, wall pad); pads | appoggio ("appoggio per il petto", "appoggio per le braccia"); back pad → schienale; leg pads, rollers → rulli; shoulder pads (V-squat, hack squat, calf machine) → imbottiture per le spalle; footrests → poggiapiedi; Support (cue title) → Appoggio |
| kettlebell, bell (gender) | il / un kettlebell, masculine everywhere ("Posizione del kettlebell", "kettlebell appoggiati") |
| block (under the feet: calf raises) | rialzo (never "blocco") |
| mat | tappetino |
| mini band | miniband |
| legs stacked (lying on the side) | gambe una sopra l’altra |
| bar: barbell, Smith machine bar, landmine bar | bilanciere ("il bilanciere del multipower", "un bilanciere nel landmine", "ruota il bilanciere per sganciarlo"); a pill or badge keeps "barra" where bilanciere would push it from one line to two ("Barra vicina", "Piedi sotto la barra"); cable bar, lat bar, machine handlebar → barra; pull-up bar → sbarra |
| EZ bar; Trap bar | bilanciere EZ; bilanciere esagonale (prose); the equipment-picker labels (max 13 / 16) are Barra EZ / Barra esagonale |
| pulley; high / low pulley | puleggia; puleggia alta / bassa ("Aggancia una corda alla puleggia alta"); the cable itself → cavo; column → colonna; tower → torre; upright → montante |
| handle: kettlebell, cable | maniglia ("una maniglia per mano", "per i lati della maniglia"); dumbbell handle → impugnatura |
| platform (to stand on); step (a stair) | pedana; gradino (never "scalino") |
| weight stack | pacco pesi ("In ginocchio vicino al pacco pesi"); never just "i pesi" |

Stance options agree with "posizione" (feminine), never with the reader. They
are upper-cased in a segmented control and must fit the item's `max` (10
characters with five options).

## Splits

| English | it |
|---|---|
| Full Body; Full Body A / B | Corpo intero; Corpo intero A / B |
| Upper / Lower; Upper, Lower A | Parte alta / bassa; Parte alta, Parte bassa A |
| Push / Pull / Legs; Push, Pull, Legs A | Spinta / Trazione / Gambe; Spinta, Trazione, Gambe A |
| Front / Back (split, max 21); Front, Back (split day) | Anteriore/Posteriore (no spaces around the slash: 20 characters); Anteriore, Posteriore |
| Bro split | Split per gruppi |
| Chest, Back (bro split day), Shoulders, Arms | Petto, Schiena, Spalle, Braccia |
| Push day, Leg day, Upper day, Chest day | Giorno di spinta, Giorno gambe, Giorno parte alta, Giorno petto |
| Front day, Back day (Front / Back split) | Catena anteriore, Catena posteriore |
| %@ day (a day the member named) | Giorno %@ |
| SPLIT | SPLIT |

## Health and food

| English | it |
|---|---|
| steps | passi |
| walk; log a walk | camminata; registrare una camminata |
| water; glass; bottle | acqua; bicchiere; bottiglia |
| sleep (noun); bedtime | sonno; ora di andare a letto |
| calories, kcal | calorie, kcal |
| macros; protein, carbs, fat, fiber | macro ("i macro"); proteine, carboidrati, grassi, fibre (the short macro labels: Proteine, Carb., Grassi) |
| meal; breakfast, lunch, dinner, snack | pasto; colazione, pranzo, cena, spuntino |
| food (the quick-log tile, the Food page) | Cibo; "alimento" for one food |
| weight; weigh-in; body fat | peso; pesata; massa grassa |
| BMI, BMR, TDEE | IMC, metabolismo basale, fabbisogno calorico giornaliero (TDEE in parentheses where it helps) |
| lose fat / build muscle / maintain; Stay fit | perdere grasso / aumentare la massa muscolare / mantenere; Restare in forma |
| cardio | cardio |
| How did you eat today? (check-in) | Com’è andata oggi a tavola? |
| eating against your plan | l’alimentazione rispetto al piano |
| Lights out by %@ (sleep) | A letto entro le %@ |
| Lower-body focus (health limits); LOWER-BODY FOCUS | Priorità alla parte bassa; PRIORITÀ ALLA PARTE BASSA |
| never hold your breath; no breath-holding | non trattenere mai il respiro; niente apnea |
| No overhead pressing (health limits) | Niente spinte sopra la testa (any press overhead) |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in it the water
and walk logs read digits and unit symbols only (ml, l, oz, km, mi, min, h;
no "bicchieri", "passi" or "minuti"), and the food log reads the words of
FoodWords-it. Write these exactly, with “ ” and no space inside:

| English example | it example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | “500 ml” o “1 l” |
| Say or type “2 glasses” | Di’ o scrivi “500 ml” |
| “30 minutes” or “4,000 steps” (walk, not understood) | “30 min” o “2 km” |
| Say or type “walked 30 minutes” | Di’ o scrivi “30 min” |
| “2 eggs and a bowl of rice” | “2 uova e una ciotola di riso” |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 piatto di carbonara e 2 uova |
| chicken rice and iced tea (placeholder) | un cornetto e un cappuccino |
| “phở bò” or “2 eggs”, “phở 450 kcal” | “lasagne” o “2 uova”, “lasagne 450 kcal” |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | “500 ml”, “30 min” o “carbonara 650 kcal” |
| “2 eggs, not 3” (fix for the AI) | “2 uova, non 3” |
| “fried in butter” (note) | “fritto nel burro” |
| Beef pho, Chicken rice… (My meals name) | Carbonara, Lasagne… |

The FoodWords-it tests hold the food phrases above and more ("2 uova e una
ciotola di riso", "2 uova sode e una ciotola di riso", "1 piatto di
carbonara e 2 uova", "2 uova", "due uova", "un cornetto e un cappuccino", "un
caffè", "pizza margherita", "lasagne", "lasagne 450 kcal", "carbonara 650
kcal", "un bicchiere d’acqua" with both apostrophes, "un bicchiere di latte",
"2 uova ma niente riso", "2 uova senza riso", "non ho mangiato il riso" →
nothing, "2 uova, il riso non l’ho mangiato"), and the food names hold their
words (uovo, riso, cornetto, cappuccino, caffè, pizza margherita, lasagne,
carbonara, acqua, banana, latte). Ids: egg_boiled, vn.com_trang (plain white
rice), fr.croissant (cornetto), it.cappuccino, it.espresso, it.pizza_margherita
(the whole pizza; it.pizza_margherita_slice is a slice), it.lasagna,
it.spaghetti_carbonara, water, milk_whole, banana.

- **Caffè and latte.** In Italy "un caffè" is an espresso: "usual" sends
  "caffè" to it.espresso. "latte" is milk: "usual" sends it to milk_whole (the
  table's English "latte" is the coffee "Caffe latte", whose Italian name is
  "Caffellatte" / "latte macchiato" as the dish is).
- **Piatto** sits in both the bowl and the plate unit families, so "un piatto
  di riso" fits rice, whose size is a bowl, and "un piatto di pasta" fits
  pasta, whose size is a plate.
- Food names use Italy's words (cornetto, anguria, patate, gelato, spremuta)
  with the regional and Ticino words as other names (brioche, cocomero,
  arancina).

**Elision and the parser**: the food parser splits a word at an apostrophe
when the part before it is in FoodWords "elisions" (the key the French round
added): l’, un’, d’, dell’, all’, nell’, sull’, dall’, quell’, c’, n’, with ’
and ' alike ("un bicchiere d’acqua" = un | bicchiere | d | acqua). List them
in FoodWords-it, put the cut articles and links (l, un, d, dell, all, nell,
sull, dall) in "stopwords" and d / dell in "links"; a word not listed keeps
its apostrophe out and stays whole ("po’"). The required tests prove it with
both apostrophes.

**Plurals and the parser**: Italian plurals change the last vowel. FoodWords
"plurals" holds [plural ending, singular ending] pairs that the parser tries
both ways, keeping only a word a food name has: [["i","o"], ["e","a"],
["i","e"], ["a","o"], ["che","ca"], ["ghe","ga"], ["chi","co"], ["ghi","go"],
["ce","cia"], ["ge","gia"]] read uova → uovo, mele → mela, pomodori →
pomodoro, arance → arancia, pesche → pesca, funghi → fungo.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat: "petto e schiena",
"petto, schiena e braccia"), its parts are the lower-case bodyPart.* values
above, and its nudges are the app's four nudge keys: "Time to train! 💪" →
"È ora di allenarsi! 💪", "Drink some water 💧" → "Bevi un po’ d’acqua 💧",
"Log your meal 🍽️" → "Registra il pasto 🍽️", "You've got this 🔥" → "Ce la
puoi fare 🔥". The start sentences put {parts} after a colon: "Training
{parts} now." → "Allenamento in corso: {parts}." The cheer: "Cheering you on
{emoji}" → "Fa il tifo per te {emoji}" (under the friend's name; "fa" does
not agree).

## Same English, different meaning

| English | Where | it |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Schiena |
| Back | back button | Indietro |
| BACK / FRONT | body-map views | RETRO / FRONTE |
| Back | split day of Front / Back | Posteriore |
| Set | one set (noun, button "Set") | Serie |
| set | a verb ("Set your training days") | impostare, scegliere |
| streak | days in a row | giorni di fila (never "serie") |
| Done | habit grid: a day done | Fatto |
| Done | button closing a sheet | Fine |
| Done | today's session finished (today.state.done) | Completato |
| Close | button | Chiudi |
| Close | eating check-in: nearly reached | Quasi |
| Missed | Balance grid and Journey | Mancato (one word for both) |
| Log | button | Registra |
| log | noun | registro |
| record | audio (privacy lines) | salvare, conservare (never "registrare") |
| Rate | the app, a reply | Valuta |
| Light | model colour | Chiaro |
| light | weight | leggero |
| Free | price, plan | Gratis |
| free weights | equipment | pesi liberi |
| Rest | day without training; status | Riposo |
| rest | between sets; the timer | recupero |
| Ready / Almost ready / Partly recovered / Partly ready / Recovering | recovery status | Disponibile / Quasi disponibile / Recupero parziale / Recupero parziale / In recupero (never "Pronto": it agrees) |
| Lower / Push / Pull | split days | Parte bassa / Spinta / Trazione |
| lower / push / pull | verbs in cues | scendi, abbassa / spingi / tira |
| plan | calorie plan; subscription | piano; piano |
| check in | Balance action | Fai il punto |
| check-in | Goal page, weekly | bilancio |
| nudge | friends | spintarella |
| nudge | reminder notification | promemoria |
| Stance | the picker | Posizione |
| Start %@ | Today's session button ("Start Push day") | Inizia: %@ |
| Goal | the member's aim; a number to reach | Obiettivo; obiettivo |
| Core | the library filter; the sleep stage | Addome; Principale |
| Train | the tab; the Balance pillar, the nudge and the recovery button (one key) | Allenamento; Allenamento |
| Train Anyway | recovery button | Allenati comunque |
| Strong | Balance word; goal-photo muscle level | Al top; Forte |
| Lean | goal-photo body-fat level | Definito (agrees with "fisico", the body in the photo) |
| plate | a weight plate; under the feet | disco; pedana |
| tap; due | touch the screen; scheduled | toccare ("Tocca “Aggiungi”"); da fare |
| Save | button (max 10) | Salva |
| Try again (button); try again (sentence) | Riprova; riprova ("Riprova più tardi") |

## Lessons from the earlier rounds (2026-12-16 → 12-20)

The Spanish reviewers fixed about 1,700 strings, the Portuguese about 1,300,
the Korean about 2,000, and the Japanese, Chinese, German and French rounds
added their own (review notes in `lang-scale/es`, `pt-BR`, `ko`, `ja`,
`zh-Hant`, `de`, `fr`). Each lesson below is an Italian rule.

1. **One English term, one Italian term, in every batch.** Every round
   drifted between batches: workout, key lifts, recovery states, Setup, weight
   stack, handle, mat, pad, back pad, the leg-press carriage, "Showing up",
   food table, progress chart, history, daily activity, last night,
   wind-down, a split's round, muscle group, the Balance words, the check-in
   answers. Use the tables above; when a word is not there, search the other
   batches' answers before choosing one. Recovery is always Disponibile /
   Quasi disponibile / Recupero parziale / In recupero. Key lifts → Esercizi
   chiave (KEY LIFTS → ESERCIZI CHIAVE). Setup → Setup. Weight stack → pacco
   pesi. Handle → maniglia. Mat → tappetino. Back pad → schienale, leg pads →
   rulli, other pads → appoggio. Carriage → carrello. Muscle group → gruppo
   muscolare. Brace → contrai gli addominali / core attivo. Controlled →
   controllato. Timed hold → tenuta. One imperative per verb (tieni, porta,
   spingi), and the kettlebell is masculine in every batch (French had two
   genders until the unify pass).
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   braccia tese. Tall → busto eretto. Flat (back) → piatta / dritta; flat
   wrist → polso dritto, flat palms → palmi aperti, flat foot (planted) →
   piede ben appoggiato. Square → frontale / allineato. Shoulders rolling
   forward → spalle che vanno in avanti. "Drive" → spingere ("spingi nel
   pavimento"). "Stack" (joints over each other) → allineare ("Polsi
   allineati", "il polso sopra il gomito"). Heave → tirare di slancio. Lean
   back → inclinarsi indietro (never "arretrare"). In one piece → "come un
   blocco unico". Width is larga / stretta ("presa larga"), never "lontana".
3. **Nothing that agrees with the reader** (see "Italian style"): Spanish had
   about 200 "erguido/sentado/quieto" strings to fix, Portuguese the same
   with "ereto/sentado/pronto". The Italian traps are pronto, seduto,
   sdraiato, inclinato, connesso, iscritto, sicuro, stanco, solo, benvenuto,
   impegnato, fermo ("Resta fermo"). Make the word agree with a body part
   ("Busto inclinato", "Corpo fermo") or use a verb, a noun or an invariable
   adjective ("in posizione seduta", "Ti diamo il benvenuto"). A friend is
   named, never "lui" / "lei".
4. **Cue titles name the thing**: "Traiettoria del bilanciere", "Posizione
   dei gomiti", "Posizione dei piedi", "Angolo del gomito", "Cerniera
   dell’anca", "Core attivo", "Profondità dello squat", "Presa e scapole",
   "Ampiezza del movimento", "Oscillazione del busto", "Allineamento delle
   ginocchia", "Chiusura in alto". Never telegraphic ("Traiett. bilanciere",
   "Piedi"), never a sentence. **At most 30 characters**: the banner is
   monospaced and its words get 325 pt on mini and SE (French measured 46
   characters); "ERRORE COMUNE · " takes 16, which leaves 30.
5. **Pills fit one line first.** Drop the leading article first ("La schiena
   dritta" → "Schiena dritta"), then pick shorter words ("leggermente" → "un
   po’"; "al di sopra del" → "sopra il"), never drop an article inside a
   phrase in a way Italian cannot read ("Mani sotto spalle" is wrong: "Mani
   sotto le spalle"). Use the singular where one limb is meant and the plural
   does not fit ("Gomito a ca. 45°", "Polso fermo"), and never a lone
   adjective as the whole pill. Check `budget.one_line` in each item; two
   lines are allowed but write a terser label first. One English pill has one
   translation in every lift. Find the fixed edge first: a pill grows away
   from its anchor, and a two-line pill grows about 7 pt up and down into its
   neighbours (the French pill-fit pass changed 130 pills for this).
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy" and "Recomendados para tu pecho"; write "Allenamento di Alex
   oggi: Gambe" (not "Alex ha allenato le gambe"), "CONSIGLIATI: %@", "Acqua
   aggiunta: %@", "In recupero: %@", "Inizia: %@", "Nessuna registrazione:
   %@" (a weekday or a date in a label slot), "Domande rimaste oggi: %lld",
   "Scansioni rimaste oggi: %lld", "Giorni di fila: %lld".
7. **Count sentences read for every number.** Portuguese had "0 dia" and
   verbs agreeing with the number; in Italian 0 takes the plural ("0
   giorni"), and the words around the number must read with 0 and 1 ("Ancora
   %lld serie!" with 0 does not). "%1$@ about %#@count@" puts "circa" outside
   the substitution: "%1$@ circa %#@count@". See "Plural forms".
8. **Words that read wrong in context.** Pulse (pulse squat) is "molleggio"
   ("piccoli molleggi in basso"), never "polso", "battito" or
   "pulsazioni". "the model lights X" → "sul modello si illumina X" (never "il
   modello mette in risalto X"). "a plate" under the feet is the "pedana", the
   weight plate is the "disco". "Tap" is toccare; "due" is "da fare". A pill
   that starts with "Stop" → "Fermati prima…" in a sentence, "Fermarsi" in a
   pill, never a bare "Stop". PR is "record" (never "PR").
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "circa" ("a circa la larghezza delle spalle"); "or
   steamed" stays; "Stop before…" is not "Stop if…". Read the English twice
   for qualifiers (about → circa, slightly → leggermente, only → solo, still →
   ancora, each → ogni, first → prima). "Protein hit N of M days" keeps the
   goal ("Obiettivo di proteine raggiunto in N giorni su M").
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("Il bacino sale per primo."), not advice: never "Non
    lasciare che…". No "tu" in mistakes (French had "t’entraîne", "derrière
    toi": the body or the movement is the subject). Badges are noun phrases
    or participles ("GINOCCHIA CHE CEDONO", "BUSTO INCLINATO IN AVANTI"), one
    shape per lift.
11. **Apple's words for Apple things** (Impostazioni, l’app Salute, Apple
    Account, Accedi con Apple, schermata di blocco, attività in tempo reale,
    Veglia / REM / Principale / Profondo, Movimento / Esercizio / In piedi,
    “Consenti notifiche”, Foto, Riproduci), and "Apple Watch" in full where
    the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is "Aggiungi", so "Tap Add" → "Tocca “Aggiungi”"; "Try again"
    → "Riprova". A label that only fits shorter keeps the meaning.
13. **The scan and goal-photo limits** say what is used up ("Hai usato tutte
    le scansioni di oggi", "Hai creato tutte le foto obiettivo di
    quest’anno"; not "Limite raggiunto").
14. **Asking the AI and the AI improving are different**: "Ask AI to
    improve" → "Chiedi consiglio all’IA" (not "Fai migliorare l’IA").
15. **Lower-case lift words in prose** are translated ("push press" →
    "spinta con slancio"); a capitalised "Push Press" in the English is a
    name and stays.
16. **"~" is "about"**: "ca." / "circa" (see "Numbers").
17. **A subscription that "is on" is "attivo"** ("Abbonamento Pro annuale
    attivo"), never "attivato" (a switch). A switch that is on is "attivato".
18. **The Today tab is “Oggi”** in a sentence ("nella sezione “Oggi”"): a
    bare "oggi" reads as "today". The same for “Allenamento”, “Progressi”.
19. **"Your X" is left out** where Italian does not need it; "your friend
    profile" → "il tuo profilo amico" (not "il profilo del tuo amico").
20. **Food names: no amounts inside names or aka** ("una fetta", "1
    bicchiere" in a name takes the member's amount or makes a bare unit match
    a food). Every name and aka belongs to one food only (two foods with the
    same aka: the parser picks the first). An aka never names a different
    food, and never a plural of the name (the parser reads plurals). Keep the
    English details (boiled or steamed, container sizes, con la buccia,
    secco / cotto). Test with real names, never mock ones.
21. **At the bottom / at the top** are "in basso" / "in alto" (of the
    movement); "a terra" only for the floor.
22. **Hips by function** (Korean and German content lessons): hinge,
    extension, "hips through" → anche; sitting back, sagging, rising, lifting
    off a seat → bacino / glutei; level, square, rotation → bacino; width →
    larghezza delle anche. Rounding (incurvare) is never arching (inarcare).
    Trunk: busto for its angle, tronco where it is braced or turns.
23. **Mistake badges: one shape per lift** (noun phrases), and the timed hold
    has one word (tenuta) in every batch.
24. **"Partway" is not "halfway"** (in parte / a metà); **"under" is not "or
    less"** (meno di / al massimo).
25. **Impingement**: "conflitto" (as Italian physios say it; Spanish
    "pellizcar" was a calque). For the shoulder blades "stringere".
26. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Possessive brand names ("ExRx's", "NASM's", "CrossFit's")
    take "di": "di ExRx", "di NASM", "di CrossFit" (the bare name stays
    whole). "good morning" is a phrase loanword: "good" alone is English (no
    "Good Mornings" plural). A bare "WHO" or "US" reads as English: write
    "OMS" (Organizzazione mondiale della sanità) and "USA". "full" is English:
    "Corpo intero", never "full body". "Apple Account" passes ("account" is a
    listed loanword).
27. **Score and check-in words match their buttons**: the check-in answers
    (Raggiunto / Quasi / Mancato) are the same words in the FAQ that explains
    them; "Close" is never "Chiudi" there.
28. **The Ask bar keeps MUSQ and stays short** ("Hai domande?
    Chiedi a MUSQ", at most 30 characters on one line); every sentence that names
    the chat writes "Chiedi a MUSQ" in “ ” when it is a name ("con “Chiedi a
    MUSQ”"), never "Domande a MUSQ".
29. **Photos and Today**: "Salva in Foto" (Apple's app name), "nella sezione
    “Oggi”" (a place), never a bare "Foto" or "Oggi" as a place.
30. **Pregnancy and medical copy** keeps its meaning and names the people
    without gender: "il medico o l’ostetrica" ("chiedi al tuo medico o
    all’ostetrica"), "il via libera del medico"; trimesters "primo, secondo,
    terzo trimestre".

## Twelve example pairs

| English | it |
|---|---|
| Keep wrists stacked (pill) | Polsi allineati |
| Knees soft (pill) | Ginocchia morbide |
| Lie on the flat bench with your eyes under the bar. | Stenditi sulla panca piana, con gli occhi sotto il bilanciere. |
| Standing square with locked knees, so the body sways with every press. (mistake) | Stare in piedi in posizione frontale, con le ginocchia bloccate, così il corpo oscilla a ogni spinta. |
| COMMON MISTAKE | ERRORE COMUNE |
| Recovering: %@ | In recupero: %@ |
| Delete %@? | Eliminare “%@”? |
| You're all set! | Tutto pronto! |
| New PR! %@ %@ 🏆 | Nuovo record! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Usa due dischi sottili da 2,5–5 kg, uno sotto ogni tallone. Va bene anche una tavoletta sottile. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | GRATIS · %1$#@lessons@ · %2$d MIN, forms one %1$d LEZIONE / other %1$d LEZIONI |
| Add a bar: Romanian Deadlift | Aggiungi un bilanciere: Romanian Deadlift |

("Tutto pronto" agrees with "tutto", not the member; the mistake is an
infinitive phrase with no "tu".)

## Sources (checked 2026-12-20)

Apple's Italian words:

- Sleep stages ("puoi visualizzare le ore e la percentuale che hai trascorso
  in Veglia, REM, Principale o Profondo"), "Apri l’app Salute sull’iPhone",
  "Apri l’app Sonno su Apple Watch", "full immersion Sonno", and Apple
  addressing the reader with "tu" ("Assicurati di indossare il tuo Apple
  Watch"): Apple Support (Italia), https://support.apple.com/it-it/108906.
  Awake is "Veglia", not "Sveglio".
- Activity rings ("L’anello rosso Movimento…", "L’anello verde
  Esercizio…", "L’anello blu “In piedi”…"; UI names quoted with “ ”):
  https://support.apple.com/it-it/guide/watch/apd3bf6d85a6/watchos
- “Consenti notifiche” ("Disattiva “Consenti notifiche”."), "schermata di
  blocco", "Centro Notifiche", "banner", "Mostra anteprime", "Tocca": iPhone
  User Guide (Italia), https://support.apple.com/it-it/guide/iphone/iph7c3d96bab/ios
- “Accedi con Apple” ("Che cos’è “Accedi con Apple”?") and "Apple Account"
  kept in English ("Devi aver effettuato l’accesso al tuo Apple Account"):
  https://support.apple.com/it-it/102609; also "Se gli acquisti sono stati
  limitati sull’Apple Account", https://support.apple.com/it-it/127290
- "attività in tempo reale" (Live Activities): iPhone User Guide (Italia),
  section "Visualizzare le attività in tempo reale nella Dynamic Island",
  https://support.apple.com/it-it/guide/iphone/iph6534c01bc/
- "il tab Oggi" for the App Store's Today tab: Apple Newsroom Italia (App
  Store redesign, 2017), https://www.apple.com/it/newsroom/ (MUSQ writes
  "sezione" instead of the English "tab").
- Numbers: Foundation's it_IT NumberFormatter on this Mac (2026-12-20): 4000
  (no separator with four digits), 10.000, 1.234.567, 2,5, 25%; "2,5 kg";
  clock 10:00; dates in lower case ("domenica 20 dicembre").
- Fine, Annulla, Modifica, Salva, Elimina, Ripristina acquisti, Dettatura,
  Energia attiva, Fotocamera, Riproduci are the iOS system wording (not all
  found verbatim on a support page in this check; "Ripristina acquisti" is
  what Italian App Store apps write).

Italian fitness apps and coaching sites (sets, reps, warm-up, address form):

- Freeletics, Italian App Store listing (tu: "Allenati dove e quando
  vuoi…", "Il tuo personal trainer è pronto."; allenamento, workout,
  riscaldamento, serie, Coach, personal trainer, corpo libero):
  https://apps.apple.com/it/app/id654810212
- Nike Training Club, Italian App Store listing (tu: "Allenati come vuoi e
  raggiungi i tuoi obiettivi…"; allenamento / allenamenti, trainer, forza):
  https://apps.apple.com/it/app/id301521403
- Technogym app page (tu: "Affidati a Technogym AI Coach…", "Scegli tra oltre
  1.000 workout…"; allenamento, workout, coach, sessione, programma, routine,
  cardio, stretching, pesi liberi): https://www.technogym.com/it-IT/technogym-app/
- Virtuagym: no Italian store text with these terms was found in this check.
- my-personaltrainer.it, Italian coaching articles (serie, ripetizioni,
  recupero between sets "recuperi di 1-3 minuti", riscaldamento,
  defaticamento, scheda for a training plan, superserie):
  https://www.my-personaltrainer.it/

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | Italian | Why |
|---|---|---|
| Hip flexors & quads (and lats, obliques) | Flessori dell’anca e quadricipiti | with its preposition: there is room for it |
| Let it rise slowly | Fai risalire piano la barra | "Lascialo" had nothing to refer to |
| 7 h 02 | 7h 02m | |
