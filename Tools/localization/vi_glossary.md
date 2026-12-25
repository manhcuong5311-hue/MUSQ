# Vietnamese style and glossary (2026-11-02)

Rules every Vietnamese string in MUSQ follows: the coaching copy in
`Content.strings`, the UI in `Localizable.xcstrings`, and any later addition.
The owner picked: everything Vietnamese except **exercise names, which stay
English everywhere**, and muscle names in **Vietnamese anatomical** form.

The features added 2026-11-21 → 11-23 (Today, the plan onboarding, Apple
Health, Balance, quick logs, meal scan, Progress, Premium/Pro, Ask MUSQ, the
goal photo and Goal page) have their own terms in `vi_glossary_features.md`.

## Rules

1. **Exercise names stay English, character for character** — every name in
   `exercise_names.txt` (and the lift's own name wherever it appears in a
   sentence: "unlike the Romanian Deadlift, …" → "khác với Romanian Deadlift, …").
   Lift nouns Vietnamese lifters use as-is may stay English in lower case:
   squat, deadlift, lunge, plank, push-up, pull-up, chin-up, dip, hip thrust,
   crunch, burpee. Movement verbs are translated: press → đẩy, row → kéo,
   curl → cuốn, raise → nâng, fly → ép (chest) / dang tay (rear delt),
   extension → duỗi, pulldown → kéo xuống, pushdown → ấn xuống, shrug → nhún vai,
   carry → mang tạ đi.
2. **Tone**: clear, natural Vietnamese a coach would say. Instructions are
   imperatives without a pronoun ("Giữ cổ tay thẳng"); use "bạn" only where a
   sentence needs a subject. No slang, no added advice, nothing left out.
3. **Keep** numbers, °, %, ~, ×, "1RM", "RIR", "RPE", "EMG", "MVIC", "MUSQ",
   "Premium", "Preset" and author/study citations exactly. Units: cm, kg, lb
   stay; time words are translated (3 s → 3 giây, 2 min → 2 phút).
4. **Case**: a string in UPPER CASE stays upper case in Vietnamese
   ("CORRECT FORM" → "TƯ THẾ ĐÚNG"); Title Case names become sentence case
   ("Middle Pectoralis" → "Cơ ngực lớn (phần giữa)"); lower-case lists stay
   lower case.
5. **Length**: on-model labels, cue titles, badges, chips and buttons are read
   at a glance and sit in fixed spaces — keep them about as long as the English
   (labels at most ~25% longer). Prose may be as long as natural Vietnamese needs.
6. Spelling: "khuỷu tay", "xương bả vai", "cẳng tay", "cổ tay", "đầu gối" or
   "gối", "thắt lưng", "hông".
7. **Reading traps** (wording audit, 2026-12-14): "ra trước khi" and "ra sau khi"
   read as "before" and "after"; when the English means forward or back, write
   "ra phía trước khi", "ra phía sau khi". "Vai phải", "tay phải" at the head of a
   sentence read as "right shoulder", "right arm"; for "the shoulders must",
   write "hai vai phải".
8. A label names the spot its dot sits on, at most 25 characters in English and
   27 in Vietnamese. One English string has one Vietnamese string in the whole
   app, so check every lift that uses it before changing it.
9. Wedge is nêm; a block or step to stand on is bục kê; the balls of the feet
   and the forefoot are phần trước bàn chân. The English source is American
   ("center", "centimeter"); "bell" alone means a kettlebell, never a dumbbell.
10. The equipment tag `BODYWEIGHT` (under the title and in the library rows) is
    KHÔNG DÙNG TẠ, "no weights": pull-ups, dips, hangs and back extensions carry
    it and still need a bar, a bench or a pad. "Không dụng cụ" is only for
    "No equipment". Keep the two apart in every new language.

## Muscles (anatomical)

| English | Tiếng Việt |
|---|---|
| Pectoralis Major | Cơ ngực lớn |
| Upper / Middle / Lower Pectoralis | Cơ ngực lớn (phần trên / phần giữa / phần dưới) |
| Pectoralis Minor | Cơ ngực bé |
| Anterior / Lateral / Posterior Deltoid | Cơ delta trước / giữa / sau |
| Deltoids, shoulders | Cơ delta, nhóm cơ vai |
| Latissimus Dorsi, lats | Cơ lưng rộng |
| Trapezius (Upper / Middle / Lower) | Cơ thang (trên / giữa / dưới) |
| Rhomboids | Cơ trám |
| Levator Scapulae | Cơ nâng vai |
| Teres Major / Minor | Cơ tròn lớn / bé |
| Infraspinatus / Supraspinatus / Subscapularis | Cơ dưới gai / trên gai / dưới vai |
| Rotator Cuff | Nhóm cơ chóp xoay |
| Serratus Anterior | Cơ răng cưa trước |
| Erector Spinae | Cơ dựng sống |
| Quadratus Lumborum | Cơ vuông thắt lưng |
| Rectus Abdominis | Cơ thẳng bụng |
| Obliques | Cơ chéo bụng |
| Transverse Abdominis | Cơ ngang bụng |
| core | cơ lõi |
| Biceps Brachii, biceps | Cơ nhị đầu cánh tay |
| Brachialis | Cơ cánh tay |
| Brachioradialis | Cơ cánh tay quay |
| Triceps Brachii, triceps (long head) | Cơ tam đầu cánh tay (đầu dài) |
| Forearms; forearm / wrist flexors / extensors | Nhóm cơ cẳng tay; nhóm cơ gấp / duỗi cẳng tay, cổ tay |
| Finger / thumb flexors | Nhóm cơ gấp ngón tay / ngón cái |
| Gluteus Maximus / Medius / Minimus | Cơ mông lớn / nhỡ / bé |
| glutes | nhóm cơ mông |
| Quadriceps, quads | Cơ tứ đầu đùi |
| Rectus Femoris | Cơ thẳng đùi |
| Hamstrings | Nhóm cơ đùi sau |
| Adductors; Adductor Magnus / Longus | Nhóm cơ khép đùi; cơ khép lớn / dài |
| Hip Flexors | Nhóm cơ gấp hông |
| Gastrocnemius / Soleus / calves | Cơ bụng chân / cơ dép / cơ bắp chân |
| Tibialis Anterior / Posterior | Cơ chày trước / sau |
| Fibularis, peroneals | Cơ mác, nhóm cơ mác |
| posterior chain | chuỗi cơ sau |

