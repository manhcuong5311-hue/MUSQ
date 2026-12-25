#!/usr/bin/env python3
"""Checks one translation batch, in any language (2026-12-16).

  check_lang.py --lang es OUT.json BATCH.json

BATCH.json is a batch from `make_batches.py` (rich), `content.py batches`, or
a language round's own batches (Foundations, InfoPlist, widgets, push, food
names, food words): {"items": [...]} or a bare list. Every item has an `id`,
its English (`en`: a string, plural forms {"one", "other"}, or {"format",
"substitutions"}), and the `output` shape its translation must have.
OUT.json is {id: translation} with one entry per item.

Errors (exit 1):
  a missing or unknown id, a wrong shape, an empty value; format specifiers
  (the same arguments and types; positional %1$@ allowed), the language's
  plural forms (es: one + other, "many" accepted), %arg and %#@name@ in
  substitutions, "%%" and lone "%", U+00A0 no-break spaces, "%@ + %@", line
  breaks, ** bold marks, leading and trailing spaces; exercise names kept
  verbatim (exercise_names.txt); MUSQ, Premium, Pro and other protected
  words kept; UPPER CASE kept; longer than the item's `max`; English or
  Vietnamese words left over; a `fixed` value changed; es: ¿…? and ¡…! in
  pairs, written decimals with a comma (2,5 kg), no English thousands
  ("4,000": write 4000, 10.000; pt-BR groups four digits too: 4.000);
  pt-BR: no Spanish ¿, ¡ or ñ the English doesn't have (food names: a
  warning); placeholders like {parts} kept; food names
  (at most 80 characters, unique in the batch, no [translate] mark, the
  words an item `must_include`), size words (build.py's rule), the food
  words file (keys, types, tests on ids FoodTable.json has, the required
  test phrases).
Warnings (printed apart, never fail):
  longer than `target`, same as the English, a one-word exercise name
  changed, Title Case in a short label, end punctuation, symbols (· › → …
  × • “ ”) and emoji that differ, double spaces, a 4-digit number with a
  separator, "Apple Health" not kept; pt-BR: European Portuguese words
  (ecrã, utilizador, telemóvel, pequeno-almoço, registar, "está a" +
  infinitive) and the tu form (tu, teu, tua).

Korean (ko, 2026-12-17; LANGS['ko']):
  no letter case: no UPPER CASE error or warning (and no language gets the
  "upper case here" warning on a translation with no cased letters);
  length: `max` and `target` count Latin characters, so a Hangul syllable
  (or any CJK or full-width character) counts KO_WIDE (1.7) of them: 10.38 pt
  against 6.24 pt for an English label's average character at 12 pt semibold
  (measure_text.swift; 7.42 pt in the mono face, 1.40);
  plural forms: other only; decimals with a point and English thousands
  (2.5 kg, 10,000보) are right;
  MUSQ, Premium, Pro and the other protected words may take a particle
  ("MUSQ는", "iPhone에서"); an exercise name may not (an error: "Barbell
  Bench Press 세트", never "Barbell Bench Press를");
  errors: Latin-script words left (allowed: exercise names, protected words,
  links, units like kg, ml, kcal, min, single letters like V or Y, the
  abbreviations in KO_LATIN_OK, and capitalised names or acronyms the
  English item writes itself), Japanese kana, Han characters or CJK
  punctuation the English doesn't have, the Spanish ¿ ¡ (food names: a
  warning for the Latin and CJK ones);
  warnings: 당신, a particle glued onto %@ (its word's last sound is
  unknown), a particle that doesn't fit a brand word's Korean reading
  ("Premium가": 프리미엄 takes 이), no Title Case warning; en dash ranges may
  be written with ~ (3~5세트);
  food words: "particles" not empty, "headFirst" false.

Japanese (ja) and Traditional Chinese (zh-Hant, Taiwan), 2026-12-18:
  no letter case, as Korean; plural forms: other only; decimals with a point
  and English thousands are right (2.5 kg, 10,000歩);
  length: a kana, kanji or Han character (or CJK punctuation, any wide
  character) counts 1.8 Latin characters in Japanese, 1.9 in Chinese: 11.08 pt
  in Hiragino Sans and 11.92 pt in PingFang TC against 6.24 pt, 12 pt
  semibold, the app's face through CoreText fallback (measure_text.swift);
  a Latin word may stand straight against the language's own characters
  ("MUSQで", "使用MUSQ", "Barbell Squatのフォーム"), spaced or not;
  errors: English and Latin-script words left (allowed as for Korean, and OK
  and App), Simplified Chinese characters (ICU's Hans-Hant table
  below: in Chinese the ones Big5 doesn't hold, in Japanese the ones JIS
  doesn't), Hangul (and kana in Chinese) the English doesn't have, the
  Spanish ¿ ¡, a full-width ％ (food names: a warning for the Latin, kana
  and Hangul ones);
  warnings: あなた (ja), 您 (zh-Hant: Taiwan's app UI says 你); a space
  between two Japanese or two Chinese characters; a half-width , or . right
  after one (、。 and ，。); Chinese forms Japanese doesn't use (个, 无, 气)
  and Simplified forms Big5 also holds that Taiwan rarely writes (体, 后, 万);
  Mainland words in Chinese (視頻, 設置, 用戶, 信息, 質量, 默認, 登錄, 軟件,
  屏幕, 網絡, 鼠標, 文件夾 and a few more: Taiwan says 影片, 設定, 使用者,
  訊息, 品質, 預設, 登入, 軟體, 螢幕, 網路, 滑鼠, 資料夾); half-width
  katakana, full-width digits and letters; 。！？： end a sentence as . ! ? :
  do, 「」『』 stand for “ ”, ・ for ·, 〜 ～ ~ for an en dash range, and …… or
  —— for … or —;
  Simplified characters in a size word: an error; in a food's other names
  (aka): a warning (dictation in the language never writes them);
  food words: "headFirst" false, "segment" true.

German (de) and French (fr), 2026-12-19 (LANGS: `latin`; German also
`compound`, `nouns`, `group4`):
  length: Latin characters against the batch's `max` and `target`, as es and
  pt-BR (no width factor): 6.23 pt a character in German, 6.01 in French,
  6.00 English, 6.02 es, 6.15 pt-BR (40 cue pills, 12 pt semibold,
  measure_text.swift);
  plural forms: de one + other; fr one + other, "many" accepted (French
  "one" is also 0 and 1.5);
  decimals with a comma (2,5 kg); thousands: German 4.000 and 10.000, French
  a narrow no-break space (10 000, U+202F): a point there, or a plain space
  where the English groups the number, is a warning; German 18.30 Uhr and
  19.12. are no decimals; "Version 1.5" is not one either;
  German capitalises every noun: no Title Case warning, a size word is a noun
  (a warning when none of its words has a capital); UPPER CASE is kept (ß in
  capitals is SS or ẞ); both: a warning where the English starts with a
  capital and the translation with a small letter;
  German: a one-word exercise name or protected word may start or end a
  hyphen compound (Plank-Variante, MUSQ-Konto, Premium-Abo); a name of
  several words stands alone (an error: "Technik beim Back Squat", never
  "Back-Squat-Technik" or "Back Squat-Technik"; "Apple Watch" likewise);
  errors: English words left (ENGLISH_STRONG and ENGLISH_MORE, less the
  words the language shares, LATIN_SHARED: German in, was, will, also,
  Protein, French on, or, but, calories, train, muscle; less the loanwords:
  the glossary's ```loanwords block, words split by commas, spaces or lines,
  else LOANWORDS; the name of an English possessive, Farmer's, is a name),
  Spanish, Portuguese or French function words in German, Spanish or
  Portuguese ones in French (LATIN_FOREIGN; a word the English item writes,
  "et al.", is allowed), ¿ ¡, Chinese, Japanese and Korean characters,
  Vietnamese letters (food names: warnings);
  warnings: English gym words (ENGLISH_WEAK and glutes, lats, dumbbell...);
  German Sie, Ihr, Ihnen inside a sentence (the app says du), ae/oe/ue for
  ä/ö/ü (fuer, ueber, Uebung, zurueck, Groesse...); French vous, votre, vos
  (the app says tu), a plain space or none before : ; ! ? where the English
  has the mark (U+00A0 before :, U+202F or U+00A0 before ; ! ?), « » without
  U+00A0 inside; quotes: German „…“ or »…«, French « … » for the English
  “…”, straight quotes "…"; both ' and ’; a soft hyphen (U+00AD: CoreText
  breaks there without a hyphen); a pill word longer than the pill's line
  (budget.one_line) in a label that wraps: it breaks inside itself, with no
  hyphen, or overflows (pills.py check measures it);
  food words: "headFirst" true in French (an error), false in German (a
  warning), "segment" false.

Italian (it) and Indonesian (id), 2026-12-20 (LANGS: `latin`; Indonesian also
`group4`; de and fr are checked as before):
  length: Latin characters against the batch's `max` and `target`, as es,
  pt-BR, de and fr (no width factor): on the same 40 cue pills, 12 pt
  semibold (measure_text.swift), 5.84 pt a character in Italian, 6.18 in
  Indonesian, 6.14 in English (6.12 fr, 6.24 de); both run about 20-30 %
  more characters than English, which the batches' limits already take (UI
  `max` 1.4 x + 4, `target` 1.2 x + 2; a pill may wrap to two lines);
  plural forms: it one + other, "many" accepted; id other only (a "one" form
  is an error, as in Korean); size words take one + other in both (build.py,
  FoodLanguage.pluralCategory): Indonesian writes the same word twice (a
  warning when the two differ);
  decimals with a comma (2,5 kg), thousands with a point (10.000): Italian
  writes four digits bare, as its formatter does (4000; "4.000" a warning, as
  in Spanish), Indonesian groups them (4.000); a time with a point (alle
  18.30, pukul 07.30, or the English's 7:30) and "versione 1.5", "versi 1.5"
  are no decimals;
  errors: English words left (ENGLISH_STRONG and ENGLISH_MORE, less
  LATIN_SHARED: Italian in, more, spine; Indonesian protein, edit; less the
  loanwords: the glossary's ```loanwords block, else its "Allowed loanwords:"
  line, else LOANWORDS; entries split by commas or lines, an entry of
  several words is a phrase allowed whole ("personal trainer", "good
  morning": "good" alone is still English), no English -s plural; less an
  Italian elided article or preposition (all’, dell’, un’); less an acronym
  the English writes among small letters (WHO, US, CC BY); the name of an
  English possessive, Farmer's, is a name), Spanish, Portuguese or French
  function words in Italian (LATIN_FOREIGN; con, la, le, per, come, non, del,
  al, lo, no, do, il, un, ce, qui, sua, e, a, di, da, in, se, su, tu, una are
  Italian too), ¿ ¡, Chinese, Japanese and Korean characters, Vietnamese
  letters (food names: warnings);
  warnings: English gym words (as German and French); Italian: Lei, Suo,
  Sua, Suoi, Sue inside a sentence (the app says tu), E' or e' for È or è
  (and perche', piu', gia', attivita'...), perchè for perché, é alone for
  è, para, pero, donde, sin, est, de, os, é (Spanish, Portuguese or French,
  or a rare Italian word); Indonesian: Anda (the app says kamu), Malaysian
  Malay words (kereta, percuma, cuba, pautan, kemas kini, tetingkap, papar,
  fail as file and a few more), a noun doubled after a number ("3 set-set",
  "beberapa latihan-latihan"), letters with accents outside names that the
  English doesn't have; both: straight quotes "…" (Italian «…» or “…”,
  Indonesian “…”), both ' and ’, a soft hyphen, a pill word longer than the
  pill's line (a long affixed Indonesian word, "dipertahankan", breaks inside
  itself: pills.py check measures it);
  food words: "headFirst" true and "segment" false (errors); Italian
  "elisions" empty (a warning: l’, d’, un’, dell’, all’...).
"""
import argparse, importlib.util, json, os, re, sys, unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
FOOD_TABLE = os.path.join(ROOT, 'GymWorkout', 'Resources', 'FoodTable.json')
FOOD_WORDS_TEMPLATE = os.path.join(ROOT, 'Tools', 'food-table', 'FoodWords-template.json')
BUILD_PY = os.path.join(ROOT, 'Tools', 'food-table', 'build.py')

NAMES = sorted({n.strip() for n in open(os.path.join(HERE, 'exercise_names.txt'), encoding='utf-8')
                if n.strip() and not n.startswith('#')}, key=len, reverse=True)
# Kept character for character (an error when dropped).
PROTECTED = ['MUSQ', 'Premium', 'Pro', 'iPhone', 'iPad', 'Apple Watch', 'App Store', 'OpenAI', 'Google',
             'TikTok', 'Instagram', 'Facebook', 'Epley', 'Mifflin-St Jeor', '1RM', 'RIR', 'RPE', 'EMG',
             'MVIC', 'kcal']
# Kept as a rule, but a sentence about Apple's Health app may say its local name.
SOFT_PROTECTED = ['Apple Health']

# CLDR plural categories a String Catalog asks for, by language.
LANGS = {
    'es': dict(forms=('one', 'other'), accepted=('many',), inverted=True, decimal=','),
    'pt-BR': dict(forms=('one', 'other'), accepted=('many',), decimal=',', group4=True, not_spanish=True,
                  brazilian=True),
    'pt': dict(forms=('one', 'other'), accepted=('many',), decimal=','),
    'fr': dict(forms=('one', 'other'), accepted=('many',), decimal=',', latin='fr'),
    'it': dict(forms=('one', 'other'), accepted=('many',), decimal=',', latin='it'),
    'id': dict(forms=('other',), decimal=',', group4=True, latin='id'),
    'de': dict(forms=('one', 'other'), decimal=',', group4=True, latin='de', compound=True, nouns=True),
    'nl': dict(forms=('one', 'other'), decimal=','),
    'vi': dict(forms=('other',), decimal=','),
    'ja': dict(forms=('other',), decimal='.', caseless=True, wide=1.8, wide_what='a kana or kanji', cjk='ja'),
    'ko': dict(forms=('other',), decimal='.', caseless=True, wide=1.7, korean=True),
    'zh-Hans': dict(forms=('other',), decimal='.'),
    'zh-Hant': dict(forms=('other',), decimal='.', caseless=True, wide=1.9, wide_what='a Chinese character',
                    cjk='zh-Hant'),
    'ru': dict(forms=('one', 'few', 'many', 'other'), decimal=','),
    'uk': dict(forms=('one', 'few', 'many', 'other'), decimal=','),
    'pl': dict(forms=('one', 'few', 'many', 'other'), decimal=','),
}
DEFAULT_LANG = dict(forms=('one', 'other'), accepted=(), decimal='.')

SPEC = re.compile(r'%(?:(\d+)\$)?([-+#0]*\d*(?:\.\d+)?)(lld|llu|ld|lu|d|u|f|lf|@|s|e|g)')
SUBST = re.compile(r'%(?:(\d+)\$)?#@(\w+)@')
ANY_SPEC = re.compile(r'%%|%arg|%(?:\d+\$)?#@\w+@|%(?:\d+\$)?[-+#0]*\d*(?:\.\d+)?(?:lld|llu|ld|lu|d|u|f|lf|@|s|e|g)')

# English words that are never Spanish (nor French, Portuguese, Italian...).
ENGLISH_STRONG = set('''the and your you with this that these those from into about after before when while which
what will would should could our they their there here is are was were been have had not or of to in on at by it
its if than then but up out off down over under just only also each every any some all more less today week weeks
day days goal goals meal meals steps sleep water weight log logged daily calories protein carbs tap open save
cancel done edit delete add remove share settings profile progress friends train exercises exercise muscle
muscles chest shoulders arms legs knees hips elbows feet hands back keep hold'''.split())
# Gym words some languages borrow: a warning only.
ENGLISH_WEAK = set('set sets rep reps workout workouts streak preset presets warm-up warmup cooldown recovery'.split())
# Letters only Vietnamese writes (â, ê, ô are French and Portuguese too).
VIETNAMESE = re.compile('[ăđơưĂĐƠƯạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]')
EMOJI = re.compile('[\U0001F000-\U0001FAFF☀-➿⬀-⯿️]')
# pt-BR: letters only Spanish writes, and European Portuguese words with
# their Brazilian ones (a warning: Brazil says tela, usuário, celular, café da
# manhã, registrar, "está + gerúndio", você).
SPANISH_ONLY = '¿¡ñÑ'
EUROPEAN_PT = [
    (re.compile(r'(?<![\w-])ecrãs?(?![\w-])', re.I), 'tela'),
    (re.compile(r'(?<![\w-])utilizador(?:es|as?)?(?![\w-])', re.I), 'usuário'),
    (re.compile(r'(?<![\w-])telemóve(?:l|is)(?![\w-])', re.I), 'celular'),
    (re.compile(r'(?<![\w-])pequenos?-almoços?(?![\w-])', re.I), 'café da manhã'),
    (re.compile(r'(?<![\w-])regist(?:ar|o|os|e|es|em|ei|ou|ado|ada|ados|adas|amos|ando)(?![\w-])', re.I), 'registrar, registro'),
    (re.compile(r'(?<![\w-])est(?:á|ás|ão|amos|ava|avam|ive|eve)\s+a\s+[^\W\d_]+(?:ar|er|ir)(?![\w-])', re.I),
     'está + gerúndio ("está fazendo")'),
    (re.compile(r'(?<![\w-])(?:tu|teu|teus|tua|tuas|contigo)(?![\w-])', re.I), 'você, seu, sua'),
]
SYMBOLS = ['·', '›', '→', '…', '×', '•', '“', '”', '✓', '—', '–']
WORD = re.compile(r"[^\W\d_]+(?:[-'’][^\W\d_]+)*")

