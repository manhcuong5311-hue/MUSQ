#!/usr/bin/env python3
"""Cue pills in one language, against the English layout (2026-12-15).

The 3D trainer's cue pills sit at hand-placed points (Models/SampleData.swift)
that every language shares, and the layout was checked by eye in English and
Vietnamese only. In any other language the app fits each pill to about its
English width (`PillFitter` in DesignSystem/Components.swift): one line; one
smaller line, down to 10.5 pt; two lines; else too long. This tool applies the
same rule through CoreText (measure_text.swift, a copy of the rule) and says
what a language's words do to the layout. Python standard library only.

  pills.py check [--lang es] [--table FILE] [--pills fitted|today] [--bold]
                 [--list 25] [--json OUT] [--widths OUT]
  pills.py budget --out FILE [--lang es] [--table FILE]

check places every pill of every lift on three phones (iPhone 17 Pro 382x655,
mini 355x~600, SE 355x~520; 74 pt shorter under a stance picker) and compares
it with English on the same phone. Errors, exit 1: a label too long even for
two lines; pills closer than 4 pt, a pill under the round buttons or one too
big for the 8 pt margins, where English is clean; a mistake-banner title that
truncates, or an x-ray caption over two lines, where English doesn't.
Warnings: a pill on the muscle legend, a line broken inside a word. Info: how
many pills shrink or wrap, how far pills grow toward the lifter.

--pills fitted (the default) applies the rule to any language, so `--lang vi`
is a dry run: the app never fits English or Vietnamese. --pills today draws
the language as those two are drawn, one line at its own width.

budget writes each English label's room: points, and about how many Latin
characters or CJK glyphs fit, on one line at 12 pt and with shrinking.
--table tries translations not yet merged (a batch) over the lproj table.

Rectangles only: faces, fists, dots and leaders need the lab's
check_layout.py (`--widths` writes its widths.json for one language) and
screenshots. See PILLS.md.
"""
import argparse, collections, hashlib, json, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
APP = os.path.join(ROOT, 'GymWorkout')
SAMPLE = os.path.join(APP, 'Models', 'SampleData.swift')
XRAY = os.path.join(APP, 'Models', 'XRayDemos.swift')
CATALOG = os.path.join(APP, 'Localization', 'Localizable.xcstrings')
MEASURE = os.path.join(HERE, 'measure_text.swift')
COMPONENTS = os.path.join(APP, 'DesignSystem', 'Components.swift')

# The pill (CalloutPill and TrackedCallout in Components.swift; PillFitter's
# 96 pt least cap).
FONT, PAD_H, PAD_V, MIN_PILL = 12.0, 12.0, 7.0, 96.0
MARGIN, GAP = 8.0, 4.0
# The two round buttons at the viewport's top right (Exercise3DView): 32 pt
# squares 12 pt in from the corner, 8 pt apart, plus the gap.
BUTTONS_X, BUTTONS_Y = 12 + 32 + GAP, 12 + 32 + 8 + 32 + GAP
# (key, name, viewport width, height, screen width). The mini and SE heights
# are estimates; a stance picker with its note takes 74 pt off the height.
PHONES = [('pro', 'iPhone 17 Pro', 382.0, 655.0, 402.0),
          ('mini', 'iPhone mini', 355.0, 600.0, 375.0),
          ('se', 'iPhone SE', 355.0, 520.0, 375.0)]
STANCE_PICKER = 74.0
# Mistake banner: mono 9.5 semibold, 0.11 em tracking, may shrink to 0.8;
# its words get the screen less 115 pt (insets, padding, dot).
BANNER = dict(size=9.5, weight='semibold', tracking=0.11 * 9.5, scale=0.8, inset=115.0)
# X-ray caption: 13 pt semibold, centered, the screen less 76 pt; two lines at most.
CAPTION = dict(size=13.0, weight='semibold', inset=76.0, lines=2)
# Muscle legend, bottom left, 8 pt in: mono 9.5 medium, 0.07 em; a row is
# 9 + dot 8 + 7 + names + 7 + rank + 9 wide; rows 7 apart, 7 pt padding.
LEGEND = dict(size=9.5, weight='medium', tracking=0.07 * 9.5, row_extra=9 + 8 + 7 + 7 + 9, spacing=7.0, pad_v=7.0)
CJK = {'ja': '手', 'ko': '손', 'zh-Hant': '手'}


# MARK: - Swift source

