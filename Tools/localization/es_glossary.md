# Spanish (es) style and glossary (2026-12-16)

Rules every Spanish string in MUSQ follows: the app UI (`Localizable.xcstrings`),
the coaching copy (`es.lproj/Content.strings`), the Foundations course
(`es.lproj/Foundations.strings` + `.stringsdict`), the widgets, InfoPlist, the
friends' push texts, and the food names and words. English is the source.
The words below reuse the Spanish site (musq.app/es) wherever it already chose
one, so the app and the site say the same thing.

The 183 muscle and equipment names of the data, in their three casings, are in
`es_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang es OUT.json BATCH.json`.

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or changed. Spanish may
   put an article or a preposition before one ("a diferencia del Romanian
   Deadlift", "en el Back Squat"); the name itself never changes. A lower-case
   movement word in running English is not a name and is translated
   ("keep the squat upright" → "mantén el torso erguido en la sentadilla").
2. **Muscles**: anatomical names in coaching text ("glúteo mayor", "dorsal
   ancho"); the short labels below for muscle groups and parts (chips, map
   labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar (no article, no
   agreement): "Recuperándose: Pecho, Espalda", "Hoy: Pecho, Abdomen y core.
   ¡Vamos!", "Alex también entrena hoy: piernas". Not "Recuperando tu pecho".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or how
   the app was made.
6. **Brand words stay**: MUSQ, Premium, Pro.
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`, `%arg`):
   the same set, in the same order unless they are numbered. `%%` only where
   the English has it. Keep U+00A0 (no-break space) between a number and its
   unit, `**bold**` pairs, line breaks, `{parts}`-style placeholders, and
   `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an error
   past it: the text truncates) and `target` (aim for it).

## Spanish style

- **Variety**: neutral international Spanish, the kind both Spain and Latin
  America read without noticing. *Tú* always; never *vosotros* or *usted*.
  No regionalisms: no *vale, guay, coger, móvil/celular, ordenador/computadora,
  jalar/halar, pararse* (stand up), *tumbarse*. Use *teléfono*, *tirar de* /
  *llevar*, *ponerte de pie*, *acostarte*.
- **Coaching voice**: imperative *tú*, short and direct, as a coach says it:
  "Mantén", "Baja", "Empuja", "Aprieta el core", "Lleva los codos atrás".
  A mistake is described with an infinitive or a noun phrase, as the site's
  "Error común" does: "Arquear la zona lumbar…", "Dejar que las rodillas se
  vayan hacia dentro…".
- **No gender for the member**: do not use adjectives that agree with the
  reader ("listo/lista", "cansado/a", "bienvenido/a"). Rephrase with a verb or
  a noun: "Ya puedes entrenar", "Te damos la bienvenida", "¡Buen trabajo!".
- **Case**: sentence case for titles, buttons, tabs, labels and chips
  ("Registrar comida", "Músculos trabajados"); UPPER CASE only where the English
  is upper case ("COMMON MISTAKE" → "ERROR COMÚN"). Lower case after a colon
  unless a label or a name follows.
- **Inverted marks**: every question and exclamation opens with ¿ or ¡, also
  in the middle of a sentence ("Si te duele, ¿por qué no descansas hoy?").
- **Quotes and symbols**: keep the English “ ” (no « »), ·, ›, →, …, ×, –, —.
- **Numbers in written copy** (as the site, "2,5 cm"): decimal comma (2,5 kg;
  IMC 18,5–24,9); four digits without a separator (4000 pasos); five or more
  grouped with a point (10.000 kcal); percent without a space, as in English
  (25%); ranges with an en dash (8–12). Numbers the app formats at run time
  (`%@` filled by a formatter) follow the Spanish locale by themselves: leave
  the placeholder as it is.
- **Units as in English**: kg, lb, g, cm, m, km, mi, ml, L, kcal, h, min, s,
  °. Words are translated: steps → pasos, reps → repeticiones.
- **Placeholders that hold a device** ("this %@" = iPhone or iPad): "este %@".
  **A time**: "a las %@", "antes de las %@".
- **VoiceOver strings**: full words, no abbreviations or symbols read aloud.

## iOS and Apple names

| English | Spanish |
|---|---|
| Settings (iOS) | Ajustes ("Ajustes de iOS" where it could be read as MUSQ's) |
| Settings › MUSQ | Ajustes › MUSQ |
| the Health app | la app Salud |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| Apple Watch, Watch | Apple Watch |
| iPhone, iPad, App Store, Siri | kept |
| Apple Account | Cuenta de Apple |
| Sign in with Apple | Iniciar sesión con Apple |
| Restore Purchases | Restaurar compras |
| Photos (app), Camera | Fotos, Cámara |
| Active energy | Energía activa |

## Tabs, features and brands

| English | Spanish |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs) | Hoy · Entrenar · Ejercicios · Progreso · Perfil |
| Friends | Amigos |
| Scan (tab button: scan a meal) | Escanear |
| Log (tab button: log food by words) | Registrar |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Obtener Pro / Obtener Premium |
| Free (the free plan) | Gratis |
| free trial | prueba gratuita |
| subscription; yearly / monthly | suscripción; anual / mensual |
| %@/year, %@/month | %@/año, %@/mes |
| AI, AI coach | IA, entrenador con IA |
| Ask MUSQ (the chat) | Pregunta a MUSQ |
| meal scan; scan a meal | escaneo de comidas; escanear una comida |
| Read this meal (button) | Analizar esta comida |
| Quick log | Registro rápido |
| My meals | Mis comidas |
| Goal; Goal page | Objetivo; página Objetivo |
| goal photo | foto objetivo |
| Balance (Eat · Sleep · Train) | Equilibrio (Comer · Dormir · Entrenar) |
| Check in (Balance) | Evaluar; the noun: evaluación |
| Sunday check-in (Goal) | revisión del domingo |
| Foundations (the x-ray course) | Fundamentos |
| x-ray, in x-ray | rayos X, en rayos X |
| cue (tip on the model) | clave ("Claves de técnica", as the site) |
| pill (label on the model) | etiqueta |
| common mistake | error común |
| ghost (the mistake drawn on the model) | fantasma ("extremidades fantasma") |
| the model, the 3D model (the figure) | el atleta (as the site); "modelo 3D" only for the file |
| cheer (friends) | animar; Cheers (setting) → Ánimos |
| nudge (friends) | dar un toque; a nudge → un toque |
| friend code | código de amigo |
| feed | actividad |
| streak | racha |

## Training terms

| English | Spanish |
|---|---|
| set, sets | serie, series ("3 × 10" stays) |
| rep, reps | repetición, repeticiones; "reps" only where a unit must be short (a checker warning) |
| warm-up; warm-up set | calentamiento; serie de calentamiento |
| rest; rest day; rest timer | descanso; día de descanso; temporizador de descanso |
| workout | entrenamiento |
| session | sesión |
| split (training split) | división |
| preset; Preset 2 | plantilla; Plantilla 2 |
| plan (calorie plan, training plan) | plan |
| goal; target (weekly sets) | objetivo |
| on course, on track | en camino (tag, ring); "por buen camino" in a sentence |
| personal record; PR (tag) | récord personal; RP |
| volume (weight × reps) | volumen |
| tempo; pace | tempo ("tempo 3-1-1"); ritmo ("ritmo controlado") |
| effective sets | series efectivas |
| deload | descarga |
| 1RM, RIR, RPE | kept |
| form, technique | técnica |
| range of motion, full range | recorrido, recorrido completo |
| lockout, lock out | bloqueo, bloquear |
| eccentric / concentric | fase excéntrica / concéntrica (or la bajada / la subida) |
| pause | pausa |
| momentum, swing | impulso, balanceo |
| brace (the core) | apretar el core ("Activación del core") |
| neutral spine / grip | columna neutra / agarre neutro |
| hip hinge | bisagra de cadera |
| shoulder blades, scapula | escápulas |
| retract / depress / protract / elevate (scapula) | juntar / bajar / separar / subir las escápulas |
| torso, trunk | torso |
| lower back; upper back | zona lumbar; espalda alta |
| knees caving in | rodillas hacia dentro |
| heel, toes, mid-foot, balls of the feet | talón, punta de los pies, mitad del pie, parte delantera del pie |
| overhand / underhand / neutral / mixed / hook grip | agarre prono / supino / neutro / mixto / de gancho |
| unrack / rerack | sacar la barra del rack / devolverla al rack |
| stabilizers | estabilizadores |
| primary / secondary (muscle) | principal / secundario |
| HIGH / MODERATE / LOW ACTIVATION | ACTIVACIÓN ALTA / MEDIA / BAJA |
| Muscles Worked | Músculos trabajados |
| variation; stance | variante; postura |

Movement words (when they are not an exercise's name): squat → sentadilla,
deadlift → peso muerto, lunge → zancada, plank → plancha, push-up → flexión,
pull-up → dominada, chin-up → dominada supina, dip → fondo, row → remo,
press → press, curl → curl, fly → apertura, raise → elevación, pulldown →
jalón, pushdown → extensión en polea, shrug → encogimiento, carry → acarreo,
extension → extensión, kickback → patada, hip thrust → hip thrust,
face pull → face pull. Push → empujar / empuje; pull → tirar / tracción.

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | Spanish | English | Spanish |
|---|---|---|---|
| Chest | Pecho | Abs & Core | Abdomen y core |
| Back | Espalda | Glutes | Glúteos |
| Shoulders | Hombros | Quads | Cuádriceps |
| Biceps | Bíceps | Hamstrings | Isquiotibiales |
| Triceps | Tríceps | Calves | Pantorrillas |
| Forearms | Antebrazos | Adductors | Aductores |

"Abs" next to one other group (muscleGroup.abs.pair) → "Abdomen".

**Library filter**: All → Todos; Chest → Pecho; Back → Espalda; Shoulders →
Hombros; Arms → Brazos; Legs → Piernas; Core → Core.

**Muscle parts** (labels): Front delts → Deltoides anterior; Side delts →
Deltoides lateral; Rear delts → Deltoides posterior; Lats → Dorsales;
Upper back → Espalda alta; Lower back → Zona lumbar.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all, lower case in a
sentence after a colon: pecho, espalda, hombros, brazos, piernas, abdomen,
cuerpo completo. bodyPart.label.*: Pecho, Espalda, Hombros, Brazos, Piernas,
Abdomen, Cuerpo completo.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`es_names.json`):

| English | Spanish | English | Spanish |
|---|---|---|---|
| Pectoralis Major | Pectoral mayor | Upper / Middle / Lower Pectoralis | Pectoral superior / medio / inferior |
| pectoralis minor | pectoral menor | Serratus Anterior | Serrato anterior |
| Anterior / Lateral / Posterior Deltoid | Deltoides anterior / lateral / posterior | Rotator Cuff | Manguito rotador |
| Supraspinatus / Infraspinatus / Subscapularis | Supraespinoso / Infraespinoso / Subescapular | Teres Major / Minor | Redondo mayor / menor |
| Latissimus Dorsi | Dorsal ancho | Rhomboids | Romboides |
| Trapezius; Upper / Middle / Lower Trapezius | Trapecio; trapecio superior / medio / inferior | Levator Scapulae | Elevador de la escápula |
| Erector Spinae | Erector de la columna | quadratus lumborum | cuadrado lumbar |
| Biceps Brachii | Bíceps braquial | Triceps Brachii; long head | Tríceps braquial; cabeza larga del tríceps |
| Brachialis | Braquial | Brachioradialis | Braquiorradial |
| Forearm / Wrist / Finger Flexors | Flexores del antebrazo / de la muñeca / de los dedos | Wrist Extensors; Extensor Digitorum | Extensores de la muñeca; Extensor de los dedos |
| Flexor Digitorum Superficialis / Profundus | Flexor superficial / profundo de los dedos | Flexor Pollicis Longus | Flexor largo del pulgar |
| flexor / extensor carpi radialis | flexor / extensor radial del carpo | pronator teres; supinator | pronador redondo; supinador |
| Rectus Abdominis | Recto abdominal | Transverse Abdominis | Transverso abdominal |
| Obliques | Oblicuos | Hip Flexors | Flexores de la cadera |
| Gluteus Maximus / Medius / Minimus | Glúteo mayor / medio / menor | deep hip rotators | rotadores profundos de la cadera |
| Quadriceps; rectus femoris | Cuádriceps; recto femoral | Hamstrings | Isquiotibiales |
| Adductors; Adductor Magnus / Longus | Aductores; aductor mayor / largo | gracilis; pectineus | grácil; pectíneo |
| Gastrocnemius | Gastrocnemio | Soleus | Sóleo |
| Tibialis Anterior / Posterior | Tibial anterior / posterior | Fibularis Longus; peroneals | Peroneo largo; peroneos |
| toe flexors / extensors | flexores / extensores de los dedos del pie | neck flexors | flexores del cuello |

In running prose the common plural forms read better after the first
mention: glúteos, dorsales, trapecios, deltoides, isquiotibiales, cuádriceps,
pantorrillas, abdominales, oblicuos, antebrazos. "core" stays (as the site).

## Equipment and the library

Tags under titles and in library rows are the UPPER CASE forms of
`es_names.json`: BARRA, MANCUERNA, POLEA, MÁQUINA, PESO CORPORAL, PESA RUSA,
BANCO, BANDA ELÁSTICA, DISCO, BARRA EZ, BARRA HEXAGONAL, BARRA DE SEGURIDAD,
LANDMINE, CUERDA DE BATALLA, CINTURÓN, CINTURÓN DE LASTRE, CUERDA PARA SALTAR,
BALÓN MEDICINAL, FITBALL, CAJÓN PLIOMÉTRICO, REMOERGÓMETRO, TRINEO,
DESLIZADORES, RUEDA ABDOMINAL, RODILLO DE MUÑECA, TOALLA.

**BODYWEIGHT is PESO CORPORAL**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Sin equipamiento".
Keep the two apart.

In prose: barra, mancuerna, pesa rusa (the exercise names keep "Kettlebell"),
disco, polea, agarre (handle), cuerda, barra recta, barra en V, columna de
peso, máquina, máquina Smith, banco plano / inclinado / declinado, rack,
ganchos del rack (J-hooks), topes de seguridad (safety pins; the SAFETY BAR is
the squat bar), almohadilla, rodillo (leg pad), plataforma, asiento,
respaldo, banda elástica. "bell" alone is the kettlebell (pesa rusa).

| English | Spanish |
|---|---|
| Equipment; My equipment | Equipamiento; Mi equipamiento |
| Beginner / Intermediate / Advanced | Principiante / Intermedio / Avanzado |
| Stance (picker) | Postura |
| Standard / Wide / Narrow / High / Low (stance options) | Estándar / Abierta / Cerrada / Alta / Baja |
| Staggered | Escalonada |
| Do this instead | Haz esto en su lugar |
| Why it matters | Por qué importa |

Stance options are upper-cased in a segmented control and must fit the
item's `max` (10 characters with five options).

## Splits

| English | Spanish |
|---|---|
| Full Body; Full Body A / B | Cuerpo completo; Cuerpo completo A / B |
| Upper / Lower; Upper, Lower A | Tren superior / Tren inferior; Tren superior, Tren inferior A |
| Push / Pull / Legs; Push, Pull, Legs A | Empuje / Tracción / Piernas; Empuje, Tracción, Piernas A |
| Front / Back; Front, Back (split day) | Frontal / Posterior; Frontal, Posterior |
| Bro split | Un grupo por día |
| Chest, Back (bro split day), Shoulders, Arms | Pecho, Espalda, Hombros, Brazos |
| Push day, Leg day, Upper day, Front day, Chest day | Día de empuje, Día de piernas, Día de tren superior, Día frontal, Día de pecho |
| %@ day (a day the user named) | Día de %@ |
| SPLIT | DIVISIÓN |

## Health and food

| English | Spanish |
|---|---|
| steps | pasos |
| walk; log a walk | caminata; registrar una caminata |
| water; glass; bottle | agua; vaso; botella |
| sleep (noun); bedtime | sueño; hora de dormir |
| calories, kcal | calorías, kcal |
| macros; protein, carbs, fat, fiber | macros; proteína, carbohidratos, grasa, fibra |
| meal; breakfast, lunch, dinner, snack | comida; desayuno, almuerzo, cena, snack |
| weight; weigh-in; body fat | peso; pesaje; grasa corporal |
| BMI, BMR, TDEE | IMC, TMB, GET |
| lose fat / build muscle / maintain | perder grasa / ganar músculo / mantener |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in Spanish the
water and walk logs read digits and unit symbols only (ml, l, oz, km, mi,
min, h; no "vasos", "pasos" or "minutos"), and the food log reads the words of
FoodWords-es. Write these exactly, with whole numbers:

| English example | Spanish example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | “500 ml” o “1 l” |
| Say or type “2 glasses” | Di o escribe “500 ml” |
| “30 minutes” or “4,000 steps” (walk, not understood) | “30 min” o “2 km” |
| Say or type “walked 30 minutes” | Di o escribe “30 min” |
| “2 eggs and a bowl of rice” | “2 huevos y un plato de arroz” |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 plato de paella y 2 huevos |
| chicken rice and iced tea (placeholder) | tortilla española y jugo de naranja |
| “phở bò” or “2 eggs”, “phở 450 kcal” | “paella” o “2 huevos”, “paella 450 kcal” |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | “500 ml”, “30 min” o “paella 650 kcal” |
| “2 eggs, not 3” (fix for the AI) | “2 huevos, no 3” |
| “fried in butter” (note) | “frito en mantequilla” |
| Beef pho, Chicken rice… (My meals name) | Paella, Tortilla española… |

The FoodWords-es tests hold the food phrases above, and the food names hold
their words (Huevo, Arroz, Paella, Plátano, Leche, Tortilla española, Jugo de
naranja, Café).

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat: "pecho y espalda"), its
parts are the bodyPart.* values above, and its nudges are the app's four
nudge keys: "Time to train! 💪" → "¡Hora de entrenar! 💪", "Drink some water
💧" → "Bebe agua 💧", "Log your meal 🍽️" → "Registra tu comida 🍽️",
"You've got this 🔥" → "¡Tú puedes! 🔥". The start sentences put {parts} after
a colon: "Training {parts} now." → "Entrenando ahora: {parts}."