# Korean (ko). A character as wide as a Hangul syllable: Hangul, CJK and
# full-width forms; `max` and `target` count Latin characters, so one of
# these counts LANGS['ko']['wide'] of them (10.38 pt against 6.24 pt at 12 pt
# semibold: measure_text.swift, Apple SD Gothic Neo through CoreText fallback).
WIDE = re.compile('[ᄀ-ᇿ⺀-〾ぁ-㏿㐀-䶿一-鿿ꥠ-꥿'
                  '가-힣ힰ-퟿豈-﫿︰-﹏！-｠￠-￦]')
# A run of Latin letters (Hangul is a "word" character too, so WORD would
# keep "EZ바" whole).
LATIN_RUN = re.compile(r"[A-Za-zÀ-ɏ]+(?:[-'’.][A-Za-zÀ-ɏ]+)*")
# Latin a Korean string may hold besides exercise names, protected words and
# links: units, and the abbreviations Korean writes in Latin letters.
KO_LATIN_OK = set('''kg lb lbs g mg mcg µg cm mm m km mi ml mL l L dl oz fl kcal cal kJ h hr min sec s ms ft bpm
mmHg AI BMI BMR TDEE PR EZ AB ID iOS iPadOS watchOS macOS iCloud Siri Apple Face Touch Wi-Fi Bluetooth GPS SNS
USB PDF CSV URL QR TV REM HRV VO2max UV LED DM FAQ CC-BY HIIT RDL TRX DOMS'''.split())
KANA = re.compile('[ぁ-ヿㇰ-ㇿｦ-ﾟ]')
HAN = re.compile('[㐀-䶿一-鿿豈-﫿\U00020000-\U0003134f]')
CJK_PUNCT = re.compile('[、。「-』，．！？]')
# A particle whose form depends on how the word before it ends, glued onto
# %@ (whose word is unknown): a warning.
KO_GLUED = re.compile(r'%(?:\d+\$)?@(이에요|예요|이었|였|이랑|으로|이라|이나|은|는|이|가|을|를|과|와|로|랑|라|나)')
# Brand and Apple words, and whether their Korean reading ends in a consonant
# (프리미엄, 아이폰) or a vowel (머스크, 프로): the particle after them follows it.
KO_READS = {'MUSQ': ('머스크', False), 'Pro': ('프로', False), 'Premium': ('프리미엄', True),
            'iPhone': ('아이폰', True), 'iPad': ('아이패드', False), 'Apple Watch': ('애플 워치', False),
            'Apple Health': ('애플 헬스', False), 'App Store': ('앱 스토어', False), 'AI': ('에이아이', False)}
KO_PAIRS = [('이에요', '예요'), ('이었', '였'), ('이랑', '랑'), ('으로', '로'), ('이라', '라'), ('이나', '나'),
            ('은', '는'), ('이', '가'), ('을', '를'), ('과', '와')]
KO_WRONG = {w: re.compile(r'(?<![\w-])' + re.escape(w) + '(' + '|'.join(v if final else c for c, v in KO_PAIRS)
                          + r')(?![가-힣])') for w, (_, final) in KO_READS.items()}
EMAILS_DOMAINS = re.compile(r'\S+@\S+\.\w+|\b[\w-]+\.(?:app|com|org|net|io|html)\b\S*')

# Japanese (ja) and Traditional Chinese (zh-Hant, Taiwan). Through CoreText
# fallback the app's face draws kana and kanji in Hiragino Sans
# (.HiraKakuInterface-W5), 11.08 pt at 12 pt semibold, and Han in PingFang TC
# (.PingFangUITextTC-Semibold), 11.92 pt: LANGS' `wide` 1.8 and 1.9 against
# 6.24 pt (measure_text.swift). Punctuation between characters is about as
# wide (、，： 11.5-12.1 pt, 「」（） about 10), 。！？ at the end narrower
# (5.5-9.1), so a label ending in one is counted a little long.
# Latin they may hold besides Korean's: OK, and App as Apple writes it (ヘルスケアApp, 打開 App).
CJK_LATIN_OK = KO_LATIN_OK | {'OK', 'App', 'Apps'}
HANGUL = re.compile('[\u1100-\u11ff\u3130-\u318f\ua960-\ua97f\uac00-\ud7a3\ud7b0-\ud7ff\uffa0-\uffdc]')
HALF_KANA = re.compile('[\uff66-\uff9f]')
FULL_ALNUM = re.compile('[\uff10-\uff19\uff21-\uff3a\uff41-\uff5a]')
# A kana or kanji, a Han character; a space between two, or a half-width
# comma or period after one.
JA_LETTER = '\u3041-\u30ff\u31f0-\u31ff\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\u3005\u3006'
HAN_LETTER = '\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff'
JA_SPACE = re.compile('[%s、。」』][ \u3000]+[%s「『]' % (JA_LETTER, JA_LETTER))
ZH_SPACE = re.compile('[%s，。、：；」』][ \u3000]+[%s「『]' % (HAN_LETTER, HAN_LETTER))
JA_COMMA = re.compile('[%s][,.]' % JA_LETTER)
ZH_COMMA = re.compile('[%s][,.]' % HAN_LETTER)
# Full-width end marks read as the English ones, and closing brackets.
CJK_END = str.maketrans('。．！？：', '..!?:')
# Marks Japanese and Chinese write for the English ones: 「」『』 for “ ”, ・
# or ‧ for ·, 〜 ～ ~ for an en dash range; … and — may be doubled.
CJK_SYMBOLS = {'“': '“「『', '”': '”」』', '·': '·・‧', '–': '–~〜～'}
# Japanese: Chinese forms JIS holds but Japanese doesn't write (the Japanese
# kanji after each).
JA_CHINESE = {'个': '個', '无': '無', '从': '従', '决': '決', '况': '況', '凉': '涼', '册': '冊', '弃': '棄',
              '梦': '夢', '烟': '煙', '盖': '蓋', '粮': '糧', '耻': '恥', '韵': '韻', '犹': '猶', '价': '価',
              '气': '気', '坏': '壊', '网': '網', '杰': '傑', '听': '聴', '冲': '沖, 衝'}
# Chinese: Simplified forms Big5 holds that are the Traditional word too, so
# never flagged (丑 小丑, 干 干擾, 占 占卜, 沉 沉重...).
ZH_TRADITIONAL_TOO = set('丑凄占厘尸干彷征挽斗朴杆杰沉泄舍采佣喂踊苧蔂漓')
# Mainland words, written in Traditional or Simplified, and Taiwan's.
ZH_MAINLAND = [('視頻 视频', '影片'), ('設置 设置', '設定'), ('用戶 用户', '使用者'), ('信息', '訊息, 資訊'),
               ('質量 质量', '品質'), ('默認 默认', '預設'), ('登錄 登录', '登入'), ('軟件 软件', '軟體'),
               ('屏幕', '螢幕'), ('網絡 网络', '網路'), ('鼠標 鼠标', '滑鼠'), ('文件夾 文件夹', '資料夾'),
               ('硬件', '硬體'), ('智能', '智慧'), ('搜索', '搜尋'), ('鏈接 链接', '連結'), ('短信', '簡訊'),
               ('應用程序 应用程序', '應用程式'), ('激活', '啟用'), ('實時 实时', '即時'), ('反饋 反馈', '回饋'),
               ('賬號 账号', '帳號'), ('賬戶 账户', '帳戶'), ('二維碼 二维码', 'QR 碼'), ('互聯網 互联网', '網際網路'),
               ('打印', '列印'), ('文檔 文档', '文件'), ('存儲 存储', '儲存'), ('緩存 缓存', '快取'),
               ('交互', '互動'), ('俯臥撐 俯卧撑', '伏地挺身'), ('平板支撐 平板支撑', '棒式'),
               ('杠鈴 杠铃', '槓鈴'), ('鍛煉 锻炼', '鍛鍊')]

# German (de) and French (fr), 2026-12-19.
LATIN_LANGUAGE = {'de': 'German', 'fr': 'French', 'it': 'Italian', 'id': 'Indonesian'}
# ENGLISH_STRONG words that are words of the language too: never a leftover
# there (German in, was, will, also, Protein, Profile (plural), Not; French
# on, or, but (goal), calories, train (en train de), muscle; Italian in, more
# (blackberries), spine (thorns, fish bones); Indonesian protein, edit (Apple's
# Indonesian "Edit")).
LATIN_SHARED = {'de': set('in was will also protein profile not'.split()),
                'fr': set('or on but calories train muscle muscles'.split()),
                'it': set('in more spine'.split()),
                'id': set('protein edit'.split())}
# More English, neither German nor French (an error, as ENGLISH_STRONG): words a
# half-translated string keeps. Words the languages share or borrow are left
# out (start, stop, show, see, find, her, sorry, low, high, plan, normal,
# large, machine, foot, minutes, biceps...).
ENGLISH_MORE = set('''yes please thanks thank hello welcome nothing something anything everything everyone someone
without within through between against around because since until already always never often maybe ready how why
who where can does did doesn didn isn aren won let my we us she him his them yours new next first best good great
easy hard heavy slow full left right skip try retry again choose select view hide learn read write get make take
sign accept decline search food eat breakfast time seconds hours month months year years friend account forearms
wrist wrists ankle ankles shoulder knee elbow neck head thigh thighs spine cable bench rope floor'''.split())
# English gym slang a German or French string may still hold: a warning, as ENGLISH_WEAK.
LATIN_WEAK_MORE = set('glutes quads hamstrings calves lats traps delts grip dumbbell dumbbells barbell barbells'.split())
# Loanwords the language's glossary allows (never a leftover): the glossary's
# ```loanwords block (words split by commas, spaces or lines; # starts a
# comment) if it has one, else these. A plural in -s counts too.
LOANWORDS = {'de': 'Workout Training Warm-up Cool-down Cardio Core Split Coach Fitness Gym Tracker Tempo',
             'fr': 'cardio coach fitness gym tempo',
             # Italian and Indonesian (2026-12-20): split by commas, an entry of several
             # words a phrase. Italian says account (Apple's "Account Apple") and full
             # body (a split's name); Indonesian set and rep as its gyms do, streak as its
             # apps do; both gyms call the hinge a good morning ("good" alone stays English).
             'it': 'workout, fitness, cardio, core, stretching, coach, personal trainer, gym, tempo, timer, account, '
                   'full body, good morning',
             'id': 'gym, workout, cardio, core, set, rep, split, coach, personal trainer, fitness, timer, streak, '
                   'good morning'}
_LOANS = {}
# Spanish, Portuguese and French function words that are not words of the
# language (an error; a word the English item itself writes is allowed:
# "et al.", "chili con carne"). Not German: des, du, das, da, um, so, die,
# mais (Mais), na, ne ('ne Pause), au, sa, do (weekday abbreviations).
# Not flagged in French: de, la, le, les, que, une, ou, pour, en, a, es (tu
# es), y (il y a), su, sus, son, tu, mi, os, dos, nos, entre, sobre.
LATIN_FOREIGN = {
    'de': set('''el los del al con para por pero muy más también una unos unas usted ustedes este esta estos estas
está están y que sin cuando desde hasta sobre entre su sus lo le les você vocês não com uma seu sua seus suas pelo
pela ao aos às é muito isso isto em dos nos nas os no une un et est pour avec dans sur pas vous votre vos nous ce
cette ces qui ou où aux très sont être de en la'''.split()),
    'fr': set('''el los del al con para por pero muy más también una uno unos unas usted ustedes este esta estos estas
está están cuando desde hasta lo você vocês não com um uma seu sua seus suas pelo pela ao aos às é muito isso isto em
nas das da na no'''.split()),
    # Italian (2026-12-20). Not flagged, being Italian too: con, la, le, per, come,
    # non, e, a, di, da, in, se, su, tu, una, del, al, lo, no, do, il, un, ce, qui,
    # sua, ne, si, o, ma, es (ad es.), son, pro, mais (corn), plus, pelo (hair),
    # pela (peels), com (com’è). An elided piece (all’altezza) is no English word
    # either (IT_ELIDED).
    'it': set('''el los las usted ustedes muy más también unos unas este esta estos estas esto está están cuando
desde hasta entre sus que qué por hay aquí ahora siempre bien mucho muchos você vocês não um uma seu seus suas ao aos às
muito isso isto em dos nos nas das ou são então já até ser avec pour les des très dans sur pas vous votre vos nous
notre cette ces où aux sont être et une du au en elle sans chaque tout à y'''.split()),
    'id': set(),
}
# A word both a leftover and a word of the language (French las, weary): a warning.
# Italian: para (parries), pero (pear tree; però), donde (whence), sin (sin.,
# left), est (east), de (de’), os (bone).
LATIN_FOREIGN_WARN = {'de': {'las'}, 'fr': {'las'}, 'it': set('para pero donde sin est de os'.split()), 'id': set()}
# German formal address, capitalised inside a sentence: a warning (the app says du).
DE_FORMAL = re.compile(r'(?<![\w-])(Sie|Ihr|Ihre|Ihren|Ihrem|Ihrer|Ihres|Ihnen)(?![\w-])')
# German ae, oe, ue for ä, ö, ü: whole words, then stems anywhere in a word.
DE_ASCII_WORDS = {'fuer'}
DE_ASCII_STEMS = ('ueber', 'uebung', 'zurueck', 'groesse', 'waehl', 'koenn', 'muess', 'fruehstueck', 'schluessel',
                  'naechst', 'spaeter', 'hinzufueg', 'koerper', 'ruecken', 'huefte', 'fuesse', 'saetze', 'aender',
                  'fuehr')
# French: you is tu (ton, ta, tes) in the app: vous, votre, vos are a warning.
FR_VOUS = {'vous', 'votre', 'vos'}
# The closing marks after a sentence's end mark in German and French.
LATIN_END = re.compile('([.:!?…])["”’)\\]»«“  ]*\\s*$')

# Languages with their own quotes (latin_quotes); Indonesian writes the English “…”.
LATIN_QUOTES = {'de', 'fr', 'it'}

# Italian (it) and Indonesian (id), 2026-12-20.
LATIN_NEW = {'it', 'id'}
# Italian elided articles and prepositions: the piece before the apostrophe
# ("all’altezza", "dell’esercizio", "un’ora") is Italian, never English "all".
IT_ELIDED = set('''l d un dell all dall nell sull coll pell quest quell bell sant tutt senz nient c m t s v n gl anch
com dov cos quand ch mezz tant quant grand vent trent nessun'''.split())
# Italian formal address, capitalised inside a sentence: a warning (the app says tu).
IT_FORMAL = re.compile(r'(?<![\w-])(Lei|Suo|Sua|Suoi|Sue)(?![\w-])')
# An apostrophe for an accent: E' for È, perche' for perché, attivita' for
# attività (an elision's apostrophe has a letter after it; po’, di’, fa’ are right).
IT_APOSTROPHE_ACCENT = re.compile(
    r"(?<![\w’'])(E|e|perche|poiche|finche|affinche|nonche|benche|purche|piu|giu|cosi|gia|pero|puo|cioe|citta|eta"
    r"|attivita|velocita|intensita|qualita|quantita|capacita|mobilita|stabilita|difficolta|liberta)['’](?![^\W\d_])",
    re.I)
# The wrong accent: perchè for perché; é alone for the verb è.
IT_WRONG_GRAVE = re.compile(r"(?<![\w’'])(perch|poich|finch|affinch|nonch|bench|purch|ventitr|trentatr|n|s)è(?!\w)",
                            re.I)
IT_E_ACUTE = re.compile(r"(?<![\w’'])[éÉ](?![\w’'])")
# Indonesian: "Anda" is the formal you (the app says kamu, -mu); Malaysian Malay
# words with the Indonesian ones; a noun doubled after a number or a quantity
# word ("3 set-set": the number already says it).
ID_ANDA = re.compile(r'(?<![\w-])[Aa]nda(?:lah|pun|kah|nya)?(?![\w-])')
MALAY_WORDS = [
    (r'kereta', 'mobil (in Indonesian kereta is a train)'),
    (r'percuma', 'gratis (in Indonesian percuma is "in vain")'),
    (r'(?:cuba|cubalah|mencuba|dicuba|percubaan)', 'coba, mencoba, uji coba'),
    (r'pautan', 'tautan'),
    (r'(?:mengemas|dikemas|kemas)\s*kini', 'perbarui, pembaruan'),
    (r'tetingkap', 'jendela'),
    (r'papar(?:kan)?', 'tampilkan'),
    (r'fail', 'berkas, file (a failure: gagal)'),
    (r'akaun', 'akun'),
    (r'kata\s+laluan', 'kata sandi'),
    (r'muat\s+turun', 'unduh'),
    (r'muat\s+naik', 'unggah'),
    (r'tetapan', 'pengaturan'),
    (r'mesej', 'pesan'),
    (r'nombor', 'nomor'),
    (r'minit', 'menit'),
    (r'kerana', 'karena'),
    (r'sahaja', 'saja'),
    (r'senaman', 'latihan, olahraga'),
    (r'telefon', 'telepon, ponsel'),
]
MALAY_PATS = [(re.compile(r'(?<![\w-])(?:' + p + r')(?![\w-])', re.I), indo) for p, indo in MALAY_WORDS]
ID_DOUBLED = re.compile(r'(?<![\w-])(?:\d[\d.,]*|%(?:\d+\$)?l{0,2}[du@]|satu|dua|tiga|empat|lima|enam|tujuh|delapan'
                        r'|sembilan|sepuluh|sebelas|seratus|seribu|belas|puluh|ratus|ribu|beberapa|banyak|sejumlah)'
                        r'\s+(?P<w>[^\W\d_]+)-(?P=w)(?![\w-])', re.I)
