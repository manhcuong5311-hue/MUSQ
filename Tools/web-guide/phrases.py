"""Where a Japanese or Chinese heading may take a new line.

Neither language puts spaces between its words, and Safari breaks a line at any character, so a heading on a phone was
cut in the middle of a word (支え|る). mark(html, lang) puts <wbr> between the phrases of every h1, h2 and h3; the style
sheet keeps the rest of the heading together (word-break: keep-all).
"""
import re

# Words the rules below would cut. One that starts in hiragana also starts a new phrase.
KEEP_JA = ['腕立て伏せ', '太もも前', 'もも裏', 'お尻', 'お腹', '引き締め', '立ち上が', '持ち上げ', 'やり方', '見え方', '持ち方', '回し方',
           'かけ方', '歩き方', 'よくある質問', 'よくある間違い', 'ひと目で', 'おすすめ', 'あとに', 'しかた', 'ほかにも', 'もっと', 'すべての',
           'ありません', 'すね', '押し出し', 'ぶら下がり', '重ね方', '置き方', '運び方', '目の前', '筋肉のため']
AFTER_JA, AFTER_ZH = r'[：、。・！？）」]', r'[：，、。！？）」]|[與和的]'
LONG = 10


def cuts(t, lang):
    """The places in a line of plain text where a new phrase starts."""
    out = {m.end() for m in re.finditer(AFTER_JA if lang == 'ja' else AFTER_ZH, t)}
    if lang == 'ja':
        # A phrase ends in hiragana (a particle, an ending); the next one starts in anything else.
        out |= {m.start() for m in re.finditer(r'(?<=[ぁ-ん])(?=[一-龠々ァ-ヴーA-Za-z0-9「])|(?=（)', t)}
        for w in KEEP_JA:
            for m in re.finditer(re.escape(w), t):
                out -= set(range(m.start() + 1, m.end()))
                if re.match('[ぁ-ん]', w) and re.search('[ぁ-ん]$', t[:m.start()]):
                    out.add(m.start())
        # A long compound may also be parted where the script changes.
        ends = sorted(out | {0, len(t)})
        for a, b in zip(ends, ends[1:]):
            if b - a > LONG:
                out |= {a + m.start() for m in re.finditer(r'(?<=[一-龠])(?=[ァ-ヴ])|(?<=[ァ-ヴー])(?=[一-龠])', t[a:b]) if 1 < m.start() < b - a - 1}
    return {i for i in out if 1 < i < len(t) and t[i] not in '：，、。・！？）」 ' and t[i - 1] != ' '}


def mark(html, lang):
    def heading(m):
        def text(t):
            p = cuts(t, lang)
            return ''.join(('<wbr>' if i in p else '') + c for i, c in enumerate(t))
        return m[1] + ''.join(x if x.startswith('<') else text(x) for x in re.split(r'(<[^>]+>)', m[3])) + m[4]
    return re.sub(r'(<h([123])\b[^>]*>)(.*?)(</h\2>)', heading, html, flags=re.S)
