# Brazilian Portuguese (pt-BR) style and glossary (2026-12-16)

Rules every Brazilian Portuguese string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`pt-BR.lproj/Content.strings`),
the Foundations course (`pt-BR.lproj/Foundations.strings` + `.stringsdict`),
the widgets, InfoPlist, the friends' push texts, and the food names and words.
English is the source. The words below reuse the Portuguese site
(musq.app/pt) wherever it already chose one, so the app and the site say the
same thing.

The 183 muscle and equipment names of the data, in their three casings, are in
`pt-BR_names.json` (merged as they are; not batched). The batches and the
check are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang pt-BR OUT.json BATCH.json`.

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or changed. Portuguese
   may put an article or a preposition before one, always masculine, as the
   site does ("o Back Squat", "no Romanian Deadlift", "Como fazer o Barbell
   Bench Press"); the name itself never changes. A lower-case movement word in
   running English is not a name and is translated ("keep the squat upright" →
   "mantenha o tronco ereto no agachamento").
2. **Muscles**: anatomical names in coaching text ("glúteo máximo",
   "latíssimo do dorso"); the short labels below for muscle groups and parts
   (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar (no article, no
   agreement): "Em recuperação: Peito, Costas", "Hoje: Peito, Abdômen e core.
   Vamos lá!", "Alex também treina hoje: pernas". Not "Recuperando seu peito",
   not "Alex treinou pernas hoje".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ (masculine: "o MUSQ", as the site), Premium, Pro.
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set, in the same order unless they are numbered. `%%`
   only where the English has it. Keep U+00A0 (no-break space) between a
   number and its unit, `**bold**` pairs, line breaks, `{parts}`-style
   placeholders, and `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it).

## Brazilian Portuguese style

