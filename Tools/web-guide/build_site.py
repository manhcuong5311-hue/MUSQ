"""Builds the MUSQ 3D exercise guide into the musq-site repo (musq.app).

    python3 build_site.py [--site ../../../musq-site]

Reads exercises.tsv (one row per guide page), the app's SampleData.swift
(the whole library, plus each guide's form cues and muscle rows) and
page_copy.py (the web-only copy), and writes the hub as the home page
(index.html), exercises/ (the guides and library/, which lists every exercise
in the app by muscle), foundations/ and stretches/ (pages.py), waitlist/,
a sitemap per language and robots.txt, English at the root and ten more
languages in their own folders. support/, privacy.html and terms.html are hand-written.
check_site.py looks over what was built. Models (build_models.sh) and
pictures (capture/) must be made first; a page without its pictures still
builds, just without a poster.
"""
import html, json, math, os, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
SITE = Path(sys.argv[sys.argv.index('--site') + 1]) if '--site' in sys.argv else REPO.parent / 'musq-site'
sys.path.insert(0, str(HERE))
from cue_fixes import FIXES, TITLES  # noqa: E402
from page_copy import COPY  # noqa: E402
import site_es as ES  # noqa: E402
import site_pt as PT  # noqa: E402
import site_fr as FR  # noqa: E402
import site_de as DE  # noqa: E402
import site_it as IT  # noqa: E402
import site_id as ID  # noqa: E402
import site_vi as VI  # noqa: E402
import site_ja as JA  # noqa: E402
import site_ko as KO  # noqa: E402
import site_zh as ZH  # noqa: E402
import pages as P  # noqa: E402
import search_words  # noqa: E402
import phrases  # noqa: E402

P.B = sys.modules[__name__]

ORIGIN = 'https://musq.app'
# The hub is the site's home page; the guides, the library, the models and the
# pictures live under GUIDE (/exercises/ itself sends visitors on to the hub).
HUB = '/'
GUIDE = '/exercises/'
ENDPOINT = 'https://script.google.com/macros/s/AKfycbyBlaC0d3lZBCrWGRqNr60mdpj3lB5HF3xjQ7RoS1whKj_kXI0Xlr9IVss2msV1fTK71g/exec'
SHEET = 'https://docs.google.com/spreadsheets/d/1iWA8FGSIdB87abxytSHKNgFU_w1bwuaccqBhQC_vzK8/edit'
# Set to the App Store URL on launch: the waitlist forms turn into a download
# button and Safari shows its smart app banner.
APP_STORE = 'https://apps.apple.com/app/musq/id6816021196'
APP_ID = '6816021196'
MODEL_VIEWER = 'https://cdn.jsdelivr.net/npm/@google/model-viewer@4.1.0/dist/model-viewer.min.js'
# The commit of the app version that is live on the App Store. The library lists
# its exercises, so the site never promises lifts a new download doesn't have.
# 1.7 = 5d1c092 (465 exercises), 1.8 = f244f48 (486).
LIVE_REV = '5d1c092'
# The newest version: its screens are in the phones, its stretches and lessons on
# the web. While it waits for Apple, the home page says so (pages.tour).
WEB_REV, WEB_VERSION = 'f244f48', '1.8'
PUBLISHED = '2026-10-22'
FILMED = '2026-12-25'  # the lesson films (lessons/)
MODIFIED = '2026-12-25'
MOMENT = '{}T08:00:00+07:00'.format  # structured data: Google objects to a day without time and zone
HAND_WRITTEN = {'/support/': 'support/index.html', '/privacy.html': 'privacy.html', '/terms.html': 'terms.html'}
GROUPS = {'chest': 'Chest', 'legs': 'Legs', 'back': 'Back', 'shoulders': 'Shoulders', 'arms': 'Arms', 'core': 'Abs'}
VERSION = '16'
# Also pasted into the hand-written support/, privacy.html and terms.html.
ICON_LINKS = ['<link rel="icon" href="/favicon.ico" sizes="16x16 32x32 48x48">',
              f'<link rel="icon" href="{GUIDE}assets/icon-192.png" sizes="192x192" type="image/png">',
              f'<link rel="apple-touch-icon" href="{GUIDE}assets/icon-180.png">']
LIBRARY = GUIDE + 'library/'
# The page language: main() renders every page in English, then again under /vi/.
# GUIDE stays the base of the shared assets, models and pictures; PG is the base
# of page links, HUB and LIBRARY follow the language.
LANG = 'en'
PRE = ''
PG = GUIDE
# Languages besides English: code -> module with UI, LEVEL, RANK, GROUPS, SHORT,
# SECTION_HEADINGS, EQUIP_CHIPS, content(s, rev) and copy() (the page copy). The
# app's languages, in the order the app lists them.
LANGS = {'es': ES, 'pt': PT, 'fr': FR, 'de': DE, 'it': IT, 'id': ID, 'vi': VI, 'ja': JA, 'ko': KO, 'zh': ZH}
LANG_NAMES = {'en': 'English', 'es': 'Español', 'pt': 'Português', 'fr': 'Français', 'de': 'Deutsch', 'it': 'Italiano',
              'id': 'Bahasa Indonesia', 'vi': 'Tiếng Việt', 'ja': '日本語', 'ko': '한국어', 'zh': '繁體中文'}
OG_LOCALE = {'en': 'en_US', 'es': 'es_ES', 'pt': 'pt_BR', 'fr': 'fr_FR', 'de': 'de_DE', 'it': 'it_IT', 'id': 'id_ID',
             'vi': 'vi_VN', 'ja': 'ja_JP', 'ko': 'ko_KR', 'zh': 'zh_TW'}
# Codes in paths and menus are short; html lang and hreflang need the script.
HREFLANG = {'zh': 'zh-Hant'}
L = None  # the module of the page language, None for English
ALT = {}  # the page being written: language -> its path
MENU = {}  # where the language menu leads instead, for a page in English only
VIDEOS = {}  # page path -> (still, title, description, film, seconds), for the sitemap
MISSING = set()


def T(s, /, **kw):
    """Interface text in the page language ({} fields filled from kw)."""
    if L:
        found = P.page_text.interface(LANG).get(s) or L.UI.get(s)
        if found:
            s = found
        else:
            MISSING.add(s)
    return s.format(**kw) if kw else s


def lv(level):
    return L.LEVEL[level] if L else nice(level)


def eq(equipment):
    if not L:
        return equip_label(equipment)
    v = L.content(nice(equipment))
    return v if v != nice(equipment) else nice(L.content(equipment))


def grp(key):
    return L.GROUPS[key] if L else GROUPS[key]


def inside(words):
    """A label inside a sentence: in small letters, but German nouns keep their capital."""
    return words if LANG == 'de' else words.lower()


def soft(words):
    """Text of a small card. The two German words that are wider than one may break where they are joined."""
    if LANG == 'de':
        for a, b in (('Rotatoren', 'manschette'), ('Rumpf', 'spannung')):
            words = words.replace(a + b, a + '\u00ad' + b)
    return e(words)


def dec(number):
    """A decimal as the page language writes it (0.5 or 0,5)."""
    return number.replace('.', ',') if LANG in ('es', 'pt', 'fr', 'de', 'it', 'id', 'vi') else number


def colon():
    """The colon between two labels: French puts a no-break space in front of it."""
    return '\u00a0: ' if LANG == 'fr' else ': '


def lang_path(lang, path):
    return path if lang == 'en' else f'/{lang}' + path