# A time with a point (alle 18.30, pukul 07.30) after these words, and a version
# number: no decimal.
TIME_BEFORE = {'it': re.compile(r'\b(?:ore|h|le|alle|dalle|delle)\s*$', re.I),   # dopo le, entro le, prima delle
               'id': re.compile(r'(?:\bpukul|\bpkl\.|\bpkl|\bjam|\bhingga|\bsampai|\bmulai)\s*$', re.I)}
VERSION_BEFORE = {'it': re.compile(r'versione\s?$', re.I), 'id': re.compile(r'versi\s?$', re.I)}

UNIT_FAMILIES = set('''bowl plate serving glass handful tbsp tsp spoon pot pan basket fruit piece slice roll skewer
stick can bottle box pack bar ball loaf tuber ear whole chunk jar shaker segment pair bunch block scoop shot fillet
wedge'''.split())
FOOD_LIST_KEYS = {'particles', 'speechLocales', 'unitsBeforeNumber', 'unitsAfterFood', 'numberJoiners', 'halfAfter',
                  'links', 'inNames', 'and', 'with', 'verbs', 'negatedVerbs', 'meals', 'contrasts', 'leadJoiners',
                  'modifiers', 'fillers', 'stopwords', 'kcal', 'protein', 'fat', 'carbs', 'dateWords',
                  'dayParts', 'timeUnits', 'hourUnits', 'timeBefore', 'currencies', 'plainWords', 'friedWords'}
FOOD_NUMBER_MAPS = {'weights', 'numbers', 'multipliers', 'fractions'}
FOOD_WORD_MAPS = {'synonyms', 'spellings', 'usual'}
# May stay empty in a language that has no such words.
FOOD_MAY_BE_EMPTY = {'particles', 'unitsBeforeNumber', 'spellings', 'dateWords', 'synonyms', 'inNames'}


class Report:
    def __init__(self):
        self.errors, self.warnings = [], []

    def error(self, iid, text):
        self.errors.append((iid, text))

    def warn(self, iid, text):
        self.warnings.append((iid, text))


def short(v, n=90):
    s = v if isinstance(v, str) else json.dumps(v, ensure_ascii=False)
    s = s.replace('\n', '\\n')
    return s if len(s) <= n else s[:n - 1] + '…'


def specs(s):
    """(position or None, flags, type) of every plain specifier, %% and %#@x@ left out."""
    s = SUBST.sub('', s.replace('%%', ''))
    return [(m.group(1), m.group(2), m.group(3)) for m in SPEC.finditer(s)]


def spec_problem(en, tr):
    e, t = specs(en), specs(tr)
    if len(e) != len(t):
        return f'{len(e)} format specifiers in English, {len(t)} here ({[x[2] for x in e]} vs {[x[2] for x in t]})'
    if not t:
        return None
    if all(x[0] is None for x in t):
        if [x[1:] for x in e] != [x[1:] for x in t]:
            return f'specifier types or order differ: {["%" + x[1] + x[2] for x in e]} vs {["%" + x[1] + x[2] for x in t]}'
        return None
    if any(x[0] is None for x in t):
        return 'positional and plain specifiers mixed: number them all (%1$@, %2$lld)'
    want = {}
    for i, x in enumerate(e):
        want[int(x[0]) if x[0] else i + 1] = x[1:]
    got = {}
    for x in t:
        pos = int(x[0])
        if pos in got:
            return f'argument {pos} used twice'
        got[pos] = x[1:]
    if got != want:
        return f'positional specifiers do not match the English arguments: {want} vs {got}'
    return None


def lone_percents(s):
    return len(re.findall(r'%', ANY_SPEC.sub('', s)))


def word_pattern(w):
    return re.compile(r'(?<![\w-])' + re.escape(w) + r'(?![\w-])')


def glued_pattern(w):
    """The word, with a Korean particle allowed after it ("MUSQ는", "iPhone에서")."""
    return re.compile(r'(?<![\w-])' + re.escape(w) + r'(?![A-Za-z0-9_-])')


def cjk_pattern(w):
    """The word with no Latin letter, digit, _ or - against it: Japanese and
    Chinese write a Latin word straight against their own ("MUSQで", "使用MUSQ")."""
    return re.compile(r'(?<![A-Za-z0-9À-ɏ_-])' + re.escape(w) + r'(?![A-Za-z0-9À-ɏ_-])')


def compound_pattern(w):
    """The word with no letter, digit or _ against it, a hyphen allowed: German
    joins a one-word name into a compound ("MUSQ-Konto", "Premium-Abo", "Plank-Variante")."""
    return re.compile(r'(?<!\w)' + re.escape(w) + r'(?!\w)')


NAME_PATS = [(n, word_pattern(n)) for n in NAMES]
PROTECTED_PATS = [(w, word_pattern(w)) for w in PROTECTED]
SOFT_PATS = [(w, word_pattern(w)) for w in SOFT_PROTECTED]
PROTECTED_GLUED = [(w, glued_pattern(w)) for w in PROTECTED]
SOFT_GLUED = [(w, glued_pattern(w)) for w in SOFT_PROTECTED]
NAME_CJK = [(n, cjk_pattern(n)) for n in NAMES]
PROTECTED_CJK = [(w, cjk_pattern(w)) for w in PROTECTED]
SOFT_CJK = [(w, cjk_pattern(w)) for w in SOFT_PROTECTED]
# German: a one-word name or protected word may start or end a hyphen compound;
# one of several words stands alone ("Technik beim Back Squat", "die Apple Watch").
NAME_COMPOUND = [(n, compound_pattern(n)) for n in NAMES]
NAME_COMPOUND_OF = dict(NAME_COMPOUND)
NAME_DE = [(n, NAME_COMPOUND_OF[n] if ' ' not in n else pat) for n, pat in NAME_PATS]
PROTECTED_COMPOUND = [(w, compound_pattern(w)) for w in PROTECTED]
SOFT_COMPOUND = [(w, compound_pattern(w)) for w in SOFT_PROTECTED]
PROTECTED_DE = [(w, compound_pattern(w) if ' ' not in w else pat) for w, pat in PROTECTED_PATS]
# Indonesian: a protected word may take a clitic after a hyphen, as Indonesian
# writes it on a name ("iPhone-mu", "akun MUSQ-mu", "Premium-nya"); an exercise
# name may not (an error: "teknik Back Squat", never "Back Squat-nya").
ID_CLITIC = r'(?:-(?:nya|mu|ku|lah|kah|pun))?'
PROTECTED_ID = [(w, re.compile(r'(?<![\w-])' + re.escape(w) + ID_CLITIC + r'(?![\w-])')) for w in PROTECTED]
PLACEHOLDER = re.compile(r'\{\w+\}')


def mask(text, glued=False, cjk=False, compound=False):
    """Exercise names, links and protected words out, for word checks.
    glued (Korean): a protected word followed by a particle goes too;
    cjk (Japanese, Chinese): any of them against the language's characters;
    compound (German): any of them in a hyphen compound ("MUSQ-Konto")."""
    out = re.sub(r'https?://\S+', ' ', text)   # a link's path stays English ("terms.html#friends")
    for n, pat in (NAME_CJK if cjk else NAME_COMPOUND if compound else NAME_PATS):
        if n in out:
            out = pat.sub(' ', out)
        if compound and ' ' in n and n.replace(' ', '-') in out:   # "Back-Squat-Technik": the name check reports it
            out = out.replace(n.replace(' ', '-'), ' ')
    for w, pat in (PROTECTED_CJK + SOFT_CJK if cjk else PROTECTED_GLUED + SOFT_GLUED if glued
                   else PROTECTED_COMPOUND + SOFT_COMPOUND if compound else PROTECTED_PATS + SOFT_PATS):
        if w in out:
            out = pat.sub(' ', out)
    return out


def display_len(text, conf):
    """visible_len, but a wide character (Hangul, CJK) counts conf['wide']
    Latin characters, in a language that sets it."""
    wide = conf.get('wide')
    if not wide:
        return visible_len(text)
    t = re.sub(r'%(?:\d+\$)?[-+#0]*\d*(?:\.\d+)?(?:lld|llu|ld|lu|d|u|f|lf|@|s|e|g)|%#@\w+@|%arg', '000',
               text.replace('**', ''))
    return round(sum(wide if WIDE.match(ch) else 1 for ch in t), 1)


def length_text(n, conf):
    """How a length is said: characters, or a width in Korean, Japanese, Chinese."""
    if conf.get('wide'):
        return f'{n:g} wide ({conf.get("wide_what", "a Hangul syllable")} counts {conf["wide"]:g} Latin characters)'
    return f'{n} characters'


def leftover_text(tr, glued=False, cjk=False):
    """The translation with names, protected words, specifiers, placeholders,
    addresses and links out: what must be written in the language."""
    cleaned = mask(tr, glued=glued, cjk=cjk)
    for n in NAMES:   # an exercise name with a particle glued on is reported by the name check
        if n in cleaned:
            cleaned = cleaned.replace(n, ' ')
    return EMAILS_DOMAINS.sub(' ', ANY_SPEC.sub(' ', PLACEHOLDER.sub(' ', cleaned)))


def latin_problems(en, tr, cleaned, rep, iid, where, food, ok, language):
    """English and other Latin-script words left in a language written in
    another script (Korean, Japanese, Chinese). ok: Latin it may hold."""
    en_words = set(LATIN_RUN.findall(mask(en)))
    en_words |= {re.sub(r"['’]s$", '', w) for w in en_words}   # "NASM's" names NASM
    en_words |= {w[:-1] for w in en_words if len(w) > 3 and w.endswith('s')}   # "Apple Accounts" names Apple Account
    strong = set()
    bad = []
    for w in LATIN_RUN.findall(cleaned):
        low = w.lower()
        if low in ENGLISH_STRONG:
            strong.add(low)
            continue
        if len(w) == 1 or w in ok:
            continue
        named = w[0].isupper() or any(c.isdigit() for c in w) or (len(w) >= 2 and w.isupper())
        if w in en_words and named and low not in ENGLISH_WEAK:
            continue
        if w not in bad:
            bad.append(w)
    if strong and tr.strip() != en.strip():
        (rep.warn if food else rep.error)(iid, where + 'English words left: ' + ', '.join(sorted(strong)))
    if bad:
        (rep.warn if food else rep.error)(iid, where + 'Latin-script words left: ' + ', '.join(bad)
                                          + f' (write them in {language}; Latin only for exercise names, brands, units)')


def cjk_problems(en, tr, rep, iid, where, food, lang):
    """Japanese and Traditional Chinese leftovers: Latin words, other scripts,
    Simplified characters, ¿ ¡; あなた or 您, spacing and half-width marks,
    Mainland words."""
    ja = lang == 'ja'
    language = 'Japanese' if ja else 'Chinese'
    latin_problems(en, tr, leftover_text(tr, cjk=True), rep, iid, where, food, CJK_LATIN_OK, language)
    # Another script: Hangul; kana in Chinese (・ may stand for a middle dot).
    other = sorted({ch for ch in tr if (HANGUL.match(ch) or (not ja and KANA.match(ch) and ch != '・'))
                    and ch not in en})
    if other:
        (rep.warn if food else rep.error)(iid, where + ('Korean letters in Japanese: ' if ja else
                                                        'Japanese or Korean letters in Chinese: ') + ''.join(other))
    simplified = sorted({ch for ch in tr if ch in (JA_SIMPLIFIED if ja else ZH_SIMPLIFIED)})
    if simplified:
        rep.error(iid, where + 'Simplified Chinese characters: ' + ', '.join(f'{c} ({TRAD_OF[c]})' for c in simplified)
                  + (': write the Japanese kanji' if ja else ': write them in Traditional, as Taiwan does'))
    if ja:
        rare = sorted({ch for ch in tr if ch in JA_CHINESE})
        if rare:
            rep.warn(iid, where + 'Chinese forms Japanese doesn\'t write: ' + ', '.join(f'{c} ({JA_CHINESE[c]})'
                                                                                      for c in rare))
    else:
        rare = sorted({ch for ch in tr if ch in ZH_RARE})
        if rare:
            rep.warn(iid, where + 'Simplified forms Taiwan rarely writes: ' + ', '.join(f'{c} ({TRAD_OF[c]})'
                                                                                       for c in rare)
                     + ' (keep one only where it is the word: 皇后, 茶几)')
    inverted = ''.join(ch for ch in '¿¡' if tr.count(ch) > en.count(ch))
    if inverted:
        rep.error(iid, where + f'Spanish {inverted}: {language} has none')
    if tr.count('％') > en.count('％'):
        rep.error(iid, where + 'full-width ％: write % (or %% where the English has it)')
    if ja and 'あなた' in tr:
        rep.warn(iid, where + 'never "あなた": leave the subject out')
    if not ja and '您' in tr:
        rep.warn(iid, where + '"您": Taiwan\'s app UI says 你')
    spaces = sorted({m.group(0) for m in (JA_SPACE if ja else ZH_SPACE).finditer(tr)})
    if spaces:
        rep.warn(iid, where + f'a space between two {language} characters: ' + ', '.join(f'"{s}"' for s in spaces))
    marks = sorted({m.group(0) for m in (JA_COMMA if ja else ZH_COMMA).finditer(tr)})
    if marks:
        rep.warn(iid, where + f'half-width , or . after {language}: ' + ', '.join(f'"{s}"' for s in marks)
                 + (' (write 、 and 。)' if ja else ' (write ， and 。)'))
    if not ja:
        found = [(w, taiwan) for words, taiwan in ZH_MAINLAND for w in words.split() if w in tr]
        if found:
            rep.warn(iid, where + 'Mainland words: ' + ', '.join(f'{w} (Taiwan: {t})' for w, t in found))
    if HALF_KANA.search(tr):
        rep.warn(iid, where + 'half-width katakana: write full-width kana')
    full = ''.join(sorted(set(FULL_ALNUM.findall(tr))))
    if full:
        rep.warn(iid, where + f'full-width letters or digits ({full}): write them half-width')


def korean_problems(en, tr, item, rep, iid, where, food):
    """Korean leftovers: Latin words, kana and Han, ¿ ¡, 당신, a particle on %@."""
    latin_problems(en, tr, leftover_text(tr, glued=True), rep, iid, where, food, KO_LATIN_OK, 'Korean')
    cjk = sorted({ch for ch in tr if (KANA.match(ch) or HAN.match(ch) or CJK_PUNCT.match(ch)) and ch not in en})
    if cjk:
        (rep.warn if food else rep.error)(iid, where + 'Japanese or Chinese characters in Korean: ' + ''.join(cjk))
    inverted = ''.join(ch for ch in '¿¡' if tr.count(ch) > en.count(ch))
    if inverted:
        rep.error(iid, where + f'Spanish {inverted}: Korean has none')
    if '당신' in tr:
        rep.warn(iid, where + 'never "당신": leave the subject out (glossary)')
    for w, pat in KO_WRONG.items():
        if w in tr:
            for m in pat.finditer(tr):
                reading, final = KO_READS[w]
                right = '/'.join(w + (c if final else v) for c, v in KO_PAIRS[6:])
                rep.warn(iid, where + f'"{m.group(0)}": {w} reads {reading}, so its particles are {right}')
    glued = sorted({m.group(0) for m in KO_GLUED.finditer(tr)})
    if glued:
        rep.warn(iid, where + 'particle glued onto %@ (' + ', '.join(glued) + '): its word\'s last sound is unknown; '
                 'put a noun after it ("%@ 운동을"), make it a label ("…: %@") or write 을(를)')


def loanwords(lang):
    """The language's loanwords, in lower case: its glossary's ```loanwords
    block (Tools/localization/<lang>_glossary.md) if it has one, else LOANWORDS."""
    if lang not in _LOANS:
        words = LOANWORDS.get(lang, '')
        path = os.path.join(HERE, f'{lang}_glossary.md')
        if os.path.exists(path):
            m = re.search(r'^```loanwords[^\n]*\n(.*?)^```', open(path, encoding='utf-8').read(), re.M | re.S)
            if m:
                words = '\n'.join(line.split('#')[0] for line in m.group(1).splitlines())
        _LOANS[lang] = {w.lower() for w in re.split(r'[\s,]+', words) if w}
    return _LOANS[lang]


def is_loan(word, loans):
    low = word.lower()
    return low in loans or (low.endswith('s') and low[:-1] in loans)


_NEW_LOANS = {}


def new_loans(lang):
    """Italian and Indonesian loanwords, in lower case: (words, phrases). From
    the glossary (Tools/localization/<lang>_glossary.md): its ```loanwords
    block, else its "Allowed loanwords:" line, else LOANWORDS. Entries are split
    by commas or lines (# starts a comment); an entry of several words is a
    phrase, allowed only whole ("personal trainer", "good morning")."""
    if lang not in _NEW_LOANS:
        text = LOANWORDS.get(lang, '')
        path = os.path.join(HERE, f'{lang}_glossary.md')
        if os.path.exists(path):
            glossary = open(path, encoding='utf-8').read()
            block = re.search(r'^```loanwords[^\n]*\n(.*?)^```', glossary, re.M | re.S)
            line = re.search(r'^\W*Allowed loanwords\W*:(.*)$', glossary, re.M | re.I)
            if block:
                text = '\n'.join(part.split('#')[0] for part in block.group(1).splitlines())
            elif line:
                text = line.group(1)
        entries = [' '.join(e.strip(' \t*_`.;"“”«»').split()).lower() for e in re.split(r'[,\n]+', text)]
        entries = [e for e in entries if e]
        words = {e for e in entries if ' ' not in e}
        phrases = sorted({e for e in entries if ' ' in e}, key=len, reverse=True)
        pats = [re.compile(r'(?<![\w-])' + r'\s+'.join(re.escape(p) for p in e.split()) + r'(?![\w-])', re.I)
                for e in phrases]
        _NEW_LOANS[lang] = (words, pats)
    return _NEW_LOANS[lang]