**Muscle-group and muscle-part labels (owner, 2026-11-30): short forms.**
The labels the app shows for a group or part on its own (the library's
group cards, Train lists, Progress, recovery, stretch targets) use these
short words, not the anatomical names above: Chest = "Ngực", Shoulders =
"Vai", Forearms = "Cẳng tay", Hamstrings = "Gân kheo", Calves = "Bắp chân",
Lats = "Cơ xô", Upper back = "Lưng trên", Lower back = "Lưng dưới", Rear
delts = "Vai sau". Keep them when the catalog is rewritten; the anatomical
names stay for coaching text and the muscle-detail copy.

In running prose the short forms read better after the first mention:
"cơ ngực", "cơ delta", "cơ thang", "cơ mông", "cơ đùi sau", "cơ tam đầu".

## Equipment

tạ đòn (barbell), tạ đơn (dumbbell), thanh EZ, thanh lục giác (trap bar),
thanh safety (safety bar), tạ ấm (kettlebell), bánh tạ (plate), máy cáp (cable),
tay cầm (handle), ròng rọc (pulley), cột tạ (weight stack), máy (machine),
máy Smith, ghế tập (bench), ghế dốc lên / dốc xuống (incline / decline bench),
khung tạ / giá (rack), móc giá (J-hooks), thanh an toàn (safety pins),
đệm (pad), bàn đạp (platform / footplate), dây kháng lực (band),
đai (belt), đai treo tạ (dip belt), dây nhảy, dây thừng (battle rope),
bóng tạ (medicine ball), bóng tập (Swiss ball), hộp nhảy (plyo box),
máy chèo (rower), xe đẩy tạ (sled), đĩa trượt (sliders), con lăn bụng
(ab wheel), con lăn cổ tay (wrist roller), khăn (towel), landmine.

Machines in the equipment picker: "Máy" + what it does when the movement has
a Vietnamese word (máy đẩy ngực, máy kéo xô, máy kéo lưng, máy đạp đùi, máy đá
đùi, máy móc đùi nằm / ngồi / đứng, máy bắp chân đứng / ngồi, máy đá mông, máy
gập bụng), else "Máy" + the English name (máy hack squat, máy pullover, máy
high row, máy T-bar row, máy belt squat, máy hip thrust, máy reverse hyper).
"Row" is kéo, never chèo: máy chèo is the cardio rower only.

## Training terms

| English | Tiếng Việt |
|---|---|
| set / rep | hiệp / lần ("3 × 10" stays; "10 reps" → "10 lần") |
| form, technique | tư thế, kỹ thuật |
| range of motion, full range | biên độ chuyển động, hết biên độ |
| lockout, lock out | duỗi thẳng ở đỉnh, duỗi thẳng |
| base move (Foundations) | "Nền tảng · Squat" before a lesson's name (the long form was cut on the iPad), chuyển động nền tảng in a sentence |
| eccentric / concentric (phase) | pha hạ / pha nâng (or pha đẩy, pha kéo) |
| tempo, pause | nhịp độ, dừng |
| momentum, swing, cheat | đà, lấy đà |
| brace (the core) | gồng chặt (cơ lõi) |
| neutral (spine, wrist, grip) | trung lập |
| hinge (at the hips) | gập hông |
| shoulder blade, scapula | xương bả vai |
| retract / depress / protract / elevate (scapula) | khép / hạ / đẩy ra trước / nâng (xương bả vai) |
| torso, trunk | thân người, thân |
| spine; lumbar; thoracic | cột sống; thắt lưng; cột sống ngực |
| pelvis, hips | khung chậu, hông |
| knee caving in (valgus) | gối đổ vào trong |
| heel, toes, mid-foot | gót chân, mũi chân, giữa bàn chân |
| overhand / underhand / neutral / mixed / hook grip | cầm sấp / cầm ngửa / cầm trung lập / cầm so le / hook grip |
| pronate / supinate | xoay sấp / xoay ngửa |
| flare (elbows) | mở rộng (khuỷu tay) |
| unrack / rerack | nhấc thanh khỏi giá / đặt thanh lại giá |
| warm-up | khởi động |
| recovery, recovered | phục hồi, đã phục hồi |
| common mistake | lỗi thường gặp |
| stabilisers | cơ ổn định |
| primary / secondary (muscle) | chính / phụ |

## Pill widths (2026-12-15)

The labels on the model keep their English place in every language, and a
Vietnamese pill is always one line at its own width: never shrunk, never
wrapped. A longer label moves toward the lifter or the next pill. Keep a new
or changed label within its `one_line_pt` (about `latin_chars` characters)
from `python3 Tools/localization/pills.py budget --lang vi --out budget.json`,
and run `pills.py check --lang vi --pills today` before and after the change:
it must list nothing new. See `PILLS.md`.