def set_lang(lang):
    global LANG, L, PRE, PG, HUB, LIBRARY
    LANG, L = lang, LANGS.get(lang)
    PRE = '' if lang == 'en' else f'/{lang}'
    PG, HUB, LIBRARY = PRE + GUIDE, PRE + '/', PRE + GUIDE + 'library/'

# The library's sections: (id, heading, app category, primary muscles or None
# for the whole category). Every exercise must land in exactly one.
SECTIONS = [
    ('chest', 'Chest exercises', 'chest', None),
    ('back', 'Back exercises', 'back', None),
    ('shoulders', 'Shoulder exercises', 'shoulders', None),
    ('biceps', 'Biceps exercises', 'arms', {'BICEPS BRACHII', 'BRACHIALIS', 'BRACHIORADIALIS'}),
    ('triceps', 'Triceps exercises', 'arms', {'TRICEPS BRACHII'}),
    ('forearms', 'Forearm exercises', 'arms', {'FOREARM FLEXORS', 'FOREARM EXTENSORS'}),
    ('abs', 'Ab exercises', 'core', {'RECTUS ABDOMINIS', 'SHOULDERS + CORE', 'GRIP + CORE', 'ERECTOR SPINAE', 'ADDUCTORS'}),
    ('obliques', 'Oblique exercises', 'core', {'OBLIQUES'}),
    ('quads', 'Quad exercises', 'legs', {'QUADRICEPS', 'QUADS + GLUTES', 'GLUTES + QUADS', 'QUADS + SHOULDERS', 'QUADS + CHEST'}),
    ('glutes', 'Glute and hip exercises', 'legs', {'GLUTEUS MAXIMUS', 'GLUTEUS MEDIUS', 'ADDUCTORS'}),
    ('hamstrings', 'Hamstring exercises', 'legs', {'HAMSTRINGS', 'GLUTES + HAMSTRINGS', 'POSTERIOR CHAIN'}),
    ('calves', 'Calf and shin exercises', 'legs', {'GASTROCNEMIUS', 'SOLEUS', 'TIBIALIS ANTERIOR'}),
]
EQUIP_FAMILY = {'BARBELL': 'barbell', 'EZ BAR': 'barbell', 'TRAP BAR': 'barbell', 'SAFETY BAR': 'barbell',
                'DUMBBELL': 'dumbbell', 'CABLE': 'cable', 'MACHINE': 'machine', 'BODYWEIGHT': 'bodyweight',
                'KETTLEBELL': 'kettlebell'}

e = lambda s: html.escape(str(s), quote=True)


# ---------------------------------------------------------------- app data

# On 2026-12-06 the app cut its cue cards to the title and the mistake. The web
# keeps the full coaching (intro, why, the fix) from the last app version that
# had it, with later corrections in cue_fixes.py; titles and mistakes always
# come from the current app.
CUE_REV = 'f60f6af'
_CUES = None


def cue_text(name, field):
    """The longer coaching text of an exercise: cue id -> intro, why, correct."""
    global _CUES
    if _CUES is None:
        old = subprocess.run(['git', '-C', str(REPO), 'show', CUE_REV + ':GymWorkout/Models/SampleData.swift'],
                             capture_output=True, text=True, check=True).stdout
        conts = dict(re.findall(r'^\s*"([^"]+)":\s*(\w+Content),?\s*$', old, re.M))
        _CUES = {}
        for nm, cv in conts.items():
            m = re.search(r'static let ' + cv + r'\s*=\s*', old)
            if not m:
                continue
            text = block_from(old, old.index('(', m.end() - 1))
            segs = [block_from(text, cm.end() - 1) for cm in re.finditer(r'TechniqueCue\(', text)]
            _CUES[nm] = {field(s, 'id'): {k: field(s, k) for k in ('intro', 'why', 'correct')} for s in segs}
    fixes = FIXES.get(name, {})
    assert set(fixes) <= set(_CUES[name]), f'{name}: cue_fixes.py names a cue that does not exist'
    return {k: {**v, **fixes.get(k, {})} for k, v in _CUES[name].items()}


def app_data():
    src = (REPO / 'GymWorkout/Models/SampleData.swift').read_text()
    STR = r'"((?:[^"\\]|\\.)*)"'

    def block(start):
        depth, i, instr = 0, start, False
        while i < len(src):
            ch = src[i]
            if instr:
                if ch == '\\':
                    i += 2
                    continue
                if ch == '"':
                    instr = False
            elif ch == '"':
                instr = True
            elif ch in '([':
                depth += 1
            elif ch in ')]':
                depth -= 1
                if depth == 0:
                    return src[start:i + 1]
            i += 1

    def field(text, name):
        m = re.search(name + r':\s*((?:' + STR + r'\s*\+?\s*)+)', text)
        return ''.join(s.encode().decode('unicode_escape').encode('latin-1').decode() if '\\' in s else s
                       for s in re.findall(STR, m.group(1))) if m else ''

    contents = dict(re.findall(r'^\s*"([^"]+)":\s*(\w+Content),?\s*$', src, re.M))
    rows = []
    for line in (HERE / 'exercises.tsv').read_text().splitlines():
        if not line.strip():
            continue
        slug, name, model, body, yaw = line.split('\t')
        ex = re.search(r'Exercise\(name: "' + re.escape(name) + r'", category: \.(\w+),\s*primaryMuscle: "([^"]+)", '
                       r'equipment: "([^"]+)",\s*difficulty: \.(\w+)', src)
        m = re.search(r'static let ' + contents[name] + r'\s*=\s*', src)
        text = block(src.index('(', m.end() - 1))
        longer = cue_text(name, field)
        cues = []
        for cm in re.finditer(r'TechniqueCue\(', text):
            seg = block_from(text, cm.end() - 1)
            cues.append({'title': field(seg, 'title'), 'mistake': field(seg, 'mistake'), **longer[field(seg, 'id')]})
        assert cues and all(all(c.values()) for c in cues), f'{name}: a cue has an empty line'
        act = [dict(name=n, rank=r, fraction=float(f)) for n, r, f in
               re.findall(r'MuscleActivation\(name: "([^"]+)", rank: \.(\w+), fraction: ([0-9.]+)\)', text)]
        act.sort(key=lambda a: (a['rank'] != 'primary', -a['fraction']))
        rows.append(dict(slug=slug, name=name, yaw=float(yaw), group=ex.group(1), primary=ex.group(2),
                         equipment=ex.group(3), level=ex.group(4), cues=cues, muscles=act, **COPY[name]))
    return rows


def library(rows):
    """Every exercise people get from the App Store today, sorted into SECTIONS."""
    src = subprocess.run(['git', '-C', str(REPO), 'show', LIVE_REV + ':GymWorkout/Models/SampleData.swift'],
                         capture_output=True, text=True, check=True).stdout
    lib = src[src.index('static let exercises: [Exercise] = ['):]
    lib = lib[:lib.index('\n    ]\n')]
    guides = {r['name']: r['slug'] for r in rows}
    found = re.findall(r'Exercise\(name: "([^"]+)", category: \.(\w+),\s*primaryMuscle: "([^"]+)", '
                       r'equipment: "([^"]+)",\s*difficulty: \.(\w+)', lib)
    assert len(found) == len(re.findall(r'Exercise\(name: "', lib)), 'an exercise row did not parse'
    sections = {s[0]: [] for s in SECTIONS}
    for name, cat, primary, equip, level in found:
        sid = next(s[0] for s in SECTIONS if s[2] == cat and (s[3] is None or primary in s[3]))
        sections[sid].append(dict(name=name, equipment=equip, level=level, slug=guides.get(name)))
    for items in sections.values():
        items.sort(key=lambda x: x['name'].lower())
    return sections, len(found)


