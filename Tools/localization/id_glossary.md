# Indonesian (id) style and glossary (2026-12-20)

Rules every Indonesian string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`id.lproj/Content.strings`),
the Foundations course (`id.lproj/Foundations.strings`, other-only
`.stringsdict`), the widgets, InfoPlist, the friends' push texts, and the food
names and words. English is the source. There is no Indonesian site yet: the
words below are this glossary's own, checked against Apple's Indonesian
support pages and Indonesian apps and fitness writing (sources at the end),
and the other rounds' lessons are written in as Indonesian rules.

The language is standard Bahasa Indonesia (KBBI spelling, EYD punctuation),
never Malaysian Malay. The 183 muscle and equipment names of the data, in
their three casings, are in `id_names.json` (merged as they are; not
batched). The batches and the check are described in the round's README; the
check is `python3 Tools/localization/check_lang.py --lang id OUT.json BATCH.json`.

Allowed loanwords: gym, set, rep, split, core, timer, tempo, superset, deload, kettlebell, landmine, battle rope, medicine ball, trap bar, sled, slider, smith machine, squat, deadlift, lunge, plank, push-up, pull-up, chin-up, sit-up, step-up, dips, row, bench press, overhead press, press, curl, leg curl, leg extension, leg press, fly, lateral raise, calf raise, pulldown, pushdown, skull crusher, shrug, hip thrust, bridge, crunch, face pull, good morning, kickback, swing, burpee

The same list, as the checker reads it (`check_lang.py` takes this block;
an entry of several words is allowed only whole: "good" alone is still
English; no English -s plural: "reps", "sets" are errors):

```loanwords
# Indonesian gyms count and plan in these words (Halodoc, Hellosehat, Telkomsel)
gym, set, rep, split, core, timer, tempo, superset, deload
# equipment Indonesian gyms and shops call by the English name
kettlebell, landmine, battle rope, medicine ball, trap bar, sled, slider, smith machine
# lower-case movement words in prose (capitalised names are exercise names and stay anyway)
squat, deadlift, lunge, plank, push-up, pull-up, chin-up, sit-up, step-up, dips, row
bench press, overhead press, press, curl, leg curl, leg extension, leg press, fly
lateral raise, calf raise, pulldown, pushdown, skull crusher, shrug, hip thrust, bridge
crunch, face pull, good morning, kickback, swing, burpee
```