def unloaned(text, lang):
    """The text with the language's loan phrases out ("personal trainer")."""
    for pat in new_loans(lang)[1]:
        text = pat.sub(' ', text)
    return text


def latin_pieces(text):
    """(word, elided) for every word, split at apostrophes as latin_tokens
    does; elided: the piece before an apostrophe ("all" in all’altezza)."""
    out = []
    for w in WORD.findall(text):
        parts = re.split(r"['’]", w)
        out += [(p, i < len(parts) - 1) for i, p in enumerate(parts) if p]
    return out


def latin_tokens(text):
    """Words, split at apostrophes (French l’épaule, English today's)."""
    return [p for w in WORD.findall(text) for p in re.split(r"['’]", w) if p]


def borrowed_only(tr, lang, conf):
    """Every word of a German, French, Italian or Indonesian text is a loanword
    or a word English shares ("Fitness", "Protein"): the same as the English on
    purpose."""
    if lang in LATIN_NEW:   # Italian, Indonesian: loan phrases whole, no English -s plural
        masked = mask(tr)
        if not latin_tokens(masked):
            return False
        loans = new_loans(lang)[0]
        return all(w.lower() in loans or w.lower() in LATIN_SHARED[lang] for w in latin_tokens(unloaned(masked, lang)))
    words = latin_tokens(mask(tr, compound=conf.get('compound', False)))
    loans = loanwords(lang)
    return bool(words) and all(is_loan(w, loans) or w.lower() in LATIN_SHARED[lang] for w in words)


def starts_small(en, tr, conf):
    """A German or French text starting with a small letter where the English
    starts with a capital (a number, a specifier or a name first: not checked)."""
    def first(s):
        m = WORD.match(s.lstrip(' \t\n"“„«»‹›‚‘(¿¡*•·–—-  '))
        return m.group(0) if m else ''
    we, wt = first(mask(en)), first(mask(tr, compound=conf.get('compound', False)))
    return bool(we and wt) and we[:1].isupper() and wt == wt.lower() and wt not in KO_LATIN_OK


def latin_quotes(en, tr, lang):
    """German „…“ (or »…«), French « … » and Italian «…» (or “…”) for the
    English “…”: a problem, or None."""
    eo, ec = en.count('“'), en.count('”')
    if lang == 'it':
        if (tr.count('«'), tr.count('»'), tr.count('“'), tr.count('”')) in ((eo, ec, 0, 0), (0, 0, eo, ec)):
            return None
        return (f'quotes: “ ×{eo} ” ×{ec} in English, here « ×{tr.count("«")} » ×{tr.count("»")} “ ×{tr.count("“")}'
                f' ” ×{tr.count("”")} (Italian writes «…», or “…”: one kind in a text)')
    if lang == 'de':
        if (tr.count('„'), tr.count('“'), tr.count('”')) == (eo, ec, 0) or \
                (tr.count('»'), tr.count('«'), tr.count('“'), tr.count('”')) == (eo, ec, 0, 0):
            return None
        return (f'quotes: “ ×{eo} ” ×{ec} in English, here „ ×{tr.count("„")} “ ×{tr.count("“")} ” ×{tr.count("”")}'
                ' (German writes „…“, or »…«)')
    if (tr.count('«'), tr.count('»'), tr.count('“'), tr.count('”')) == (eo, ec, 0, 0):
        return None
    return (f'quotes: “ ×{eo} ” ×{ec} in English, here « ×{tr.count("«")} » ×{tr.count("»")} “ ×{tr.count("“")}'
            f' ” ×{tr.count("”")} (French writes « … »)')


NBSPS = (' ', ' ')


def french_spacing(en, tr, rep, iid, where):
    """French spacing: U+00A0 before : and U+202F (or U+00A0) before ; ! ?
    where the English uses the mark as punctuation; U+00A0 inside « »."""
    t = re.sub(r'https?://\S+', lambda m: ' ' * len(m.group(0)), tr)
    t = EMAILS_DOMAINS.sub(lambda m: ' ' * len(m.group(0)), t)
    plain, none = [], []
    for i, ch in enumerate(t):
        if ch not in ':;!?' or i == 0:
            continue
        if not re.search(re.escape(ch) + r'(?:\s|$|["”’»)\]*])', en):   # not punctuation in English (10:30, 2:1)
            continue
        prev, nxt = t[i - 1], t[i + 1:i + 2]
        if prev.isdigit() and nxt.isdigit():
            continue
        if prev == ' ':
            if ch not in plain:
                plain.append(ch)
        elif (prev.isalnum() or prev in '"\'’”»)]*@') and ch not in none:
            none.append(ch)
    if plain:
        rep.warn(iid, where + f'a plain space before {" ".join(plain)}: write U+00A0 (U+202F before ; ! ?) so the '
                              'mark never starts a line')
    if none:
        rep.warn(iid, where + f'no space before {" ".join(none)}: French writes U+00A0 before : and U+202F (or '
                              'U+00A0) before ; ! ?')
    if any((ch == '«' and tr[i + 1:i + 2] not in NBSPS) or (ch == '»' and (i == 0 or tr[i - 1] not in NBSPS))
           for i, ch in enumerate(tr)):
        rep.warn(iid, where + '« » without U+00A0 inside: write «U+00A0…U+00A0» (or U+202F)')


def it_accented(w):
    """The accented word an apostrophe stood for: perche -> perché, piu -> più, E -> È."""
    if w.lower().endswith('che'):
        return w[:-1] + ('É' if w[-1].isupper() else 'é')
    return w[:-1] + {'a': 'à', 'e': 'è', 'i': 'ì', 'o': 'ò', 'u': 'ù'}[w[-1].lower()].translate(
        str.maketrans('àèìòù', 'ÀÈÌÒÙ') if w[-1].isupper() else {})


def italian_problems(tr, masked, rep, iid, where):
    """Italian warnings: Lei, Suo, Sua inside a sentence (the app says tu); an
    apostrophe for an accent (E' for È, perche' for perché), perchè for perché,
    é alone for è."""
    formal = []
    for m in IT_FORMAL.finditer(tr):
        before = tr[:m.start()].rstrip()
        if before and before[-1] not in '.!?:…"“„«»‹›(–—•·*' and m.group(1) not in formal:
            formal.append(m.group(1))
    if formal:
        rep.warn(iid, where + f'formal address ({", ".join(formal)}): the app says tu (tuo, tua, ti)')
    quoting = '‘' in tr   # ‘…’: a ’ may close a quote
    wrong = []
    for m in IT_APOSTROPHE_ACCENT.finditer(masked):
        if quoting and m.group(0).endswith('’'):
            continue
        fix = f'{m.group(0)} ({it_accented(m.group(1))})'
        if fix not in wrong:
            wrong.append(fix)
    if wrong:
        rep.warn(iid, where + 'an apostrophe for an accent: ' + ', '.join(wrong) + ': write the accented letter')
    grave = sorted({m.group(0) for m in IT_WRONG_GRAVE.finditer(masked)})
    if grave:
        rep.warn(iid, where + 'è for é: ' + ', '.join(f'{g} ({g[:-1]}é)' for g in grave) + ' (perché, poiché, né, sé)')
    if IT_E_ACUTE.search(masked):
        rep.warn(iid, where + '"é" alone: the verb is è (È at the start)')


def indonesian_problems(en, tr, masked, rep, iid, where):
    """Indonesian warnings: Anda (the app says kamu), Malaysian Malay words, a
    noun doubled after a number, letters with accents outside names."""
    if ID_ANDA.search(masked):
        rep.warn(iid, where + 'formal "Anda": the app says kamu (-mu: "akunmu", "kamu bisa")')
    en_low = en.lower()
    malay = []
    for pat, indo in MALAY_PATS:
        for m in pat.finditer(masked):
            said = f'{m.group(0)} → {indo}'
            if m.group(0).lower() not in en_low and said not in malay:
                malay.append(said)
    if malay:
        rep.warn(iid, where + 'Malaysian Malay words: ' + '; '.join(malay))
    doubled = sorted({m.group(0) for m in ID_DOUBLED.finditer(tr)})
    if doubled:
        rep.warn(iid, where + 'a noun doubled after a number: ' + ', '.join(f'"{d}"' for d in doubled)
                 + ' (the number says it: "3 set", "beberapa latihan")')
    accented = sorted({ch for ch in masked if ch.isalpha() and ch not in en and not VIETNAMESE.match(ch)
                       and 'LATIN' in unicodedata.name(ch, '')
                       and (unicodedata.normalize('NFD', ch) != ch or ch in 'ßæœøÆŒØłŁ')})
    if accented:
        rep.warn(iid, where + 'letters with accents (' + ''.join(accented) + '): Indonesian writes none outside '
                              'names ("kafe", "krim")')


def european_problems(en, tr, item, lang, conf, rep, iid, where, food):
    """German, French, Italian and Indonesian leftovers: English words
    (loanwords, words the language shares and names from an English
    possessive allowed; Italian elided articles; an acronym the English
    writes), Spanish, Portuguese or French words, other scripts, ¿ ¡ (errors;
    food names: warnings); German Sie and ae/oe/ue, French vous and spacing,
    Italian Lei and accents, Indonesian Anda, Malay words and doubled nouns,
    quotes, apostrophes, soft hyphens and a pill word too long for its line
    (warnings)."""
    language = LATIN_LANGUAGE[lang]
    masked = mask(tr, compound=conf.get('compound', False))
    # "Farmer's", "NASM's": the English names them; never a leftover.
    possessive = {m.group(1).lower() for m in re.finditer(r"([^\W\d_][\w-]*)['’]s(?!\w)", mask(en))}
    en_words = {w.lower() for w in latin_tokens(en)}
    english, weak, foreign, maybe = set(), set(), set(), set()
    if lang in LATIN_NEW:
        loans, shared = new_loans(lang)[0], LATIN_SHARED[lang]
        if lang == 'id':   # "Back Squat-nya": the name check reports it
            for n in NAMES:
                if n in masked:
                    masked = re.sub(r'(?<![\w-])' + re.escape(n) + r'-[^\W\d_]+', ' ', masked)
        # An acronym the English writes among small letters: WHO, US, CC BY.
        en_masked = mask(en)
        en_caps = set() if letters(en_masked) == letters(en_masked).upper() else \
            {w for w in latin_tokens(en_masked) if len(w) >= 2 and w.isupper()}
        for w, elided in latin_pieces(unloaned(masked, lang)):
            low = w.lower()
            if lang == 'it' and elided and low in IT_ELIDED:   # all’altezza, dell’anca, un’ora
                continue
            if not (low in loans or low in shared or w in en_caps):
                if low in ENGLISH_STRONG or (low in ENGLISH_MORE and low not in possessive):
                    english.add(low)
                elif (low in ENGLISH_WEAK or low in LATIN_WEAK_MORE) and low not in possessive:
                    weak.add(low)
            if (len(w) >= 2 and w.isupper()) or low in en_words or (len(w) == 1 and w.isupper()):   # a Y, a T
                continue
            if low in LATIN_FOREIGN[lang]:
                foreign.add(low)
            elif low in LATIN_FOREIGN_WARN[lang]:
                maybe.add(low)
    else:
        loans, shared = loanwords(lang), LATIN_SHARED[lang]
        for w in latin_tokens(masked):
            low = w.lower()
            if not (is_loan(w, loans) or low in shared):
                if low in ENGLISH_STRONG or (low in ENGLISH_MORE and low not in possessive):
                    english.add(low)
                elif (low in ENGLISH_WEAK or low in LATIN_WEAK_MORE) and low not in possessive:
                    weak.add(low)
            if (len(w) >= 2 and w.isupper()) or low in en_words:
                continue
            if low in LATIN_FOREIGN[lang]:
                foreign.add(low)
            elif low in LATIN_FOREIGN_WARN[lang]:
                maybe.add(low)
    if english and tr.strip() != en.strip():
        (rep.warn if food else rep.error)(iid, where + 'English words left: ' + ', '.join(sorted(english)))
    if weak:
        rep.warn(iid, where + 'English gym words: ' + ', '.join(sorted(weak)) + ' (see the glossary)')
    if foreign:
        (rep.warn if food else rep.error)(iid, where + ('Spanish, Portuguese or French' if lang in ('de', 'it') else
                                                        'Spanish or Portuguese') + f' words in {language}: '
                                          + ', '.join(sorted(foreign)))
    if maybe:
        rep.warn(iid, where + f'"{", ".join(sorted(maybe))}" reads as Spanish'
                 + (', Portuguese or French' if lang == 'it' else '') + f': keep it only if it is the {language} word')
    inverted = ''.join(ch for ch in '¿¡' if tr.count(ch) > en.count(ch))
    if inverted:
        rep.error(iid, where + f'Spanish {inverted}: {language} has none')
    other = ''.join(sorted({ch for ch in tr if (WIDE.match(ch) or KANA.match(ch) or HAN.match(ch) or HANGUL.match(ch))
                            and ch not in en}))
    if other:
        (rep.warn if food else rep.error)(iid, where + f'Chinese, Japanese or Korean characters in {language}: {other}')
    if lang == 'de':
        formal = []
        for m in DE_FORMAL.finditer(tr):
            before = tr[:m.start()].rstrip()
            if before and before[-1] not in '.!?:…"“„«»‹›(–—•·*' and m.group(1) not in formal:
                formal.append(m.group(1))
        if formal:
            rep.warn(iid, where + f'formal address ({", ".join(formal)}): the app says du (dein, dir, dich)')
        spelled = sorted({w for w in WORD.findall(masked) if w.lower() in DE_ASCII_WORDS
                          or any(s in w.lower() for s in DE_ASCII_STEMS)})
        if spelled:
            rep.warn(iid, where + 'ae, oe, ue for ä, ö, ü: ' + ', '.join(spelled) + ' (für, über, Übung, zurück, Größe)')
    elif lang == 'fr':
        vous = sorted({w.lower() for w in latin_tokens(masked)} & FR_VOUS)
        if vous:
            rep.warn(iid, where + f'vous form ({", ".join(vous)}): the app says tu (ton, ta, tes)')
        french_spacing(en, tr, rep, iid, where)
    elif lang == 'it':
        italian_problems(tr, masked, rep, iid, where)
    else:
        indonesian_problems(en, tr, masked, rep, iid, where)
    if tr.count('"') > en.count('"'):
        rep.warn(iid, where + 'straight quotes "…": ' + {'de': 'write „…“', 'fr': 'write « … » with U+00A0 inside',
                                                         'it': 'write «…» or “…”', 'id': 'write “…”'}[lang])
    if "'" in masked and '’' in masked:
        rep.warn(iid, where + "both ' and ’ as apostrophes: write ’ throughout")
    if tr.count('­') > en.count('­'):
        rep.warn(iid, where + 'soft hyphen (U+00AD): CoreText breaks there without drawing a hyphen (PillFitter, '
                              'pills.py); shorten the word or write a real hyphen')
    # A cue pill that wraps breaks only between words: a word longer than one
    # line breaks inside itself, with no hyphen, or overflows (pills.py).
    budget = item.get('budget')
    if item.get('kind') == 'pill' and isinstance(budget, dict) and budget.get('one_line') \
            and isinstance(budget.get('shrunk'), (int, float)) and visible_len(tr) > budget['shrunk']:
        long = [w for w in re.split(r'[ \t\n]+|(?<=[-–—/])', tr) if visible_len(w) > budget['one_line']]
        if long:
            rep.warn(iid, where + f'"{long[0]}" ({visible_len(long[0])} characters) is longer than one line of this '
                                  f'pill ({budget["one_line"]}): it breaks inside the word with no hyphen, or '
                                  'overflows; split or shorten it (pills.py check measures it)')


def simplified_in(text, conf):
    """The Simplified Chinese characters in a Japanese or Traditional Chinese text."""
    cjk = conf.get('cjk')
    if not cjk:
        return set()
    return {ch for ch in text if ch in (JA_SIMPLIFIED if cjk == 'ja' else ZH_SIMPLIFIED)}


def cjk_same_mark(ch, en, tr):
    """A mark Japanese or Chinese writes its own way (CJK_SYMBOLS) or doubles
    (……, —— or ――), as often as the English has it. An alternative the
    English also has counts past the English's own ("~45–60°": 約45〜60°)."""
    n = en.count(ch)
    if ch in '…—':
        return tr.count(ch) + (tr.count('―') if ch == '—' else 0) in (n, 2 * n)
    alts = CJK_SYMBOLS.get(ch)
    return bool(alts) and tr.count(ch) + sum(max(0, tr.count(a) - en.count(a)) for a in alts if a != ch) == n


def letters(s):
    return ''.join(ch for ch in s if ch.isalpha())


def visible_len(text):
    return len(re.sub(r'%(?:\d+\$)?[-+#0]*\d*(?:\.\d+)?(?:lld|llu|ld|lu|d|u|f|lf|@|s|e|g)|%#@\w+@|%arg', '000',
                      text.replace('**', '')))


def inverted_problems(text):
    """Spanish ¿…? and ¡…!: each closing mark has its opening one before it."""
    probs = []
    if not letters(text):
        return probs
    for opener, closer in (('¿', '?'), ('¡', '!')):
        depth, bad = 0, None
        for ch in text:
            if ch == opener:
                depth += 1
            elif ch == closer:
                if depth == 0:
                    bad = f'"{closer}" without its opening "{opener}"'
                    break
                depth -= 1
        if bad:
            probs.append(bad)
        elif depth:
            probs.append(f'"{opener}" without its closing "{closer}"')
    return probs


