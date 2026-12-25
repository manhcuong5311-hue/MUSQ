# German (de) style and glossary (2026-12-19)

Rules every German string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`de.lproj/Content.strings`),
the Foundations course (`de.lproj/Foundations.strings` plus
`de.lproj/Foundations.stringsdict` for its 13 count keys), the widgets,
InfoPlist, the friends' push texts, and the food names and words. English is
the source. The site has no German pages yet (musq-site: es, ja, ko, pt, vi,
zh), so this file sets every term; Apple's own German words come first where
the app names an Apple thing (sources at the end).

German of Germany, written so Austria and Switzerland read it too: ß (not ss),
Germany's words in the UI, Austrian and Swiss food words as other names of the
foods.

The 183 muscle and equipment names of the data, in their three casings, are in
`de_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang de OUT.json BATCH.json`.

Allowed loanwords: Training, Trainings, Cool-down, Cardio, Split, Coach, KI-Coach, Check-in, Setup, Feed, Balance, Snack, Scan, Scans, Curl, Curls, Crunch, Crunches, Hip Thrust, Hip Hinge, Kickback, Shrug, Shrugs, Face Pull, Good Morning, Plank, Dip, Dips, Step-up, Lockout, Deload, High Bar, Low Bar, Rack, Front Rack, Push, Pull, Recomp, Trap Bar, Safety Bar, Landmine, Battle Rope, Kettlebell, Miniband, Box, Tempo, Dynamic Island, Health, Fitness, in, was, will, also, all, Protein

