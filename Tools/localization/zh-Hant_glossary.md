# Traditional Chinese (zh-Hant, Taiwan usage) style and glossary (2026-12-19)

Rules every Traditional Chinese string in MUSQ follows: the app UI
(`Localizable.xcstrings`), the coaching copy (`zh-Hant.lproj/Content.strings`),
the Foundations course (`zh-Hant.lproj/Foundations.strings`; Chinese needs no
`.stringsdict`), the widgets, InfoPlist, the friends' push texts, and the
food names and words. English is the source. The words below reuse the
Traditional Chinese site (musq.app/zh, `musq-site/zh/`) wherever it already
chose one, so the app and the site say the same thing. Taiwan usage
throughout: Taiwan words, Taiwan standard character forms.

The 183 muscle and equipment names of the data, in their three casings, are in
`zh-Hant_names.json` (merged as they are; not batched). The batches and the
check are described in the round's README; the check is
`python3 Tools/localization/check_lang.py --lang zh-Hant OUT.json BATCH.json`.

## Owner's rules (binding)

1. **Exercise names stay English everywhere**, exactly as the data writes them
   (`exercise_names.txt`): never translated, re-cased, transliterated or
   glossed. No Chinese name in brackets after one (the site's SEO intros do
   that; the app never does). The name stands alone, with a space before and
   after it against Chinese:
   - before a noun: "Barbell Bench Press 的組數", "Back Squat 的姿勢",
     "Pull-Up 3 組";
   - as a label: "要新增的動作：Romanian Deadlift", "Barbell Bench Press：3 組";
   - in a title line: "Barbell Bench Press 怎麼做".
   A lower-case movement word in running English is not a name and is
   translated ("keep the squat upright" → "深蹲時上身保持直立"; list below).
2. **Muscles**: anatomical names in coaching text (胸大肌, 三角肌前束, 背闊肌,
   臀大肌, 膕旁肌, 豎脊肌...); the short labels below for muscle groups and
   parts (chips, map labels, tabs, list items).
3. **Muscle, group and split names inside a sentence are labels**: after a
   full-width colon or in a list, never worked into the grammar: "恢復中：胸、背",
   "今天：胸、腹肌與核心。開始吧！", "Alex 今天也在練：腿". Not "你的胸正在恢復",
   not "Alex 今天練了腿".
4. **Coaching copy keeps its exact meaning**: it describes what the 3D models
   do (setup, cues, common mistakes). Nothing added, nothing left out, nothing
   improved.
5. **No internal notes** in app text: nothing about models, measurements or
   how the app was made.
6. **Brand words stay**: MUSQ, Premium, Pro, in Latin letters, with a space
   against Chinese ("升級 Pro", "MUSQ 會…"); a possessive is 的 after the
   space ("MUSQ 的").
7. **Format specifiers stay exactly** (`%@`, `%lld`, `%1$@`, `%#@name@`,
   `%arg`): the same set. Chinese word order often differs from English, so
   **number them** when their order changes (`第 %1$lld 組，共 %2$lld 組` keeps
   the order; `共 %2$lld 組中的第 %1$lld 組` needs the numbers). `%%` only where
   the English has it. Keep U+00A0 (no-break space) between a number and its
   unit where the English has it, `**bold**` pairs, line breaks,
   `{parts}`-style placeholders, and `%@ + %@` exactly.