def decimal_problems(en, tr, rep, iid, group4=False, latin=None):
    """Decimal comma in written copy; no English thousands. group4 (pt-BR,
    German): four digits are grouped too (4.000), as the language's formatter
    does. latin 'fr': thousands take a narrow no-break space (10 000), never a
    point; 'de': a time (18.30 Uhr) or a date (19.12.) is no decimal; 'it', 'id':
    a time (alle 18.30, pukul 07.30, the English's 7:30) or a version (versione
    1.5, versi 1.5) is none."""
    for m in re.finditer(r'(?<![\w.,])(\d+)\.(\d+)(?![\w]|[.,]\d)', tr):
        whole, frac = m.groups()
        before = tr[max(0, m.start() - 9):m.start()]
        if re.search(r'(?:iOS|BY|v|version|versión|watchOS|macOS)\s?$', before):
            continue
        if latin and re.search(r'Version\s?$', before):
            continue
        if latin in LATIN_NEW and (VERSION_BEFORE[latin].search(before) or (   # versione 1.5; alle 18.30, pukul 07.30
                len(whole) <= 2 and int(whole) <= 24 and len(frac) == 2 and int(frac) <= 59
                and (TIME_BEFORE[latin].search(tr[:m.start()]) or f'{int(whole)}:{frac}' in en
                     or (latin == 'id' and re.match(r'\s?WI(?:B|TA|T)\b', tr[m.end():]))))):
            continue
        if latin == 'de' and (re.match(r'\s?Uhr\b', tr[m.end():]) or
                              (tr[m.end():m.end() + 1] == '.' and len(whole) <= 2 and len(frac) <= 2)):
            continue
        if len(frac) == 3:
            if latin == 'fr':
                rep.warn(iid, f'"{m.group(0)}": French groups thousands with a narrow no-break space (U+202F), never '
                              f'a point: {whole} {frac}' + (f' or {whole}{frac}' if len(whole) == 1 else ''))
            elif len(whole) == 1 and not group4:
                rep.warn(iid, f'"{m.group(0)}": a 4-digit number takes no separator ({whole}{frac})')
            continue
        rep.error(iid, f'"{m.group(0)}": written decimals take a comma ({whole},{frac})')
    for m in re.finditer(r'(?<![\w.,])(\d{1,3})((?:,\d{3})+)(?![\w]|[.,]\d)', tr):
        if m.group(1) == '0':
            continue
        digits = m.group(1) + m.group(2).replace(',', '')
        if latin == 'fr':
            fix = m.group(0).replace(',', ' ') + ' (a narrow no-break space, U+202F)' \
                + (f' or {digits}' if len(digits) == 4 else '')
        else:
            fix = digits if len(digits) == 4 and not group4 else '{:,}'.format(int(digits)).replace(',', '.')
        if m.group(0) in en:
            rep.error(iid, f'"{m.group(0)}" is English grouping (a comma is the decimal sign here): write {fix}')
        else:
            rep.warn(iid, f'"{m.group(0)}" reads as a decimal: if it is {digits}, write {fix}')
    if latin == 'fr':   # a plain space in a number the English groups: it can break over two lines
        for m in re.finditer(r'(?<![\w.,])(\d{1,3})((?: \d{3})+)(?![\w]|[.,]\d)', tr):
            if '{:,}'.format(int(m.group(1) + m.group(2).replace(' ', ''))) in en:
                rep.warn(iid, f'"{m.group(0)}": a plain space between thousands can break the number over two lines: '
                              'write U+202F')


def check_text(en, tr, item, lang, conf, rep, iid, form=None, length=True):
    """One English text against its translation."""
    kind = item.get('kind', '')
    food = kind.startswith('food')
    if not isinstance(tr, str):
        rep.error(iid, f'{form or "value"} must be a string, not {type(tr).__name__}')
        return
    if not en.strip():
        if tr != en:
            rep.error(iid, f'the English is blank ({en!r}): keep it as it is')
        return
    if not tr.strip():
        rep.error(iid, f'{form + ": " if form else ""}empty translation')
        return
    where = f'{form}: ' if form else ''
    p = spec_problem(en, tr)
    if p: rep.error(iid, where + p)
    if en.count('%arg') != tr.count('%arg'):
        rep.error(iid, where + f'"%arg" ×{en.count("%arg")} in English, ×{tr.count("%arg")} here')
    if en.count('%%') != tr.count('%%'):
        rep.error(iid, where + f'"%%" ×{en.count("%%")} in English, ×{tr.count("%%")} here ("%%" only where the English has it)')
    if lone_percents(en) != lone_percents(tr):
        rep.error(iid, where + f'a lone "%" ×{lone_percents(en)} in English, ×{lone_percents(tr)} here'
                  + (' (with arguments a literal percent is "%%")' if specs(en) else ''))
    for ch, name in ((' ', 'U+00A0 no-break space'), (' ', 'U+202F narrow no-break space')):
        if tr.count(ch) < en.count(ch):
            rep.error(iid, where + f'{name} ×{en.count(ch)} in English, ×{tr.count(ch)} here: keep it between a number and its unit')
    if '%@ + %@' in en and '%@ + %@' not in tr:
        rep.error(iid, where + 'keep "%@ + %@" exactly')
    if en.count('\n') != tr.count('\n'):
        rep.error(iid, where + f'line breaks: {en.count(chr(10))} in English, {tr.count(chr(10))} here')
    if en.count('**') != tr.count('**') or tr.count('**') % 2:
        rep.error(iid, where + f'** bold marks: {en.count("**")} in English, {tr.count("**")} here')
    if (en[:1].isspace(), en[-1:].isspace()) != (tr[:1].isspace(), tr[-1:].isspace()):
        rep.error(iid, where + 'leading or trailing space differs from the English')
    if sorted(PLACEHOLDER.findall(en)) != sorted(PLACEHOLDER.findall(tr)):
        rep.error(iid, where + f'placeholders differ: {sorted(PLACEHOLDER.findall(en))} vs {sorted(PLACEHOLDER.findall(tr))}')
    # Names and protected words.
    korean = conf.get('korean', False)
    cjk = conf.get('cjk')
    compound = conf.get('compound', False)
    latin = conf.get('latin')
    left = en
    for (n, pat), (_, tr_pat) in zip(NAME_PATS, NAME_CJK if cjk else NAME_DE if compound else NAME_PATS):
        if n in left and pat.search(left):
            left = pat.sub(' ', left)
            if not tr_pat.search(tr):
                if korean and n in tr:
                    rep.error(iid, where + f'exercise name "{n}" has Korean glued onto it: let it stand alone '
                                           f'("{n} 세트", "{n}: …"), never with a particle')
                elif compound and (NAME_COMPOUND_OF[n].search(tr) or n.replace(' ', '-') in tr):
                    rep.error(iid, where + f'exercise name "{n}" glued into a German compound: let it stand alone '
                                           f'("Technik beim {n}", "{n}: …"), never "{n}-Technik" or '
                                           f'"{n.replace(" ", "-")}-Technik"')
                elif latin == 'id' and re.search(r'(?<![\w-])' + re.escape(n) + r'-[^\W\d_]', tr):
                    rep.error(iid, where + f'exercise name "{n}" with Indonesian glued on after a hyphen: let it '
                                           f'stand alone ("teknik {n}", "{n} ini"), never "{n}-nya"')
                elif ' ' in n or '-' in n or '(' in n:
                    rep.error(iid, where + f'exercise name "{n}" not kept verbatim')
                else:
                    rep.warn(iid, where + f'"{n}" is also an exercise name: keep it verbatim if it names the exercise')
    for w, pat in (PROTECTED_CJK if cjk else PROTECTED_GLUED if korean else PROTECTED_DE if compound
                   else PROTECTED_ID if latin == 'id' else PROTECTED_PATS):
        if w in en and pat.search(en) and not pat.search(tr):
            if compound and ' ' in w and (w in tr or w.replace(' ', '-') in tr):
                rep.error(iid, where + f'"{w}" not kept: in German it stays as written, outside any hyphen '
                                       'compound ("die App auf der Apple Watch", never "Apple-Watch-App" or '
                                       '"Apple Watch-App")')
            else:
                rep.error(iid, where + f'"{w}" not kept')
    for w, pat in SOFT_PATS:
        if w in en and w not in tr:
            rep.warn(iid, where + f'"{w}" not kept (only Apple\'s Health app itself takes its local name)')
    # Case (none in a caseless language; the warning needs cased letters).
    le, lt = letters(mask(SPEC.sub('', en))), letters(mask(SPEC.sub('', tr), compound=compound))
    if conf.get('caseless'):
        pass
    elif len(le) >= 2 and le == le.upper() and le != le.lower() and lt != lt.upper():
        if conf.get('nouns') and 'ß' in lt and lt.replace('ß', '') == lt.replace('ß', '').upper():
            rep.error(iid, where + 'the English is UPPER CASE: keep it upper case (ß in capitals is SS, or ẞ)')
        else:
            rep.error(iid, where + 'the English is UPPER CASE: keep it upper case')
    elif len(lt) >= 4 and lt == lt.upper() and lt != lt.lower() and le != le.upper():
        rep.warn(iid, where + 'upper case here, not in the English')
    # Length.
    n = display_len(tr, conf)
    if length and item.get('max') is not None and n > item['max']:
        rep.error(iid, where + f'{length_text(n, conf)}, at most {item["max"]} ({kind}): "{short(tr, 60)}"')
    elif length and item.get('target') is not None and n > item['target']:
        rep.warn(iid, where + f'{length_text(n, conf)}, aim for {item["target"]} or fewer ({kind})')
    # Leftovers.
    if korean:
        korean_problems(en, tr, item, rep, iid, where, food)
    elif cjk:
        cjk_problems(en, tr, rep, iid, where, food, cjk)
    elif latin:
        european_problems(en, tr, item, latin, conf, rep, iid, where, food)
    else:
        masked = mask(tr)
        tokens = [w.lower() for w in WORD.findall(masked)]
        english = sorted({w for w in tokens if w in ENGLISH_STRONG})
        if english and tr.strip() != en.strip():
            (rep.warn if food else rep.error)(iid, where + 'English words left: ' + ', '.join(english))
        weak = sorted({w for w in tokens if w in ENGLISH_WEAK})
        if weak:
            rep.warn(iid, where + 'English gym words: ' + ', '.join(weak) + ' (see the glossary)')
    if lang != 'vi' and VIETNAMESE.search(tr) and not VIETNAMESE.search(en):
        (rep.warn if food else rep.error)(iid, where + 'Vietnamese letters left: ' + ''.join(sorted(set(VIETNAMESE.findall(tr)))))
    if tr.strip() == en.strip() and len(letters(mask(SPEC.sub('', en)))) >= 4 and len(WORD.findall(mask(en))) >= 1 \
            and not item.get('fixed') and kind not in ('fixed',) and not (latin and borrowed_only(tr, latin, conf)):
        rep.warn(iid, where + 'same as the English')
    # Language rules.
    if conf.get('inverted'):
        for p in inverted_problems(tr):
            rep.error(iid, where + p)
    if conf.get('decimal') == ',':
        decimal_problems(en, tr, rep, iid, conf.get('group4', False), latin)
    if conf.get('not_spanish'):
        spanish = ''.join(ch for ch in SPANISH_ONLY if tr.count(ch) > en.count(ch))
        if spanish:
            (rep.warn if food else rep.error)(iid, where + f'Spanish letters the English doesn\'t have: {spanish}')
    if conf.get('brazilian'):
        masked_tr = mask(tr)
        for pat, brazil in EUROPEAN_PT:
            found = sorted({m.group(0) for m in pat.finditer(masked_tr)})
            if found:
                rep.warn(iid, where + f'European Portuguese or tu form: {", ".join(found)} (Brazil: {brazil})')
    # Softer things.
    if conf.get('caseless') or conf.get('nouns'):   # German capitalises every noun: no Title Case warning
        pass
    elif kind in ('label', 'button', 'title', 'tab', 'segment', 'badge', 'pill', 'cue-title', 'stance', 'xray-chip',
                  'xray-title', 'xray-legend'):
        ws = [w for w in WORD.findall(mask(tr)) if len(w) >= 4]
        if len(ws) >= 2 and all(w[0].isupper() for w in ws) and not all(w.isupper() for w in ws):
            rep.warn(iid, where + 'Title Case: write sentence case (only the first word and names capitalised)')
    if latin and not food and starts_small(en, tr, conf):
        rep.warn(iid, where + 'starts with a small letter where the English starts with a capital')
    end_en = re.search(r'([.:!?…])["”’)\]]*\s*$', en)
    if cjk:   # 。！？： end a sentence as . ! ? : do; 」』）】 close it
        end_tr = re.search(r'([.:!?…])["”’)\]」』）】]*\s*$', tr.translate(CJK_END))
    elif latin:   # German “ « and French » close it, French spaces it
        end_tr = LATIN_END.search(tr)
        if latin == 'de' and not end_en and end_tr and re.search(r'\d\.\s*$', tr):   # an ordinal or a date: am 19.12.
            end_tr = None
    else:
        end_tr = re.search(r'([.:!?…])["”’)\]]*\s*$', tr)
    if bool(end_en) != bool(end_tr) or (end_en and end_tr and end_en.group(1) != end_tr.group(1)):
        rep.warn(iid, where + f'end punctuation: English "{end_en.group(1) if end_en else ""}", here "{end_tr.group(1) if end_tr else ""}"')
    for ch in SYMBOLS:
        if en.count(ch) != tr.count(ch):
            # Korean writes a range with ~ (3~5세트), as the site does.
            if korean and ch == '–' and en.count(ch) - tr.count(ch) == tr.count('~') - en.count('~'):
                continue
            if cjk and cjk_same_mark(ch, en, tr):
                continue
            if latin in LATIN_QUOTES and ch in '“”':   # German „…“, French « … », Italian «…»: latin_quotes
                continue
            rep.warn(iid, where + f'"{ch}" ×{en.count(ch)} in English, ×{tr.count(ch)} here')
    if latin in LATIN_QUOTES and any(q in en + tr for q in '“”„«»') and tr.count('"') <= en.count('"'):
        q = latin_quotes(en, tr, latin)
        if q:
            rep.warn(iid, where + q)
    if sorted(EMOJI.findall(en)) != sorted(EMOJI.findall(tr)):
        rep.warn(iid, where + 'emoji differ from the English')
    if '  ' in tr and '  ' not in en:
        rep.warn(iid, where + 'double space')


def check_plural(en, tr, item, lang, conf, rep, iid):
    if not isinstance(tr, dict):
        rep.error(iid, 'needs plural forms {"one": ..., "other": ...}')
        return
    forms, ok = conf['forms'], set(conf['forms']) | set(conf.get('accepted', ()))
    for f in forms:
        if f not in tr:
            rep.error(iid, f'the "{f}" form is missing ({lang}: {" + ".join(forms)})')
    for f in tr:
        if f not in ok:
            rep.error(iid, f'"{f}" is not a {lang} plural form ({", ".join(sorted(ok))})')
    for f, v in tr.items():
        if f in ok:
            check_text(en.get(f, en.get('other', '')), v, item, lang, conf, rep, iid, form=f)


def check_substitutions(en, tr, item, lang, conf, rep, iid):
    if not isinstance(tr, dict) or not isinstance(tr.get('format'), str) or not isinstance(tr.get('substitutions'), dict):
        rep.error(iid, 'needs {"format": "... %#@name@ ...", "substitutions": {"name": {"one": ..., "other": ...}}}')
        return
    names_en = set(en['substitutions'])
    names_tr = set(tr['substitutions'])
    if names_en != names_tr:
        rep.error(iid, f'substitution names differ: {sorted(names_en)} vs {sorted(names_tr)}')
    for name in names_en:
        found = re.findall(r'%(\d+\$)?#@' + re.escape(name) + '@', tr['format'])
        if len(found) != 1:
            rep.error(iid, f'the format must hold %#@{name}@ exactly once')
            continue
        pos = re.search(r'%(\d+\$)?#@' + re.escape(name) + '@', en['format'])
        if pos and pos.group(1) and found[0] != pos.group(1):
            rep.error(iid, f'keep %{pos.group(1)}#@{name}@ numbered as the English does')
    extra = [m.group(2) for m in SUBST.finditer(tr['format']) if m.group(2) not in names_en]
    if extra:
        rep.error(iid, f'unknown substitutions in the format: {extra}')
    plain_en, plain_tr = specs(en['format']), specs(tr['format'])
    if any(x[0] for x in plain_en) and plain_tr and not all(x[0] for x in plain_tr):
        rep.error(iid, 'format: number every specifier as the English does (%2$@, %3$lld): '
                       'the substitutions take their own arguments')
    # The format without its substitutions, then each substitution's forms.
    check_text(SUBST.sub('§', en['format']), SUBST.sub('§', tr['format']), {**item, 'max': None, 'target': None},
               lang, conf, rep, iid, form='format')
    forms, ok = conf['forms'], set(conf['forms']) | set(conf.get('accepted', ()))
    for name in names_en & names_tr:
        e, t = en['substitutions'][name], tr['substitutions'][name]
        if not isinstance(t, dict):
            rep.error(iid, f'substitution "{name}" needs plural forms')
            continue
        for f in forms:
            if f not in t:
                rep.error(iid, f'substitution "{name}": the "{f}" form is missing')
        for f, v in t.items():
            if f not in ok:
                rep.error(iid, f'substitution "{name}": "{f}" is not a {lang} plural form')
                continue
            e_form = e.get(f, e.get('other', ''))
            e_pos = sorted(x[0] for x in specs(e_form) if x[0])
            if e_pos and isinstance(v, str) and sorted(x[0] or '' for x in specs(v)) != e_pos:
                rep.error(iid, f'substitution "{name}".{f}: keep the numbered specifiers of the English '
                               f'({", ".join("%" + p + "$" for p in e_pos)})')
            check_text(e.get(f, e.get('other', '')), v, {**item, 'max': None, 'target': None}, lang, conf, rep, iid,
                       form=f'{name}.{f}')
    if item.get('max') is not None or item.get('target') is not None:
        whole = tr['format']
        for name, t in tr['substitutions'].items():
            if isinstance(t, dict):
                whole = re.sub(r'%(?:\d+\$)?#@' + re.escape(name) + '@', t.get('other', ''), whole)
        n = display_len(whole, conf)
        if item.get('max') is not None and n > item['max']:
            rep.error(iid, f'{length_text(n, conf)} with the "other" forms, at most {item["max"]}')
        elif item.get('target') is not None and n > item['target']:
            rep.warn(iid, f'{length_text(n, conf)} with the "other" forms, aim for {item["target"]} or fewer')