- **Variety: Brazil, never Portugal.** *Você*, mostly left implicit ("Registre
  sua refeição", not "Você deve registrar sua refeição"); never *tu*, *teu*,
  *tua*, *vós*. Brazilian words: tela (not ecrã), usuário (not utilizador),
  celular (not telemóvel; "iPhone" where the English says iPhone), café da
  manhã (not pequeno-almoço), registrar / registro (not registar / registo),
  academia, treino, equipe, contato, fato, ônibus. Progressive with the
  gerund: "está treinando", never "está a treinar". Brazilian spelling with
  the accents Brazil writes: abdômen, quilômetro, câmera, gênero, Antônio.
  The checker warns on ecrã, utilizador, telemóvel, pequeno-almoço, registar
  and its forms, "está a" + infinitive, tu/teu/tua.
- **Coaching voice**: the standard Brazilian imperative (the *você* form, as
  apps and the site write it): "Mantenha", "Desça", "Suba", "Segure",
  "Empurre", "Puxe", "Contraia o core", "Leve os cotovelos para trás", "Toque".
  Pronominal verbs as the site writes them, without the pronoun: "Deite no
  banco", "Sente no banco", "Incline o tronco". Short and direct, as a coach
  says it.
- **Mistakes** are described as the site's "Erro comum" does: an infinitive
  ("Deixar os joelhos irem para dentro…", "Abrir os braços a 90° do
  tronco…") or a noun phrase ("Joelhos caindo para dentro…", "Pés soltos, na
  ponta dos pés…"). Keep one form inside a lift's cues.
- **No gender for the member.** No adjective or participle that agrees with
  the reader: not "pronto/pronta", "cansado/a", "bem-vindo/a", "sentado",
  "deitado", "ereto", "parado", "conectado", "inscrito", "ocupado". Rephrase
  with a noun or a verb, or make the word agree with a body part:
  - "Tudo pronto", "Tudo pronto para amanhã" (not "Pronto/Pronta")
  - "Boas-vindas ao MUSQ" (not "Bem-vindo")
  - "Tronco ereto", "Mantenha o tronco ereto", "Sente com o tronco ereto"
    (not "Ereto", "Fique ereto", "Sente-se ereto")
  - "Corpo parado", "sem se mexer" (not "Parado")
  - "na posição sentada", "Deite de costas" (not "Sentado:", "Deitado")
  - "Sessão iniciada" (not "Você está conectado")
  - "quando o tempo está curto" (not "quando você está ocupado")
  Adjectives ending in -e are fine ("firme", "estável", "forte", "leve").
  The app speaking of itself is masculine ("o MUSQ"), so "Obrigado" is fine.
  A friend's gender is unknown: use the name, not "seu amigo/sua amiga"
  ("%@ está na sua lista de amigos").
- **Case**: sentence case for titles, buttons, tabs, labels and chips
  ("Registrar refeição", "Músculos trabalhados", "Meus equipamentos"); UPPER
  CASE only where the English is upper case ("COMMON MISTAKE" → "ERRO COMUM").
  Lower case after a colon unless a label or a name follows. Never Title Case
  ("Registrar Refeição" is wrong).
- **Quotes and symbols**: keep the English “ ” (no « »), ·, ›, →, …, ×, –, —.
  No ¿ or ¡ (Spanish): the checker makes them an error.
- **Numbers in written copy**: decimal comma (2,5 kg; IMC 18,5–24,9; 0,8 g por
  kg); thousands with a point from four digits on, as the pt-BR number
  formatter writes them (4.000 passos, 10.000 kcal); percent without a space,
  as in English (25%); ranges with an en dash (8–12). Numbers the app formats
  at run time (`%@` filled by a formatter, `%lld`) follow the pt-BR locale by
  themselves: leave the placeholder as it is.
- **Units as in English**: kg, lb, g, cm, m, km, mi, ml, L, kcal, h, min, s,
  °. Words are translated: steps → passos, reps → repetições.
- **Placeholders that hold a device** ("this %@" = iPhone or iPad): "este %@",
  "no seu %@". **A time**: "às %@", "antes das %@".
- **VoiceOver strings**: full words, no abbreviations or symbols read aloud.

## Plural forms (one and 0)

String Catalog plurals in pt-BR are **one + other** ("many" is accepted but
not needed). In Portuguese the **"one" form also shows for 0** (CLDR: i = 0..1,
so 0, 1 and 1,5 take "one"). A "one" form must read well for 0 and for 1:

- Where the count can be 0 (sets done, days logged, friends, scans or
  questions left), write the one form so the number does not need a singular
  noun after it: a label form ("Séries: %lld", "Dias seguidos: %lld"), or a
  wording that reads with 0 and 1 ("%lld análise restante hoje" reads badly
  with 0: "Análises restantes hoje: %lld" reads with both).
- Where the count is never 0 (a lift's parts, a lesson's minutes, a streak
  shown only from 1 up), the plain singular is fine: "%lld dia", "%lld min".
- Read the item's code context to see if 0 can occur. When unsure, write the
  form that reads with 0.
- Food size words are not String Catalog plurals: the app uses "one" for
  every amount below 2 ("½ ovo", "1 ovo", "1½ ovo", "2 ovos").

## iOS and Apple names

Apple's own Brazilian Portuguese names, as iOS shows them.

| English | pt-BR |
|---|---|
| Settings (iOS) | Ajustes ("Ajustes do iOS" where it could be read as MUSQ's) |
| Settings › MUSQ | Ajustes › MUSQ |
| the Health app | o app Saúde |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| Apple Watch, Watch | Apple Watch |
| iPhone, iPad, App Store, Siri | kept |
| Apple Account | Conta Apple |
| Sign in with Apple | Iniciar sessão com a Apple |
| Restore Purchases | Restaurar compras |
| Photos (app), Camera | Fotos, Câmera |
| Active energy | Energia ativa |
| Lock Screen; Home Screen | Tela Bloqueada; Tela de Início |
| Live Activities | Atividades ao Vivo |
| Dictation | Ditado |
| Delete (button) | Apagar ("Apagar %@?") |
| Done (button closing a sheet) | OK |
| Cancel; Edit; Save; Share | Cancelar; Editar; Salvar; Compartilhar |
| Sleep stages Awake / REM / Core / Deep | Acordado / REM / Essencial / Profundo (the Saúde app's names) |

## Tabs, features and brands

| English | pt-BR |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs) | Hoje · Treinar · Exercícios · Progresso · Perfil |
| Friends | Amigos |
| Scan (tab button: scan a meal) | Escanear |
| Log (tab button: log food by words) | Registrar |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Obter Pro / Obter Premium |
| Free (the free plan) | Grátis |
| free trial | teste grátis |
| subscription; subscribe; yearly / monthly | assinatura; assinar; anual / mensal |
| %@/year, %@/month | %@/ano, %@/mês |
| AI, AI coach | IA, treinador com IA |
| Ask MUSQ (the chat) | Pergunte ao MUSQ |
| meal scan; scan a meal; a scan (one use) | escaneamento de refeição; escanear uma refeição; um escaneamento |
| Read this meal (button); read (the AI reads the photo) | Analisar esta refeição; analisar |
| Quick log | Registro rápido |
| My meals | Minhas refeições |
| Goal (what the member aims for; the Goal page) | Objetivo; página Objetivo |
| goal photo | foto do objetivo |
| goal, target, aim (a number: steps, protein, weekly sets) | meta ("meta de passos", "meta de proteína") |
| Aim for %lld g | Procure chegar a %lld g |
| Balance (Eat · Sleep · Train) | Equilíbrio (Comer · Dormir · Treinar) |
| Strong · On track · Building · Getting going (Balance words) | Forte · No rumo certo · Avançando · Começando (never a bare "no caminho": "on the way") |
| Check in (Balance); a check-in | Avaliar; uma avaliação |
| Sunday check-in (Goal) | revisão de domingo |
| Your journey | Sua jornada |
| Foundations (the x-ray course); lesson | Fundamentos; lição |
| x-ray, in x-ray | raio X, em raio X ("Demos de posicionamento em raio X", as the site) |
| cue (tip on the model); FORM CUES | dica ("Dicas de execução", as the site); DICAS DE EXECUÇÃO |
| pill (label on the model) | etiqueta |
| common mistake | erro comum |
| Do this instead; Why it matters | Faça assim; Por que importa (as the site) |
| ghost (the mistake drawn on the model) | fantasma ("membros fantasma", as the site) |
| the model, the 3D model (the figure) | o atleta (as the site); "modelo 3D" only for the file |
| Setup (tab, drawer) | Preparação |
| cheer (friends: button, verb); a cheer; Cheers (setting) | Incentivar; um incentivo; Incentivos |
| nudge (friends) | cutucar; a nudge → uma cutucada |
| nudge (a reminder notification) | lembrete |
| friend code | código de amigo |
| feed | atividade |
| streak | sequência ("sequência de 5 dias") |
| due | pendente |
| so far | até agora |
| typed in by hand | digitado manualmente (never "escrito à mão": that is handwritten) |
| within 24 hours | em até 24 horas |
| your OK | sua permissão |
| score (a pillar's or Balance's 0–100 number) | nota ("Sua nota aparece…", "Como esta nota funciona", "Nota em Comer %lld", "Sem nota"); the verb stays pontuar ("O sono não é pontuado"); "not a medical score" → "não é uma pontuação médica" |
| … is paused for now. Try again later. | … está em pausa por enquanto. Tente de novo mais tarde. |
| Sign in to … (generic) | Entre para … ("Entre para usar Amigos."); the Apple button and its sentences keep "Iniciar sessão com a Apple" |
| Premium / Pro makes %lld (goal photos) a year | O Premium gera %lld por ano; O Pro gera até %lld |
| worked out on the device and never saved | calculado no dispositivo e nunca salvo |
| %@ + %lld more | %@ e mais %lld (never "2 a mais": "two extra") |
| About right (eating against the plan) | Dentro do plano |
| Renews at %@ a year / a month | Renova por %@ por ano / por mês |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | Atleta em raio X; FALHA AO CARREGAR O MODELO 3D |
| double-tap to reset (the view) | toque duas vezes para redefinir |
| Teal (colour option) | Turquesa |
| a Foundations line whose English is a pill's | the pill's words ("Empurre o chão", "Passos curtos, iguais") |

## Training terms

| English | pt-BR |
|---|---|
| set, sets | série, séries ("3 × 10" stays) |
| rep, reps | repetição, repetições; "reps" only where a unit must be short (a checker warning) |
| warm-up; warm-up set | aquecimento; série de aquecimento |
| rest; rest day; rest timer | descanso; dia de descanso; timer de descanso |
| workout; training | treino |
| session | sessão |
| split (training split) | divisão (divisão de treino) |
| preset; Preset 2 | predefinição; Predefinição 2 |
| plan (calorie plan, training plan) | plano |
| on course, on track | no rumo certo |
| personal record; PR (tag) | recorde pessoal; RP |
| volume (weight × reps) | volume |
| tempo; pace | cadência ("cadência 3-1-1"); ritmo ("ritmo controlado") |
| effective sets | séries efetivas |
| deload | semana de descarga |
| 1RM, RIR, RPE | kept |
| form, technique | execução ("boa execução", as the site), técnica |
| range of motion, full range | amplitude de movimento, amplitude completa |
| lockout, lock out | travamento, travar |
| eccentric / concentric | fase excêntrica / concêntrica (or a descida / a subida; "fase negativa" as the site) |
| pause | pausa |
| momentum, swing | impulso, balanço ("Balanço do corpo", as the site) |
| brace (the core); brace your trunk | contrair o core ("Contração do core", as the site); "contraia o core", never "contraia o tronco" |
| squeeze (glutes) | contrair os glúteos |
| neutral spine / grip | coluna neutra / pegada neutra |
| hip hinge; hinge at the hips | dobradiça de quadril; dobrar no quadril, "faça a dobradiça de quadril" (never "flexionar no quadril") |
| hips | quadril (singular, as Brazil says it: "leve o quadril para trás") |
| shoulder blades, scapula | escápulas |
| retract / depress / protract / elevate (scapula) | puxar para trás (aproximar) / puxar para baixo / afastar / elevar as escápulas |
| pinch (the shoulder blades) | aproximar, juntar; impingement → impacto (never "beliscar") |
| torso, trunk | tronco |
| lower back; upper back; mid-back | lombar ("a lombar"); parte alta das costas (labels, pills, titles, badges: "Alto das costas"; "bar high on the upper back" → "no alto das costas"); meio das costas |
| chest up, proud chest | peito aberto |
| flat back | costas retas (never "costas planas") |
| square (hips, shoulders, chest) | alinhado, de frente |
| knees caving in | joelhos indo para dentro, joelhos para dentro |
| knees out | joelhos para fora |
| heel, toes, mid-foot, balls of the feet | calcanhar, ponta dos pés, meio do pé, parte da frente do pé |
| overhand / underhand / neutral / mixed / hook grip | pegada pronada / supinada / neutra / mista / em gancho |
| grip (the hold) | pegada (as the site) |
| unrack / rerack | tirar a barra do suporte / devolver a barra ao suporte |
| stabilizers | estabilizadores |
| primary / secondary (muscle) | principal / secundário (as the site) |
| HIGH / MODERATE / LOW ACTIVATION | ATIVAÇÃO ALTA / MÉDIA / BAIXA |
| Muscles Worked | Músculos trabalhados |
| variation; stance (the picker) | variação; posição |
| working arm / leg / elbow / shoulder / foot / knee | o braço / a perna / o cotovelo / o ombro / o pé / o joelho que trabalha (cue titles "Perna que trabalha", "Joelho que trabalha"; never "de trabalho"; the pill "Cotovelo ativo ~45°" keeps "ativo" for its budget) |
| lean back (pill: No leaning back, slight lean back) | reclinar ("Sem reclinar", "Dobradiça leve, sem reclinar", "Tronco levemente reclinado"); No rocking back → "Sem jogar para trás" |
| spine long | coluna alongada |
| X Path (cue title) | Trajetória do / da X ("Trajetória do halter", "Altura e trajetória da barra"); "trajeto" only where 30 characters do not hold "trajetória" ("Cotovelos e trajeto da barra") and in the site's "Trajeto do empurrão / da remada" |
| mistake badges (UPPER CASE, English -ING) | gerund, never the infinitive: "PUXANDO POR TRÁS DO PESCOÇO", "BALANÇANDO PARA TRÁS", "AGACHANDO EM VEZ DE DOBRAR" |

Movement words (when they are not an exercise's name), as the site writes
them: squat → agachamento, deadlift → levantamento terra, Romanian deadlift →
levantamento terra romeno (stiff where the English says stiff-leg), lunge →
afundo, walking lunge → passada, plank → prancha, push-up → flexão de braço,
pull-up → barra fixa, chin-up → barra fixa supinada, dip → paralelas (mergulho
where it is the movement), row → remada, bench press → supino, overhead press →
desenvolvimento, press (generic) → empurrar / empurrão, curl → rosca (biceps),
leg curl → flexão de joelhos (mesa flexora), leg extension → cadeira
extensora, fly → crucifixo, raise → elevação (lateral raise → elevação
lateral), pulldown → puxada, pushdown → tríceps na polia, skull crusher →
tríceps testa, shrug → encolhimento, carry → caminhada com carga (farmer's
carry: caminhada do fazendeiro), extension → extensão, kickback → coice, hip
thrust → elevação pélvica, bridge → ponte, step-up → subida no banco
(caixote), crunch → abdominal, face pull → face pull, good morning → good
morning. Push → empurrar; pull → puxar.

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "joelhos macios / suaves / moles / soltos",
"cotovelos macios", "afrouxar".

| English | pt-BR |
|---|---|
| soft knees, knees unlocked (sentence) | joelhos levemente flexionados, sem travar os joelhos, joelhos destravados (as the site) |
| Knees soft (pill) | Sem travar; Joelhos destravados where it fits |
| Soft knees, fixed | Joelhos fixos, sem travar |
| soft elbows (sentence) | cotovelos levemente flexionados, leve flexão nos cotovelos (as the site) |
| Soft, fixed elbow(s) (pill) | Leve flexão fixa |
| Arms long, elbows soft | Braços estendidos, sem travar |
| the elbows soften / knees soften into a bend | os cotovelos perdem o travamento / os joelhos vão se flexionando |
| arms long, legs long | braços estendidos, pernas estendidas (never "braços longos") |
| tall (stand tall, sit tall, stay tall) | tronco ereto ("Sente com o tronco ereto"; pill "Tronco ereto") |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | pt-BR | English | pt-BR |
|---|---|---|---|
| Chest | Peito | Abs & Core | Abdômen e core |
| Back | Costas | Glutes | Glúteos |
| Shoulders | Ombros | Quads | Quadríceps |
| Biceps | Bíceps | Hamstrings | Posteriores |
| Triceps | Tríceps | Calves | Panturrilhas |
| Forearms | Antebraços | Adductors | Adutores |

"Hamstrings" as a label is "Posteriores" (the site's library says "Posteriores
de coxa"; a label's `max` doesn't hold it); in a sentence "posteriores de coxa"
or, anatomically, "isquiotibiais". "Abs" next to one other group
(muscleGroup.abs.pair) → "Abdômen".

**Library filter**: All → Todos; Chest → Peito; Back → Costas; Shoulders →
Ombros; Arms → Braços; Legs → Pernas; Core → Abdômen (as the site's library).

**Muscle parts** (labels): Front delts → Deltoide anterior; Side delts →
Deltoide lateral; Rear delts → Deltoide posterior; Lats → Dorsais; Upper back →
Alto das costas; Lower back → Lombar; Traps → Trapézio; Obliques → Oblíquos.
"Dorsais" is masculine ("os dorsais"). Biceps in prose is singular, like "o tríceps": "o bíceps levanta", "os dorsais e o bíceps".

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all, lower case in a
sentence after a colon: peito, costas, ombros, braços, pernas, abdômen, corpo
inteiro. bodyPart.label.*: Peito, Costas, Ombros, Braços, Pernas, Abdômen,
Corpo inteiro.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`pt-BR_names.json`; the site's Muscles Worked words first):

| English | pt-BR | English | pt-BR |
|---|---|---|---|
| Pectoralis Major | Peitoral maior | Upper / Middle / Lower Pectoralis | Peitoral superior / médio / inferior |
| pectoralis minor | peitoral menor | Serratus Anterior | Serrátil anterior |
| Anterior / Lateral / Posterior Deltoid | Deltoide anterior / lateral / posterior | Rotator Cuff | Manguito rotador |
| Supraspinatus / Infraspinatus / Subscapularis | Supraespinal / Infraespinal / Subescapular | Teres Major / Minor | Redondo maior / menor |
| Latissimus Dorsi | Latíssimo do dorso | Rhomboids | Romboides |
| Trapezius; Upper / Middle / Lower Trapezius | Trapézio; trapézio superior / médio / inferior | Levator Scapulae | Levantador da escápula |
| Erector Spinae | Eretores da espinha | quadratus lumborum | quadrado lombar |
| Biceps Brachii | Bíceps braquial | Triceps Brachii; long head | Tríceps braquial; cabeça longa do tríceps |
| Brachialis | Braquial | Brachioradialis | Braquiorradial |
| Forearm / Wrist / Finger Flexors | Flexores do antebraço / do punho / dos dedos | Wrist Extensors; Extensor Digitorum | Extensores do punho; Extensor dos dedos |
| Flexor Digitorum Superficialis / Profundus | Flexor superficial / profundo dos dedos | Flexor Pollicis Longus | Flexor longo do polegar |
| flexor / extensor carpi radialis | flexor / extensor radial do carpo | pronator teres; supinator | pronador redondo; supinador |
| Rectus Abdominis | Reto abdominal | Transverse Abdominis | Transverso do abdômen |
| Obliques | Oblíquos | Hip Flexors | Flexores do quadril |
| Gluteus Maximus / Medius / Minimus | Glúteo máximo / médio / mínimo | deep hip rotators | rotadores profundos do quadril |
| Quadriceps; rectus femoris | Quadríceps; reto femoral | Hamstrings | Isquiotibiais |
| Adductors; Adductor Magnus / Longus | Adutores; adutor magno / longo | gracilis; pectineus | grácil; pectíneo |
| Gastrocnemius | Gastrocnêmio | Soleus | Sóleo |
| Tibialis Anterior / Posterior | Tibial anterior / posterior | Fibularis Longus; peroneals | Fibular longo; fibulares |
| toe flexors / extensors | flexores / extensores dos dedos do pé | neck flexors; thumb flexors | flexores do pescoço; flexores do polegar |

The site's Muscles Worked rows say "Grande dorsal" and its prose says
"latíssimo do dorso (dorsal)": the app uses "Latíssimo do dorso" (the
anatomical name) and "dorsais" in running prose after the first mention. In
prose the common plural forms read better after the first mention: glúteos,
dorsais, trapézio, deltoides, posteriores de coxa, quadríceps, panturrilhas,
abdominais, oblíquos, antebraços. "core" stays (as the site). Wrist is
"punho" (as the site), never "pulso" in coaching text.

## Equipment and the library

Tags under titles and in library rows are the UPPER CASE forms of
`pt-BR_names.json`: BARRA, HALTER, POLIA, MÁQUINA, PESO CORPORAL, KETTLEBELL,
BANCO, ELÁSTICO, ANILHA, BARRA W, BARRA HEXAGONAL, BARRA SAFETY, LANDMINE,
CORDA NAVAL, CINTO, CINTO DE LASTRO, CORDA DE PULAR, BOLA MEDICINAL, BOLA
SUÍÇA, CAIXOTE, REMO ERGÔMETRO, TRENÓ, DISCOS DESLIZANTES, RODA ABDOMINAL, ROLO
DE PUNHO, TOALHA (the site's words: Barra, Halter, Polia, Máquina, Peso
corporal, Kettlebell, Barra W).

**BODYWEIGHT is PESO CORPORAL**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Sem equipamento".
Keep the two apart.

In prose: barra, halter (plural halteres), kettlebell, anilha, polia (the
machine; "na polia alta"), cabo (the cable itself: "os cabos puxam"), pegador
(handle), corda, barra reta, triângulo (V-bar), pilha de pesos (weight stack),
máquina, máquina Smith, banco reto / inclinado / declinado, rack, suportes do
rack (J-hooks), travas de segurança (safety pins; BARRA SAFETY is the squat
bar), almofada (pad, leg pad), plataforma (footplate), carrinho (the leg press
or hack squat carriage, never "trenó": TRENÓ is the push sled), assento,
encosto, elástico, eixo (machine pivot). "bell" alone is the kettlebell.

| English | pt-BR |
|---|---|
| Equipment; My equipment | Equipamento; Meus equipamentos |
| Beginner / Intermediate / Advanced | Iniciante / Intermediário / Avançado (as the site) |
| Stance (picker) | Posição |
| Standard / Wide / Narrow / High / Low (stance options) | Padrão / Aberta / Fechada / Alta / Baixa |
| Staggered; Kneeling; Standing | Escalonada; Ajoelhada; Em pé |
| Upright; Bent-Over; Side Lean; Forward Lean | Ereta; Tronco inclinado; Inclinação lateral; Inclinada à frente |
| High Bar / Low Bar | Barra alta / Barra baixa |
| Rope; V-Bar | Corda; Triângulo |
| Do this instead | Faça assim |
| Why it matters | Por que importa |
| pad (arm, chest, thigh, knee, leg-curl, wall pad); pads | almofada; almofadas ("Braço na almofada", "COTOVELOS SAINDO DA ALMOFADA", "Almofadas nas coxas"); back pad → encosto; footrests → apoios; Support (cue title) → Apoio |
| mat | colchonete (never "tapete") |
| mini band | minielástico |
| legs stacked (lying on the side) | pernas uma sobre a outra (never "empilhadas") |

Stance options agree with "posição" (feminine), never with the reader. They
are upper-cased in a segmented control and must fit the item's `max` (10
characters with five options).

## Splits

| English | pt-BR |
|---|---|
| Full Body; Full Body A / B | Corpo inteiro; Corpo inteiro A / B |
| Upper / Lower; Upper, Lower A | Superiores / Inferiores; Superiores, Inferiores A |
| Push / Pull / Legs; Push, Pull, Legs A | Empurrar / Puxar / Pernas; Empurrar, Puxar, Pernas A |
| Front / Back; Front, Back (split day) | Anterior / Posterior |
| Bro split | Um grupo por dia |
| Chest, Back (bro split day), Shoulders, Arms | Peito, Costas, Ombros, Braços |
| Push day, Leg day, Upper day, Chest day | Dia de empurrar, Dia de pernas, Dia de superiores, Dia de peito |
| Front day, Back day (Front / Back split) | Cadeia anterior, Cadeia posterior ("Dia anterior" reads as "the day before") |
| %@ day (a day the user named) | Dia de %@ |
| SPLIT | DIVISÃO |

## Health and food

| English | pt-BR |
|---|---|
| steps | passos |
| walk; log a walk | caminhada; registrar uma caminhada |
| water; glass; bottle | água; copo; garrafa |
| sleep (noun); bedtime | sono; hora de dormir |
| calories, kcal | calorias, kcal |
| macros; protein, carbs, fat, fiber | macros; proteína, carboidratos ("Carbos" where a label must be short), gordura, fibra |
| meal; breakfast, lunch, dinner, snack | refeição; café da manhã, almoço, jantar, lanche |
| weight; weigh-in; body fat | peso; pesagem; gordura corporal |
| BMI, BMR, TDEE | IMC, TMB, GET |
| lose fat / build muscle / maintain; Stay fit | perder gordura / ganhar massa muscular / manter; Em forma |
| cardio ("150–300 minutes of cardio a week") | cardio (never "aeróbico") |
| How did you eat today? (check-in) | Como foi sua alimentação hoje? |
| eating against your plan | alimentação em relação ao seu plano |
| Steps during your logged MUSQ workouts don't count | Os passos durante seus treinos registrados no MUSQ não contam |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in pt-BR the
water and walk logs read digits and unit symbols only (ml, l, oz, km, mi,
min, h; no "copos", "passos" or "minutos"), and the food log reads the words
of FoodWords-pt-BR. Write these exactly, with whole numbers:

| English example | pt-BR example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | “500 ml” ou “1 l” |
| Say or type “2 glasses” | Diga ou digite “500 ml” |
| “30 minutes” or “4,000 steps” (walk, not understood) | “30 min” ou “2 km” |
| Say or type “walked 30 minutes” | Diga ou digite “30 min” |
| “2 eggs and a bowl of rice” | “2 ovos e um prato de arroz” |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 prato de feijoada e 2 ovos |
| chicken rice and iced tea (placeholder) | pão de queijo e suco de laranja |
| “phở bò” or “2 eggs”, “phở 450 kcal” | “feijoada” ou “2 ovos”, “feijoada 450 kcal” |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | “500 ml”, “30 min” ou “feijoada 650 kcal” |
| “2 eggs, not 3” (fix for the AI) | “2 ovos, não 3” |
| “fried in butter” (note) | “frito na manteiga” |
| Beef pho, Chicken rice… (My meals name) | Feijoada, Pão de queijo… |

The FoodWords-pt-BR tests hold the food phrases above ("2 ovos e um prato de
arroz", "1 prato de feijoada e 2 ovos", "2 ovos", "feijoada", "feijoada 450
kcal", "feijoada 650 kcal", "pão de queijo e suco de laranja"), and the food
names hold their words (Ovo, Arroz, Feijoada, Banana, Leite, Pão de queijo,
Suco de laranja, Café). "prato" sits in both the bowl and the plate unit
families, so "um prato de arroz" fits rice, whose size is a bowl. Food names
use Brazilian words: suco (not sumo), café da manhã, sorvete (not gelado),
geladeira, abacaxi (not ananás), mandioca / aipim, batata-doce, feijão,
requeijão.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat: "peito e costas", "peito,
costas e braços"), its parts are the bodyPart.* values above, and its nudges
are the app's four nudge keys: "Time to train! 💪" → "Hora de treinar! 💪",
"Drink some water 💧" → "Beba água 💧", "Log your meal 🍽️" → "Registre sua
refeição 🍽️", "You've got this 🔥" → "Você consegue 🔥". The start sentences
put {parts} after a colon: "Training {parts} now." → "Treinando agora:
{parts}." The cheer: "Cheering you on {emoji}" → "Torcendo por você {emoji}".

## Same English, different meaning

| English | Where | pt-BR |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Costas |
| Back | back button | Voltar |
| BACK / FRONT | body-map views | COSTAS / FRENTE |
| Back | split day of Front / Back | Posterior |
| Set | one set (noun, button "Set") | Série |
| set | a verb ("Set your training days") | definir, escolher |
| Done | habit grid: a day done | Feito |
| Done | button closing a sheet | OK |
| Close | button | Fechar |
| Close | eating check-in: nearly reached | Perto |
| Log | button | Registrar |
| log | noun | registro |
| Light | model colour | Claro |
| light | weight | leve |
| Free | price, plan | Grátis |
| free weights | equipment | pesos livres |
| Rest | day without training; timer | Descanso |
| Ready / Recovering | recovery status | Disponível / Em recuperação (never "Pronto": it agrees) |
| Lower / Push / Pull | split days | Inferiores / Empurrar / Puxar |
| lower / push / pull | verbs in cues | desça, abaixe / empurre / puxe |
| plan | calorie plan; subscription | plano; plano (assinatura where it must be clear) |
| check in | Balance action | Avaliar |
| check-in | Goal page, weekly | revisão |
| nudge | friends | cutucada |
| nudge | reminder notification | lembrete |
| Stance | the picker | Posição |
| Start %@ | Today's session button ("Start Push day") | Começar: %@ |
| Goal | the member's aim | Objetivo |
| goal | a number to reach | meta |

## Lessons from the Spanish round (2026-12-16)

The Spanish reviewers fixed about 1,700 strings. Each lesson below is a pt-BR
rule.

1. **One English term, one pt-BR term, in every batch.** Spanish drifted
   between batches (workout "entrenamiento/entreno", key lifts, recovery
   states, "Setup", weight stack, the leg-press carriage, hip vs hips). Use the
   tables above; when a word is not there, search the other batches' answers
   and the site before choosing one. Ready / almost ready / recovering is
   always Disponível / Quase disponível / Em recuperação. Key lifts →
   Exercícios-chave (KEY LIFTS → EXERCÍCIOS-CHAVE, 16 characters). Setup →
   Preparação. Weight stack → pilha de pesos.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   braços estendidos. Tall → tronco ereto. Flat (back) → reta; flat wrist →
   punho reto, flat palms → palmas abertas, flat foot (planted) → pé apoiado.
   Square → alinhado. Shoulders rolling forward → ombros indo para a frente.
   "Drive" → empurrar. "Stack" (joints over each other) → alinhar ("Punhos
   alinhados").
3. **Nothing that agrees with the reader** (see the style section): Spanish
   had about 200 "erguido/sentado/quieto" strings to fix. In pt-BR the same
   traps are ereto, sentado, deitado, parado, pronto, apoiado (about the
   member), centrado, inclinado (about the member). Make the word agree with a
   body part ("Tronco inclinado", "Corpo parado") or use a verb.
4. **Cue titles name the thing**, as the site's do: "Trajetória da barra",
   "Posição do cotovelo", "Posição dos pés", "Ângulo do cotovelo", "Dobradiça
   de quadril", "Contração do core", "Profundidade do agachamento", "Pegada e
   escápulas", "Amplitude de movimento", "Balanço do corpo", "Alinhamento do
   joelho", "Travamento no topo". Never telegraphic ("Rota barra", "Pés"). At
   most 30 characters (the ERRO COMUM banner).
5. **Pills fit one line first.** Drop articles before anything else
   ("Barra sobre meio do pé", "Mãos sob ombros"), use the singular where one
   limb is meant and the plural does not fit, and never a singular adjective
   alone as the whole pill ("Ereto", "Reto" can read as the reader). Check
   `budget.one_line` in each item; two lines are allowed but write a terser
   label first. One English pill has one translation in every lift.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy" and "Recomendados para tu pecho"; write "Alex treinou hoje:
   pernas", "RECOMENDADOS: %@", "Água adicionada: %@".
7. **Plural traps.** A count that can be 1 (or 0 in pt-BR) inside a fixed
   sentence: "faltam %lld" → "%lld por fazer"; "Já são %lld fotos" → "Você já
   tem %lld fotos"; "%1$@ em umas %#@count@" puts "umas" inside the other form
   only. See "Plural forms" above.
8. **Words that read wrong in context.** "Para" alone at the start of a pill
   reads as the preposition: "stop" → "Pare". "Toque" means tap: "due" is
   "pendente", not "toca". "a plate" under the feet is the "plataforma", the
   weight plate is the "anilha". "the model lights X" → "no atleta, X se
   acende" (never "o atleta destaca X").
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "mais ou menos" / "cerca de"; "or steamed" stays;
   "Stop before…" is not "Stop if…". Read the English twice for qualifiers
   (about, slightly, only, still, each).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description, not advice; do not turn it into "Não deixe…".
11. **Apple's words for Apple things** (Tela Bloqueada, Ajustes, Saúde,
    Conta Apple), and "Apple Watch" in full where the English says Watch.
12. **Regional words**: Brazil only (see the style section). Spanish words
    that look Portuguese are wrong: "toalha" yes, "toalla" no; "pegada" not
    "agarre"; "halter" not "mancuerna"; "polia" not "polea"; "anilha" not
    "disco"; "panturrilha" not "pantorrilla"; "você" not "tú". No ¿ ¡ ñ (an
    error in the checker).
13. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`; the checker skips links). The
    icon licence is written "CC-BY 4.0", as in Spanish: with a space the
    checker reads "BY" as English.

## Twelve example pairs

| English | pt-BR |
|---|---|
| Keep wrists stacked (pill) | Punhos alinhados |
| Knees soft (pill) | Sem travar |
| Lie on the flat bench with your eyes under the bar. | Deite no banco reto com os olhos embaixo da barra. |
| Standing square with locked knees, so the body sways with every press. | Ficar de frente com os joelhos travados, de modo que o corpo balança a cada empurrão. |
| COMMON MISTAKE | ERRO COMUM |
| Recovering: %@ | Em recuperação: %@ |
| Delete %@? | Apagar %@? |
| You're all set! | Tudo pronto! |
| New PR! %@ %@ 🏆 | Novo RP! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Use duas anilhas finas, de 2,5–5 kg, uma sob cada calcanhar. Uma tábua fina também serve. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | GRÁTIS · %1$#@lessons@ · %2$d MIN, forms %1$d LIÇÃO / %1$d LIÇÕES |
| Add a bar: Romanian Deadlift | Adicione uma barra: Romanian Deadlift |

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | Portuguese | Why |
|---|---|---|
| Foot Drive | Apoio dos pés | "Força dos pés" reads as foot strength |
| %@ left | Faltam %@ | one form for calories, litres and kilos; with 1,5 L a strict reader wants "Falta" |
