# Korean (ko) style and glossary (2026-12-17)

Rules every Korean string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`ko.lproj/Content.strings`),
the Foundations course (`ko.lproj/Foundations.strings`; Korean needs no
`.stringsdict`), the widgets, InfoPlist, the friends' push texts, and the
food names and words. English is the source. The words below reuse the
Korean site (musq.app/ko) wherever it already chose one, so the app and the
site say the same thing.

The 183 muscle and equipment names of the data, in their three casings, are in
`ko_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang ko OUT.json BATCH.json`.

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased, transliterated or
   changed. **Never glue a Korean particle onto one**: its last sound is an
   English word's, and "Barbell Bench Press를" or "Squat은" reads badly. Let
   the name stand alone:
   - before a noun: "Barbell Bench Press 세트", "Back Squat 자세", "Romanian
     Deadlift 동작에서", "Pull-Up 3세트";
   - as a label: "추가할 운동: Romanian Deadlift", "Barbell Bench Press: 3세트";
   - in quotes or a title line: "Barbell Bench Press 하는 법" (as the site:
     the name, then the Korean).
   The checker makes a glued name an error. A lower-case movement word in
   running English is not a name and is translated ("keep the squat upright"
   → "스쿼트할 때 상체를 곧게 세우세요").
2. **Muscles**: anatomical names in coaching text ("대둔근", "광배근",
   "척추기립근"); the short labels below for muscle groups and parts (chips,
   map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar (no particle on them):
   "회복 중: 가슴, 등", "오늘: 가슴, 복근·코어. 시작해요!", "Alex도 오늘
   운동해요: 하체". Not "가슴이 회복 중이에요", not "Alex가 오늘 하체를
   운동했어요".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ, Premium, Pro, in Latin letters. They may take a
   particle, chosen by how Koreans read them (below).
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set. Korean word order often differs from English, so
   **number them** when their order changes (`%2$lld세트 중 %1$lld세트`).
   `%%` only where the English has it. Keep U+00A0 (no-break space) between a
   number and its unit, `**bold**` pairs, line breaks, `{parts}`-style
   placeholders, and `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it). Both count
   Latin characters; the checker counts **a Hangul syllable as 1.7** of them
   (10.4 pt against about 6.2 pt at 12 pt semibold), so a `max` of 12 holds
   about 7 syllables. Pills also give `budget.hangul_one_line` and
   `budget.hangul_shrunk`: the syllables that fit one line.

## Korean style

- **Politeness: 해요체**, warm and plain, as the site writes ("확인하세요",
  "만들었어요", "무료예요"). Never 반말 (except in the food phrases a member
  types: "안 먹었어"), never stiff 합니다체 in the UI.
- **No "you"**: leave the subject out, as Korean does ("식사를 기록하세요",
  not "당신의 식사를 기록하세요"). Never **당신** (the checker warns), never
  "너", never "회원님" in running copy. "Your X" is "내 X" on labels ("내
  장비", "내 식사", "내 목표") and nothing in sentences ("목표에 가까워지고
  있어요").
- **Coaching voice: "~하세요"**, short and direct, as a coach says it and as
  the site's setup steps do: "바를 잡으세요", "가슴을 펴세요", "천천히
  내리세요", "코어에 힘을 주세요", "팔꿈치를 몸 쪽으로 붙이세요". Not
  "~해야 합니다", not "~해 주세요" (that asks a favour), not "~할 것".
- **Pills and short labels: noun endings**, no verb ending: "등 곧게",
  "팔꿈치 고정", "가슴 펴기", "무릎 바깥쪽", "천천히 내리기", "발 중앙에
  체중". Keep one shape inside a lift's pills where you can.
- **Buttons: nouns** (Apple's Korean style): 저장, 완료, 편집, 추가, 삭제,
  취소, 공유, 시작, 다음, 계속. "Get Pro" → "Pro 시작하기", "Log meal" →
  "식사 기록".
- **Mistakes** are described as the site's "흔한 실수" does: a noun phrase
  ending in "~는 것" or a noun ("허리가 둥글게 말리는 것.", "무릎이 안쪽으로
  모이는 것.", "반동으로 들어 올리기"). They describe what the model shows;
  they are never advice ("~하지 마세요" is wrong there). Keep one form inside
  a lift's cues.
- **Mistake badges** (UPPER CASE English with -ING: "PULLING BEHIND THE
  NECK"): a short noun phrase ending in a noun or the ~ㅁ form: "목 뒤로
  당김", "상체 뒤로 젖힘", "무릎 안으로 모임". No case in Korean.
- **띄어쓰기** (word spacing) as the 표준국어대사전 has it: particles and
  endings glued on ("가슴을", "운동해요"); dependent nouns spaced ("할 수
  있어요", "운동할 때", "3일 동안", "할 것"); "안 먹었어", "못 해요"; a
  numeral with a counter is written together ("3세트", "10회", "5일",
  "2잔", "30분"). Compounds as one word where the dictionary has them
  (가동범위, 견갑골, 고관절, 체지방, 휴식일).
- **No translationese (번역투)**:
  - no "~하는 것을" where a verb does ("스쿼트하는 것을 시작하세요" →
    "스쿼트를 시작하세요");
  - no chains of 의 ("당신의 운동의 목표의" → "운동 목표");
  - no needless passives ("~되어지다", "~에 의해");
  - no "그것", "그들" for "it", "they": repeat the noun or leave it out;
  - no "~를 가지다" for "have" ("근육을 가지다" → "근육이 있다");
  - no 들 on every plural ("근육들", "세트들"): Korean leaves the plural
    implicit;
  - no "~에 대해" where a particle does, no "~하는 중에 있다", no "~로
    인해" in friendly copy.
- **No letter case.** UPPER CASE English (eyebrows, badges, "COMMON
  MISTAKE") is plain Korean ("흔한 실수"); the checker never asks for case.
  Latin words that stay (MUSQ, iPhone, kg) keep their own case.
- **Quotes and symbols**: keep the English “ ” (no 「 」 or 『 』), ·, ›,
  →, …, ×, —. Ranges: "~" as the site writes them ("3~5세트", "8~12회",
  "2~3분"), or the English en dash; the checker takes either. No ¿ ¡ (an
  error), no Japanese kana, no Han characters (errors: write the Hangul
  word, 근육 not 筋肉).
- **Numbers in written copy**: as in English: decimal point (2.5 kg, BMI
  18.5~24.9, 체중 1 kg당 0.8 g), thousands comma (4,000걸음, 10,000 kcal),
  percent without a space (25%). Numbers the app formats at run time (`%@`
  filled by a formatter, `%lld`) follow the Korean locale by themselves:
  leave the placeholder as it is.
- **Counters** after a number, glued on: 세트, 회 (reps), 일, 주, 개월, 분,
  초, 시간, 잔, 개, 번 (times: "주 3번" or "주 3회"), 걸음, 명. With a
  specifier: "%lld세트", "%lld회", "%lld일 연속", "%lld분".
- **Units as in English**: kg, lb, g, cm, m, km, mi, ml, L, kcal, h, min, s,
  °, with the English U+00A0 before them. Where the English writes a word
  (minutes, hours, seconds) write the Korean word glued on: "30분", "2시간",
  "45초". Words are translated: steps → 걸음, reps → 회.
- **Placeholders that hold a device** ("this %@" = iPhone or iPad): "이
  %@에서", "%@에서". **A time**: "%@에", "%@까지", "%@ 전에". **A
  weekday** (`weekday(.wide)`, "수요일"): "%@에".
- **VoiceOver strings**: full words, no abbreviations or symbols read
  aloud ("킬로그램" is not needed: VoiceOver reads kg; but "3×10" →
  "10회 3세트").

## Particles after Latin words and placeholders

Korean particles change with the last sound of the word before them (은/는,
이/가, 을/를, 과/와, 으로/로, 이에요/예요, 이랑/랑).

- **Brand and Apple words** take the particle of their Korean reading, as
  the site does ("MUSQ는", "MUSQ가", "MUSQ로", "iPhone에서", "App Store에서"):
  | Word (reading) | 은/는 | 이/가 | 을/를 | 으로/로 | 과/와 |
  |---|---|---|---|---|---|
  | MUSQ (머스크) | 는 | 가 | 를 | 로 | 와 |
  | Pro (프로) | 는 | 가 | 를 | 로 | 와 |
  | Premium (프리미엄) | 은 | 이 | 을 | 으로 | 과 |
  | iPhone (아이폰) | 은 | 이 | 을 | 으로 | 과 |
  | iPad (아이패드) | 는 | 가 | 를 | 로 | 와 |
  | Apple Watch (애플 워치) | 는 | 가 | 를 | 로 | 와 |
  | Apple Health (애플 헬스) | 는 | 가 | 를 | 로 | 와 |
  | AI (에이아이) | 는 | 가 | 를 | 로 | 와 |
  The invariant ones (에, 에서, 의, 도, 만, 까지, 부터, 에게) never change.
- **Exercise names**: never a particle (rule 1).
- **`%@` and `%lld`**: the filled word is unknown, so a particle that
  changes (은/는, 이/가, 을/를, 과/와, 으로/로, 이에요/예요) cannot follow
  it. The checker warns on "%@를", "%@은"... Instead:
  - put a noun after it: "%@ 운동을", "%@ 식사를", "%@ 세트";
  - make it a label: "삭제할까요? %@" or "%@ 삭제" (a title), "다음: %@";
  - use an invariant particle: "%@에서", "%@까지", "%@도";
  - after a number with a counter the particle follows the counter, which is
    known: "%lld회를", "%lld세트가", "%lld걸음을" (fine).
  "을(를)" is Apple's fallback; use it only when nothing above fits.

## Plural forms (one form)

Korean has **one plural form, "other"**. Write only "other" in every String
Catalog plural, widget plural, Foundations count key and food size word; a
"one" (or any other form) is an error in the checker. The one wording reads
for 0, 1 and any number:

- The number and its counter carry the count: "%lld세트", "%lld일 연속",
  "%lld걸음", "%lld개 남음". No 들.
- Where the English changes the sentence for 1 ("1 day left" / "%lld days
  left"), one Korean sentence covers both: "%lld일 남았어요".
- A count that can be 0 reads fine in Korean ("0세트", "남은 스캔 0회"); a
  label form is still clearer where the English is a full sentence about a
  total ("오늘 남은 분석: %lld회").
- Food size words follow the number with a space ("2 개", "1 공기": the app
  writes a space, a known limit); write the counter alone.

## iOS and Apple names

Apple's own Korean names, as iOS shows them.

| English | ko |
|---|---|
| Settings (iOS) | 설정 ("iOS 설정" where it could be read as MUSQ's) |
| Settings › MUSQ | 설정 › MUSQ |
| the Health app | 건강 앱 |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| Apple Watch, Watch | Apple Watch |
| iPhone, iPad, App Store, Siri | kept |
| Apple Account | Apple 계정 |
| Sign in with Apple | Apple로 로그인 |
| Restore Purchases | 구입 항목 복원 |
| Photos (app), Camera | 사진, 카메라 |
| Active energy | 활동 에너지 |
| Lock Screen; Home Screen | 잠금 화면; 홈 화면 |
| Live Activities | 실시간 현황 |
| Dictation | 받아쓰기 |
| Delete (button) | 삭제 ("%@ 삭제?" or "삭제할까요?" as a title) |
| Done (button closing a sheet) | 완료 |
| Cancel; Edit; Save; Share | 취소; 편집; 저장; 공유 |
| Sleep stages Awake / REM / Core / Deep | 각성 / REM 수면 / 코어 수면 / 깊은 수면 (Apple's Korean wording, support.apple.com/ko-kr/108906; "REM" stays in Latin letters, never 렘) |
| double-tap (VoiceOver) | 이중 탭 |

## Tabs, features and brands

| English | ko |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs) | 오늘 · 운동 · 종목 · 통계 · 프로필 |
| Friends | 친구 |
| Scan (tab button: scan a meal) | 스캔 |
| Log (tab button: log food by words) | 기록 |
| MUSQ, Premium, Pro, MUSQ Pro | kept (particles: above) |
| Get Pro / Get Premium | Pro 시작하기 / Premium 시작하기 |
| Free (the free plan) | 무료 |
| free trial | 무료 체험 |
| subscription; subscribe; yearly / monthly | 구독; 구독하기; 연간 / 월간 |
| %@/year, %@/month | %@/년, %@/월 |
| AI, AI coach | AI, AI 코치 |
| Ask MUSQ (the chat) | MUSQ에게 묻기 |
| meal scan; scan a meal; a scan (one use) | 식사 스캔; 식사를 스캔하다; 스캔 1회 |
| Read this meal (button); read (the AI reads the photo) | 이 식사 분석; 분석하다 |
| Quick log | 빠른 기록 |
| My meals | 내 식사 |
| Goal (what the member aims for; the Goal page) | 목표; 목표 페이지 |
| goal photo | 목표 사진 |
| goal, target (a number: steps, protein, weekly sets) | 목표 ("걸음 목표", "단백질 목표") |
| Aim for %lld g | 목표: %lld g |
| Balance (Eat · Sleep · Train) | 밸런스 (식사 · 수면 · 운동) |
| Strong · On track · Building · Getting going (Balance words) | 아주 좋음 · 순조로움 · 향상 중 · 시작 단계 |
| Check in (Balance); a check-in | 체크인; 체크인 |
| Sunday check-in (Goal) | 일요일 체크인 |
| Your journey | 나의 여정 |
| Foundations (the x-ray course); lesson | 기초 과정 ("기초" where short); 레슨 |
| x-ray, in x-ray | 엑스레이 ("엑스레이 셋업 데모", as the site) |
| cue (tip on the model); FORM CUES | 큐 ("자세 큐", as the site); 자세 큐 |
| pill (label on the model) | 라벨 |
| common mistake; COMMON MISTAKE | 흔한 실수 (as the site) |
| Do this instead; Why it matters | 이렇게 하세요; 왜 중요한가요 (as the site) |
| ghost (the mistake drawn on the model) | 고스트 (as the site) |
| the model, the 3D model (the figure) | 리프터 (as the site: "리프터를 돌리고"); "3D 모델" only for the file |
| Setup (tab, drawer) | 셋업 (as the site) |
| cheer (friends: button, verb); a cheer; Cheers (setting) | 응원하기; 응원; 응원 |
| nudge (friends) | 콕 찌르기 |
| nudge (a reminder notification) | 알림 |
| friend code | 친구 코드 |
| feed | 피드 |
| streak | 연속 기록 ("%lld일 연속") |
| due | 예정 ("오늘 예정") |
| so far | 지금까지 |
| typed in by hand | 직접 입력 |
| within 24 hours | 24시간 이내 |
| your OK; the doctor's OK | 동의; 의료진의 허락 |
| score (a pillar's or Balance's 0–100 number) | 점수 ("식사 점수 %lld", "점수 없음"); "not a medical score" → "의료용 점수가 아니에요" |
| … is paused for now. Try again later. | … 지금은 일시 중지됐어요. 나중에 다시 시도하세요. |
| Sign in to … (generic) | 로그인하고 … ("로그인하고 친구 기능을 사용하세요") |
| worked out on the device and never saved | 기기에서 계산되며 저장되지 않아요 |
| %@ + %lld more | %@ 외 %lld개 |
| About right (eating against the plan) | 계획대로 |
| Renews at %@ a year / a month | 매년 / 매월 %@에 갱신 (no 으로/로 after the price) |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | 엑스레이 리프터; 3D 모델을 불러오지 못했어요 |
| double-tap to reset (the view) | 이중 탭하여 초기화 |
| Teal (colour option) | 청록 |
| a Foundations line whose English is a pill's | the pill's words |
| muscle group; group (Train cards, presets, recovery colours) | 근육 부위; 부위 ("부위마다 프리셋 2와 3", "운동한 부위: %@"; as the site, never 근육 그룹) |
| key tips (what is free) | 핵심 팁 |
| Recomp | 체성분 개선 ("체성분 개선: %@") |
| Finish your plan | 계획을 마무리하다 ("계획 마무리하기") |
| daily activity (onboarding, the calorie plan) | 하루 활동량 |
| last night (sleep) | 어젯밤 |
| wind-down (reminder, notification) | 취침 준비 ("취침 준비 알림", "취침 준비할 시간이에요") |
| Drag to turn · pinch to zoom (VoiceOver) | 드래그하여 회전 · 핀치하여 확대 |

## Training terms

| English | ko |
|---|---|
| set, sets | 세트 ("3세트", "3 × 10" stays) |
| rep, reps | 회 after a number ("10회"); 반복 as a noun ("반복 횟수"); never "렙" |
| warm-up; warm-up set | 워밍업; 워밍업 세트 |
| rest; rest day; rest timer | 휴식; 휴식일; 휴식 타이머 |
| workout; training | 운동 ("오늘 운동", "운동 기록") |
| session | 세션 |
| split (training split) | 분할 ("분할 루틴") |
| preset; Preset 2 | 프리셋; 프리셋 2 |
| plan (training plan; calorie plan) | 플랜 ("주간 플랜", as the site); 계획 (calories: "칼로리 계획") |
| on course | 순조로움 |
| personal record; PR (tag) | 개인 최고 기록; PR ("새 PR!") |
| volume (weight × reps) | 볼륨 |
| tempo; pace | 템포 ("템포 3-1-1", as the site's cue title); 속도 ("일정한 속도로") |
| effective sets | 유효 세트 |
| deload | 디로드 주간 |
| 1RM, RIR, RPE | kept |
| form, technique | 자세 (as the site: "올바른 자세"), 기술 |
| range of motion, full range | 가동범위 (as the site), 전체 가동범위 |
| lockout, lock out | 락아웃; 끝까지 펴다 ("팔꿈치를 끝까지 펴세요") |
| eccentric / concentric | 내리는 구간 / 올리는 구간 (이완 / 수축 where the English is technical) |
| pause | 정지 ("1초 정지") |
| momentum, swing | 반동 ("반동 없이", "몸의 반동") |
| brace (the core) | 코어에 힘을 주다; title "코어 브레이싱" (as the site) |
| squeeze (glutes) | 둔근을 조이다, 엉덩이에 힘을 주다 |
| neutral spine / grip | 척추 중립 / 뉴트럴 그립 |
| hip hinge; hinge at the hips | 힙 힌지 (as the site); "엉덩이를 뒤로 빼며 상체를 숙이세요" |
| hips | 엉덩이 (the movement: "엉덩이를 뒤로 빼세요"); 골반 (level, square: "골반 수평"); 고관절 (the joint) |
| shoulder blades, scapula | 견갑골 (as the site) |
| retract / depress / protract / elevate (scapula) | 견갑골을 모으다 / 내리다 / 벌리다 / 올리다 |
| pinch (the shoulder blades) | 모으다; impingement → 충돌 (어깨 충돌) |
| torso, trunk | 몸통, 상체 |
| lower back; upper back; mid-back | 허리; 등 상부; 등 중부 |
| chest up, proud chest | 가슴 펴기, 가슴을 펴세요 |
| flat back | 등을 곧게 (pill "등 곧게"; never "평평한 등") |
| square (hips, shoulders, chest) | 정면을 향하게, 수평으로 ("골반 수평", "어깨 정면") |
| knees caving in | 무릎이 안쪽으로 모임 |
| knees out | 무릎 바깥쪽으로 |
| heel, toes, mid-foot, balls of the feet | 발뒤꿈치, 발끝, 발 중앙, 앞꿈치 |
| overhand / underhand / neutral / mixed / hook grip | 오버핸드 / 언더핸드 / 뉴트럴 / 얼터네이트 / 훅 그립 |
| grip (the hold) | 그립 (as the site: "그립 & 견갑골"); grip strength → 악력 |
| unrack / rerack | 바를 랙에서 빼다 / 랙에 다시 걸다 |
| stabilizers | 안정근 |
| primary / secondary (muscle) | 주동근 / 보조근 (as the site) |
| HIGH / MODERATE / LOW ACTIVATION | 자극 높음 / 자극 보통 / 자극 낮음 |
| Muscles Worked | 자극 근육 (as the site) |
| variation; stance (the picker) | 변형; 스탠스 |
| working arm / leg / elbow / shoulder / foot / knee | 운동하는 팔 / 다리 / 팔꿈치 / 어깨 / 발 / 무릎 |
| lean back (pill: No leaning back, slight lean back) | 뒤로 젖히다 ("상체 젖히지 않기", "살짝 뒤로 기울이기") |
| spine long | 척추를 길게 |
| X Path (cue title) | X 궤적 ("바 궤적", "팔꿈치 궤적", as the site) |
| mistake badges (UPPER CASE, English -ING) | noun phrase: "목 뒤로 당김", "상체 뒤로 젖힘" |
| PUSHING / PRESSING badges | 밀어냄 / 밀어 올림 ("킥스탠드 발로 밀어냄", "너무 일찍 밀어 올림"; never ~밀기 on a badge) |
| at the bottom; out of the bottom | 맨 아래 ("맨 아래에서", "맨 아래 구간"); "the lowest point of your rep" → 가장 낮은 지점 |
| arch the (lower) back (a mistake) | 허리를 젖히다 / 허리가 젖혀지다 (badge "허리 젖혀짐"); with lean back: "상체를 뒤로 기울이며 허리를 젖히는 것"; never 아치를 그리다, 휘다, 꺾다. A held arch (bench set-up, hinge) stays 아치 |
| under control; Control (cue title) | 통제하며; "동작 통제", "몸통 통제"; reset between reps → "(등) 자세를 다시 잡으세요" |
| hips sag / sink / drop / up (planks, bridges); hips still | 엉덩이 ("엉덩이가 처지는 것", "엉덩이를 들어 올리세요", "엉덩이 고정"); one side of the pelvis dropping or rolling → 골반 |
| front heel / back heel | 앞발 뒤꿈치 / 뒷발 뒤꿈치; heel alone → 발뒤꿈치 (bare 뒤꿈치 only where a pill has no room) |
| palms (facing) in | 손바닥이 서로 마주 보게 (two hands facing each other); 손바닥이 몸 쪽을 향하게 (one hand, arms at the sides) |
| forearms (planks, rollouts) | 전완 ("전완 플랭크"; never 팔뚝) |
| stretch, stretched position (cue titles, pills) | 스트레치 ("맨 아래에서 스트레치", "스트레치 자세"); 스트레칭 is the routine |
| rack position; front rack; front (squat, raise) | 랙 자세; 프론트 랙; 프론트 (as the site) |
| Knee Alignment (cue title) | 무릎 정렬 |
| Short, even steps | 짧고 일정한 걸음 |
| elbows pinned to your sides (pill) | 팔꿈치 옆구리 고정 |
| to straight arms (pill) | 팔 펴질 때까지 (밀기 / 내리기) |
| feet flat (planted) | 발바닥 전체로 디디다 (never 평평하게) |
| the stacks (two weight stacks) | 두 웨이트 스택 (never bare 스택) |

Movement words (when they are not an exercise's name), as Korean gyms say
them: squat → 스쿼트, deadlift → 데드리프트, Romanian deadlift → 루마니안
데드리프트, lunge → 런지, walking lunge → 워킹 런지, plank → 플랭크, push-up
→ 푸시업, pull-up → 풀업 (턱걸이), chin-up → 친업, dip → 딥스, row → 로우,
bench press → 벤치 프레스, overhead press → 오버헤드 프레스, press
(generic) → 프레스, 밀기, curl → 컬, leg curl → 레그 컬, leg extension →
레그 익스텐션, fly → 플라이, raise → 레이즈 (lateral raise → 사이드
레터럴 레이즈), pulldown → 풀다운, pushdown → 푸시다운, skull crusher →
스컬 크러셔, shrug → 슈러그, carry → 캐리 (farmer's carry → 파머스
캐리), extension → 익스텐션, kickback → 킥백, hip thrust → 힙 스러스트,
bridge → 브리지, step-up → 스텝업, crunch → 크런치, face pull → 페이스 풀,
good morning → 굿모닝. Push → 밀기; pull → 당기기.

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "부드러운 무릎", "말랑한 팔꿈치", "느슨한
무릎".

| English | ko |
|---|---|
| soft knees, knees unlocked (sentence) | 무릎을 살짝 굽히세요, 무릎을 잠그지 마세요 |
| Knees soft (pill) | 무릎 살짝 굽힘 |
| Soft knees, fixed | 무릎 살짝 굽혀 고정 |
| soft elbows (sentence) | 팔꿈치를 살짝 굽힌 채로 |
| Soft, fixed elbow(s) (pill) | 팔꿈치 살짝 굽혀 고정 |
| Arms long, elbows soft | 팔 길게, 팔꿈치 살짝 굽힘 |
| the elbows soften / knees soften into a bend | 팔꿈치가 살짝 굽혀지고 / 무릎이 굽혀지며 |
| arms long, legs long | 팔을 길게 뻗고, 다리를 길게 뻗고 (never "긴 팔") |
| tall (stand tall, sit tall, stay tall) | 상체를 곧게 세우고 ("곧게 앉으세요"; pill "상체 곧게") |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | ko | English | ko |
|---|---|---|---|
| Chest | 가슴 | Abs & Core | 복근·코어 |
| Back | 등 | Glutes | 둔근 |
| Shoulders | 어깨 | Quads | 대퇴사두 |
| Biceps | 이두 | Hamstrings | 햄스트링 |
| Triceps | 삼두 | Calves | 종아리 |
| Forearms | 전완 | Adductors | 내전근 |

"Abs" next to one other group (muscleGroup.abs.pair) → "복근". In a
sentence: 엉덩이 or 둔근, 허벅지 앞쪽 (대퇴사두근), 허벅지 뒤쪽 (햄스트링).

**Library filter** (the site's categories): All → 전체; Chest → 가슴; Back →
등; Shoulders → 어깨; Arms → 팔; Legs → 하체; Core → 복근.

**Muscle parts** (labels): Front delts → 전면 삼각근; Side delts → 측면
삼각근; Rear delts → 후면 삼각근; Lats → 광배근; Upper back → 등 상부; Lower
back → 허리; Traps → 승모근; Obliques → 복사근.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all: 가슴, 등, 어깨, 팔,
하체, 복근, 전신. bodyPart.label.*: the same words (Korean has no case).

**Anatomical names** (coaching text, Muscles Worked; all casings in
`ko_names.json`; the site's 자극 근육 words first):

| English | ko | English | ko |
|---|---|---|---|
| Pectoralis Major | 대흉근 | Upper / Middle / Lower Pectoralis | 상부 / 중부 / 하부 대흉근 |
| pectoralis minor | 소흉근 | Serratus Anterior | 전거근 |
| Anterior / Lateral / Posterior Deltoid | 전면 / 측면 / 후면 삼각근 | Rotator Cuff | 회전근개 |
| Supraspinatus / Infraspinatus / Subscapularis | 극상근 / 극하근 / 견갑하근 | Teres Major / Minor | 대원근 / 소원근 |
| Latissimus Dorsi | 광배근 | Rhomboids | 능형근 |
| Trapezius; Upper / Middle / Lower Trapezius | 승모근; 상부 / 중부 / 하부 승모근 | Levator Scapulae | 견갑거근 |
| Erector Spinae | 척추기립근 | quadratus lumborum | 요방형근 |
| Biceps Brachii | 상완이두근 | Triceps Brachii; long head | 상완삼두근; 삼두근 장두 |
| Brachialis | 상완근 | Brachioradialis | 상완요골근 |
| Forearm / Wrist / Finger Flexors | 전완 / 손목 / 손가락 굴근 | Wrist Extensors; Extensor Digitorum | 손목 신근; 총지신근 |
| Flexor Digitorum Superficialis / Profundus | 천지굴근 / 심지굴근 | Flexor Pollicis Longus | 장무지굴근 |
| flexor / extensor carpi radialis | 요측수근굴근 / 요측수근신근 | pronator teres; supinator | 원회내근; 회외근 |
| Rectus Abdominis | 복직근 | Transverse Abdominis | 복횡근 |
| Obliques | 복사근 | Hip Flexors | 고관절 굴곡근 |
| Gluteus Maximus / Medius / Minimus | 대둔근 / 중둔근 / 소둔근 | deep hip rotators | 고관절 심부 회전근 |
| Quadriceps; rectus femoris | 대퇴사두근; 대퇴직근 | Hamstrings | 햄스트링 |
| Adductors; Adductor Magnus / Longus | 내전근; 대내전근 / 장내전근 | gracilis; pectineus | 박근; 치골근 |
| Gastrocnemius | 비복근 | Soleus | 가자미근 |
| Tibialis Anterior / Posterior | 전경골근 / 후경골근 | Fibularis Longus; peroneals | 장비골근; 비골근 |
| toe flexors / extensors | 발가락 굴근 / 신근 | neck flexors; thumb flexors | 목 굴곡근; 엄지 굴근 |

In prose, after the first anatomical mention, the gym words read better:
가슴, 광배근 (광배), 승모근, 삼각근, 이두, 삼두, 둔근 (엉덩이), 햄스트링,
대퇴사두, 종아리, 복근, 복사근, 전완. "core" is 코어 (as the site). Wrist is
손목, grip strength 악력 (as the site).

## Equipment and the library

Tags under titles and in library rows are the names of `ko_names.json` (no
case): 바벨, 덤벨, 케이블, 머신, 맨몸, 케틀벨, 벤치, 밴드, 원판, EZ바, 트랩
바, 세이프티 바, 랜드마인, 배틀 로프, 벨트, 딥 벨트, 줄넘기, 메디신 볼,
짐볼, 플라이오 박스, 로잉 머신, 썰매, 슬라이더, AB 롤러, 리스트 롤러, 수건
(the site's words).

**BODYWEIGHT is 맨몸**: pull-ups, dips and back extensions carry it and still
need a bar, a bench or a pad. "No equipment" is "장비 없음". Keep the two
apart.

In prose: 바, 덤벨, 케틀벨, 원판 (weight plate), 케이블 머신 ("하이
풀리", "로우 풀리"), 케이블 (the cable itself), 손잡이 (handle; 케틀벨
손잡이 too), 로프, 스트레이트 바, V바, 웨이트 스택 (weight stack), 머신,
스미스 머신, 플랫 / 인클라인 / 디클라인 벤치, 랙, J훅, 세이프티 핀 (safety
pins; 세이프티 바 is the squat bar), 패드 (arm, chest, thigh, leg pad), 등받이
(back pad), 발판 (footplate), 캐리지 (the leg press or hack squat carriage,
never 썰매: 썰매 is the push sled), 시트 (seat), 밴드, 회전축 (machine
pivot). "bell" alone is the kettlebell (케틀벨).

| English | ko |
|---|---|
| Equipment; My equipment | 장비; 내 장비 |
| Beginner / Intermediate / Advanced | 초급 / 중급 / 고급 (as the site) |
| Stance (picker) | 스탠스 |
| Standard / Wide / Narrow / High / Low (stance options) | 기본 / 넓게 / 좁게 / 높게 / 낮게 |
| Staggered; Kneeling; Standing | 엇갈린 발; 무릎 꿇기; 서서 |
| Upright; Bent-Over; Side Lean; Forward Lean | 상체 세움; 상체 숙임; 옆으로 기울임; 앞으로 기울임 |
| High Bar / Low Bar | 하이 바 / 로우 바 |
| Rope; V-Bar | 로프; V바 |
| Do this instead | 이렇게 하세요 |
| Why it matters | 왜 중요한가요 |
| pad (arm, chest, thigh, knee, leg-curl, wall pad); pads | 패드 ("팔은 패드 위에", "패드에서 팔꿈치가 뜸"); back pad → 등받이; footrests → 발받침; Support (cue title) → 지지 |
| mat | 매트 |
| mini band | 미니 밴드 |
| legs stacked (lying on the side) | 다리를 포개고 |

Stance options are short words, not sentences about the reader. They sit in a
segmented control and must fit the item's `max` (10 Latin characters with
five options: about 5 syllables).

## Splits

| English | ko |
|---|---|
| Full Body; Full Body A / B | 전신; 전신 A / B |
| Upper / Lower; Upper, Lower A | 상체 / 하체; 상체, 하체 A |
| Push / Pull / Legs; Push, Pull, Legs A | 밀기 / 당기기 / 하체; 밀기, 당기기, 하체 A |
| Front / Back; Front, Back (split day) | 전면 / 후면 |
| Bro split | 부위별 분할 |
| Chest, Back (bro split day), Shoulders, Arms | 가슴, 등, 어깨, 팔 |
| Push day, Leg day, Upper day, Chest day | 밀기 날, 하체 날, 상체 날, 가슴 날 |
| Front day, Back day (Front / Back split) | 전면 날, 후면 날 |
| %@ day (a day the user named) | %@ 날 |
| SPLIT | 분할 |

## Health and food

| English | ko |
|---|---|
| steps | 걸음 ("%lld걸음", "10,000걸음", as the 건강 app) |
| walk; log a walk | 걷기; 걷기 기록 |
| water; glass; bottle | 물; 잔; 병 |
| sleep (noun); bedtime | 수면; 취침 시간 |
| calories, kcal | 칼로리, kcal |
| macros; protein, carbs, fat, fiber | 탄단지 (영양소 where it must be clear); 단백질, 탄수화물 ("탄수" where a label must be short), 지방, 식이섬유 |
| meal; breakfast, lunch, dinner, snack | 식사; 아침, 점심, 저녁, 간식 |
| weight; weigh-in; body fat | 체중; 체중 측정; 체지방 |
| BMI, BMR, TDEE | BMI, 기초대사량(BMR), TDEE (kept in Latin letters) |
| lose fat / build muscle / maintain; Stay fit | 체지방 감량 / 근육 증가 / 유지; 건강 유지 |
| cardio ("150–300 minutes of cardio a week") | 유산소 ("주 150~300분 유산소") |
| How did you eat today? (check-in) | 오늘 식사는 어땠나요? |
| eating against your plan | 계획 대비 식사 |
| Steps during your logged MUSQ workouts don't count | MUSQ에 기록한 운동 중의 걸음은 포함되지 않아요 |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in Korean the
water and walk logs read digits and unit symbols only (ml, L, oz, km, mi,
min, h; no "잔", "걸음" or "분"), and the food log reads the words of
FoodWords-ko. Write these exactly, with whole numbers:

| English example | ko example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | “500 ml” 또는 “1 L” |
| Say or type “2 glasses” | “500 ml”처럼 말하거나 입력하세요 |
| “30 minutes” or “4,000 steps” (walk, not understood) | “30 min” 또는 “2 km” |
| Say or type “walked 30 minutes” | “30 min”처럼 말하거나 입력하세요 |
| “2 eggs and a bowl of rice” | “계란 2개랑 밥 한 공기” |
| 1 bowl of beef pho and 2 eggs (placeholder) | 비빔밥 한 그릇이랑 계란 2개 |
| chicken rice and iced tea (placeholder) | 김치찌개랑 오렌지 주스 |
| “phở bò” or “2 eggs”, “phở 450 kcal” | “비빔밥” 또는 “계란 2개”, “비빔밥 450 kcal” |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | “500 ml”, “30 min” 또는 “비빔밥 650 kcal” |
| “2 eggs, not 3” (fix for the AI) | “계란 3개 말고 2개” |
| “fried in butter” (note) | “버터에 구움” |
| Beef pho, Chicken rice… (My meals name) | 비빔밥, 김치찌개… |

The FoodWords-ko tests hold the food phrases above ("계란 2개랑 밥 한
공기", "비빔밥 한 그릇이랑 계란 2개", "계란 2개", "비빔밥", "비빔밥 450
kcal", "비빔밥 650 kcal", "김치찌개랑 오렌지 주스"), and the food names hold
their words as a whole word (계란 or 달걀, 밥, 비빔밥, 김치찌개, 바나나, 우유,
오렌지 주스, 커피): give "밥" as an other name of the rice ("흰쌀밥" alone
does not hold it). FoodWords-ko: "headFirst" false (the food's word comes
last: "삶은 계란"), "segment" false, "speechLocales" ["ko-KR"], the particles
glued onto foods and counts in "particles" (을, 를, 이, 가, 은, 는, 도, 랑,
이랑, 하고, 와, 과...), the joining ones in "and" too, native numbers in both
forms (한/하나, 두/둘, 세/셋, 네/넷, 스무/스물) and compounds whole (열두),
and the counters by unit family (개, 공기, 그릇, 접시, 잔, 컵, 병, 캔, 조각,
인분). Food names: the Korean dish name in Hangul (비빔밥, 김치찌개, 떡볶이),
foreign dishes as Koreans write them (쌀국수, 초밥, 라멘, 파에야), correct
띄어쓰기, no romanised words.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat: "가슴 및 등", "가슴, 등
및 팔"), its parts are the bodyPart.* values above, and its nudges are the
app's four nudge keys: "Time to train! 💪" → "운동할 시간이에요! 💪", "Drink
some water 💧" → "물 한 잔 마셔요 💧", "Log your meal 🍽️" → "식사를
기록하세요 🍽️", "You've got this 🔥" → "할 수 있어요 🔥". The start
sentences put {parts} after a colon, never with a particle: "Training {parts}
now." → "지금 운동 중: {parts}." The cheer: "Cheering you on {emoji}" →
"응원하고 있어요 {emoji}".

## Same English, different meaning

| English | Where | ko |
|---|---|---|
| Back | muscle group (muscleGroup.back) | 등 |
| Back | back button | 뒤로 |
| BACK / FRONT | body-map views | 뒷면 / 앞면 |
| Back | split day of Front / Back | 후면 |
| Set | one set (noun, button "Set") | 세트 |
| set | a verb ("Set your training days") | 설정하다, 정하다 |
| Done | habit grid: a day done | 완료 |
| Done | button closing a sheet | 완료 |
| Close | button | 닫기 |
| Close | eating check-in: nearly reached | 거의 |
| Log | button | 기록 |
| log | noun | 기록 |
| Light | model colour | 밝은 회색 (or 라이트) |
| light | weight | 가벼운 |
| Free | price, plan | 무료 |
| free weights | equipment | 프리 웨이트 |
| Rest | day without training; timer | 휴식 |
| Ready / Almost ready / Partly ready / Recovering | recovery status | 회복 완료 / 거의 회복 / 일부 회복 / 회복 중 |
| Lower / Push / Pull | split days | 하체 / 밀기 / 당기기 |
| lower / push / pull | verbs in cues | 내리세요 / 미세요 / 당기세요 |
| plan | calorie plan; subscription | 계획; 플랜 (요금제 where it must be clear) |
| check in | Balance action | 체크인 |
| check-in | Goal page, weekly | 체크인 |
| nudge | friends | 콕 찌르기 |
| nudge | reminder notification | 알림 |
| Stance | the picker | 스탠스 |
| Start %@ | Today's session button ("Start Push day") | 시작: %@ |
| Goal | the member's aim | 목표 |
| goal | a number to reach | 목표 |
| Showing up | Balance part | 출석 |
| Hit it / Close / Missed | eating check-in answers; Missed also a Journey day | 달성 / 거의 / 놓침 |
| About right / A bit off / Way off | eating against the plan | 계획대로 / 조금 벗어남 / 많이 벗어남 |
| KEY LIFTS | Progress › Strength | 주요 종목 |
| Overview · Body · Strength | Progress tabs | 개요 · 신체 · 근력 |

## Lessons from the Spanish and Portuguese rounds (2026-12-16)

The Spanish reviewers fixed about 1,700 strings and the Portuguese reviewers
about 1,300. Each lesson below is a Korean rule.

1. **One English term, one Korean term, in every batch.** Both rounds drifted
   between batches (workout, key lifts, recovery states, Setup, weight stack,
   handle, mat, pad, the leg-press carriage, "Showing up"). Use the tables
   above; when a word is not there, search the other batches' answers and the
   site before choosing one. Ready / almost ready / recovering is always 회복
   완료 / 거의 회복 / 회복 중. Key lifts → 주요 종목. Setup → 셋업. Weight
   stack → 웨이트 스택. Handle → 손잡이. Mat → 매트. Back pad → 등받이, other
   pads → 패드.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   팔을 길게 뻗고. Tall → 상체를 곧게. Flat (back) → 곧게; flat wrist → 손목
   일직선, flat palms → 손바닥을 펴고, flat foot (planted) → 발바닥 전체로
   딛고. Square → 정면 / 수평. Shoulders rolling forward → 어깨가 앞으로
   말림. "Drive" → 밀다 ("발로 바닥을 미세요", "레그 드라이브" as the site's
   title). "Stack" (joints over each other) → 일직선 ("손목 일직선"). Hands
   level → 전완과 일직선; thighs level → 허벅지가 바닥과 수평.
3. **Nothing that turns a body word into the reader.** Spanish and
   Portuguese had hundreds of adjectives agreeing with the member. Korean has
   no gender, but the same trap is a pill that reads as a remark about the
   reader ("곧게!", "느리게"): name the body part ("상체 곧게", "천천히
   내리기"). A friend is named, never 그 / 그녀.
4. **Cue titles name the thing**, as the site's do: "바 궤적", "팔꿈치 위치",
   "발 위치", "팔꿈치 각도", "힙 힌지", "코어 브레이싱", "스쿼트 깊이", "그립
   & 견갑골", "가동범위", "몸의 반동", "무릎 방향", "정점 수축", "레그
   드라이브", "템포". Never telegraphic or a sentence. At most 30 Latin
   characters (the 흔한 실수 banner): about 17 syllables.
5. **Pills fit one line first.** Drop particles before anything else ("바는
   발 중앙 위" → "바 발 중앙 위"), use a noun ending, and check
   `budget.hangul_one_line` in each item; two lines are allowed but write a
   terser label first. One English pill has one translation in every lift.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy"; write "Alex가 오늘 한 운동: 하체", "추천: %@", "물 추가:
   %@", "회복 중: %@", "시작: %1$@ — %2$@".
7. **Count sentences read for every number.** Portuguese had "0 dia" and
   sentences whose verb agreed with the number. Korean has one form: write a
   sentence that reads with 0, 1 and 12 ("%lld일 연속", "남은 스캔:
   %lld회", "%lld세트 더 하면 목표 달성"). "%1$@ 약 %#@count@" puts "약"
   outside the substitution.
8. **Words that read wrong in context.** Pulse (pulse squat) is 펄스, never
   맥박. "the model lights X" → "리프터에서 X가 강조돼요". "a plate" under the
   feet is a 받침 or 원판 as the English means (a weight plate is 원판). Tap
   is 탭; "due" is 예정.
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "약" / "정도" ("어깨너비 정도로"); "or steamed"
   stays; "Stop before…" is not "Stop if…". Read the English twice for
   qualifiers (about, slightly, only, still, each, first).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("엉덩이가 먼저 올라가는 것."), not advice; do not turn it
    into "~하지 마세요".
11. **Apple's words for Apple things** (잠금 화면, 설정, 건강 앱, Apple 계정,
    Apple로 로그인), and "Apple Watch" in full where the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is 추가, so "Tap Add" → "추가를 탭하세요"; "Try again" → "다시
    시도". A label that only fits shorter keeps the meaning ("Share" → 공유).
13. **The scan and goal-photo limits** say what is used up ("오늘 스캔을 모두
    사용했어요", "올해 목표 사진을 모두 만들었어요").
14. **The AI asks and the AI improves are different**: "Ask AI to improve" →
    "개선 방법을 AI에게 묻기" (not "AI가 개선하도록").
15. **Lower-case lift words in prose** are translated ("push press" → 푸시
    프레스, a capitalised "Push Press" in the English is a name and stays).
16. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`; the checker skips links). The
    icon licence is written "CC-BY 4.0". Latin words other than exercise
    names, brands, units and the English item's own acronyms are an error:
    write them in Hangul (스쿼트, not squat).