def equip_label(s):
    return 'EZ bar' if s == 'EZ BAR' else nice(s)


def block_from(text, start):
    depth = 0
    for i in range(start, len(text)):
        if text[i] == '(':
            depth += 1
        elif text[i] == ')':
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
    return text[start:]


def nice(s):
    s = s.lower()
    return s[0].upper() + s[1:]


# ---------------------------------------------------------------- pieces

ICON = {
    'play': '<svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><rect x="3" y="2" width="3.5" height="12" rx="1"/><rect x="9.5" y="2" width="3.5" height="12" rx="1"/></svg>',
    'slow': '<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true"><circle cx="8" cy="8" r="6"/><path d="M8 4.5V8l2.5 1.5" stroke-linecap="round"/></svg>',
    'reset': '<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" aria-hidden="true"><path d="M3 8a5 5 0 1 0 1.6-3.7"/><path d="M3 2.5v3h3"/></svg>',
    'why': '<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true"><circle cx="10" cy="10" r="8"/><path d="M10 9v5M10 6.2v.1" stroke-linecap="round"/></svg>',
    'bad': '<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" aria-hidden="true"><path d="M10 2.5 18 17H2z" stroke-linejoin="round"/><path d="M10 8v4M10 14.4v.1"/></svg>',
    'good': '<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="10" cy="10" r="8"/><path d="m6.5 10.2 2.4 2.4 4.6-5"/></svg>',
    'cube': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round" aria-hidden="true"><path d="M12 2.8 20 7v10l-8 4.2L4 17V7z"/><path d="M4 7l8 4.2L20 7M12 11.2V21"/></svg>',
    'bone': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" aria-hidden="true"><path d="M8.5 6.5a2.5 2.5 0 1 0-3.6 3.4 2.5 2.5 0 1 0 3.4 3.6l7.2-7.2a2.5 2.5 0 1 0 3.6-3.4 2.5 2.5 0 1 0-3.4-3.6z" transform="translate(0 3)"/></svg>',
    'ghost': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3.5 21 19H3z"/><path d="M12 10v4M12 16.6v.1"/></svg>',
    'stretch': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="13" cy="4.5" r="1.8"/><path d="M4 9.5 10 8l3 .5 4.5 5M13 8.5l-1.5 6 4 6.5M11.5 14.5 7 20"/></svg>',
    'plan': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" aria-hidden="true"><rect x="3.5" y="5" width="17" height="15" rx="3"/><path d="M3.5 10h17M8 3v4M16 3v4M8 14h3"/></svg>',
    'lock': '<svg viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><rect x="3" y="7" width="10" height="7" rx="2"/><path d="M5.5 7V5a2.5 2.5 0 0 1 5 0v2"/></svg>',
    'search': '<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" aria-hidden="true"><circle cx="9" cy="9" r="5.5"/><path d="m13.2 13.2 3.8 3.8"/></svg>',
}


def gpu_gate():
    """Loads the 3D viewer only where WebGL runs on a real graphics chip.

    Crawlers and speed tests (Lighthouse, PageSpeed) draw WebGL in software
    (SwiftShader), where the animated lifter stalls the page until the test
    gives up. Without the `gpu` class the viewers show their poster and a
    "View in 3D" button that loads the viewer on demand (app.js)."""
    return f'''<script>(function () {{
  var d = document.documentElement, gpu = false;
  try {{
    var gl = document.createElement('canvas').getContext('webgl', {{ failIfMajorPerformanceCaveat: true }});
    if (gl) {{
      var info = gl.getExtension('WEBGL_debug_renderer_info');
      gpu = !/swiftshader|llvmpipe|softpipe|software/i.test(info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : '');
      var lose = gl.getExtension('WEBGL_lose_context');
      if (lose) lose.loseContext();
    }}
  }} catch (err) {{}}
  self.musq3d = function () {{
    if (d.classList.contains('gpu')) return;
    d.classList.add('gpu');
    var s = document.createElement('script');
    s.type = 'module';
    s.src = '{MODEL_VIEWER}';
    document.head.appendChild(s);
  }};
  if (gpu) self.musq3d();
}})();</script>'''


def head(title, description, path, image, jsonld, noindex=False, model=False):
    url = ORIGIN + path
    alts = [] if noindex or len(ALT) < 2 else ([f'<link rel="alternate" hreflang="{HREFLANG.get(k, k)}" href="{e(ORIGIN + v)}">' for k, v in ALT.items()]
                               + [f'<link rel="alternate" hreflang="x-default" href="{e(ORIGIN + ALT["en"])}">'])
    tags = [
        '<!doctype html>',
        f'<html lang="{HREFLANG.get(LANG, LANG)}" data-waitlist="{e(ENDPOINT)}" data-sheet="{e(SHEET)}">',
        '<head>',
        '<meta charset="utf-8">',
        '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">',
        f'<title>{e(title)}</title>',
        f'<meta name="description" content="{e(description)}">',
        f'<link rel="canonical" href="{e(url)}">',
        *alts,
        f'<meta property="og:locale" content="{OG_LOCALE[LANG]}">',
        '<meta name="theme-color" content="#08090a">',
        '<meta name="robots" content="noindex">' if noindex else '<meta name="robots" content="index, follow, max-image-preview:large">',
        '<meta property="og:site_name" content="MUSQ">',
        f'<meta property="og:title" content="{e(title)}">',
        f'<meta property="og:description" content="{e(description)}">',
        f'<meta property="og:url" content="{e(url)}">',
        '<meta property="og:type" content="article">',
        f'<meta property="og:image" content="{e(ORIGIN + image)}">' if image else '',
        '<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">' if image else '',
        '<meta name="twitter:card" content="summary_large_image">',
        f'<meta name="apple-itunes-app" content="app-id={APP_ID}">' if APP_STORE else '',
        *ICON_LINKS,
        '<link rel="preconnect" href="https://script.google.com">',
        '<link rel="preconnect" href="https://script.googleusercontent.com" crossorigin>',
        f'<link rel="stylesheet" href="{GUIDE}assets/style.css?v={VERSION}">',
    ]
    if model:
        tags += [
            '<link rel="preconnect" href="https://cdn.jsdelivr.net" crossorigin>',
            f"<script>self.ModelViewerElement = {{ meshoptDecoderLocation: '{GUIDE}assets/meshopt_decoder.js' }};</script>",
            gpu_gate(),
        ]
    tags += [f'<script type="application/ld+json">{json.dumps(j, ensure_ascii=False)}</script>' for j in jsonld]
    tags += [f'<script defer src="{GUIDE}assets/app.js?v={VERSION}"></script>', '</head>', '<body>']
    return '\n'.join(t for t in tags if t)


def header():
    cta = (f'<a class="btn small" href="{e(APP_STORE)}">{T("Get the app")}</a>' if APP_STORE
           else '<a class="btn small" href="#waitlist">Join waitlist</a>')
    links = ''.join(f'<a href="{href}">{T(name)}</a>' for href, name in [
        (HUB + '#app', 'The app'), (LIBRARY, 'Exercises'), (PRE + P.FOUNDATIONS, 'Foundations'), (PRE + P.STRETCHES, 'Stretches')])
    return f'''<header class="site-head"><div class="wrap">
  <a class="brand" href="{HUB}" aria-label="{T('MUSQ exercise guide home')}"><img src="{GUIDE}assets/icon-64.png" alt="" width="30" height="30"><span class="wordmark" aria-hidden="true"></span></a>
  <nav class="site-nav" aria-label="{e(T('Main'))}">{links}{lang_switch()}<span class="social head-social">{social_links()}</span>{cta}</nav>
</div></header>
<nav class="sub-nav" aria-label="MUSQ"><div class="wrap">{links}</div></nav>'''