def blank_comments(s):
    """The same text with comments blanked (offsets kept); strings kept."""
    out, i, n = list(s), 0, len(s)
    while i < n:
        c = s[i]
        if c == '"':
            j = i + 1
            while s[j] != '"':
                j += 2 if s[j] == '\\' else 1
            i = j + 1
            continue
        if s.startswith('//', i):
            j = s.find('\n', i)
            j = n if j < 0 else j
            out[i:j] = ' ' * (j - i)
            i = j
            continue
        if s.startswith('/*', i):
            j = s.index('*/', i) + 2
            for k in range(i, j):
                if s[k] != '\n':
                    out[k] = ' '
            i = j
            continue
        i += 1
    return ''.join(out)


def close(s, i):
    """Index of the bracket closing the one at s[i], strings skipped."""
    depth, j = 0, i
    while True:
        c = s[j]
        if c == '"':
            j += 1
            while s[j] != '"':
                j += 2 if s[j] == '\\' else 1
        elif c in '([':
            depth += 1
        elif c in ')]':
            depth -= 1
            if depth == 0:
                return j
        j += 1


def unescape(s):
    s = re.sub(r'\\u\{([0-9a-fA-F]+)\}', lambda m: chr(int(m.group(1), 16)), s)
    return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), s)


STR = r'"((?:[^"\\]|\\.)*)"'
NUM = r'[\d.\s/]+?'
POINT = re.compile(r'CGPoint\(x:\s*(%s),\s*y:\s*(%s)\)' % (NUM, NUM))


def num(expr):
    m = re.fullmatch(r'\s*([\d.]+)\s*/\s*([\d.]+)\s*', expr)
    return float(m.group(1)) / float(m.group(2)) if m else float(expr)