## Twelve example pairs

| English | ko |
|---|---|
| Keep wrists stacked (pill) | 손목 일직선 |
| Knees soft (pill) | 무릎 살짝 굽힘 |
| Lie on the flat bench with your eyes under the bar. | 플랫 벤치에 누워 눈이 바 바로 아래에 오게 하세요. |
| Standing square with locked knees, so the body sways with every press. | 무릎을 잠근 채 정면으로 서서, 밀 때마다 몸이 흔들리는 것. |
| COMMON MISTAKE | 흔한 실수 |
| Recovering: %@ | 회복 중: %@ |
| Delete %@? | %@ 삭제할까요? |
| You're all set! | 준비 완료! |
| New PR! %@ %@ 🏆 | 새 PR! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | 2.5~5 kg의 얇은 원판 두 장을 양쪽 발뒤꿈치 아래에 하나씩 두세요. 얇은 판자도 괜찮아요. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | 무료 · %1$#@lessons@ · %2$d분, form other only: 레슨 %1$d개 |
| Add a bar: Romanian Deadlift | 바 추가: Romanian Deadlift |

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | Korean | Why |
|---|---|---|
| ~780 kcal (about) | 약 780 kcal | A tilde in front of a number means "up to" in Korean. Between two numbers it stays: 10~12회 |
| Knees track toes | 무릎은 발끝 방향으로 | Particles in the short labels too: a row of bare nouns does not read as a cue |
| RIGHT / WRONG (a lesson's part) | 올바른 자세 / 잘못된 자세 | 올바름 is an abstract noun |
| Ingredients (over a meal's foods) | 음식 | 재료 are raw ingredients; the list holds whole dishes |
| Lower day, Leg day … | 하체 운동 … | not 하체 날 |
| Reached (a goal) | 달성 | not 도달 |