def load_build():
    spec = importlib.util.spec_from_file_location('food_build', BUILD_PY)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def check_food_name(item, tr, rep, iid, seen):
    if not isinstance(tr, dict) or not isinstance(tr.get('name'), str):
        rep.error(iid, 'needs {"name": "...", "aka": [...]}')
        return
    name = unicodedata.normalize('NFC', tr['name'].strip())
    if not name:
        rep.error(iid, 'empty name')
    elif name.startswith('[translate]'):
        rep.error(iid, 'still marked [translate]')
    else:
        if len(name) > 80:
            rep.error(iid, f'name is {len(name)} characters, at most 80')
        key = name.casefold()
        if key in seen:
            rep.error(iid, f'"{name}" is also the name of {seen[key]}: names tell foods apart')
        seen.setdefault(key, iid)
        en = item.get('en', '')
        if isinstance(en, str) and name.casefold() == en.strip().casefold():
            rep.warn(iid, f'"{name}" is the English name')
    aka = tr.get('aka', [])
    if not isinstance(aka, list) or not all(isinstance(a, str) for a in aka):
        rep.error(iid, '"aka" needs a list of names')
        return

    def plain(t):
        return ''.join(ch for ch in unicodedata.normalize('NFD', t.casefold()) if unicodedata.category(ch) != 'Mn')

    said = [plain(name)] + [plain(a) for a in aka]
    for word in item.get('must_include', []):
        if not any(re.search(r'(?<!\w)' + re.escape(plain(word)) + r'(?!\w)', t) for t in said):
            rep.error(iid, f'the name or an other name must hold "{word}": the glossary\'s example phrases use it')
    for a in aka:
        a = a.strip()
        if not a or a.startswith('[translate]'):
            rep.error(iid, f'other name "{a}" is empty or marked')
        elif len(a) > 80:
            rep.error(iid, f'other name "{a[:30]}…" is {len(a)} characters, at most 80')


def check_size_word(item, tr, lang, conf, rep, iid, build):
    forms = build.plural_categories(lang) if build else conf['forms']
    if not isinstance(tr, dict):
        rep.error(iid, f'needs {{{", ".join(repr(f) + ": ..." for f in forms)}}}')
        return
    for f in forms:
        if not isinstance(tr.get(f), str) or not tr[f].strip():
            rep.error(iid, f'the "{f}" form is missing or empty')
    for f in tr:
        if f not in forms:
            rep.error(iid, f'"{f}": {lang} size words take {" and ".join(forms)} only')
    for f, w in tr.items():
        if not isinstance(w, str) or not w.strip():
            continue
        if w.strip().startswith('[translate]'):
            rep.error(iid, f'{f}: still marked [translate]')
            continue
        why = build.size_word_problem(w) if build else None
        if why:
            rep.error(iid, f'{f}: "{w}": {why}')
        if lang != 'vi' and VIETNAMESE.search(w):
            rep.error(iid, f'{f}: Vietnamese letters in "{w}"')
        simplified = sorted(simplified_in(w, conf))
        if simplified:
            rep.error(iid, f'{f}: Simplified Chinese characters in "{w}": '
                      + ', '.join(f'{c} ({TRAD_OF[c]})' for c in simplified))
        en = item.get('en', {})
        en_word = en.get(f) or en.get('other') if isinstance(en, dict) else ''
        if lang == 'id' and f == 'other' and isinstance(tr.get('one'), str) and tr['one'].strip() \
                and tr['one'].strip() != w.strip():
            rep.warn(iid, f'"{tr["one"]}" and "{w}": Indonesian doesn\'t change a word after a number ("1 butir", '
                          '"3 butir"): write the same word in one and other')
        if conf.get('nouns'):   # German: a noun ("2 Scheiben", "1 kleine Schüssel")
            if not any(x[:1].isupper() for x in w.split()):
                rep.warn(iid, f'{f}: "{w}": a German size word is a noun with a capital (Scheibe, Stück, Glas)')
        elif w[:1].isupper() and en_word and not en_word[:1].isupper():
            rep.warn(iid, f'{f}: "{w}" starts with a capital; size words follow a count in lower case')


def check_food_words(item, tr, lang, rep, iid):
    if not isinstance(tr, dict):
        rep.error(iid, 'needs the whole FoodWords file as a JSON object')
        return
    template = json.load(open(FOOD_WORDS_TEMPLATE, encoding='utf-8'))
    ids = {x['id'] for x in json.load(open(FOOD_TABLE, encoding='utf-8'))['items']}
    if tr.get('version') != 1:
        rep.error(iid, f'"version" is {tr.get("version")!r}: the app reads 1 only')
    if tr.get('language') != lang:
        rep.error(iid, f'"language" is {tr.get("language")!r}: it must be "{lang}"')
    for key in template:
        # elisions and compoundEnds came in with de/fr (2026-12-19), countAfter
        # and unitsAfterFood with id (2026-12-20); the app reads a missing one
        # as empty (false), so older files may leave them out.
        if key not in tr and key not in ('elisions', 'compoundEnds', 'countAfter', 'unitsAfterFood'):
            rep.error(iid, f'"{key}" is missing')
    for key in tr:
        if key not in template:
            rep.warn(iid, f'"{key}" is not read')
    for key in ('headFirst', 'segment', 'marksMatter', 'countAfter'):
        if key in tr and not isinstance(tr[key], bool):
            rep.error(iid, f'"{key}" must be true or false')
    if LANGS.get(lang, {}).get('korean'):
        # FOOD_WORDS.md: Korean glues particles on, says the food's word last,
        # and writes spaces.
        if not tr.get('particles'):
            rep.error(iid, '"particles" must list the Korean particles ("을", "를", "랑"...): FOOD_WORDS.md')
        if tr.get('headFirst') is not False:
            rep.error(iid, '"headFirst" must be false in Korean (the food\'s word comes last: "삶은 달걀")')
        if tr.get('segment') is not False:
            rep.error(iid, '"segment" must be false in Korean (it writes spaces)')
    if LANGS.get(lang, {}).get('cjk'):
        # FOOD_WORDS.md: Japanese and Chinese say the food's word last and
        # write no spaces, so runs of Han and kana are split into words.
        language = 'Japanese' if lang == 'ja' else 'Chinese'
        if tr.get('headFirst') is not False:
            rep.error(iid, f'"headFirst" must be false in {language} (the food\'s word comes last: "ゆで卵", "水煮蛋")')
        if tr.get('segment') is not True:
            rep.error(iid, f'"segment" must be true in {language} (written without spaces: FOOD_WORDS.md)')
    if LANGS.get(lang, {}).get('latin'):
        # FOOD_WORDS.md: French says the food's word first ("œuf dur", "riz
        # frit"); German mostly last ("gekochtes Ei", "Hühnersuppe"). Both
        # write spaces.
        language = LATIN_LANGUAGE[LANGS[lang]['latin']]
        if lang == 'fr' and tr.get('headFirst') is not True:
            rep.error(iid, '"headFirst" must be true in French (the food\'s word comes first: "œuf dur", "riz frit")')
        if lang == 'de' and tr.get('headFirst') is not False:
            rep.warn(iid, '"headFirst" is false in German as a rule (the food\'s word comes last: "gekochtes Ei", '
                          '"gebratener Reis")')
        # Italian and Indonesian say the food's word first too ("uovo sodo",
        # "riso fritto"; "telur rebus", "nasi goreng"); Italian elides as French does.
        if lang in LATIN_NEW and tr.get('headFirst') is not True:
            rep.error(iid, f'"headFirst" must be true in {language} (the food\'s word comes first: '
                      + ('"uovo sodo", "riso fritto")' if lang == 'it' else '"telur rebus", "nasi goreng")'))
        if lang == 'it' and not tr.get('elisions'):
            rep.warn(iid, '"elisions" is empty: Italian glues l’, d’, un’, dell’, all’, nell’... onto the next word '
                          '("un succo d’arancia", "un’insalata"): list them (FOOD_WORDS.md, French elisions)')
        if tr.get('segment') is not False:
            rep.error(iid, f'"segment" must be false in {language} (it writes spaces)')

    def words_list(key, v):
        if not isinstance(v, list) or not all(isinstance(x, str) and x.strip() for x in v):
            rep.error(iid, f'"{key}" must be a list of words')
            return False
        if not v and key not in FOOD_MAY_BE_EMPTY and template.get(key):
            rep.warn(iid, f'"{key}" is empty')
        if any(x != x.strip() or '  ' in x for x in v):
            rep.warn(iid, f'"{key}": extra spaces in a word')
        return True

    for key in FOOD_LIST_KEYS:
        if key in tr:
            words_list(key, tr[key])
    for key in FOOD_NUMBER_MAPS:
        v = tr.get(key)
        if v is None: continue
        if not isinstance(v, dict) or not all(isinstance(k, str) and isinstance(x, (int, float)) and not isinstance(x, bool)
                                              and x > 0 for k, x in v.items()):
            rep.error(iid, f'"{key}" must map words to positive numbers')
        elif not v:
            rep.warn(iid, f'"{key}" is empty')
    for key in FOOD_WORD_MAPS:
        v = tr.get(key)
        if v is None: continue
        if not isinstance(v, dict) or not all(isinstance(k, str) and isinstance(x, str) for k, x in v.items()):
            rep.error(iid, f'"{key}" must map words to words')
        elif key == 'usual':
            for w, fid in v.items():
                if fid not in ids:
                    rep.error(iid, f'"usual": "{w}" -> "{fid}" is not a FoodTable.json id')
    # Lists still holding the template's English words.
    skip = {'version', 'language', 'headFirst', 'segment', 'marksMatter', 'tests', 'plurals', 'spellings',
            'speechLocales'}
    same = [k for k in template if k not in skip and template[k] and tr.get(k) == template[k]]
    if isinstance(tr.get('units'), dict):
        same += [f'units.{f}' for f, ws in template.get('units', {}).items() if ws and tr['units'].get(f) == ws]
    if len(same) >= 10:
        rep.error(iid, f'{len(same)} keys still hold the template\'s English words: ' + ', '.join(same[:12]))
    elif same:
        rep.warn(iid, 'the template\'s English words, unchanged: ' + ', '.join(same))
    units = tr.get('units')
    if units is not None:
        if not isinstance(units, dict):
            rep.error(iid, '"units" must map unit families to lists of words')
        else:
            for fam, ws in units.items():
                if fam not in UNIT_FAMILIES:
                    rep.error(iid, f'"units": "{fam}" is not a unit family ({", ".join(sorted(UNIT_FAMILIES))})')
                words_list(f'units.{fam}', ws)
            for fam in template.get('units', {}):
                if fam not in units:
                    rep.warn(iid, f'"units": no "{fam}" family')
    before = tr.get('unitsBeforeNumber') or []
    all_units = {w for ws in (units or {}).values() if isinstance(ws, list) for w in ws}
    for w in before if isinstance(before, list) else []:
        if w not in all_units:
            rep.error(iid, f'"unitsBeforeNumber": "{w}" must be in "units" too')
    after = tr.get('unitsAfterFood') or []
    for w in after if isinstance(after, list) else []:
        if w not in all_units:
            rep.error(iid, f'"unitsAfterFood": "{w}" must be in "units" too')
    neg = tr.get('negations')
    if neg is not None:
        if not isinstance(neg, dict):
            rep.error(iid, '"negations" needs {"verb", "alone", "meal", "after"}')
        else:
            for k in ('verb', 'alone', 'meal', 'after'):
                if k not in neg:
                    rep.error(iid, f'"negations.{k}" is missing')
                elif not isinstance(neg[k], list) or not all(isinstance(x, str) and x.strip() for x in neg[k]):
                    rep.error(iid, f'"negations.{k}" must be a list of words')
    plurals = tr.get('plurals')
    if plurals is not None and (not isinstance(plurals, list) or not all(
            isinstance(p, list) and len(p) == 2 and all(isinstance(x, str) for x in p) for p in plurals)):
        rep.error(iid, '"plurals" must be a list of [plural ending, singular ending]')
    locales = tr.get('speechLocales')
    if isinstance(locales, list):
        for loc in locales:
            if not re.fullmatch(r'[a-z]{2,3}(-[A-Z][a-z]{3})?-[A-Z]{2}', str(loc)) or not str(loc).startswith(lang.split('-')[0]):
                rep.warn(iid, f'"speechLocales": "{loc}" is not a {lang} dictation locale like {lang.split("-")[0]}-XX')
    tests = tr.get('tests')
    if not isinstance(tests, list) or not tests:
        rep.error(iid, '"tests" must list the phrases and the foods they give')
        tests = []
    phrases = []
    for i, t in enumerate(tests):
        w = f'tests[{i}]'
        if not isinstance(t, dict) or not isinstance(t.get('phrase'), str) or not isinstance(t.get('foods'), list):
            rep.error(iid, f'{w} needs {{"phrase": "...", "foods": [{{"id": ..., "count"|"grams"|"kcal": ...}}]}}')
            continue
        phrases.append(t['phrase'].strip().casefold())
        if VIETNAMESE.search(t['phrase']) and lang != 'vi':
            rep.warn(iid, f'{w}: Vietnamese letters in "{t["phrase"]}"')
        for food in t['foods']:
            if not isinstance(food, dict) or food.get('id') not in ids:
                rep.error(iid, f'{w}: "{food.get("id") if isinstance(food, dict) else food}" is not a FoodTable.json id')
                continue
            for k, v in food.items():
                if k == 'id': continue
                if k == 'name':
                    # Optional: checkWords compares it with ParsedFood.name (FOOD_WORDS.md).
                    if not isinstance(v, str) or not v.strip():
                        rep.error(iid, f'{w}: "name" must be the food\'s name as text')
                    continue
                if k not in ('count', 'grams', 'kcal'):
                    rep.error(iid, f'{w}: "{k}" is not checked (count, grams, kcal, name)')
                elif not isinstance(v, (int, float)) or isinstance(v, bool) or v <= 0:
                    rep.error(iid, f'{w}: "{k}" must be a positive number')
    for need in item.get('required_tests', []):
        if need.strip().casefold() not in phrases:
            rep.error(iid, f'the tests must hold the glossary\'s example "{need}"')
    by_phrase = {t['phrase'].strip().casefold(): t for t in tests
                 if isinstance(t, dict) and isinstance(t.get('phrase'), str) and isinstance(t.get('foods'), list)}
    for example in item.get('example_tests', []):
        got = by_phrase.get(example['phrase'].strip().casefold())
        if got is None:
            continue
        want_ids = sorted(f['id'] for f in example['foods'])
        got_ids = sorted(f.get('id') for f in got['foods'] if isinstance(f, dict))
        if want_ids != got_ids:
            rep.error(iid, f'test "{example["phrase"]}" must give {want_ids}, not {got_ids}')
    usual = tr.get('usual') if isinstance(tr.get('usual'), dict) else {}
    for word, fid in item.get('required_usual', {}).items():
        if usual.get(word) != fid:
            rep.error(iid, f'"usual" must map "{word}" to "{fid}" (the glossary\'s example phrases read it)')


def output_of(item):
    if item.get('fixed') is not None:
        return 'fixed'
    out = item.get('output')
    if out: return out
    en = item.get('en')
    if isinstance(en, dict):
        return 'substitutions' if 'format' in en else 'plural'
    return 'string'


def check(batch_items, out, lang, rep):
    conf = LANGS.get(lang, DEFAULT_LANG)
    if lang not in LANGS:
        rep.warn('-', f'{lang} has no settings here: checked with one + other plural forms and a decimal point')
    build = None
    seen_names = {}
    ids = set()
    for item in batch_items:
        iid = item.get('id', item.get('key'))
        if iid in ids:
            rep.error(iid, 'the batch has this id twice')
        ids.add(iid)
        if iid not in out:
            rep.error(iid, 'no translation')
            continue
        tr = out[iid]
        shape = output_of(item)
        en = item.get('en')
        if shape == 'fixed':
            if tr != item['fixed']:
                rep.error(iid, f'must be exactly {json.dumps(item["fixed"], ensure_ascii=False)}')
        elif shape == 'string':
            if not isinstance(en, str):
                rep.error(iid, 'the batch item has no English string')
                continue
            check_text(en, tr, item, lang, conf, rep, iid)
        elif shape == 'plural':
            check_plural(en, tr, item, lang, conf, rep, iid)
        elif shape == 'substitutions':
            check_substitutions(en, tr, item, lang, conf, rep, iid)
        elif shape == 'food-name':
            check_food_name(item, tr, rep, iid, seen_names)
            if isinstance(tr, dict) and isinstance(tr.get('name'), str) and isinstance(en, str):
                check_text(en, tr['name'], {**item, 'max': None, 'target': None}, lang, conf, rep, iid, form='name')
            aka = tr.get('aka') if isinstance(tr, dict) and isinstance(tr.get('aka'), list) else []
            simplified = sorted({c for a in aka if isinstance(a, str) for c in simplified_in(a, conf)})
            if simplified:   # FOOD_WORDS.md: Simplified and Traditional are different words
                rep.warn(iid, 'other names: Simplified Chinese characters ' + ', '.join(
                    f'{c} ({TRAD_OF[c]})' for c in simplified) + ': what the language\'s dictation writes never holds them')
        elif shape == 'size-word':
            if build is None:
                build = load_build()
            check_size_word(item, tr, lang, conf, rep, iid, build)
        elif shape == 'food-words':
            check_food_words(item, tr, lang, rep, iid)
        else:
            rep.error(iid, f'unknown output shape "{shape}" in the batch')
    for k in out:
        if k not in ids:
            rep.error(k, 'not an id of this batch')


