# Japanese (ja) style and glossary (2026-12-18)

Rules every Japanese string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`ja.lproj/Content.strings`),
the Foundations course (`ja.lproj/Foundations.strings`; Japanese needs no
`.stringsdict`), the widgets, InfoPlist, the friends' push texts, and the
food names and words. English is the source. The words below reuse the
Japanese site (musq.app/ja, `musq-site/ja/`) wherever it already chose one,
so the app and the site say the same thing.

The 183 muscle and equipment names of the data, in their three casings, are in
`ja_names.json` (merged as they are; not batched). The batches and the check
are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang ja OUT.json BATCH.json`.

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased, transliterated into
   katakana or changed. A Japanese particle after one is fine, as the site
   writes it: "Barbell Bench Pressのやり方", "Back Squatで", "Pull-Upを3セット".
   No space between the name and the Japanese around it. A lower-case movement
   word in running English is not a name and is translated ("keep the squat
   upright" → "スクワット中は上体を起こしたまま").
2. **Muscles**: anatomical names in coaching text ("大臀筋", "広背筋",
   "脊柱起立筋"); the short labels below for muscle groups and parts (chips,
   map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   full-width colon or in a list, never worked into the grammar (no を/が/は
   on them): "回復中：胸、背中", "今日：胸、腹筋・体幹。始めましょう！",
   "Alexも今日トレーニング中：脚". Not "胸が回復中です", not "Alexが今日
   脚を鍛えました".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ, Premium, Pro, in Latin letters, with a
   particle glued on where the sentence needs one ("MUSQは", "Proで",
   "Premiumに").
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set. Japanese word order is not English order (the verb
   comes last, "of" turns round), so **number them** when their order
   changes (`%2$lldセット中%1$lldセット`). `%%` only where the English has it.
   Keep U+00A0 (no-break space) between a number and its unit symbol,
   `**bold**` pairs, line breaks, `{parts}`-style placeholders, and `%@ + %@`
   exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an
   error past it: the text truncates) and `target` (aim for it). Both count
   Latin characters; **a Japanese character (kanji, hiragana, katakana,
   full-width punctuation) is about 1.8 of them** (11.08 pt against about
   6.2 pt at 12 pt semibold), and the checker counts it so
   (`LANGS['ja']['wide']`): a `max` of 12 holds about 6 characters, 18 about
   10. Pills also give `budget.ja_one_line` and `budget.ja_shrunk`: the
   characters that fit one line at 12 pt and shrunk to 10.5 pt.

## Japanese style

The Japanese of a good Japanese fitness app: plain, warm, polite, short.

- **Register by kind** (the site's pages are the model):

  | Kind | Form | Example |
  |---|---|---|
  | UI sentences, hints, FAQ, permission prompts | です・ます | 「食事を記録すると、カロリーが表示されます。」 |
  | Encouragement, advice | 〜しましょう | 「呼吸を止めないようにしましょう。」 |
  | A step the member must take in iOS or the app | 〜してください (sparingly) | 「設定で通知を許可してください。」 |
  | Setup steps, "Do this instead", correct cues and notes | 〜します (as the site's steps) | 「肩幅より少し広めにバーを握ります。」 |
  | Common mistakes (cue-mistake, mistake notes) | plain form, a description, 。 at the end | 「膝が内側に入る。」 |
  | Mistake badges (UPPER CASE -ING) | short plain phrase, no 。 | 「首の後ろに引く」「上体を反らす」 |
  | Pills, cue labels | short noun-ending or dictionary-form phrase, no 。 | 「背中をまっすぐ」「肘を固定」「膝を軽く曲げる」 |
  | Cue titles | noun phrase, as the site | 「バーの軌道」「肘の位置」 |
  | Buttons, tabs, chips | short nouns | 保存, 完了, 編集, 追加, 削除, 記録 |
  | Eyebrows (UPPER CASE English) | plain short Japanese (no case) | 「よくある間違い」「セットアップ」 |
  | Confirm-dialog titles | question in です・ます | 「%@を削除しますか？」 |
  | Notifications | short です・ます or a friendly plain line | 「トレーニングの時間です！💪」 |

- **No "you"**: leave the subject out, as Japanese does ("食事を記録しましょう",
  not "あなたの食事を記録しましょう"). Never **あなた**, 君, お客様 or ユーザー
  in running copy. "Your X" is nothing in sentences ("目標に近づいています")
  and only an established label word where a label needs an owner:
  マイページ, マイメニュー. "You and %@" → "%@と一緒に" or a label form.
- **Mistakes describe what the model shows** ("腰が丸まる。", "肘が開いて肩の
  前側に負担がかかる。"), as the site's よくある間違い. Never advice: "〜しない
  でください" and "〜しないようにしましょう" are wrong there. One form inside a
  lift's cues.
- **Buttons are nouns** (Apple's Japanese style): 保存, 完了, 編集, 追加,
  削除, キャンセル, 共有, 開始, 次へ, 続ける, 閉じる, 戻る, 再試行. "Get Pro" →
  "Proを始める", "Log meal" → "食事を記録".
- **No spaces between Japanese words**, and none between Japanese and a Latin
  word, a number or a placeholder: "MUSQアプリ", "iPhoneで", "%@を削除",
  "3セット", "Barbell Bench Pressのやり方". Spaces stay only where the English
  puts one before a unit symbol (2.5 kg, 120 kcal, 500 ml; U+00A0 where the
  English has it), around × and · separators as in the English ("3 × 10",
  "ダンベル · 初級"), and before an emoji.
- **Punctuation**: full width after Japanese: 、。「」『』（）！？：
  - Quotes: English “ ” → 「」 (nested 『』). Example phrases too: 「500 ml」.
  - Colon in a label: full-width ： ("回復中：胸、背中").
  - Lists inside a sentence: 、 ("胸、背中、腕"). A compound label of two
    groups: ・ ("腹筋・体幹", as the site's "お尻・股関節"). Separators the
    English draws (" · ", "›", "→", "—", "…") stay as they are.
  - Ranges: 〜 (wave dash, as the site: "3〜5セット", "8〜12回", "2〜3分"),
    or the English en dash.
  - **"~" meaning "about" is 約**, never a bare 〜: "~500 kcal" → "約500 kcal"
    ("〜500 kcal" reads as "up to 500"; the Korean round's lesson).
  - Parentheses: full-width （） in Japanese text; around a Latin-only aside
    the English （） or () both read.
  - No ¿ ¡, no Korean Hangul, no Simplified Chinese characters.
- **Numbers**: ASCII digits (never full-width １２３), decimal point (2.5 kg,
  BMI 18.5〜24.9), thousands comma (10,000歩, 10,000 kcal), percent glued
  (25%). Numbers the app formats at run time (`%@` from a formatter, `%lld`)
  follow the Japanese locale by themselves: leave the placeholder as it is.
- **Counters glued after the number**: セット, 回 (reps and times), 日, 週,
  か月 (never ヶ月 or カ月), 分, 秒, 時間, 杯, 個, 本, 枚, 歩, 人, 種目,
  レッスン, 件 ("週3回", "%lld日連続", "%lldセット", "%lld歩", "%lld種目").
- **Units as in English**: kg, lb, g, cm, m, km, mi, ml, L, kcal, h, min, s,
  °, with the English space or U+00A0 before them. Where the English writes
  a word (minutes, hours, seconds, steps, reps) write the Japanese counter
  glued on: "30分", "2時間", "45秒", "10,000歩", "10回".
- **Katakana loanwords, one spelling each**: トレーニング, ウォームアップ,
  クールダウン, ストレッチ, フォーム, セットアップ, ウエイト (never ウェイト),
  ダンベル, バーベル, ケトルベル, プレート, グリップ, ニュートラル, ロックアウト,
  ボリューム, テンポ, プリセット, セッション, スキャン, サインイン, プロフィール,
  フレンド, ハムストリングス (with ス), ローラー, スライダー (long vowel ー at
  the end, as Apple and the site write). **ロウ = row, ロー = low**, as the
  site ("ロウの軌道", "ローバー", "ロー・トゥ・ハイ"). Common gym compounds
  are one word with no ・ ("ベンチプレス", "ラットプルダウン",
  "ヒップスラスト"); ・ only to split a long unfamiliar run.
- **Kanji and kana**: 肘, 膝, 肩甲骨, 骨盤, 股関節 (kanji, as the site);
  かかと, つま先, お尻, おへそ (kana); **背すじ** for the line of the back
  (背筋 reads as せきん, the back muscles); ご飯 and 卵 in food copy.
- **No translationese**:
  - no 「〜することができます」 chains: "〜できます", or just the verb;
  - no needless の chains ("あなたのトレーニングの目標の" → "トレーニングの目標");
  - no 彼, 彼女, それ, それら for "he", "she", "it", "they": repeat the noun
    or leave it out; a friend is named;
  - no 〜たち / 〜ら / 各 plurals ("筋肉たち", "セットら"): Japanese leaves the
    plural implicit;
  - no 〜によって passives where an active verb reads ("MUSQによって計算されます"
    → "MUSQが計算します");
  - no 〜を持っている for "have" ("筋肉を持つ" → "筋肉がある");
  - no 「〜に関して」 where a particle does; no 「〜という」 filler.
- **No letter case.** UPPER CASE English (eyebrows, badges, "COMMON
  MISTAKE") is plain Japanese ("よくある間違い"). Latin words that stay
  (MUSQ, iPhone, kg) keep their own case.
- **Placeholders**: Japanese particles never change with the word before
  them, so any particle may follow `%@` ("%@を削除", "%@で", "%@まで").
  **A device** ("this %@" = iPhone or iPad): "この%@で", "%@上で". **A time**:
  "%@に", "%@まで", "%@より前に". **A weekday** (`weekday(.wide)`,
  "水曜日"): "%@に", "%@は". **A muscle group or split day**: a label (rule 3).
- **VoiceOver strings**: full words, read aloud naturally, no symbols that
  read badly ("3×10" → "10回を3セット").

## Plural forms (one form)

Japanese has **one plural form, "other"**. Write only "other" in every String
Catalog plural, widget plural, Foundations count key and food size word; a
"one" (or any other form) is an error in the checker. The one wording reads
for 0, 1 and any number:

- The number and its counter carry the count: "%lldセット", "%lld日連続",
  "%lld歩", "残り%lld個". No plural word.
- Where the English changes the sentence for 1 ("1 day left" / "%lld days
  left"), one Japanese sentence covers both: "残り%lld日です".
- A count that can be 0 reads fine with a counter ("0セット", "残りのスキャン：
  0回"); a label form is clearer where the English is a sentence about a total
  ("今日の残りの分析：%lld回").
- Food size words follow the number with a space ("2 個", "1 杯": the app
  writes a space, a known limit for CJK counters); write the counter alone.

## iOS and Apple names

Apple's own Japanese names, as iOS shows them. Checked on 2026-12-18 (sources
at the end of this file).

| English | ja |
|---|---|
| Settings (iOS) | 設定 ("iOSの設定" where it could be read as MUSQ's) |
| Settings › MUSQ | 設定 › MUSQ |
| the Health app; Apple Health (the integration) | ヘルスケア ("ヘルスケアApp" in a sentence: "ヘルスケアAppで許可してください"; a row or note title "Apple Health" → ヘルスケア) |
| Apple Watch, Watch | Apple Watch (in full where the English says Watch) |
| iPhone, iPad, App Store, Siri | kept |
| Apple Account | Apple Account (Apple Japan keeps it in English) |
| Sign in with Apple | Appleでサインイン |
| sign in / sign out | サインイン / サインアウト |
| Restore Purchases | 購入を復元 |
| subscription; manage subscription | サブスクリプション; サブスクリプションを管理 |
| Photos (app), Camera | 「写真」App ("「写真」Appに保存"), カメラ |
| Fitness (iPhone app), Activity (Watch app) | フィットネス, アクティビティ |
| Move / Exercise / Stand rings | ムーブ / エクササイズ / スタンド (only where the app shows Apple's rings) |
| Active energy | アクティブエネルギー |
| Lock Screen; Home Screen | ロック画面; ホーム画面 |
| Live Activities | ライブアクティビティ |
| Notifications; Allow Notifications | 通知; 通知を許可 |
| Focus | 集中モード |
| Dictation; microphone; speech recognition | 音声入力; マイク; 音声認識 |
| Delete (button) | 削除 ("%@を削除しますか？" as a title) |
| Done (button closing a sheet) | 完了 |
| Cancel; Edit; Save; Share | キャンセル; 編集; 保存; 共有 |
| Sleep stages Awake / REM / Core / Deep | 覚醒 / レム睡眠 / コア睡眠 / 深い睡眠 (the ヘルスケア App's names) |
| double-tap (VoiceOver) | ダブルタップ |

## Tabs, features and brands

| English | ja |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs: tab.*) | 今日 · 筋トレ · 種目 · 進捗 · マイページ (at 10 pt: 18–46 pt, inside the 54 pt glyph width) |
| Friends (tab.friends, the feature) | フレンド |
| the Today tab in a sentence | 「今日」タブ ("「今日」タブに表示"; a bare 今日 reads as "today") |
| Scan (tab button: scan a meal) | スキャン |
| Log (tab button: log food by words) | 記録 |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | Proを始める / Premiumを始める |
| Free (the free plan) | 無料 |
| free trial | 無料トライアル |
| subscription; subscribe; yearly / monthly | サブスクリプション; 登録する; 年額 / 月額 |
| %@/year, %@/month | %@/年, %@/月 |
| Renews at %@ a year / a month | 年額%@で自動更新 / 月額%@で自動更新 |
| AI, AI coach | AI, AIコーチ |
| Ask MUSQ (the chat) | MUSQに質問 |
| meal scan; scan a meal; a scan (one use) | 食事スキャン; 食事をスキャンする; スキャン1回 |
| Read this meal (button); read (the AI reads the photo) | この食事を分析; 分析する |
| Quick log | クイック記録 |
| My meals (saved meals) | マイメニュー |
| food table (MUSQ's food list) | 食品リスト |
| Goal (what the member aims for; the Goal page) | 目標; 目標ページ |
| goal photo | 目標写真 |
| goal, target (a number: steps, protein, weekly sets) | 目標 ("歩数の目標", "たんぱく質の目標") |
| Aim for %lld g | 目標：%lld g |
| Balance (Eat · Sleep · Train) | バランス（食事 · 睡眠 · 運動） |
| Strong · On track · Building · Getting going (Balance words) | 絶好調 · 順調 · 向上中 · これから |
| Needs attention | 要改善 |
| Check in (Balance); a check-in; Sunday check-in (Goal) | チェックイン; チェックイン; 日曜チェックイン |
| Your journey | 体づくりの歩み |
| Foundations (the x-ray course); lesson | 基礎コース ("基礎" where short); レッスン |
| training tips | トレーニングのヒント |
| key tips (what is free) | 重要なヒント |
| x-ray, in x-ray | X線 ("X線セットアップデモ", as the site) |
| cue (tip on the model); FORM CUES | ポイント ("フォームのポイント", as the site); フォームのポイント |
| pill (label on the model) | ラベル |
| common mistake; COMMON MISTAKE | よくある間違い (as the site) |
| Do this instead; Why it matters | 正しいやり方; 重要な理由 (as the site) |
| ghost (the mistake drawn on the model) | ゴースト (as the site) |
| the model, the 3D model (the figure) | モデル, 3Dモデル (as the site: "モデルを回し", "同じ3Dモデル") |
| X-ray model (VoiceOver); MODEL FAILED TO LOAD | X線モデル; 3Dモデルを読み込めませんでした |
| NO MODEL YET; MODEL ONLY · NO COACHING YET | 3Dはまだありません; 3Dのみ · ポイントは準備中 |
| Setup (tab, drawer, eyebrow) | セットアップ (as the site) |
| cheer (friends: button, verb); a cheer; Cheers (setting) | 応援する; 応援; 応援 |
| nudge (friends) | つつく |
| nudge (a reminder notification) | 通知 |
| friend code; friend profile | フレンドコード; フレンド用プロフィール |
| feed | フィード |
| streak | 連続記録 ("%lld日連続") |
| due | 予定 ("今日の予定") |
| so far | これまで |
| typed in by hand | 手入力 |
| within 24 hours | 24時間以内 |
| your OK; the doctor's OK | 同意; 医師の許可 |
| score (a pillar's or Balance's 0–100 number) | スコア ("食事スコア %lld", "スコアなし"); "not a medical score" → "医学的なスコアではありません" |
| … is paused for now. Try again later. | …は現在一時停止しています。しばらくしてからもう一度お試しください。 |
| Sign in to … (generic) | サインインすると…できます ("サインインするとフレンド機能を使えます") |
| worked out on the device and never saved | デバイス上で計算され、保存されません |
| %@ + %lld more | %@ほか%lld品 |
| About right (eating against the plan) | プランどおり ("プランより遅い / 速い", "プランから20%以上"; 計画する stays for the verb "plan") |
| progress chart | 進捗グラフ |
| history (an exercise's) | 履歴 |
| round (of a split) | ラウンド |
| Teal (colour option) | 青緑 |
| a Foundations line whose English is a pill's | the pill's words |
| muscle group; group (Train cards, presets, recovery colours) | 部位 ("部位ごとにプリセット2と3", "鍛えた部位：%@"; as the site's 全部位) |
| Recomp | 体組成改善 ("体組成改善：%@") |
| Finish your plan | プランを完成させる (button "プランを完成"; hints name the button: "プランを完成させると…") |
| daily activity (onboarding, the calorie plan) | 1日の活動量 |
| last night (sleep) | 昨夜 |
| wind-down (reminder, notification) | 就寝準備 ("就寝準備のリマインダー", "そろそろ就寝準備の時間です") |
| Drag to turn · pinch to zoom (VoiceOver) | ドラッグで回転 · ピンチで拡大 (as the site's "ドラッグで回転") |
| Connect (Apple Health); Connected / Not connected | 連携 ("ヘルスケアと連携すると…"); 連携済み / 未連携. "Check your connection" (the network) stays 接続 |
| cancel (a subscription); until cancelled; Cancel anytime | 解約 ("解約するまで自動更新", "いつでも解約できます"); Apple's button stays 「サブスクリプションをキャンセル」; the Cancel button and a timer stay キャンセル |
| Hold (stretch type); Hold %lld s; hold times; Longest hold | キープ ("%lld秒キープ", "キープ時間", "最長キープ"); 保持 only for keeping data |
| recovery estimates | 回復の目安 |
| trend (weight, body measures) | 推移 ("Trending up / down." stays 上昇傾向です / 下降傾向です) |
| the quick log's Walk tile, named in a sentence | 「歩行」 (the tile's own word) |

## Training terms

| English | ja |
|---|---|
| set, sets | セット ("3セット", "3 × 10" stays) |
| rep, reps | 回 after a number ("10回"); レップ as a noun ("毎レップ", "レップ数", "1レップ目", as the site) |
| warm-up; warm-up set | ウォームアップ; ウォームアップセット |
| cool-down | クールダウン |
| rest (between sets); rest day; rest timer | 休憩 (as the site); 休養日; 休憩タイマー |
| workout; training | トレーニング ("今日のトレーニング", "トレーニング記録"); a workout Apple's ヘルスケア records → ワークアウト |
| session | セッション |
| split (training split) | 分割法 |
| preset; Preset 2 | プリセット; プリセット2 |
| plan (training plan; calorie plan; subscription) | プラン (as the site's 週間プラン; "カロリープラン"; "料金プラン" where it must be clear) |
| on course | 順調 |
| personal record; PR (tag) | 自己ベスト; 自己ベスト ("ベスト" where the tag has no room). Never a bare "PR": in Japanese it reads as publicity |
| New PR! | 自己ベスト更新！ |
| volume (weight × reps) | ボリューム |
| tempo; pace | テンポ (as the site's cue title); ペース ("一定のペースで") |
| effective sets | 有効セット |
| deload | ディロード週 |
| 1RM, RIR, RPE | kept |
| form, technique | フォーム (as the site), テクニック |
| range of motion, full range | 可動域 (as the site), 全可動域 |
| lockout; lock out | ロックアウト (as the site; pill "Lock out overhead" → 頭上でロックアウト); 伸ばしきる ("肘を伸ばしきります", "Arms locked out" → 腕を伸ばしきる) |
| eccentric / concentric | 下ろす局面 / 上げる局面 (エキセントリック / コンセントリック where the English is technical); cue title The Negative → ネガティブ (as the site) |
| pause | 停止 ("1秒停止"; every pill: "トップで停止", "パラレルで停止", "停止してゆっくり下ろす"); sentences may say 一時停止 / 止める; the Pause Squat's still hold is 静止 |
| momentum, swing | 反動 ("反動を使わずに", "体の反動", "反動でレップを終える", as the site); 勢い only for travelling forward (lunges) and a whipped turn |
| brace (the core) | 腹圧をかける (setups and pills, as the site's "大きく息を吸って腹圧をかけ"; "Ribs down, braced" → 肋骨を下げ腹圧をかける); 体幹に力を入れる in comparisons; brace the abs → 腹筋に力を入れる |
| squeeze (glutes; at the top) | お尻を締める; 収縮 ("トップでの収縮", as the site) |
| neutral spine / grip | 背骨をニュートラルに / ニュートラルグリップ |
| hip hinge; hinge at the hips | ヒップヒンジ (as the site); "股関節から上体を前に倒します" |
| hips | お尻 (moving back, sitting down, sagging, rising: "お尻を後ろに引く", "お尻が下がる"); 骨盤 (level, square, rotation, one side dropping: "骨盤を水平に"); 股関節 (the joint: hinge, extension, "hips through" → "股関節を伸ばしきる") |
| hip-width; shoulder-width | 腰幅; 肩幅 (as the site; "about" → "腰幅くらい") |
| shoulder blades, scapula | 肩甲骨 (as the site) |
| retract / depress / protract / elevate (scapula) | 寄せる / 下げる / 開く / すくめる ("肩甲骨を寄せて下げる", as the site) |
| shrug; no shrug | すくめる; 肩をすくめない |
| pinch (the shoulder blades); impingement | 寄せる; 挟み込み (肩の挟み込み) |
| torso; upper body; trunk (bracing) | 胴体 (cue titles: 胴体の姿勢, 胴体の角度, as the site); 上体 (leaning, raising, held vertical, still or square: "上体を起こす", "上体を前に倒す", "上体を垂直に", "上体は固定"); 体幹 (the core: bracing, rotation, anti-rotation) |
| lower back; upper back; mid-back | 腰; 上背部 (as the site); 背中の中部 |
| chest up, proud chest | 胸を張る (as the site) |
| flat back | 背中をまっすぐ (pill "背中をまっすぐ"; never 平らな背中) |
| square (hips, shoulders, chest) | 正面に向ける, 水平に ("骨盤を正面に", "肩を水平に") |
| knees caving in | 膝が内側に入る (as the site) |
| knees out | 膝を外に押し出す (as the site) |
| heel, toes, mid-foot, balls of the feet | かかと, つま先, 足の中央 (as the site), 母指球 |
| front heel / back heel | 前足のかかと / 後ろ足のかかと |
| overhand / underhand / neutral / mixed / hook grip | 順手 / 逆手 / ニュートラルグリップ / オルタネイトグリップ / フックグリップ |
| grip (the hold); grip strength | グリップ (as the site); 握力 |
| unrack / rerack | ラックから外す / ラックに戻す (as the site) |
| stabilizers | 安定筋 |
| primary / secondary (muscle) | メイン / サブ (as the site) |
| HIGH / MODERATE / LOW ACTIVATION | 筋活動：高 / 筋活動：中 / 筋活動：低 (as the site's 推定の筋活動) |
| Muscles Worked | 鍛えられる筋肉 (as the site) |
| variation; stance (the picker) | バリエーション; スタンス |
| working arm / leg / elbow / shoulder / foot / knee | 動かす側の腕 / 脚 / 肘 / 肩 / 足 / 膝 (pills: 動かす腕) |
| lean back (pills: No leaning back, slight lean back) | 上体を後ろに倒す ("上体を反らさない", "少し後ろに倒す") |
| spine long; stand tall | 背すじを伸ばす |
| X Path (cue title) | Xの軌道 ("バーの軌道", "肘の軌道", as the site) |
| arc | 弧 ("フライの弧", as the site); path stays 軌道 |
| at the bottom; out of the bottom | ボトム ("ボトムで", "ボトムから", as the site); "the lowest point of your rep" → 一番低い位置. 床 only for the floor |
| at the top | トップ ("トップで", "トップのロックアウト", as the site) |
| arch the (lower) back (a mistake) | 腰を反らす / 腰が反る (badge "腰が反る"); with lean back: "上体を後ろに倒して腰を反らす"; a held arch (bench set-up) stays アーチ ("背中のアーチ", as the site) |
| under control; controlled (pull, press, return); Control (cue title) | コントロールしながら (sentences, comparisons and their titles); pills take the short コントロールして ("コントロールして下ろす"); "コントロール", "体のコントロール", "胴体のコントロール" (as the site); reset between reps → "姿勢を整え直します" |
| palms (facing) in | 手のひらを向かい合わせに (two hands facing each other); 手のひらを体に向ける (one hand, arms at the sides) |
| forearms (planks, rollouts) | 前腕 ("前腕をついて"; never 腕の下) |
| stretch, stretched position (cue titles, pills) | ストレッチ ("ボトムでストレッチ", "ストレッチポジション") |
| rack position; front rack; front (squat, raise) | ラックポジション; フロントラック; フロント |
| Knee Alignment (cue title) | 膝のアライメント (as the site) |
| Short, even steps | 小さく均等な歩幅 |
| elbows pinned to your sides (pill) | 肘を脇に固定 |
| to straight arms (pill) | 腕が伸びるまで (押す / 下ろす) |
| feet flat (planted) | 足裏全体を床につける (as the site's "足裏全体で"; never 平らに) |
| pull the slack out of the bar | バーを軽く引いて遊びをなくす |
| lower leg | すね / ふくらはぎ (as the English means the front or the back) |
| strict (press, raise) | 反動を使わずに |
| hold (a static hold: plank, calf raise hold, Pallof press) | キープ ("キープ中", "上げてキープ", "キープの高さ", "押し出しとキープ") |
| still (a body part, pills) | 固定 ("肘は固定", "膝は固定", "上体は固定") or 動かさない; a whole-body hold stays 静止 ("ぶら下がり静止", "2〜3秒静止") |
| tension (on a muscle) | 負荷 ("負荷がかかり続ける", "負荷が抜ける"); never 張力 |
| lever | てこ (a moment arm: "腕が硬いてこになり"); レバー (a machine's lever arm: "レバーが回り") |
| elbows tucked (in) | 肘を脇に締める (pills; "肘は肋骨に締める"); mistake badge ELBOWS TUCKED (IN) → 肘が脇に締まる |
| push (drive) the floor away | 床を押し離す ("Push the floor to stand up" → 床を押して立ち上がる) |
| front shoulder(s) (in a sentence) | 肩の前側 (as the site) |
| belly, stomach (row to the belly) | お腹 (as the site; never おなか) |
| handle (a dumbbell's); switch hands | ハンドル; 持ち替える |
| spellings | 一緒, 脇の下, 膝立ち, 揃える, 一番 (kanji); あご, ひざまずく (kana) |

Movement words (when they are not an exercise's name), as Japanese gyms say
them: squat → スクワット, deadlift → デッドリフト, Romanian deadlift →
ルーマニアンデッドリフト, lunge → ランジ, plank → プランク, push-up → 腕立て
伏せ (プッシュアップ in a lift-type list), pull-up → 懸垂, chin-up → 逆手
懸垂 (チンアップ), dip → ディップス, row → ロウ, bench press → ベンチプレス,
overhead press → オーバーヘッドプレス, press (generic) → プレス, 押す, curl →
カール, leg curl → レッグカール, leg extension → レッグエクステンション, fly →
フライ, raise → レイズ (lateral raise → サイドレイズ), pulldown → プルダウン
(lat pulldown → ラットプルダウン), pushdown → プッシュダウン, skull crusher →
スカルクラッシャー, shrug → シュラッグ, carry → キャリー (farmer's carry →
ファーマーズキャリー), extension → エクステンション, kickback → キックバック,
hip thrust → ヒップスラスト, bridge → ブリッジ, step-up → ステップアップ,
crunch → クランチ, face pull → フェイスプル, good morning → グッドモーニング,
pulse → パルス (never 脈拍). Push → プッシュ (split) / 押す; pull → プル /
引く.

### Cue titles (the site's, `musq-site/ja/exercises/*`)

One English title, one Japanese title. The site's pages give these:

| English | ja | English | ja |
|---|---|---|---|
| Bar Path | バーの軌道 | Bar Position | バーの位置 |
| Press Path | プレスの軌道 | Row Path | ロウの軌道 |
| Elbow Path / Hand Path / Arm Path | 肘の軌道 / 手の軌道 / 腕の軌道 | Fly Arc | フライの弧 |
| Elbow Position / Angle / Height / Bend | 肘の位置 / 角度 / 高さ / 曲げ | Elbow Checkpoint | 肘のチェックポイント |
| Scapular Position; Shoulder Blades | 肩甲骨の位置; 肩甲骨 | Shoulder Position | 肩の位置 |
| Grip; Grip & Lats; Grip & Shoulder Blades | グリップ; グリップと広背筋; グリップと肩甲骨 | Grip and Wrist(s); Grip & Forearms | グリップと手首; グリップと前腕 |
| Wrist Stacking | 手首の重ね方 | Range of Motion | 可動域 |
| Torso Position / Angle / Control | 胴体の姿勢 / 胴体の角度 / 胴体のコントロール | Trunk Control | 体幹のコントロール |
| Core Bracing; Trunk Bracing; Bracing | 体幹の固定; 体幹のブレーシング; 腹圧 | Upper Body | 上半身 |
| Knee Tracking; Front Knee Tracking | 膝の向き; 前膝の向き | Knee Alignment; Knee Angle | 膝のアライメント; 膝の角度 |
| Hip Hinge; Hip Extension; Hip Position | ヒップヒンジ; 股関節伸展; 腰の位置 | Pelvic Tilt | 骨盤の傾き |
| Spine Position; Back Position | 背骨の位置; 背中の位置 | Head Position | 頭の位置 |
| Leg Drive; Foot Drive; Forward Drive | 脚の押し; 足で床を押す; 前への押し出し | Leg Position | 脚の位置 |
| Foot Position / Placement / Setup; Feet | 足の位置 / 足の置き方 / 足のセットアップ; 足 | Stance; Base; Base Position | スタンス; 土台; 基本ポジション |
| Depth; Squat Depth; Full Depth | 深さ; スクワットの深さ; フルデプス | Step Length | 歩幅 |
| Body Swing | 体の反動 | Body Line; Body Position; Body Control | 体のライン; 体のポジション; 体のコントロール |
| Control; Controlled Balance | コントロール; バランスのコントロール | Tempo; The Negative | テンポ; ネガティブ |
| Top Squeeze; Top Lockout | トップでの収縮; トップのロックアウト | External Rotation | 外旋 |
| Pull Target | 引く位置 | Pad Position | パッドの位置 |
| Upper Arm Position | 上腕の位置 | Hand Position | 手の位置 |
| Bench Contact | ベンチとの接地 | Load Position | 重りの位置 |
| Goblet Hold | ゴブレットの持ち方 | Hang | ぶら下がり |
| Rope Split | ロープを開く | Arm Angle | 腕の角度 |

A title the site lacks takes the same shape: the thing, の, the aspect
("ケーブルの軌道", "シートの調整"), at most 30 Latin wide (about 16
characters: the よくある間違い banner fits it).

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never "柔らかい膝", "ソフトな肘", "膝をゆるめる".

| English | ja |
|---|---|
| soft knees, knees unlocked (sentence) | 膝を軽く曲げます, 膝をロックしません |
| Knees soft (pill) | 膝を軽く曲げる |
| Soft knees, fixed | 膝を軽く曲げて固定 |
| soft elbows (sentence) | 肘を軽く曲げたまま |
| Soft, fixed elbow(s) (pill) | 肘を軽く曲げて固定 |
| Arms long, elbows soft | 腕を伸ばし、肘は軽く曲げる |
| the elbows soften / knees soften into a bend | 肘が少し曲がり / 膝が曲がって |
| arms long, legs long | 腕を伸ばして, 脚を伸ばして (never 長い腕) |
| tall (stand tall, sit tall, stay tall) | 背すじを伸ばして (pill "背すじを伸ばす") |

## Muscles

**The 12 muscle groups** (labels, Train and Progress; the site's library
categories where it has them):

| English | ja | English | ja |
|---|---|---|---|
| Chest | 胸 | Abs & Core | 腹筋・体幹 |
| Back | 背中 | Glutes | お尻 |
| Shoulders | 肩 | Quads | 大腿四頭筋 |
| Biceps | 上腕二頭筋 | Hamstrings | ハムストリングス |
| Triceps | 上腕三頭筋 | Calves | ふくらはぎ |
| Forearms | 前腕 | Adductors | 内転筋 |

"Abs" next to one other group (muscleGroup.abs.pair) → "腹筋". In a
sentence: お尻 (臀筋 in a muscle list), 太ももの前側 (大腿四頭筋), 太ももの
裏側 (ハムストリングス).

**Library filter** (the site's categories): All → すべて; Chest → 胸; Back →
背中; Shoulders → 肩; Arms → 腕; Legs → 脚; Core → 腹筋 (as the site).

**Muscle parts** (labels): Front delts → 三角筋前部; Side delts → 三角筋中部;
Rear delts → 三角筋後部; Lats → 広背筋; Upper back → 上背部; Lower back →
腰; Traps → 僧帽筋; Obliques → 腹斜筋.

**Body parts of friends' workouts** (also the push texts; the push parts are
copied from these keys): bodyPart.chest … bodyPart.all: 胸, 背中, 肩, 腕,
脚, 腹筋, 全身. bodyPart.label.*: the same words (Japanese has no case).

**Anatomical names** (coaching text, Muscles Worked; all casings in
`ja_names.json`; the site's 鍛えられる筋肉 words first):

| English | ja | English | ja |
|---|---|---|---|
| Pectoralis Major | 大胸筋 | Upper / Middle / Lower Pectoralis | 大胸筋上部 / 中部 / 下部 |
| pectoralis minor | 小胸筋 | Serratus Anterior | 前鋸筋 |
| Anterior / Lateral / Posterior Deltoid | 三角筋前部 / 中部 / 後部 | Rotator Cuff | 回旋筋腱板 (as the site; the gym word ローテーターカフ is not used, one term) |
| Supraspinatus / Infraspinatus / Subscapularis | 棘上筋 / 棘下筋 / 肩甲下筋 | Teres Major / Minor | 大円筋 / 小円筋 |
| Latissimus Dorsi | 広背筋 | Rhomboids | 菱形筋 |
| Trapezius; Upper / Middle / Lower Trapezius | 僧帽筋; 僧帽筋上部 / 中部 / 下部 | Levator Scapulae | 肩甲挙筋 |
| Erector Spinae | 脊柱起立筋 | quadratus lumborum | 腰方形筋 |
| Biceps Brachii | 上腕二頭筋 | Triceps Brachii; long head | 上腕三頭筋; 上腕三頭筋長頭 |
| Brachialis | 上腕筋 | Brachioradialis | 腕橈骨筋 |
| Forearm / Wrist / Finger Flexors | 前腕屈筋群 / 手首の屈筋群 / 手指屈筋群 | Forearm / Wrist Extensors; Extensor Digitorum | 前腕伸筋群 / 手首の伸筋群; 総指伸筋 |
| Flexor Digitorum Superficialis / Profundus | 浅指屈筋 / 深指屈筋 | Flexor Pollicis Longus | 長母指屈筋 |
| flexor / extensor carpi radialis | 橈側手根屈筋 / 橈側手根伸筋 | pronator teres; supinator | 円回内筋; 回外筋 |
| Rectus Abdominis | 腹直筋 | Transverse Abdominis | 腹横筋 |
| Obliques | 腹斜筋 | Hip Flexors | 股関節屈筋群 (as the site) |
| Gluteus Maximus / Medius / Minimus | 大臀筋 / 中臀筋 / 小臀筋 | deep hip rotators | 深層外旋六筋 |
| Quadriceps; rectus femoris | 大腿四頭筋; 大腿直筋 | Hamstrings | ハムストリングス |
| Adductors; Adductor Magnus / Longus | 内転筋; 大内転筋 / 長内転筋 | gracilis; pectineus | 薄筋; 恥骨筋 |
| Gastrocnemius | 腓腹筋 | Soleus | ヒラメ筋 |
| Tibialis Anterior / Posterior | 前脛骨筋 / 後脛骨筋 | Fibularis Longus; peroneals | 長腓骨筋; 腓骨筋群 |
| toe flexors / extensors | 足趾屈筋群 / 足趾伸筋群 | neck flexors; thumb flexors | 頸部屈筋群; 母指屈筋群 |
| standing-leg glutes / gluteus medius | 軸脚の臀筋 / 軸脚の中臀筋 | posterior chain | 体の背面の筋群 |

臀 or 殿: the owner's list writes **大臀筋, 中臀筋**, and the app follows it.
The site writes 大殿筋 (38 times) and 大臀筋 (3 times), 中殿筋 (3): a site
question, not the app's (FLAG in the round's README).

In prose, after the first anatomical mention, the gym words read better: 胸,
広背筋, 僧帽筋, 三角筋, 二頭筋, 三頭筋, お尻, ハムストリングス, 大腿四頭筋,
ふくらはぎ, 腹筋, 腹斜筋, 前腕. "core" is 体幹 (腹筋 as a library or split
label). Wrist is 手首, grip strength 握力.

## Equipment and the library

Tags under titles and in library rows are the names of `ja_names.json` (no
case; the site's tags): バーベル, ダンベル, ケーブル, マシン, 自重, ケトルベル,
ベンチ, バンド, プレート, EZバー, トラップバー, セーフティバー, ランドマイン,
バトルロープ, ベルト, ディップベルト, 縄跳び, メディシンボール, バランスボール,
プライオボックス, ローイングマシン, スレッド, スライダー, アブローラー,
リストローラー, タオル.

**BODYWEIGHT is 自重**: pull-ups, dips and back extensions carry it and still
need a bar, a bench or a pad. "No equipment" is "器具なし". Keep the two
apart.

In prose: バー, ダンベル, ケトルベル ("bell" alone is the kettlebell),
プレート (weight plate), ケーブルマシン ("ハイプーリー", "ロープーリー"),
ケーブル (the cable itself), ハンドル (handle; ケトルベルのハンドル too),
ロープ, ストレートバー, Vバー, ウエイトスタック (weight stack; never a bare
スタック), マシン, スミスマシン, フラット / インクライン / デクラインベンチ,
ラック, Jフック, セーフティピン (a rack's safety pins; セーフティバー is the
squat bar), パッド (arm, chest, thigh, knee, leg pad), 背もたれ (back pad, the
bench's and the machines'), フットプレート (footplate), 可動部 (the leg press
or hack squat carriage; never スレッド: スレッド is the push sled), シート
(seat), 回転軸 (machine pivot), マット (mat).

| English | ja |
|---|---|
| Equipment; My equipment | 器具 (as the site); 使える器具 |
| Beginner / Intermediate / Advanced | 初級 / 中級 / 上級 (as the site) |
| Stance (picker) | スタンス |
| Standard / Wide / Narrow / High / Low (stance options) | 標準 / 広め / 狭め / 高め / 低め |
| Staggered; Kneeling; Standing | 前後スタンス; 膝立ち; 立位 |
| Upright; Bent-Over; Side Lean; Forward Lean | 直立; ベントオーバー; 横に傾ける; 前傾 |
| High Bar / Low Bar | ハイバー / ローバー (as the site) |
| Rope; V-Bar | ロープ; Vバー |
| Do this instead | 正しいやり方 |
| Why it matters | 重要な理由 |
| pad; back pad; footrests; Support (cue title) | パッド ("腕はパッドの上", "肘がパッドから浮く"); 背もたれ; 足置き; 支え |
| mat | マット |
| mini band | ミニバンド |
| legs stacked (lying on the side) | 脚を重ねて |
| stirrup handle | あぶみ型ハンドル |
| the stacks (two weight stacks) | 2つのウエイトスタック |
| platform (leg press, hack squat, calf machines, belt squat, standing leg curl) | フットプレート ("フットプレートの中央", "かかとをフットプレートより下へ"); 台 for a step or block |
| box (step-ups, box jumps, box squats); box foot | ボックス; ボックス上の足 |
| two low pulleys | 2つのロープーリー ("lowest pulley" → 一番低いプーリー) |

Stance options are short words, not sentences about the reader. They sit in a
segmented control and must fit the item's `max` (10 Latin characters with
five options: about 5 characters).

## Splits

| English | ja |
|---|---|
| Full Body; Full Body A / B | 全身; 全身A / B |
| Upper / Lower; Upper, Lower A | 上半身 / 下半身; 上半身, 下半身A |
| Push / Pull / Legs; Push, Pull, Legs A | プッシュ / プル / 脚; プッシュ, プル, 脚A |
| Front / Back; Front, Back (split day) | 前面 / 背面 |
| Bro split | 部位別分割 |
| Chest, Back (bro split day), Shoulders, Arms | 胸, 背中, 肩, 腕 |
| Push day, Leg day, Upper day, Chest day | プッシュの日, 脚の日, 上半身の日, 胸の日 |
| Front day, Back day (Front / Back split) | 前面の日, 背面の日 |
| %@ day (a day the user named) | %@の日 |
| SPLIT | 分割法 |
| Start %@ (Today's session button) | 開始：%@ |

## Health and food

| English | ja |
|---|---|
| steps | 歩数; after a number 歩 ("%lld歩", "10,000歩", as ヘルスケア) |
| walk; log a walk | ウォーキング; ウォーキングを記録 |
| water; glass; bottle | 水分 ("水分を記録", "水分補給"); 杯; ボトル (counted 本) |
| sleep (noun); bedtime | 睡眠; 就寝時刻 |
| nights (counted) | 日 ("睡眠の記録：%lld日"; one counter for every sleep count) |
| calories, kcal | カロリー, kcal |
| macros; protein, carbs, fat, fiber | マクロ栄養素 (マクロ where a label is short); たんぱく質, 炭水化物, 脂質, 食物繊維 |
| meal; breakfast, lunch, dinner, snack | 食事; 朝食, 昼食, 夕食, 間食 |
| weight; weigh-in; body fat | 体重; 体重測定; 体脂肪 (体脂肪率 for the %) |
| BMI, BMR, TDEE | BMI, 基礎代謝（BMR）, TDEE (kept in Latin letters) |
| lose fat / build muscle / maintain; Stay fit | 脂肪を落とす / 筋肉を増やす / 維持; 健康維持 |
| In a cut / bulk | 減量中 / 増量中 |
| cardio ("150–300 minutes of cardio a week") | 有酸素運動 ("週150〜300分の有酸素運動") |
| How did you eat today? (check-in) | 今日の食事はどうでしたか？ |
| eating against your plan | プランに対する食事 |
| Steps during your logged MUSQ workouts don't count | MUSQで記録したトレーニング中の歩数はカウントされません |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in Japanese the
water and walk logs read digits and unit symbols only (ml, L, oz, km, mi,
min, h; no "杯", "歩" or "分"), and the food log reads the words of
FoodWords-ja. Write these exactly, with whole numbers, in 「」:

| English example | ja example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | 「500 ml」や「1 L」 |
| Say or type “2 glasses” | 「500 ml」のように話すか入力してください |
| “30 minutes” or “4,000 steps” (walk, not understood) | 「30 min」や「2 km」 |
| Say or type “walked 30 minutes” | 「30 min」のように話すか入力してください |
| “2 eggs and a bowl of rice” | 「卵2個とご飯1杯」 |
| 1 bowl of beef pho and 2 eggs (placeholder) | 牛丼1杯と卵2個 |
| chicken rice and iced tea (placeholder) | ご飯と味噌汁 |
| “phở bò” or “2 eggs”, “phở 450 kcal” | 「牛丼」や「卵2個」、「牛丼 450 kcal」 |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | 「500 ml」、「30 min」、「牛丼 650 kcal」 |
| “2 eggs, not 3” (fix for the AI) | 「卵は3個じゃなくて2個」 |
| “fried in butter” (note) | 「バターで焼いた」 |
| Beef pho, Chicken rice… (My meals name) | 牛丼、親子丼… |

The FoodWords-ja tests hold the food phrases above and these: "卵2個とご飯1杯"
(egg_boiled 2, vn.com_trang 1), "牛丼1杯と卵2個" (jp.gyudon 1, egg_boiled 2),
"ゆで卵2個" and "卵2個" (egg_boiled 2), "牛丼" (jp.gyudon 1), "親子丼"
(jp.oyakodon 1), "牛丼 450 kcal" and "牛丼 650 kcal" (jp.gyudon, kcal),
"ご飯と味噌汁" (vn.com_trang 1, jp.miso_soup 1), and the negation
"卵2個食べたけどご飯は食べなかった" (egg_boiled 2 only). "usual": ご飯 →
vn.com_trang, 卵 → egg_boiled, コーヒー → black_coffee. The food names hold
their words as words of their own (卵, ご飯, 牛丼, 親子丼, 味噌汁, バナナ, 牛乳,
オレンジジュース, コーヒー): give "ご飯" as an other name of the rice and "卵"
of the boiled egg ("白ご飯" or "ゆで卵" alone may not hand the bare word to the
segmenter).

FoodWords-ja: "headFirst" false (the food's word comes last: "ゆで卵",
"鶏の唐揚げ"), "segment" true (no spaces: runs of kanji and kana are split
into known words), "speechLocales" ["ja-JP"], "particles" [] (a Korean key).
The segmenter needs the short words listed: particles as fillers (を, は, が,
も), joiners in "and" (と, や, に), counters in "units" (個, つ, 本, 杯, 膳,
枚, 切れ, 皿, 人前, 缶, 箱, パック, 袋, 串, 巻, 大さじ, 小さじ; "杯" in bowl and
glass, "本" in fruit, roll, skewer, bottle and can), the Han digits 一 二 三
四 五 六 七 八 九 in "numbers" and 十 百 千 万 in "multipliers", 半分 in
"fractions", 半 in "halfAfter" ("1個半"), and "spellings" ごはん → ご飯, 御飯 →
ご飯, たまご → 卵, 玉子 → 卵. Food names: Japanese dishes in their usual
kanji and kana (親子丼, 牛丼, 味噌汁, 焼き鳥, おにぎり), foreign dishes in the
katakana Japanese menus use (フォー, ビビンバ, パエリア, タコス), no spaces, no
romanised words.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat ja: "胸、背中", "胸、背中、
腕"), its parts are the bodyPart.* values above, and its nudges are the
app's four nudge keys: "Time to train! 💪" → "トレーニングの時間です！💪",
"Drink some water 💧" → "水分補給しましょう 💧", "Log your meal 🍽️" →
"食事を記録しましょう 🍽️", "You've got this 🔥" → "きっとできます 🔥". The
start sentences put {parts} after a full-width colon, never with a particle:
"Training {parts} now." → "今トレーニング中：{parts}". The cheer: "Cheering
you on {emoji}" → "応援しています {emoji}".

## Same English, different meaning

| English | Where | ja |
|---|---|---|
| Back | muscle group (muscleGroup.back) | 背中 |
| Back | back button | 戻る |
| BACK / FRONT | body-map views | 背面 / 前面 |
| Back | split day of Front / Back | 背面 |
| Set | one set (noun, button "Set") | セット |
| set | a verb ("Set your training days") | 設定する, 決める |
| Done | habit grid: a day done | 完了 |
| Done | button closing a sheet | 完了 |
| Close | button | 閉じる |
| Close | eating check-in: nearly reached | あと少し |
| Log | button | 記録 |
| log | noun | 記録 |
| Light | model colour | ライトグレー |
| light | weight | 軽い |
| Free | price, plan | 無料 |
| free weights | equipment | フリーウエイト |
| Rest | between sets; the timer | 休憩 |
| Rest | a day without training | 休養日 |
| Ready / Almost ready / Partly ready / Recovering | recovery status | 回復済み / ほぼ回復 / 一部回復 / 回復中 |
| Ready | x-ray chip (set-up done) | 準備完了 |
| Lower / Push / Pull | split days | 下半身 / プッシュ / プル |
| lower / push / pull | verbs in cues | 下ろします / 押します / 引きます |
| plan | calorie plan; training plan; subscription | プラン |
| check in / check-in | Balance action; Goal page, weekly | チェックイン |
| nudge | friends | つつく |
| nudge | reminder notification | 通知 |
| Stance | the picker | スタンス |
| Start %@ | Today's session button ("Start Push day") | 開始：%@ |
| Goal / goal | the member's aim; a number to reach | 目標 |
| Showing up | Balance part | 継続 |
| Hit it / Close / Missed | eating check-in answers; Missed also a Journey day | 達成 / あと少し / 未達成 |
| About right / A bit off / Way off | eating against the plan | プランどおり / 少しずれた / 大きくずれた |
| KEY LIFTS | Progress › Strength | 主要種目 |
| Overview · Body · Strength | Progress tabs | 概要 · 体 · 筋力 |
| Body | goal photo picker (the build) | 体型 |
| Today | the tab; today | 「今日」タブ in a sentence; 今日 |
| Train | the tab; the Balance pillar, nudge and Journey action | 筋トレ; 運動 |
| Profile | the tab and its page; a friend's profile | マイページ; プロフィール |
| Exercise | an exercise (the library); Apple's Exercise ring | 種目; エクササイズ |
| History | an exercise's sets; weigh-ins | 履歴; 記録 |
| Support | help (Settings); cue title (pads) | サポート; 支え |

## Lessons from the Spanish, Portuguese and Korean rounds (2026-12-16, 12-17)

The Spanish reviewers fixed about 1,700 strings, the Portuguese about 1,300
and the Korean about 2,000 (review notes in `lang-scale/es`, `pt-BR`, `ko`).
Each lesson below is a Japanese rule.

1. **One English term, one Japanese term, in every batch.** All three rounds
   drifted between batches: workout, key lifts, recovery states, Setup,
   weight stack, handle, mat, pad, back pad, the leg-press carriage, "Showing
   up", food table, progress chart, history, daily activity, last night,
   wind-down, a split's round, muscle group. Use the tables above; when a
   word is not there, search the other batches' answers and the site before
   choosing one. Recovery is always 回復済み / ほぼ回復 / 一部回復 / 回復中.
   Key lifts → 主要種目. Setup → セットアップ. Weight stack → ウエイトスタック.
   Handle → ハンドル. Mat → マット. Back pad → 背もたれ, other pads → パッド.
   Carriage → 可動部. Muscle group → 部位. Brace → 腹圧をかける. Controlled →
   コントロールしながら. Heel → かかと. Hip width → 腰幅.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   腕を伸ばす. Tall → 背すじを伸ばす. Flat (back) → まっすぐ; flat wrist →
   手首をまっすぐ, flat palms → 手のひらを開く, flat foot (planted) → 足裏全体を
   つける. Square → 正面 / 水平. Shoulders rolling forward → 肩が前に丸まる
   (as the site). "Drive" → 押す ("足で床を押す", the site's "脚の押し"). "Stack"
   (joints over each other) → 真上 / 一直線 ("手首を前腕の真上に"). Hands
   level → 前腕と一直線; thighs level → 太ももが床と平行. Heave → 反動で引き
   上げる. Lean back → 上体を後ろに倒す (never 下がる: that is a step back).
3. **Nothing that reads as a remark about the reader.** Spanish and
   Portuguese had hundreds of adjectives agreeing with the member. Japanese has
   no agreement, but the same trap is a pill that reads as a remark ("まっすぐ！",
   "ゆっくり"): name the body part ("背すじを伸ばす", "ゆっくり下ろす"). A friend is
   named, never 彼 / 彼女.
4. **Cue titles name the thing**, as the site's do (table above). Never a
   sentence, never telegraphic ("軌道" alone → "バーの軌道"). At most 30 Latin
   wide (about 16 characters).
5. **Pills fit one line first.** Drop を / は before anything else ("肘を固定" →
   "肘固定" only if the room asks), use a noun ending, and check
   `budget.ja_one_line` in each item; two lines are allowed but write a terser
   label first. One English pill has one translation in every lift.
   **A Japanese pill can be taller than its English one**: when a pill is
   closer than 4 pt to another and both are narrower than English, it is the
   line height (the Korean pill fix), so pick the label in the pair that can
   take a fuller wording and shrink.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy"; write "Alexが今日鍛えた部位：脚", "おすすめ：%@", "水分を追加：
   %@", "回復中：%@", "開始：%1$@ — %2$@", "記録なし：%@" (a weekday or a date
   in a label slot).
7. **Count sentences read for every number.** Portuguese had "0 dia" and
   verbs agreeing with the number. Japanese has one form: write a line that
   reads with 0, 1 and 12 ("%lld日連続", "残りのスキャン：%lld回", "あと%lld
   セットで目標達成"). "%1$@ 約%#@count@" puts 約 outside the substitution.
8. **Words that read wrong in context.** Pulse (pulse squat) is パルス, never
   脈拍. "the model lights X" → "モデルでXが光ります" (as the site's "使われる
   筋肉が光って表示されます"). "a plate" under the feet is a 台 or a プレート as
   the English means (a weight plate is プレート, a footplate フットプレート).
   Tap is タップ; "due" is 予定. PR is 自己ベスト (bare PR reads as publicity).
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps くらい / 約 ("肩幅くらい"); "or steamed" stays; "Stop
   before…" is not "Stop if…". Read the English twice for qualifiers (about →
   約 / くらい, slightly → やや / 少し, only → だけ, still → まだ, each → 各 /
   毎, first → まず).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("お尻が先に上がる。"), not advice; never "〜しないでください".
11. **Apple's words for Apple things** (ロック画面, 設定, ヘルスケア, Apple
    Account, Appleでサインイン, 「写真」App, 覚醒 / レム睡眠 / コア睡眠 / 深い
    睡眠), and "Apple Watch" in full where the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is 追加, so "Tap Add" → "「追加」をタップします"; "Try again" →
    "再試行". A label that only fits shorter keeps the meaning.
13. **The scan and goal-photo limits** say what is used up ("今日のスキャンは
    すべて使いました", "今年の目標写真はすべて作成しました").
14. **The AI asks and the AI improves are different**: "Ask AI to improve" →
    "改善方法をAIに聞く" (not "AIに改善させる").
15. **Lower-case lift words in prose** are translated ("push press" → プッシュ
    プレス); a capitalised "Push Press" in the English is a name and stays.
16. **"~" for "about" is 約** (the Korean ui-c lesson): "~%lld min" → "約%lld分",
    "~500 kcal" → "約500 kcal". 〜 is a range only.
17. **A subscription that "is on" is 利用中**, never オン (that is a
    switch): "Pro年額プランを利用中です". A switch that is on is オン.
18. **The Today tab is 「今日」タブ** in a sentence (the Korean ui-a lesson: a
    bare 今日 reads as "today"). The same for 「筋トレ」タブ, 「進捗」タブ.
19. **"Your X" is not 自分の X or あなたの X**: leave the owner out in
    sentences ("体脂肪がどれくらいか"); "your friend profile" → フレンド用
    プロフィール (the Korean "my friend's profile" trap).
20. **Food names: no amounts inside names or aka** (the Portuguese and Korean
    food lessons: "一切れ", "1杯", "1本" in a name takes the member's amount or
    makes a bare counter match a food). Every name and aka belongs to one food
    only (two foods with the same aka: the parser picks the first). An aka
    never names a different food. Keep the English details (boiled or
    steamed, container sizes, 皮付き, 乾燥 / 調理後).
21. **At the bottom / at the top** are ボトム / トップ (or 一番下 / 一番上);
    床 only for the floor (the Korean content-b lesson: 바닥 read as the floor).
22. **Hips: the joint, the body, the pelvis** (the Korean content lessons):
    hinge, extension and "hips through" → 股関節; sitting back, sagging,
    rising, lifting off a seat → お尻; level, square, rotation, one side
    dropping → 骨盤; width → 腰幅.
23. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Latin words other than exercise names, brands, units and the
    English item's own acronyms are an error: write them in katakana or kanji
    (スクワット, not squat; 世界保健機関, not WHO). Possessive brand names
    ("ExRx's", "NASM's", "CrossFit's") take の: "ExRxの", "NASMの",
    "CrossFitの" (the Korean flag: the checker must allow the bare name).

## Twelve example pairs

| English | ja |
|---|---|
| Keep wrists stacked (pill) | 手首をまっすぐ |
| Knees soft (pill) | 膝を軽く曲げる |
| Lie on the flat bench with your eyes under the bar. | フラットベンチに仰向けになり、目がバーの真下に来るようにします。 |
| Standing square with locked knees, so the body sways with every press. (mistake) | 膝をロックしたまま正面を向いて立ち、押すたびに体が揺れる。 |
| COMMON MISTAKE | よくある間違い |
| Recovering: %@ | 回復中：%@ |
| Delete %@? | %@を削除しますか？ |
| You're all set! | 準備完了です！ |
| New PR! %@ %@ 🏆 | 自己ベスト更新！%@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | 2.5〜5 kgの薄いプレートを2枚用意し、左右のかかとの下に1枚ずつ置きます。薄い板でもかまいません。 |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | 無料 · %1$#@lessons@ · %2$d分, form other only: %1$dレッスン |
| Add a bar: Romanian Deadlift | バーを追加：Romanian Deadlift |

## Sources for Apple's Japanese words (checked 2026-12-18)

- Sleep stages 覚醒 / レム睡眠 / コア睡眠 / 深い睡眠 and the ヘルスケアApp:
  Apple Support (Japan), https://support.apple.com/ja-jp/108906
- ヘルスケア App on Apple Watch's sleep page: https://support.apple.com/ja-jp/guide/watch/apd830528336/watchOS
- 「Appleでサインイン」, and "Apple Account" kept in English: https://support.apple.com/ja-jp/102609
- Activity rings ムーブ / エクササイズ / スタンド, the アクティビティ (Watch) and
  フィットネス (iPhone) apps: https://support.apple.com/ja-jp/guide/watch/apd3bf6d85a6/11.0/watchos/11.0
- 「通知を許可」 (Settings › 通知 › an app): iPhone User Guide (Japan),
  https://support.apple.com/ja-jp/guide/iphone/change-notification-settings-iph7c3d96bab/26/ios/27

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | Japanese | Why |
|---|---|---|
| Knees track toes | 膝はつま先と同じ向き | 膝はつま先の向き was not a whole sentence |
| 1 bowl, 2 eggs | 1杯, 2個 | No space between a number and its counter (`FoodAmount.pieces`) |
| A lesson's mistakes | the plain verb form stays | The row's amber ring says that it is a mistake |