8. **Short labels stay short**: pills on the model, chips, stance options,
   buttons, tabs, eyebrows (`PILLS.md`). Each batch item gives `max` (an error
   past it: the text truncates) and `target` (aim for it). Both count Latin
   characters; **a Han character (and any full-width punctuation) is about
   1.9 of them** (PingFang TC, 11.92 pt against about 6.2 pt for an English
   label's average character at 12 pt semibold), and check_lang.py counts it
   so (`LANGS['zh-Hant']`): a `max` of 12 holds about 6 characters. Pills also
   give `budget.han_one_line` and `budget.han_shrunk`: the Han characters that
   fit one line.

## Traditional Chinese style (Taiwan)

- **The Chinese of a good Taiwanese fitness app**: plain, friendly, direct.
  Address the reader as **你** (as Apple's Taiwan UI does), **never 您**, never
  mixed. Often no pronoun at all: "記錄這一餐", not "記錄你的這一餐". "Your X"
  is **我的 X** on a label ("我的器材", "我的餐點", "我的目標", Apple's own
  pattern) and nothing, or 你的 only where it is needed, in a sentence.
- **Register by kind**:
  | Kind | How | Examples |
  |---|---|---|
  | Coaching steps (setup) | short instructions, verb first | "雙手握槓，略寬於肩。", "肩胛骨往後、往下收。", "核心繃緊。" |
  | Pills and cue labels | short phrases, no final punctuation | "背部打直", "手肘固定", "膝蓋微彎", "腳跟踩穩" |
  | Cue titles | a noun phrase naming the thing (the site's) | "槓鈴軌跡", "手肘位置", "核心穩定", "深蹲深度" |
  | Common mistakes | a plain description of what the model shows, never advice | "肩膀往前圓、離開椅面。", "膝蓋內夾。" |
  | Mistake badges (English UPPER CASE -ING) | a short noun or verb phrase | "頸後拉", "上身後仰", "膝蓋內夾" |
  | Buttons | short verbs | 儲存, 完成, 編輯, 新增, 刪除, 取消, 分享, 開始, 下一步, 繼續, 記錄 |
  | Eyebrows, headers (English UPPER CASE) | a short noun phrase | "常見錯誤", "訓練肌群", "本週" |
  | UI sentences | plain, friendly statements; a question ends in ？ | "已儲存。", "要刪除「%@」嗎？" |
  | VoiceOver | full words, no symbols read aloud | "3×10" → "3 組，每組 10 下" |
- **Coaching voice**: instructions as a coach says them and as the site's
  steps do ("躺上臥推椅，眼睛位於槓鈴正下方。", "吸氣，控制速度把槓鈴放到下胸。").
  No 請 on every step (one 請 in a UI request is fine), no "你應該…", no "必須".
- **Mistakes describe what the model shows**, as the site's 常見錯誤 do: "讓槓往後
  滑到手指上，手腕往後折。", "臀部比胸口先往上衝。" Never advice ("不要…" is wrong
  there; that belongs to 正確做法). Keep one form inside a lift's cues.
- **No translationese (翻譯腔)**:
  - no 被 passives ("被推起" → "推起"; "重量被放下" → "放下重量");
  - no 的 chains ("你的訓練的目標的組數" → "訓練目標組數");
  - no 它 / 它們 / 他們 for "it", "they": repeat the noun or leave it out; a
    friend is named, never 他 / 她;
  - no 進行 + verb ("進行訓練" → "訓練", "進行掃描" → "掃描");
  - no 一個 / 一種 for every English "a" ("一個好的開始" → "好的開始");
  - no 當…的時候 where 時 does ("當你下蹲的時候" → "下蹲時");
  - no 對於 / 關於 / 透過 / 基於 where a plain verb or 用 does;
  - no 們 on plurals (肌肉們, 組們): Chinese leaves the plural implicit.
- **Traditional characters, Taiwan standard forms only**: 裡 (never 里 for
  "inside"), 著 (never 着), 為, 線, 啟, 麵 (noodles), 週 (week), 台 (台灣, 台式;
  never 臺 mixed in), 計畫 (noun), 群組. No Simplified character anywhere (the
  checker rejects them). 記錄 for "log" (verb and noun, as Apple: 「活動記錄」);
  紀錄 only for a record set ("個人紀錄", "新紀錄", "破紀錄").
- **Taiwan vocabulary, never the mainland word**:
  | Taiwan | not |
  |---|---|
  | 影片 | 視頻 |
  | 設定 | 設置 |
  | 使用者 | 用戶 |
  | 訊息 | 信息 |
  | 品質 | 質量 |
  | 預設 | 默認 |
  | 登入, 登出 | 登錄, 退出 |
  | 軟體, 程式 | 軟件, 程序 |
  | 螢幕 | 屏幕 |
  | 網路 | 網絡 |
  | 資料 (data, Apple: 「睡眠階段資料」) | 數據 (except an everyday "數字") |
  | 帳號 | 賬號, 帳戶 |
  | 支援 | 支持 (for "support") |
  | 搜尋 | 搜索 |
  | 儲存 | 保存 |
  | 點一下, 點兩下 | 單擊, 雙擊 |
  | 最佳化 | 優化 |
  | 匯出, 匯入 | 導出, 導入 |
    | 好友 | 朋友 for the feature |
  | 熱量 (calories) | 能量 for food |
  | 健身房 | 健身館 |
  | 馬鈴薯, 番茄, 鳳梨, 奇異果, 優格, 起司, 鮪魚, 花生 | 土豆, 西紅柿, 菠蘿, 獼猴桃, 酸奶, 芝士, 金槍魚, 花生米 |

## Punctuation and spacing

- **Full-width punctuation** in Chinese text: ，。：；！？、「」『』（）. A list of
  words takes the enumeration comma 、 ("胸、背、肩"). A sentence ends in 。
  where the English has a full stop, and nowhere in a label. Quotes are 「」
  (『』 inside them), never “ ” in Chinese text: “2 eggs” → 「兩顆蛋」.
- **Kept as the English has them**: the separators · › → … × / and "%@ · %@".
  A dash inside a running sentence becomes ——, as the site writes it ("槓不是直上
  直下——它碰在低處"), or a comma or colon; a dash between a value and what
  follows it in a label or a value line ("%1$@ — %2$@") keeps the English " — ".
- **Spaces (Apple's Taiwan convention and the site's)**: one space between a
  Han character and a Latin letter or a digit, both ways: "3 組", "10 下",
  "120 kcal", "iPhone 上", "Apple Watch 的", "MUSQ 會", "第 3 課",
  "3D 動作指南". No space next to full-width punctuation ("MUSQ，", "（Pro）"),
  and none inside a number with its unit symbol beyond what the English has
  ("2.5 kg", "45°", "25%"). A U+00A0 the English has stays a U+00A0.
- **Around placeholders**: a number placeholder (`%lld`, `%d`, a `%@` that the
  item's context shows is a formatted number, a time or a Latin word such as
  a device name) takes a space against Chinese: "共 %lld 組", "%@ 前", "這部
  %@ 上". A `%@` that holds a Chinese word (a muscle group, a split day, a
  user's name for something) is best written as a label after a colon
  ("恢復中：%@") or in 「%@」; where it must sit in a phrase, no space ("%@日").
- Ranges: the en dash as the English and the site write them ("3–5 組",
  "8–12 下", "2–3 分鐘"); or 至 in a sentence. **"~" for "about" is 約**, never a
  bare ~ (it reads as a range): "~500 kcal" → "約 500 kcal".
- No letter case: UPPER CASE English (eyebrows, badges, "COMMON MISTAKE") is
  plain Chinese ("常見錯誤"). Latin words that stay (MUSQ, iPhone, kg) keep
  their own case.

## Numbers, counters and units

- **ASCII digits** in all copy ("3 組", "10 下"), never Han numerals, except
  inside a fixed expression with no number to show (一下, 一點, 每一組) and in
  the food log's example phrases, which show how a member types ("兩顆蛋和一碗白飯").
  Decimal point and thousands comma as in English ("2.5 kg", "10,000 步").
  Numbers the app formats at run time follow the locale: leave the
  placeholder as it is.
- **Counters** (量詞) after the number, with the space: 組 (sets), 下 (reps:
  "8–12 下", as the site), 次 (times, frequency, scans: "每週 3 次", "掃描 1 次"),
  天, 週, 個月, 年, 分鐘, 秒, 小時, 杯 (water), 步 (steps), 位 (people: "3 位好友"),
  個 (exercises, items: "12 個動作"), 項, 餐 (meals), 晚 (nights of sleep),
  堂 / 課 (lessons: "13 堂課", "第 3 課"), 張 (photos). With a specifier:
  "%lld 組", "%lld 下", "連續 %lld 天", "%lld 分鐘".
- **Reps are 下, times are 次**: never mix them ("每組 10 下，每週 3 次").
- **Units as in English**: kg, lb, g, cm, m, km, mi, ml, L, kcal, h, min, s,
  °, with the English's space or U+00A0. Where the English writes a word
  (minutes, hours, seconds) write the Chinese word: "30 分鐘", "2 小時",
  "45 秒". Words are translated: steps → 步, reps → 下.
- **Placeholders that hold a device** ("this %@" = iPhone or iPad): "這部 %@
  上", "%@ 上". **A time**: "%@ 前", "%@ 之前", "到 %@". **A weekday**
  (`weekday(.wide)`, "星期三"): "%@" as it comes, no 週 added.

## How specifiers move with the word order

Chinese puts time, place and amount before the verb and the head noun last,
so many English orders flip. Keep every specifier, and number them as soon as
the order changes:

| English | zh-Hant |
|---|---|
| Set %lld of %lld | 第 %1$lld 組，共 %2$lld 組 (same order; plain %lld also fine) |
| %1$@ of %2$lld sets this week | 本週 %2$lld 組中完成 %1$@ 組 |
| %@ — from your steps: %lld a day over %lld days | %1$@ — 依據步數：%3$lld 天內每天 %2$lld 步 |
| Delete %@? | 要刪除「%@」嗎？ |
| Start %@ | 開始：%@ |
| %@ + %lld more | %@ + %lld 項 (the + kept; a muscle-group count: "%1$@ + %2$lld 個肌群") |
| %lld sets · %lld min | %#@sets@ · %2$lld 分鐘 (the substitution keeps its name) |

## Plural forms (one form)

Chinese has **one plural form, "other"**. Write only "other" in every String
Catalog plural, widget plural, Foundations count key and food size word; a
"one" (or any other form) is an error in the checker. The one wording reads
for 0, 1 and any number:

- The number and its counter carry the count: "%lld 組", "連續 %lld 天",
  "%lld 步", "還剩 %lld 個". No 們, no 個 games.
- Where the English changes the sentence for 1 ("1 day left" / "%lld days
  left"), one Chinese sentence covers both: "還剩 %lld 天".
- A count that can be 0 reads fine ("0 組", "今天還能掃描 0 次"); a label form
  is clearer where the English is a full sentence about a total ("今天剩餘掃描
  次數：%lld").
- `%1$@ about %#@count@` puts 約 outside the substitution: "%1$@ 約 %#@count@".
- Food size words follow the number with a space ("2 顆", "1 碗": the app
  writes the space); write the measure word alone.

## iOS and Apple names

Apple's own Taiwan wording, checked on Apple's Taiwan pages on 2026-12-19
(WebSearch / WebFetch):

| English | zh-Hant | Source |
|---|---|---|
| the Health app | 「健康」App | support.apple.com/zh-tw/ht211685 ("打開 iPhone 或 iPad 的「健康」App"); support.apple.com/zh-tw/guide/watch/apd830528336 |
| the Sleep app | 「睡眠」App | same pages |
| Sleep stages Awake / REM / Core / Deep | **清醒 / 快速動眼期 / 核心睡眠 / 深睡** | support.apple.com/zh-tw/ht211685: "你可以查看你在「清醒」狀態下或在「快速動眼期」、「核心睡眠」或「深睡」中所花的時間和百分比。" Apple Taiwan writes **深睡**, not 深層睡眠 (深層 does not appear on the page); mainland Apple writes 深度睡眠. |
| Sign in with Apple | 使用 Apple 登入 | support.apple.com/zh-tw/102609 (title 「什麼是「使用 Apple 登入」？」, the 「使用 Apple 登入」按鈕) |
| Apple Account (formerly Apple ID) | Apple 帳號 | support.apple.com/zh-tw/102609, support.apple.com/zh-tw/HT5625 |
| Allow Notifications | 允許通知 | support.apple.com/zh-tw/guide/iphone/iph7c3d96bab ("開啟或關閉「允許通知」。") |
| Lock Screen | 鎖定畫面 | same page |
| Notification Center | 通知中心 | same page |
| Live Activities; Dynamic Island | 即時動態; 動態島 | same guide's contents ("在「動態島」中檢視「即時動態」") |
| Activity rings Move / Exercise / Stand | 活動 / 運動 / 站立 (圓圈) | apple.com/tw/newsroom/2025/04/get-active-with-apple-watch; support.apple.com/zh-tw/guide/watch/apd3bf6d85a6 ("紅色的 Move（活動）圓圈", "綠色的「運動」圓圈", "藍色的「站立」圓圈"). The app does not show the rings today. |
| the Activity app | 「活動記錄」App | same pages |
| active calories (Watch) | 動態卡路里 | support.apple.com/zh-tw/guide/watch/apd3bf6d85a6 |
| Active energy (the Health data type) | 動態能量 | iOS Health's own label; not on a page fetched this round |

Other Apple words, as iOS shows them in Taiwan:

| English | zh-Hant |
|---|---|
| Settings (iOS); Settings › MUSQ | 設定 (「iOS 設定」 where it could be read as MUSQ's); 設定 › MUSQ |
| Apple Health (the integration) | Apple Health (kept, as the other languages keep it) |
| Apple Watch, Watch | Apple Watch (in full, also where the English says Watch) |
| iPhone, iPad, App Store, Siri | kept |
| Restore Purchases | 回復購買項目 |
| Photos (app); Camera | 「照片」App; 相機 |
| Home Screen | 主畫面 |
| Dictation | 聽寫 |
| Notifications; notification | 通知 |
| tap; double-tap (VoiceOver) | 點一下; 點兩下 |
| Delete (button); Done | 刪除 ("要刪除「%@」嗎？" as a title); 完成 |
| Cancel; Edit; Save; Share | 取消; 編輯; 儲存; 分享 |

## Tabs, features and brands

| English | zh-Hant |
|---|---|
| Today · Train · Exercises · Progress · Profile (tabs, at most 4 characters) | 今天 · 訓練 · 動作 · 進度 · 個人檔案 |
| the Today tab in a sentence (a bare 今天 reads as "today") | 「今天」頁面 ("在「今天」頁面顯示", "從「今天」頁面") |
| Friends | 好友 |
| Scan (tab button: scan a meal); Log (tab button) | 掃描; 記錄 |
| MUSQ, Premium, Pro, MUSQ Pro | kept |
| Get Pro / Get Premium | 升級 Pro / 升級 Premium |
| Free (the free plan) | 免費 |
| free trial | 免費試用 |
| subscription; subscribe; plan (a subscription plan) | 訂閱; 訂閱; 方案 |
| yearly / monthly | 年訂閱 / 月訂閱 ("Pro 年訂閱") |
| %@/year, %@/month | %@/年, %@/月 |
| Renews at %@ a year / a month | 每年 / 每月以 %@ 續訂 |
| AI; AI coach | AI; AI 教練 |
| Ask MUSQ (the chat) | 問 MUSQ |
| meal scan; scan a meal; a scan (one use) | 餐點掃描; 掃描餐點; 1 次掃描 |
| Read this meal (button); read (the AI reads the photo) | 分析這餐; 分析 |
| Quick log | 快速記錄 |
| My meals | 我的餐點 |
| food table (MUSQ's) | MUSQ 食物資料庫 |
| Goal (the member's aim; the Goal page) | 目標; 「目標」頁面 |
| goal photo | 目標照片 |
| goal, target (a number: steps, protein, weekly sets) | 目標 ("步數目標", "蛋白質目標") |
| Aim for %lld g | 目標 %lld g |
| Balance (Eat · Sleep · Train) | 平衡（飲食 · 睡眠 · 訓練） |
| Strong · On track · Building · Getting going (Balance words) | 很好 · 順利 · 進步中 · 起步中 |
| Showing up (Balance part) | 出席 |
| Coverage | 涵蓋率 |
| Needs attention (ring status, eyebrow) | 需要加強 |
| Check in (Balance); a check-in; Sunday check-in (Goal) | 回報; 回報; 週日回報 |
| Your journey | 我的歷程 |
| Foundations (the x-ray course); lesson | 基礎課程 ("基礎" where short); 課 ("第 3 課", "13 堂課") |
| key tips (what is free); training tips | 重點提示; 訓練技巧 |
| x-ray, in x-ray | X 光 ("X 光預備姿勢示範", as the site) |
| cue (tip on the model); FORM CUES | 提示 ("教練提示", as the site); 動作要點 |
| pill (label on the model) | 標籤 |
| common mistake; COMMON MISTAKE | 常見錯誤 (as the site) |
| Do this instead; Why it matters | 正確做法; 為什麼重要 (as the site) |
| ghost (the mistake drawn on the model) | 虛影 (as the site: "黃色的虛影肢體") |
| the model, the 3D model (the figure) | 人體模型 (as the site); "3D 模型" only for the file; "NO MODEL YET" → 尚無 3D |
| the model lights X; lights X most (stance notes) | 人體模型亮起：X; 人體模型最亮：X (the muscle as a label after a colon, rule 3); a general sentence keeps "訓練到的肌肉會亮起" (as the site) |
| Setup (tab, drawer); set-up steps | 預備姿勢 (as the site); 步驟 |
| Muscles Worked | 訓練肌群 (as the site) |
| cheer (friends: button, verb); a cheer; Cheers (setting) | 加油 ("幫 %@ 加油"); 加油; 加油通知 |
| nudge (friends) | 戳一下 |
| nudge (a reminder notification) | 提醒 |
| friend code | 好友代碼 |
| feed | 動態 |
| streak | 連續紀錄 ("連續 %lld 天") |
| due | 待完成 ("今天待完成") |
| so far | 目前為止 |
| typed in by hand | 手動輸入 |
| within 24 hours | 24 小時內 |
| your OK; the doctor's OK | 同意; 醫師同意 |
| score (a pillar's or Balance's 0–100 number) | 分數 ("飲食分數 %lld", "尚無分數"); "not a medical score" → "不是醫療分數" |
| … is paused for now. Try again later. | 目前暫停使用…，請稍後再試。 |
| Sign in to … | 登入後即可… ("登入後即可使用好友功能") |
| worked out on the device and never saved | 在裝置上計算，不會儲存 |
| About right / A bit off / Way off (eating against the plan) | 符合計畫 / 略有偏差 / 偏差很大 |
| eating against your plan | 實際飲食對照計畫 |
| Hit it / Close / Missed (check-in answers; Missed also a Journey day) | 達成 / 差一點 / 沒達成 |
| Recomp | 增肌減脂 ("增肌減脂：%@") |
| Finish your plan (the calorie plan; the Today button) | 完成計畫 (button "完成計畫"; hints "完成計畫後…") |
| daily activity (onboarding, the calorie plan) | 日常活動量 |
| last night (sleep) | 昨晚 |
| wind-down (reminder, notification) | 睡前放鬆 ("睡前放鬆提醒") |
| Main sleep; Well rested; Time (a duration) | 主要睡眠; 睡眠充足; 時長 |
| progress chart | 進度圖表 |
| history (an exercise's, the weigh-ins) | 歷史記錄 |
| round (of a split) | 輪 ("第 2 輪") |
| Teal (colour option) | 藍綠色 |
| Drag to turn · pinch to zoom · double-tap to reset (VoiceOver) | 拖曳旋轉 · 雙指縮放 · 點兩下重設 (as the site: "3D · 拖曳旋轉") |
| Full gym / Small gym | 大型健身房 / 小型健身房 |
| a Foundations line whose English is a pill's | the pill's words |
| muscle group; group (Train cards, presets, recovery colours) | 肌群 (as the site: "各肌群", "依訓練的肌群分類") |
| preset; Preset 2; Save as Preset | 範本; 範本 2; 儲存為範本 (預設 is "default") |
| default | 預設 |
| Not now (button) | 暫時不要 |
| Recommended (Today's session state; "Recommended: %@ — %@"); Suggested | 推薦 ("推薦：%1$@ — %2$@"); 建議 ("建議：%@") |
| Train anyway / Train Anyway | 仍要訓練 |
| Schedule (Train title); SCHEDULE (days a week) | 排程 |
| Lower-body focus; LOWER-BODY FOCUS | 下半身為主 |
| Not logged / not logged (status) | 尚未記錄 |
| On pace / on pace | 符合進度 |
| Bedtime spread (label, sentence) | 就寢時間差異 ("就寢時間差異 %lld 分鐘。") |
| %lld to go (left to reach a goal); %lld left | 還差 %lld 步 / 次; 還剩 |
| Skip; Skip side (buttons) | 略過; 略過這一側 (跳過 stays in prose: "跳過伸展") |
| today in a label or eyebrow (Energy today, STEPS TODAY, the widget) | 今天 ("今天熱量", "今天步數", "今天的步數"); never 今日 |
| Water (widget title, widget description) | 喝水 (水分 only in prose about the body's fluids) |

## Training terms

| English | zh-Hant |
|---|---|
| set, sets | 組 ("3 組", "3 × 10" stays); a set count as a label: 組數 |
| rep, reps | 下 after a number ("10 下", as the site's "8–12 下"); each rep → 每一下; reps as a column or label → 次數; never 次 for a rep |
| warm-up; warm-up set | 熱身; 熱身組 |
| cool-down | 緩和運動 ("緩和伸展") |
| rest; rest day; rest timer | 休息; 休息日; 休息計時器 |
| workout; training | 訓練 ("今天的訓練", "訓練記錄") |
| session | 訓練 (one session: "這次訓練", "下次訓練", "%lld 次訓練") |
| split (training split) | 分化 ("分化訓練", "推拉腿分化") |
| plan (training plan; calorie plan) | 計畫 ("每週計畫", as the site; "熱量計畫") |
| on course | 順利 |
| personal record; PR (tag) | 個人紀錄; PR ("新 PR！") |
| new record | 新紀錄 |
| volume (weight × reps) | 訓練量 |
| tempo; pace | 節奏 (as the site's cue title); 速度 ("穩定的速度") |
| effective sets | 有效組數 |
| deload | 減量週 |
| 1RM, RIR, RPE | kept |
| form, technique | 姿勢 ("正確姿勢", as the site), 技巧 |
| range of motion, full range | 動作幅度 (as the site), 完整幅度 |
| lockout, lock out | 鎖定 (as the site's "頂端鎖定"); knees / elbows locked (a mistake) → 鎖死 |
| eccentric / concentric; The Negative | 離心 / 向心; 離心下放 (as the site) |
| pause | 停頓 ("停頓 1 秒") |
| momentum, swing | 借力, 甩 ("不借力", "身體擺盪" as the site's title; "改靠借力", "借力把握把甩在一起"); never 慣性 |
| strict | 不借力 (never 嚴格地 for a lift) |
| brace (the core); Core Bracing; Trunk Bracing | 核心繃緊; 核心穩定 (a title, never the same words as its tip); 軀幹繃緊 (as the site) |
| squeeze (glutes, top) | 夾緊 ("頂端夾緊", "夾緊臀部") |
| neutral spine; neutral grip | 脊椎中立; 對握 |
| hip hinge; hinge at the hips | 髖關節鉸鏈 (as the site's title); "從髖關節往前傾", "臀部往後推" |
| hips | 臀部 (moving back, sagging, rising: "臀部往後推", "臀部下沉"); 髖部 (the region, height, crease: "髖部摺痕", "與髖部同高"); 髖關節 (the joint: hinge, flexion, extension); 骨盆 (level, square, tilt, rotation: "骨盆保持水平") |
| hip-width; shoulder-width (about) | 與髖同寬; 與肩同寬 (約與髖同寬 where the English says about) |
| shoulder blades, scapula | 肩胛骨 (as the site) |
| retract / depress / protract / elevate (scapula) | 後收 / 下壓 / 前伸 / 上提 ("肩胛後收並下壓") |
| pinch (the shoulder blades); impingement | 夾緊; 夾擠 ("會夾擠肩膀", as the site) |
| torso, trunk; upper body | 軀幹 (as the site) for every torso and trunk ("軀幹前傾約 35°", "軀幹正對前方"); 上半身, 上身 only where the English has no torso word (lean back, stand tall, "上身從髖關節往後仰") |
| lower back; upper back; mid-back | 下背; 上背; 中背 |
| chest up, proud chest | 挺胸 |
| flat back | 背部打直 (never 平背) |
| tall (stand tall, sit tall, stay tall) | 站直, 坐直, 上身挺直 |
| square (hips, shoulders, chest, torso) | 正對前方 ("肩膀正對前方", "軀幹保持正對前方", never 端正); hips square → 骨盆正對前方 / 骨盆正對護墊 (never 髖部正對); level → 保持水平 ("骨盆保持水平") |
| knees caving in; knees collapse inward | 膝蓋內夾 (as the site; "前膝內夾", "前膝往內夾到足弓上方"); never 往內塌 |
| knees out | 膝蓋往外推 ("膝蓋對準腳尖方向") |
| heel, toes, mid-foot, balls of the feet | 腳跟, 腳尖 (direction; 腳趾 for the digits), 腳掌中段, 前腳掌 (as the site) |
| feet flat (planted) | 雙腳平踩 ("整個腳掌踩地", as the site) |
| overhand / underhand / neutral / mixed / hook grip | 正握 / 反握 / 對握 / 正反握 / 勾握 ("反握槓", "反握握把"; never 反手握) |
| grip (the hold; cue title); grip width; grip strength | 握法 (as the site); 握距; 握力 |
| unrack / rerack | 出槓 / 回架 (as the site) |
| stabilizers | 穩定肌群 |
| primary / secondary (muscle) | 主要 / 輔助 (as the site) |
| HIGH / MODERATE / LOW ACTIVATION | 高度啟動 / 中度啟動 / 低度啟動 (as the site's "肌肉啟動程度") |
| variation | 變化式 (as the site) |
| working arm / leg / side | 出力的手臂 / 腿, 出力側; the standing leg → 支撐腿 |
| lean back (pill: No leaning back, slight lean back) | 後仰 ("上身不後仰", "上身微微後仰") |
| arch the (lower) back (a mistake); arching off the mat | 下背拱起 (badge "下背拱起"); "下背拱起、離開瑜伽墊"; a held arch (bench set-up) stays 拱背 ("臥推要拱背嗎？", as the site) |
| round the back (a mistake) | 圓背, 背部變圓 (as the site: "下背在負重下變圓"); never 拱起 for rounding |
| shoulders rolling forward | 肩膀往前圓 (as the site) |
| shrug | 聳肩 |
| at the bottom; out of the bottom | 底部 ("在底部", "從底部起身", as the site); "the lowest point of your rep" → 最低點. Never 地面 for the bottom of a rep (地面 is the floor) |
| at the top | 頂端 (as the site) |
| under control; Control (cue title); controlled; Controlled return | 控制 ("控制速度下放", "動作控制"); 控制回程; reset between reps → "重新調整背部姿勢"; between reps → 每一下之間 (never 兩下之間) |
| hips sag / sink / drop / up (planks, bridges); hips still | 臀部 ("臀部下沉", "臀部抬高", "臀部固定"); one side of the pelvis dropping or rolling → 骨盆 |
| front heel / back heel | 前腳腳跟 / 後腳腳跟 |
| palms (facing) in | 掌心相對 (two hands facing each other); 掌心朝內 (one hand, arms at the sides) |
| forearms (planks, rollouts) | 前臂 ("前臂棒式") |
| stretch, stretched position (cue titles, pills); stretching (the routine) | 伸展 ("底部伸展", "伸展位置"); 伸展 (never 拉伸) |
| rack position; front rack | 架槓姿勢; 前架 |
| Knee Alignment; Knee Tracking (cue titles) | 膝蓋對齊; 膝蓋方向 (as the site) |
| Short, even steps | 小步，步幅一致 (pill and Foundations line) |
| elbows pinned to your sides (pill) | 手肘貼緊身側 |
| to straight arms (pill) | 推到手臂打直 / 放到手臂打直 |
| the stacks (two weight stacks) | 兩側配重片 |
| arc; path | 弧線 ("夾胸弧線", as the site); 軌跡 ("槓鈴軌跡"); the site's titles Press Path / Row Path → 推舉路徑 / 划船路徑 |
| pull the slack out of the bar | 先把槓拉緊，消除空隙 |
| heave (a mistake) | 硬扯 ("把重量硬扯上來", as the site) |
| Hands level (wrist curls) | 手與前臂成一直線 |
| stack (wrists over elbows); Wrist Stacking (title) | 疊直, 在…正上方 ("手腕疊直", as the site); 手腕堆疊 (as the site) |
| drive (feet, legs); Leg Drive (title) | 踩地發力, 推 ("雙腳踩進地面"); 腿部發力 (as the site) |
| pulse (pulse squat, pulse lunge) | 小幅脈衝 ("脈衝深蹲"); never 脈搏 |
| partway / halfway | 中途 / 一半 ("只抬到中途就停", "只舉到一半就停", "每一下都從一半的位置開始") |
| lower leg; shin | 小腿; 脛骨 (小腿前側) |
| Dropping the head | 低頭 ("頭往下垂") |
| ribs down | 肋骨下收 ("肋骨下收，臀部夾緊", "肋骨保持下收"); never 肋骨收下, 肋骨壓低 |
| elbows flare, flared out wide, out to the sides | 手肘外張 ("手肘大幅外張", "手肘往兩側外張", "手肘外張 90 度") |
| fold at the hips | 從髖關節前折 ("背部打直，從髖關節前折"); hinging up off a ball (crunch) stays 從髖關節折起 |
| lean back from the hips (a mistake) | 上身從髖關節往後仰 |
| free leg (single-leg hip thrust) | 騰空腿 |
| side glutes | 臀部外側肌群 |
| Alternate sides; Arms overhead; Back on the pad | 左右交替; 手臂舉過頭; 背靠椅背 |

Movement words (when they are not an exercise's name), as Taiwanese gyms and
the site say them: squat → 深蹲, back squat → 背蹲舉, deadlift → 硬舉,
Romanian deadlift → 羅馬尼亞硬舉, lunge → 弓箭步, walking lunge → 行走弓箭步,
split squat → 分腿蹲, plank → 棒式, push-up → 伏地挺身, pull-up → 引體向上,
chin-up → 反手引體向上, dip → 雙槓撐體, row → 划船, bench press → 臥推,
overhead press → 肩推, press (generic) → 推舉, 推, curl → 彎舉, hammer curl
→ 錘式彎舉, leg curl → 腿彎舉, leg extension → 腿伸展, leg press → 腿推,
fly → 飛鳥 (cable fly → 繩索夾胸), raise → 平舉 (lateral raise → 側平舉, front
raise → 前平舉), pulldown → 下拉 (lat pulldown → 滑輪下拉), pushdown → 下壓,
skull crusher → 仰臥三頭伸展, shrug → 聳肩, carry → 負重行走 (farmer's carry →
農夫走路), triceps extension → 三頭伸展, kickback → 後踢, hip thrust → 臀推,
bridge → 臀橋, step-up → 登階, crunch → 捲腹, face pull → 臉拉, good morning
→ 早安體前屈, leg raise → 舉腿. Push → 推; pull → 拉.

### Soft joints (the Spanish round's most repeated mistake)

"Soft knees", "soft elbows", "knees unlocked" mean **slightly bent, not
locked**. Never a calque: never 柔軟的膝蓋, 軟膝, 放鬆的手肘. The site's words:

| English | zh-Hant |
|---|---|
| soft knees, knees unlocked (sentence) | 膝蓋微彎, 膝蓋不要鎖死 |
| Knees soft (pill) | 膝蓋微彎 |
| Soft knees, fixed | 膝蓋微彎固定 |
| soft elbows (sentence) | 手肘保持微彎 |
| Soft, fixed elbow(s) (pill) | 手肘微彎固定 |
| Soft knees, not locked (pill) | 膝蓋微彎，不鎖死 |
| Arms long, elbows soft | 手臂伸長，手肘微彎 |
| the elbows soften / knees soften into a bend | 手肘微微彎曲 / 膝蓋微微彎曲 |
| arms long, legs long | 手臂伸長, 雙腿伸長 (never 長手臂) |

## Muscles

**The 12 muscle groups** (labels, Train and Progress):

| English | zh-Hant | English | zh-Hant |
|---|---|---|---|
| Chest | 胸 | Abs & Core | 腹肌與核心 |
| Back | 背 | Glutes | 臀肌 |
| Shoulders | 肩 | Quads | 股四頭肌 |
| Biceps | 二頭肌 | Hamstrings | 大腿後側 (the site's category) |
| Triceps | 三頭肌 | Calves | 小腿 |
| Forearms | 前臂 | Adductors | 內收肌 |

"Abs" next to one other group (muscleGroup.abs.pair) → "腹肌". In a sentence:
臀部 or 臀肌, 大腿前側 (股四頭肌), 大腿後側 (膕旁肌).

**Short group labels** (the owner's): 胸, 背, 肩, 手臂, 腿, 核心, 全身. They are
the library filter (All → 全部; Chest → 胸; Back → 背; Shoulders → 肩; Arms →
手臂; Legs → 腿; Core → 核心), the friends' body parts (bodyPart.chest …
bodyPart.all: 胸, 背, 肩, 手臂, 腿, 核心, 全身, so bodyPart.abs, English "abs", is
核心; bodyPart.label.*: the same words), the split days and the push texts' parts. In running prose a body
region may read 胸部, 背部, 肩膀, 腿部 (as the site's headings), never as a label.

**Muscle parts** (labels): Front delts → 三角肌前束; Side delts → 三角肌中束;
Rear delts → 三角肌後束; Lats → 背闊肌; Upper back → 上背; Lower back → 下背;
Traps → 斜方肌; Obliques → 腹斜肌.

**Anatomical names** (coaching text, Muscles Worked; all casings in
`zh-Hant_names.json`; the site's 訓練肌群 words first):

| English | zh-Hant | English | zh-Hant |
|---|---|---|---|
| Pectoralis Major | 胸大肌 | Upper / Middle / Lower Pectoralis | 上胸 / 中胸 / 下胸 (the site's labels) |
| pectoralis minor | 胸小肌 | Serratus Anterior | 前鋸肌 |
| Anterior / Lateral / Posterior Deltoid | 三角肌前束 / 中束 / 後束 | Rotator Cuff | 旋轉肌袖 |
| Supraspinatus / Infraspinatus / Subscapularis | 棘上肌 / 棘下肌 / 肩胛下肌 | Teres Major / Minor | 大圓肌 / 小圓肌 |
| Latissimus Dorsi; lats | 背闊肌 | Rhomboids | 菱形肌 |
| Trapezius; Upper / Middle / Lower Trapezius | 斜方肌; 上斜方肌 / 斜方肌中段 / 下斜方肌 (the site's upper and middle) | Levator Scapulae | 提肩胛肌 |
| Erector Spinae | 豎脊肌 | quadratus lumborum | 腰方肌 |
| Biceps Brachii; biceps | 肱二頭肌; 二頭肌 | Triceps Brachii; triceps; long head | 肱三頭肌; 三頭肌; 肱三頭肌長頭 |
| Brachialis | 肱肌 | Brachioradialis | 肱橈肌 |
| Forearms | 前臂 | Forearm / Wrist / Finger Flexors | 前臂屈肌 / 腕屈肌 / 指屈肌 |
| Forearm / Wrist Extensors; Extensor Digitorum | 前臂伸肌 / 腕伸肌; 伸指肌 | Flexor Digitorum Superficialis / Profundus | 屈指淺肌 / 屈指深肌 |
| Flexor Pollicis Longus | 屈拇長肌 | flexor / extensor carpi radialis | 橈側屈腕肌 / 橈側伸腕肌 |
| pronator teres; supinator | 旋前圓肌; 旋後肌 | Rectus Abdominis | 腹直肌 |
| Transverse Abdominis | 腹橫肌 | Obliques | 腹斜肌 |
| Hip Flexors | 髖屈肌 | deep hip rotators | 深層髖外旋肌 |
| Gluteus Maximus / Medius / Minimus; glutes | 臀大肌 / 臀中肌 / 臀小肌; 臀肌 | standing-leg glutes / gluteus medius | 支撐腿臀肌 / 支撐腿臀中肌 |
| Quadriceps; rectus femoris | 股四頭肌; 股直肌 | Hamstrings | 膕旁肌 (the site's 訓練肌群; group label 大腿後側) |
| Adductors; Adductor Magnus / Longus | 內收肌; 內收大肌 / 內收長肌 | gracilis; pectineus | 股薄肌; 恥骨肌 |
| Gastrocnemius | 腓腸肌 | Soleus | 比目魚肌 |
| Tibialis Anterior / Posterior | 脛前肌 / 脛後肌 | Fibularis Longus; peroneals | 腓骨長肌; 腓骨肌群 |
| toe flexors / extensors | 趾屈肌 / 趾伸肌 | neck flexors; thumb flexors | 頸屈肌; 拇指屈肌 |
| calves; core; shoulders; deltoids | 小腿; 核心; 肩膀; 三角肌 | POSTERIOR CHAIN; MID-BACK; GRIP | 後側動力鏈; 中背; 握力 |

In prose, after the first anatomical mention, the gym words read better: 胸肌,
背闊肌, 斜方肌, 三角肌, 二頭肌, 三頭肌, 臀肌, 膕旁肌 (as the site also says 腿後肌
in prose: write 膕旁肌, one term), 股四頭肌, 小腿, 腹肌, 腹斜肌, 前臂. "core" is
核心 (as the site). Wrist is 手腕, grip strength 握力.

## Equipment and the library

Tags under titles and in library rows are the names of `zh-Hant_names.json`
(the site's words): 槓鈴, 啞鈴, 滑輪 (CABLE), 器械 (MACHINE), 徒手 (BODYWEIGHT),
壺鈴, 訓練椅, 彈力帶, 槓片, EZ 槓, 六角槓, 安全深蹲槓, 地雷管, 戰繩, 腰帶, 負重腰帶,
跳繩, 藥球, 瑞士球, 跳箱, 划船機, 雪橇, 滑盤, 健腹輪, 捲腕器, 毛巾.

**BODYWEIGHT is 徒手**: pull-ups, dips and back extensions carry it and still
need a bar, a bench or a pad. "No equipment" is "不需器材". Keep the two apart.

In prose: 槓 (the bar), 啞鈴, 壺鈴 ("bell" alone is the kettlebell), 槓片 (a
weight plate), 滑輪機 ("高位滑輪", "低位滑輪"), 纜繩 (the cable itself), 握把
(handle, of a cable, machine or kettlebell; never 把手, which reads as 把 +
手), 單手握把 (stirrup handle), 繩索 (rope attachment; "繩索握把"), 直槓, V 型握把,
配重片 (weight stack), 器械, 史密斯機, 平板椅 / 上斜椅 / 下斜椅 (flat, incline,
decline bench), 臥推椅 (the bench of a bench press, as the site), 深蹲架 / 架子
(rack), J 型掛勾 (J-hooks), 安全槓 (rack safety pins and safety bars; 安全深蹲槓
is the squat bar), 護墊 (a pad: arm, chest, thigh, leg pad, as the site), 椅背
(a back pad, as the site), 椅墊 / 座椅 (seat), 滾墊 (roller pad), 踏板
(footplate, as the site; never 槓片), 滑座 (the leg press or hack squat carriage;
never 雪橇: 雪橇 is the push sled), 瑜伽墊 (mat), 彈力帶, 迷你彈力帶 (mini band),
轉軸 (machine pivot), 地面 (the floor).

| English | zh-Hant |
|---|---|
| Equipment; My equipment | 器材; 我的器材 |
| Beginner / Intermediate / Advanced | 初階 / 中階 / 進階 (as the site) |
| Stance (picker) | 姿勢 |
| Standard / Wide / Narrow / High / Low (stance options) | 標準 / 寬 / 窄 / 高 / 低 |
| Staggered; Kneeling; Standing; Seated | 前後腳; 跪姿; 站姿; 坐姿 |
| Upright; Bent-Over; Side Lean; Forward Lean | 直立; 俯身; 側傾; 前傾 |
| High Bar / Low Bar | 高槓 / 低槓 (as the site) |
| Rope; V-Bar | 繩索; V 型握把 |
| staggered stance (setups) | 前後分腿站 ("雙腳前後錯開", as the site) |
| pad (arm, chest, thigh, knee, leg-curl pad); pads; footrests; Support (cue title) | 護墊 ("手臂靠在護墊上"); 護墊; 腳踏; 支撐 |
| mat | 瑜伽墊 (never 墊子; "頭放在瑜伽墊上") |
| legs stacked (lying on the side) | 雙腿上下疊放 |
| bench in a set-up step | 訓練椅, or its kind (平板椅, 上斜椅); never 椅子 in exercise copy (Foundations keeps 椅子 for beginners) |
| box (step-ups, box jumps, boxes under the feet) | 箱子 ("走下箱子", "踩在箱子上"); 跳箱 only as the Plyo box tag |
| block (calf raise) | 墊塊 |
| lat bar | 下拉槓 |
| ankle cuff; cuff | 腳踝束帶; 束帶 |
| platform (calf, hack-squat machine) | 踏板 (a deficit platform stays 墊高台) |
| padded roller | 滾墊 |
| rope (battle rope, jump rope) | 繩子 (戰繩 the tag); 繩索 is the cable rope attachment |
| machine set-up verbs | 調整 (pulleys, seats, pads: "把滑輪調到約肩膀高度", as the site); 掛 (a bar in a rack); 裝上 (attachments: "裝上繩索握把") |

Stance options are short words, not sentences about the reader. They sit in a
segmented control and must fit the item's `max` (10 Latin characters with
five options: about 5 Han characters).

## Splits

| English | zh-Hant |
|---|---|
| Full Body; Full Body A / B | 全身; 全身 A / B |
| Upper / Lower; Upper, Lower A | 上半身 / 下半身; 上半身、下半身 A |
| Push / Pull / Legs; Push, Pull, Legs A | 推 / 拉 / 腿; 推、拉、腿 A |
| Front / Back; Front, Back (split day) | 前側 / 後側 |
| Bro split | 單一部位分化 |
| Chest, Back (bro split day), Shoulders, Arms | 胸, 背, 肩, 手臂 |
| Push day, Leg day, Upper day, Chest day | 推日, 腿日, 上半身日, 胸日 |
| Front day, Back day (Front / Back split) | 前側日, 後側日 |
| %@ day (a day the user named) | %@日 |
| SPLIT | 分化 |

## Health and food

| English | zh-Hant |
|---|---|
| steps | 步數; "%lld 步", "10,000 步" |
| walk; log a walk | 步行; 記錄步行 |
| water; glass; bottle (the member's bottle) | 水, 喝水; 杯; 水瓶 |
| sleep (noun); bedtime | 睡眠; 就寢時間 |
| calories, kcal | 熱量, kcal ("熱量目標", "120 kcal") |
| macros; protein, carbs, fat, fiber | 三大營養素; 蛋白質, 碳水化合物 ("碳水" where a label must be short), 脂肪, 膳食纖維 |
| meal; breakfast, lunch, dinner, snack | 餐點, 一餐; 早餐, 午餐, 晚餐, 點心 |
| weight; weigh-in; body fat | 體重; 量體重; 體脂 |
| BMI, BMR, TDEE | BMI, 基礎代謝率 (BMR), TDEE (kept in Latin letters) |
| lose fat / build muscle / maintain; Stay fit | 減脂 / 增肌 / 維持; 保持健康 |
| cardio ("150–300 minutes of cardio a week") | 有氧運動 ("每週 150–300 分鐘有氧運動") |
| How did you eat today? (check-in) | 今天吃得怎麼樣？ |
| kcal above rest | 比休息時多消耗 %lld kcal |
| Steps during your logged MUSQ workouts don't count | 在 MUSQ 記錄的訓練期間走的步數不計入 |
| the WHO (World Health Organization) | 世界衛生組織 |

**Example phrases** (QuickLogSheet, the Food page, the FAQ): in Chinese the
water and walk logs read digits and unit symbols only (ml, L, oz, km, mi,
min, h; no 杯, 步 or 分鐘), and the food log reads the words of
FoodWords-zh-Hant. Write these exactly, in 「」:

| English example | zh-Hant example |
|---|---|
| “500 ml” or “2 glasses” (water, not understood) | 「500 ml」或「1 L」 |
| Say or type “2 glasses” | 說出或輸入「500 ml」 |
| “30 minutes” or “4,000 steps” (walk, not understood) | 「30 min」或「2 km」 |
| Say or type “walked 30 minutes” | 說出或輸入「30 min」 |
| “2 eggs and a bowl of rice” | 「兩顆蛋和一碗白飯」 |
| 1 bowl of beef pho and 2 eggs (placeholder) | 一碗牛肉麵和兩顆蛋 |
| chicken rice and iced tea (placeholder) | 滷肉飯和珍珠奶茶 |
| “phở bò” or “2 eggs”, or its calories: “phở 450 kcal” | 「滷肉飯」或「兩顆蛋」，或寫上熱量：「滷肉飯 450 kcal」 |
| FAQ “500 ml water”, “walked 30 minutes” or “chicken rice 650 kcal” | 「500 ml」、「30 min」或「牛肉麵 650 kcal」 |
| “2 eggs, not 3” (fix for the AI) | 「蛋是兩顆，不是三顆」 |
| “fried in butter” (note) | 「用奶油煎」 |
| Beef pho, Chicken rice… (My meals name) | 牛肉麵、滷肉飯… |

The FoodWords-zh-Hant tests hold the food phrases above and a negation both
ways: "兩顆蛋和一碗白飯" (egg_boiled 2, vn.com_trang 1), "一碗牛肉麵和兩顆蛋"
(tw.beef_noodle_soup 1, egg_boiled 2), "兩顆水煮蛋" (egg_boiled 2), "滷肉飯"
(tw.lu_rou_fan 1), "滷肉飯 450 kcal", "牛肉麵 650 kcal", "滷肉飯和珍珠奶茶"
(tw.lu_rou_fan 1, tw.bubble_milk_tea 1), "吃了兩顆蛋，沒吃白飯" and "兩顆蛋，白飯沒吃"
(egg_boiled 2 each). The food names hold their words as a name or an other
name written exactly so: 蛋 and 雞蛋 (egg_boiled, named 水煮蛋), 白飯 and 飯
(vn.com_trang), 滷肉飯, 牛肉麵, 珍珠奶茶 (tw.bubble_milk_tea only: the Vietnamese
bubble tea vn.tra_sua_tran_chau takes another name), 香蕉, 牛奶 or 鮮奶, 柳橙汁,
咖啡. FoodWords-zh-Hant: "segment" true, "headFirst" false (the food's word
comes last: 水煮蛋, 滷肉飯), "speechLocales" ["zh-TW"], "particles" empty; the
measure words by unit family (顆, 個, 碗, 杯, 片, 份, 盤, 條, 塊, 根, 瓶, 罐, 盒,
包, 串, 支, 粒, 隻, 匙), fillers (了, 的, 我, 今天, 早上…; 吃 and 喝 are verbs,
which count as fillers), joiners in "and" (和, 跟, 還有, 加, 與, 配), Han digits
in "numbers" (一 二 兩 三 四 五 六 七 八 九, 零) and 十 百 千 萬 in "multipliers",
半 in "fractions" ("半碗") and "halfAfter" ("一碗半"), spellings where the names
need them (蛋 → 雞蛋 only if the egg's names hold 雞蛋), and Taiwanese drink
words in "modifiers" (去冰, 少冰, 微糖, 半糖, 無糖, 全糖, 大杯, 中杯). Food
names: the Taiwanese name in Traditional characters (滷肉飯, 牛肉麵, 珍珠奶茶,
雞排, 蚵仔煎, 鹽酥雞), foreign dishes as Taiwanese write them (越南河粉, 壽司,
拉麵, 西班牙海鮮燉飯), Taiwan words (馬鈴薯, 番茄, 鳳梨, 優格, 起司, 鮪魚), no
romanised words, no amounts as words.

## Push texts and nudges

The push table's `list` is "intl" (Intl.ListFormat zh-Hant: "胸和背", "胸、背和
手臂"), its parts are the bodyPart.* values above, and its nudges are the app's
four nudge keys: "Time to train! 💪" → "該訓練囉！💪", "Drink some water 💧" →
"喝點水吧 💧", "Log your meal 🍽️" → "記錄這一餐 🍽️", "You've got this 🔥" →
"你做得到 🔥". The start sentences put {parts} after a colon: "Training
{parts} now." → "正在訓練：{parts}。" The cheer: "Cheering you on {emoji}" →
"幫你加油 {emoji}".

## Same English, different meaning

| English | Where | zh-Hant |
|---|---|---|
| Back | muscle group (muscleGroup.back) | 背 |
| Back | back button | 返回 |
| BACK / FRONT | body-map views | 背面 / 正面 |
| Back | split day of Front / Back | 後側 |
| Set | one set (noun, button "Set") | 組 |
| set | a verb ("Set your training days") | 設定 |
| Done | habit grid: a day done; button closing a sheet | 完成 |
| Close | button (14 places: sheets, pickers, camera) | 關閉 |
| Close | eating check-in (balance.checkIn.protein.close): nearly reached | 差一點 |
| Log | button; noun | 記錄 |
| Light | model colour | 淺灰 |
| light | weight | 輕 |
| Free | price, plan | 免費 |
| free weights | equipment | 自由重量 |
| Rest | day without training; timer | 休息 |
| Ready / Almost ready / Partly ready / Recovering | recovery status | 已恢復 / 快恢復了 / 部分恢復 / 恢復中 |
| Ready | x-ray chip | 就緒 |
| Lower / Push / Pull | split days | 下半身 / 推 / 拉 |
| lower / push / pull | verbs in cues | 放下 / 推 / 拉 |
| plan | calorie or training plan; subscription | 計畫; 方案 |
| check in / check-in | Balance action; Goal page, weekly | 回報 |
| nudge | friends; reminder notification | 戳一下; 提醒 |
| Stance | the picker | 姿勢 |
| Start %@ | Today's session button ("Start Push day") | 開始：%@ |
| Goal / goal | the member's aim; a number to reach | 目標 |
| Showing up | Balance part | 出席 |
| Hit it / Close / Missed | eating check-in answers; Missed also a Journey day | 達成 / 差一點 / 沒達成 |
| KEY LIFTS | Progress › Strength | 主要動作 |
| Overview · Body · Strength | Progress tabs | 總覽 · 身體 · 肌力 |
| WEEK / MONTH | chart range toggles | 週 / 月 |
| Support | app support; cue title | 支援; 支撐 |
| History | an exercise's sets; weigh-ins | 歷史記錄 |
| exercise | one lift in MUSQ | 動作 |
| exercise | physical activity (Apple's ring, "150 minutes of exercise") | 運動 |

## Lessons from the Spanish, Portuguese and Korean rounds (2026-12-16, 2026-12-17)

The Spanish reviewers fixed about 1,700 strings, the Portuguese about 1,300
and the Korean about 2,400 (with the unify pass). Each lesson below is a
Traditional Chinese rule.

1. **One English term, one Chinese term, in every batch.** All three rounds
   drifted between batches (workout, key lifts, recovery states, Setup,
   weight stack, handle, mat, pad, the leg-press carriage, Showing up, muscle
   group, daily activity, last night, wind-down, history, round, "Finish your
   plan"). Use the tables above; when a word is not there, search the other
   batches' answers and the site before choosing one. Ready / almost ready /
   recovering is always 已恢復 / 快恢復了 / 恢復中. Key lifts → 主要動作. Setup →
   預備姿勢. Weight stack → 配重片. Handle → 握把. Mat → 瑜伽墊. Back pad → 椅背,
   other pads → 護墊. Muscle group → 肌群. Daily activity → 日常活動量. Last
   night → 昨晚. History → 歷史記錄. Controlled → 控制. Brace → 核心繃緊.
2. **No calques of body words.** Soft knees and elbows (above). Long arms →
   手臂伸長. Tall → 挺直 / 站直. Flat back → 背部打直; flat wrist → 手腕打直;
   flat palms → 手掌攤平; flat feet (planted) → 雙腳平踩. Square → 正對前方 /
   保持水平. Shoulders rolling forward → 肩膀往前圓. "Drive" → 踩地發力, 推.
   "Stack" → 疊直 / 在…正上方. Hands level → 與前臂成一直線; thighs level → 大腿
   與地面平行. "hands X to Y" → 改由 Y 出力 (never 交給). "quietly" → 不知不覺.
3. **Nothing that turns a body word into the reader.** Spanish and
   Portuguese had hundreds of adjectives agreeing with the member. Chinese has
   no agreement, but the same trap is a pill that reads as a remark about the
   reader ("挺直！", "慢一點"): name the body part ("上身挺直", "慢慢放下"). A
   friend is named, never 他 / 她.
4. **Cue titles name the thing**, as the site's do: 槓鈴軌跡, 手肘位置, 腳的位置,
   手肘角度, 髖關節鉸鏈, 核心繃緊, 深蹲深度, 握法與肩胛骨, 動作幅度, 身體擺盪, 膝蓋方向,
   頂端夾緊, 腿部發力, 節奏, 手腕堆疊, 肩胛位置, 軀幹角度, 離心下放. Never a sentence
   or a bare fragment ("位置"). The title is also the 常見錯誤 · TITLE banner:
   at most 30 Latin characters, about 15 Han characters.
5. **Pills fit one line first.** Drop 的, 把, 要 and 請 before anything else
   ("要把背部保持打直" → "背部打直"), and check `budget.han_one_line` in each
   item; two lines are allowed but write a terser label first. One English
   pill has one translation in every lift. If `pills.py check --lang zh-Hant`
   finds two pills closer than 4 pt while both are narrower than English, it
   is the line height of the Chinese font (as for Korean): give the label in
   the pair that can take a fuller wording one that shrinks, keep the meaning.
6. **Labels after a colon, not grammar** (rule 3): Spanish had "Alex entrenó
   piernas hoy"; write "Alex 今天練了：腿", "推薦：%@", "加水：%@", "恢復中：%@",
   "開始：%1$@ — %2$@".
7. **Count sentences read for every number.** Portuguese had "0 dia",
   Korean had counts without a counter ("목표 %lld"). Write the counter after
   every number, also in labels: "目標 %2$lld 天", "每週目標 %lld 次", "%2$lld 步中的
   %1$lld 步", "動作 %arg 個". "Goal met in %lld weeks" is a count of weeks, not a
   duration: "達成目標的週數：%lld 週".
8. **Words that read wrong in context.** Pulse (pulse squat) is 脈衝, never
   脈搏. "the model lights X" → "人體模型上的 X 會亮起". "a plate" under the feet
   is a 踏板 or a 槓片 as the English means. "Close" the button is 關閉, never
   差一點 (the Korean round's worst defect: every sheet's close button read
   "almost"). "~" for about is 約. "At the bottom" is 底部, never 地面.
   "turning back at X" → 在 X 折返. 21s labels: "1–7：下半段", "8–14：上半段",
   "15–21：完整動作".
9. **Keep the meaning, keep every word that carries it**: "about
   shoulder-width" keeps 約 ("約與肩同寬"); "or steamed" stays; "Stop
   before…" is not "Stop if…"; "can help" keeps 可以 / 有助於; "Big session
   yesterday" keeps "big"; "Stay under 20 sets" is 少於 (not 以下). Read the
   English twice for qualifiers (about, slightly, only, still, each, first,
   can, so).
10. **Mistakes are what the model shows.** "the hips rise first" is a
    description ("臀部先往上抬。"), not advice; never turn it into "不要…".
11. **Apple's words for Apple things** (鎖定畫面, 設定, 「健康」App, Apple 帳號,
    使用 Apple 登入, 「照片」App, 允許通知, 回復購買項目), and "Apple Watch" in full
    where the English says Watch.
12. **Button words read back in sentences** are the buttons' own words: the
    Add button is 新增, so "Tap Add" → "點一下「新增」"; "Try again" → "再試一次";
    the Today button "Finish your plan" → 完成計畫, and every hint that names it
    says 完成計畫.
13. **The scan and goal-photo limits** say what is used up ("今天的掃描次數已用完",
    "今年的目標照片已全部用完"), never "那是今天的…".
14. **The AI asks and the AI improves are different**: "Ask AI to improve" →
    "問 AI 怎麼改善" (not "讓 AI 改善").
15. **Lower-case lift words in prose** are translated ("push press" → 借力推,
    "Larsen press" → 拉森臥推, never half English); a capitalised "Push Press"
    in the English is a name and stays.
16. **A subscription that is on** is 使用中 / 已啟用 ("你正在使用 Pro 年訂閱"),
    never 開啟 (that is for switches).
17. **Same body part, one word**: hips (臀部 / 髖部 / 髖關節 / 骨盆, by the table
    above), heel (腳跟; front / back heel 前腳腳跟 / 後腳腳跟), top (頂端), bottom
    (底部), chest regions (上胸 / 下胸, as the site), upper arm (上臂), lower leg
    (小腿), palms facing in (掌心相對 / 掌心朝內), hip-width (與髖同寬).
18. **Rounding is not arching**: rounding is 圓背 / 變圓, an arched lower back
    is 拱起; the site's bench "拱背" is a held arch. Never 拱起 for a round back.
19. **Mistake badges** keep one shape inside a lift (a short verb or noun
    phrase: "頸後拉", "下背拱起", "膝蓋內夾"). Stopping short at the top → 沒到頂端
    就停; at the bottom → 沒到底部就停.
20. **Food names** (the Korean and Portuguese food reviews): no amount as words
    inside a name or an aka (一碗, 一片, 一份: the parser takes it as the
    member's amount); digits in parentheses are harmless. One word on one food
    only (珍珠奶茶 is tw.bubble_milk_tea; the Vietnamese one is not). An aka
    that names a different food goes. Keep what the English adds (boiled or
    steamed, container sizes, 去殼, 生重). Check pear / Asian pear, sausage
    kinds, cuts of meat against the English. One spelling per word in names;
    the other common form in aka.
21. **Checker traps**: links keep their path and anchor
    (`https://musq.app/terms.html#friends`). The icon licence is written
    "CC-BY 4.0". Latin words other than exercise names, brands, units and the
    English item's own acronyms are an error: write them in Chinese (深蹲, not
    squat; 世界衛生組織, not WHO). The English possessive of a source ("ExRx's
    setup") is "ExRx 的預備姿勢".

## Twelve example pairs

| English | zh-Hant |
|---|---|
| Keep wrists stacked (pill) | 手腕疊直 |
| Knees soft (pill) | 膝蓋微彎 |
| Lie on the flat bench with your eyes under the bar. | 躺在平板椅上，眼睛位於槓的正下方。 |
| Standing square with locked knees, so the body sways with every press. | 雙腳平行站立、膝蓋鎖死，每推一下身體就跟著晃動。 |
| COMMON MISTAKE | 常見錯誤 |
| Recovering: %@ | 恢復中：%@ |
| Delete %@? | 要刪除「%@」嗎？ |
| You're all set! | 一切就緒！ |
| New PR! %@ %@ 🏆 | 新 PR！%@ %@ 🏆 |
| Use two thin plates, 2.5–5 kg, one under each heel. A thin board works too. | 用兩片 2.5–5 kg 的薄槓片，兩腳腳跟下各墊一片。薄木板也可以。 |
| FREE · %1$#@lessons@ · %2$d MIN, forms %1$d LESSON / %1$d LESSONS | 免費 · %1$#@lessons@ · %2$d 分鐘, form other only: %1$d 堂課 |
| Training {parts} now. (push) | 正在訓練：{parts}。 |

## Decided on 2026-12-25 (the store pictures read once more, picture by picture)

| English | Chinese | Why |
|---|---|---|
| Ingredients (over a meal's foods) | 食物 | 食材 are raw ingredients; the list holds whole dishes |