# Cloudflare Web Analytics: cookie-free page view counts (dashboard in the owner's
# Cloudflare account). Also pasted into support/, privacy.html and terms.html.
ANALYTICS = '<!-- Cloudflare Web Analytics --><script type=\'module\' src=\'https://static.cloudflareinsights.com/beacon.min.js\' data-cf-beacon=\'{"token": "762767673e1244c3a251162c6a4b8764"}\'></script><!-- End Cloudflare Web Analytics -->'

# MUSQ's social accounts: footer icons, and sameAs in the home page's Organization data.
SOCIAL = [
    ('YouTube', 'https://www.youtube.com/@musq-3dgymapp',
     '<path d="M21.6 7.2a2.5 2.5 0 0 0-1.8-1.8C18.2 5 12 5 12 5s-6.2 0-7.8.4A2.5 2.5 0 0 0 2.4 7.2C2 8.8 2 12 2 12s0 3.2.4 4.8a2.5 2.5 0 0 0 1.8 1.8C5.8 19 12 19 12 19s6.2 0 7.8-.4a2.5 2.5 0 0 0 1.8-1.8c.4-1.6.4-4.8.4-4.8s0-3.2-.4-4.8zM10 15V9l5.2 3L10 15z"/>'),
    ('TikTok', 'https://www.tiktok.com/@musclexs',
     '<path d="M16.6 2h-3.4v13.4c0 1.6-1.3 2.8-2.8 2.8a2.8 2.8 0 0 1-.8-5.5V9.2a6.3 6.3 0 1 0 7 6.2V8.6a8 8 0 0 0 4.4 1.4V6.6a4.5 4.5 0 0 1-4.4-4.6z"/>'),
    ('Instagram', 'https://www.instagram.com/musq3dgymapp/',
     '<path d="M12 7.3a4.7 4.7 0 1 0 0 9.4 4.7 4.7 0 0 0 0-9.4zm0 7.7a3 3 0 1 1 0-6 3 3 0 0 1 0 6zm4.9-8.9a1.1 1.1 0 1 0 0 2.2 1.1 1.1 0 0 0 0-2.2zM21.9 8c-.1-1.6-.4-3-1.6-4.2C19.1 2.6 17.6 2.2 16 2.1 14.4 2 9.6 2 8 2.1c-1.6.1-3 .4-4.2 1.6C2.6 4.9 2.2 6.4 2.1 8 2 9.6 2 14.4 2.1 16c.1 1.6.4 3 1.6 4.2 1.2 1.2 2.6 1.6 4.2 1.6 1.6.1 6.4.1 8 0 1.6-.1 3-.4 4.2-1.6 1.2-1.2 1.6-2.6 1.6-4.2.1-1.6.1-6.4 0-8zm-2.1 9.7a3.3 3.3 0 0 1-1.8 1.8c-1.3.5-4.3.4-5.7.4s-4.4.1-5.7-.4a3.3 3.3 0 0 1-1.8-1.8c-.5-1.3-.4-4.3-.4-5.7s-.1-4.4.4-5.7A3.3 3.3 0 0 1 6.3 4.5c1.3-.5 4.3-.4 5.7-.4s4.4-.1 5.7.4a3.3 3.3 0 0 1 1.8 1.8c.5 1.3.4 4.3.4 5.7s.1 4.4-.4 5.7z"/>'),
    ('Facebook', 'https://www.facebook.com/share/1JfEB2CoaX/',
     '<path d="M22 12a10 10 0 1 0-11.6 9.9v-7H7.9V12h2.5V9.8c0-2.5 1.5-3.9 3.8-3.9 1.1 0 2.2.2 2.2.2v2.5h-1.3c-1.2 0-1.6.8-1.6 1.6V12h2.8l-.4 2.9h-2.3v7A10 10 0 0 0 22 12z"/>'),
]


def social_links():
    def one(name, url, svg):
        label = e(T('MUSQ on {name}', name=name))
        return (f'<a class="s-{name.lower()}" href="{e(url)}" target="_blank" rel="noopener me" aria-label="{label}" title="{name}">'
                f'<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">{svg}</svg></a>')
    return ''.join(one(*s) for s in SOCIAL)


def lang_switch():
    """Menu of this page in every language."""
    pages = MENU or ALT
    if len(pages) < 2:
        return ''
    cur = ' aria-current="true"'
    links = ''.join(f'<a href="{e(v)}" hreflang="{HREFLANG.get(k, k)}" lang="{HREFLANG.get(k, k)}"{cur if k == LANG else ""}>'
                    f'<b>{k.upper()}</b> {LANG_NAMES[k]}</a>' for k, v in pages.items())
    return (f'<details class="lang"><summary aria-label="{LANG_NAMES[LANG]}">{LANG.upper()}</summary>'
            f'<div class="lang-menu">{links}</div></details>')


def footer():
    return f'''<footer class="site-foot"><div class="wrap">
  <div class="foot-top"><span class="wordmark" aria-hidden="true"></span><div class="social" aria-label="{T('Follow MUSQ')}"><span>{T('Follow MUSQ')}</span>{social_links()}</div></div>
  <nav aria-label="{e(T('Footer'))}"><a href="{HUB}">{T('3D exercise guide')}</a><a href="{LIBRARY}">{T('All exercises')}</a><a href="{PRE}{P.FOUNDATIONS}">{T('Foundations')}</a><a href="{PRE}{P.STRETCHES}">{T('Stretches')}</a><a href="/support/">{T('Support')}</a><a href="/privacy.html">{T('Privacy')}</a><a href="/terms.html">{T('Terms')}</a></nav>
  <p>{T('© 2026 MUSQ by Cuong Sam Manh. 3D models, animations and form content are the property of MUSQ and may not be reused or redistributed.')}</p>
</div></footer>
{ANALYTICS}
</body>
</html>
'''


# Lifts that open at another angle than in the app, where a post or the stack
# covers the lifter. capture/jobs.py shoots the posters from the same angles.
WEB_ORBIT = json.loads((HERE / 'web_orbit.json').read_text())


def orbit(x):
    return f'{WEB_ORBIT.get(x["slug"], round(-math.degrees(x["yaw"])))}deg 75deg auto'