## Same English, different meaning

| English | Where | Spanish |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Espalda |
| Back | back button | Atrás |
| BACK / FRONT | body-map views | POSTERIOR / FRONTAL |
| Back | split day of Front / Back | Posterior |
| Set | one set (noun, button "Set") | Serie |
| set | a verb ("Set your training days") | fijar, elegir |
| Done | habit grid: a day done | Hecho |
| Done | button closing a sheet | Listo |
| Close | button | Cerrar |
| Close | eating check-in: nearly reached | Cerca |
| Log | button | Registrar |
| log | noun | registro |
| Light | model colour | Claro |
| light | weight | ligero |
| Free | price, plan | Gratis |
| free weights | equipment | peso libre |
| Rest | day without training; timer | Descanso |
| Lower / Push / Pull | split days | Tren inferior / Empuje / Tracción |
| lower / push / pull | verbs in cues | baja / empuja / tira de, lleva |
| plan | calorie plan | plan |
| plan | subscription | plan (suscripción where it must be clear) |
| check in | Balance action | Evaluar |
| check-in | Goal page, weekly | revisión |
| Stance | the picker | Postura |
| Start %@ | Today's session button ("Start Push day") | Empezar: %@ |

## Ten example pairs

| English | Spanish |
|---|---|
| Keep wrists stacked (pill) | Muñecas alineadas |
| Lie on the flat bench with your eyes under the bar. | Acuéstate en el banco plano con los ojos debajo de la barra. |
| Standing square with locked knees, so the body sways with every press. | Quedarse de pie con los pies paralelos y las rodillas bloqueadas, de modo que el cuerpo se balancea en cada press. |
| COMMON MISTAKE | ERROR COMÚN |
| Recovering: %@ | Recuperándose: %@ |
| Delete %@? | ¿Eliminar %@? |
| New PR! %@ %@ 🏆 | ¡Nuevo RP! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Usa dos discos delgados de 2,5–5 kg, uno bajo cada talón. También sirve una tabla delgada. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | GRATIS · %1$#@lessons@ · %2$d MIN, forms %1$d LECCIÓN / %1$d LECCIONES |
| Add a bar: Romanian Deadlift | Añade una barra: Romanian Deadlift |