(The last six are ordinary German words that are also English: "in der
App", "was du isst", "er will", "also", "all das", "Protein". The checker's
English-word list must not flag them in German.)

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or bent. German grammar
   goes around them, never into them: "So geht Barbell Bench Press", "3 Sätze
   Pull-Up", "Back Squat: Setup". No German article glued to a name when it
   would need a gender ("die Back Squat"): rephrase or use a label
   ("Übung: Back Squat"). A lower-case movement word in running English is not
   a name and is translated ("keep the squat upright" → "halte den Oberkörper
   in der Kniebeuge aufrecht").
2. **Muscles**: anatomical names in coaching text (großer Brustmuskel,
   Latissimus, Rückenstrecker); the short labels below for groups and parts
   (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never bent by the sentence (no article, no case
   ending): "In Erholung: Brust, Rücken", "Heute: Brust, Bauch & Rumpf. Los
   geht’s!", "Alex trainiert gerade: Beine". Not "Deine Brust erholt sich",
   not "Alex hat heute die Beine trainiert".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ, Premium, Pro (MUSQ Pro, Pro Jährlich). They
   take no German ending ("mit Pro", "Premium-Funktion", "MUSQ hilft dir").
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set. German word order often moves the verb or the
   number: **number them** when their order changes
   (`%2$lld von %1$lld Sätzen`). `%%` only where the English has it. Keep
   U+00A0 (no-break space) between a number and its unit, `**bold**` pairs,
   line breaks, `{parts}`-style placeholders, and `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it), both in
   characters. **German runs about 30% longer than English, and iOS does not
   hyphenate**: a long compound cannot wrap. In a short label choose the
   shorter word or two short words over one long compound
   ("Wiederholungen" → "Wdh." only where the room asks).

## German style

The German of a good German fitness app: plain, warm, direct, short. Address
the member with **du** (lower case, also dein, dich, dir), as Apple's German
support pages and German fitness apps (Freeletics, Hevy) do. **Never Sie.**

- **Register by kind**:

  | Kind | Form | Example |
  |---|---|---|
  | UI sentences, hints, FAQ, permission prompts | du, full sentences | „Trag deine Mahlzeit ein, dann siehst du deine Kalorien.“ |
  | Encouragement, advice | du-imperative, friendly | „Trink zwischendurch etwas Wasser.“ |
  | A step in iOS or the app | du-imperative | „Erlaube Mitteilungen in den Einstellungen.“ |
  | Setup steps, "Do this instead", correct cues and notes | du-imperative | „Halte den Rücken gerade.“ „Stell die Füße hüftbreit auf.“ |
  | Common mistakes (cue-mistake, mistake notes; English -ing) | infinitive phrase, a description, a period at the end | „Den Rücken rund machen.“ „Mit durchgestreckten Knien stehen.“ |
  | Mistake badges (UPPER CASE -ING) | short noun or participle phrase in capitals, no period | „RUNDER RÜCKEN“, „ABGESPREIZTE ELLBOGEN“ |
  | Pills, cue labels | short noun or infinitive phrase, no period | „Rücken gerade“, „Ellbogen eng“, „Knie leicht beugen“ |
  | Cue titles | noun phrase | „Stangenbahn“, „Ellbogenposition“ |
  | Buttons, tabs, chips | infinitive or noun | Speichern, Fertig, Bearbeiten, Hinzufügen, Eintragen |
  | Eyebrows (UPPER CASE English) | German in capitals | „HÄUFIGER FEHLER“, „SETUP“ |
  | Confirm-dialog titles | short question | „%@ löschen?“ |
  | Notifications | du, short, friendly | „Zeit fürs Training! 💪“ |

- **Imperatives**: one form per verb, the short form where German speaks it:
  stell, leg, nimm, zieh, drück, heb, setz, lass, geh, tipp (tippe in
  sentences: „Tippe auf „Fertig“.“), and the -e form where the short one
  reads wrong: halte, atme, senke, öffne, strecke, beuge.
- **Mistakes describe what the model shows**, as an infinitive phrase or a
  statement about the body part („Die Knie fallen nach innen.“). Never advice
  and never "nicht …!": „Nicht den Rücken runden!“ is wrong there. One form
  inside a lift's cues.
- **No gendered words for the member or a friend.** No "Anfänger",
  "Nutzer", "Sportler", "Freund/Freundin" for the reader or one friend
  ("dein Freund" reads as "your boyfriend"): use du, the friend's name, or
  "deine Freunde"; levels are words for the level (Einstieg, Mittel,
  Fortgeschritten). No gender stars or colons (Freund*innen): rephrase.
- **Capitals**: every noun and nominalised word is capitalised in German, in
  labels and sentences alike ("Oberer Rücken", "das Aufwärmen", "beim
  Absenken"). There is no Title Case: titles are sentence case with the nouns
  capitalised ("Beanspruchte Muskeln", "Häufiger Fehler"). UPPER CASE English
  stays UPPER CASE, with **ß written SS** there ("GROSSER BRUSTMUSKEL"), as
  `uppercased()` writes it.
- **Punctuation**:
  - Quotes: „…“ (nested ‚…‘). Example phrases too: „500 ml“.
  - Colon in a label: "In Erholung: Brust, Rücken" (rule 3). A colon inside a
    sentence only for a label; never to glue two clauses.
  - Lists: commas, "und" before the last item, no comma before "und".
  - Dash: the English em dash "—" between clauses is a German Gedankenstrich
    " – " (en dash with spaces); separators the English draws (" · ", "›",
    "→") stay as they are.
  - Ranges: en dash, no spaces ("3–5 Sätze", "8–12 Wiederholungen", "2–3
    min"); "bis" in running text where it reads better.
  - **"~" meaning "about" is "ca." or "etwa"**, never a bare "~": "~500 kcal"
    → "ca. 500 kcal".
  - Ellipsis "…"; a space before it when words are left out ("Döner,
    Currywurst …").
  - Apostrophe ’ ("geht’s", "gibt’s"); never an apostrophe before a genitive
    s ("Alex’ Training" only after s, x, z; otherwise "Lenas Training").
  - Fewer exclamation marks than the English; never ¿ ¡.
- **Numbers**: decimal comma (2,5 kg; BMI 18,5–24,9). Thousands with a point
  from five digits (10.000 Schritte, 12.500 kcal); a four-digit number has no
  separator (4000 Schritte), as the checker expects. Numbers the app formats at
  run time (`%@` from a formatter, `%lld`) follow the German locale by
  themselves: leave the placeholder as it is.
- **Units**: a space before every unit, as Apple's German writes it (2,5 kg,
  120 kcal, 30 min, 500 ml, 25 %); U+00A0 where the English has it. Symbols as
  in English (kg, lb, g, cm, m, km, mi, ml, kcal, h, min, s) and **l** for
  litres. Where the English writes a word (minutes, hours, seconds, steps,
  reps) write the German word ("30 Minuten", "2 Stunden", "45 Sekunden",
  "10 Wiederholungen"); "Min." and "Std." only where the room asks.
  Ordinals with a point ("1. Satz", "Platz 1"). The 24-hour clock ("um
  7:30 Uhr") from the formatter.
- **Loanwords**: only the ones in the "Allowed loanwords" line, where German
  gyms say them (Training, Split, Cardio, Cool-down, Setup, Lockout, Deload,
  and lift names such as Curl, Crunch, Hip Thrust). Everything else is German:
  Satz (not Set), Wiederholung (not Rep), Aufwärmen (not Warm-up), Serie (not
  Streak), Vorlage (not Preset), Ziel (not Goal). Hyphenate a loanword
  compound: "Cardio-Einheit", "Setup-Schritt", "Push-Tag".
- **Compounds**: German writes compounds as one word ("Trainingsplan",
  "Kalorienziel"), with a hyphen after a name, a number or an abbreviation
  ("MUSQ-Konto", "3-Tage-Split", "KI-Coach", "Apple-Watch-App"). Never two
  loose nouns ("Training Plan"). In a short label prefer the short form
  ("Plan" over "Trainingsplan") to a compound that will not fit.
- **No translationese**:
  - no "Es ist wichtig, dass …" chains: say it ("Wichtig: …", or just the
    imperative);
  - no "man" where du reads;
  - no needless "Sie/es" for "it" and "they": repeat the noun when the
    reference is unclear;
  - no passive where an active verb reads ("wird von MUSQ berechnet" →
    "MUSQ berechnet");
  - no "in Bezug auf", "bezüglich" where a preposition does ("für", "bei");
  - "your" is not always "dein": "Track your weight" → "Gewicht eintragen".
- **Placeholders**: **a device** ("this %@" = iPhone or iPad, both neuter):
  "auf diesem %@", "auf deinem %@". **A time**: "um %@", "bis %@", "vor %@".
  **A weekday** (`weekday(.wide)`, "Montag"): "am %@", "%@:". **A date**:
  "am %@". **A muscle group or split day**: a label (rule 3). **A name**:
  "%@ trainiert gerade", never a German genitive glued to %@ ("%@s Training"
  breaks after s): "Training von %@".
- **VoiceOver strings**: full words, read aloud naturally ("3×10" → "3 Sätze
  à 10 Wiederholungen").

## Plural forms (one and other)

German has **two plural forms, "one" and "other"**. CLDR's "one" is 1 only:
**0 takes "other"** ("0 Sätze", "1 Satz", "2 Sätze"), so German needs no zero
forms (no `add_zero_forms.py` step, unlike pt-BR). Write both forms in every
String Catalog plural, widget plural and Foundations count key; each form
keeps its number specifier.

- Write each form in the case the sentence needs: "seit %lld Tagen" (dative
  plural), "1 Tag", "noch %lld Sätze". The number is the only thing that
  changes between the forms.
- A count that can be 0 reads fine in "other" ("0 Scans übrig"); a label
  form is clearer where the English is a sentence about a total ("Scans
  heute übrig: %lld").
- The 13 Foundations count keys need `de.lproj/Foundations.stringsdict`
  (`FOUNDATIONS_PLURALS.md`) with one and other; keep `Tip: %@` bare ("Tipp:
  %@").
- Food size words: the app uses "one" for every amount up to 1 ("½ Ei",
  "1 Ei") and "other" above ("1½ Eier", "2 Eier"): `FoodLanguage.
  pluralCategory` (count ≤ 1). A word with one form for both writes it twice
  ("Stück", "Teller").

## iOS and Apple names

Apple's own German names, as iOS shows them. The ones marked ✓ were checked on
Apple's German support pages on 2026-12-19 (sources at the end); the others
are iOS's German UI words.

| English | de |
|---|---|
| Settings (iOS) | Einstellungen ✓ ("in den iOS-Einstellungen" where it could be read as MUSQ's) |
| Settings › MUSQ | Einstellungen › MUSQ |
| the Health app; Apple Health (the integration) | Health ✓: "die Health-App", "in der App „Health“"; a row or title "Apple Health" stays Apple Health |
| Apple Watch, Watch | Apple Watch ✓ (in full where the English says Watch) |
| iPhone, iPad, App Store, Siri | kept (das iPhone, das iPad) |
| Apple Account | Apple-Account ("deinem Apple-Account", "Einstellungen › Apple-Account › Abonnements"; the hyphen also keeps the check from reading "Account" as English left over) |
| Sign in with Apple | Mit Apple anmelden ✓ |
| sign in / sign out | anmelden / abmelden |
| Restore Purchases | Käufe wiederherstellen |
| subscription; manage subscription | Abo (Abonnement in legal text); Abo verwalten |
| Photos (app), Camera | Fotos ("in der App „Fotos“ sichern"), Kamera |
| Fitness (iPhone app), Activity (Watch app) | Fitness ✓, Aktivität ✓ |
| Move / Exercise / Stand rings | Bewegen / Trainieren / Stehen ✓ (only where the app shows Apple's rings) |
| Active energy | Aktive Energie |
| Lock Screen; Home Screen | Sperrbildschirm; Home-Bildschirm |
| Live Activities | Live-Aktivitäten |
| Dynamic Island | Dynamic Island |
| Notifications; Allow Notifications | **Mitteilungen** (never Benachrichtigungen); Mitteilungen erlauben ✓ |
| Focus | Fokus |
| Dictation; microphone; speech recognition | Diktierfunktion; Mikrofon; Spracherkennung |
| Delete (button) | Löschen ("%@ löschen?" as a title) |
| Done (button closing a sheet) | Fertig |
| Cancel; Edit; Save; Share | Abbrechen; Bearbeiten; Speichern; Teilen |
| Sleep stages Awake / REM / Core / Deep (chips, chart) | Wach / REM / Kern / Tief |
| the same in a sentence | wach, REM-Schlaf, Kernschlaf, Tiefschlaf ✓ ("Wachzustand" ✓ where Apple's sentence says "im Wachzustand") |
| tap; double-tap (VoiceOver) | tippen ("Tippe auf …"); doppeltippen |

## Tabs, features and brands

| English | de |
|---|---|
| Today · Train · Exercises · Progress · Friends · Profile (tab.*) | Heute · Training · Übungen · Fortschritt · Freunde · Profil (10 pt, one line: 5–11 characters; Fortschritt is the longest, inside tab.progress's max 16) |
| the Today tab in a sentence | der Tab „Heute“ ("im Tab „Heute“"; a bare "heute" reads as "today") |
| Scan (tab button: scan a meal) | Scannen |
| Log (tab button: log food by words; button "Log") | Eintragen (9, the key's max) |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Pro holen / Premium holen |
| Free (the free plan) | Kostenlos |
| free trial | kostenloser Testzeitraum |
| subscribe; yearly / monthly | abonnieren; jährlich / monatlich (Pro Jährlich, Pro Monatlich) |
| %@/year, %@/month | %@/Jahr, %@/Monat |
| Renews at %@ a year / a month | Verlängert sich für %@ pro Jahr / pro Monat |
| AI, AI coach | KI, KI-Coach |
| Ask MUSQ (the chat) | MUSQ fragen |
| meal scan; scan a meal; a scan (one use) | Mahlzeiten-Scan; Mahlzeit scannen; ein Scan |
| Read this meal (button); read (the AI reads the photo or words) | Mahlzeit erkennen; erkennen |
| Quick log | Schnelleintrag |
| My meals (saved meals) | Meine Mahlzeiten |
| food table (MUSQ's food list) | Lebensmittelliste |
| Goal (what the member aims for; the Goal page) | Ziel; Ziel-Seite |
| goal photo | Zielfoto |
| goal, target (a number: steps, protein, weekly sets) | Ziel ("Schrittziel", "Proteinziel") |
| Aim for %lld g | Ziel: %lld g |
| Balance (Eat · Sleep · Train) | Balance (Essen · Schlaf · Training) |
| Strong · On track · Building · Getting going (Balance words) | Stark · Auf Kurs · Im Aufbau · Kommt in Gang |
| Needs attention | Ausbaufähig |
| Check in (Balance); a check-in; Sunday check-in (Goal); evening check-in | einchecken (button "Check-in"); der Check-in; Sonntags-Check-in; Abend-Check-in |
| Your journey | Dein Weg |
| Foundations (the x-ray course); lesson | Grundlagen (Grundlagenkurs); Lektion |
| training tips | Trainingstipps |
| key tips (what is free) | wichtigste Tipps |
| x-ray, in x-ray | Röntgen ("Röntgenansicht", "Röntgen-Demo") |
| cue (tip on the model); FORM CUES | Tipp; TECHNIKTIPPS |
| pill (label on the model) | Label (never shown) |
| common mistake; COMMON MISTAKE | häufiger Fehler; HÄUFIGER FEHLER |
| Do this instead; Why it matters | So geht’s richtig; Warum das wichtig ist |
| ghost (the mistake drawn on the model) | Fehlerfigur |
| the model, the 3D model (the figure) | Modell, 3D-Modell |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | Röntgenmodell; MODELL KONNTE NICHT GELADEN WERDEN |
| NO MODEL YET; MODEL ONLY · NO COACHING YET | NOCH KEIN MODELL; NUR MODELL · NOCH KEINE TIPPS |
| Setup (tab, drawer, eyebrow) | Setup |
| cheer (friends: button, verb); a cheer; Cheers (setting) | anfeuern (button "Anfeuern"); Anfeuerung; Anfeuerungen |
| nudge (friends) | anstupsen |
| nudge (a reminder notification) | Erinnerung |
| friend code; friend profile | Freundescode; Freundesprofil |
| feed | Feed |
| streak | Serie ("%lld Tage in Folge") |
| due | steht an ("Heute steht an: …") |
| so far | bisher |
| typed in by hand | von Hand eingegeben |
| within 24 hours | innerhalb von 24 Stunden |
| your OK; the doctor's OK | deine Zustimmung; ärztliche Freigabe |
| score (a pillar's or Balance's 0–100 number) | Wert ("Wert: %lld", "kein Wert"); "not a medical score" → "kein medizinischer Wert" |
| … is paused for now. Try again later. | … ist gerade pausiert. Versuch es später noch einmal. |
| Sign in to … (generic) | Melde dich an, um … ("Melde dich an, um Freunde zu nutzen.") |
| worked out on the device and never saved | auf dem Gerät berechnet und nie gespeichert |
| %@ + %lld more | %@ + %lld weitere |
| About right (eating against the plan) | Im Plan |
| progress chart | Fortschrittsdiagramm |
| history (an exercise's; weigh-ins) | Verlauf |
| round (of a split) | Durchgang |
| Teal (colour option) | Petrol |
| a Foundations line whose English is a pill's | the pill's words |
| muscle group; group (Train cards, presets, recovery colours) | Muskelgruppe ("pro Muskelgruppe", "für jede Muskelgruppe", "Rot: Die Muskelgruppe erholt sich noch"); bare Gruppe only in the short label "%lld Gruppen" and as a repeat in one sentence |
| Recomp | Recomp ("Recomp: %@") |
| Finish your plan | Plan fertigstellen (button "Plan fertigstellen"; hints name the button) |
| daily activity (onboarding, the calorie plan) | Alltagsaktivität |
| last night (sleep) | letzte Nacht |
| wind-down (reminder, notification) | Abschalten ("Erinnerung zum Abschalten", "Zeit zum Abschalten") |
| Drag to turn · pinch to zoom (VoiceOver) | Ziehen zum Drehen · Aufziehen zum Zoomen |
| Connect (Apple Health); Connected / Not connected | verbinden; Verbunden / Nicht verbunden ("Check your connection", the network → "Prüfe deine Internetverbindung") |
| cancel (a subscription); until cancelled; Cancel anytime | kündigen ("bis du kündigst", "jederzeit kündbar"); the Cancel button and a timer stay Abbrechen |
| Hold (stretch type); Hold %lld s; hold times; Longest hold | Halten ("%lld s halten", "Haltezeiten", "Längste Haltezeit") |
| recovery estimates | Erholungsschätzung |
| trend (weight, body measures); Trending up. / Trending down. | Trend ("Trend steigend / fallend"; never "Tendenz") |
| the quick log's Walk tile, named in a sentence | „Gehen“ (the tile's own word: the tile reads GEHEN, max 9; a walk itself stays Spaziergang) |
| %lld to go (a status line on its own: Today steps, widget, Train card) | Noch %lld (capital, next to „Ziel erreicht“) |
| Balance parts | Bereiche |

## Training terms

| English | de |
|---|---|
| set, sets | Satz, Sätze ("3 Sätze", "3 × 10" stays) |
| rep, reps | Wiederholung, Wiederholungen ("10 Wiederholungen"; "Wdh." only where tight: "3 × 10 Wdh.") |
| warm-up; warm-up set | Aufwärmen; Aufwärmsatz |
| cool-down | Cool-down |
| rest (between sets); rest day; rest timer | Pause; Ruhetag; Pausentimer |
| workout; training | Training ("dein Training heute", "Trainings" in the plural); a workout Apple's Health records → Training too (Apple's German word) |
| session | Einheit (Trainingseinheit where it must be clear) |
| split (training split) | Split ("3-Tage-Split") |
| preset; Preset 2 | Vorlage; Vorlage 2 |
| plan (training plan; calorie plan; subscription) | Plan (Trainingsplan, Kalorienplan; "Tarif" only on the paywall where it must be clear) |
| on course | auf Kurs |
| personal record; PR (tag) | persönlicher Rekord; Rekord (the tag, max 7) |
| New PR! | Neuer Rekord! |
| volume (weight × reps) | Volumen |
| tempo; pace | Tempo; Tempo |
| effective sets | effektive Sätze |
| deload | Deload-Woche |
| 1RM, RIR, RPE | kept |
| form, technique | Ausführung, Technik |
| range of motion, full range | Bewegungsumfang, voller Bewegungsumfang |
| lockout; lock out | Lockout (cue titles, pills: "Lockout oben"); durchstrecken ("Arme durchstrecken") |
| locked (knees, arms); lock the knee; straight but not locked | durchgestreckt; durchstrecken ("Das Standknie durchstrecken"); "gerade, aber nicht durchgestreckt" (never durchgedrückt / durchdrücken) |
| eccentric / concentric | Absenken / Heben (exzentrisch / konzentrisch where the English is technical); cue title The Negative → Negativphase |
| pause | Pause ("1 s Pause unten"); the Pause Squat's still hold → halten |
| momentum, swing | Schwung ("ohne Schwung", "Körperschwung") |
| brace (the core) | Rumpf anspannen (setups and pills: "Rumpf fest"); brace the abs → Bauch anspannen |
| squeeze (glutes; at the top) | Po anspannen; Anspannung oben |
| neutral spine / grip | neutrale Wirbelsäule / Neutralgriff (pills with a 14–16 budget keep "Rücken neutral", "Neutraler Rücken") |
| hip hinge; hinge at the hips | Hip Hinge; aus der Hüfte nach vorn beugen |
| hips | Hüfte (the joint: hinge, extension, "hips through" → "Hüfte ganz strecken"); Po (moving back, sitting down, sagging, rising: "Po nach hinten schieben", "Po sackt ab"; hips sag is always absacken, pill "Po sackt nicht ab", "kein Absacken"; durchhängen only for the lower back, the belly and hanging weights); Becken (level, square, rotation, one side dropping: "Becken gerade halten") |
| hip-width; shoulder-width | hüftbreit; schulterbreit ("etwa hüftbreit") |
| shoulder blades, scapula | Schulterblätter |
| retract / depress / protract / elevate (scapula); squeeze the shoulder blades | zusammenziehen / nach unten ziehen / nach vorn schieben / hochziehen ("Schulterblätter zusammen und nach unten"); squeeze → zusammenziehen (never zusammendrücken) |
| shrug; no shrug; shoulders shrugging up | Schultern hochziehen; Schultern unten; "die Schultern ziehen sich hoch" (with sich) |
| impingement | Einklemmen (in der Schulter) |
| torso; upper body; trunk (bracing) | Oberkörper (leaning, raising, upright, still); Oberkörper; Rumpf (bracing, rotation, anti-rotation) |
| lower back; upper back; mid-back | unterer Rücken; oberer Rücken; mittlerer Rücken |
| chest up, proud chest | Brust raus |
| flat back | gerader Rücken (pill "Rücken gerade"; never "flacher Rücken") |
| square (hips, shoulders, chest) | gerade ausgerichtet, parallel ("Becken gerade", "Schultern parallel") |
| knees caving in | Knie fallen nach innen |
| knees out | Knie nach außen |
| heel, toes, mid-foot, balls of the feet | Ferse, Zehen, Fußmitte, Fußballen |
| front heel / back heel | vordere Ferse / hintere Ferse |
| overhand / underhand / neutral / mixed / hook grip | Obergriff / Untergriff / Neutralgriff / Kreuzgriff / Hakengriff |
| grip (the hold); grip strength | Griff; Griffkraft |
| unrack / rerack | aus der Ablage heben / zurück in die Ablage |
| stabilizers | Stabilisatoren |
| primary / secondary (muscle) | primär / sekundär |
| HIGH / MODERATE / LOW ACTIVATION | HOHE / MITTLERE / GERINGE AKTIVIERUNG |
| Muscles Worked | Beanspruchte Muskeln |
| variation; stance (the picker) | Variante; Position |
| working arm / leg / elbow / shoulder / foot / knee | Arbeitsarm / Arbeitsbein / arbeitender Ellbogen / … (pills: "Arbeitsarm") |
| lean back | zurücklehnen ("sich zurücklehnen", pill "Nicht zurücklehnen", badge "ZURÜCKGELEHNT"; never "zurücktreten": that is a step back); lean away → weglehnen |
| drift; drifting | wandern ("Die Stange wandert nach vorn", wegwandern, auseinanderwandern; badge "STANGE WANDERT NACH VORN"; never driften) |
| rock; rocking (the body, torso, hips); no rocking | schaukeln ("Kein Schaukeln", "Kein Zurückschaukeln", badge "ZURÜCKGESCHAUKELT"; never wippen); tight pills may say ruhig ("Körper ganz ruhig") |
| bounce; bouncing (reps, heels, hips); no bouncing | federn ("Kein Federn", "federn lassen"); abprallen for a bar bouncing off the chest or floor |
| flare the ribs; ribs flared | die Rippen öffnen; "Rippen offen" (badge "RIPPEN OFFEN"); abspreizen is for the elbows only |
| spine long; stand tall | Wirbelsäule lang; aufrecht stehen |
| X Path (cue title) | Stangenbahn, Ellbogenbahn (table below) |
| arc | Bogen |
| at the bottom; out of the bottom | unten, am tiefsten Punkt; aus der tiefsten Position. Boden only for the floor |
| at the top | oben, am höchsten Punkt |
| arch the (lower) back (a mistake) | ins Hohlkreuz gehen (badge "HOHLKREUZ"); a held arch on the bench stays Brücke ("Brücke im Rücken") |
| under control; controlled; Control (cue title) | kontrolliert ("kontrolliert absenken"); Kontrolle |
| palms (facing) in | Handflächen zeigen zueinander (two hands); Handflächen zum Körper (one hand, arms at the sides) |
| forearms (planks, rollouts) | Unterarme ("auf den Unterarmen") |
| stretch, stretched position | Dehnung, gedehnte Position ("Dehnung unten") |
| rack position; front rack | Rack-Position; Front Rack |
| Short, even steps | Kurze, gleichmäßige Schritte |
| elbows pinned to your sides (pill) | Ellbogen am Körper |
| to straight arms (pill) | bis die Arme gestreckt sind |
| feet flat (planted) | ganze Fußsohle am Boden (never "flache Füße": that is flat-footedness) |
| pull the slack out of the bar | Spannung in die Stange bringen |
| lower leg | Unterschenkel (Schienbein or Wade as the English means the front or the back) |
| strict (press, raise) | ohne Schwung |
| hold (a static hold) | halten ("oben halten", "Halteposition") |
| still (a body part, pills) | ruhig ("Ellbogen ruhig", "Oberkörper ruhig") |
| tension (on a muscle) | Spannung ("Spannung halten", "die Spannung geht verloren") |
| lever | Hebel |
| elbows tucked (in) | Ellbogen eng (pills); badge ELBOWS TUCKED → ELLBOGEN ZU ENG |
| elbows flaring (a mistake) | Ellbogen abspreizen (badge "ABGESPREIZTE ELLBOGEN"); one word everywhere |
| push (drive) the floor away | den Boden wegdrücken |
| front shoulder(s) | vordere Schulter |
| belly, stomach (row to the belly) | Bauch |
| handle (a dumbbell's, a machine's, a cable's, a kettlebell's); switch hands | Griff; Hand wechseln |
| row (the verb, pills) | ziehen ("zur Hüfte ziehen"); the movement is Rudern |
| hands X to Y (load passes on) | verlagert … auf ("verlagert die Arbeit auf den Trizeps") |

Movement words (when they are not an exercise's name), as German gyms say
them: squat → Kniebeuge, deadlift → Kreuzheben, Romanian deadlift →
rumänisches Kreuzheben, lunge → Ausfallschritt, plank → Plank (Unterarmstütz
in a sentence), push-up → Liegestütz, pull-up → Klimmzug, chin-up → Klimmzug
im Untergriff, dip → Dip, row → Rudern, bench press → Bankdrücken, overhead
press → Überkopfdrücken, press (generic) → Drücken, curl → Curl, leg curl →
Beincurl, leg extension → Beinstrecken, fly → Fliegende, raise → Heben
(lateral raise → Seitheben), pulldown → Latziehen, pushdown →
Trizepsdrücken am Kabel, skull crusher → Stirndrücken, shrug → Shrug, carry
→ Tragen, extension → Strecken, kickback → Kickback, hip thrust → Hip
Thrust, bridge → Brücke, step-up → Step-up, crunch → Crunch, face pull →
Face Pull, good morning → Good Morning, pulse → nachfedern (never Puls).
Push → Push (split) / drücken; pull → Pull / ziehen.

### Cue titles

One English title, one German title: the thing as a noun phrase, at most 30
characters (the HÄUFIGER FEHLER banner fits it).

| English | de | English | de |
|---|---|---|---|
| Bar Path | Stangenbahn | Bar Position | Stangenposition |
| Press Path | Druckbahn | Row Path | Zugbahn |
| Elbow Path / Hand Path / Arm Path | Ellbogenbahn / Handbahn / Armbahn | Fly Arc | Bogen der Fliegenden |
| Elbow Position / Angle / Height / Bend | Ellbogenposition / Ellbogenwinkel / Ellbogenhöhe / Ellbogenbeugung | Elbow Checkpoint | Ellbogen-Check |
| Scapular Position; Shoulder Blades | Schulterblattposition; Schulterblätter | Shoulder Position | Schulterposition |
| Grip; Grip & Lats; Grip & Shoulder Blades | Griff; Griff & Latissimus; Griff & Schulterblätter | Grip and Wrist(s); Grip & Forearms | Griff & Handgelenk(e); Griff & Unterarme |
| Wrist Stacking | Handgelenk über Unterarm | Range of Motion | Bewegungsumfang |
| Torso Position / Angle / Control | Oberkörperposition / Oberkörperwinkel / Oberkörperkontrolle | Trunk Control | Rumpfkontrolle |
| Core Bracing; Trunk Bracing; Bracing | Rumpfspannung; Rumpfspannung; Spannung | Upper Body | Oberkörper |
| Knee Tracking; Front Knee Tracking | Knieführung; Führung vorderes Knie | Knee Alignment; Knee Angle | Knieausrichtung; Kniewinkel |
| Hip Hinge; Hip Extension; Hip Position | Hip Hinge; Hüftstreckung; Hüftposition | Pelvic Tilt | Beckenkippung |
| Spine Position; Back Position | Wirbelsäulenposition; Rückenposition | Head Position | Kopfposition |
| Leg Drive; Foot Drive; Forward Drive | Beinschub; Fußdruck; Schub nach vorn | Leg Position | Beinposition |
| Foot Position / Placement / Setup; Feet | Fußposition / Fußstellung / Fuß-Setup; Füße | Stance; Base; Base Position | Stand; Basis; Grundposition |
| Depth; Squat Depth; Full Depth | Tiefe; Kniebeugentiefe; volle Tiefe | Step Length | Schrittlänge |
| Body Swing | Körperschwung | Body Line; Body Position; Body Control | Körperlinie; Körperposition; Körperkontrolle |
| Control; Controlled Balance | Kontrolle; kontrolliertes Gleichgewicht | Tempo; The Negative | Tempo; Negativphase |
| Top Squeeze; Top Lockout | Anspannung oben; Lockout oben | External Rotation | Außenrotation |
| Pull Target | Zugziel | Pad Position | Polsterposition |
| Upper Arm Position | Oberarmposition | Hand Position | Handposition |
| Bench Contact | Kontakt zur Bank | Load Position | Lastposition |
| Goblet Hold | Goblet-Haltung | Hang | Hängen |
| Rope Split | Seil auseinanderziehen | Arm Angle | Armwinkel |

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "weiche Knie" (that means fear in German),
"weiche Ellbogen", "lockere Knie".

| English | de |
|---|---|
| soft knees, knees unlocked (sentence) | Knie leicht gebeugt, Knie nicht durchgestreckt |
| Knees soft (pill) | Knie leicht gebeugt |
| Soft knees, fixed | Knie leicht gebeugt und fixiert |
| soft elbows (sentence) | Ellbogen leicht gebeugt |
| Soft, fixed elbow(s) (pill) | Ellbogen leicht gebeugt, fixiert |
| Arms long, elbows soft | Arme gestreckt, Ellbogen leicht gebeugt |
| the elbows soften / knees soften into a bend | die Ellbogen beugen sich leicht / die Knie beugen sich |
| arms long, legs long | Arme gestreckt, Beine gestreckt (never "lange Arme", "Beine lang"; a pill under 15 characters → "Beine gerade") |
| tall (stand tall, sit tall, stay tall) | aufrecht ("aufrecht stehen", pill "Aufrecht bleiben") |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | de | English | de |
|---|---|---|---|
| Chest | Brust | Abs & Core | Bauch & Rumpf |
| Back | Rücken | Glutes | Gesäß |
| Shoulders | Schultern | Quads | Quadrizeps |
| Biceps | Bizeps | Hamstrings | Beinbeuger |
| Triceps | Trizeps | Calves | Waden |
| Forearms | Unterarme | Adductors | Adduktoren |

"Abs" next to one other group (muscleGroup.abs.pair, max 7) → "Bauch". In a
sentence: Po or Gesäßmuskeln, vordere Oberschenkel (Quadrizeps), hintere
Oberschenkel (Beinbeuger).

**Library filter**: All → Alle; Chest → Brust; Back → Rücken; Shoulders →
Schultern; Arms → Arme; Legs → Beine; Core → Rumpf.

**Muscle parts** (labels): Front delts → Schulter vorne; Side delts →
Schulter seitlich; Rear delts → Schulter hinten; Lats → Latissimus; Upper
back → Oberer Rücken; Lower back → Unterer Rücken; Traps → Nacken; Obliques
→ Seitlicher Bauch (16, the label's max; "schräge Bauchmuskeln" in coaching
text).

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all: Brust, Rücken,
Schultern, Arme, Beine, Bauch, Ganzkörper. bodyPart.label.*: the same words
(German nouns take no case change in a label).

**Anatomical names** (coaching text, Muscles Worked; all casings in
`de_names.json`; the owner's list first):

| English | de | English | de |
|---|---|---|---|
| Pectoralis Major | großer Brustmuskel | Upper / Middle / Lower Pectoralis | oberer / mittlerer / unterer Brustmuskel |
| pectoralis minor | kleiner Brustmuskel | Serratus Anterior | vorderer Sägemuskel |
| Anterior / Lateral / Posterior Deltoid | vorderer / seitlicher / hinterer Deltamuskel | Rotator Cuff | Rotatorenmanschette |
| Supraspinatus / Infraspinatus / Subscapularis | Obergrätenmuskel / Untergrätenmuskel / Unterschulterblattmuskel | Teres Major / Minor | großer / kleiner Rundmuskel |
| Latissimus Dorsi | Latissimus (breiter Rückenmuskel, where a sentence explains it) | Rhomboids | Rhomboiden |
| Trapezius; Upper / Middle / Lower Trapezius | Trapezmuskel; oberer / mittlerer / unterer Trapezmuskel | Levator Scapulae | Schulterblattheber |
| Erector Spinae | Rückenstrecker | quadratus lumborum | quadratischer Lendenmuskel |
| Biceps Brachii | Bizeps | Triceps Brachii; long head | Trizeps; langer Trizepskopf |
| Brachialis | Brachialis | Brachioradialis | Brachioradialis |
| Forearm / Wrist / Finger Flexors | Unterarmbeuger / Handgelenkbeuger / Fingerbeuger | Forearm / Wrist Extensors; Extensor Digitorum | Unterarmstrecker / Handgelenkstrecker; Fingerstrecker |
| Flexor Digitorum Superficialis / Profundus | oberflächlicher / tiefer Fingerbeuger | Flexor Pollicis Longus | langer Daumenbeuger |
| flexor / extensor carpi radialis | speichenseitiger Handbeuger / Handstrecker | pronator teres; supinator | runder Einwärtsdreher; Auswärtsdreher |
| Rectus Abdominis | gerader Bauchmuskel | Transverse Abdominis | querer Bauchmuskel |
| Obliques | schräge Bauchmuskeln | Hip Flexors | Hüftbeuger |
| Gluteus Maximus / Medius / Minimus | großer / mittlerer / kleiner Gesäßmuskel | deep hip rotators | tiefe Hüftrotatoren |
| Quadriceps; rectus femoris | Quadrizeps; gerader Schenkelmuskel | Hamstrings | Beinbeuger (hintere Oberschenkelmuskulatur, where a sentence explains it) |
| Adductors; Adductor Magnus / Longus | Adduktoren; großer / langer Adduktor | gracilis; pectineus | Gracilis; Kammmuskel |
| Abductors (in prose) | Abduktoren | core (in a muscle list) | Rumpfmuskulatur |
| Gastrocnemius | Gastrocnemius (Waden in a label) | Soleus | Schollenmuskel |
| Tibialis Anterior / Posterior | vorderer / hinterer Schienbeinmuskel | Fibularis Longus; peroneals | langer Wadenbeinmuskel; Wadenbeinmuskeln |
| toe flexors / extensors | Zehenbeuger / Zehenstrecker | neck flexors; thumb flexors | Halsbeuger; Daumenbeuger |
| standing-leg glutes / gluteus medius | Gesäßmuskeln des Standbeins / mittlerer Gesäßmuskel des Standbeins | posterior chain | hintere Kette |

The adjective of a muscle name declines with its article in a sentence ("den
großen Gesäßmuskel", "des vorderen Deltamuskels"), but a muscle name in a
list or after a colon stays as the names file writes it (rule 3). In prose,
after the first anatomical mention, the gym words read better: Brust, Lat,
Nacken, Schulter, Bizeps, Trizeps, Po, Beinbeuger, Quadrizeps, Waden, Bauch,
Unterarme. "core" in a sentence is Rumpf (Rumpfmuskulatur in a muscle list).
Wrist is Handgelenk, grip strength Griffkraft.

## Equipment and the library

Tags under titles and in library rows are the names of `de_names.json` (UPPER
CASE, ß as SS): LANGHANTEL, KURZHANTEL, KABELZUG, MASCHINE, KÖRPERGEWICHT,
KETTLEBELL, HANTELBANK, BAND, HANTELSCHEIBE, SZ-STANGE, TRAP BAR, SAFETY BAR,
LANDMINE, BATTLE ROPE, GÜRTEL, DIP-GÜRTEL, SPRINGSEIL, MEDIZINBALL,
GYMNASTIKBALL, SPRUNGBOX, RUDERGERÄT, SCHLITTEN, GLEITSCHEIBEN, BAUCHROLLER,
HANDGELENKROLLER, HANDTUCH.

**BODYWEIGHT is Körpergewicht**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Ohne Geräte".
Keep the two apart.

In prose: Stange (the bar), Langhantel, Kurzhantel, Kettlebell ("bell" alone
is the kettlebell), Hantelscheibe (weight plate), Kabelzug (the cable
machine: "oberer Kabelzug", "unterer Kabelzug"), Kabel (the cable itself),
Griff (handle), Seil (rope), gerade Stange, V-Griff, Gewichtsblock (weight
stack; never a bare "Block"), Maschine, Multipresse (Smith machine), Flachbank
/ Schrägbank / Negativbank, Rack, Ablage (J-hooks), Sicherheitsablagen (a
rack's safety pins; SAFETY BAR is the squat bar), Polster (arm, chest, thigh,
knee, leg pad), Rückenpolster (back pad, the bench's and the machines'),
Fußplatte (footplate), Laufwagen (the leg press or hack squat carriage; never
Schlitten: Schlitten is the push sled), Sitz (seat), Drehpunkt (machine pivot),
Matte (mat).

| English | de |
|---|---|
| Equipment; My equipment | Geräte; Meine Geräte |
| Beginner / Intermediate / Advanced | Einstieg / Mittel / Fortgeschritten (level words, not persons) |
| Stance (picker) | Position |
| Standard / Wide / Narrow / High / Low (stance options) | Standard / Weit / Eng / Hoch / Tief |
| Staggered; Kneeling; Standing | Versetzt; Kniend; Stehend |
| Upright; Bent-Over; Side Lean; Forward Lean | Aufrecht; Vorgebeugt; Seitlich geneigt; Nach vorn geneigt |
| High Bar / Low Bar | High Bar / Low Bar |
| Rope; V-Bar | Seil; V-Griff |
| pad; back pad; footrests; Support (cue title) | Polster ("Arme auf dem Polster"); Rückenpolster; Fußstützen; Stütze |
| mat | Matte |
| mini band | Miniband |
| legs stacked (lying on the side) | Beine übereinander |
| stirrup handle | Einhandgriff |
| the stacks (two weight stacks) | die beiden Gewichtsblöcke |
| platform (leg press, hack squat, calf machines, belt squat, standing leg curl) | Fußplatte ("Mitte der Fußplatte"); Stufe or Erhöhung for a step or block |
| box (step-ups, box jumps, box squats); box foot | Box; Fuß auf der Box |
| pulley; low pulley; two low pulleys | Kabelzug; unterer Kabelzug; zwei untere Kabelzüge (never a bare Rolle; "lowest pulley" → unterste Rolle) |
| dumbbell; the bell(s) in a dumbbell lift | Kurzhantel (never a bare Hantel in prose; two pills at their budget keep "Hantel(n)") |
| hooks: Smith machine / rack (J-hooks) | Haken ("in die Haken", "aus den Haken") / Ablage |
| plate under the feet | Erhöhung (a thin plate or board under the heels: "dünne Hantelscheibe" where the English says weight plate) |

Stance options are short words, not sentences about the reader. They sit in a
segmented control and must fit the item's `max` (10 characters with five
options).

## Splits

| English | de |
|---|---|
| Full Body; Full Body A / B | Ganzkörper; Ganzkörper A / B |
| Upper / Lower; Upper, Lower A | Oberkörper / Unterkörper; Oberkörper, Unterkörper A |
| Push / Pull / Legs; Push, Pull, Legs A | Push / Pull / Beine; Push, Pull, Beine A |
| Front / Back (split day) | Vorderseite / Rückseite |
| Bro split | Muskelgruppen-Split |
| Chest, Back (bro split day), Shoulders, Arms | Brust, Rücken, Schultern, Arme |
| Push day, Leg day, Upper day, Chest day | Push-Tag, Beintag, Oberkörpertag, Brusttag |
| Front day, Back day (Front / Back split) | Vorderseiten-Tag, Rückseiten-Tag |
| %@ day (a day the user named) | Tag: %@ (a label; never "%@-Tag") |
| SPLIT | SPLIT |
| Start %@ (Today's session button) | Start: %@ |

## Health and food

| English | de |
|---|---|
| steps | Schritte ("%lld Schritte", "10.000 Schritte") |
| walk; log a walk | Spaziergang; Spaziergang eintragen |
| water; glass; bottle | Wasser; Glas; Flasche |
| sleep (noun); bedtime | Schlaf; Schlafenszeit |
| nights (counted) | Nächte ("%lld Nächte") |
| calories, kcal | Kalorien, kcal |
| macros; protein, carbs, fat, fiber | Makros (Makronährstoffe in a sentence); Protein, Kohlenhydrate ("KH" where the label's max is under 13), Fett, Ballaststoffe |
| meal; breakfast, lunch, dinner, snack | Mahlzeit; Frühstück, Mittagessen, Abendessen, Snack |
| weight; weigh-in; body fat | Gewicht; Wiegen; Körperfett (Körperfettanteil for the %) |
| BMI, BMR, TDEE | BMI, Grundumsatz (BMR), Gesamtumsatz (TDEE) |
| lose fat / build muscle / maintain; Stay fit | Fett verlieren / Muskeln aufbauen / Gewicht halten; Fit bleiben |
| In a cut / bulk | In der Diät / In der Massephase |
| deficit / surplus | Kaloriendefizit / Kalorienüberschuss ("Defizit" alone where short) |
| cardio ("150–300 minutes of cardio a week") | Cardio ("150–300 Minuten Cardio pro Woche") |
| How did you eat today? (check-in) | Wie hast du heute gegessen? |
| eating against your plan | Essen im Vergleich zum Plan |
| Protein hit N of M days | Proteinziel an N von M Tagen erreicht (never "Protein hat … erreicht") |
| Aim for about N kcal | Ziel: ca. N kcal |
| Steps during your logged MUSQ workouts don't count | Schritte während deiner in MUSQ eingetragenen Trainings zählen nicht |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in German the
water and walk logs read digits and unit symbols only (ml, l, oz, km, mi,
min, h; no "Gläser", "Schritte" or "Minuten"), and the food log reads the
words of FoodWords-de. Write these exactly, with whole numbers, in „…“:

| English example | de example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | „500 ml“ oder „1 l“ |
| Say or type “2 glasses” | Sag oder tippe z. B. „500 ml“ |
| “30 minutes” or “4,000 steps” (walk, not understood) | „30 min“ oder „2 km“ |
| Say or type “walked 30 minutes” | Sag oder tippe z. B. „30 min“ |
| “2 eggs and a bowl of rice” | „2 Eier und eine Schüssel Reis“ |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 Döner und 2 Eier |
| chicken rice and iced tea (placeholder) | Brezel und Orangensaft |
| “phở bò” or “2 eggs”, “phở 450 kcal” | „Döner“ oder „2 Eier“, „Döner 450 kcal“ |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | „500 ml“, „30 min“, „Döner 650 kcal“ |
| “2 eggs, not 3” (fix for the AI) | „2 Eier, nicht 3“ |
| “fried in butter” (note) | „in Butter gebraten“ |
| Beef pho, Chicken rice… (My meals name) | Döner, Currywurst … |

The FoodWords-de tests hold the food phrases above and these: "2 Eier und eine
Schüssel Reis" (egg_boiled 2, vn.com_trang 1), "1 Döner und 2 Eier"
(tr.doner_kebab_sandwich 1, egg_boiled 2), "2 Eier" and "zwei gekochte Eier"
(egg_boiled 2), "Döner" (tr.doner_kebab_sandwich 1), "Currywurst"
(de.currywurst 1), "Döner 450 kcal" and "Döner 650 kcal"
(tr.doner_kebab_sandwich, kcal), "Schnitzel mit Pommes" (at.wiener_schnitzel
1, us.french_fries 1: two foods, as "mit" splits parts that are not one name),
"Brezel und Orangensaft" (de.brezel 1, orange_juice 1), and the negation "2
Eier, aber keinen Reis" (egg_boiled 2 only). "usual": Reis → vn.com_trang, Ei
→ egg_boiled, Kaffee → black_coffee, Döner → tr.doner_kebab_sandwich,
Schnitzel → at.wiener_schnitzel, Pommes → us.french_fries (each word has
rivals: the Dönerteller and the Vietnamese döner, the pork and chicken
cutlets, the Belgian fries). The food names hold their words as words of their
own (Ei, Reis, Döner, Schnitzel, Pommes, Currywurst, Brezel, Banane, Milch,
Orangensaft, Kaffee): "Gekochtes Ei" holds "Ei"; "Pommes frites" holds
"Pommes"; a compound such as "Dönerteller" does not hold "Döner".

FoodWords-de: "headFirst" false (the word a name is about comes last:
"Gekochtes Ei", "Gebratener Reis", "Orangensaft"), "segment" false (German
writes spaces; compounds are whole words, carried by the names and their
"aka"), "marksMatter" false (the app folds case and umlauts: "Doner" finds
"Döner", "Äpfel" finds "Apfel"), "speechLocales" ["de-DE"], "particles" [].
German says no "of" ("eine Tasse Kaffee", "200 g Reis"); numbers glue
("zweihundertfünfzig", "einundzwanzig"): list the glued ones members say
whole, and keep "numberJoiners" empty. "Pfund" is 500 g. Units: Schüssel,
Schale (bowl), Teller (plate and bowl), Portion (serving), Glas, Tasse, Becher
(glass), Stück (piece), Scheibe (slice), Dose, Flasche, Packung, Riegel, EL,
TL. Negation: kein / keine / keinen before the food, nicht after it ("den Reis
nicht"), ohne before a meal ("ohne Frühstück"). "spellings": the ae, oe, ue
forms a keyboard with no umlauts types (Doener → Döner, Kaese → Käse). Food
names: German as a member in Germany types it, nouns capitalised; a dish known
by its own name keeps it (Döner, Currywurst, Käsespätzle, Sushi, Paella);
Austrian and Swiss words in "aka" (Erdapfel, Paradeiser, Semmel, Weggli,
Topfen, Obers, Hendl, Poulet).

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat de: "Brust und Rücken",
"Brust, Rücken und Arme"), its parts are the bodyPart.* values above, and its
nudges are the app's four nudge keys: "Time to train! 💪" → "Zeit fürs
Training! 💪", "Drink some water 💧" → "Trink etwas Wasser 💧", "Log your meal
🍽️" → "Trag deine Mahlzeit ein 🍽️", "You've got this 🔥" → "Du schaffst das
🔥". The start sentences sit under the friend's name (the title) and put
{parts} after a colon, never with an article: "Training {parts} now." →
"Trainiert gerade: {parts}.", "Training {parts} now, same as you today." →
"Trainiert gerade: {parts}. Wie du heute.". The cheer: "Cheering you on
{emoji}" → "Feuert dich an {emoji}".

## Same English, different meaning

| English | Where | de |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Rücken |
| Back | back button | Zurück |
| BACK / FRONT | body-map views | HINTEN / VORNE |
| Back | split day of Front / Back | Rückseite |
| Set | one set (noun, button "Set": adds a set) | Satz |
| set | a verb ("Set your training days") | festlegen, einstellen |
| Done | habit grid: a day done | Erledigt |
| Done | button closing a sheet | Fertig |
| Close | button (the shared key, 12 places) | Schließen |
| Close | eating check-in: nearly reached | the check-in shows the shared key (Schließen): a flag for the owner, as in ja and ko |
| Log | button | Eintragen |
| log | noun | Eintrag |
| Add | the button (max 9: Journey row, meal editor) | Ergänzen ("Hinzufügen" is 10); "Add X" keys with room: "X hinzufügen" |
| Light | model colour | Hell |
| light | weight | leicht |
| Free | price, plan | Kostenlos |
| free weights | equipment | Freihanteln |
| Rest | between sets; the timer | Pause |
| Rest | a day without training | Ruhetag |
| Ready / Almost ready / Partly ready / Recovering | recovery status | Erholt / Fast erholt / Teilweise erholt / In Erholung |
| Ready | x-ray chip (set-up done) | Bereit |
| Lower / Push / Pull | split days | Unterkörper / Push / Pull |
| lower / push / pull | verbs in cues | absenken / drücken / ziehen |
| plan | calorie plan; training plan; subscription | Plan |
| check in / check-in | Balance action; Goal page, weekly | einchecken / Check-in |
| nudge | friends | anstupsen |
| nudge | reminder notification | Erinnerung |
| Stance | the picker | Position |
| Start %@ | Today's session button ("Start Push day") | Start: %@ |
| Goal / goal | the member's aim; a number to reach | Ziel |
| Showing up | Balance part | Dranbleiben |
| Hit it / Close / Missed | eating check-in answers; Missed also a Journey day | Geschafft / (Schließen, the shared key) / Verfehlt |
| About right / A bit off / Way off | eating against the plan | Im Plan / Etwas daneben / Weit daneben |
| KEY LIFTS | Progress › Strength | HAUPTÜBUNGEN |
| Overview · Body · Strength | Progress tabs | Übersicht · Körper · Kraft |
| Body | goal photo picker (the build) | Statur |
| Today | the tab; today | Tab „Heute“ in a sentence; heute; the button Add to Today: Zu „Heute“ hinzufügen |
| Train | the tab; the Balance pillar, nudge and Journey action | Training; Training |
| Profile | the tab and its page; a friend's profile | Profil; Profil |
| Exercise | an exercise (the library); Apple's Exercise ring | Übung; Trainieren |
| History | an exercise's sets; weigh-ins | Verlauf; Verlauf |
| Support | help (Settings); cue title (pads) | Support; Stütze |
| Skip | button (max 10) | Auslassen ("Überspringen" is 12) |
| Next | tag on the habit to do next (max 10) | Nächstes |
| Retry / Try again | buttons (max 11 / 17) | Wiederholen / Erneut versuchen |

## Lessons from the Spanish, Portuguese, Korean, Japanese and Chinese rounds (2026-12-16 … 12-19)

The reviewers fixed about 1,700 Spanish, 1,300 Portuguese, 2,000 Korean
strings, and the Japanese and Chinese groups of 12-19 (review notes in
`lang-scale/es`, `pt-BR`, `ko`, `ja`, `zh-Hant`). Each lesson below is a
German rule.

1. **One English term, one German term, in every batch.** Every round drifted
   between batches: workout, key lifts, recovery states, Setup, weight stack,
   handle, mat, pad, back pad, the leg-press carriage, "Showing up", food
   table, progress chart, history, daily activity, last night, wind-down, a
   split's round, score, trend, connect, hold, walk, muscle group. Use the
   tables above; when a word is not there, search the other batches' answers
   before choosing one. Recovery is always Erholt / Fast erholt / Teilweise
   erholt / In Erholung. Workout → Training. Key lifts → Hauptübungen. Setup →
   Setup. Weight stack → Gewichtsblock. Handle → Griff. Mat → Matte. Back pad
   → Rückenpolster, other pads → Polster. Carriage → Laufwagen (Schlitten is
   the sled). Muscle group → Muskelgruppe. Brace → Rumpf anspannen.
   Controlled → kontrolliert. Heel → Ferse. Hip width → hüftbreit. Walk →
   Spaziergang. Hold → Halten. Trend → Trend. Connect → verbinden. Score →
   Wert.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   gestreckt. Tall → aufrecht. Flat (back) → gerade; flat wrist →
   Handgelenk gerade; flat palms → Handflächen offen; flat foot (planted) →
   ganze Fußsohle am Boden. Square → gerade ausgerichtet / parallel.
   Shoulders rolling forward → Schultern fallen nach vorn. "Drive" → drücken
   ("mit den Füßen in den Boden drücken"). "Stack" (joints over each other)
   → über ("Handgelenk über dem Unterarm", "Knie über dem Fuß"). Hands level
   → in einer Linie mit dem Unterarm; thighs level → Oberschenkel parallel
   zum Boden. Heave → mit Schwung hochreißen. Lean back → zurücklehnen
   (never zurücktreten: that is a step back). Drift → wandern. Rock →
   schaukeln. Bounce → federn. Locked → durchgestreckt.
3. **Nothing that remarks on or agrees with the reader.** Spanish and
   Portuguese had hundreds of adjectives agreeing with the member. German
   predicate adjectives don't agree, but person nouns have a gender:
   no Anfänger, Sportler, Nutzer, Freund, Freundin for the member or one
   friend (use du, the name, a level word); a pill names the body part
   ("Rücken gerade", "Langsam absenken"), never a remark ("Gerade!").
4. **Cue titles name the thing** (table above). Never a sentence, never
   telegraphic ("Bahn" alone → "Stangenbahn"). At most 30 characters.
5. **Pills fit one line first.** Drop articles and the verb before anything
   else ("Halte die Ellbogen eng" → "Ellbogen eng"), and check
   `budget.one_line` in each item; two lines are allowed, but write a terser
   label first. One English pill has one German translation in every lift.
   Avoid a long compound in a pill: it can't wrap.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy"; write "Alex hat heute trainiert: Beine", "Empfohlen: %@",
   "Wasser eintragen: %@", "In Erholung: %@", "Start: %1$@ – %2$@", "Kein
   Eintrag: %@" (a weekday or a date in a label slot).
7. **Count sentences read for every number.** Portuguese had "0 dia". German
   0 takes "other": "0 Sätze" reads. Write each form in its case ("seit 1
   Tag", "seit %lld Tagen"), and avoid a word that changes with the number
   outside the plural ("%lld Satz übrig" for 1 and "Sätze" for the rest: both
   forms written). "%1$@ ca. %#@count@" puts "ca." outside the substitution.
8. **Words that read wrong in context.** Pulse (pulse squat) is nachfedern,
   never Puls. "the model lights X" → "am Modell leuchtet X auf". "a plate"
   under the feet is an Erhöhung or a Hantelscheibe as the English means.
   Tap is tippen; "due" is "steht an". "bell" alone is the Kettlebell. PR is
   Rekord.
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "etwa" ("etwa schulterbreit"); "or steamed" stays;
   "Stop before…" is not "Stop if…". Read the English twice for qualifiers
   (about → etwa / ca., slightly → leicht, only → nur, still → noch, each →
   jeweils, first → zuerst).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("Die Hüfte kommt zuerst hoch." or "Zuerst die Hüfte
    anheben."), not advice; never "Nicht …!" or "Vermeide …".
11. **Apple's words for Apple things** (Einstellungen, Mitteilungen, Health,
    Apple Account, Mit Apple anmelden, Fotos, Sperrbildschirm, Wach / REM /
    Kern / Tief, Dynamic Island), and "Apple Watch" in full where the English
    says Watch.
12. **Button words read back in sentences** are the buttons' own words, in
    „…“: the Add button is „Ergänzen“, so "Tap Add" → "Tippe auf
    „Ergänzen“"; "Try again" → „Erneut versuchen“. A label that only fits
    shorter keeps the meaning.
13. **The scan and goal-photo limits** say what is used up ("Deine Scans für
    heute sind aufgebraucht", "Deine Zielfotos für dieses Jahr sind
    aufgebraucht").
14. **The AI asks and the AI improves are different**: "Ask AI to improve" →
    "Die KI um Verbesserungen bitten" (not "Die KI verbessert sich").
15. **Lower-case lift words in prose** are translated where German has a
    word ("keep the squat upright" → "in der Kniebeuge aufrecht bleiben",
    deadlift → Kreuzheben, lunge → Ausfallschritt); where German gyms say the
    English word (push press, hip thrust, face pull) it stays, with German
    capitals ("beim Hip Thrust"). A capitalised exercise name in the English
    is a name and stays exactly (rule 1).
16. **"~" for "about" is "ca." or "etwa"** (the Korean ui-c lesson): "~%lld
    min" → "ca. %lld min", "~500 kcal" → "ca. 500 kcal". A dash is a range
    only.
17. **A subscription that "is on" is aktiv**, never "an" or "eingeschaltet"
    (that is a switch): "Pro Jährlich ist aktiv". A switch that is on is "an".
18. **The Today tab is the Tab „Heute“** in a sentence (the Korean ui-a
    lesson: a bare "heute" reads as "today"). The same for „Training“,
    „Fortschritt“.
19. **"Your X" is "dein X" only where German says it**: "your friend profile"
    → "dein Freundesprofil" (never "das Profil deines Freundes": that is
    someone else's, and "Freund" may read as boyfriend); "Track your weight"
    → "Gewicht eintragen".
20. **Food names: no amounts inside names or aka** (the Portuguese and Korean
    food lessons: "1 Scheibe", "ein Glas" in a name takes the member's amount
    or makes a bare unit match a food). Every name and aka belongs to one
    food only (two foods with the same aka: the parser picks the first). An
    aka never names a different food. Keep the English details (gekocht oder
    gedämpft, container sizes, mit Schale, trocken / gekocht).
21. **At the bottom / at the top** are unten / oben (am tiefsten / höchsten
    Punkt); Boden only for the floor (the Korean content-b lesson).
22. **Hips: the joint, the body, the pelvis** (the Korean and Japanese content
    lessons): hinge, extension and "hips through" → Hüfte; sitting back,
    sagging, rising, lifting off a seat → Po; level, square, rotation, one
    side dropping → Becken; width → hüftbreit.
23. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Possessive brand names ("ExRx's", "NASM's") are "von ExRx",
    "laut NASM", never "ExRxs". UPPER CASE stays UPPER CASE with SS for ß.
    German words that are also English (in, was, will, also, Protein) are in
    the "Allowed loanwords" line. A four-digit number takes no separator
    (4000), five and more a point (10.000).
24. **Balance and ring words** (the Japanese and Korean ui-c lessons): "Needs
    attention" is Ausbaufähig; the Train pillar in Balance sentences is
    Training; "Protein hit N of M days" keeps the goal ("Proteinziel an N von
    M Tagen erreicht"); "your estimate" of a self-logged night is "deine
    Schätzung"; ring words are short adjectives or nouns ("Im Plan", "Außer
    Plan"), never verbs.
25. **Water reminders keep "helps" and "can help"** ("hilft", "kann helfen"),
    and every part of the English sentence (the Japanese and Chinese ui-c
    lesson).
26. **Words for the Live Activity and the widget**: Island style "Bold" is the
    font weight Fett; "Time" over the elapsed timer is Dauer (not Uhrzeit).
27. **Foundations labels that carry a lift's name stay English** when the
    English is the name ("Lunge", "Squat" as labels of the lift); a lower-case
    lift word in a Foundations line is translated.
28. **Health and check-in words** (the Japanese and Chinese ui-a lessons):
    Apple Health connect = verbinden; evening check-in = Abend-Check-in;
    Balance "parts" = Bereiche; "et al." stays "et al."; deficit / surplus =
    Defizit / Überschuss; "under 7,500" is "unter 7500" (never "≤").
29. **Coaching words the content reviews fixed** (Japanese, Chinese, Korean
    content-a): back pad = Rückenpolster; lean back = zurücklehnen (Unify); row
    as a verb = ziehen; brace = Rumpf anspannen; strict = ohne Schwung;
    "hands X to Y" = "verlagert … auf"; elbow flare = abspreizen (one word in
    every batch); upper chest = obere Brust; palms facing in by the number of
    hands (table above); pulleys are set with "einstellen" ("Stell den
    Kabelzug auf Brusthöhe ein").
30. **Sign-in lines** are "Melde dich an, um …" (the Japanese ui-a lesson:
    one form), never "Bitte anmelden".

## Twelve example pairs

| English | de |
|---|---|
| Keep wrists stacked (pill) | Handgelenke gerade |
| Knees soft (pill) | Knie leicht gebeugt |
| Lie on the flat bench with your eyes under the bar. | Leg dich so auf die Flachbank, dass deine Augen unter der Stange sind. |
| Standing square with locked knees, so the body sways with every press. (mistake) | Gerade mit durchgestreckten Knien stehen, sodass der Körper bei jedem Drücken schwankt. |
| COMMON MISTAKE | HÄUFIGER FEHLER |
| Recovering: %@ | In Erholung: %@ |
| Delete %@? | %@ löschen? |
| You're all set! | Alles bereit! |
| New PR! %@ %@ 🏆 | Neuer Rekord! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Nimm zwei dünne Hantelscheiben (2,5–5 kg), eine unter jede Ferse. Ein dünnes Brett geht auch. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | KOSTENLOS · %1$#@lessons@ · %2$d MIN, forms one %1$d LEKTION / other %1$d LEKTIONEN |
| Add a bar: Romanian Deadlift | Stange hinzufügen: Romanian Deadlift |

## Sources for Apple's German words (checked 2026-12-19)

- Sleep stages (Wachzustand, REM-Schlaf, Kernschlaf, Tiefschlaf), the
  Health-App, du: Apple Support (Germany),
  https://support.apple.com/de-de/108906
- The App „Health“ and the App „Schlaf“ on Apple Watch, du:
  https://support.apple.com/de-de/guide/watch/apd830528336/watchos
- „Mit Apple anmelden“: https://support.apple.com/de-de/HT4895 and
  https://developer.apple.com/de/help/account/capabilities/about-sign-in-with-apple/
- Activity rings Bewegen / Trainieren / Stehen, the apps Aktivität (Watch) and
  Fitness (iPhone), du: https://support.apple.com/de-de/guide/watch/apd3bf6d85a6/watchos
- „Mitteilungen erlauben“ and Einstellungen, du:
  https://support.apple.com/de-de/120681
- The sleep chart's short chips (Wach · REM · Kern · Tief) follow the long
  names above; no Apple page shows the chips on their own.
- German fitness apps (address and gym words): Hevy's German App Store page
  (Satz, Wiederholungen, "Wdh.", Aufwärmsätze, Workout and Training both, du),
  https://apps.apple.com/de/app/hevy-gym-tracker-workout-log/id1458862350;
  Freeletics' (du only, Training, Übungen, Fortschritte, "AI-Coach",
  Warmups / Cooldowns), https://apps.apple.com/de/app/freeletics-workouts-fitness/id654810212;
  Gymondo (du, filters Ganzkörper, Oberkörper, „Bauch Beine Po“), as a
  German guide describes it: https://www.basicthinking.de/blog/gymondo-guide/

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | German | Why |
|---|---|---|
| Learn it in 42 seconds | In 42 Sekunden gelernt | "es" had nothing to refer to (die Grundbewegung, der Squat) |
| 7 h 02 | 7:02 h | |