def viewer(x, eager=False):
    poster = f'{GUIDE}{x["slug"]}/poster.webp'
    has_poster = (SITE / poster.lstrip('/')).exists()
    alt = e(T('3D model of the {name} with the worked muscles highlighted in orange', name=x['name'] if L else x['name'].lower()))
    attrs = [
        f'src="{GUIDE}{x["slug"]}/musq-{x["slug"]}.glb"',
        f'poster="{poster}"' if has_poster else '',
        f'alt="{alt}"',
        'camera-controls', 'touch-action="pan-y"', 'disable-zoom', 'autoplay',
        f'camera-orbit="{orbit(x)}"', 'max-camera-orbit="auto 98deg auto"',
        'interaction-prompt="none"', 'shadow-intensity="1"', 'shadow-softness="0.9"',
        'exposure="1.05"', 'environment-image="neutral"', 'tone-mapping="neutral"',
        'loading="eager"' if eager else 'loading="auto"',
    ]
    # Shown instead of the viewer where gpu_gate() holds it back (posters are 960 px squares).
    lazy = '' if eager else ' loading="lazy"'
    still = f'<img src="{poster}" alt="{alt}" width="960" height="960"{lazy}>' if has_poster else ''
    return f'''<div class="viewer">
  <model-viewer {" ".join(a for a in attrs if a)}></model-viewer>
  <div class="flat">{still}<button class="ctl" type="button" data-act="3d">{ICON["cube"]}{T('View in 3D')}</button></div>
  <span class="chip">{T('3D · drag to turn')}</span>
  <span class="wordmark mark" aria-hidden="true"></span>
  <div class="ctls">
    <button class="ctl" type="button" data-act="play" aria-pressed="false">{ICON["play"]}<span>{T('Pause')}</span></button>
    <button class="ctl" type="button" data-act="slow" aria-pressed="false">{ICON["slow"]}{dec("0.5")}×</button>
    <button class="ctl" type="button" data-act="reset" aria-label="{T('Reset view')}">{ICON["reset"]}</button>
    <span class="ctl legend">{T('Worked')}</span>
  </div>
  <div class="loading" aria-hidden="true"></div>
</div>'''


def join(uid):
    """The waitlist form, or the App Store button once the app is out."""
    if APP_STORE:
        return f'<a class="btn" href="{e(APP_STORE)}">{T("Download on the App Store")}</a>'
    return f'''<form class="wl-form" data-waitlist novalidate>
    <div class="wl-field">
      <label class="visually-hidden" for="{uid}-email">Email address</label>
      <input id="{uid}-email" type="email" name="email" placeholder="you@email.com" autocomplete="email" inputmode="email" required>
      <button class="btn" type="submit">Join the waitlist</button>
    </div>
    <input class="hp" type="text" name="website" tabindex="-1" autocomplete="off" aria-hidden="true">
    <p class="wl-count" data-count hidden></p>
    <p class="wl-msg" role="status" aria-live="polite"></p>
    <p class="wl-fine">One email when MUSQ launches. No spam, unsubscribe any time. <a href="/privacy.html#waitlist">Privacy</a></p>
  </form>'''


def sheet():
    """The dialog an exercise without a web guide opens: it's in the app."""
    return f'''<dialog class="sheet" id="app-sheet" aria-labelledby="sheet-title">
  <form method="dialog"><button class="sheet-close" aria-label="{T('Close')}">×</button></form>
  <p class="eyebrow"><span class="dot">●</span> {T('In the MUSQ app')}</p>
  <h2 id="sheet-title" data-sheet-name>{T('This exercise')}</h2>
  <p class="lead">{T('See it on the 3D lifter with the muscles it works, the form cues and the common mistakes. Get MUSQ on the App Store.')}</p>
  {join('sheet')}
</dialog>'''


def waitlist(app_count, heading=None, wide=False, body=None):
    heading = heading or T('Train every lift in 3D with MUSQ')
    body = body or T('{n} exercises in 3D, x-ray lessons, guided stretches and one page a day for your meals, steps and workouts. MUSQ is free to download on iPhone and iPad.', n=app_count)
    action = join('wl')
    return f'''<section class="waitlist{' wide' if wide else ''}" id="waitlist" aria-labelledby="wl-title">
  <div>
    <p class="eyebrow"><span class="dot">●</span> {T('Free on the App Store')}</p>
    <h2 id="wl-title" style="margin:10px 0 12px">{e(heading)}</h2>
    <p class="lead">{e(body)}</p>
  </div>
  {action}
</section>'''


def card(x):
    pic = f'{GUIDE}{x["slug"]}/card.webp'
    img = (f'<img src="{pic}" alt="{e(T("{name} 3D model", name=x["name"]))}" width="480" height="480" loading="lazy" decoding="async">'
           if (SITE / pic.lstrip('/')).exists() else '')
    return (f'<a class="card" href="{PG}{x["slug"]}/"><div class="pic">{img}</div>'
            f'<div class="meta"><strong>{e(x["name"])}</strong><span>{e(eq(x["equipment"]))} · {e(lv(x["level"]))}</span></div></a>')


# ---------------------------------------------------------------- pages