# Simplified Chinese characters, each with ICU's Traditional one: every
# character U+4E00-U+9FFF that ICU's Hans-Hant transform changes (2,550; built
# 2026-12-18 on the Mac through Foundation's StringTransform:
#   for v in 0x4E00...0x9FFF { let s = String(Character(Unicode.Scalar(v)!))
#       if let t = s.applyingTransform(StringTransform(rawValue: "Hans-Hant"), reverse: false), t != s { print(s + t) } }
# ). Chinese: an error where Big5, Taiwan's character set, doesn't hold the
# character (个, 们, 这, 体 not: Big5 holds 体 as a rare word, a warning);
# Japanese: an error where JIS (cp932) doesn't hold it (们, 这, 说, not 国 or 学).
HANS_HANT = '''
万萬 与與 丑醜 专專 业業 丛叢 东東 丝絲 丢丟 两兩 严嚴 丧喪 个個 丰豐 临臨 为為 丽麗 举舉 么麼 义義 乌烏 乐樂 乔喬 习習 乡鄉 书書 买買 乱亂 争爭 于於
亏虧 云雲 亘亙 亚亞 产產 亩畝 亲親 亵褻 亸嚲 亿億 仅僅 仆僕 从從 仑侖 仓倉 仪儀 们們 价價 众眾 优優 会會 伛傴 伞傘 伟偉 传傳 伣俔 伤傷 伥倀 伦倫 伧傖
伪偽 伫佇 体體 佣傭 佥僉 侠俠 侣侶 侥僥 侦偵 侧側 侨僑 侩儈 侪儕 侬儂 俣俁 俦儔 俨儼 俩倆 俪儷 俫倈 俭儉 债債 倾傾 偬傯 偻僂 偾僨 偿償 傥儻 傧儐 储儲
傩儺 儿兒 兑兌 兖兗 党黨 兰蘭 关關 兴興 兹茲 养養 兽獸 冁囅 内內 冈岡 册冊 写寫 军軍 农農 冯馮 冲衝 决決 况況 冻凍 净淨 凄淒 凉涼 减減 凑湊 凛凜 几幾
凤鳳 凫鳧 凭憑 凯凱 击擊 凿鑿 刍芻 刘劉 则則 刚剛 创創 删刪 别別 刬剗 刭剄 刹剎 刽劊 刿劌 剀剴 剂劑 剐剮 剑劍 剥剝 剧劇 劝勸 办辦 务務 劢勱 动動 励勵
劲勁 劳勞 势勢 勋勳 勚勩 匀勻 匦匭 匮匱 区區 医醫 华華 协協 单單 卖賣 占佔 卢盧 卤鹵 卧臥 卫衛 却卻 厂廠 厅廳 历歷 厉厲 压壓 厌厭 厍厙 厐龎 厕廁 厘釐
厢廂 厣厴 厦廈 厨廚 厩廄 厮廝 县縣 叁叄 参參 叆靉 叇靆 双雙 发發 变變 叙敘 叠疊 叶葉 号號 叹嘆 叽嘰 后後 吓嚇 吕呂 吗嗎 吣唚 吨噸 听聽 启啓 吴吳 呐吶
呒嘸 呓囈 呕嘔 呖嚦 呗唄 员員 呙咼 呛嗆 呜嗚 咏詠 咙嚨 咛嚀 咝噝 咤吒 响響 哑啞 哒噠 哓嘵 哔嗶 哕噦 哗嘩 哙噲 哜嚌 哝噥 哟喲 唛嘜 唝嗊 唠嘮 唡啢 唢嗩
唤喚 啧嘖 啬嗇 啭囀 啮嚙 啰囉 啴嘽 啸嘯 喂餵 喷噴 喽嘍 喾嚳 嗫囁 嗳噯 嘘噓 嘤嚶 嘱囑 噜嚕 嚣囂 团團 园園 囱囪 围圍 囵圇 国國 图圖 圆圓 圣聖 圹壙 场場
坂阪 坏壞 块塊 坚堅 坛壇 坜壢 坝壩 坞塢 坟墳 坠墜 垄壟 垅壠 垆壚 垒壘 垦墾 垩堊 垫墊 垭埡 垯墶 垱壋 垲塏 垴堖 埘塒 埙塤 埚堝 埯垵 堑塹 堕墮 塆壪 墙牆
壮壯 声聲 壳殼 壶壺 壸壼 处處 备備 复復 够夠 头頭 夸誇 夹夾 夺奪 奁奩 奂奐 奋奮 奖獎 奥奧 妆妝 妇婦 妈媽 妩嫵 妪嫗 妫媯 姗姍 姹奼 娄婁 娅婭 娆嬈 娇嬌
娈孌 娱娛 娲媧 娴嫻 婳嫿 婴嬰 婵嬋 婶嬸 媪媼 媭嬃 嫒嬡 嫔嬪 嫱嬙 嬷嬤 孙孫 学學 孪孿 宁寧 宝寶 实實 宠寵 审審 宪憲 宫宮 宽寬 宾賓 寝寢 对對 寻尋 导導
寿壽 将將 尔爾 尘塵 尝嘗 尧堯 尴尷 尸屍 尽盡 层層 屃屓 屉屜 届屆 属屬 屡屢 屦屨 屿嶼 岁歲 岂豈 岖嶇 岗崗 岘峴 岙嶴 岚嵐 岛島 岭嶺 岽崬 岿巋 峃嶨 峄嶧
峡峽 峣嶢 峤嶠 峥崢 峦巒 崂嶗 崃崍 崄嶮 崭嶄 嵘嶸 嵚嶔 嵝嶁 巅巔 巩鞏 巯巰 币幣 帅帥 师師 帏幃 帐帳 帘簾 帜幟 带帶 帧幀 帮幫 帱幬 帻幘 帼幗 幂冪 干乾
并並 广廣 庄莊 庆慶 庐廬 庑廡 库庫 应應 庙廟 庞龐 废廢 庼廎 廪廩 开開 异異 弃棄 弑弒 张張 弥彌 弪弳 弯彎 弹彈 强強 归歸 当當 录錄 彟彠 彦彥 彷徬 彻徹
征徵 径徑 徕徠 忆憶 忏懺 忧憂 忾愾 怀懷 态態 怂慫 怃憮 怄慪 怅悵 怆愴 怜憐 总總 怼懟 怿懌 恋戀 恒恆 恳懇 恶惡 恸慟 恹懨 恺愷 恻惻 恼惱 恽惲 悦悅 悫愨
悬懸 悭慳 悮悞 悯憫 惊驚 惧懼 惨慘 惩懲 惫憊 惬愜 惭慚 惮憚 惯慣 愠慍 愤憤 愦憒 愿願 慑懾 慭憖 懑懣 懒懶 懔懍 戆戇 戋戔 戏戲 戗戧 战戰 戬戩 戯戱 户戶
扑撲 执執 扩擴 扪捫 扫掃 扬揚 扰擾 抚撫 抛拋 抟摶 抠摳 抡掄 抢搶 护護 报報 担擔 拟擬 拢攏 拣揀 拥擁 拦攔 拧擰 拨撥 择擇 挂掛 挚摯 挛攣 挜掗 挝撾 挞撻
挟挾 挠撓 挡擋 挢撟 挣掙 挤擠 挥揮 挦撏 挽輓 捝挩 捞撈 损損 捡撿 换換 捣搗 据據 掳擄 掴摑 掷擲 掸撣 掺摻 掼摜 揽攬 揾搵 揿撳 搀攙 搁擱 搂摟 搅攪 携攜
摄攝 摅攄 摆擺 摇搖 摈擯 摊攤 撄攖 撑撐 撵攆 撷擷 撸擼 撺攛 擞擻 攒攢 敌敵 敛斂 敩斆 数數 斋齋 斓斕 斗鬥 斩斬 断斷 无無 旧舊 时時 旷曠 旸暘 昙曇 昵暱
昼晝 昽曨 显顯 晋晉 晒曬 晓曉 晔曄 晕暈 晖暉 暂暫 暧曖 术術 朴樸 机機 杀殺 杂雜 权權 杆桿 杠槓 条條 来來 杨楊 杩榪 杰傑 极極 构構 枞樅 枢樞 枣棗 枥櫪
枧梘 枨棖 枪槍 枫楓 枭梟 柜櫃 柠檸 柽檉 栀梔 栅柵 标標 栈棧 栉櫛 栊櫳 栋棟 栌櫨 栎櫟 栏欄 树樹 栖棲 样樣 栾欒 桠椏 桡橈 桢楨 档檔 桤榿 桥橋 桦樺 桧檜
桨槳 桩樁 梦夢 梼檮 梾棶 梿槤 检檢 棁梲 棂櫺 棱稜 椁槨 椟櫝 椠槧 椤欏 椭橢 楼樓 榄欖 榅榲 榇櫬 榈櫚 榉櫸 槚檟 槛檻 槟檳 槠櫧 横橫 樯檣 樱櫻 橥櫫 橱櫥
橹櫓 橼櫞 檩檁 欢歡 欤歟 欧歐 歼殲 殁歿 殇殤 残殘 殒殞 殓殮 殚殫 殡殯 殴毆 毁毀 毂轂 毕畢 毙斃 毡氈 毵毿 氇氌 气氣 氢氫 氩氬 氲氳 汇匯 汉漢 汤湯 汹洶
沉沈 沟溝 没沒 沣灃 沤漚 沥瀝 沦淪 沧滄 沨渢 沩溈 沪滬 泄洩 泞濘 泪淚 泶澩 泷瀧 泸瀘 泺濼 泻瀉 泼潑 泽澤 泾涇 洁潔 洒灑 洼窪 浃浹 浅淺 浆漿 浇澆 浈湞
浉溮 浊濁 测測 浍澮 济濟 浏瀏 浐滻 浑渾 浒滸 浓濃 浔潯 浕濜 涂塗 涌湧 涛濤 涝澇 涞淶 涟漣 涠潿 涡渦 涢溳 涣渙 涤滌 润潤 涧澗 涨漲 涩澀 淀澱 渊淵 渌淥
渍漬 渎瀆 渐漸 渑澠 渔漁 渖瀋 渗滲 温溫 湾灣 湿濕 溁濚 溃潰 溅濺 溆漵 溇漊 滗潷 滚滾 滞滯 滟灧 滠灄 满滿 滢瀅 滤濾 滥濫 滦灤 滨濱 滩灘 滪澦 漓灕 漤灠
潆瀠 潇瀟 潋瀲 潍濰 潜潛 潴瀦 澛瀂 澜瀾 濑瀨 濒瀕 灏灝 灭滅 灯燈 灵靈 灾災 灿燦 炀煬 炉爐 炖燉 炜煒 炝熗 点點 炼煉 炽熾 烁爍 烂爛 烃烴 烛燭 烟煙 烦煩
烧燒 烨燁 烩燴 烫燙 烬燼 热熱 焕煥 焖燜 焘燾 煴熅 爱愛 爷爺 牍牘 牦氂 牵牽 牺犧 犊犢 状狀 犷獷 犸獁 犹猶 狈狽 狝獮 狞獰 独獨 狭狹 狮獅 狯獪 狰猙 狱獄
狲猻 猃獫 猎獵 猕獼 猡玀 猪豬 猫貓 猬蝟 献獻 獭獺 玑璣 玙璵 玚瑒 玛瑪 玮瑋 环環 现現 玱瑲 玺璽 珐琺 珑瓏 珰璫 珲琿 琎璡 琏璉 琐瑣 琼瓊 瑶瑤 瑷璦 璎瓔
瓒瓚 瓮甕 瓯甌 电電 画畫 畅暢 畴疇 疖癤 疗療 疟瘧 疠癘 疡瘍 疬癧 疭瘲 疮瘡 疯瘋 疱皰 疴痾 痈癰 痉痙 痒癢 痖瘂 痨癆 痪瘓 痫癇 瘅癉 瘆瘮 瘗瘞 瘘瘻 瘪癟
瘫癱 瘾癮 瘿癭 癞癩 癣癬 癫癲 皑皚 皱皺 皲皸 盏盞 盐鹽 监監 盖蓋 盗盜 盘盤 眍瞘 眦眥 眬矓 着著 睁睜 睐睞 睑瞼 睾睪 瞆瞶 瞒瞞 瞩矚 矫矯 矶磯 矾礬 矿礦
砀碭 码碼 砖磚 砗硨 砚硯 砜碸 砺礪 砻礱 砾礫 础礎 硁硜 硕碩 硖硤 硗磽 硙磑 硚礄 确確 硷礆 碍礙 碛磧 碜磣 碱鹼 礴礡 礼禮 祃禡 祎禕 祢禰 祯禎 祷禱 祸禍
禀稟 禄祿 禅禪 离離 秃禿 秆稈 种種 积積 称稱 秽穢 秾穠 稆穭 税稅 稣穌 稳穩 穑穡 穷窮 窃竊 窍竅 窎窵 窑窯 窜竄 窝窩 窥窺 窦竇 窭窶 竖竪 竞競 笃篤 笋筍
笔筆 笕筧 笺箋 笼籠 笾籩 筑築 筚篳 筛篩 筜簹 筝箏 筹籌 筼篔 签簽 简簡 箓籙 箦簀 箧篋 箨籜 箩籮 箪簞 箫簫 篑簣 篓簍 篮籃 篯籛 篱籬 簖籪 籁籟 籴糴 类類
籼秈 粜糶 粝糲 粤粵 粪糞 粮糧 糁糝 糇餱 紧緊 絷縶 纟糹 纠糾 纡紆 红紅 纣紂 纤纖 纥紇 约約 级級 纨紈 纩纊 纪紀 纫紉 纬緯 纭紜 纮紘 纯純 纰紕 纱紗 纲綱
纳納 纴紝 纵縱 纶綸 纷紛 纸紙 纹紋 纺紡 纻紵 纼紖 纽紐 纾紓 线線 绀紺 绁紲 绂紱 练練 组組 绅紳 细細 织織 终終 绉縐 绊絆 绋紼 绌絀 绍紹 绎繹 经經 绐紿
绑綁 绒絨 结結 绔絝 绕繞 绖絰 绗絎 绘繪 给給 绚絢 绛絳 络絡 绝絕 绞絞 统統 绠綆 绡綃 绢絹 绣繡 绤綌 绥綏 绦縧 继繼 绨綈 绩績 绪緒 绫綾 绬緓 续續 绮綺
绯緋 绰綽 绱緔 绲緄 绳繩 维維 绵綿 绶綬 绷繃 绸綢 绹綯 绺綹 绻綣 综綜 绽綻 绾綰 绿綠 缀綴 缁緇 缂緙 缃緗 缄緘 缅緬 缆纜 缇緹 缈緲 缉緝 缊縕 缋繢 缌緦
缍綞 缎緞 缏緶 缐線 缑緱 缒縋 缓緩 缔締 缕縷 编編 缗緡 缘緣 缙縉 缚縛 缛縟 缜縝 缝縫 缞縗 缟縞 缠纏 缡縭 缢縊 缣縑 缤繽 缥縹 缦縵 缧縲 缨纓 缩縮 缪繆
缫繅 缬纈 缭繚 缮繕 缯繒 缰繮 缱繾 缲繰 缳繯 缴繳 缵纘 罂罌 网網 罗羅 罚罰 罢罷 罴羆 羁羈 羟羥 羡羨 翘翹 翙翽 翚翬 耢耮 耧耬 耸聳 耻恥 聂聶 聋聾 职職
聍聹 联聯 聩聵 聪聰 肃肅 肠腸 肤膚 肮骯 肾腎 肿腫 胀脹 胁脅 胆膽 胜勝 胧朧 胨腖 胪臚 胫脛 胶膠 脉脈 脍膾 脏髒 脐臍 脑腦 脓膿 脔臠 脚腳 脱脫 脶腡 脸臉
腊臘 腌醃 腘膕 腭齶 腻膩 腽膃 腾騰 膑臏 膻羶 臜臢 舆輿 舍捨 舣艤 舰艦 舱艙 舻艫 艰艱 艳艷 艺藝 节節 芈羋 芗薌 芜蕪 芦蘆 苁蓯 苇葦 苈藶 苋莧 苌萇 苍蒼
苎苧 苏蘇 苧薴 苹蘋 范範 茎莖 茏蘢 茑蔦 茔塋 茕煢 茧繭 荆荊 荐薦 荙薘 荚莢 荛蕘 荜蓽 荞蕎 荟薈 荠薺 荡蕩 荣榮 荤葷 荥滎 荦犖 荧熒 荨蕁 荩藎 荪蓀 荫蔭
荬蕒 荭葒 荮葤 药藥 莅蒞 莱萊 莲蓮 莳蒔 莴萵 莶薟 获獲 莸蕕 莹瑩 莺鶯 莼蒓 萚蘀 萝蘿 萤螢 营營 萦縈 萧蕭 萨薩 葱蔥 蒇蕆 蒉蕢 蒋蔣 蒌蔞 蓝藍 蓟薊 蓠蘺
蓣蕷 蓥鎣 蓦驀 蔂虆 蔷薔 蔹蘞 蔺藺 蔼藹 蕰薀 蕲蘄 蕴蘊 薮藪 藓蘚 蘖櫱 虏虜 虑慮 虚虛 虫蟲 虬虯 虮蟣 虱蝨 虽雖 虾蝦 虿蠆 蚀蝕 蚁蟻 蚂螞 蚕蠶 蚝蠔 蚬蜆
蛊蠱 蛎蠣 蛏蟶 蛮蠻 蛰蟄 蛱蛺 蛲蟯 蛳螄 蛴蠐 蜕蛻 蜗蝸 蜡蠟 蝇蠅 蝈蟈 蝉蟬 蝎蠍 蝼螻 蝾蠑 螀螿 螨蟎 蟏蠨 衅釁 衔銜 补補 衬襯 衮袞 袄襖 袅裊 袆褘 袜襪
袭襲 袯襏 装裝 裆襠 裈褌 裢褳 裣襝 裤褲 裥襇 褛褸 褴襤 襕襴 见見 观觀 觃覎 规規 觅覓 视視 觇覘 览覽 觉覺 觊覬 觋覡 觌覿 觍覥 觎覦 觏覯 觐覲 觑覷 觞觴
触觸 觯觶 訚誾 詟讋 誉譽 誊謄 讠訁 计計 订訂 讣訃 认認 讥譏 讦訐 讧訌 讨討 让讓 讪訕 讫訖 讬託 训訓 议議 讯訊 记記 讱訒 讲講 讳諱 讴謳 讵詎 讶訝 讷訥
许許 讹訛 论論 讻訩 讼訟 讽諷 设設 访訪 诀訣 证證 诂詁 诃訶 评評 诅詛 识識 诇詗 诈詐 诉訴 诊診 诋詆 诌謅 词詞 诎詘 诏詔 诐詖 译譯 诒詒 诓誆 诔誄 试試
诖詿 诗詩 诘詰 诙詼 诚誠 诛誅 诜詵 话話 诞誕 诟詬 诠詮 诡詭 询詢 诣詣 诤諍 该該 详詳 诧詫 诨諢 诩詡 诪譸 诫誡 诬誣 语語 诮誚 误誤 诰誥 诱誘 诲誨 诳誑
说說 诵誦 诶誒 请請 诸諸 诹諏 诺諾 读讀 诼諑 诽誹 课課 诿諉 谀諛 谁誰 谂諗 调調 谄諂 谅諒 谆諄 谇誶 谈談 谊誼 谋謀 谌諶 谍諜 谎謊 谏諫 谐諧 谑謔 谒謁
谓謂 谔諤 谕諭 谖諼 谗讒 谘諮 谙諳 谚諺 谛諦 谜謎 谝諞 谞諝 谟謨 谠讜 谡謖 谢謝 谣謠 谤謗 谥謚 谦謙 谧謐 谨謹 谩謾 谪謫 谫謭 谬謬 谭譚 谮譖 谯譙 谰讕
谱譜 谲譎 谳讞 谴譴 谵譫 谶讖 豮豶 贝貝 贞貞 负負 贠貟 贡貢 财財 责責 贤賢 败敗 账賬 货貨 质質 贩販 贪貪 贫貧 贬貶 购購 贮貯 贯貫 贰貳 贱賤 贲賁 贳貰
贴貼 贵貴 贶貺 贷貸 贸貿 费費 贺賀 贻貽 贼賊 贽贄 贾賈 贿賄 赀貲 赁賃 赂賂 赃贓 资資 赅賅 赆贐 赇賕 赈賑 赉賚 赊賒 赋賦 赌賭 赍賫 赎贖 赏賞 赐賜 赑贔
赒賙 赓賡 赔賠 赕賧 赖賴 赗賵 赘贅 赙賻 赚賺 赛賽 赜賾 赝贋 赞贊 赟贇 赠贈 赡贍 赢贏 赣贛 赪赬 赵趙 赶趕 趋趨 趱趲 趸躉 跃躍 跄蹌 跞躒 践踐 跶躂 跷蹺
跸蹕 跹躚 跻躋 踊踴 踌躊 踪蹤 踬躓 踯躑 蹑躡 蹒蹣 蹰躕 蹿躥 躏躪 躜躦 躯軀 车車 轧軋 轨軌 轩軒 轪軑 轫軔 转轉 轭軛 轮輪 软軟 轰轟 轱軲 轲軻 轳轤 轴軸
轵軹 轶軼 轷軤 轸軫 轹轢 轺軺 轻輕 轼軾 载載 轾輊 轿轎 辀輈 辁輇 辂輅 较較 辄輒 辅輔 辆輛 辇輦 辈輩 辉輝 辊輥 辋輞 辌輬 辍輟 辎輜 辏輳 辐輻 辑輯 辒轀
输輸 辔轡 辕轅 辖轄 辗輾 辘轆 辙轍 辚轔 辞辭 辩辯 辫辮 边邊 辽遼 达達 迁遷 过過 迈邁 运運 还還 这這 进進 远遠 违違 连連 迟遲 迩邇 迳逕 迹跡 适適 选選
逊遜 递遞 逦邐 逻邏 遗遺 遥遙 邓鄧 邝鄺 邬鄔 邮郵 邹鄒 邺鄴 邻鄰 郏郟 郐鄶 郑鄭 郓鄆 郦酈 郧鄖 郸鄲 酂酇 酝醖 酦醱 酱醬 酽釅 酾釃 酿釀 采採 释釋 鉴鑒
銮鑾 錾鏨 钅釒 钆釓 钇釔 针針 钉釘 钊釗 钋釙 钌釕 钍釷 钎釺 钏釧 钐釤 钑鈒 钒釩 钓釣 钔鍆 钕釹 钖鍚 钗釵 钘鈃 钙鈣 钚鈈 钛鈦 钜鉅 钝鈍 钞鈔 钟鐘 钠鈉
钡鋇 钢鋼 钣鈑 钤鈐 钥鑰 钦欽 钧鈞 钨鎢 钩鈎 钪鈧 钫鈁 钬鈥 钭鈄 钮鈕 钯鈀 钰鈺 钱錢 钲鉦 钳鉗 钴鈷 钵鉢 钶鈳 钷鉕 钸鈽 钹鈸 钺鉞 钻鑽 钼鉬 钽鉭 钾鉀
钿鈿 铀鈾 铁鐵 铂鉑 铃鈴 铄鑠 铅鉛 铆鉚 铇鉋 铈鈰 铉鉉 铊鉈 铋鉍 铌鈮 铍鈹 铎鐸 铏鉶 铐銬 铑銠 铒鉺 铓鋩 铔錏 铕銪 铖鋮 铗鋏 铘鋣 铙鐃 铚銍 铛鐺 铜銅
铝鋁 铞銱 铟銦 铠鎧 铡鍘 铢銖 铣銑 铤鋌 铥銩 铦銛 铧鏵 铨銓 铩鎩 铪鉿 铫銚 铬鉻 铭銘 铮錚 铯銫 铰鉸 铱銥 铲鏟 铳銃 铴鐋 铵銨 银銀 铷銣 铸鑄 铹鐒 铺鋪
铻鋙 铼錸 铽鋱 链鏈 铿鏗 销銷 锁鎖 锂鋰 锃鋥 锄鋤 锅鍋 锆鋯 锇鋨 锈鏽 锉銼 锊鋝 锋鋒 锌鋅 锍鋶 锎鐦 锏鐧 锐銳 锑銻 锒鋃 锓鋟 锔鋦 锕錒 锖錆 锗鍺 锘鍩
错錯 锚錨 锛錛 锜錡 锝鍀 锞錁 锟錕 锠錩 锡錫 锢錮 锣鑼 锤錘 锥錐 锦錦 锧鑕 锨鍁 锩錈 锪鍃 锫錇 锬錟 锭錠 键鍵 锯鋸 锰錳 锱錙 锲鍥 锳鍈 锴鍇 锵鏘 锶鍶
锷鍔 锸鍤 锹鍬 锺鍾 锻鍛 锼鎪 锽鍠 锾鍰 锿鎄 镀鍍 镁鎂 镂鏤 镃鎡 镄鐨 镅鎇 镆鏌 镇鎮 镈鎛 镉鎘 镊鑷 镋鎲 镌鐫 镍鎳 镎鎿 镏鎦 镐鎬 镑鎊 镒鎰 镓鎵 镔鑌
镕鎔 镖鏢 镗鏜 镘鏝 镙鏍 镚鏰 镛鏞 镜鏡 镝鏑 镞鏃 镟鏇 镠鏐 镡鐔 镢鐝 镣鐐 镤鏷 镥鑥 镦鐓 镧鑭 镨鐠 镩鑹 镪鏹 镫鐙 镬鑊 镭鐳 镮鐶 镯鐲 镰鐮 镱鐿 镲鑔
镳鑣 镴鑞 镵鑱 镶鑲 长長 门門 闩閂 闪閃 闫閆 闬閈 闭閉 问問 闯闖 闰閏 闱闈 闲閒 闳閎 间間 闵閔 闶閌 闷悶 闸閘 闹鬧 闺閨 闻聞 闼闥 闽閩 闾閭 闿闓 阀閥
阁閣 阂閡 阃閫 阄鬮 阅閱 阆閬 阇闍 阈閾 阉閹 阊閶 阋鬩 阌閿 阍閽 阎閻 阏閼 阐闡 阑闌 阒闃 阓闠 阔闊 阕闋 阖闔 阗闐 阘闒 阙闕 阚闞 阛闤 队隊 阳陽 阴陰
阵陣 阶階 际際 陆陸 陇隴 陈陳 陉陘 陕陝 陧隉 陨隕 险險 随隨 隐隱 隶隸 隽雋 难難 雏雛 雠讎 雳靂 雾霧 霁霽 霡霢 霭靄 靓靚 静靜 靥靨 鞑韃 鞒鞽 鞯韉 韦韋
韧韌 韨韍 韩韓 韪韙 韫韞 韬韜 韵韻 页頁 顶頂 顷頃 顸頇 项項 顺順 须須 顼頊 顽頑 顾顧 顿頓 颀頎 颁頒 颂頌 颃頏 预預 颅顱 领領 颇頗 颈頸 颉頡 颊頰 颋頲
颌頜 颍潁 颎熲 颏頦 颐頤 频頻 颒頮 颓頹 颔頷 颕頴 颖穎 颗顆 题題 颙顒 颚顎 颛顓 颜顏 额額 颞顳 颟顢 颠顛 颡顙 颢顥 颤顫 颥顬 颦顰 颧顴 风風 飏颺 飐颭
飑颮 飒颯 飓颶 飔颸 飕颼 飖颻 飗飀 飘飄 飙飆 飚飈 飞飛 飨饗 餍饜 饣飠 饤飣 饥飢 饦飥 饧餳 饨飩 饩餼 饪飪 饫飫 饬飭 饭飯 饮飲 饯餞 饰飾 饱飽 饲飼 饳飿
饴飴 饵餌 饶饒 饷餉 饸餄 饹餎 饺餃 饻餏 饼餅 饽餑 饾餖 饿餓 馀餘 馁餒 馂餕 馃餜 馄餛 馅餡 馆館 馇餷 馈饋 馉餶 馊餿 馋饞 馌饁 馍饃 馎餺 馏餾 馐饈 馑饉
馒饅 馓饊 馔饌 馕饢 马馬 驭馭 驮馱 驯馴 驰馳 驱驅 驲馹 驳駁 驴驢 驵駔 驶駛 驷駟 驸駙 驹駒 驺騶 驻駐 驼駝 驽駑 驾駕 驿驛 骀駘 骁驍 骂罵 骃駰 骄驕 骅驊
骆駱 骇駭 骈駢 骉驫 骊驪 骋騁 验驗 骍騂 骎駸 骏駿 骐騏 骑騎 骒騍 骓騅 骔騌 骕驌 骖驂 骗騙 骘騭 骙騤 骚騷 骛騖 骜驁 骝騮 骞騫 骟騸 骠驃 骡騾 骢驄 骣驏
骤驟 骥驥 骦驦 骧驤 髅髏 髋髖 髌髕 鬓鬢 鬶鬹 魇魘 魉魎 鱼魚 鱽魛 鱾魢 鱿魷 鲀魨 鲁魯 鲂魴 鲃䰾 鲄魺 鲅鮁 鲆鮃 鲇鮎 鲈鱸 鲉鮋 鲊鮓 鲋鮒 鲌鮊 鲍鮑 鲎鱟
鲏鮍 鲐鮐 鲑鮭 鲒鮚 鲓鮳 鲔鮪 鲕鮞 鲖鮦 鲗鰂 鲘鮜 鲙鱠 鲚鱭 鲛鮫 鲜鮮 鲝鮺 鲞鮝 鲟鱘 鲠鯁 鲡鱺 鲢鰱 鲣鰹 鲤鯉 鲥鰣 鲦鰷 鲧鯀 鲨鯊 鲩鯇 鲪鮶 鲫鯽 鲬鯒
鲭鯖 鲮鯪 鲯鯕 鲰鯫 鲱鯡 鲲鯤 鲳鯧 鲴鯝 鲵鯢 鲶鯰 鲷鯛 鲸鯨 鲹鰺 鲺鯴 鲻鯔 鲼鱝 鲽鰈 鲾鰏 鲿鱨 鳀鯷 鳁鰮 鳂鰃 鳃鰓 鳄鰐 鳅鰍 鳆鰒 鳇鰉 鳈鰁 鳉鱂 鳊鯿
鳋鰠 鳌鰲 鳍鰭 鳎鰨 鳏鰥 鳐鰩 鳑鰟 鳒鰜 鳓鰳 鳔鰾 鳕鱈 鳖鱉 鳗鰻 鳘鰵 鳙鱅 鳚䲁 鳛鰼 鳜鱖 鳝鱔 鳞鱗 鳟鱒 鳠鱯 鳡鱤 鳢鱧 鳣鱣 鳤䲘 鸟鳥 鸠鳩 鸡雞 鸢鳶
鸣鳴 鸤鳲 鸥鷗 鸦鴉 鸧鶬 鸨鴇 鸩鴆 鸪鴣 鸫鶇 鸬鸕 鸭鴨 鸮鴞 鸯鴦 鸰鴒 鸱鴟 鸲鴝 鸳鴛 鸴鷽 鸵鴕 鸶鷥 鸷鷙 鸸鴯 鸹鴰 鸺鵂 鸻鴴 鸼鵃 鸽鴿 鸾鸞 鸿鴻 鹀鵐
鹁鵓 鹂鸝 鹃鵑 鹄鵠 鹅鵝 鹆鵒 鹇鷳 鹈鵜 鹉鵡 鹊鵲 鹋鶓 鹌鵪 鹍鵾 鹎鵯 鹏鵬 鹐鵮 鹑鶉 鹒鶊 鹓鵷 鹔鷫 鹕鶘 鹖鶡 鹗鶚 鹘鶻 鹙鶖 鹚鷀 鹛鶥 鹜鶩 鹝鷊 鹞鷂
鹟鶲 鹠鶹 鹡鶺 鹢鷁 鹣鶼 鹤鶴 鹥鷖 鹦鸚 鹧鷓 鹨鷚 鹩鷯 鹪鷦 鹫鷲 鹬鷸 鹭鷺 鹮䴉 鹯鸇 鹰鷹 鹱鸌 鹲鸏 鹳鸛 鹴鸘 鹾鹺 麦麥 麸麩 麹麴 黄黃 黉黌 黡黶 黩黷
黪黲 黾黽 鼋黿 鼍鼉 鼗鞀 鼹鼴 齐齊 齑齏 齿齒 龀齔 龁齕 龂齗 龃齟 龄齡 龅齙 龆齠 龇齜 龈齦 龉齬 龊齪 龋齲 龌齷 龙龍 龚龔 龛龕 龟龜 鿎䃮 鿏䥑 鿔鎶 鿭鉨
'''.split()
TRAD_OF = {p[0]: p[1] for p in HANS_HANT}