Every other English word is translated: workout → latihan, warm-up →
pemanasan, cool-down → pendinginan, stretching → peregangan, streak →
beruntun, fitness → kebugaran, coach → pelatih, cardio → kardio, scan →
pindai, dumbbell → dumbel, barbell → barbel, bench → bangku, cable → kabel.
"protein" and "edit" are Indonesian words too (the checker knows them).

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased or changed, and nothing
   glued to them (no -nya, -mu, -lah, no reduplication). A word may stand
   before one ("Cara melakukan Barbell Bench Press", "gerakan Back Squat").
   A lower-case movement word in running English is not a name: it is
   written as the loanword list or "Movement words" below says ("keep the
   squat upright" → "jaga badan tetap tegak saat squat").
2. **Muscles**: anatomical names in coaching text ("gluteus maksimus",
   "latissimus dorsi", "rektus abdominis"); the short labels below for muscle
   groups and parts (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   colon or in a list, never worked into the grammar: no affix on them (no
   -mu, -nya, -lah, no di-/ter- verb made from them), no reduplication:
   "Sedang pulih: Dada, Punggung", "Hari ini: Dada, Perut & core. Ayo
   mulai!", "Alex juga latihan hari ini: kaki". Not "Dadamu sedang pulih",
   not "Alex melatih kakinya".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ ("MUSQ menghitung…", "pelatih MUSQ"), Premium,
   Pro ("MUSQ Pro", "Dapatkan Pro").
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set, in the same order unless they are numbered; number
   them as soon as the Indonesian order differs (it often does: the owner
   comes after the thing, "latihan Alex"). `%%` only where the English has
   it. Keep every U+00A0 the English has (between a number and its unit),
   `**bold**` pairs, line breaks, `{parts}`-style placeholders, and
   `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it). Indonesian
   runs 20–30 % longer than English and builds long affixed words
   ("dipertahankan", "mengencangkan", "keseimbangan") that iOS never
   hyphenates: a long word in a pill or a chip breaks inside itself or runs
   out. Shorten before anything else: the base word ("tahan", not
   "pertahankan"), a shorter synonym ("rapat" for "dirapatkan"), no "-lah",
   no "yang" where a label reads without it.

## Address form: "kamu", never "Anda"

- **MUSQ says "kamu" everywhere**: coaching, buttons, settings, errors,
  notifications, the paywall, the FAQ, the privacy lines. Possessive "-mu"
  glued to the noun ("targetmu", "berat badanmu", "akunmu"; a name or a
  placeholder takes a hyphen: "iPhone-mu", "%@-mu"), "kamu" as subject or
  object ("Kamu bisa…", "untuk kamu"). Never "Anda", "-Anda" or "Saudara",
  not even in legal or subscription lines: one register in the whole app.
  Never "lo", "lu", "gue", "elo" (slang).
- **Apple's own Indonesian uses "Anda"** ("Anda dapat melihat waktu dan
  persentase Anda saat Bangun…", "Masuk ke Akun Apple Anda"), and so does
  Strava's Indonesian store description and Hellosehat. Gojek ("Semua
  kebutuhanmu ada di Gojek!"), Tokopedia, Halodoc and Telkomsel's fitness
  articles write "kamu". MUSQ keeps "kamu" because the app is a coach
  talking to one member during a set, the way Indonesian consumer apps and
  gym coaches talk; the other rounds chose the close register too (tú, você,
  tu, du). Apple's names keep Apple's words ("Izinkan Notifikasi", "Masuk
  dengan Apple"); only MUSQ's own sentence around them says "kamu"
  ("Nyalakan “Izinkan Notifikasi” di Pengaturan").
- **Coaching needs no pronoun at all**: Indonesian imperatives have none
  ("Jaga punggung tetap lurus.", "Tekuk lutut sedikit."). Use "kamu" only
  where a sentence needs a subject ("Kamu sudah menyelesaikan semua set.").
- **"My X" labels** (the member's own things) use "saya", as Indonesian apps
  do ("Pesanan Saya"): "Makanan saya", "Peralatan saya". Sentence case.
- **No gender**: Indonesian verbs and adjectives do not agree, so the reader
  never has a gender. A friend is named, never "dia" where the name fits
  ("%@ menyemangatimu", not "Dia menyemangatimu").

## Indonesian style

- **Coaching voice**: the bare imperative, short and direct, as a coach says
  it: "Jaga", "Turunkan", "Angkat", "Tahan", "Dorong", "Tarik",
  "Kencangkan core", "Tarik siku ke belakang", "Sentuh". "-lah" only where
  English insists ("Do it now" in a nudge), never in steps.
- **No possessive on body parts**: "tekuk lutut", "jaga punggung tetap
  lurus", "rapatkan tulang belikat" (never "tekuk lututmu"). A possessive
  only where the English needs to tell two people apart (a friend's lift).
- **Mistakes** (common-mistake text, badges' captions) describe what the model
  shows, as a noun phrase or a subject + verb description, the same shape in
  all of a lift's cues: "Punggung bawah membungkuk saat turun", "Lutut masuk
  ke dalam…". Never advice ("Jangan…", "Hindari…") and never "kamu".
- **Pills** (labels on the model): a noun phrase or a short verb phrase, no
  pronoun: "Punggung lurus", "Siku rapat", "Lutut agak ditekuk", "Dorong
  lewat tumit". Never a whole sentence with a full stop, never a lone
  adjective that could describe the reader ("Tegak", "Siap").
- **Setup steps, cue lines, "Do this instead"**: full sentences in the bare
  imperative or plain description.
- **Buttons**: a short base verb or the Apple word: Simpan, Selesai, Ubah,
  Tambah, Catat, Hapus, Batalkan, Tutup, Coba lagi, Lanjutkan, Lewati, OKE.
  No "-kan" or "-lah" added for politeness when the base verb exists
  ("Tambah", not "Tambahkan" on a button; "Lanjutkan" and "Batalkan" are the
  words themselves).
- **Case**: sentence case for titles, buttons, tabs, labels and chips
  ("Tambah makanan", "Otot yang dilatih", "Peralatan saya"); UPPER CASE
  only where the English is upper case ("COMMON MISTAKE" → "KESALAHAN
  UMUM"). Never Title Case ("Tambah Makanan" is wrong), except names Apple
  capitalises (Layar Terkunci, Pusat Notifikasi, Akun Apple). Weekdays and
  months are capitalised in Indonesian (Senin, Maret): the app fills them in.
- **Plain register**: standard words, friendly, not stiff, not slang: no
  "banget", "nih", "dong", "sih", "kok", "gak", "udah", "aja" in app text
  (the food words file reads them: that is input, not copy). "Ayo" only where
  the English cheers ("Let's go!" → "Ayo mulai!").
- **No translationese**: Indonesian word order (the thing first, then what
  describes it: "target langkah", "foto target", "latihan Alex"); no
  "adalah penting untuk" ("Penting untuk…" or "Pastikan…"), no "dari" for a
  possessive "of" ("berat badanmu", not "berat dari badanmu"; "dari" is
  right for counts and sources: "Set 2 dari 4", "dari Apple Health"), no
  chains of passives ("Data dihitung, disimpan, dan ditampilkan oleh MUSQ" →
  "MUSQ menghitung, menyimpan, dan menampilkan datanya"), no "sebuah" before
  every noun, no "di mana" as a relative ("tempat", "yang"). "Your X" is
  left out where Indonesian does not need it ("Target langkah", not
  "Target langkahmu milikmu").
- **Malaysian words are wrong** (the checker warns): kereta → mobil,
  percuma → gratis, cuba → coba, pautan → tautan, kemas kini → perbarui,
  fail → berkas, tetingkap → jendela, papar → tampilkan, akaun → akun, kata
  laluan → kata sandi, muat turun / muat naik → unduh / unggah, tetapan →
  pengaturan, mesej → pesan, minit → menit, kerana → karena, senaman →
  latihan, telefon → ponsel.
- **Affixes and spelling** as KBBI writes them: "mengencangkan" (not
  "mengencangin"), "diulang", "dirapatkan", "praktik" (not "praktek"),
  "aktivitas" (not "aktifitas"), "kualitas", "napas" (not "nafas"),
  "menghirup", "otomatis", "jadwal", "ubah", "silakan" (not "silahkan"),
  "sekadar", "risiko", "pukul", "karbohidrat", "kardio". "di" as a
  preposition is spaced ("di lantai"), as a prefix glued ("ditekuk").

## Typography and punctuation

- **Quotes**: “ ” as in English ("Ketuk “Tambah”", "Hapus “%@”?"); ‘ ’ for a
  quote inside a quote. Never straight "…" in app text. Button and tab names
  quoted in a sentence take “ ”.
- **No space before : ; ! ?** (English spacing). A colon is followed by a
  space; lower case after it unless a label or a name follows.
- **The apostrophe** is ’ (U+2019), and Indonesian rarely needs one: it
  stays in names (Farmer's) and English possessive brand names are
  rephrased ("dari ExRx", see lesson 26).
- **Kept as the English has them**: · › → … × / – —, "%@ · %@". A dash
  inside a running sentence becomes a comma, a colon or parentheses, or " — "
  as the English has it; "%1$@ — %2$@" in a label keeps " — ".
- **Lists** take EYD's comma before "dan" with three or more items
  ("dada, punggung, dan lengan"), as the id ListFormatter writes them.
- **Hyphens** only where KBBI has them: reduplication ("kira-kira",
  "pelan-pelan", "masing-masing"), "-mu"/"-nya" after a name or a
  placeholder ("iPhone-mu", "%@-mu"), "sinar-X", "Dasar-Dasar". Never a soft
  hyphen, never a hyphen to break a long word.

## Numbers and units

- **Decimal comma** in written copy: 2,5 kg; IMT 18,5–24,9; 0,8 g per kg.
- **Thousands with a point**, as the id_ID number formatter writes them
  (checked on this Mac 2026-12-20: 4.000, 10.000, 1.234.567,89): "4.000
  langkah", "10.000 kcal". Never a comma (English; the checker errors on
  "4,000"), never a space.
- **Percent**: glued, "25%" (as the formatter writes it); `%%` stays `%%`.
- **Units**: kg, lb, g, cm, m, km, mi, ml, L, kcal, min, as in English,
  always after a space (the U+00A0 where the English has one: "5 kg",
  "30 mnt", "2 km", "500 ml"); degrees glued ("45°"). **kcal stays kcal**
  (Indonesian labels write "kkal", but MUSQ writes kcal in code-built lines
  and the food log reads kcal; one form in the app). Minutes are "mnt" in a
  label, as the system writes it beside "jam" and "dtk" ("30 mnt"), and
  "menit" in a sentence (2026-12-24; the quick log reads "min", "mnt" and
  "menit"), hours "jam" ("8 jam", never
  "h": "H" reads as "hari" in Indonesian), seconds "dtk" ("Tahan %lld
  dtk"), days "hr" only where the English writes "d". Words are translated:
  steps → langkah, reps → repetisi ("rep" only where a unit must be short).
- **Times**: the app formats clock times itself (the id locale writes
  10.06): leave `%@`; "pukul %@", "sebelum %@", "mulai %@".
- **Ranges**: the en dash as in English ("8–12", "2,5–5 kg") in labels;
  "8 sampai 12" in a sentence where it reads better.
- **"~" for "about"** is "sekitar" in a sentence, "±" in a tight label
  ("~500 kcal" → "±500 kcal" or "sekitar 500 kcal"); never a bare ~.
- **Numbers the app formats** at run time (`%@` filled by a formatter,
  `%lld`) follow the id locale by themselves: leave the placeholder.
- **Placeholders that hold a device** ("your %@", "this %@" = iPhone or
  iPad): "%@-mu", "di %@-mu", "%@ ini". **A count of days**: "%lld hari".

## How specifiers move with the word order

Indonesian puts the owner and the describer after the thing, so possessives
and some labels flip. Keep every specifier, and number them when the order
changes:

| English | id |
|---|---|
| Set %lld of %lld | Set %1$lld dari %2$lld (same order: plain %lld also fine) |
| %1$@ of %2$lld sets this week | %1$@ dari %2$lld set minggu ini |
| %@'s %@ (Alex's workout) | %2$@ %1$@ ("Latihan Alex": numbered, the order flips) |
| %@ ago; in %@ | %@ yang lalu; dalam %@ |
| %@ — from your steps: %lld a day over %lld days | %1$@ — dari langkahmu: %2$lld per hari selama %3$lld hari |
| Delete %@? | Hapus “%@”? |
| Start %@ (Today's session button) | Mulai: %@ |
| %@ + %lld more | %@ + %lld lainnya |
| %lld sets · %lld min | %#@sets@ · %2$lld min (a substitution keeps its name) |
| %@ day (a day the member named) | Latihan %@ |

## Plural forms (other only)

Indonesian has **one plural form** (CLDR: "other" only, like Korean,
Japanese and Chinese). The noun after a number stays as it is: "1 hari",
"5 hari", "3 set", "12 repetisi", "2 teman". So:

- A String Catalog plural in id has **only the "other" form**:
  `{"other": "%lld hari"}`. A "one" form is an error (the checker), and so is
  a "zero" form: Indonesian needs none.
- **Never reduplicate after a number or a quantity word**: "3 set", never
  "3 set-set"; "beberapa latihan", never "beberapa latihan-latihan" (the
  checker warns). Reduplication without a number is for real plurality where
  Indonesian needs it ("otot-otot inti"): rare in this app.
- The sentence around the number must read with 0, 1 and any count ("Tinggal
  %lld set lagi!" with 0 does not: write a label, "Sisa set: %lld").
- "%1$@ about %#@count@" puts "sekitar" outside the substitution: "%1$@
  sekitar %#@count@".
- The Foundations count keys (13, `FOUNDATIONS_PLURALS.md`) take "other"
  only; the merge writes an other-only `id.lproj/Foundations.stringsdict`,
  as it did for ko, ja and zh-Hant.
- **Food size words are not String Catalog plurals**: the food file takes
  `"one"` **and** `"other"` (build.py and the app's
  `FoodLanguage.pluralCategory` use "one" up to 1: "½ butir", "1 butir"),
  and in Indonesian both are the same word: `{"one": "butir", "other":
  "butir"}` (the checker warns when they differ).

## iOS and Apple names

Apple's own Indonesian names, as iOS and Apple Support (Indonesia) write
them.

| English | id |
|---|---|
| Settings (iOS) | Pengaturan ("Pengaturan iOS" where it could be read as MUSQ's) |
| Settings › MUSQ | Pengaturan › MUSQ |
| the Health app | aplikasi Kesehatan (Apple writes "app Kesehatan"; MUSQ's own sentences say "aplikasi", the name stays Kesehatan) |
| Apple Health (the integration) | Apple Health (kept; the checker warns if it goes) |
| the Sleep app (Watch) | aplikasi Tidur |
| the Fitness app | aplikasi Kebugaran |
| Apple Watch, Watch | Apple Watch (in full where the English says Watch) |
| iPhone, iPad, App Store, Siri, Dynamic Island | kept |
| Apple Account | Akun Apple |
| Sign in with Apple | Masuk dengan Apple (the button and the sentences naming it) |
| Allow Notifications (the iOS switch) | “Izinkan Notifikasi” |
| Notification Center; banners | Pusat Notifikasi; spanduk |
| Lock Screen; Home Screen | Layar Terkunci; Layar Utama (capitalised, as Apple writes them) |
| Live Activities | Aktivitas Langsung |
| Dictation; dictate | dikte; mendikte ("dikte papan ketik") |
| Photos (app), Camera | Foto, Kamera |
| turn on / off (a switch); tap | nyalakan / matikan; ketuk |
| Restore Purchases | Pulihkan Pembelian (named in a sentence: “Pulihkan Pembelian”, "ketuk “Pulihkan Pembelian”") |
| Active energy | Energi aktif |
| Delete (button) | Hapus ("Hapus “%@”?") |
| Done (button closing a sheet) | Selesai |
| All done | Semua tuntas |
| OK | OKE |
| Cancel; Edit; Save; Share; Close; Back | Batalkan; Ubah; Simpan; Bagikan; Tutup; Kembali |
| Sleep stages Awake / REM / Core / Deep | Bangun / REM / Inti / Lelap (titles: Apple's "Fase Tidur"); in a sentence: saat bangun, tidur REM, tidur inti, tidur lelap. Core is **Inti**, Deep is **Lelap** (not "Terjaga", not "Dalam") |
| Activity rings Move / Exercise / Stand | Bergerak / Latihan / Berdiri (Apple Watch User Guide; the 2025 newsroom says "Olahraga" for Exercise: MUSQ follows the guide) |

## Tabs, features and brands

| English | id |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs: tab.*) | Hari ini · Latihan · Gerakan · Progres · Profil (at 10 pt semibold: 36, 37, 42, 39, 27 pt, inside the 66 pt tab; measured on this Mac 2026-12-20) |
| Friends (tab.friends, the feature) | Teman |
| the Today tab in a sentence | tab “Hari ini” (a bare "hari ini" reads as "today"); the same for “Latihan”, “Gerakan”, “Progres” |
| Scan (tab button: scan a meal) | Pindai |
| Log (tab button: log food by words); log (verb) | Catat; catat ("Catat yang kamu makan"); a log (noun) → catatan; logged → tercatat |
| Rate (the app, a reply) | Beri nilai (never "Catat": that is Log) |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Dapatkan Pro / Dapatkan Premium |
| Free (the free plan) | Gratis |
| free trial | uji coba gratis |
| subscription; subscribe; yearly / monthly | langganan; berlangganan; tahunan / bulanan |
| %@/year, %@/month | %@/tahun, %@/bulan |
| Renews at %@ a year / a month | Diperpanjang %@ per tahun / per bulan |
| cancel (a subscription); until cancelled; Cancel anytime | batalkan langganan; sampai dibatalkan; Batalkan kapan saja |
| a subscription that is on | aktif ("Pro tahunan aktif"); a switch that is on → nyala |
| AI, AI coach | AI, pelatih AI |
| Ask MUSQ (the chat) | Tanya MUSQ (the bar truncates when long: MUSQ must stay in it) |
| meal scan; scan a meal; a scan (one use) | pindai makanan; memindai makanan; satu pemindaian ("%lld pemindaian per hari") |
| Read this meal (button); read (the AI reads the photo) | Analisis makanan ini; menganalisis |
| Quick log | Catat cepat |
| My meals (saved meals) | Makanan saya |
| food table (MUSQ's food list) | daftar makanan |
| Goal (what the member aims for; the Goal page) | Target; halaman Target |
| goal photo | foto target |
| goal, target (a number: steps, protein, weekly sets) | target ("target langkah", "target protein") |
| Aim for %lld g | Targetkan %lld g |
| Balance (Eat · Sleep · Train) | Keseimbangan (Makan · Tidur · Latihan); eyebrow KESEIMBANGAN |
| Strong · On track · Building · Getting going (Balance words) | Sangat baik · Sesuai jalur · Berkembang · Baru mulai |
| On plan · Needs attention · Off plan (Eat) | Sesuai rencana · Perlu perhatian · Di luar rencana; in the Eat ring (max 13/14): Sesuai target · Perlu perhatian · Melenceng |
| On pace (Balance result) | Sesuai jadwal (as "on pace" → "sesuai jadwal" in sentences) |
| Well rested · A bit short · Short on sleep (Sleep) | Cukup tidur · Agak kurang · Kurang tidur |
| On track · Building · Falling behind (Train) | Sesuai jalur · Berkembang · Tertinggal |
| Check in (Balance button); a check-in | Cek hari ini; cek harian |
| Sunday check-in (Goal) | evaluasi hari Minggu |
| Your journey | Perjalananmu |
| Foundations (the x-ray course); lesson | Dasar-Dasar; pelajaran |
| training tips; key tips (what is free) | tips latihan; tips utama |
| x-ray, in x-ray | sinar-X, dalam tampilan sinar-X ("Demo persiapan dalam sinar-X") |
| cue (tip on the model); FORM CUES | petunjuk; PETUNJUK TEKNIK |
| pill (label on the model) | label |
| common mistake; COMMON MISTAKE | kesalahan umum; KESALAHAN UMUM |
| Do this instead; Why it matters | Lakukan ini; Kenapa ini penting |
| ghost (the mistake drawn on the model) | bayangan ("anggota tubuh bayangan") |
| the model, the 3D model (the figure) | model ("Pada model, bokong menyala"); "model 3D" for the file |
| Model color (Settings) | Warna model |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | Model sinar-X; MODEL 3D GAGAL DIMUAT |
| NO MODEL YET; MODEL ONLY · NO COACHING YET | BELUM ADA MODEL 3D; MODEL SAJA · PETUNJUK MENYUSUL |
| Setup (tab, drawer, eyebrow) | Persiapan; PERSIAPAN |
| cheer (friends: button, verb); a cheer; Cheers (setting) | Semangati; semangat; Semangat dari teman |
| nudge (friends) | colek; a nudge → colekan |
| nudge (a reminder notification) | pengingat |
| friend code; friend profile | kode teman; profil teman |
| feed | aktivitas ("Aktivitas teman") |
| streak | beruntun ("%lld hari beruntun", label "Hari beruntun: %lld"); never "streak", never "rangkaian" |
| due | jadwal ("Jadwal hari ini") |
| so far | sejauh ini |
| typed in by hand | diketik manual (never "ditulis tangan": handwritten) |
| within 24 hours | dalam 24 jam |
| your OK; the doctor's OK | persetujuanmu; izin dokter |
| score (a pillar's or Balance's 0–100 number) | skor ("Skor Makan %lld", "Belum ada skor"); "not a medical score" → "bukan skor medis" |
| … is paused for now. Try again later. | … sedang dijeda. Coba lagi nanti. |
| Sign in to … (generic) | Masuk untuk … ("Masuk untuk memakai Teman."); the Apple button keeps "Masuk dengan Apple" |
| worked out on the device and never saved | dihitung di perangkat, tidak pernah disimpan |
| About right (eating against the plan) | Sesuai rencana |
| double-tap to reset (the view) | ketuk dua kali untuk mengatur ulang |
| Teal (colour option) | Hijau toska |
| muscle group; group (Train cards, presets, recovery colours) | kelompok otot; kelompok |
| Recomp | Rekomposisi |
| Finish your plan (button; hints) | Selesaikan rencana (hints name the button: "Ketuk “Selesaikan rencana” untuk…") |
| daily activity (onboarding, the calorie plan) | aktivitas harian |
| Mostly sitting · On my feet a lot · Heavy physical work (the answers; lower case inside a sentence) | Lebih banyak duduk · Sering berdiri · Kerja fisik berat |
| See plans / See Plans (button) | Lihat paket |
| Not done / Done (a habit day) | Belum / Sudah |
| Hidden / Shown (a card's place; VoiceOver values of key tips and of what friends see: one key) | Disembunyikan / Ditampilkan |
| Play (VoiceOver, the play button) | Putar |
| last night (sleep) | semalam |
| wind-down (reminder, notification) | persiapan tidur |
| Connect (Apple Health); Connected / Not connected | Hubungkan; Terhubung / Tidak terhubung; "Check your connection" (the network) → "Periksa koneksimu" |
| Hold (stretch type); Hold %lld s; hold times; Longest hold | Tahan; Tahan %lld dtk; durasi tahan; Tahan terlama |
| recovery estimates | perkiraan pemulihan |
| trend (weight, body measures) | tren ("Naik." / "Turun.") |
| progress chart; history (an exercise's) | grafik progres; riwayat |
| round (of a split) | putaran |
| the quick log's Walk tile, named in a sentence | “Jalan” |
| a Foundations line whose English is a pill's | the pill's words |

## Training terms

| English | id |
|---|---|
| set, sets | set ("3 set × 10 repetisi"; "3 × 10" stays); never "sets", never "set-set" |
| rep, reps | repetisi; "rep" only where a unit must be short ("12 rep"); never "reps" |
| warm-up; warm-up set | pemanasan; set pemanasan |
| cool-down | pendinginan |
| stretch, stretching | peregangan |
| rest; rest day; rest timer | istirahat; hari istirahat; timer istirahat |
| workout (one session logged) | latihan, sesi latihan |
| training (the activity) | latihan |
| session | sesi |
| split (training split); SPLIT | split ("program split"); SPLIT |
| preset; Preset 2 | preset; Preset 2 (Indonesian apps use the word; "templat" is the template feature, if any) |
| plan (calorie plan, training plan) | rencana ("rencana kalori", "rencana latihan"); a subscription plan → paket |
| goal | target |
| personal record; PR (tag, eyebrow) | rekor pribadi; REKOR ("Rekor pribadi baru!") |
| volume (weight × reps) | volume |
| tempo; pace | tempo ("tempo 3-1-1"); ritme ("ritme terkontrol") |
| effective sets | set efektif |
| deload | minggu deload |
| 1RM, RIR, RPE | kept |
| form, technique | teknik ("teknik yang benar") |
| range of motion, full range | rentang gerak, rentang gerak penuh |
| lockout, lock out | posisi terkunci, luruskan penuh (sendi) |
| eccentric / concentric | fase eksentrik / konsentrik (or fase turun / fase naik) |
| pause | jeda |
| momentum, swing | momentum, ayunan ("Badan berayun") |
| brace (the core); brace your trunk | kencangkan core ("Kencangkan core", "core tetap kencang"); never "kuatkan perutmu" |
| squeeze (glutes) | kencangkan bokong |
| neutral spine / grip | tulang belakang netral / genggaman netral |
| hip hinge; hinge at the hips | tekuk pinggul (noun, cue title); "tekuk di pinggul", "dorong pinggul ke belakang" |
| hips: the joint (hinge, extension, "hips through") | pinggul ("dorong pinggul ke depan") |
| hips: the body (sit back, sag, rise, lift off the seat) | bokong / panggul ("turunkan bokong ke belakang", "panggul turun") |
| hips: level, square, rotation, one side dropping | panggul ("panggul sejajar", "panggul berputar") |
| hip width | selebar pinggul ("kaki selebar pinggul") |
| shoulder blades, scapula | tulang belikat ("skapula" only in anatomical names) |
| retract / depress / protract / elevate (shoulder blades) | rapatkan / turunkan / renggangkan / angkat tulang belikat |
| pinch (the shoulder blades); impingement | rapatkan tulang belikat; bahu terjepit (impingement) |
| torso, trunk | badan, batang tubuh |
| lower back; upper back; mid-back | punggung bawah; punggung atas; punggung tengah |
| chest up, proud chest | dada terbuka |
| flat back, back flat | punggung lurus (hinge, squat, brace, tabletop: "Punggung lurus", "Tekuk pinggul, punggung lurus"); punggung rata only for a back flat on a surface ("punggung rata di sandaran") |
| square (hips, shoulders, chest) | menghadap lurus ke depan, sejajar |
| knees caving in; knees out | lutut masuk ke dalam; lutut mengarah ke luar |
| out (direction: elbows, knees, toes out) | ke luar ("Siku ke luar", "Dorong lutut ke luar", "jari kaki sedikit mengarah ke luar"); "keluar" only for getting out ("keluar dari posisi bawah", sign out) |
| heel, toes, mid-foot, balls of the feet | tumit, jari kaki (ujung kaki), tengah telapak kaki, telapak kaki depan |
| overhand / underhand / neutral / mixed / hook grip | genggaman pronasi / supinasi / netral / campuran / kait |
| grip (the hold) | genggaman |
| X grip (pill) | Genggam X ("Genggam pronasi", "Genggam sangat lebar"); after a comma the bare word ("Supinasi, pergelangan lurus") |
| unrack / rerack | angkat barbel dari rak / kembalikan barbel ke rak |
| stabilizers | stabilisator |
| primary / secondary (muscle) | utama / sekunder |
| HIGH / MODERATE / LOW ACTIVATION | AKTIVASI TINGGI / SEDANG / RENDAH |
| Muscles Worked | Otot yang dilatih |
| variation; stance (the picker) | variasi; posisi |
| working arm / leg / elbow / shoulder / foot / knee | lengan / kaki / siku / bahu / telapak kaki / lutut yang bekerja (cue titles "Kaki yang bekerja") |
| standing leg | kaki tumpuan |
| lean back (pills) | condong ke belakang ("Tanpa condong ke belakang", "Badan agak condong ke belakang"); never "mundur" |
| spine long | tulang belakang memanjang |
| neck long | leher memanjang (never "leher panjang") |
| ribs down | tulang rusuk turun (in sentences and setup steps); pills and short comparison titles may write "Rusuk turun"; "siku ke rusuk / di dekat rusuk" (the side of the ribs) stays |
| flaring the ribs; RIBS FLARED (badge) | tulang rusuk mengembang; RUSUK NAIK (pairs with "Rusuk turun") |
| heave (a mistake) | angkat / tarik dengan hentakan; badges "BADAN NAIK DENGAN HENTAKAN", "HENTAKAN DARI PINGGUL" |
| drift (bar, dumbbell, arm, leg) | bergeser ("barbel bergeser ke depan", "kaki bergeser naik"); "melayang" only for a real hover (knees hover) |
| elbows tucked (in); ELBOWS TUCKED; tuck your elbows | siku rapat; SIKU RAPAT; "Rapatkan siku ke badan" ("pinned" → menempel) |
| chest square | dada menghadap depan; chest square on a pad or braced row: dada sejajar ("Dada sejajar di bantalan"); a pill whose one-line budget "sejajar" breaks keeps "lurus" ("Panggul lurus", 13) |
| hips up (bridge, hip thrust, plank); Hips up, no sag | panggul naik; "Panggul naik, tidak turun" |
| shoulders back; shoulders down (pills) | bahu ke belakang; bahu turun |
| back on (the) pad | punggung menempel sandaran ("Punggung bawah menempel sandaran"); "Back flat on the pad" → "Punggung rata di sandaran" |
| X Path (cue title) | Lintasan barbel / dumbel |
| X Position (cue title) | Posisi X ("Posisi pergelangan"), never the bare body part |
| Top / Bottom of the Rep (cue titles) | Bagian atas repetisi / Bagian bawah repetisi |
| mistake badges (UPPER CASE, English -ING) | a noun phrase, one shape per lift: "TARIKAN DI BELAKANG LEHER", "BADAN BERAYUN KE BELAKANG", "SQUAT, BUKAN TEKUK PINGGUL" |
| controlled | terkontrol ("turun terkontrol", "Sejauh yang terkontrol"); Control (cue title) → Kontrol ("Kontrol badan", "Kontrol saat turun"); "kehilangan kendali" stays for losing control |
| sled (leg press, calf raise on the leg press) | rangka geser ("RANGKA GESER TURUN"); the Sled Push / Sled Drag sled and the equipment tag stay "sled" |
| roller (machine leg / ankle roller pad) | rol ("Rol di atas tumit", "Posisi rol"); the Wrist Roller bar in prose: penggulung (tag ROLLER PERGELANGAN) |
| hooks (rack, Smith) | pengait ("lepas barbel dari pengait") |
| free arm; the other arm | lengan bebas; lengan satunya / lengan lain |
| wider / narrower than shoulder-width | lebih lebar dari bahu / lebih sempit dari bahu (never "dari lebar bahu"); "x kali lebar bahu" for multiples |
| palms down / up / in | telapak (tangan) menghadap ke bawah / ke atas / ke dalam (always "ke"); pills "telapak ke bawah" |
| arms overhead | lengan di atas kepala (cue title "Lengan di atas kepala"); the 16-character pill keeps "Lengan ke atas" |
| the hold (a held position) | posisi tahan; menahan posisi (never "tahanan": it reads as a detainee or as resistance) |
| soft knees (sentence, stretch step) | lutut sedikit ditekuk (never "agak ditekuk" outside the "Siku agak ditekuk, diam" pill) |
| at the bottom / at the top | di posisi bawah / di posisi atas (of the movement); "di lantai" only for the floor |
| partway; halfway | sebagian; setengah jalan (never mixed) |
| under (a number) | kurang dari (never "paling banyak") |
| rounding vs arching (the back) | membungkuk (punggung membulat) vs melengkung ke belakang (never mixed) |

**Movement words** (when they are not an exercise's name): Indonesian gyms
say the English words, written lower case as loanwords (the list above):
squat, deadlift (Romanian deadlift: the R stays capital, it is a place),
lunge (walking lunge), plank, push-up, pull-up, chin-up, dips, row, bench
press, overhead press, curl, leg curl, leg extension, leg press, fly, lateral
raise, calf raise, pulldown, pushdown, skull crusher, shrug, hip thrust,
bridge, step-up, crunch, face pull, good morning, kickback, swing, burpee.
These are translated: stiff-leg → kaki lurus, press (generic) → dorongan,
raise (generic) → angkat, carry → membawa beban sambil berjalan (farmer's
carry → farmer's carry), extension → ekstensi, push → dorong, pull → tarik,
hinge → tekuk pinggul. Hyphenate push-up, pull-up, chin-up, sit-up, step-up
(written apart, "up" is English to the checker).

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "lutut lembut / lunak / santai / empuk",
"siku lembut", "lemaskan lutut".

| English | id |
|---|---|
| soft knees, knees unlocked (sentence) | lutut sedikit ditekuk, tidak terkunci |
| Knees soft (pill) | Lutut tak terkunci |
| Soft knees, fixed | Lutut tak terkunci, diam |
| soft elbows (sentence) | siku sedikit ditekuk |
| Soft, fixed elbow(s) (pill) | Siku agak ditekuk, diam |
| Soft elbow bend (pill); knees bent (pill) | Siku sedikit ditekuk; Lutut ditekuk |
| Arms long, elbows soft | Lengan lurus, siku tak terkunci |
| the elbows soften / the knees soften into a bend | siku mulai menekuk / lutut perlahan menekuk |
| arms long, legs long | lengan lurus, kaki lurus (never "lengan panjang") |
| tall (stand tall, sit tall, stay tall) | tegak ("Berdiri tegak", "Duduk tegak"; pill "Badan tegak"); never "tinggi" |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | id | English | id |
|---|---|---|---|
| Chest | Dada | Abs & Core | Perut & core |
| Back | Punggung | Glutes | Bokong |
| Shoulders | Bahu | Quads | Kuadriseps |
| Biceps | Biseps | Hamstrings | Hamstring |
| Triceps | Triseps | Calves | Betis |
| Forearms | Lengan bawah | Adductors | Adduktor |

"Abs" next to one other group (muscleGroup.abs.pair) → "Perut". In a
sentence "hamstring", "dada", "bokong" as plain nouns (no -nya, no -mu).

**Library filter**: All → Semua; Chest → Dada; Back → Punggung; Shoulders →
Bahu; Arms → Lengan; Legs → Kaki; Core → Perut.

**Muscle parts** (labels): Front delts → Bahu depan (Deltoid anterior where
it fits); Side delts → Bahu samping (Deltoid lateral); Rear delts → Bahu
belakang (Deltoid posterior); Lats → Otot sayap; Upper back → Punggung atas;
Lower back → Punggung bawah; Traps → Trapezius; Obliques → Oblik.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all, lower case in a
sentence after a colon: dada, punggung, bahu, lengan, kaki, perut, seluruh
tubuh. bodyPart.label.*: Dada, Punggung, Bahu, Lengan, Kaki, Perut, Seluruh
tubuh.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`id_names.json`): the Latin names in Indonesian spelling (c → k, ph → f,
x → ks, ae → e: "pektoralis", "brakialis", "gastroknemius", "maksimus"), as
Indonesian anatomy and fitness writing uses them; a lay word only in the
short labels.

| English | id | English | id |
|---|---|---|---|
| Pectoralis Major | Pektoralis mayor | Upper / Middle / Lower Pectoralis | Pektoralis atas / tengah / bawah |
| pectoralis minor | pektoralis minor | Serratus Anterior | Seratus anterior |
| Anterior / Lateral / Posterior Deltoid | Deltoid anterior / lateral / posterior | Rotator Cuff | Rotator cuff |
| Supraspinatus / Infraspinatus / Subscapularis | Supraspinatus / Infraspinatus / Subskapularis | Teres Major / Minor | Teres mayor / Teres minor |
| Latissimus Dorsi | Latissimus dorsi | Rhomboids | Romboid |
| Trapezius; Upper / Middle / Lower Trapezius | Trapezius; trapezius atas / tengah / bawah | Levator Scapulae | Levator skapula |
| Erector Spinae | Erektor spina | quadratus lumborum | kuadratus lumborum |
| Biceps Brachii | Biseps brakii | Triceps Brachii; long head | Triseps brakii; kepala panjang triseps |
| Brachialis | Brakialis | Brachioradialis | Brakioradialis |
| Forearm / Wrist / Finger Flexors | Fleksor lengan bawah / pergelangan tangan / jari | Wrist Extensors; Extensor Digitorum | Ekstensor pergelangan tangan; Ekstensor digitorum |
| Flexor Digitorum Superficialis / Profundus | Fleksor digitorum superfisialis / profundus | Flexor Pollicis Longus | Fleksor polisis longus |
| flexor / extensor carpi radialis | fleksor / ekstensor karpi radialis | pronator teres; supinator | pronator teres; supinator |
| Rectus Abdominis | Rektus abdominis | Transverse Abdominis | Transversus abdominis |
| Obliques | Oblik | Hip Flexors | Fleksor pinggul |
| Gluteus Maximus / Medius / Minimus | Gluteus maksimus / medius / minimus | deep hip rotators | rotator pinggul dalam |
| Quadriceps; rectus femoris | Kuadriseps; rektus femoris | Hamstrings | Hamstring |
| Adductors; Adductor Magnus / Longus | Adduktor; adduktor magnus / longus | gracilis; pectineus | grasilis; pektineus |
| Gastrocnemius | Gastroknemius | Soleus | Soleus |
| Tibialis Anterior / Posterior | Tibialis anterior / posterior | Fibularis Longus; peroneals | Fibularis longus; otot peroneus |
| toe flexors / extensors | fleksor / ekstensor jari kaki | neck flexors; thumb flexors | fleksor leher; fleksor ibu jari |

In prose, after the first anatomical mention, the common words read better:
dada, otot sayap, trapezius, bahu, bokong, hamstring, kuadriseps (paha depan
where English says "front of the thigh"), betis, perut, oblik, lengan bawah,
punggung bawah. "core" in prose stays "core" ("kencangkan core"); in UPPER
tags with another group it is CORE ("GENGGAMAN + CORE", "BAHU + CORE").
Wrist is "pergelangan tangan" ("pergelangan" where short), never "karpal"
outside the anatomical names.

## Equipment and the library

Tags under titles and in library rows are the UPPER CASE forms of
`id_names.json`: BARBEL, DUMBEL, KABEL, MESIN, BEBAN TUBUH, KETTLEBELL,
BANGKU, KARET RESISTANSI, PELAT BEBAN, BARBEL EZ, TRAP BAR, BARBEL SAFETY,
LANDMINE, BATTLE ROPE, SABUK, SABUK BEBAN, TALI LOMPAT, MEDICINE BALL, BOLA
GYM, KOTAK LOMPAT, MESIN DAYUNG, SLED, SLIDER, RODA PERUT, ROLLER
PERGELANGAN, HANDUK.

**BODYWEIGHT is BEBAN TUBUH**: pull-ups, dips and back extensions carry it
and still need a bar, a bench or a pad. "No equipment" is "Tanpa alat".
Keep the two apart.

In prose: barbel, dumbel, kettlebell, pelat (the weight plate), mesin kabel
(the machine: "di kabel atas"), kabel (the cable itself), pegangan (handle),
tali (rope), batang lurus (straight bar), pegangan V (V-bar), tumpukan beban
(weight stack), mesin, Smith machine ("di Smith machine"), bangku datar /
bangku miring (incline) / bangku menurun (decline), rak, pengait rak
(J-hooks), palang pengaman (safety pins; BARBEL SAFETY is the squat bar),
bantalan (pad, leg pad), pijakan kaki (footplate), rangka geser (the leg
press or hack squat carriage; never "kereta": that is a train in Indonesian
and the checker flags it), dudukan (seat), sandaran (back pad), karet
resistansi ("karet" after the first mention), poros (machine pivot). "bell"
alone is the kettlebell.

| English | id |
|---|---|
| Equipment; My equipment | Peralatan; Peralatan saya |
| Beginner / Intermediate / Advanced | Pemula / Menengah / Mahir (a level: "tingkat pemula") |
| Stance (picker) | Posisi |
| Standard / Wide / Narrow / High / Low (stance options) | Standar / Lebar / Sempit / Tinggi / Rendah |
| Staggered; Kneeling; Standing | Selang-seling; Berlutut; Berdiri |
| Upright; Bent-Over; Side Lean; Forward Lean | Tegak; Membungkuk; Condong samping; Condong depan |
| High Bar / Low Bar | Barbel tinggi / Barbel rendah |
| Rope; V-Bar | Tali; Pegangan V |
| pad (arm, chest, thigh, knee, leg-curl, wall pad); pads | bantalan; back pad → sandaran; footrests → pijakan kaki; Support (cue title) → Tumpuan |
| shoulder pads (V-squat, hack squat, calf machine); chest pad | bantalan bahu; bantalan dada |
| block (under the feet: calf raises) | ganjalan (never "blok") |
| mat | matras |
| mini band | karet mini |
| legs stacked (lying on the side) | kaki bertumpuk |

Stance options are upper-cased in a segmented control and must fit the
item's `max` (10 characters with five options): "SELANG-SELING" is 13, so
where five options share the control write the shortest the batch's `max`
allows and keep it the same in every lift.

## Splits

| English | id |
|---|---|
| Full Body; Full Body A / B | Seluruh tubuh; Seluruh tubuh A / B |
| Upper / Lower; Upper, Lower A | Tubuh atas / Tubuh bawah; Tubuh atas, Tubuh bawah A |
| Push / Pull / Legs; Push, Pull, Legs A | Dorong / Tarik / Kaki; Dorong, Tarik, Kaki A |
| Front / Back; Front, Back (split day) | Depan / Belakang; Depan, Belakang |
| Bro split | Split per otot |
| Chest, Back (bro split day), Shoulders, Arms | Dada, Punggung, Bahu, Lengan |
| Push day, Leg day, Upper day, Chest day | Latihan dorong, Latihan kaki, Latihan tubuh atas, Latihan dada |
| Front day, Back day (Front / Back split) | Latihan depan, Latihan belakang (max 20: "Latihan sisi belakang" is 21) |
| %@ day (a day the member named) | Latihan %@ |
| SPLIT | SPLIT |

## Health and food

| English | id |
|---|---|
| steps | langkah |
| walk; log a walk | jalan kaki; catat jalan kaki |
| water; glass; bottle | air; gelas; botol |
| sleep (noun); bedtime | tidur; jam tidur |
| calories, kcal | kalori, kcal |
| macros; protein, carbs, fat, fiber | makro; protein, karbohidrat, lemak, serat |
| meal; breakfast, lunch, dinner, snack | makanan (one meal: waktu makan; a count of meals: %lld kali makan); sarapan, makan siang, makan malam, camilan |
| food (the quick-log tile, the Food page) | Makanan |
| weight; weigh-in; body fat | berat badan; timbang badan; lemak tubuh |
| BMI, BMR, TDEE | IMT (indeks massa tubuh), BMR, TDEE |
| lose fat / build muscle / maintain; Stay fit | turunkan lemak / bangun otot / pertahankan; Tetap bugar |
| cardio | kardio |
| How did you eat today? (check-in) | Bagaimana makanmu hari ini? |
| eating against your plan | pola makanmu dibanding rencana |
| Lights out by %@ (sleep) | Tidur sebelum %@ ("Tidur sebelum %1$@ agar tidurmu %2$@."); never "Matikan lampu" |
| In today's workout (a lift already added) | Sudah di latihan hari ini |
| %@ trained (%@) today (Friends); %@ trains today too | %@ sudah latihan hari ini(: %@); %@ juga latihan hari ini(: %@) |
| Lower-body focus (health limits); LOWER-BODY FOCUS | Fokus tubuh bawah; FOKUS TUBUH BAWAH |
| never hold your breath; no breath-holding | jangan pernah menahan napas; tanpa menahan napas |
| No overhead pressing (health limits) | Tanpa dorongan ke atas kepala (any press overhead) |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in id the water
and walk logs read digits with a unit (ml, l, oz, km, mi, min, menit, jam;
no "gelas"), and the food log reads the words of
FoodWords-id. Write these exactly, with “ ”:

| English example | id example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | “500 ml” atau “1 l” |
| Say or type “2 glasses” | Ucapkan atau ketik “500 ml” |
| “30 minutes” or “4,000 steps” (walk, not understood) | “30 min” atau “2 km” |
| Say or type “walked 30 minutes” | Ucapkan atau ketik “30 min” |
| “2 eggs and a bowl of rice” | “2 telur dan semangkuk nasi” |
| 1 bowl of beef pho and 2 eggs (placeholder) | 1 piring nasi goreng dan 2 telur |
| chicken rice and iced tea (placeholder) | mie ayam dan es teh manis |
| “phở bò” or “2 eggs”, “phở 450 kcal” | “nasi goreng” atau “2 telur”, “nasi goreng 450 kcal” |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | “500 ml”, “30 min” atau “nasi goreng 650 kcal” |
| “2 eggs, not 3” (fix for the AI) | “2 telur, bukan 3” |
| “fried in butter” (note) | “digoreng pakai mentega” |
| Beef pho, Chicken rice… (My meals name) | Nasi goreng, Mie ayam… |

The FoodWords-id tests hold the food phrases above ("2 telur dan semangkuk
nasi", "1 piring nasi goreng dan 2 telur", "2 telur", "dua butir telur",
"sebutir telur", "nasi goreng", "nasi goreng 450 kcal", "nasi goreng 650
kcal", "mie ayam dan es teh manis", "segelas air putih", "10 tusuk sate
ayam", "2 telur tapi nggak makan nasi", "2 telur, nasinya nggak dimakan"),
and the food names hold their words (telur, nasi, nasi goreng, mie ayam, es
teh manis, sate ayam, air, pisang, susu, kopi, jus jeruk). Food names use
Indonesia's words and KBBI spelling, the food's word first (headFirst:
"Telur rebus", "Nasi putih", "Kopi hitam", "Teh tawar", "Air putih"), and
Indonesian dishes keep their own names ("Nasi goreng", "Sate ayam", "Gado-
gado"), with the common other spellings as other names (mi / mie, mangkuk /
mangkok, kopi susu / kopsu).

**Counting words and the parser** (for the Parser step): Indonesian counts
with a classifier and no plural ending: "2 butir telur", "3 potong ayam",
"10 tusuk sate", "semangkuk nasi" (se- = one). FoodWords-id lists the se-
words in the unit families ("sebutir" a piece, "semangkuk" a bowl,
"segelas" a glass…): a unit with no number before the food counts 1. Known
gaps the required tests show: a se- word after the food ("nasi sepiring",
"telur sebutir"), a bare number word after the food ("telur dua"; digits
after it are read), reduplication ("telur-telur": the lexer splits at the
hyphen), and "-nya" ("nasinya", "telurnya"), which FoodWords-id strips
through `plurals` [["nya", ""]].

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat id: "dada dan punggung",
"dada, punggung, dan lengan"), its parts are the lower-case bodyPart.* values
above, and its nudges are the app's four nudge keys: "Time to train! 💪" →
"Waktunya latihan! 💪", "Drink some water 💧" → "Minum air dulu 💧", "Log
your meal 🍽️" → "Catat makananmu 🍽️", "You've got this 🔥" → "Kamu pasti
bisa 🔥". The start sentences put {parts} after a colon: "Training {parts}
now." → "Sedang latihan: {parts}." The cheer: "Cheering you on {emoji}" →
"Menyemangatimu {emoji}" (under the friend's name).

## Same English, different meaning

| English | Where | id |
|---|---|---|
| Back | muscle group (muscleGroup.back) | Punggung |
| Back | back button | Kembali |
| BACK / FRONT | body-map views | BELAKANG / DEPAN |
| Back | split day of Front / Back | Belakang |
| Set | one set (noun, button "Set") | Set |
| set | a verb ("Set your training days") | atur, tentukan |
| streak | days in a row | beruntun (never "set") |
| Done | habit grid: a day done | Sudah |
| Done | button closing a sheet | Selesai |
| Done | today's session finished (today.state.done) | Selesai |
| Close | button | Tutup |
| Close | eating check-in: nearly reached | Hampir |
| Missed | Balance grid and Journey | Terlewat (one word for both) |
| Log | button | Catat |
| log | noun | catatan |
| Rate | the app, a reply | Beri nilai |
| Light | model colour | Terang |
| light | weight | ringan |
| Free | price, plan | Gratis |
| free weights | equipment | beban bebas |
| Rest | day without training; timer | Istirahat |
| Ready / Almost ready / Partly recovered (Partly ready) / Recovering | recovery status | Siap / Hampir siap / Pulih sebagian / Sedang pulih (eyebrow PULIH SEBAGIAN; never "siap sebagian") |
| Lower / Push / Pull | split days | Tubuh bawah / Dorong / Tarik |
| lower / push / pull | verbs in cues | turunkan / dorong / tarik |
| plan | calorie plan; subscription | rencana; paket |
| check in | Balance action | Cek hari ini |
| check-in | Goal page, weekly | evaluasi |
| nudge | friends | colek |
| nudge | reminder notification | pengingat |
| Stance | the picker | Posisi |
| Start %@ | Today's session button ("Start Push day") | Mulai: %@ |
| Goal | the member's aim; a number to reach | Target; target |
| Core | the library filter; the sleep stage | Perut; Inti |
| Train | the tab; the Balance pillar and button | Latihan; Latihan |
| Exercise | the library (tab "Gerakan"); the Apple Watch ring | gerakan; Latihan |
| plate | a weight plate; under the feet | pelat; pijakan |
| tap; due | touch the screen; scheduled | ketuk ("Ketuk “Tambah”"); jadwal |

## Lessons from the earlier rounds (2026-12-16 → 12-20)

The Spanish reviewers fixed about 1,700 strings, the Portuguese about 1,300,
the Korean about 2,000, and the Japanese, Chinese, German and French rounds
added their own (review notes in `lang-scale/es`, `pt-BR`, `ko`, `ja`,
`zh-Hant`, `de`, `fr`). Each lesson below is an Indonesian rule.

1. **One English term, one Indonesian term, in every batch.** Every round
   drifted between batches: workout, key lifts, recovery states, Setup,
   weight stack, handle, mat, pad, back pad, the leg-press carriage,
   "Showing up", food table, progress chart, history, daily activity, last
   night, wind-down, a split's round, muscle group, the Balance words, the
   check-in answers. Use the tables above; when a word is not there, search
   the other batches' answers before choosing one. Recovery is always Siap /
   Hampir siap / Pulih sebagian / Sedang pulih. Key lifts → Gerakan utama
   (KEY LIFTS → GERAKAN UTAMA). Setup → Persiapan. Weight stack → tumpukan
   beban. Handle → pegangan. Mat → matras. Back pad → sandaran, other pads →
   bantalan. Carriage → rangka geser. Muscle group → kelompok otot. Brace →
   kencangkan core. Controlled → terkontrol. Timed hold → tahan.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   lengan lurus. Tall → tegak. Flat (back) → lurus / rata; flat wrist →
   pergelangan lurus, flat palms → telapak tangan rata, flat foot (planted) →
   telapak kaki menapak penuh. Square → menghadap lurus / sejajar. Shoulders
   rolling forward → bahu membulat ke depan. "Drive" → dorong ("dorong
   lantai lewat tumit"). "Stack" (joints over each other) → segaris
   ("Pergelangan segaris", "pergelangan tepat di atas siku"). Heave → tarik
   dengan hentakan. Lean back → condong ke belakang (never "mundur": that is
   a step back).
3. **Nothing that tells the reader's gender, nothing aimed at "dia"**:
   Indonesian has no agreement, so the Spanish and Portuguese gender fixes
   (about 200 strings each) do not apply; the friend is named ("Alex
   menyemangatimu"), never "dia". No adjective alone as a pill that could
   describe the reader ("Siap", "Tegak"): put it on a body part ("Badan
   tegak").
4. **Cue titles name the thing**: "Lintasan barbel", "Posisi siku", "Posisi
   kaki", "Sudut siku", "Tekuk pinggul", "Core kencang", "Kedalaman squat",
   "Genggaman dan tulang belikat", "Rentang gerak", "Ayunan badan",
   "Arah lutut", "Kunci di atas". Never telegraphic ("Jalur bar", "Kaki"),
   never a sentence. At most 27 characters (the "KESALAHAN UMUM · " banner).
5. **Pills fit one line first.** Drop "yang", "-lah" and "dengan" first
   ("Punggung yang lurus" → "Punggung lurus"), then pick shorter words
   ("sedikit" → "agak"; "dipertahankan" → "tahan"; "pergelangan tangan" →
   "pergelangan"), never cut a word Indonesian cannot read without. A long
   affixed word never hyphenates: if `budget.one_line` is tight, a word over
   about 12 letters ("memperlambat", "mempertahankan") is the first thing to
   replace. Use the singular sense where one limb is meant (Indonesian has
   no plural to drop anyway). One English pill has one translation in every
   lift.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy" and "Recomendados para tu pecho"; write "Latihan Alex hari
   ini: kaki", "DISARANKAN: %@", "Air ditambahkan: %@", "Sedang pulih: %@",
   "Mulai: %@", "Belum ada catatan: %@" (a weekday or a date in a label
   slot). Never an affix on the label ("dadamu", "kakinya").
7. **Count sentences read for every number.** Portuguese had "0 dia" and
   verbs agreeing with the number; Indonesian has neither problem, but the
   words around the number must still read with 0 and 1 ("Tinggal %lld set
   lagi" with 0 does not), and the noun after the number is never doubled.
   See "Plural forms".
8. **Words that read wrong in context.** Pulse (pulse squat) is "pulse" /
   "pantulan kecil", never "denyut" (heartbeat). "the model lights X" →
   "pada model, X menyala" (never "model menyorot X"). "a plate" under the
   feet is "pijakan", the weight plate is "pelat". "Tap" is ketuk; "due" is
   "jadwal". A pill that starts with "Stop" → "Berhenti" or "Jangan sampai"
   only if the English is advice; never a bare "Stop". PR is "rekor pribadi"
   (never "PR": that reads as "pekerjaan rumah", homework).
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps "sekitar" ("kaki sekitar selebar bahu"); "or
   steamed" stays; "Stop before…" is not "Stop if…". Read the English twice
   for qualifiers (about → sekitar, slightly → sedikit, only → hanya, still
   → masih, each → setiap, first → dulu / lebih dulu).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("Panggul naik lebih dulu."), not advice: never "Jangan
    biarkan…".
11. **Apple's words for Apple things** (Pengaturan, aplikasi Kesehatan, Akun
    Apple, Masuk dengan Apple, Layar Terkunci, Aktivitas Langsung, Bangun /
    REM / Inti / Lelap, Bergerak / Latihan / Berdiri), and "Apple Watch" in
    full where the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is "Tambah", so "Tap Add" → "Ketuk “Tambah”"; "Try again" →
    "Coba lagi". A label that only fits shorter keeps the meaning.
13. **The scan and goal-photo limits** say what is used up ("Kamu sudah
    memakai semua pemindaian hari ini", "Kamu sudah membuat semua foto
    target tahun ini"; not "Batas tercapai").
14. **Asking the AI and the AI improving are different**: "Ask AI to
    improve" → "Tanya AI cara meningkatkan" (not "Minta AI memperbaiki
    diri").
15. **Lower-case lift words in prose** follow "Movement words" ("push press"
    → "push press" only if it is in the loanword list; else translate:
    "dorongan dengan bantuan kaki"); a capitalised "Push Press" in the
    English is a name and stays.
16. **"~" is "about"**: "sekitar" / "±" (see "Numbers").
17. **A subscription that "is on" is "aktif"** ("Langganan Pro tahunan
    aktif"), never "menyala" (a switch). A switch that is on is "nyala".
18. **The Today tab is “Hari ini”** in a sentence ("tab “Hari ini”"): a bare
    "hari ini" reads as "today". The same for “Latihan”, “Progres”.
19. **"Your X" is left out** where Indonesian does not need it; "your
    friend profile" → "profil temanmu" only where it tells whose; else
    "profil teman".
20. **Food names: no amounts inside names or aka** ("sepiring", "1 gelas" in
    a name takes the member's amount or makes a bare unit match a food).
    Every name and aka belongs to one food only (two foods with the same aka:
    the parser picks the first). An aka never names a different food. Keep
    the English details (rebus or kukus, container sizes, dengan kulit,
    kering / matang). Test with real names, never mock ones.
21. **At the bottom / at the top** are "di posisi bawah" / "di posisi atas"
    (of the movement); "di lantai" only for the floor.
22. **Hips by function** (Korean content lessons): hinge, extension, "hips
    through" → pinggul; sitting back, sagging, rising → bokong / panggul;
    level, square, rotation → panggul; width → selebar pinggul. Rounding
    (membungkuk) is never arching (melengkung ke belakang).
23. **Mistake badges: one shape per lift** (noun phrases), and the timed hold
    has one word (tahan) in every batch.
24. **"Partway" is not "halfway"** (sebagian / setengah jalan); **"under" is
    not "or less"** (kurang dari / paling banyak).
25. **"Pinch" for impingement** is "terjepit" ("bahu terjepit"); for the
    shoulder blades it is "rapatkan" (never "cubit": a calque, like the
    Spanish "pellizcar").
26. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Possessive brand names ("ExRx's", "NASM's", "CrossFit's")
    become "dari ExRx", "milik NASM", "dari CrossFit" (the bare name stays
    whole). An acronym the English writes (WHO, US) stays. "Anda" is a
    warning; Malaysian words are warnings; "3 set-set" is a warning; the
    English words of `ENGLISH_STRONG` ("up", "back", "hold", "day"…) are
    errors unless they sit inside a loan phrase: hyphenate push-up, write
    "squat", not "back squat", in lower-case prose.
27. **No Malaysian Malay, no slang** (new for Indonesian): see "Indonesian
    style". The check for both runs on every item; a reviewer reads for the
    ones it cannot list ("boleh" is Indonesian for "may", fine; "baju"
    fine; "seluar" is Malaysian for trousers: celana).
28. **Indonesian is not English word order** (new): the describer follows
    ("set pemanasan", "target protein", "foto target"); a number precedes
    its noun ("3 set"); a possessor follows ("latihan Alex"). Specifiers
    are numbered when this flips the English order.

## Twelve example pairs

| English | id |
|---|---|
| Keep wrists stacked (pill) | Pergelangan segaris |
| Knees soft (pill) | Lutut tak terkunci |
| Lie on the flat bench with your eyes under the bar. | Berbaring di bangku datar dengan mata tepat di bawah barbel. |
| Standing square with locked knees, so the body sways with every press. (mistake) | Berdiri menghadap lurus dengan lutut terkunci, sehingga badan bergoyang setiap kali mendorong. |
| COMMON MISTAKE | KESALAHAN UMUM |
| Recovering: %@ | Sedang pulih: %@ |
| Delete %@? | Hapus “%@”? |
| You're all set! | Semua sudah siap! |
| New PR! %@ %@ 🏆 | Rekor pribadi baru! %@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | Gunakan dua pelat tipis, 2,5–5 kg, satu di bawah setiap tumit. Papan tipis juga bisa. |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | GRATIS · %1$#@lessons@ · %2$d MIN, form other only: %1$d PELAJARAN |
| Add a bar: Romanian Deadlift | Tambahkan barbel: Romanian Deadlift |

## Sources (checked 2026-12-19 → 12-20)

Apple's Indonesian words:

- Sleep stages ("Fase: Anda dapat melihat waktu dan persentase Anda saat
  Bangun, atau dalam tidur REM, Inti, atau Lelap"), "app Kesehatan", "app
  Tidur", and Apple addressing the reader with "Anda": Apple Support
  (Indonesia), https://support.apple.com/id-id/108906. Core is "Inti", Deep
  is "Lelap".
- Activity rings "Cincin Bergerak", "Cincin Latihan", "Cincin Berdiri":
  Apple Watch User Guide (Indonesia),
  https://support.apple.com/id-id/guide/watch/apd3bf6d85a6/watchos. The
  2025 newsroom names them "Bergerak, Olahraga, dan Berdiri":
  https://www.apple.com/id/newsroom/2025/04/get-active-with-apple-watch/
- "Izinkan Notifikasi" (a switch: "Matikan Izinkan Notifikasi."), "Layar
  Terkunci", "Pusat Notifikasi", "spanduk", nyalakan / matikan: iPhone User
  Guide (Indonesia),
  https://support.apple.com/id-id/guide/iphone/iph7c3d96bab/ios
- "Akun Apple", "Aktivitas Langsung", "Dynamic Island", "Layar Utama",
  "Mendikte teks", "Foto", "Kebugaran": iPhone User Guide table of contents,
  https://support.apple.com/id-id/guide/iphone/toc
- "Masuk dengan Apple": Apple's privacy page "Masuk dengan Apple & Privasi",
  https://www.apple.com/legal/privacy/data/id/sign-in-with-apple/ , and
  "Akun Apple": https://support.apple.com/id-id/122725
- Numbers: Foundation's id_ID formatters on this Mac (2026-12-20): 4.000,
  10.000, 2,5, 25%, "2,5 kg", times "10.06", ListFormatter "dada, punggung,
  dan lengan", durations "3 j, 25 mnt, 5 dtk" (short style), "kkal".
- Selesai (Done), Batalkan (Cancel), Ubah, Hapus, Simpan, Bagikan, Tutup,
  Kembali, OKE, Pulihkan Pembelian and "Energi aktif" are the iOS system
  wording as remembered (not found verbatim on a support page in this check:
  the reviewer of ui-a confirms them on a device in Indonesian).

Indonesian apps and fitness writing (sets, reps, warm-up, address form):

- Gojek, App Store Indonesia (kamu: "Semua kebutuhanmu ada di Gojek!"):
  https://apps.apple.com/id/app/gojek/id944875099?l=id
- Tokopedia, App Store Indonesia (kamu):
  https://apps.apple.com/id/app/tokopedia/id1001394201?l=id
- Strava, App Store Indonesia (Indonesian since 2025; the description says
  "Anda", the release notes "kamu"; latihan, olahraga, target, kemajuan,
  segmen, rute): https://apps.apple.com/id/app/strava-lari-sepeda-mendaki/id426826309?l=id
- Halodoc, leg day article (kamu; "pemanasan 5–10 menit", "pendinginan",
  "paha depan, paha belakang, bokong, dan betis"; keeps squat, lunge, leg
  press, calf raise): https://www.halodoc.com/artikel/leg-day-gym-tips-dan-trik-latihan-kaki-kuat
- Telkomsel, warm-up and squat jump articles (kamu; pemanasan, peregangan,
  jeda; squat kept):
  https://www.telkomsel.com/jelajah/jelajah-lifestyle/pahami-gerakan-pemanasan-sebelum-olahraga-dan-manfaatnya-yuk,
  https://www.telkomsel.com/jelajah/jelajah-lifestyle/yuk-lakukan-gerakan-squat-jump-dan-dapatkan-manfaatnya
- Hellosehat, lower-body exercises (Anda; "2 – 3 set dalam 12 hingga 15
  kali repetisi"; leg press kept):
  https://hellosehat.com/hidup-sehat/kebugaran/gerakan-membentuk-otot-tubuh-bawah/
- Nike Training Club, Sworkit, Fitify and Fitness Buddy have no Indonesian
  store description (English only):
  https://apps.apple.com/id/app/id527219710?l=id,
  https://apps.apple.com/id/app/id1463386686?l=id,
  https://apps.apple.com/id/app/kebugaran-sobat/id514780106?l=id