def exercise_page(x, rows, app_count):
    path = f'{PG}{x["slug"]}/'
    group = grp(x['group'])
    low = x['name'] if L else x['name'].lower()
    # page_copy may give a title built around what people search for.
    title = x.get('title') or T('{name}: Form Guide & Muscles Worked in 3D | MUSQ', name=x['name'])
    og = f'{GUIDE}{x["slug"]}/og.jpg'
    jsonld = [
        {'@context': 'https://schema.org', '@type': 'BreadcrumbList', 'itemListElement': [
            {'@type': 'ListItem', 'position': 1, 'name': T('3D Exercise Guide'), 'item': ORIGIN + HUB},
            {'@type': 'ListItem', 'position': 2, 'name': T('{group} exercises', group=inside(group) if L else group), 'item': ORIGIN + HUB + '#' + x['group']},
            {'@type': 'ListItem', 'position': 3, 'name': x['name'], 'item': ORIGIN + path}]},
        {'@context': 'https://schema.org', '@type': 'Article', 'headline': T('How to do the {name}', name=low), 'inLanguage': HREFLANG.get(LANG, LANG),
         'description': x['description'], 'image': [ORIGIN + og], 'datePublished': MOMENT(PUBLISHED), 'dateModified': MOMENT(MODIFIED),
         'author': {'@type': 'Organization', 'name': 'MUSQ', 'url': ORIGIN + HUB},
         'publisher': {'@type': 'Organization', 'name': 'MUSQ', 'logo': {'@type': 'ImageObject', 'url': ORIGIN + GUIDE + 'assets/icon-512.png'}},
         'mainEntityOfPage': ORIGIN + path},
        {'@context': 'https://schema.org', '@type': 'FAQPage', 'mainEntity': [
            {'@type': 'Question', 'name': q, 'acceptedAnswer': {'@type': 'Answer', 'text': a}} for q, a in x['faqs']]},
    ]
    muscles = '\n'.join(
        f'<li class="{m["rank"]}"><span class="name">{e(m["name"])}</span><span class="rank {m["rank"]}">{e(m["rank_label"])}</span>'
        f'<span class="bar" role="img" aria-label="{e(T("{name}: {rank}, about {pct}% activation", name=m["name"], rank=m["rank_label"], pct=round(m["fraction"] * 100)))}"><i style="width:{round(m["fraction"] * 100)}%"></i></span></li>'
        for m in x['muscles'])
    steps = '\n'.join(f'<li>{e(s)}</li>' for s in x['steps'])
    cues = '\n'.join(f'''<article class="cue">
  <h3>{e(c["title"])}</h3>
  <p>{e(c["intro"])}</p>
  <div class="rows">
    <div class="row why">{ICON["why"]}<p><b>{T('Why it matters')}</b>{e(c["why"])}</p></div>
    <div class="row bad">{ICON["bad"]}<p><b>{T('Common mistake')}</b>{e(c["mistake"])}</p></div>
    <div class="row good">{ICON["good"]}<p><b>{T('Do this instead')}</b>{e(c["correct"])}</p></div>
  </div>
</article>''' for c in x['cues'])
    faqs = '\n'.join(f'<details><summary>{e(q)}</summary><p>{e(a)}</p></details>' for q, a in x['faqs'])
    related = [r for r in rows if r['group'] == x['group'] and r['slug'] != x['slug']][:4]
    # Text links to two guides from every other group, so each page links across the site.
    others = [r for g in GROUPS if g != x['group'] for r in [r for r in rows if r['group'] == g][:2]]
    more_links = ' · '.join(f'<a href="{PG}{r["slug"]}/">{e(r["name"])}</a>' for r in others)
    prim = ', '.join(m['name'] for m in x['muscles'] if m['rank'] == 'primary') or (x['primary'] if L else nice(x['primary']))
    body = f'''{header()}
<main class="wrap">
  <nav class="crumbs" aria-label="{T('Breadcrumb')}"><a href="{HUB}">{T('3D exercise guide')}</a><span aria-hidden="true">/</span><a href="{HUB}#{x["group"]}">{group}</a><span aria-hidden="true">/</span><span aria-current="page">{e(x["name"])}</span></nav>
  <div class="ex-grid">
    <div class="ex-stage">
      {viewer(x, eager=True)}
      <p class="viewer-note">{T('Orange = the muscles this lift works. The same 3D lifter you train with in the MUSQ app.')}</p>
    </div>
    <article>
      <div class="ex-head">
        <p class="eyebrow">{group} · {e(eq(x["equipment"]))} · {e(lv(x["level"]))}</p>
        <h1>{e(x["name"])}</h1>
        <p class="lead">{e(x["intro"])}</p>
      </div>
      <dl class="facts">
        <div class="wide"><dt>{T('Primary muscles')}</dt><dd>{e(prim)}</dd></div>
        <div><dt>{T('Equipment')}</dt><dd>{e(eq(x["equipment"]))}</dd></div>
        <div><dt>{T('Level')}</dt><dd>{e(lv(x["level"]))}</dd></div>
        <div><dt>{T('Sets × reps')}</dt><dd>{e(x["sets"])}</dd></div>
        <div><dt>{T('Rest')}</dt><dd>{e(x["rest"])}</dd></div>
      </dl>
      {P.base_link(x)}
      <section class="section" aria-labelledby="muscles">
        <h2 id="muscles">{T('Muscles worked')}</h2>
        <p class="sub">{T('Estimated activation, matching the orange paint on the 3D model.')}</p>
        <ul class="muscles">{muscles}</ul>
      </section>
      <section class="section" aria-labelledby="how">
        <h2 id="how">{e(T('How to do the {name}', name=low))}</h2>
        <ol class="steps">{steps}</ol>
      </section>
      <section class="section" aria-labelledby="form">
        <h2 id="form">{T('Form cues and common mistakes')}</h2>
        <p class="sub">{T('The same coaching points MUSQ shows on the lifter in the app.')}</p>
        <div class="cues">{cues}</div>
      </section>
      {P.after(x)}
      {waitlist(app_count)}
      <section class="section faq" aria-labelledby="faq">
        <h2 id="faq">{e(T('{name} FAQ', name=x['name']))}</h2>
        {faqs}
      </section>
    </article>
  </div>
  {P.strip(app_count)}
  <section class="section" aria-labelledby="more">
    <div class="group-head"><h2 id="more">{T('More {group} exercises', group=inside(group))}</h2><a href="{HUB}#{x["group"]}" class="btn small ghost">{T('All {group}', group=inside(group))}</a></div>
    <div class="cards">{"".join(card(r) for r in related)}</div>
    <p class="lib-more">{T('More 3D form guides:')} {more_links}</p>
    <p class="lib-more"><a href="{LIBRARY}">{T('Browse all {n} exercises in the app →', n=app_count)}</a></p>
  </section>
</main>
{footer()}'''
    return head(title, x['description'], path, og, jsonld, model=True) + '\n' + body


SHORT = {'chest': 'Chest', 'back': 'Back', 'shoulders': 'Shoulders', 'biceps': 'Biceps', 'triceps': 'Triceps',
         'forearms': 'Forearms', 'abs': 'Abs', 'obliques': 'Obliques', 'quads': 'Quads', 'glutes': 'Glutes & hips',
         'hamstrings': 'Hamstrings', 'calves': 'Calves & shins'}


def section_links(sections, base=''):
    return ''.join(f'<a href="{base}#{sid}">{(L.SHORT if L else SHORT)[sid]} <span>{len(sections[sid])}</span></a>' for sid, *_ in SECTIONS)


def library_page(sections, app_count):
    path = LIBRARY
    title = T('Gym Exercise List by Muscle Group: {n} Exercises | MUSQ', n=app_count)
    desc = T('All {n} exercises in the MUSQ app by muscle and equipment: chest, back, shoulders, arms, abs and legs, each on a 3D lifter. Free 3D guides for {g} lifts.',
             n=app_count, g=sum(1 for items in sections.values() for it in items if it['slug']))
    jsonld = [
        {'@context': 'https://schema.org', '@type': 'CollectionPage', 'name': T('MUSQ exercise library'),
         'description': desc, 'url': ORIGIN + path, 'publisher': {'@type': 'Organization', 'name': 'MUSQ'}},
        {'@context': 'https://schema.org', '@type': 'BreadcrumbList', 'itemListElement': [
            {'@type': 'ListItem', 'position': 1, 'name': T('3D Exercise Guide'), 'item': ORIGIN + HUB},
            {'@type': 'ListItem', 'position': 2, 'name': T('Exercise library'), 'item': ORIGIN + path}]},
    ]
    groups = ''
    for sid, heading, *_ in SECTIONS:
        items = ''
        for it in sections[sid]:
            meta = f'{eq(it["equipment"]) if L else equip_label(it["equipment"])} · {lv(it["level"])}'
            # What people call the lift in their language: the page title up to its first break.
            local = re.split(r'[:：|｜(（]', L.copy()[it['name']]['title'])[0].strip() + ' ' if L and it['slug'] else ''
            typed = search_words.words(it['name'], sid, LANG)  # hidden: Kniebeugen, sentadilla, 深蹲 …
            data = (f'data-search="{e((it["name"] + " " + local + it["equipment"] + " " + typed).lower())}" '
                    f'data-equip="{EQUIP_FAMILY.get(it["equipment"], "other")}"')
            inner = f'<span class="nm">{e(it["name"])}</span><span class="mt">{e(meta)}</span>'
            if it['slug']:
                items += (f'<li class="lib-row guide" {data}><a href="{PG}{it["slug"]}/">{inner}'
                          f'<span class="tag guide">{T("3D guide")}</span></a></li>\n')
            else:
                items += (f'<li class="lib-row" {data}><button type="button" data-in-app="{e(it["name"])}">{inner}'
                          f'<span class="tag">{ICON["lock"]}{T("In app")}</span></button></li>\n')
        groups += f'''<section class="lib-group" id="{sid}" aria-labelledby="h-{sid}">
  <div class="group-head"><h2 id="h-{sid}">{L.SECTION_HEADINGS[sid] if L else heading}</h2><span><b data-n>{len(sections[sid])}</b> {T('exercises')}</span></div>
  <ul class="lib-list">
{items}  </ul>
</section>
'''
    equip = [('all', 'All'), ('barbell', 'Barbell'), ('dumbbell', 'Dumbbell'), ('cable', 'Cable'), ('machine', 'Machine'),
             ('bodyweight', 'Bodyweight'), ('kettlebell', 'Kettlebell'), ('other', 'Other')]
    chips = ''.join(f'<button type="button" data-equip="{k}" aria-pressed="{str(k == "all").lower()}">{L.EQUIP_CHIPS[v] if L else v}</button>' for k, v in equip)
    guides = sum(1 for items in sections.values() for it in items if it['slug'])
    body = f'''{header()}
<main class="wrap">
  <nav class="crumbs" aria-label="{T('Breadcrumb')}"><a href="{HUB}">{T('3D exercise guide')}</a><span aria-hidden="true">/</span><span aria-current="page">{T('Exercise library')}</span></nav>
  <div class="ex-head" style="max-width:760px">
    <p class="eyebrow"><span class="dot">●</span> {T('MUSQ · {n} exercises in 3D', n=app_count)}</p>
    <h1>{T('Gym exercise list by muscle group')}</h1>
    <p class="lead">{T('Every exercise in the MUSQ app, sorted by the muscle it trains. {g} have free 3D form guides on this site; the rest are in the app with their 3D lifter, the muscles they work and their form cues.', g=guides)}</p>
  </div>
  <nav class="chips jump wrapchips" aria-label="{T('Muscle groups')}">{section_links(sections)}</nav>
  <div class="lib-tools" data-library>
    <label class="lib-search">{ICON["search"]}<span class="visually-hidden">{T('Search exercises')}</span><input type="search" placeholder="{T('Search {n} exercises', n=app_count)}" autocomplete="off" enterkeyhint="search"></label>
    <div class="chips" role="group" aria-label="{e(T('Equipment'))}">{chips}</div>
  </div>
  {groups}
  <p class="lib-empty" hidden>{T('No exercise matches. Try another name or equipment.')}</p>
  {waitlist(app_count, heading=T('All {n} exercises, in 3D, in your pocket', n=app_count), wide=True)}
</main>
{sheet()}
{footer()}'''
    return head(title, desc, path, GUIDE + 'assets/og-guide.jpg', jsonld) + '\n' + body


