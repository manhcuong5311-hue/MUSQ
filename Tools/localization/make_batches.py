#!/usr/bin/env python3
"""Missing UI keys -> translation batches with code context.

  make_batches.py KEYS.json OUTDIR [--max-words 2300] [--max-keys 300]
                  [--lang vi] [--catalog FILE] [--format plain|rich]
                  [--prefix batch_] [--source app]

KEYS.json is `ui.py keys` output from a fresh lab build. A key is missing
when the catalog (Localizable.xcstrings by default) has no `--lang` (vi by
default) for it. Each batch holds whole files' keys where it can (one file's
keys stay together unless the file alone is bigger than a batch), so a
translator sees a screen's strings side by side.

Two item formats:

- plain (the default for vi; output exactly as before): key, en, comment,
  locations, context (the first use, 5 lines before and 2 after), in
  `batch_NN.json` files holding a bare list.
- rich (the default for any other language): every key, blank ones too
  ("skip none"), with its English in the catalog's own shape (a string, plural
  forms, or a format with substitutions), the output shape the translation
  must have, a kind (button, eyebrow, label, sentence, voiceover...), a length
  limit for short kinds (`max`: an error above it in check_lang.py; `target`:
  a warning above it), and the code around every use (up to 4 uses, 2 lines
  before and 1 after). Keys go in folder order, each file's (a screen's)
  together. Files are
  `<prefix>NN.json` holding {"batch", "lang", "source", "count", "output",
  "items"}; ids are the keys.
"""
import json, os, re, sys, glob, argparse, collections, math

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
APP = os.path.join(ROOT, 'GymWorkout')
CATALOG = os.path.join(APP, 'Localization', 'Localizable.xcstrings')
# Rich mode reads the code of every target that has strings.
SOURCE_DIRS = [APP, os.path.join(ROOT, 'Shared'), os.path.join(ROOT, 'MUSQWidgets')]


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('keys'); ap.add_argument('outdir')
    ap.add_argument('--max-words', type=int, default=2300)
    ap.add_argument('--max-keys', type=int, default=300)
    ap.add_argument('--order', help='comma list of basenames giving the file order')
    ap.add_argument('--lang', default='vi', help='the language whose missing keys are batched (default vi)')
    ap.add_argument('--catalog', help='the String Catalog to read (default the app\'s Localizable.xcstrings)')
    ap.add_argument('--format', choices=['plain', 'rich'],
                    help='item format: plain (default for vi) or rich (default for other languages)')
    ap.add_argument('--prefix', help='batch file name prefix (default batch_ plain, ui- rich)')
    ap.add_argument('--source', default='app', help='rich: the source the items carry (app, widgets)')
    a = ap.parse_args(argv)
    fmt = a.format or ('plain' if a.lang == 'vi' else 'rich')
    if fmt == 'rich':
        return rich_main(a)

    keys = json.load(open(a.keys, encoding='utf-8'))
    cat = json.load(open(a.catalog or CATALOG, encoding='utf-8'))['strings']
    paths = {}
    for p in glob.glob(os.path.join(APP, '**', '*.swift'), recursive=True):
        paths.setdefault(os.path.basename(p), p)
    src_cache = {}

    def lines_of(base):
        if base not in src_cache:
            p = paths.get(base)
            src_cache[base] = open(p, encoding='utf-8').read().split('\n') if p else []
        return src_cache[base]

    def context(loc, before=5, after=2):
        base, line = loc.rsplit(':', 1); line = int(line)
        L = lines_of(base)
        lo, hi = max(0, line - 1 - before), min(len(L), line + after)
        out = []
        for i in range(lo, hi):
            mark = '>>' if i == line - 1 else '  '
            out.append(f'{mark}{i + 1:5d} {L[i].rstrip()[:180]}')
        return f'{os.path.relpath(paths.get(base, base), ROOT)}:{line}\n' + '\n'.join(out)

    missing = []
    for k, info in keys.items():
        if not k.strip():
            continue
        if a.lang in cat.get(k, {}).get('localizations', {}):
            continue
        en = info['value'] if info.get('value') is not None else k
        locs = info['locations']
        missing.append({
            'key': k,
            'en': en,
            'comment': info.get('comment', ''),
            'locations': locs,
            'context': context(locs[0]),
        })

    def words(e): return len(re.findall(r"[A-Za-z']+", e['en'])) + 1

    byfile = collections.OrderedDict()
    order = a.order.split(',') if a.order else []
    missing.sort(key=lambda e: (order.index(e['locations'][0].split(':')[0]) if e['locations'][0].split(':')[0] in order else 999,
                                e['locations'][0].split(':')[0], int(e['locations'][0].split(':')[1])))
    for e in missing:
        byfile.setdefault(e['locations'][0].split(':')[0], []).append(e)

    batches, cur, cw = [], [], 0
    for f, es in byfile.items():
        fw = sum(words(e) for e in es)
        if cur and (cw + fw > a.max_words or len(cur) + len(es) > a.max_keys):
            batches.append(cur); cur, cw = [], 0
        for e in es:
            if cur and (cw + words(e) > a.max_words * 1.15 or len(cur) >= a.max_keys):
                batches.append(cur); cur, cw = [], 0
            cur.append(e); cw += words(e)
    if cur: batches.append(cur)

    prefix = a.prefix or 'batch_'
    os.makedirs(a.outdir, exist_ok=True)
    for i, b in enumerate(batches, 1):
        json.dump(b, open(os.path.join(a.outdir, f'{prefix}{i:02d}.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        files = collections.Counter(e['locations'][0].split(':')[0] for e in b)
        print(f'{prefix}{i:02d}: {len(b):4d} keys, {sum(words(e) for e in b):5d} words, files: ' + ', '.join(f'{k}({v})' for k, v in files.items()))
    print(f'{len(missing)} missing keys in {len(batches)} batches')


# ---------------------------------------------------------------- rich mode

OUTPUT_HELP = ('A JSON object {id: translation}, one entry per item. `output` says the shape: '
               '"string": a string; "plural": {"one": ..., "other": ...} ("many" accepted where the '
               'language has it); "substitutions": {"format": "... %#@name@ ...", "substitutions": '
               '{"name": {"one": ..., "other": ...}}}, every form keeping its %arg; "fixed": exactly the '
               'item\'s `fixed` value.')


class Source:
    """The Swift files of every target, by base name (ui.py keys gives base names)."""

    def __init__(self, dirs=SOURCE_DIRS):
        self.paths = {}
        for d in dirs:
            for p in sorted(glob.glob(os.path.join(d, '**', '*.swift'), recursive=True)):
                self.paths.setdefault(os.path.basename(p), p)
        self.cache = {}

    def lines(self, base):
        if base not in self.cache:
            p = self.paths.get(base)
            self.cache[base] = open(p, encoding='utf-8').read().split('\n') if p else []
        return self.cache[base]

    def rel(self, base):
        p = self.paths.get(base)
        return os.path.relpath(p, ROOT) if p else base

    def folder(self, base):
        """The feature folder a file sits in: Features/Today, Components, Services..."""
        rel = self.rel(base)
        parts = rel.split(os.sep)
        if len(parts) >= 4 and parts[1] == 'Features':
            return '/'.join(parts[1:3])
        return '/'.join(parts[:-1]) or rel

    def use(self, loc, before=2, after=1):
        base, line = loc.rsplit(':', 1); line = int(line)
        L = self.lines(base)
        lo, hi = max(0, line - 1 - before), min(len(L), line + after)
        out = []
        for i in range(lo, hi):
            mark = '>>' if i == line - 1 else '  '
            out.append(f'{mark}{i + 1:5d} {L[i].rstrip()[:200]}')
        return f'{self.rel(base)}:{line}\n' + '\n'.join(out)

    def line(self, loc):
        base, line = loc.rsplit(':', 1); line = int(line)
        L = self.lines(base)
        return L[line - 1] if 0 < line <= len(L) else ''


def english(key, info, entry):
    """The English as the catalog has it: (value, shape)."""
    loc = (entry or {}).get('localizations', {}).get('en')
    if loc:
        if 'variations' in loc and 'plural' in loc['variations']:
            return {f: x['stringUnit']['value'] for f, x in loc['variations']['plural'].items()}, 'plural'
        if 'substitutions' in loc:
            subs = {}
            for name, s in loc['substitutions'].items():
                forms = {f: x['stringUnit']['value'] for f, x in s['variations']['plural'].items()}
                subs[name] = {'argNum': s.get('argNum'), 'formatSpecifier': s.get('formatSpecifier'), **forms}
            return {'format': loc['stringUnit']['value'], 'substitutions': subs}, 'substitutions'
        if 'stringUnit' in loc:
            return loc['stringUnit']['value'], 'string'
    v = (info or {}).get('value')
    return (v if v is not None else key), 'string'


def texts(en):
    """Every English text an item has (each plural form, the format and its forms)."""
    if isinstance(en, str): return [en]
    if 'format' in en:
        out = [en['format']]
        for s in en['substitutions'].values():
            out += [v for f, v in s.items() if f not in ('argNum', 'formatSpecifier')]
        return out
    return list(en.values())


def main_text(en):
    """The text a length limit is measured on: the string, or the "other" form."""
    if isinstance(en, str): return en
    if 'format' in en:
        t = en['format']
        for name, s in en['substitutions'].items():
            t = t.replace(f'%#@{name}@', s.get('other', ''))
        return t
    return en.get('other') or next(iter(en.values()), '')


SPEC = re.compile(r'%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:lld|llu|ld|lu|d|u|f|lf|@|s|e|g)|%#@\w+@|%arg')


def visible_len(text):
    """Length as shown, near enough: markdown stars out, a specifier as 3 characters."""
    return len(SPEC.sub('000', text.replace('**', '')))


BUTTON = re.compile(r'\bButton\s*[({]|Button\("|\b\w*(?:Button|Link)\s*\(|\bLabel\s*\(|\bMenu\s*\(|ShareLink|'
                    r'\.confirmationDialog|\.alert\(|role:\s*\.(?:cancel|destructive)|\bbutton\b', re.I)
SEGMENT = re.compile(r'MonoSegmentedControl|SegmentedControl|Picker\s*\(|\bsegment|FilterChip|\bChip\s*\(|\bchip\b', re.I)
EYEBROW = re.compile(r'SectionEyebrow|MetaLine|eyebrow|Kicker|kicker', re.I)
TITLE = re.compile(r'navigationTitle|\btitle\s*:|\.title\b|Title\s*\(', re.I)
VOICEOVER = re.compile(r'accessibility(?:Label|Hint|Value|Identifier|InputLabels)|VoiceOver', re.I)
NOTIFY = re.compile(r'UNMutableNotificationContent|\bcontent\.(?:title|body|subtitle)\b|notification', re.I)
UNITS = {'kg', 'lb', 'lbs', 'cm', 'ft', 'in', 'kcal', 'cal', 'min', 'mins', 'h', 'hr', 's', 'sec', 'ml', 'l', 'oz',
         'g', 'km', 'mi', 'bpm', '%'}


def kind_of(key, en, comment, uses, src):
    """What sort of text an item is, from its comment, its English and its code."""
    text = main_text(en)
    lines = [src.line(u) for u in uses]
    near = [src.use(u, 2, 1) for u in uses[:4]]
    cm = comment or ''
    letters = re.sub(r'[^A-Za-z]', '', SPEC.sub('', text))
    if key.startswith('tab.'):
        return 'tab'
    if lines and all(VOICEOVER.search(l) for l in lines) or re.search(r'\bVoiceOver\b', cm) and not re.search(r'shown|on screen', cm, re.I):
        return 'voiceover'
    if NOTIFY.search(cm) or any(NOTIFY.search(l) for l in lines):
        if not any(BUTTON.search(l) for l in lines):
            return 'notification'
    if len(letters) >= 2 and letters.isupper() and len(text) <= 48:
        return 'eyebrow'
    if any(EYEBROW.search(l) for l in lines) and len(text) <= 48:
        return 'eyebrow'
    if any(BUTTON.search(l) for l in lines) or re.search(r'\bbutton\b', cm, re.I):
        if len(text) <= 48 and not re.search(r'[.!?]$', text.strip()) or len(text) <= 30:
            return 'button'
    if any(SEGMENT.search(l) for l in lines) or re.search(r'\bsegment|\bchip\b|\bpicker\b', cm, re.I):
        if len(text) <= 40:
            return 'segment'
    words = re.findall(r"[A-Za-z']+", SPEC.sub('', text))
    if text.strip().lower() in UNITS or re.fullmatch(r'\s*%\S+\s*[A-Za-z%/]{1,5}\.?\s*', text):
        return 'unit'
    if any(TITLE.search(l) for l in lines) or re.search(r'\btitle\b|\bheading\b|\bheader\b', cm, re.I):
        if len(text) <= 60 and not re.search(r'[.!?]$', text.strip()):
            return 'title'
    if any(re.search(r'\bbadge\b|\btag\b|Badge\(|Tag\(', l) for l in lines) or re.search(r'\bbadge\b|\btag\b', cm, re.I):
        if len(text) <= 30:
            return 'badge'
    if len(words) <= 3 and not re.search(r'[.!?:]$', text.strip()):
        return 'label'
    if re.search(r'[.!?]["”)]?$', text.strip()) or len(words) >= 8:
        return 'sentence'
    return 'text'


SHORT_KINDS = {'tab', 'eyebrow', 'button', 'segment', 'unit', 'title', 'badge', 'label'}
LIMIT_IN_COMMENT = re.compile(r'(?:≤|<=|at most|max(?:imum)?(?: of)?|no more than|up to)\s*(\d+)\s*(?:characters|chars|letters)', re.I)


def limits(kind, en, comment):
    """(max, target): an error above max, a warning above target; None when prose."""
    n = visible_len(main_text(en))
    m = LIMIT_IN_COMMENT.search(comment or '')
    if m:
        cap = int(m.group(1))
        return cap, min(cap, math.ceil(n * 1.15) + 1)
    if kind not in SHORT_KINDS:
        return None, None
    if re.search(r'very short|as short as', comment or '', re.I):
        return math.ceil(n * 1.25) + 2, n + 1
    if kind == 'eyebrow':
        mx, tg = math.ceil(n * 1.35) + 4, math.ceil(n * 1.2) + 2
    elif kind == 'title':
        mx, tg = math.ceil(n * 1.4) + 8, math.ceil(n * 1.25) + 3
    else:
        mx, tg = math.ceil(n * 1.4) + 4, math.ceil(n * 1.2) + 2
    if re.search(r'keep it short|\bshort\b|narrow|half the screen', comment or '', re.I):
        mx, tg = math.ceil(n * 1.3) + 3, math.ceil(n * 1.15) + 1
    return mx, tg


def rich_items(keys, cat, lang, source='app', src=None, everything=False):
    """One rich item per key with no `lang` yet (every key when `everything`),
    blank keys included."""
    src = src or Source()
    items = []
    for k, info in keys.items():
        entry = cat.get(k, {})
        if not everything and lang in entry.get('localizations', {}):
            continue
        en, shape = english(k, info, entry)
        uses = list(info.get('locations') or [])
        comment = entry.get('comment') or info.get('comment') or ''
        kind = kind_of(k, en, comment, uses, src)
        mx, tg = limits(kind, en, comment)
        item = {'id': k, 'source': source, 'key': k, 'en': en, 'en_shape': shape, 'output': shape,
                'comment': comment, 'kind': kind}
        if mx is not None: item['max'] = mx
        if tg is not None: item['target'] = tg
        item['uses'] = len(uses)
        item['locations'] = uses[:12]
        item['context'] = [src.use(u) for u in uses[:4]]
        if not k.strip():
            item['note'] = 'A blank key: the output is the same blank text.'
        item['_folder'] = src.folder(uses[0].split(':')[0]) if uses else ''
        item['_file'] = uses[0].split(':')[0] if uses else ''
        item['_line'] = int(uses[0].rsplit(':', 1)[1]) if uses else 0
        items.append(item)
    items.sort(key=lambda e: (e['_folder'], e['_file'], e['_line'], e['key']))
    return items


def item_words(e):
    return sum(len(re.findall(r"[A-Za-z']+", t)) for t in texts(e['en'])) + 1


def pack(items, max_keys, max_words):
    """Batches in folder order, each file (a screen) whole: a file that doesn't
    fit starts the next batch; a file bigger than a batch is cut in pieces."""
    files = collections.OrderedDict()
    for e in items:
        files.setdefault((e['_folder'], e['_file']), []).append(e)
    batches, cur, cw = [], [], 0

    def flush():
        nonlocal cur, cw
        if cur: batches.append(cur)
        cur, cw = [], 0

    for es in files.values():
        w = sum(item_words(e) for e in es)
        if cur and (len(cur) + len(es) > max_keys or cw + w > max_words):
            flush()
        for e in es:
            if cur and (len(cur) >= max_keys or cw + item_words(e) > max_words * 1.15):
                flush()
            cur.append(e); cw += item_words(e)
    flush()
    return batches


def write_rich(batches, outdir, prefix, lang, source):
    os.makedirs(outdir, exist_ok=True)
    names = []
    for i, b in enumerate(batches, 1):
        name = f'{prefix}{i:02d}'
        clean = [{k: v for k, v in e.items() if not k.startswith('_')} for e in b]
        doc = {'batch': name, 'lang': lang, 'source': source, 'count': len(clean), 'output': OUTPUT_HELP,
               'items': clean}
        json.dump(doc, open(os.path.join(outdir, name + '.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        folders = collections.Counter(e['_folder'] for e in b)
        kinds = collections.Counter(e['kind'] for e in b)
        print(f'{name}: {len(b):4d} keys, {sum(item_words(e) for e in b):5d} words, '
              f'folders: ' + ', '.join(f'{k}({v})' for k, v in folders.items()) +
              ' | kinds: ' + ', '.join(f'{k} {v}' for k, v in kinds.most_common()))
        names.append((name, len(b)))
    return names


def rich_main(a):
    keys = json.load(open(a.keys, encoding='utf-8'))
    cat = json.load(open(a.catalog or CATALOG, encoding='utf-8'))['strings']
    items = rich_items(keys, cat, a.lang, a.source)
    batches = pack(items, a.max_keys, a.max_words)
    write_rich(batches, a.outdir, a.prefix or 'ui-', a.lang, a.source)
    print(f'{len(items)} keys in {len(batches)} batches')


if __name__ == '__main__':
    main()