def _holds(codec, ch):
    try:
        ch.encode(codec)
        return True
    except UnicodeEncodeError:
        return False


ZH_SIMPLIFIED = {c for c in TRAD_OF if not _holds('big5', c)}
JA_SIMPLIFIED = {c for c in TRAD_OF if not _holds('cp932', c)}
ZH_RARE = {c for c in TRAD_OF if c not in ZH_SIMPLIFIED and c not in ZH_TRADITIONAL_TOO}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--lang', required=True, help='the language tag, as AppLanguage.tag gives it (es, pt-BR, ja)')
    ap.add_argument('out', help='the translations: {id: translation}')
    ap.add_argument('batch', help='the batch JSON the translations are for')
    ap.add_argument('--max-warnings', type=int, default=400, help='warnings printed at most (all are counted)')
    a = ap.parse_args(argv)
    try:
        out = json.load(open(a.out, encoding='utf-8'))
    except Exception as exc:  # noqa: BLE001
        print(f'ERROR {a.out}: not valid JSON: {exc}')
        return 1
    if not isinstance(out, dict):
        print(f'ERROR {a.out}: needs a JSON object {{id: translation}}')
        return 1
    batch = json.load(open(a.batch, encoding='utf-8'))
    items = batch['items'] if isinstance(batch, dict) else batch
    rep = Report()
    check(items, out, a.lang, rep)
    name = batch.get('batch', os.path.basename(a.batch)) if isinstance(batch, dict) else os.path.basename(a.batch)
    if rep.errors:
        print(f'ERRORS ({len(rep.errors)})')
        for iid, text in rep.errors:
            print(f'  [{short(str(iid), 70)}] {text}')
    if rep.warnings:
        print(f'\nWARNINGS ({len(rep.warnings)})')
        for iid, text in rep.warnings[:a.max_warnings]:
            print(f'  [{short(str(iid), 70)}] {text}')
        if len(rep.warnings) > a.max_warnings:
            print(f'  … {len(rep.warnings) - a.max_warnings} more')
    print(f'\n{name}: {len(items)} items, {len(out)} translations, {len(rep.errors)} errors, {len(rep.warnings)} warnings')
    return 1 if rep.errors else 0


if __name__ == '__main__':
    sys.exit(main())