class Source:
    """Every lift's pills, legend and cue titles, and the x-ray captions."""

    def __init__(self):
        self.text = open(SAMPLE, encoding='utf-8').read()
        self.code = blank_comments(self.text)
        self.newlines = [m.start() for m in re.finditer('\n', self.text)]
        self.slots = {m.group(1): (float(m.group(2)) / float(m.group(3)), float(m.group(4)) / float(m.group(5)))
                      for m in re.finditer(r'static let (backSlot\w+) = \(x: ([\d.]+) / ([\d.]+), y: ([\d.]+) / ([\d.]+)\)', self.code)}
        self.blocks = self._blocks()
        self._contexts()
        self.titles = sorted({unescape(t) for t in re.findall(r'TechniqueCue\(\s*id:\s*"[^"]*",\s*title:\s*' + STR, self.code)})
        x = blank_comments(open(XRAY, encoding='utf-8').read())
        self.captions = sorted({unescape(t) for t in re.findall(r'\b(?:caption|summary):\s*' + STR, x)})

    def line(self, i):
        lo, hi = 0, len(self.newlines)
        while lo < hi:
            mid = (lo + hi) // 2
            if self.newlines[mid] < i:
                lo = mid + 1
            else:
                hi = mid
        return lo + 1

    # Content blocks: `static let xContent = ExerciseContent(...)`, or another
    # block with `.replacing(...)` / `.moving(...)` applied.
    def _blocks(self):
        code, blocks = self.code, {}
        for m in re.finditer(r'static let (\w+Content) = ', code):
            var, i = m.group(1), m.end()
            if code.startswith('ExerciseContent(', i):
                body = code[i:close(code, i + len('ExerciseContent')) + 1]
                anns, acts = [], []
                a = body.find('annotations:')
                if a >= 0:
                    ab = body.index('[', a)
                    anns = self._annotations(body[ab:close(body, ab) + 1], i + ab)
                a = body.find('activation:')
                if a >= 0:
                    ab = body.index('[', a)
                    acts = [(unescape(n), r) for n, r in
                            re.findall(r'MuscleActivation\(name:\s*' + STR + r',\s*rank:\s*\.(\w+)', body[ab:close(body, ab) + 1])]
                blocks[var] = dict(var=var, line=self.line(m.start()), anns=anns, activation=acts, base=None)
                continue
            base = re.match(r'(\w+Content)\b', code[i:])
            if not base:
                continue
            k, ops = i + base.end(), []
            while True:
                op = re.match(r'\s*\.(replacing|moving)\(', code[k:])
                if not op:
                    break
                p = k + op.end() - 1
                e = close(code, p)
                ops.append(self._op(op.group(1), code[p + 1:e], p))
                k = e + 1
            blocks[var] = dict(var=var, line=self.line(m.start()), anns=None, activation=None, base=base.group(1), ops=ops)
        for var in blocks:
            self._resolve(blocks, var)
        return blocks

    def _annotations(self, arr, at):
        out, k = [], 0
        while True:
            found = [(arr.find(h, k), h) for h in ('CueAnnotation(', 'backAnnotation(')]
            found = [f for f in found if f[0] >= 0]
            if not found:
                return out
            c, head = min(found)
            p = c + len(head) - 1
            e = close(arr, p)
            args = arr[p + 1:e]
            if head == 'CueAnnotation(':
                g = lambda pat, d=None: (re.search(pat, args) or [None, d])[1]
                pt = POINT.search(args[args.index('labelPoint:'):])
                out.append(dict(cue=g(r'cueID:\s*"([^"]*)"'), label=unescape(g(r'label:\s*' + STR)),
                                x=num(pt.group(1)), y=num(pt.group(2)), side=g(r'labelSide:\s*\.(\w+)', 'leading'),
                                line=self.line(at + c)))
            else:
                cue, label = re.findall(STR, args)[:2]
                slot = re.search(r'slot:\s*(?:(\w+)|\(x:\s*(%s),\s*y:\s*(%s)\))' % (NUM, NUM), args)
                x, y = self.slots[slot.group(1)] if slot.group(1) else (num(slot.group(2)), num(slot.group(3)))
                side = (re.search(r'side:\s*\.(\w+)', args) or [None, 'leading'])[1]
                out.append(dict(cue=cue, label=unescape(label), x=x, y=y, side=side, line=self.line(at + c)))
            k = e + 1

    def _op(self, kind, args, at):
        side = re.search(r'side:\s*\.(\w+)', args)
        if kind == 'moving':
            pt = POINT.search(args)
            return dict(op=kind, cue=re.match(r'\s*"([^"]*)"', args).group(1), x=num(pt.group(1)),
                        y=num(pt.group(2)), side=side and side.group(1), line=self.line(at))
        # The cue's id: in the arguments, or in a named TechniqueCue constant.
        cue = re.search(r'id:\s*"([^"]*)"', args)
        if cue:
            cue = cue.group(1)
        else:
            name = re.match(r'\s*(\w+)', args).group(1)
            cue = re.search(r'static let %s = TechniqueCue\(\s*id:\s*"([^"]*)"' % name, self.code).group(1)
        pt = re.search(r'\bat:\s*' + POINT.pattern, args)
        return dict(op=kind, cue=cue, label=unescape(re.search(r'label:\s*' + STR, args).group(1)),
                    x=pt and num(pt.group(1)), y=pt and num(pt.group(2)), side=side and side.group(1),
                    line=self.line(at))

    def _resolve(self, blocks, var):
        b = blocks[var]
        if b['anns'] is not None:
            return b
        if b['base'] not in blocks:          # not coaching (another type named ...Content)
            b['anns'], b['activation'] = [], []
            return b
        base = self._resolve(blocks, b['base'])
        anns = [dict(a) for a in base['anns']]
        for op in b['ops']:
            for a in anns:
                if a['cue'] != op['cue']:
                    continue
                if op['op'] == 'replacing':
                    a['label'], a['line'] = op['label'], op['line']
                if op['x'] is not None:
                    a['x'], a['y'] = op['x'], op['y']
                if op['side']:
                    a['side'] = op['side']
        b['anns'], b['activation'] = anns, base['activation']
        return b

    # Where each block is shown: the full viewport for a lift in the library,
    # the shorter one under a stance picker (two or more stances), which may
    # show another lift's coaching.
    def _contexts(self):
        code = self.code
        library = set(unescape(n) for n in re.findall(r'\bExercise\(name:\s*' + STR, code))
        d = code.index('contentByExercise: [String: ExerciseContent] =')
        d = code.index('[', code.index('=', d))
        by_name = {unescape(n): v for n, v in re.findall(STR + r'\s*:\s*(\w+Content)\b', code[d:close(code, d)])}
        stances = {}
        d = code.index('stancesByExercise: [String: [ExerciseStance]] =')
        d = code.index('[', code.index('=', d))
        table = code[d:close(code, d) + 1]
        for m in re.finditer(r'\n {8}' + STR + r':\s*\[', table):
            body = table[m.end() - 1:close(table, m.end() - 1) + 1]
            rows, k = [], 0
            while True:
                s = body.find('ExerciseStance(', k)
                if s < 0:
                    break
                e = close(body, s + len('ExerciseStance'))
                args = body[s:e]
                coaching = re.search(r'coaching:\s*' + STR, args)
                rows.append((unescape(re.search(r'label:\s*' + STR, args).group(1)), coaching and unescape(coaching.group(1))))
                k = e + 1
            stances[unescape(m.group(1))] = rows
        for b in self.blocks.values():
            b['shown'] = []           # (context, where)
        for name in sorted(library):
            own = by_name.get(name)
            rows = stances.get(name, [])
            if len(rows) < 2:
                if own:
                    self.blocks[own]['shown'].append(('full', name))
                continue
            for label, coaching in rows:
                var = (by_name.get(coaching) if coaching else None) or own
                seen = ('stance', name if var == own else f'{name} ({label})')
                if var and seen not in self.blocks[var]['shown']:
                    self.blocks[var]['shown'].append(seen)


# MARK: - Translations