def hub_page(rows, app_count, sections):
    path = HUB
    hero = next(r for r in rows if r['slug'] == P.HERO)
    stretches = P.counts()[1]
    title = T('3D Exercise Guide: Proper Form for Every Muscle Group | MUSQ')
    desc = T('MUSQ is a free iPhone app with {n} gym exercises on a 3D lifter, x-ray lessons, stretches and a daily plan. Try {g} free 3D form guides here.', n=app_count, g=len(rows))
    jsonld = [
        {'@context': 'https://schema.org', '@type': 'CollectionPage', 'name': T('3D Exercise Guide'), 'description': desc, 'inLanguage': HREFLANG.get(LANG, LANG),
         'url': ORIGIN + path, 'publisher': {'@type': 'Organization', 'name': 'MUSQ'},
         'mainEntity': {'@type': 'ItemList', 'itemListElement': [
             {'@type': 'ListItem', 'position': i + 1, 'url': ORIGIN + PG + r['slug'] + '/', 'name': r['name']}
             for i, r in enumerate(rows)]}},
        {'@context': 'https://schema.org', '@type': 'Organization', 'name': 'MUSQ', 'url': ORIGIN + HUB,
         'logo': ORIGIN + GUIDE + 'assets/icon-512.png', 'sameAs': [url for _, url, _ in SOCIAL] + [APP_STORE]},
        {'@context': 'https://schema.org', '@type': 'MobileApplication', 'name': 'MUSQ', 'operatingSystem': 'iOS', 'applicationCategory': 'HealthApplication',
         'description': desc, 'url': ORIGIN + path, 'installUrl': APP_STORE, 'image': ORIGIN + GUIDE + 'assets/icon-512.png',
         'screenshot': [f'{ORIGIN}{GUIDE}assets/app/{LANG}-{name}.webp' for name in ('lift', 'lesson', 'stretch', 'today')],
         'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'USD'}},
    ]
    groups = ''
    for key in GROUPS:
        label = grp(key)
        items = [r for r in rows if r['group'] == key]
        groups += f'''<section class="section" id="{key}" aria-labelledby="g-{key}">
  <div class="group-head"><h3 id="g-{key}">{label}</h3><span>{len(items)} {T('exercises')}</span></div>
  <div class="cards">{"".join(card(r) for r in items)}</div>
</section>'''
    arrow = lambda s: T(s).replace(' →', '\u00a0→')
    hero_cta = (f'<a class="btn" href="{e(APP_STORE)}">{T("Download on the App Store")}</a>' if APP_STORE
                else '<a class="btn" href="#waitlist">Join the waitlist</a>')
    body = f'''{header()}
<main class="wrap">
  <section class="hero">
    <div>
      <p class="eyebrow"><span class="dot">●</span> {T('MUSQ for iPhone and iPad')}</p>
      <h1 style="margin-top:14px">{T('Learn every lift <em>in 3D.</em>')}</h1>
      <p class="lead">{T('MUSQ puts {n} exercises on a 3D lifter you can turn, teaches the basic moves in x-ray, and keeps your meals, steps and workouts on one page a day. Free to download.', n=app_count)}</p>
      <div class="cta">{hero_cta}<a class="btn ghost" href="#app">{T('See what’s inside')}</a></div>
      <div class="stats"><a href="{LIBRARY}"><strong>{app_count}</strong><span>{arrow('exercises in 3D →')}</span></a><a href="{PRE}{P.FOUNDATIONS}"><strong>10</strong><span>{arrow('basic moves in x-ray →')}</span></a><a href="{PRE}{P.STRETCHES}"><strong>{stretches}</strong><span>{arrow('stretches and warm-ups →')}</span></a></div>
    </div>
    <div class="hero-phone">{P.live_phone(hero)}<p class="viewer-note">{T('Drag the lifter to turn it.')} <a href="{PG}{hero["slug"]}/">{e(T('{name} form guide →', name=hero['name']))}</a></p></div>
  </section>
  {P.tour(app_count)}
  <section class="section guides" id="guides" aria-labelledby="guides-title">
    <h2 id="guides-title">{T('Free 3D form guides')}</h2>
    <p class="sub">{T('{n} key exercises, right here on the web: turn the lifter, slow the rep down and see exactly which muscles do the work.', n=len(rows))}</p>
  </section>
  {groups}
  <section class="section" aria-labelledby="lib-title">
    <div class="group-head"><h2 id="lib-title">{T('The full library: {n} exercises', n=app_count)}</h2><a class="btn small ghost" href="{LIBRARY}">{T('Browse all')}</a></div>
    <p class="sub">{T('Every exercise in the MUSQ app, by the muscle it trains. {g} have free 3D guides here; the rest are in the app.', g=len(rows))}</p>
    <nav class="chips wrapchips" aria-label="{T('Exercise library by muscle')}">{section_links(sections, LIBRARY)}</nav>
  </section>
  {waitlist(app_count, heading=None if APP_STORE else 'Be first to train with MUSQ', wide=True)}
</main>
{footer()}'''
    return head(title, desc, path, GUIDE + 'assets/og-guide.jpg', jsonld, model=True) + '\n' + body


def owner_page():
    body = f'''{header()}
<main class="wrap" style="padding-top:48px;max-width:640px">
  <p class="eyebrow">Owner</p>
  <h1 style="font-size:40px;margin:10px 0 18px">MUSQ waitlist</h1>
  <p class="wl-count" data-count hidden></p>
  <p class="lead" style="margin:18px 0 22px">The public pages show only the number. The emails are in the Google Sheet, which only the owner's Google account can open.</p>
  <a class="btn" href="{e(SHEET)}" target="_blank" rel="noopener">Open the email list</a>
  <label style="display:flex;gap:10px;align-items:center;margin-top:28px;color:var(--text-2)"><input type="checkbox" data-owner-switch> Show a “View emails” link next to the count on this device</label>
</main>
{footer()}'''
    return head('MUSQ waitlist (owner)', 'Owner view of the MUSQ waitlist.', '/waitlist/', '', [], noindex=True) + '\n' + body


def icons():
    """Favicons and the header logo from the app icon.

    Google Search shows the home page's favicon and wants it larger than
    48 px, so the pages offer /favicon.ico (16-48 px) and a 192 px PNG."""
    from PIL import Image
    src = Image.open(REPO / 'GymWorkout/Assets.xcassets/AppIcon.appiconset/1024.png').convert('RGB')
    for size in (32, 64, 180, 192, 512):
        out = SITE / f'exercises/assets/icon-{size}.png'
        if not out.exists():
            src.resize((size, size), Image.LANCZOS).save(out, optimize=True)
    ico = SITE / 'favicon.ico'
    if not ico.exists():
        src.resize((256, 256), Image.LANCZOS).save(ico, sizes=[(16, 16), (32, 32), (48, 48)])


def moved(path):
    """A page that sends visitors and search engines on to path."""
    name = e(T('3D Exercise Guide'))
    return f'''<!doctype html>
<html lang="{HREFLANG.get(LANG, LANG)}">
<head>
<meta charset="utf-8">
<title>{name} | MUSQ</title>
<link rel="canonical" href="{e(ORIGIN + path)}">
<meta http-equiv="refresh" content="0; url={e(path)}">
<script>location.replace({json.dumps(path)} + location.hash)</script>
</head>
<body><p>{name}{colon()}<a href="{e(path)}">{e((ORIGIN + path)[8:])}</a></p></body>
</html>
'''


def write(rel, text):
    p = SITE / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    if rel[:3] in ('ja/', 'zh/'):
        text = phrases.mark(text, rel[:2])
    p.write_text(text)


def loc_rows(rows, mod):
    """The guide rows in another language: its page copy, muscles and cues."""
    copy = mod.copy()
    out = []
    for x in rows:
        y = dict(x, **copy[x['name']])
        y['muscles'] = [dict(m, name=mod.content(m['name']), rank_label=mod.RANK[m['rank']]) for m in x['muscles']]
        own = {en: t[mod.__name__[-2:]] for en, t in TITLES.get(x['name'], {}).items() if mod.__name__[-2:] in t}
        y['cues'] = [{k: own.get(v) or mod.content(v, CUE_REV) if v else v for k, v in c.items()} for c in x['cues']]
        out.append(y)
    return out


def changed(path):
    """The day a page last changed; the hand-written ones have their own commits in the site's repo."""
    if path not in HAND_WRITTEN:
        return MODIFIED
    return subprocess.run(['git', '-C', str(SITE), 'log', '-1', '--format=%cs', '--', HAND_WRITTEN[path]],
                          capture_output=True, text=True).stdout.strip() or MODIFIED


def sitemap_row(path):
    video = ''
    if path in VIDEOS:
        still, title, about, film, seconds = VIDEOS[path]
        video = (f'<video:video><video:thumbnail_loc>{still}</video:thumbnail_loc><video:title>{e(title)}</video:title>'
                 f'<video:description>{e(about)}</video:description><video:content_loc>{film}</video:content_loc>'
                 f'<video:duration>{seconds}</video:duration><video:publication_date>{FILMED}</video:publication_date></video:video>')
    return f'  <url><loc>{ORIGIN}{path}</loc><lastmod>{changed(path)}</lastmod>{video}</url>\n'


def sitemaps(urls, langs):
    """sitemap.xml names one sitemap per language: Search Console then counts what is indexed language by language."""
    head, space = '<?xml version="1.0" encoding="UTF-8"?>\n', 'xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"'
    of = lambda url: next((k for k in langs if url.startswith(f'/{k}/')), 'en')
    rows = ''
    for k in langs:
        own = [u for u in urls if of(u) == k]
        write(f'sitemap-{k}.xml', f'{head}<urlset {space} xmlns:video="http://www.google.com/schemas/sitemap-video/1.1">\n'
              + ''.join(map(sitemap_row, own)) + '</urlset>\n')
        rows += f'  <sitemap><loc>{ORIGIN}/sitemap-{k}.xml</loc><lastmod>{max(map(changed, own))}</lastmod></sitemap>\n'
    write('sitemap.xml', f'{head}<sitemapindex {space}>\n{rows}</sitemapindex>\n')


def main():
    global ALT, MENU
    rows = app_data()
    for x in rows:
        for m in x['muscles']:
            m['rank_label'] = m['rank']
    sections, app_count = library(rows)
    icons()
    pages = []
    langs = ['en', *LANGS]
    alt = lambda path: {k: lang_path(k, path) for k in langs}
    for lang in langs:
        set_lang(lang)
        rs = loc_rows(rows, L) if L else rows
        pre = '' if lang == 'en' else f'{lang}/'
        for x in rs:
            ALT = alt(f'{GUIDE}{x["slug"]}/')
            write(f'{pre}exercises/{x["slug"]}/index.html', exercise_page(x, rs, app_count))
        ALT = alt('/')
        write(f'{pre}index.html', hub_page(rs, app_count, sections))
        ALT = alt(GUIDE + 'library/')
        write(f'{pre}exercises/library/index.html', library_page(sections, app_count))
        pages += [HUB, LIBRARY, PRE + P.FOUNDATIONS, PRE + P.STRETCHES] + [f'{PG}{r["slug"]}/' for r in rs]

        def put(path, page, *args):
            """Writes a page of pages.py that every language has; path without the language."""
            global ALT
            ALT = alt(path)
            write(f'{pre}{path[1:]}index.html', page(*args))
            if PRE + path not in pages:
                pages.append(PRE + path)
        put(P.FOUNDATIONS, P.foundations_page, rs, app_count)
        for m in P.C.moves(LIVE_REV):
            put(f'{P.FOUNDATIONS}{m["slug"]}/', P.lesson_page, m, rs, app_count)
        put(P.STRETCHES, P.stretches_page, app_count)
        zones, _ = P.catalog()
        for z in zones:
            put(P.zone_path(z)[len(PRE):], P.zone_page, z, rs, app_count)
        if lang == 'en':
            slugs = {P.zone_path(z) for z in zones}
            for z, s in ((z, s) for z in zones for s in zones[z] if P.has_page(s)):
                path = P.stretch_path(s)
                assert path not in slugs, path
                slugs.add(path)
                ALT = {'en': path}
                MENU = {k: path if k == 'en' else f'{lang_path(k, P.zone_path(z))}#{s["id"]}' for k in langs}
                write(f'{path[1:]}index.html', P.stretch_page(z, s, rs, app_count))
                pages.append(path)
            MENU = {}
        write(f'{pre}exercises/index.html', moved(HUB))
    set_lang('en')
    ALT = {'en': '/waitlist/'}
    write('waitlist/index.html', owner_page())
    if MISSING:
        print('NO TRANSLATION FOR', sorted(MISSING))
    if P.page_text.WAITING:
        print('STILL IN ENGLISH', sorted(P.page_text.WAITING))
    print('library', {sid: len(items) for sid, items in sections.items()})
    urls = pages[:4] + [*HAND_WRITTEN] + pages[4:]
    sitemaps(urls, langs)
    write('robots.txt', f'User-agent: *\nAllow: /\n\nSitemap: {ORIGIN}/sitemap.xml\n')
    print('built', len(urls), 'pages,', app_count, 'exercises in the live app')


if __name__ == '__main__':
    main()
