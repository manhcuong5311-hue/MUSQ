# French (fr) style and glossary (2026-12-19)

Rules every French string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`fr.lproj/Content.strings`),
the Foundations course (`fr.lproj/Foundations.strings` + `.stringsdict`),
the widgets, InfoPlist, the friends' push texts, and the food names and words.
English is the source. There is no French site yet (musq-site has es, ja, ko,
pt, vi, zh): the words below are this glossary's own, checked against Apple's
French support pages and French fitness apps (sources at the end), and the
other rounds' lessons are written in as French rules.

The 183 muscle and equipment names of the data, in their three casings, are in
`fr_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang fr OUT.json BATCH.json`.

Allowed loanwords: cardio, coach, coaching, fitness, squat, squats, curl, curls, crunch, crunchs, dips, rowing, burpee, burpees, kettlebell, kettlebells, landmine, split, splits, tempo, superset, supersets, hip thrust, face pull, good morning, kickback, leg curl, leg extension, box, scan, scans, smoothie, whey, brunch, muscle, muscles, calories

(The last three are plain French words the checker's English list also holds:
"Muscles sollicités", "calories" are right. Every other loanword is used only
where this glossary puts it.)

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or changed. French may
   put an article or a preposition before one, always masculine ("le Back
   Squat", "au Romanian Deadlift", "Comment faire le Barbell Bench Press"),
   and never elides into it in a way that changes it ("de l’Arnold Press" is
   fine: the name itself is whole). A lower-case movement word in running
   English is not a name and is translated ("keep the squat upright" → "garde
   le buste droit pendant le squat"; see "Movement words").
2. **Muscles**: anatomical names in coaching text ("grand fessier", "grand
   dorsal", "grand droit de l’abdomen"); the short labels below for muscle
   groups and parts (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar (no article, no
   agreement, no possessive): "En récupération : Pectoraux, Dos",
   "Aujourd’hui : Pectoraux, Abdos et gainage. C’est parti !", "Alex
   s’entraîne aussi aujourd’hui : jambes". Not "Tes pectoraux récupèrent",
   not "Alex a travaillé ses jambes".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ (masculine: "MUSQ calcule…", "le coach de
   MUSQ"), Premium, Pro ("MUSQ Pro", "passer à Pro").
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set, in the same order unless they are numbered; number
   them as soon as the French order differs. `%%` only where the English has
   it. Keep every U+00A0 the English has (French adds more, see
   "Typography"), `**bold**` pairs, line breaks, `{parts}`-style placeholders,
   and `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it). French runs
   15–25 % longer than English: shorten before anything else.

## Address form: "tu", never "vous"

- **MUSQ says "tu" everywhere**: coaching, buttons, settings, errors,
  notifications, the paywall, the FAQ, the privacy lines. Imperative in the
  tu form ("Garde le dos droit.", "Ajoute un repas", "Réessaie plus tard"),
  possessives ton / ta / tes, "toi". Never "vous", "votre", "vos" or a
  "-ez" imperative, not even in legal or subscription lines: one register in
  the whole app.
- **Apple's own French UI uses "vous"** ("Vous pouvez gagner des trophées…",
  "Ouvrez l’app Santé"), and two of the four fitness apps checked write
  "vous" in their French store text (Freeletics, FizzUp) while two write
  "tu" (Nike Training Club, Basic-Fit). MUSQ keeps "tu" because the app is a
  coach talking to one member during a set, the way NTC and Basic-Fit do and
  French gym coaches do; the Spanish (tú) and Portuguese (você) rounds made
  the same choice of a close register. Apple's names keep Apple's words
  («Autoriser les notifications», «Se connecter avec Apple»); only MUSQ's own
  sentence around them says "tu" ("Active «Autoriser les notifications» dans
  Réglages").
- "on" is French for "we/one", but the checker reads it as English: write
  "nous" or rephrase ("C’est parti !", not "On y va !"). The same for
  "but" (write "objectif") and "train" (write "haut du corps", "s’entraîne en
  ce moment", never "train supérieur" or "en train de").

## French style

- **Coaching voice**: the tu-imperative, short and direct, as a coach says it:
  "Garde", "Descends", "Remonte", "Tiens", "Pousse", "Tire", "Serre les
  abdos", "Ramène les coudes vers l’arrière", "Touche". Pronominal verbs with
  the pronoun after: "Allonge-toi sur le banc", "Assieds-toi", "Penche le
  buste vers l’avant" (not "Penche-toi": it is the trunk that leans).
- **Articles, not possessives**, for the body: "plie les genoux", "garde le
  dos droit", "serre les omoplates" (never "plie tes genoux"). A possessive
  only where the English needs to tell two people apart (a friend's lift).
- **Mistakes** (common-mistake text, badges' captions) describe what the model
  shows, as an infinitive phrase or a noun phrase, the same form in all of a
  lift's cues: "Arrondir le bas du dos en descendant", "Genoux qui rentrent
  vers l’intérieur…". Never advice ("Ne pas…", "Évite de…") and never "tu".
- **Pills** (labels on the model): a noun phrase or an infinitive, no article
  where it can go: "Dos droit", "Coudes serrés", "Genoux légèrement fléchis",
  "Pousser dans les talons". Never a tu-imperative sentence, never a lone
  adjective that could describe the reader ("Droit", "Prêt").
- **Setup steps, cue lines, "Do this instead"**: full sentences in the
  tu-imperative or plain descriptive French.
- **Buttons**: a short infinitive or the Apple word: Enregistrer, Modifier,
  Ajouter, Noter, Supprimer, Annuler, Fermer, Réessayer, Continuer, OK.
- **No gender for the member.** No adjective or participle that agrees with
  the reader: not prêt/prête, assis/assise, allongé/allongée, penché/penchée,
  connecté/connectée, inscrit, occupé, fatigué, seul, sûr, content, fier.
  Rephrase with a noun or a verb, or make the word agree with a body part or
  a thing:
  - "Tout est prêt", "Tout est prêt pour demain" (not "Prêt !")
  - "Bienvenue sur MUSQ" (bienvenue is invariable: fine)
  - "Buste droit", "Garde le buste droit", "Assieds-toi le buste droit"
    (not "Reste droit", "Tiens-toi droit")
  - "Corps immobile", "sans bouger" ("immobile" is the same for both
    genders: fine)
  - "en position assise", "en position allongée", "Allonge-toi sur le dos"
    (not "Assis :", "Allongé")
  - "Buste penché vers l’avant" (not "Penché vers l’avant")
  - "Session ouverte", "Connexion réussie" (not "Tu es connecté")
  - "quand le temps manque" (not "quand tu es occupé")
  - "Confirmer ?" (not "Tu es sûr ?")
  Adjectives that do not change with gender are fine ("stable", "solide",
  "immobile", "calme", "rapide", "debout"). MUSQ speaking of itself is
  masculine. A friend's gender is unknown: use the name ("%@ fait partie de
  tes amis", not "ton ami %@"); generic plurals are fine ("Ajouter des amis").
- **Case**: sentence case for titles, buttons, tabs, labels and chips
  ("Ajouter un repas", "Muscles sollicités", "Mon équipement"); UPPER CASE
  only where the English is upper case ("COMMON MISTAKE" → "ERREUR
  FRÉQUENTE"), with the accents (É, È, À, Ç, Ô: "ÉCHAUFFEMENT", "À FAIRE").
  Never Title Case ("Ajouter Un Repas" is wrong). Lower case after a colon
  unless a label or a name follows. Weekdays and months are lower case in
  French ("lundi", "mars"): a weekday the app fills in (`weekday(.wide)`)
  goes in a label slot ("Aucune saisie : mercredi"), never at the start of a
  sentence.
- **No translationese**: French word order, French verbs; "Your X" is left
  out where French doesn't need it ("Ton poids" only where it tells the member
  whose number it is; "Objectif de pas", not "Ton objectif de pas à toi").

## Typography and punctuation

- **U+00A0 (no-break space) before : ; ! ?** and **inside « »**: "Séries :
  3", "Supprimer « %@ » ?", "C’est parti !". Every one is a U+00A0, never a
  plain space (a plain space lets the line break before the mark). Before a
  colon inside a label too ("En récupération : %@").
- **Quotes**: « » with U+00A0 inside for the English “ ”; “ ” only for a
  quote inside a quote. Button and tab names quoted in a sentence take « »
  ("Touche « Ajouter »", "l’onglet « Séance »").
- **The apostrophe is ’ (U+2019) everywhere**: l’app, d’eau, aujourd’hui,
  j’ai, C’est. Never the straight ' in app text.
- **Elision before a placeholder**: write the full form before `%@` that
  holds a name or a word ("de %@", "que %@", "le %@"): it may start with a
  consonant or a vowel, and "de Alex" reads better than a wrong "d’Lucas".
  Where the full form reads badly, put the placeholder after a colon or in
  « » ("Séance de « %@ »", "Exercice : %@").
- **Kept as the English has them**: · › → … × / – —, "%@ · %@". A dash
  inside a running sentence becomes a comma, a colon or parentheses, or " — "
  with spaces as French writes it; "%1$@ — %2$@" in a label keeps " — ".
- **Accented capitals** always: "À", "É", "Ça". "Etat" without the accent is
  wrong.

## Numbers and units

- **Decimal comma** in written copy: 2,5 kg; IMC 18,5–24,9; 0,8 g par kg.
- **Thousands**: a narrow no-break space (U+202F), as the fr_FR number
  formatter writes them (checked on this Mac 2026-12-19: 4 000, 10 000):
  "4 000 pas", "10 000 kcal". Never a point (German) or a comma (English;
  the checker errors on "4,000").
- **Percent**: a U+00A0 before % ("25 %", as the formatter writes it);
  `%%` stays `%%` ("80 %%" with the U+00A0 before it).
- **Units**: kg, lb, g, cm, m, km, mi, ml, l, kcal, h, min, s, as in English,
  always after a U+00A0 ("5 kg", "30 min", "2 km", "500 ml"); degrees glued
  ("45°"). Hours as French writes them: "8 h", "7 h 30" (the app formats
  clock times itself: leave `%@`). Words are translated: steps → pas, reps →
  répétitions ("rép." only where a unit must be short).
- **Ranges**: the en dash as in English ("8–12", "2,5–5 kg") in labels;
  "de 8 à 12" in a sentence where it reads better.
- **"~" for "about"** is "env." in a label, "environ" in a sentence ("~500
  kcal" → "env. 500 kcal"); never a bare ~.
- **Numbers the app formats** at run time (`%@` filled by a formatter,
  `%lld`) follow the fr locale by themselves: leave the placeholder.
- **Placeholders that hold a device** ("your %@", "this %@" = iPhone or iPad):
  "ton %@", "sur ton %@" (both names are masculine). **A time**: "à %@",
  "avant %@", "dès %@". **A count of days**: "%lld j" only where the English
  writes "d".

## How specifiers move with the word order

French mostly keeps the English order, but possessives, "ago" and some
labels flip. Keep every specifier, and number them when the order changes:

| English | fr |
|---|---|
| Set %lld of %lld | Série %1$lld sur %2$lld (same order: plain %lld also fine) |
| %1$@ of %2$lld sets this week | %1$@ sur %2$lld séries cette semaine |
| %@'s %@ (Alex's workout) | %2$@ de %1$@ (numbered: the order flips) |
| %@ ago; in %@ | il y a %@; dans %@ |
| %@ — from your steps: %lld a day over %lld days | %1$@ — d’après tes pas : %2$lld par jour sur %3$lld jours |
| Delete %@? | Supprimer « %@ » ? |
| Start %@ (Today's session button) | Démarrer : %@ |
| %@ + %lld more | %@ + %lld autres |
| %lld sets · %lld min | %#@sets@ · %2$lld min (a substitution keeps its name) |
| %@ day (a day the member named) | Séance %@ |

## Plural forms (one and 0)

String Catalog plurals in French are **one + other** ("many", for a million
and up, is accepted, never needed). In French the **"one" form also shows for
0** (CLDR: i = 0,1, so 0, 1 and 1,5 take "one"), and French writes the
singular there: "0 jour", "0 série", "1,5 kg". So:

- A plain singular "one" form is right: "%lld jour", "%lld série",
  "%lld question restante aujourd’hui" (reads with 0 and 1).
- **No "zero" forms** (unlike pt-BR, which added them: French needs none).
- Where a fixed sentence around the number reads wrong with 0 ("Plus que %lld
  série !" with 0), use a label form ("Séries restantes : %lld") or a
  wording that reads with every count.
- Agreement follows the form: "1 série terminée" / "3 séries terminées";
  "%lld ami" / "%lld amis".
- The Foundations count keys (13, `FOUNDATIONS_PLURALS.md`) take one + other
  too; the merge writes `fr.lproj/Foundations.stringsdict`.
- Food size words are not String Catalog plurals: the app uses "one" up to 1
  ("½ œuf", "1 œuf") and "other" above it ("1½ œufs", "2 œufs").

## iOS and Apple names

Apple's own French names, as iOS and Apple Support (France) write them.

| English | fr |
|---|---|
| Settings (iOS) | Réglages ("Réglages d’iOS" where it could be read as MUSQ's) |
| Settings › MUSQ | Réglages › MUSQ |
| the Health app | l’app Santé |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| the Sleep app (Watch) | l’app Sommeil |
| Apple Watch, Watch | Apple Watch (in full where the English says Watch) |
| iPhone, iPad, App Store, Siri, Dynamic Island | kept |
| Apple Account | compte Apple |
| Sign in with Apple | Se connecter avec Apple (the button and the sentences naming it) |
| Allow Notifications (the iOS switch) | « Autoriser les notifications » |
| Notification Center; banners | centre de notifications; bannières |
| Restore Purchases | Restaurer les achats |
| Photos (app), Camera | Photos, Appareil photo |
| Active energy | Énergie active |
| Lock Screen; Home Screen | écran verrouillé; écran d’accueil (lower case, as Apple writes them in running text) |
| Live Activities | Activités en direct |
| Dictation | Dictée |
| Delete (button) | Supprimer ("Supprimer « %@ » ?") |
| Done (button closing a sheet) | OK (the iOS system button) |
| Cancel; Edit; Save; Share; Close; Back | Annuler; Modifier; Enregistrer; Partager; Fermer; Retour |
| Sleep stages Awake / REM / Core / Deep | Éveil / Paradoxal / Lent / Profond (titles); in a sentence: éveil, sommeil paradoxal, sommeil lent, sommeil profond. Core is **lent**, not "principal" |
| Activity rings Move / Exercise / Stand | Bouger / M’entraîner / Me lever (Apple Watch's French ring names) |

## Tabs, features and brands

| English | fr |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs: tab.*) | Aujourd’hui · Séance · Exercices · Progrès · Profil (at 10 pt semibold: 58, 37, 48, 39, 27 pt, inside the 66 pt tab; "Aujourd’hui" is 11 characters, the most a tab takes) |
| Friends (tab.friends, the feature) | Amis |
| the Today tab in a sentence | l’onglet « Aujourd’hui » (a bare "aujourd’hui" reads as "today"); the same for « Séance », « Progrès » |
| Scan (tab button: scan a meal) | Scanner |
| Log (tab button: log food by words); log (verb) | Noter; noter ("Note ce que tu as mangé"); a log (noun) → journal; logged → noté / ajouté |
| Rate (the app, a reply) | Évaluer (never "Noter": that is Log) |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Passer à Pro / Passer à Premium |
| Free (the free plan) | Gratuit |
| free trial | essai gratuit |
| subscription; subscribe; yearly / monthly | abonnement; s’abonner; annuel / mensuel |
| %@/year, %@/month | %@/an, %@/mois |
| Renews at %@ a year / a month | Renouvellement à %@ par an / par mois |
| cancel (a subscription); until cancelled; Cancel anytime | résilier; jusqu’à résiliation; Résiliable à tout moment. Apple's button stays « Annuler l’abonnement »; the Cancel button stays Annuler |
| a subscription that is on | actif ("Pro annuel actif"), never "activé" (a switch) |
| AI, AI coach | IA, coach IA |
| Ask MUSQ (the chat) | Demande à MUSQ |
| meal scan; scan a meal; a scan (one use) | scan de repas; scanner un repas; un scan |
| Read this meal (button); read (the AI reads the photo) | Analyser ce repas; analyser |
| Quick log | Saisie rapide |
| My meals (saved meals) | Mes repas |
| food table (MUSQ's food list) | liste d’aliments |
| Goal (what the member aims for; the Goal page) | Objectif; page Objectif |
| goal photo | photo objectif |
| goal, target (a number: steps, protein, weekly sets) | objectif ("objectif de pas", "objectif de protéines") |
| Aim for %lld g | Vise %lld g |
| Balance (Eat · Sleep · Train) | Équilibre (Manger · Sommeil · S’entraîner); eyebrow ÉQUILIBRE |
| Strong · On track · Building · Getting going (Balance words) | Au top · En bonne voie · En progrès · Au démarrage |
| On plan · Needs attention · Off plan (Eat) | Dans le plan · À surveiller · Hors plan |
| Well rested · A bit short · Short on sleep (Sleep) | Sommeil complet · Un peu court · Manque de sommeil |
| On track · Building · Falling behind (Train) | En bonne voie · En progrès · En retard |
| Check in (Balance button); a check-in | Faire le point; un point ("point du jour") |
| Sunday check-in (Goal) | bilan du dimanche |
| Your journey | Ton parcours |
| Foundations (the x-ray course); lesson | Fondamentaux; leçon |
| training tips; key tips (what is free) | conseils d’entraînement; conseils clés |
| x-ray, in x-ray | rayons X, aux rayons X ("Mise en place du Deadlift aux rayons X") |
| cue (tip on the model); FORM CUES | consigne; CONSIGNES TECHNIQUES |
| pill (label on the model) | étiquette |
| common mistake; COMMON MISTAKE | erreur fréquente; ERREUR FRÉQUENTE |
| Do this instead; Why it matters | La bonne façon; Pourquoi c’est important |
| ghost (the mistake drawn on the model) | fantôme ("membres fantômes") |
| the model, the 3D model (the figure) | l’athlète ("Sur l’athlète, les fessiers s’allument"); "modèle 3D" only for the file |
| Model color (Settings) | Couleur de l’athlète |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | Athlète aux rayons X; ÉCHEC DU CHARGEMENT DU MODÈLE 3D |
| NO MODEL YET; MODEL ONLY · NO COACHING YET | PAS ENCORE DE 3D; 3D SEULE · CONSIGNES À VENIR |
| Setup (tab, drawer, eyebrow) | Préparation; PRÉPARATION |
| cheer (friends: button, verb); a cheer; Cheers (setting) | Encourager; un encouragement; Encouragements |
| nudge (friends) | faire signe; a nudge → un petit signe |
| nudge (a reminder notification) | rappel |
| friend code; friend profile | code ami; profil ami |
| feed | fil d’activité ("Activité" where short) |
| streak | jours d’affilée ("%lld jours d’affilée", label "Jours d’affilée : %lld"); "série de jours" only where a noun is unavoidable (never bare "série": that is a set) |
| due | à faire ("À faire aujourd’hui") |
| so far | jusqu’ici |
| typed in by hand | saisi à la main (never "écrit à la main": handwritten) |
| within 24 hours | sous 24 heures |
| your OK; the doctor's OK | ton accord; l’accord du médecin |
| score (a pillar's or Balance's 0–100 number) | score ("Score Manger %lld", "Pas de score"); "not a medical score" → "pas un score médical" |
| … is paused for now. Try again later. | … est en pause pour le moment. Réessaie plus tard. |
| Sign in to … (generic) | Connecte-toi pour … ("Connecte-toi pour utiliser Amis."); the Apple button keeps « Se connecter avec Apple » |
| worked out on the device and never saved | calculé sur l’appareil, jamais enregistré |
| About right (eating against the plan) | Dans le plan |
| double-tap to reset (the view) | touche deux fois pour réinitialiser |
| Teal (colour option) | Bleu canard |
| muscle group; group (Train cards, presets, recovery colours) | groupe musculaire; groupe |
| Recomp | Recomposition |
| Finish your plan (button; hints) | Finaliser le plan (hints name the button: "Touche « Finaliser le plan » pour…") |
| daily activity (onboarding, the calorie plan) | activité quotidienne |
| Mostly sitting · On my feet a lot · Heavy physical work (the answers; lower case inside a sentence) | Plutôt sédentaire · Souvent debout · Travail très physique |
| See plans / See Plans (button) | Voir les formules |
| Not done (a status) | Pas fait (with Fait) |
| Hidden / Shown (a card's place; VoiceOver values of key tips and of what friends see: one key) | Invisible / Visible (no gender) |
| Play (VoiceOver, the play button) | Lire |
| last night (sleep) | la nuit dernière |
| wind-down (reminder, notification) | préparation au coucher |
| Connect (Apple Health); Connected / Not connected | Connecter; Connecté / Non connecté (Apple Health is masculine); "Check your connection" (the network) → "Vérifie ta connexion" |
| Hold (stretch type); Hold %lld s; hold times; Longest hold | Maintien; Maintiens %lld s; temps de maintien; Maintien le plus long |
| recovery estimates | estimations de récupération |
| trend (weight, body measures) | tendance ("En hausse." / "En baisse.") |
| progress chart; history (an exercise's) | graphique de progression; historique |
| round (of a split) | tour |
| the quick log's Walk tile, named in a sentence | « Marche » |
| a Foundations line whose English is a pill's | the pill's words |

## Training terms

| English | fr |
|---|---|
| set, sets | série, séries ("3 séries de 10"; "3 × 10" stays) |
| rep, reps | répétition, répétitions; "rép." only where a unit must be short; never "reps" (a checker warning) |
| warm-up; warm-up set | échauffement; série d’échauffement |
| cool-down | retour au calme |
| rest; rest day; rest timer | repos; jour de repos; minuteur de repos |
| workout (one session logged) | séance |
| training (the activity) | entraînement |
| session | séance |
| split (training split); SPLIT | split ("programme en split"); SPLIT |
| preset; Preset 2 | préréglage; Préréglage 2 |
| plan (calorie plan, training plan) | plan ("plan calorique", "plan d’entraînement") |
| goal | objectif (never "but") |
| personal record; PR (tag, eyebrow) | record personnel; RECORD ("Nouveau record !") |
| volume (weight × reps) | volume |
| tempo; pace | tempo ("tempo 3-1-1"); rythme ("rythme contrôlé") |
| effective sets | séries effectives |
| deload | semaine de décharge |
| 1RM, RIR, RPE | kept |
| form, technique | exécution ("bonne exécution"), technique |
| range of motion, full range | amplitude, amplitude complète |
| lockout, lock out | verrouillage, verrouiller |
| eccentric / concentric | phase excentrique / concentrique (or la descente / la montée) |
| pause | pause |
| momentum, swing | élan, balancement ("Balancement du buste") |
| brace (the core); brace your trunk | gainage; "serre les abdos", "garde le gainage" (never "gaine-toi", "gaine le tronc", never "contracte ton tronc"); staying braced → "garder le buste gainé" |
| squeeze (glutes) | serrer les fessiers |
| neutral spine / grip | colonne neutre / prise neutre |
| hip hinge; hinge at the hips | charnière de hanche; "plie aux hanches", "pousse les hanches vers l’arrière" |
| hips: the joint (hinge, extension, "hips through") | hanches |
| hips: the body (sit back, sag, rise, lift off the seat) | fessiers / bassin ("recule les fessiers", "le bassin s’affaisse") |
| hips: level, square, rotation, one side dropping | bassin ("bassin de niveau", "le bassin pivote") |
| hip width | largeur de hanches ("pieds écartés de la largeur des hanches") |
| shoulder blades, scapula | omoplates ("scapula" only in anatomical names) |
| retract / depress / protract / elevate (shoulder blades) | serrer (rapprocher) / abaisser / écarter / hausser les omoplates |
| pinch (the shoulder blades); impingement | rapprocher les omoplates; pincement (as French says it for impingement; never "pincer" for the blades) |
| torso, trunk | buste, tronc |
| lower back; upper back; mid-back | bas du dos (lombaires in short labels); haut du dos; milieu du dos |
| chest up, proud chest | poitrine ouverte |
| flat back | dos plat, dos droit |
| square (hips, shoulders, chest) | de face, aligné |
| knees caving in; knees out | genoux qui rentrent vers l’intérieur; genoux vers l’extérieur |
| heel, toes, mid-foot, balls of the feet | talon, orteils (pointe des pieds), milieu du pied, avant du pied |
| overhand / underhand / neutral / mixed / hook grip | prise en pronation / en supination / neutre / mixte / en crochet |
| grip (the hold) | prise |
| unrack / rerack | sortir la barre du rack / reposer la barre sur le rack |
| stabilizers | stabilisateurs |
| primary / secondary (muscle) | principal / secondaire |
| HIGH / MODERATE / LOW ACTIVATION | ACTIVATION ÉLEVÉE / MODÉRÉE / FAIBLE |
| Muscles Worked | Muscles sollicités |
| variation; stance (the picker) | variante; position |
| working arm / leg / elbow / shoulder / foot / knee | le bras / la jambe / le coude / l’épaule / le pied / le genou qui travaille (cue titles "Jambe qui travaille") |
| standing leg | jambe d’appui |
| lean back (pills) | se pencher en arrière ("Sans se pencher en arrière", "Buste un peu en arrière"); never "recul", never a bare "sans basculer" |
| spine long | colonne allongée |
| neck long | nuque allongée (never "cou allongé") |
| ribs down | côtes basses (never "côtes rentrées") |
| elbows tucked (in); ELBOWS TUCKED; tuck your elbows | coudes serrés; COUDES SERRÉS; "Serre les coudes contre les côtes" (never "rentrés"; "pinned" → collé) |
| chest square | poitrine de face (not "torse") |
| hips up (bridge, hip thrust, plank); Hips up, no sag | bassin haut; "Bassin haut, stable" |
| shoulders back; shoulders down (pills) | épaules en arrière; épaules basses |
| back on (the) pad | dos contre le dossier ("Bas du dos contre le dossier"); "Back flat on the pad" → "Dos plaqué au dossier" |
| X Path (cue title) | Trajectoire de la barre / de l’haltère |
| X Position (cue title) | Position du / de la / des X ("Position des poignets"), never the bare body part |
| Top / Bottom of the Rep (cue titles) | Haut / Bas de la répétition |
| mistake badges (UPPER CASE, English -ING) | a noun phrase, one shape per lift: "TIRAGE DERRIÈRE LA NUQUE", "BALANCEMENT EN ARRIÈRE", "SQUAT AU LIEU D’UNE CHARNIÈRE" |
| controlled | contrôlé ("descente contrôlée") |
| at the bottom / at the top | en bas / en haut (of the movement); "au sol" only for the floor |
| partway; halfway | en partie; à mi-chemin (never mixed) |
| under (a number) | moins de (never "au plus") |
| rounding vs arching (the back) | arrondir vs cambrer (never mixed) |

**Movement words** (when they are not an exercise's name): squat → squat,
deadlift → soulevé de terre, Romanian deadlift → soulevé de terre roumain,
stiff-leg → jambes tendues, lunge → fente, walking lunge → fentes marchées,
plank → planche (gainage for the effort), push-up → pompe, pull-up → traction,
chin-up → traction en supination, dip → dips, row → rowing, bench press →
développé couché, overhead press → développé militaire, press (generic) →
poussée / développé, curl → curl, leg curl → leg curl, leg extension → leg
extension, fly → écarté, raise → élévation (lateral raise → élévation
latérale), pulldown → tirage vertical, pushdown → extension à la poulie,
skull crusher → barre au front, shrug → haussement d’épaules, carry → marche
avec charge (farmer's carry → marche du fermier), extension → extension,
kickback → kickback, hip thrust → hip thrust, bridge → pont, step-up → montée
sur banc, crunch → crunch, face pull → face pull, good morning → good morning.
Push → pousser; pull → tirer.

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "genoux souples / mous / doux", "coudes
souples", "relâcher".

| English | fr |
|---|---|
| soft knees, knees unlocked (sentence) | genoux légèrement fléchis, sans verrouiller les genoux |
| Knees soft (pill) | Sans verrouiller; "Genoux déverrouillés" where it fits |
| Soft knees, fixed | Genoux fixes, non verrouillés |
| soft elbows (sentence) | coudes légèrement fléchis |
| Soft, fixed elbow(s) (pill) | Coudes fléchis, fixes |
| Soft elbow bend (pill); knees bent (pill) | Coudes un peu fléchis; Genoux fléchis (fléchi, never "plié", for a joint in a pill) |
| Arms long, elbows soft | Bras tendus, sans verrouiller |
| the elbows soften / the knees soften into a bend | les coudes se déverrouillent / les genoux fléchissent peu à peu |
| arms long, legs long | bras tendus, jambes tendues (never "bras longs") |
| tall (stand tall, sit tall, stay tall) | buste droit ("Assieds-toi le buste droit"; pill "Buste droit"); never "grand" |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | fr | English | fr |
|---|---|---|---|
| Chest | Pectoraux | Abs & Core | Abdos et gainage |
| Back | Dos | Glutes | Fessiers |
| Shoulders | Épaules | Quads | Quadriceps |
| Biceps | Biceps | Hamstrings | Ischio-jambiers |
| Triceps | Triceps | Calves | Mollets |
| Forearms | Avant-bras | Adductors | Adducteurs |

"Abs" next to one other group (muscleGroup.abs.pair) → "Abdos". In a
sentence "ischio-jambiers", "pectoraux", "fessiers" as plain nouns.

**Library filter**: All → Tous; Chest → Pectoraux; Back → Dos; Shoulders →
Épaules; Arms → Bras; Legs → Jambes; Core → Abdos.

**Muscle parts** (labels): Front delts → Épaules avant (Deltoïde antérieur
where it fits); Side delts → Épaules côté (Deltoïde moyen); Rear delts →
Épaules arrière (Deltoïde postérieur); Lats → Dorsaux; Upper back → Haut du
dos; Lower back → Lombaires; Traps → Trapèzes; Obliques → Obliques.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all, lower case in a
sentence after a colon: pectoraux, dos, épaules, bras, jambes, abdos, corps
entier. bodyPart.label.*: Pectoraux, Dos, Épaules, Bras, Jambes, Abdos, Corps
entier.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`fr_names.json`):

| English | fr | English | fr |
|---|---|---|---|
| Pectoralis Major | Grand pectoral | Upper / Middle / Lower Pectoralis | Pectoral supérieur / moyen / inférieur |
| pectoralis minor | petit pectoral | Serratus Anterior | Dentelé antérieur |
| Anterior / Lateral / Posterior Deltoid | Deltoïde antérieur / moyen / postérieur | Rotator Cuff | Coiffe des rotateurs |
| Supraspinatus / Infraspinatus / Subscapularis | Supra-épineux / Infra-épineux / Subscapulaire | Teres Major / Minor | Grand rond / Petit rond |
| Latissimus Dorsi | Grand dorsal | Rhomboids | Rhomboïdes |
| Trapezius; Upper / Middle / Lower Trapezius | Trapèze; trapèze supérieur / moyen / inférieur | Levator Scapulae | Élévateur de la scapula |
| Erector Spinae | Érecteurs du rachis | quadratus lumborum | carré des lombes |
| Biceps Brachii | Biceps brachial | Triceps Brachii; long head | Triceps brachial; longue portion du triceps |
| Brachialis | Brachial | Brachioradialis | Brachio-radial |
| Forearm / Wrist / Finger Flexors | Fléchisseurs de l’avant-bras / du poignet / des doigts | Wrist Extensors; Extensor Digitorum | Extenseurs du poignet; Extenseur des doigts |
| Flexor Digitorum Superficialis / Profundus | Fléchisseur superficiel / profond des doigts | Flexor Pollicis Longus | Long fléchisseur du pouce |
| flexor / extensor carpi radialis | fléchisseur / extenseur radial du carpe | pronator teres; supinator | rond pronateur; supinateur |
| Rectus Abdominis | Grand droit de l’abdomen | Transverse Abdominis | Transverse de l’abdomen |
| Obliques | Obliques | Hip Flexors | Fléchisseurs de la hanche |
| Gluteus Maximus / Medius / Minimus | Grand / Moyen / Petit fessier | deep hip rotators | rotateurs profonds de la hanche |
| Quadriceps; rectus femoris | Quadriceps; droit fémoral | Hamstrings | Ischio-jambiers |
| Adductors; Adductor Magnus / Longus | Adducteurs; grand / long adducteur | gracilis; pectineus | gracile; pectiné |
| Gastrocnemius | Gastrocnémiens | Soleus | Soléaire |
| Tibialis Anterior / Posterior | Tibial antérieur / postérieur | Fibularis Longus; peroneals | Long fibulaire; fibulaires |
| toe flexors / extensors | fléchisseurs / extenseurs des orteils | neck flexors; thumb flexors | fléchisseurs du cou; fléchisseurs du pouce |

In prose, after the first anatomical mention, the common words read better:
pectoraux, dorsaux, trapèzes, deltoïdes (épaules), fessiers,
ischio-jambiers, quadriceps, mollets, abdos (abdominaux), obliques,
avant-bras, lombaires. "core" in prose is "sangle abdominale"; in UPPER tags
with another group it is GAINAGE ("PRISE + GAINAGE", "ÉPAULES + GAINAGE").
Wrist is "poignet", never "carpe" outside the anatomical names.

## Equipment and the library

Tags under titles and in library rows are the UPPER CASE forms of
`fr_names.json`: BARRE, HALTÈRE, POULIE, MACHINE, POIDS DU CORPS, KETTLEBELL,
BANC, ÉLASTIQUE, DISQUE, BARRE EZ, BARRE HEXAGONALE, BARRE SAFETY, LANDMINE,
CORDE ONDULATOIRE, CEINTURE, CEINTURE DE LESTAGE, CORDE À SAUTER,
MÉDECINE-BALL, BALLON DE GYM, BOX DE SAUT, RAMEUR, TRAÎNEAU, DISQUES DE
GLISSE, ROUE ABDOMINALE, ROULEAU DE POIGNET, SERVIETTE.

**BODYWEIGHT is POIDS DU CORPS**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Sans matériel".
Keep the two apart.

In prose: barre, haltère ("l’haltère", "les haltères"; masculine as the
dictionary has it: "un haltère"), kettlebell, disque, poulie (the machine:
"à la poulie haute"), câble (the cable itself), poignée (handle), corde,
barre droite, poignée triangle (V-bar), pile de poids (weight stack), machine,
Smith machine ("à la Smith machine"), banc plat / incliné / décliné, rack,
supports du rack (J-hooks), barres de sécurité (safety pins; BARRE SAFETY is
the squat bar), boudin (pad, leg pad), plateforme (footplate), chariot (the
leg press or hack squat carriage, never "traîneau": TRAÎNEAU is the push
sled), siège, dossier (back pad), élastique, pivot (machine pivot). "bell"
alone is the kettlebell.

| English | fr |
|---|---|
| Equipment; My equipment | Matériel; Mon matériel |
| Beginner / Intermediate / Advanced | Débutant / Intermédiaire / Avancé (a level: "niveau débutant") |
| Stance (picker) | Position |
| Standard / Wide / Narrow / High / Low (stance options) | Standard / Large / Serrée / Haute / Basse (agree with "position") |
| Staggered; Kneeling; Standing | Décalée; À genoux; Debout |
| Upright; Bent-Over; Side Lean; Forward Lean | Buste droit; Buste penché; Inclinaison latérale; Buste en avant |
| High Bar / Low Bar | Barre haute / Barre basse |
| Rope; V-Bar | Corde; Triangle |
| pad (arm, chest, thigh, knee, leg-curl, wall pad); pads | boudin / coussin; back pad → dossier; footrests → repose-pieds; Support (cue title) → Appui |
| shoulder pads (V-squat, hack squat, calf machine); chest pad (standing leg curl, crunch machine) | boudins; boudin (de poitrine). Arm pads, the preacher pad and a bench top you lie on stay coussin |
| kettlebell, bell (gender) | la / une kettlebell, feminine everywhere ("Position de la kettlebell", "swing à la kettlebell", "kettlebells posées") |
| block (under the feet: calf raises) | cale (never "bloc") |
| mat | tapis |
| mini band | mini-bande |
| legs stacked (lying on the side) | jambes l’une sur l’autre |

Stance options agree with "position" (feminine), never with the reader. They
are upper-cased in a segmented control and must fit the item's `max` (10
characters with five options).

## Splits

| English | fr |
|---|---|
| Full Body; Full Body A / B | Corps entier; Corps entier A / B |
| Upper / Lower; Upper, Lower A | Haut / Bas du corps; Haut du corps, Bas du corps A |
| Push / Pull / Legs; Push, Pull, Legs A | Poussée / Tirage / Jambes; Poussée, Tirage, Jambes A |
| Front / Back; Front, Back (split day) | Avant / Arrière; Avant, Arrière |
| Bro split | Split par groupe |
| Chest, Back (bro split day), Shoulders, Arms | Pectoraux, Dos, Épaules, Bras |
| Push day, Leg day, Upper day, Chest day | Séance poussée, Séance jambes, Séance haut du corps, Séance pectoraux |
| Front day, Back day (Front / Back split) | Chaîne antérieure, Chaîne postérieure |
| %@ day (a day the member named) | Séance %@ |
| SPLIT | SPLIT |

## Health and food

| English | fr |
|---|---|
| steps | pas |
| walk; log a walk | marche; noter une marche |
| water; glass; bottle | eau; verre; bouteille |
| sleep (noun); bedtime | sommeil; heure du coucher |
| calories, kcal | calories, kcal |
| macros; protein, carbs, fat, fiber | macros; protéines, glucides, lipides, fibres |
| meal; breakfast, lunch, dinner, snack | repas; petit-déjeuner, déjeuner, dîner, collation (France's words) |
| food (the quick-log tile) | Repas; "aliment" for one food |
| Food, the page and its card on Today (key food.page) | Alimentation (the page has a section "Repas") |
| weight; weigh-in; body fat | poids; pesée; masse grasse |
| BMI, BMR, TDEE | IMC, métabolisme de base, dépense énergétique journalière (DEJ) |
| lose fat / build muscle / maintain; Stay fit | perdre du gras / prendre du muscle / maintenir; Rester en forme |
| cardio | cardio |
| How did you eat today? (check-in) | Comment as-tu mangé aujourd’hui ? |
| eating against your plan | ton alimentation par rapport au plan |
| Lights out by %@ (sleep) | Au lit avant %@ |
| Lower-body focus (health limits); LOWER-BODY FOCUS | Priorité au bas du corps; PRIORITÉ AU BAS DU CORPS |
| never hold your breath; no breath-holding | ne bloque jamais ta respiration; pas de blocage de la respiration |
| No overhead pressing (health limits) | Pas de développé au-dessus de la tête (any press overhead) |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in fr the water
and walk logs read digits and unit symbols only (ml, l, oz, km, mi, min, h; no
"verres", "pas" or "minutes"), and the food log reads the words of
FoodWords-fr. Write these exactly, with « » and a U+00A0 inside each:

| English example | fr example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | « 500 ml » ou « 1 l » |
| Say or type “2 glasses” | Dis ou tape « 500 ml » |
| “30 minutes” or “4,000 steps” (walk, not understood) | « 30 min » ou « 2 km » |
| Say or type “walked 30 minutes” | Dis ou tape « 30 min » |
| “2 eggs and a bowl of rice” | « 2 œufs et un bol de riz » |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 croque-monsieur et 2 œufs |
| chicken rice and iced tea (placeholder) | un croissant et un jus d’orange |
| “phở bò” or “2 eggs”, “phở 450 kcal” | « croque-monsieur » ou « 2 œufs », « croque-monsieur 450 kcal » |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | « 500 ml », « 30 min » ou « croque-monsieur 650 kcal » |
| “2 eggs, not 3” (fix for the AI) | « 2 œufs, pas 3 » |
| “fried in butter” (note) | « cuit au beurre » |
| Beef pho, Chicken rice… (My meals name) | Croque-monsieur, Quiche lorraine… |

The FoodWords-fr tests hold the food phrases above ("2 œufs et un bol de
riz", "1 croque-monsieur et 2 œufs", "2 œufs", "deux œufs", "2 oeufs",
"croque-monsieur", "croque-monsieur 450 kcal", "croque-monsieur 650 kcal",
"un croissant et un jus d’orange" with both apostrophes, "un verre d’eau",
"2 œufs mais pas de riz"), and the food names hold their words (œuf, riz,
croissant, croque-monsieur, jus d’orange, eau, banane, lait, café).
"assiette" sits in both the bowl and the plate unit families, so "une
assiette de riz" fits rice, whose size is a bowl. Food names use France's
words (petit-déjeuner, pomme de terre, glace, jus), with the Belgian, Swiss
and Quebec words as other names (chocolatine, patate, blé d’Inde).

**Elision and the parser** (for the Parser step): the lexer reads "d’eau" as
one word "deau", "l’œuf" as "lœuf", "j’ai" as "jai", while the names split
at the apostrophe ("Jus d’orange" = jus | d | orange), so a typed elision
does not reach a name today. FoodWords-fr carries a stopgap ("spellings"
without the apostrophe: "deau" → "eau", "dorange" → "orange"; "d" and "l" in
"stopwords") until the lexer splits elisions; the required tests prove
either fix. "oe" is read as "œ" through "spellings" (oeuf, oeufs, boeuf,
coeur): the table's fold does not do it.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat: "pectoraux et dos",
"pectoraux, dos et bras"), its parts are the lower-case bodyPart.* values
above, and its nudges are the app's four nudge keys: "Time to train! 💪" →
"C’est l’heure de la séance ! 💪", "Drink some water 💧" → "Bois un peu d’eau
💧", "Log your meal 🍽️" → "Note ton repas 🍽️", "You've got this 🔥" → "Tu
vas y arriver 🔥". The start sentences put {parts} after a colon:
"Training {parts} now." → "Entraînement en cours : {parts}." The cheer:
"Cheering you on {emoji}" → "T’encourage {emoji}" (under the friend's name).

## Same English, different meaning

| English | Where | fr |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Dos |
| Back | back button | Retour |
| BACK / FRONT | body-map views | DOS / FACE |
| Back | split day of Front / Back | Arrière |
| Set | one set (noun, button "Set") | Série |
| set | a verb ("Set your training days") | définir, choisir |
| streak | days in a row | jours d’affilée (never "série") |
| Done | habit grid: a day done | Fait |
| Done | button closing a sheet | OK |
| Done | today's session finished (today.state.done) | Terminé |
| Close | button | Fermer |
| Close | eating check-in: nearly reached | Presque |
| Missed | Balance grid and Journey | Manqué (one word for both) |
| Log | button | Noter |
| log | noun | journal |
| Rate | the app, a reply | Évaluer |
| Light | model colour | Clair |
| light | weight | léger |
| Free | price, plan | Gratuit |
| free weights | equipment | poids libres |
| Rest | day without training; timer | Repos |
| Ready / Almost ready / Partly recovered / Recovering | recovery status | Disponible / Presque disponible / Récupération partielle / En récupération (never "Prêt": it agrees) |
| Lower / Push / Pull | split days | Bas du corps / Poussée / Tirage |
| lower / push / pull | verbs in cues | descends, abaisse / pousse / tire |
| plan | calorie plan; subscription | plan; formule (abonnement where it must be clear) |
| check in | Balance action | Faire le point |
| check-in | Goal page, weekly | bilan |
| nudge | friends | petit signe |
| nudge | reminder notification | rappel |
| Stance | the picker | Position |
| Start %@ | Today's session button ("Start Push day") | Démarrer : %@ |
| Goal | the member's aim; a number to reach | Objectif; objectif |
| Core | the library filter; the sleep stage | Abdos; Lent |
| Train | the tab; the Balance pillar and button | Séance; S’entraîner |
| plate | a weight plate; under the feet | disque; plateforme |
| tap; due | touch the screen; scheduled | toucher ("Touche « Ajouter »"); à faire |

## Lessons from the earlier rounds (2026-12-16 → 12-19)

The Spanish reviewers fixed about 1,700 strings, the Portuguese about 1,300,
the Korean about 2,000, and the Japanese and Chinese rounds added their own
(review notes in `lang-scale/es`, `pt-BR`, `ko`, `ja`, `zh-Hant`). Each lesson
below is a French rule.

1. **One English term, one French term, in every batch.** Every round drifted
   between batches: workout, key lifts, recovery states, Setup, weight stack,
   handle, mat, pad, back pad, the leg-press carriage, "Showing up", food
   table, progress chart, history, daily activity, last night, wind-down, a
   split's round, muscle group, the Balance words, the check-in answers. Use
   the tables above; when a word is not there, search the other batches'
   answers before choosing one. Recovery is always Disponible / Presque
   disponible / Récupération partielle / En récupération. Key lifts →
   Exercices clés (KEY LIFTS → EXERCICES CLÉS). Setup → Préparation. Weight
   stack → pile de poids. Handle → poignée. Mat → tapis. Back pad → dossier,
   other pads → boudin. Carriage → chariot. Muscle group → groupe musculaire.
   Brace → gainage. Controlled → contrôlé. Timed hold → maintien.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   bras tendus. Tall → buste droit. Flat (back) → plat / droit; flat wrist →
   poignet droit, flat palms → paumes à plat, flat foot (planted) → pied bien
   à plat. Square → de face / aligné. Shoulders rolling forward → épaules qui
   partent vers l’avant. "Drive" → pousser ("pousse dans le sol"). "Stack"
   (joints over each other) → aligner ("Poignets alignés", "le poignet au-
   dessus du coude"). Heave → tirer avec élan. Lean back → se pencher en
   arrière (never "reculer": that is a step back).
3. **Nothing that agrees with the reader** (see "French style"): Spanish had
   about 200 "erguido/sentado/quieto" strings to fix, Portuguese the same
   with "ereto/sentado/pronto". The French traps are prêt, assis, allongé,
   penché, connecté, occupé, fatigué, sûr, seul. Make the word agree with a
   body part ("Buste penché") or use a verb or a noun ("en position assise").
   A friend is named, never "il" / "elle".
4. **Cue titles name the thing**: "Trajectoire de la barre", "Position des
   coudes", "Position des pieds", "Angle du coude", "Charnière de hanche",
   "Gainage", "Profondeur du squat", "Prise et omoplates", "Amplitude",
   "Balancement du buste", "Alignement des genoux", "Verrouillage en haut".
   Never telegraphic ("Trajet barre", "Pieds"), never a sentence. At most 30
   characters (the ERREUR FRÉQUENTE banner).
5. **Pills fit one line first.** Drop the leading article first ("Le dos
   droit" → "Dos droit"), then pick shorter words ("au-dessus du" → "sur
   le"; "légèrement" → "un peu"), never drop an article inside a phrase in a
   way French cannot read ("Mains sous épaules" is wrong: "Mains sous les
   épaules"). Use the singular where one limb is meant and the plural does not
   fit, and never a lone adjective as the whole pill. Check `budget.one_line` in each item;
   two lines are allowed but write a terser label first. One English pill has
   one translation in every lift.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy" and "Recomendados para tu pecho"; write "Séance d’Alex
   aujourd’hui : jambes" (not "Alex s’est entraîné…", which agrees),
   "RECOMMANDÉS : %@", "Eau ajoutée : %@", "En récupération : %@",
   "Démarrer : %@", "Aucune saisie : %@" (a weekday or a date in a label
   slot).
7. **Count sentences read for every number.** Portuguese had "0 dia" and
   verbs agreeing with the number; in French "0 jour" is right, but the words
   around the number must still read with 0 and 1 ("Plus que %lld série" with
   0 does not). "%1$@ about %#@count@" puts "environ" outside the
   substitution: "%1$@ environ %#@count@". See "Plural forms".
8. **Words that read wrong in context.** Pulse (pulse squat) is "pulse" /
   "petits rebonds", never "pouls". "the model lights X" → "sur l’athlète, X
   s’allume" (never "l’athlète met X en valeur"). "a plate" under the feet is
   the "plateforme", the weight plate is the "disque". "Tap" is toucher;
   "due" is "à faire". A pill that starts with "Stop" → "Arrête", never a
   bare "Stop". PR is "record" (never "RP": that reads as relations
   publiques).
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "environ" / "à peu près" ("écartement d’environ la
   largeur des épaules"); "or steamed" stays; "Stop before…" is not "Stop
   if…". Read the English twice for qualifiers (about → environ, slightly →
   légèrement, only → seulement, still → encore, each → chaque, first →
   d’abord).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("Le bassin monte en premier."), not advice: never "Ne laisse
    pas…".
11. **Apple's words for Apple things** (Réglages, l’app Santé, compte Apple,
    Se connecter avec Apple, écran verrouillé, Activités en direct, Éveil /
    Paradoxal / Lent / Profond, Bouger / M’entraîner / Me lever), and "Apple
    Watch" in full where the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is "Ajouter", so "Tap Add" → "Touche « Ajouter »"; "Try
    again" → "Réessayer". A label that only fits shorter keeps the meaning.
13. **The scan and goal-photo limits** say what is used up ("Tu as utilisé
    tous tes scans du jour", "Tu as créé toutes tes photos objectif de
    l’année"; not "Limite atteinte").
14. **Asking the AI and the AI improving are different**: "Ask AI to improve"
    → "Demander à l’IA comment progresser" (not "Faire améliorer l’IA").
15. **Lower-case lift words in prose** are translated ("push press" →
    "développé poussé"); a capitalised "Push Press" in the English is a name
    and stays.
16. **"~" is "about"**: "env." / "environ" (see "Numbers").
17. **A subscription that "is on" is "actif"** ("Abonnement Pro annuel
    actif"), never "activé" (a switch). A switch that is on is "activé".
18. **The Today tab is « Aujourd’hui »** in a sentence ("l’onglet
    « Aujourd’hui »"): a bare "aujourd’hui" reads as "today". The same for
    « Séance », « Progrès ».
19. **"Your X" is left out** where French does not need it; "your friend
    profile" → "ton profil ami" (not "le profil de ton ami").
20. **Food names: no amounts inside names or aka** ("une tranche", "1 verre"
    in a name takes the member's amount or makes a bare unit match a food).
    Every name and aka belongs to one food only (two foods with the same aka:
    the parser picks the first). An aka never names a different food. Keep
    the English details (boiled or steamed, container sizes, avec la peau,
    sec / cuit). Test with real names, never mock ones.
21. **At the bottom / at the top** are "en bas" / "en haut" (of the
    movement); "au sol" only for the floor.
22. **Hips by function** (Korean content lessons): hinge, extension, "hips
    through" → hanches; sitting back, sagging, rising → fessiers / bassin;
    level, square, rotation → bassin; width → largeur de hanches. Rounding
    (arrondir) is never arching (cambrer).
23. **Mistake badges: one shape per lift** (noun phrases), and the timed hold
    has one word (maintien) in every batch.
24. **"Partway" is not "halfway"** (en partie / à mi-chemin); **"under" is
    not "or less"** (moins de / au plus).
25. **"Pinch" for impingement**: "pincement" is the right French medical word
    (the Spanish calque "pellizcar" was wrong in Spanish; in French it is
    right). For the shoulder blades it is "rapprocher".
26. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Possessive brand names ("ExRx's", "NASM's", "CrossFit's")
    take de / d’: "d’ExRx", "de NASM", "de CrossFit" (the bare name stays
    whole). The checker reads "on", "but" and "train" as English: avoid them
    (see "Address form"); "muscles" and "calories" are French (allowed
    loanwords above).

## Twelve example pairs

| English | fr |
|---|---|
| Keep wrists stacked (pill) | Poignets alignés |
| Knees soft (pill) | Sans verrouiller |
| Lie on the flat bench with your eyes under the bar. | Allonge-toi sur le banc plat, les yeux sous la barre. |
| Standing square with locked knees, so the body sways with every press. (mistake) | Se tenir de face, genoux verrouillés, si bien que le corps oscille à chaque poussée. |
| COMMON MISTAKE | ERREUR FRÉQUENTE |
| Recovering: %@ | En récupération : %@ |
| Delete %@? | Supprimer « %@ » ? |
| You're all set! | Tout est prêt ! |
| New PR! %@ %@ 🏆 | Nouveau record ! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Utilise deux disques fins de 2,5–5 kg, un sous chaque talon. Une planche fine fait aussi l’affaire. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | GRATUIT · %1$#@lessons@ · %2$d MIN, forms one %1$d LEÇON / other %1$d LEÇONS |
| Add a bar: Romanian Deadlift | Ajoute une barre : Romanian Deadlift |

(Every space before : ? ! and inside « » above is a U+00A0.)

## Sources (checked 2026-12-19)

Apple's French words:

- Sleep stages ("en état d’éveil, de sommeil paradoxal, de sommeil lent ou de
  sommeil profond"), l’app Santé, l’app Sommeil: Apple Support (France),
  https://support.apple.com/fr-fr/108906. Core is "sommeil lent", not
  "sommeil principal".
- Activity rings Bouger / M’entraîner / Me lever, and Apple addressing the
  reader with "vous": https://support.apple.com/fr-fr/guide/watch/apd3bf6d85a6/watchos
- « Autoriser les notifications », "écran verrouillé" (lower case in running
  text), "centre de notifications", "bannières": iPhone User Guide (France),
  https://support.apple.com/fr-fr/guide/iphone/iph7c3d96bab/ios
- « Se connecter avec Apple », compte Apple: https://support.apple.com/fr-afri/102379,
  https://support.apple.com/fr-fr/111001
- "Activités en direct", "Dynamic Island", "écran verrouillé": iPhone User
  Guide table of contents, https://support.apple.com/fr-afri/guide/iphone/toc
- Numbers: Foundation's fr_FR NumberFormatter on this Mac (2026-12-19):
  4 000 and 10 000 with U+202F, 2,5, 25 % with U+00A0.
- Done → "OK" and Restaurer les achats are the iOS system wording (not found
  verbatim on a support page in this check).

French fitness apps (sets, reps, warm-up, address form):

- Freeletics, French App Store listing (vous: "vous permet de vous
  entraîner"; entraînement, séance, échauffement, coach):
  https://apps.apple.com/fr/app/id654810212
- FizzUp, French App Store listing (vous: "Vous manquez de temps pour vous
  entraîner ?"; séances, entraînement, répétitions):
  https://apps.apple.com/FR/app/id723322796
- Nike Training Club, French App Store listing (tu: "Si tu prends les choses
  au sérieux, tu es au bon endroit"; entraînement, séance, coachs):
  https://apps.apple.com/FR/app/id301521403
- Basic-Fit app page (tu: "À toi de jouer !"; entraînements, séances,
  coaching, cardio): https://www.basic-fit.com/fr-fr/basic-fitapp.html
- Decathlon coaching articles (échauffement, corps de séance, retour au
  calme; séries, répétitions, temps de repos):
  https://conseilsport.decathlon.fr/de-quoi-doit-etre-composee-une-bonne-seance-de-musculation,
  https://conseilsport.decathlon.fr/echauffement-musculation-conseils-et-exercices

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | French | Why |
|---|---|---|
| Hip flexors & quads (and lats, obliques) | Fléchisseurs de hanche, quadriceps | with its "de": there is room for it |
| 7 h 02 | 7 h 02 | stays as it is |