def read_strings(path):
    t = re.sub(r'/\*.*?\*/', '', open(path, encoding='utf-8').read(), flags=re.S)

    def u(s):
        return re.sub(r'\\(u[0-9a-fA-F]{4}|.)', lambda m: chr(int(m.group(1)[1:], 16)) if len(m.group(1)) == 5 and m.group(1)[0] == 'u'
                      else {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), s)
    return {u(k): u(v) for k, v in re.findall(STR + r'\s*=\s*' + STR + r'\s*;', t)}


def read_table(lang, extra=None):
    """English -> translation: <lang>.lproj/Content.strings ({} for en), with
    `extra` (a .strings file, or JSON {English: translation}) over it."""
    path = os.path.join(APP, 'Localization', f'{lang}.lproj', 'Content.strings')
    table = read_strings(path) if lang != 'en' and os.path.exists(path) else {}
    if extra:
        table.update(json.load(open(extra, encoding='utf-8')) if extra.endswith('.json') else read_strings(extra))
    elif lang != 'en' and not table:
        sys.exit(f'no {os.path.relpath(path, ROOT)}: give the words with --table')
    return table


_catalog = {}


def catalog(lang, key):
    """A UI string from Localizable.xcstrings in `lang`, English if none."""
    if not _catalog:
        _catalog.update(json.load(open(CATALOG, encoding='utf-8'))['strings'])
    unit = _catalog.get(key, {}).get('localizations', {}).get(lang, {}).get('stringUnit', {})
    return unit.get('value') or key


def sid(text):
    """content.py's id for a data string."""
    return 's' + hashlib.sha1(text.encode('utf-8')).hexdigest()[:10]


# MARK: - Measuring

def measure(pill_jobs, text_jobs, bold=False):
    request = dict(pills=dict(size=FONT, pad=PAD_H, min=MIN_PILL, bold=bold, jobs=pill_jobs), texts=text_jobs)
    with tempfile.TemporaryDirectory(prefix='pills-') as tmp:
        req, res = os.path.join(tmp, 'request.json'), os.path.join(tmp, 'result.json')
        json.dump(request, open(req, 'w', encoding='utf-8'), ensure_ascii=False)
        run = subprocess.run(['xcrun', 'swift', MEASURE, req, res], capture_output=True, text=True)
        if run.returncode:
            sys.exit('measure_text.swift failed:\n' + run.stderr[-2000:])
        return json.load(open(res, encoding='utf-8'))


def pill_box(r, mode):
    """(width, height, kind, size) of a measured pill as the app draws it."""
    if mode == 'today' or r['kind'] == 'one':
        return r['single'] + 2 * PAD_H, r['singleHeight'] + 2 * PAD_V, 'one', FONT
    return r['width'] + 2 * PAD_H, r['height'] + 2 * PAD_V, r['kind'], r['size']


def rule_drift():
    """Where measure_text.swift's copy of the rule differs from PillFitter."""
    pattern = r'(?:static )?let (widthAllowance|minimumWidth|smallestScale|sizeStep|lastResortScale|slack): CGFloat = ([\d./ ]+)'
    app = {k: num(v) for k, v in re.findall(pattern, open(COMPONENTS, encoding='utf-8').read())}
    tool = {k: num(v) for k, v in re.findall(pattern, open(MEASURE, encoding='utf-8').read())}
    tool['minimumWidth'] = MIN_PILL
    if len(app) < 6:
        return ['PillFitter\'s constants not found in Components.swift']
    return [f'{k}: app {app[k]:g}, pills.py {tool.get(k, float("nan")):g}' for k in sorted(app)
            if abs(app[k] - tool.get(k, float('nan'))) > 1e-9 or k not in tool]


# MARK: - Geometry (TrackedCallout.anchor)

def place(a, w, h, W, H):
    """The pill's rectangle, clamped into the 8 pt margins as the app does,
    and whether it is too big to clamp."""
    x, y = a['x'] * W, a['y'] * H
    lead = a['side'] == 'leading'
    lo, hi = (MARGIN + w, W - MARGIN) if lead else (MARGIN, W - MARGIN - w)
    ylo, yhi = MARGIN + h / 2, H - MARGIN - h / 2
    ax = min(max(x, lo), hi) if lo <= hi else x
    ay = min(max(y, ylo), yhi) if ylo <= yhi else y
    r = (ax - w, ay - h / 2, ax, ay + h / 2) if lead else (ax, ay - h / 2, ax + w, ay + h / 2)
    return r, lo > hi or ylo > yhi


def near(p, q, gap=GAP):
    return not (p[2] + gap <= q[0] or q[2] + gap <= p[0] or p[3] + gap <= q[1] or q[3] + gap <= p[1])


def under_buttons(r, W):
    return r[2] > W - BUTTONS_X and r[1] < BUTTONS_Y


def inward(r, base, W):
    """How far the end nearer the viewport's centre line moved past English's."""
    if (base[0] + base[2]) / 2 <= W / 2:
        return r[2] - base[2]
    return base[0] - r[0]


def broken_in_word(parts):
    """Two lines split between two letters of a word (Latin, Cyrillic, ...)."""
    if len(parts) < 2 or not parts[0] or not parts[1]:
        return False
    a, b = parts[0][-1], parts[1][0]
    cjk = lambda ch: ord(ch) >= 0x2E80
    return a.isalpha() and b.isalpha() and not cjk(a) and not cjk(b)


class Texts:
    """Text jobs for measure_text.swift, each measured once."""

    def __init__(self):
        self.jobs, self.index, self.results = [], {}, None

    def add(self, text, face, size, weight, tracking, lang, width=0):
        key = (text, face, size, weight, tracking, lang, width)
        if key not in self.index:
            self.index[key] = len(self.jobs)
            self.jobs.append(list(key))
        return key

    def __getitem__(self, key):
        return self.results[self.index[key]]


def legend_key(texts, s, lang):
    return texts.add(s, 'mono', LEGEND['size'], LEGEND['weight'], LEGEND['tracking'], lang)


def legend_box(texts, rows, lang, W, H):
    """The legend's rectangle: rows of (rank, names, rank word) in `lang`."""
    if not rows:
        return None
    widest = height = 0.0
    for rank, names, word in rows:
        n, k = texts[legend_key(texts, names, lang)], texts[legend_key(texts, word, lang)]
        room = W - 2 * MARGIN - LEGEND['row_extra'] - k['single']
        widest = max(widest, LEGEND['row_extra'] + min(n['single'], room) + k['single'])
        height += max(8.0, n['height'])
    height += 2 * LEGEND['pad_v'] + (len(rows) - 1) * LEGEND['spacing']
    return (MARGIN, H - MARGIN - height, MARGIN + widest, H - MARGIN)


# MARK: - check

def check(args):
    src, lang, mode = Source(), args.lang, args.pills
    table = read_table(lang, args.table)
    shown = [b for b in src.blocks.values() if b['shown'] and b['anns']]
    labels = sorted({a['label'] for b in shown for a in b['anns']})
    words = {l: table.get(l, l) for l in labels}
    missing = sorted(l for l in labels if l not in table) if lang != 'en' else []

    # The other words over the model: banner titles, x-ray captions, legend.
    texts = Texts()
    banner_format = catalog(lang, 'COMMON MISTAKE · %@')
    banners = []
    for t in src.titles:
        en, tr = 'COMMON MISTAKE · ' + t.upper(), banner_format.replace('%@', table.get(t, t).upper())
        banners.append((t, tr, texts.add(en, 'mono', BANNER['size'], BANNER['weight'], BANNER['tracking'], 'en'),
                        texts.add(tr, 'mono', BANNER['size'], BANNER['weight'], BANNER['tracking'], lang)))
    screens = sorted({p[4] for p in PHONES})
    captions = {}
    for c in src.captions:
        for screen in screens:
            room = screen - CAPTION['inset']
            captions[(c, screen)] = (texts.add(c, 'ui', CAPTION['size'], CAPTION['weight'], 0, 'en', room),
                                     texts.add(table.get(c, c), 'ui', CAPTION['size'], CAPTION['weight'], 0, lang, room))
    legends = {}
    for b in shown:
        rows = {'en': [], 'tr': []}
        for rank in ('primary', 'secondary'):
            names = [n for n, r in b['activation'] if r == rank]
            if names:
                rows['en'].append((rank, ' · '.join(n.upper() for n in names), rank.upper()))
                rows['tr'].append((rank, ' · '.join(table.get(n, n).upper() for n in names),
                                   catalog(lang, rank.title()).upper()))
        legends[b['var']] = rows
        for which, l in (('en', 'en'), ('tr', lang)):
            for _, s, word in rows[which]:
                legend_key(texts, s, l)
                legend_key(texts, word, l)

    res = measure([[l, l, 'en'] for l in labels] + [[words[l], l, lang] for l in labels], texts.jobs, args.bold)
    en_fit = dict(zip(labels, res['pills'][:len(labels)]))
    tr_fit = dict(zip(labels, res['pills'][len(labels):]))
    texts.results = res['texts']

    errors, warnings = collections.OrderedDict(), collections.OrderedDict()

    def problem(bucket, kind, key, phone, text):
        entry = bucket.setdefault((kind, key), dict(kind=kind, text=text, phones=[]))
        if phone and phone not in entry['phones']:
            entry['phones'].append(phone)

    for d in rule_drift():
        problem(errors, 'measure_text.swift is out of step with PillFitter', d, None, d)

    def where(b):
        more = len(b['shown']) - 1
        return b['shown'][0][1] + (f' (+{more} more)' if more else '')

    # The fit, each pill once (it doesn't depend on the phone).
    pills, sizes = collections.Counter(), collections.Counter()
    for b in shown:
        for a in b['anns']:
            _, _, kind, size = pill_box(tr_fit[a['label']], mode)
            pills[kind] += 1
            if kind == 'shrunk':
                sizes[size] += 1
    kinds = collections.Counter(pill_box(tr_fit[l], mode)[2] for l in labels)
    english_fitted = [l for l in labels if en_fit[l]['kind'] != 'one']
    uses = collections.defaultdict(list)
    for b in shown:
        for a in b['anns']:
            uses[a['label']].append((b, a))
    for l in labels if mode == 'fitted' else []:
        r, (b, a) = tr_fit[l], uses[l][0]
        if r['kind'] == 'overflow':
            problem(errors, 'too long', l, None,
                    f'{where(b)} SampleData.swift:{a["line"]} "{l}" -> "{words[l]}": {r["lines"]} lines in '
                    f'{r["room"]:.0f} pt, {len(uses[l])} pill(s)')
        elif r['kind'] == 'two' and broken_in_word(r['parts']):
            problem(warnings, 'broken inside a word', l, None,
                    f'SampleData.swift:{a["line"]} "{words[l]}" -> "{r["parts"][0].strip()}" / "{r["parts"][1].strip()}"')

    # Placement, phone by phone, against English on the same phone.
    phones = []
    for key, name, W, H0, screen in PHONES:
        st, moves = collections.Counter(), []
        for b in shown:
            for context in sorted({c for c, _ in b['shown']}):
                H = H0 - (STANCE_PICKER if context == 'stance' else 0)
                st['cards'] += 1
                en_r, tr_r = [], []
                for a in b['anns']:
                    ew, eh, _, _ = pill_box(en_fit[a['label']], 'today')
                    tw, th, _, _ = pill_box(tr_fit[a['label']], mode)
                    en_r.append(place(a, ew, eh, W, H))
                    tr_r.append(place(a, tw, th, W, H))
                legend_en = legend_box(texts, legends[b['var']]['en'], 'en', W, H)
                legend_tr = legend_box(texts, legends[b['var']]['tr'], lang, W, H)
                for i, a in enumerate(b['anns']):
                    (r, out), (base, base_out) = tr_r[i], en_r[i]
                    tag = f'{where(b)} SampleData.swift:{a["line"]} "{words[a["label"]]}"'
                    if out and not base_out:
                        st['margins'] += 1
                        problem(errors, 'outside the margins', (b['var'], i), key, tag)
                    if under_buttons(r, W) and not under_buttons(base, W):
                        st['buttons'] += 1
                        problem(errors, 'under the buttons', (b['var'], i), key, tag)
                    if legend_tr and near(r, legend_tr) and not (legend_en and near(base, legend_en)):
                        st['legend'] += 1
                        problem(warnings, 'on the muscle legend', (b['var'], i), key, tag)
                    g = inward(r, base, W)
                    if g > 0.5:
                        moves.append(g)
                    for j in range(i + 1, len(b['anns'])):
                        if near(r, tr_r[j][0]) and not near(base, en_r[j][0]):
                            st['close'] += 1
                            c = b['anns'][j]
                            problem(errors, 'closer than 4 pt', (b['var'], i, j), key,
                                    f'{tag} x :{c["line"]} "{words[c["label"]]}"')
        room = screen - BANNER['inset']
        for t, tr, ke, kt in banners:
            we, wt = texts[ke]['single'], texts[kt]['single']
            st['banner_shrinks'] += wt > room
            if wt > room / BANNER['scale'] and we <= room / BANNER['scale']:
                st['banner'] += 1
                problem(errors, 'mistake banner truncates', t, key, f'"{tr}" {wt:.0f} pt, room {room:.0f} pt at 0.8')
        for c in src.captions:
            ke, kt = captions[(c, screen)]
            le, lt = texts[ke]['lines'], texts[kt]['lines']
            if lt > max(CAPTION['lines'], le):
                st['caption'] += 1
                problem(errors, 'x-ray caption over two lines', c, key,
                        f'"{table.get(c, c)}" {lt} lines at {screen - CAPTION["inset"]:.0f} pt')
        moves.sort(reverse=True)
        phones.append(dict(key=key, name=f'{name} {W:.0f}x{H0:.0f}', stats=st, moves=moves))

    # Report.
    total = sum(pills.values())
    how = ('fit rule' + (' (a dry run: the app never fits en or vi)' if lang in ('en', 'vi') else '')
           if mode == 'fitted' else 'one line at its own width, as English and Vietnamese are drawn')
    print(f'pills.py check --lang {lang}: {how}' + (' · Bold Text' if args.bold else ''))
    print(f'{len(labels)} labels on {total} pills in {len(shown)} cards'
          + (f'; {len(missing)} labels without {lang} (they show English)' if lang != 'en' else ''))
    shrink = ', '.join(f'{s:g} pt {n}' for s, n in sorted(sizes.items(), reverse=True))
    print(f'pills: one line {pills["one"]}, shrunk {pills["shrunk"]}' + (f' ({shrink})' if shrink else '')
          + f', two lines {pills["two"]}, too long {pills["overflow"]}')
    print(f'labels: one line {kinds["one"]}, shrunk {kinds["shrunk"]}, two lines {kinds["two"]}, too long {kinds["overflow"]}'
          f'; English labels the rule would fit: {len(english_fitted)} (must be 0)')
    widest = max(labels, key=lambda l: pill_box(tr_fit[l], mode)[0])
    print(f'widest pill {pill_box(tr_fit[widest], mode)[0]:.0f} pt "{words[widest]}"; '
          f'widest English {max(en_fit[l]["single"] for l in labels) + 2 * PAD_H:.0f} pt')
    print()
    print(f'{"compared with English on the same phone":40s} {"cards":>5s} {"<4 pt":>6s} {"buttons":>7s} {"margins":>7s}'
          f' {"banner":>6s} {"x-ray":>5s} | {"legend":>6s} {"in >20 pt":>9s} {"max in":>6s}')
    for p in phones:
        s, m = p['stats'], p['moves']
        print(f'{p["name"]:40s} {s["cards"]:5d} {s["close"]:6d} {s["buttons"]:7d} {s["margins"]:7d}'
              f' {s["banner"]:6d} {s["caption"]:5d} | {s["legend"]:6d} {sum(g > 20 for g in m):9d}'
              f' {(m[0] if m else 0):6.1f}')
    print(f'(banner: {phones[0]["stats"]["banner_shrinks"]} of {len(banners)} titles shrink to fit the '
          f'{PHONES[0][4]:.0f} pt screen; "in": how far a pill\'s inner end moved toward the lifter)')

    limit = args.list or None
    for title, bucket in (('ERRORS', errors), ('WARNINGS', warnings)):
        if not bucket:
            continue
        print(f'\n{title} ({len(bucket)})')
        by_kind = collections.defaultdict(list)
        for e in bucket.values():
            by_kind[e['kind']].append(e)
        for kind, rows in by_kind.items():
            print(f'  {kind}: {len(rows)}')
            for e in rows[:limit]:
                phones_s = f' [{", ".join(e["phones"])}]' if e['phones'] else ''
                print(f'    {e["text"]}{phones_s}')
            if limit and len(rows) > limit:
                print(f'    ... {len(rows) - limit} more (--list 0 lists all)')
    if missing:
        print(f'\n{len(missing)} labels without {lang}, e.g. ' + ', '.join(f'"{l}"' for l in missing[:5]))

    if args.json:
        json.dump(dict(lang=lang, pills_mode=mode, bold=args.bold, labels=len(labels), pills=total,
                       pill_kinds=dict(pills), label_kinds=dict(kinds), shrunk_sizes={str(k): v for k, v in sizes.items()},
                       english_fitted=english_fitted, missing=missing,
                       phones=[dict(name=p['name'], **p['stats'], inward_over_20=sum(g > 20 for g in p['moves']),
                                    inward_max=p['moves'][0] if p['moves'] else 0) for p in phones],
                       errors=list(errors.values()), warnings=list(warnings.values()),
                       fits={l: dict(words=words[l], **tr_fit[l]) for l in labels}),
                  open(args.json, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    if args.widths:
        boxes = {l: pill_box(tr_fit[l], mode) for l in labels}
        json.dump(dict(lang=lang, pills_mode=mode, k=1.0, height=round(max(b[1] for b in boxes.values()), 2),
                       widths={l: round(b[0], 2) for l, b in boxes.items()},
                       heights={l: round(b[1], 2) for l, b in boxes.items()}),
                  open(args.widths, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'\n{len(errors)} errors, {len(warnings)} warnings')
    return 1 if errors else 0


# MARK: - budget

def budget(args):
    src = Source()
    lang = args.lang or 'en'
    table = read_table(lang, args.table)
    shown = [b for b in src.blocks.values() if b['shown'] and b['anns']]
    labels = sorted({a['label'] for b in shown for a in b['anns']})
    texts = Texts()
    glyphs = {code: texts.add(ch * 10, 'ui', FONT, 'semibold', 0, code) for code, ch in CJK.items()}
    jobs = [[l, l, 'en'] for l in labels] + ([[table.get(l, l), l, lang] for l in labels] if lang != 'en' else [])
    res = measure(jobs, texts.jobs)
    texts.results = res['texts']
    en_fit = dict(zip(labels, res['pills'][:len(labels)]))
    tr_fit = dict(zip(labels, res['pills'][len(labels):])) if lang != 'en' else {}
    latin = sum(en_fit[l]['single'] for l in labels) / sum(len(l) for l in labels)
    glyph = {code: texts[k]['single'] / 10 for code, k in glyphs.items()}
    cjk = glyph.get(lang) or max(glyph.values())
    uses = collections.defaultdict(list)
    for b in shown:
        for a in b['anns']:
            uses[a['label']].append((b, a))
    out = {}
    for l in labels:
        r = en_fit[l]
        one = float(r['room']) - 1             # PillFitter's 1 pt slack
        shrunk = one * FONT / 10.5             # about: the face is narrower at 10.5 pt
        b, a = uses[l][0]
        e = dict(id=sid(l), english_pt=round(r['single'] + 2 * PAD_H, 1), cap_pt=round(r['room'] + 2 * PAD_H, 1),
                 one_line_pt=round(one, 1), shrunk_pt=round(shrunk, 1),
                 latin_chars=int(one / latin), latin_chars_shrunk=int(shrunk / latin),
                 cjk_glyphs=int(one / cjk), cjk_glyphs_shrunk=int(shrunk / cjk),
                 pills=len(uses[l]), lifts=sorted({x[0]['shown'][0][1] for x in uses[l]})[:6],
                 source=f'SampleData.swift:{a["line"]}')
        if lang != 'en':
            t = tr_fit[l]
            e.update(words=table.get(l), words_pt=t['single'], fit={'one': 'one line', 'shrunk': f'shrunk to {t["size"]:g} pt',
                                                                     'two': 'two lines', 'overflow': 'too long'}[t['kind']])
        out[l] = e
    about = ('Width budget of each cue pill label (pills.py budget, 2026-12-15). The pill keeps its English '
             'place, so its words must fit about the English width. one_line_pt: the most the words may '
             'measure at 12 pt semibold and still take one line at full size; shrunk_pt: about the most that '
             'still fits on one line shrunk to 10.5 pt. Past that the pill wraps to two lines (allowed, '
             'checked by pills.py check); far past it, it is too long. latin_chars and cjk_glyphs are the '
             f'same in characters: {latin:.2f} pt per Latin character (the English labels\' average), '
             f'{cjk:.2f} pt per CJK glyph. Aim for one line; shorten rather than ask to move a pill.')
    json.dump(dict(about=about, lang=lang, latin_pt_per_char=round(latin, 2),
                   cjk_pt_per_glyph={k: round(v, 2) for k, v in glyph.items()}, labels=out),
              open(args.out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    ones = sorted(e['one_line_pt'] for e in out.values())
    print(f'{len(out)} labels -> {args.out}: one line at 12 pt in {ones[0]:.0f}-{ones[-1]:.0f} pt '
          f'(median {ones[len(ones) // 2]:.0f}); {latin:.2f} pt per Latin character, '
          + ', '.join(f'{k} {v:.2f}' for k, v in glyph.items()) + ' pt per CJK glyph')
    if lang != 'en':
        c = collections.Counter(e['fit'].split(' to ')[0] for e in out.values())
        print(f'{lang} today: ' + ', '.join(f'{k} {v}' for k, v in c.most_common()))
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='command', required=True)
    c = sub.add_parser('check', help='the layout in one language, against English')
    c.add_argument('--lang', default='vi', help='lproj name: vi, es, pt-BR, ja, ko, zh-Hant (en compares English with itself)')
    c.add_argument('--pills', choices=('fitted', 'today'), default='fitted',
                   help='fitted: the rule a later language gets (default); today: one line at its own width')
    c.add_argument('--table', help='translations to try over the lproj table: a .strings file or JSON {English: words}')
    c.add_argument('--bold', action='store_true', help='measure with Bold Text on')
    c.add_argument('--list', type=int, default=25, help='problems listed per kind (0: all)')
    c.add_argument('--json', help='write every fit and problem here')
    c.add_argument('--widths', help="write the language's pill widths and heights for the lab's check_layout.py")
    b = sub.add_parser('budget', help="each English label's width budget, for translation batches")
    b.add_argument('--out', required=True)
    b.add_argument('--lang', help="also show a language's current words and their fit")
    b.add_argument('--table', help='translations to try over the lproj table: a .strings file or JSON {English: words}')
    a = ap.parse_args()
    sys.exit(check(a) if a.command == 'check' else budget(a))


if __name__ == '__main__':
    main()
