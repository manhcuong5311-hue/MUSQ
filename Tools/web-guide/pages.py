"""The app on the website: the home page's phones, the x-ray lessons and the stretches.

    /foundations/              the ten moves, and one page for each
    /stretches/                every stretch, one page for each muscle group and, in English, one for each stretch

build_site.py sets B to itself and calls these with the page language already
chosen, so B.T(), B.LANG and the paths are the page's own. The lines, cues and
muscles come from the app: the course and the stretch catalog (course.py) with
their translations (app_strings.py), and the headlines the owner approved for
the App Store pictures (Tools/store-screenshots/words). What the web says on
top is in page_text/. Films: lessons/ and stretches/.

Numbers follow the app version people can download (B.LIVE_REV); the films,
stretches and screens show the newest one (B.WEB_REV).
"""
import functools
import json
import re
from pathlib import Path

import app_strings as A
import course as C
import page_text
from page_text.stretch_steps import STEPS

B = None  # build_site, set by it
HERE = Path(__file__).resolve().parent
WORDS = C.REPO / 'Tools/store-screenshots/words'
FOUNDATIONS, STRETCHES = '/foundations/', '/stretches/'


def app_line(s, app):
    """A line of the app in the page language. A few have words of the site's own (NAMES in page_text/<lang>.py):
    in German a Lunge is a lung."""
    if not B.L:
        return s
    return getattr(page_text.text(B.LANG), 'NAMES', {}).get(s) or app(B.LANG).get(s, s)


def F(s):
    """A line of the x-ray course."""
    return app_line(s, A.lessons)


def I(s):
    """A string of the app's interface (stretch cues and muscles too)."""
    return app_line(s, A.interface)


def own(kind):
    """The web's own words in the page language: LESSONS or ZONES."""
    return getattr(page_text.text(B.LANG), kind)


def counts():
    """What a new download has today: base-move exercises and stretches."""
    return C.covered(B.LIVE_REV), sum(map(len, C.stretches(B.LIVE_REV).values()))


@functools.lru_cache(None)
def store_words(lang):
    return json.loads((WORDS / f'{A.FOLDER.get(lang, lang)}.json').read_text())['pictures']


def words(name, app_count):
    """An approved headline (two lines) and its sentence, with today's numbers."""
    w = store_words(B.LANG)[name]
    sub = ('' if B.LANG in ('ja', 'zh') else ' ').join(w['sub'])
    covered, stretches = counts()
    for old, new in (('486', app_count), ('286', covered), ('58', stretches)):
        sub = re.sub(rf'(?<!\d){old}(?!\d)', str(new), sub)
    return w['line1'], w['line2'], sub.replace('MUSQ Pro', 'MUSQ\u00a0Pro')


def media(page, name):
    return f'{page}media/{name}'


# ---------------------------------------------------------------- the phone

def phone(inner, cls=''):
    return f'<div class="device{cls and " " + cls}"><div class="screen">{inner}</div></div>'


def shot(name, title, eager=False):
    alt = B.T('MUSQ on iPhone: {what}', what=title)
    load = 'fetchpriority="high"' if eager else 'loading="lazy" decoding="async"'
    return f'<img class="shot" src="{B.GUIDE}assets/app/{B.LANG}-{name}.webp" alt="{B.e(alt)}" width="620" height="1348" {load}>'


# The moving part of a screen, laid over its picture: screen -> (film, left, top, width, height) in % of the screen.
STAGE_FILMS = {
    'stretch': ('app-stretch', 2.488, 14.035, 95.025, 54.882),
}


def app_phone(name, title, cls=''):
    film = ''
    if name in STAGE_FILMS:
        stem, x, y, w, h = STAGE_FILMS[name]
        film = (f'<video class="stage-film {name}" src="{B.GUIDE}assets/app/{stem}.mp4" muted loop playsinline preload="none" data-inview '
                f'aria-hidden="true" tabindex="-1" style="left:{x}%;top:{y}%;width:{w}%;height:{h}%"></video>')
    return phone(shot(name, title) + film, cls)


# The hero's phone: the app's own lift screen, and over its stage a lifter you can turn, with the app's labels riding
# on the joints. The camera matches the app's framing of the lift; hero_points.json holds the labels' points on the
# web model ("data-surface", found with capture/hero_points.js).
HERO = 'back-squat'
HERO_VIEW = 'camera-orbit="57.3deg 82deg 4.95m" camera-target="0.02m 0.93m 0.07m" field-of-view="19.7deg"'
HERO_POINTS = json.loads((HERE / 'hero_points.json').read_text())
# The web models are near black; on the app's stage the lifter wears its Charcoal (ModelLook) and stands on no plinth.
HERO_SKIN = 'FF_Highlight_Adductors_L'
STAGE = 'left:2.488%;top:13.692%;width:95.025%;height:74.333%'


def annotations(name):
    """The labels the app pins on a lift: (cue id, text, x, y, side the label sits on)."""
    src = C.at(B.WEB_REV, C.LIBRARY)
    var = re.search(r'^\s*"' + re.escape(name) + r'":\s*(\w+Content),?\s*$', src, re.M).group(1)
    text = C._call(src, src.index('(', src.index(f'static let {var} ')))
    out = []
    for m in re.finditer(r'CueAnnotation\(', text):
        a = C._call(text, m.end() - 1)
        x, y = re.search(r'CGPoint\(x: ([\d.]+), y: ([\d.]+)\)', a).groups()
        out.append((re.search(r'cueID: "([^"]+)"', a).group(1), re.search(r'label: "([^"]+)"', a).group(1), float(x), float(y),
                    'trailing' if 'labelSide: .trailing' in a else 'leading'))
    return out


def live_phone(x):
    T, e = B.T, B.e
    dots = tips = ''
    for cue, label, px, py, side in annotations(x['name']):
        dots += f'<span class="pin" slot="hotspot-{cue}" data-surface="{HERO_POINTS[cue]}"></span>'
        tips += f'<span class="tip {side}" data-pin="{cue}" data-x="{px}" data-y="{py}">{e(B.L.content(label) if B.L else label)}</span>'
    rows = ''
    for rank, word in (('primary', 'PRIMARY'), ('secondary', 'SECONDARY')):
        names = ' · '.join(m['name'] for m in x['muscles'] if m['rank'] == rank)
        rows += f'<span class="{rank}"><b>{e(names)}</b> {e(I(word))}</span>' if names else ''
    low = x['name'] if B.L else x['name'].lower()
    alt = e(T('3D model of the {name} with the worked muscles highlighted in orange', name=low))
    stage = f'''<div class="viewer stage" style="{STAGE}">
      <model-viewer src="{B.GUIDE}{x["slug"]}/musq-{x["slug"]}.glb" alt="{alt}" camera-controls touch-action="pan-y" disable-zoom disable-pan autoplay {HERO_VIEW} max-camera-orbit="auto 98deg auto" interaction-prompt="none" shadow-intensity="0" exposure="1.05" environment-image="neutral" tone-mapping="neutral" loading="eager" data-skin="{HERO_SKIN}">{dots}</model-viewer>
      <svg class="leaders" aria-hidden="true"></svg><div class="tips" aria-hidden="true">{tips}</div>
      <div class="ui-legend" aria-hidden="true">{rows}</div>
      <button class="ui-eye" type="button" data-act="tips" aria-pressed="true" aria-label="{e(T('Show or hide the key tips'))}">{EYE}</button>
      <div class="flat"><button class="ctl" type="button" data-act="3d">{B.ICON["cube"]}{T('View in 3D')}</button></div>
      <div class="loading" aria-hidden="true"></div>
    </div>'''
    return phone(shot('lift', x['name'], eager=True) + stage, 'live')


EYE = '<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2.2 10S5 4.8 10 4.8 17.8 10 17.8 10 15 15.2 10 15.2 2.2 10 2.2 10z"/><circle cx="10" cy="10" r="2.3"/></svg>'


# ---------------------------------------------------------------- the home page: the app in phones

# Screen, the card's size, how much of the phone shows (None: hung from the top, its bottom in view), its page, the link's words.
CARDS = [
    ('lesson', 'half', FOUNDATIONS, 'Watch the ten moves'),
    ('stretch', 'half', STRETCHES, 'See all the stretches'),
    ('today', 'third', None, None),
    ('player', 'third hang', None, None),
    ('progress', 'third', None, None),
    ('scan', 'third', None, None),
    ('coach', 'third', None, None),
    ('xray', 'third', None, None),
]


def line(a, b):
    """A headline's two lines as one."""
    return a + ('' if B.LANG in ('ja', 'zh') else ' ') + b


def app_card(name, size, page, link, app_count, level='h3'):
    e = B.e
    a, b, sub = words(name, app_count)
    button = f'<a class="btn small" href="{B.PRE}{page}">{e(B.T(link))}</a>' if page else ''
    return f'''
    <article class="app-card {size}" id="app-{name}">
      <div class="app-words"><{level}>{e(a)} <em>{e(b)}</em></{level}><p>{e(sub)}</p>{button}</div>
      <div class="app-stand">{app_phone(name, line(a, b))}</div>
    </article>'''


def tour(app_count):
    T, e = B.T, B.e
    cards = ''.join(app_card(*c, app_count) for c in CARDS)
    a, b, sub = words('food', app_count)
    more = [('ghost', T('Mistakes drawn on the lifter'), T('Yellow limbs show the common mistake right next to the correct form. With MUSQ Premium.')),
            ('plan', T('Recovery and a weekly plan'), T('Log your sets, see which muscles have recovered and get a plan built around the days you train.')),
            ('plate', line(a, b), sub),
            ('friends', T('Train with friends'), I('See when friends train, cheer them on and keep a streak together.')),
            ('health', 'Apple Health', T('MUSQ reads your steps, sleep and workouts if you allow it, and never writes to Apple Health.'))]
    # Until Apple releases the version in the pictures, say so.
    coming = '' if B.LIVE_REV == B.WEB_REV else f'<p class="fine">{T("The pictures show version {v}, which is on its way to the App Store.", v=B.WEB_VERSION)}</p>'
    langs = C.languages(B.LIVE_REV)
    if len(langs) > 2:
        more.append(('globe', T('In {n} languages', n=len(langs)), ', '.join(langs) + '. ' + T('Exercise names stay in English.')))
    extra = ''.join(f'<div class="feature"><span class="ico">{ICON.get(i) or B.ICON[i]}</span><h3>{e(t)}</h3><p>{e(d)}</p></div>' for i, t, d in more)
    return f'''<section class="tour" id="app" aria-labelledby="app-title">
  <div class="demos-head">
    <p class="eyebrow"><span class="dot">●</span> {T('Inside the app')}</p>
    <h2 id="app-title">{T('See it the way MUSQ shows it')}</h2>
    <p class="lead">{T('Real screens from MUSQ on iPhone. Every exercise, the Foundations course, your plan and your log are free. What needs Premium or Pro says so.')}</p>{coming}
  </div>
  <div class="app-grid">{cards}
  </div>
  <div class="features app-more">{extra}</div>
</section>'''


def strip(app_count):
    """On an exercise page: three more things the app does, in phones."""
    cards = ''.join(app_card(n, 'third', page, link, app_count)
                    for n, page, link in (('lesson', FOUNDATIONS, 'Watch the ten moves'), ('stretch', STRETCHES, 'See all the stretches'), ('today', '/#app', 'See the whole app')))
    return f'''<section class="tour strip" aria-labelledby="app-title">
  <div class="demos-head"><p class="eyebrow"><span class="dot">●</span> {B.T('Inside the app')}</p><h2 id="app-title">{B.T('More than exercises')}</h2></div>
  <div class="app-grid">{cards}
  </div>
</section>'''


ICON = {
    'plate': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" aria-hidden="true"><path d="M6 3.5v6a2 2 0 0 0 4 0v-6M8 3.5V20.5M17 3.5c-2 1.2-3 3.4-3 6.2 0 1.6 1 2.8 3 2.8zm0 0v17"/></svg>',
    'friends': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" aria-hidden="true"><circle cx="9" cy="8" r="3.3"/><path d="M3 19c.5-3.4 2.9-5.3 6-5.3s5.500 1.900 6 5.300M15.500 5.200a3 3 0 0 1 0 5.700M17.500 14.200c2 .700 3.200 2.400 3.500 4.800"/></svg>',
    'health': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 20S4 15.300 4 9.300A4.300 4.300 0 0 1 12 7a4.300 4.300 0 0 1 8 2.300C20 15.300 12 20 12 20z"/><path d="M7.500 11.500h2l1.500-2.500 2 4.500 1.300-2h2.200"/></svg>',
    'globe': '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true"><circle cx="12" cy="12" r="8.500"/><path d="M3.500 12h17M12 3.500c2.400 2.500 3.600 5.300 3.600 8.500s-1.200 6-3.600 8.500c-2.400-2.500-3.600-5.300-3.600-8.500s1.200-6 3.600-8.500z"/></svg>',
}


# ---------------------------------------------------------------- /foundations/

PLAY = ('<svg class="is-play" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M8 5.2v13.6a.8.8 0 0 0 1.2.7l11-6.8a.8.8 0 0 0 0-1.4l-11-6.8a.8.8 0 0 0-1.2.7z"/></svg>'
        '<svg class="is-pause" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="6" y="5" width="4.4" height="14" rx="1.4"/><rect x="13.6" y="5" width="4.4" height="14" rx="1.4"/></svg>')
VERDICT = {'right': 'RIGHT', 'wrong': 'WRONG', 'real': 'REAL LIFT'}


def film(slug, title, parts, eager=False):
    """One silent film for every language: the words are beside it."""
    alt = B.T('X-ray view of the body: {name}', name=title)
    segs = ''.join(f'<i class="{p["type"]}" style="flex:{p["end"] - p["start"]:.2f}"><b></b></i>' for p in parts)
    return f'''<div class="film" data-film="{slug}">
      <img src="{media(FOUNDATIONS, slug)}.webp" alt="{B.e(alt)}" width="640" height="800"{'' if eager else ' loading="lazy"'} decoding="async">
      <video src="{media(FOUNDATIONS, slug)}.mp4" muted loop playsinline preload="none" tabindex="-1" aria-hidden="true"></video>
      <span class="verdict" data-verdict hidden></span>
      <button class="film-btn" type="button" aria-label="{B.e(F('Play'))}{B.colon()}{B.e(title)}" data-play="{B.e(F('Play'))}" data-pause="{B.e(F('Pause'))}">{PLAY}</button>
      <div class="segs" aria-hidden="true">{segs}</div>
    </div>'''


def lines(slug, parts):
    rows = ''
    for p in parts:
        label = F(VERDICT[p['type']])
        sub = f'<small>{B.e(F(p["sub"]))}</small>' if p['sub'] else ''
        rows += (f'<li class="{p["type"]}"><button type="button" data-at="{p["start"]}" data-to="{p["end"]}">'
                 f'<b>{B.e(label)}</b><span>{B.e(F(p["line"]))}</span>{sub}</button></li>\n')
    return f'<ol class="lines" data-lines="{slug}">\n{rows}</ol>'


def base_moves():
    """Exercise name -> the base move it is built on, the app's own choice (Foundations.lesson(forExercise:))."""
    moves = C.moves(B.LIVE_REV)
    out = {}
    for own in (True, False):
        for m in moves:
            for n in m['lifts']:
                if (n in m['own']) == own:
                    out.setdefault(n, m)
    return out


def base_link(x):
    """On an exercise page: the x-ray lesson of the move the lift is built on."""
    m = base_moves().get(x['name'])
    if not m:
        return ''
    return f'''<a class="base-link" href="{lesson_path(m)}">
        <img src="{media(FOUNDATIONS, m["slug"] + "-card")}.webp" alt="" width="58" height="72" loading="lazy" decoding="async">
        <span><small>{B.e(B.T('Learn the base move first'))}</small><strong>{B.e(F(m["title"]))}</strong><em>{B.e(B.T('X-ray lesson, {s} seconds, free', s=round(m["seconds"])))}</em></span>
        <i aria-hidden="true">→</i></a>'''


def faq_block(title, faqs):
    items = '\n'.join(f'<details><summary>{B.e(q)}</summary><p>{B.e(a)}</p></details>' for q, a in faqs)
    return f'''<section class="section faq" aria-labelledby="faq">
    <h2 id="faq">{B.e(title)}</h2>
    {items}
  </section>'''


def faq_data(faqs):
    return {'@context': 'https://schema.org', '@type': 'FAQPage', 'mainEntity': [
        {'@type': 'Question', 'name': q, 'acceptedAnswer': {'@type': 'Answer', 'text': a}} for q, a in faqs]}


def crumbs(*trail):
    """Breadcrumb of a page: (name, path) of each level under the home page, this page last."""
    links = ''.join(f'<a href="{path}">{B.e(name)}</a><span aria-hidden="true">/</span>'
                    for name, path in [(B.T('3D exercise guide'), B.HUB), *trail[:-1]])
    html = (f'<nav class="crumbs" aria-label="{B.T("Breadcrumb")}">{links}'
            f'<span aria-current="page">{B.e(trail[-1][0])}</span></nav>')
    data = {'@context': 'https://schema.org', '@type': 'BreadcrumbList', 'itemListElement': [
        {'@type': 'ListItem', 'position': i + 1, 'name': name, 'item': B.ORIGIN + path}
        for i, (name, path) in enumerate([(B.T('3D Exercise Guide'), B.HUB), *trail])]}
    return html, data


def lang_code():
    return B.HREFLANG.get(B.LANG, B.LANG)


def video_data(path, name, about, file, seconds, clips=()):
    """The page's film for search engines: structured data, and its entry in the sitemap.

    clips: (second, second, words). A link to one ends in ?t=<second>, where app.js starts the film."""
    film, still = B.ORIGIN + file + '.mp4', B.ORIGIN + file + '.webp'
    B.VIDEOS[path] = (still, name, about, film, max(1, round(seconds)))
    data = {'@context': 'https://schema.org', '@type': 'VideoObject', 'name': name, 'description': about, 'inLanguage': lang_code(),
            'thumbnailUrl': [still], 'uploadDate': B.MOMENT(B.FILMED), 'duration': f'PT{max(1, round(seconds))}S',
            'contentUrl': film, 'url': B.ORIGIN + path}
    if clips:
        data['hasPart'] = [{'@type': 'Clip', 'name': words, 'startOffset': round(a), 'endOffset': round(b),
                            'url': f'{B.ORIGIN}{path}?t={round(a)}'} for a, b, words in clips]
    return data


def article_data(path, headline, about, image):
    return {'@context': 'https://schema.org', '@type': 'Article', 'headline': headline, 'description': about, 'inLanguage': lang_code(),
            'image': [B.ORIGIN + image], 'datePublished': B.MOMENT(B.FILMED), 'dateModified': B.MOMENT(B.MODIFIED),
            'author': {'@type': 'Organization', 'name': 'MUSQ', 'url': B.ORIGIN + B.HUB},
            'publisher': {'@type': 'Organization', 'name': 'MUSQ', 'logo': {'@type': 'ImageObject', 'url': B.ORIGIN + B.GUIDE + 'assets/icon-512.png'}},
            'mainEntityOfPage': B.ORIGIN + path}


def band(name, app_count):
    """The end of a page: what the app does with it, in a phone, and the download."""
    T, e = B.T, B.e
    a, b, sub = words(name, app_count)
    return f'''<section class="band" aria-labelledby="band-title">
    <div class="app-words">
      <p class="eyebrow"><span class="dot">●</span> {T('Free on the App Store')}</p>
      <h2 id="band-title">{e(a)} <em>{e(b)}</em></h2>
      <p>{e(sub)}</p>
      <a class="btn" href="{e(B.APP_STORE)}">{T('Download on the App Store')}</a>
    </div>
    <div class="app-stand">{app_phone(name, line(a, b))}</div>
  </section>'''


def lesson_path(m):
    return f'{B.PRE}{FOUNDATIONS}{m["slug"]}/'


def move_card(m, number):
    title = F(m['title'])
    alt = B.T('X-ray view of the body: {name}', name=title)
    clip = media(FOUNDATIONS, m['slug'] + '-card')
    return f'''
    <a class="move-card" href="{lesson_path(m)}">
      <span class="clip"><img src="{clip}.webp" alt="{B.e(alt)}" width="480" height="600" loading="lazy" decoding="async"><video src="{clip}.mp4" muted loop playsinline preload="none" data-inview tabindex="-1" aria-hidden="true"></video></span>
      <small>{number} · {B.e(B.T(C.GROUPS[m['group']]))}</small><h3>{B.soft(title)}</h3><p>{B.e(F(m['daily']))}</p>
    </a>'''


def foundations_page(rows, app_count):
    T, e = B.T, B.e
    path = B.PRE + FOUNDATIONS
    moves, opening = C.moves(B.LIVE_REV), C.opening(B.LIVE_REV)
    extras, tips, free = C.others(B.LIVE_REV)
    covered, _ = counts()
    minutes = round(sum(m['seconds'] for m in moves) / 60)
    name = F('Foundations')
    title = T('Basic Movement Patterns for Lifting: 10 X-Ray Lessons | MUSQ')
    desc = T('Squat, bracing, hip hinge, push, pull, lunge, rotation and carry: ten short x-ray films show right and wrong form on the bones and muscles. Free from MUSQ.')
    faqs = [
        (T('What are the basic movement patterns?'),
         T('Squat, hip hinge, push, pull, lunge, rotation and carry, with a braced trunk under all of them. Push and pull each have two directions, forward and overhead, toward you and down, so this course counts ten moves.')),
        (T('Which move should I learn first?'),
         T('The squat, then bracing, then the hip hinge. Together they teach you to load your legs and hips while your back stays straight, and the later moves build on that.')),
        (T('What is the difference between a squat and a hip hinge?'),
         T('In a squat the knees and hips bend together and you sit down between your feet. In a hip hinge the hips travel back, the knees stay soft and the shins stay close to upright. The Back Squat is the first, the Romanian Deadlift the second.')),
        (T('What does the app add to these films?'),
         T('In the MUSQ app each lesson plays on a 3D body you can turn and zoom, and it opens the exercises built on the move. The course has {n} free lessons there.', n=free)),
    ]
    crumb, crumb_data = crumbs((name, path))
    data = [crumb_data,
            {'@context': 'https://schema.org', '@type': 'CollectionPage', 'name': title.split(' | ')[0], 'description': desc,
             'inLanguage': lang_code(), 'url': B.ORIGIN + path, 'publisher': {'@type': 'Organization', 'name': 'MUSQ'},
             'mainEntity': {'@type': 'ItemList', 'numberOfItems': len(moves), 'itemListElement': [
                 {'@type': 'ListItem', 'position': i + 1, 'name': own('LESSONS')[m['slug']]['h1'], 'url': B.ORIGIN + lesson_path(m)}
                 for i, m in enumerate(moves)]}},
            video_data(path, title.split(' | ')[0], desc, media(FOUNDATIONS, 'opening'), opening['seconds']),
            faq_data(faqs)]
    cards = ''.join(move_card(m, i + 1) for i, m in enumerate(moves))
    thumb = lambda l: f'<img src="{media(FOUNDATIONS, "app-" + l["id"])}.webp" alt="" width="240" height="300" loading="lazy" decoding="async">'
    more = ''.join(f'<li>{thumb(l)}<strong>{e(F(l["title"]))}</strong><span>{e(F("%d sec").replace("%d", str(round(l["seconds"]))))}</span></li>' for l in extras)
    locked = ''.join(f'<li>{thumb(l)}<strong>{e(F(l["hook"]))}</strong><span>{e(F(l["tagline"]))}</span></li>' for l in tips)
    page = f'''{B.header()}
<main class="wrap">
  {crumb}
  <section class="found-hero">
    <div>
      <p class="eyebrow"><span class="dot">●</span> {T('Foundations · free x-ray course')}</p>
      <h1>{e(F('Ten moves behind %d exercises.').replace('%d', str(covered)))}</h1>
      <p class="lead">{T('You already make these moves: sitting down, picking up a bag, pushing a door. Learn them once and most gym lifts feel familiar. Each film shows the bones and the working muscles, right in green, wrong in amber.')}</p>
      <div class="cta"><a class="btn" href="{lesson_path(moves[0])}">{T('Start with the squat')}</a><a class="btn ghost" href="{e(B.APP_STORE)}">{T('Get the app')}</a></div>
      <div class="stats"><div><strong>{len(moves)}</strong><span>{T('short films')}</span></div><div><strong>{minutes}</strong><span>{T('minutes in all')}</span></div><div><strong>{covered}</strong><span>{T('exercises use these moves')}</span></div></div>
    </div>
    <figure class="opening">{film('opening', F(opening['title']), opening['parts'], eager=True)}
      <figcaption data-now="opening"><strong>{e(F(opening['title']))}</strong><span>{T('Moves you make every day')}</span></figcaption>
      <ol class="visually-hidden" data-lines="opening">{''.join(f'<li data-at="{p["start"]}" data-to="{p["end"]}"><b>{e(F(p["label"]))}</b> <span>{e(F(p["line"]))}</span></li>' for p in opening['parts'])}</ol>
    </figure>
  </section>
  <section class="section" aria-labelledby="moves">
    <h2 id="moves">{e(F('Ten foundation moves'))}</h2>
    <p class="sub">{T('Learn them in this order. Each has its own film, with the right form, the common mistake and a way to practice it.')}</p>
    <div class="move-cards">{cards}
    </div>
  </section>
  <section class="section" aria-labelledby="more-lessons">
    <h2 id="more-lessons">{T('More free lessons in the app')}</h2>
    <ul class="mini-lessons">{more}</ul>
  </section>
  <section class="section" aria-labelledby="tips">
    <h2 id="tips">{T('Stuck on a move? Try a training tip')}</h2>
    <p class="sub">{T('Easier ways into the moves. They come with MUSQ Premium and Pro.')}</p>
    <ul class="mini-lessons">{locked}</ul>
  </section>
  {faq_block(T('Basic movement patterns: common questions'), faqs)}
  {band('lesson', app_count)}
</main>
{B.footer()}'''
    return B.head(title, desc, path, FOUNDATIONS + 'og.jpg', data) + '\n' + page


def lesson_page(m, rows, app_count):
    """One x-ray lesson: its film beside the lines, a way to practice it, the lifts built on it."""
    T, e = B.T, B.e
    moves = C.moves(B.LIVE_REV)
    at = next(i for i, x in enumerate(moves) if x['slug'] == m['slug'])
    w = own('LESSONS')[m['slug']]
    path, name = lesson_path(m), F(m['title'])
    og = media(FOUNDATIONS, m['slug'] + '-og.jpg')
    guides = {r['name']: r for r in rows}
    crumb, crumb_data = crumbs((F('Foundations'), B.PRE + FOUNDATIONS), (name, path))
    data = [crumb_data, article_data(path, w['h1'], w['desc'], og),
            video_data(path, T('{name} in x-ray: right and wrong form', name=name), w['desc'], media(FOUNDATIONS, m['slug']), m['seconds'],
                       [(p['start'], p['end'], F(p['line'])) for p in m['parts']]),
            faq_data(w['faqs'])]
    note = f'<p class="lesson-note"><b>{e(F("Good to know"))}</b> {e(F(m["note"]))}</p>' if m['note'] else ''
    steps = '\n'.join(f'<li>{e(s)}</li>' for s in w['steps'])
    mine = [guides[n] for n in m['lifts'] if n in guides][:4]
    rest = [n for n in m['lifts'] if n not in guides][:12]
    uses = F('%d exercises in the app use this move').replace('%d', str(len(m['lifts'])))
    chips = ''.join(f'<button type="button" data-in-app="{e(n)}">{e(n)}</button>' for n in rest)

    def step(x, word, cls):
        return (f'<a class="{cls}" href="{lesson_path(x)}"><img src="{media(FOUNDATIONS, x["slug"] + "-card")}.webp" alt="" width="58" height="72" loading="lazy" decoding="async">'
                f'<span><small>{e(T(word))}</small><strong>{e(F(x["title"]))}</strong></span></a>')
    pager = (step(moves[at - 1], 'Previous move', 'back') if at else '') + (step(moves[at + 1], 'Next move', 'on') if at + 1 < len(moves) else '')
    page = f'''{B.header()}
<main class="wrap">
  {crumb}
  <article class="lesson">
    <header class="lesson-head">
      <p class="eyebrow"><span class="dot">●</span> {T('Foundations · move {n} of {all}', n=at + 1, all=len(moves))}</p>
      <h1>{e(w['h1'])}</h1>
      <p class="lead">{e(w['intro'])}</p>
    </header>
    <div class="film-dock">{film(m['slug'], name, m['parts'], eager=True)}</div>
    <div class="lesson-text">
      <h2 class="visually-hidden">{e(T('{name} in x-ray: right and wrong form', name=name))}</h2>
      {lines(m['slug'], m['parts'])}
      {note}
    </div>
  </article>
  <section class="section" aria-labelledby="practice">
    <h2 id="practice">{T('How to practice it')}</h2>
    <ol class="steps three">{steps}</ol>
  </section>
  <section class="section" aria-labelledby="lifts">
    <h2 id="lifts">{T('Exercises built on this move')}</h2>
    <p class="sub">{e(uses)}</p>
    {f'<div class="cards few">{"".join(B.card(r) for r in mine)}</div>' if mine else ''}
    <div class="chips wrapchips">{chips}</div>
  </section>
  {faq_block(T('{name}: common questions', name=name), w['faqs'])}
  <nav class="pager" aria-label="{e(F('Ten foundation moves'))}">{pager}</nav>
  {band('lesson', app_count)}
</main>
{B.sheet()}
{B.footer()}'''
    return B.head(w['title'], w['desc'], path, og, data) + '\n' + page


# ---------------------------------------------------------------- /stretches/

HERO_LOOPS = ['worlds-greatest', 'pigeon-pose', 'downward-dog', 'open-book']

# What to stretch after each guide's lift (three stretches), and what to warm up with before which lifts.
AFTER = {
    'Barbell Bench Press': ['rack-chest-stretch', 'clasped-hands-chest', 'overhead-triceps'],
    'Incline Dumbbell Press': ['rack-chest-stretch', 'overhead-triceps', 'cross-body-shoulder'],
    'Dumbbell Bench Press': ['rack-chest-stretch', 'clasped-hands-chest', 'overhead-triceps'],
    'Push-Up': ['clasped-hands-chest', 'overhead-triceps', 'cobra'],
    'Cable Fly': ['rack-chest-stretch', 'clasped-hands-chest', 'rack-biceps'],
    'Back Squat': ['half-kneeling-hip-flexor', 'figure-four-glute', 'standing-quad-stretch'],
    'Deadlift': ['supine-hamstring', 'double-knee-to-chest', 'childs-pose'],
    'Romanian Deadlift': ['bench-hamstring', 'supine-hamstring', 'figure-four-glute'],
    'Leg Press': ['standing-quad-stretch', 'figure-four-glute', 'couch-stretch'],
    'Barbell Hip Thrust': ['figure-four-glute', 'pigeon-pose', 'half-kneeling-hip-flexor'],
    'Bulgarian Split Squat': ['half-kneeling-hip-flexor', 'pigeon-pose', 'standing-quad-stretch'],
    'Goblet Squat': ['standing-quad-stretch', 'butterfly', 'seated-figure-four'],
    'Walking Lunge': ['half-kneeling-hip-flexor', 'standing-quad-stretch', 'seated-figure-four'],
    'Leg Extension': ['standing-quad-stretch', 'couch-stretch', 'half-kneeling-hip-flexor'],
    'Lying Leg Curl': ['supine-hamstring', 'seated-hamstring', 'wall-calf'],
    'Pull-Up': ['bench-lat-stretch', 'childs-pose-side-reach', 'wrist-flexor-extensor'],
    'Lat Pulldown': ['racked-bar-lat', 'bench-lat-stretch', 'childs-pose-side-reach'],
    'Barbell Bent-Over Row': ['rack-upper-back', 'thread-the-needle', 'childs-pose'],
    'Dumbbell Row': ['rack-upper-back', 'childs-pose-side-reach', 'rack-biceps'],
    'Seated Cable Row': ['rack-upper-back', 'thread-the-needle', 'bench-lat-stretch'],
    'Barbell Overhead Press': ['cross-body-shoulder', 'overhead-triceps', 'neck-side-bend'],
    'Dumbbell Lateral Raise': ['cross-body-shoulder', 'neck-side-bend', 'standing-sleeper'],
    'Face Pull': ['cross-body-shoulder', 'standing-sleeper', 'rack-upper-back'],
    'Dumbbell Curl': ['rack-biceps', 'wrist-flexor-extensor', 'clasped-hands-chest'],
    'Alternating Hammer Curl': ['rack-biceps', 'wrist-flexor-extensor', 'clasped-hands-chest'],
    'Rope Pushdown': ['overhead-triceps', 'cross-body-shoulder', 'wrist-flexor-extensor'],
    'Skull Crusher': ['overhead-triceps', 'cross-body-shoulder', 'wrist-flexor-extensor'],
    'Dumbbell Overhead Triceps Extension': ['overhead-triceps', 'cross-body-shoulder', 'bench-lat-stretch'],
    'Plank': ['cobra', 'childs-pose', 'standing-side-bend'],
    'Hanging Leg Raise': ['cobra', 'half-kneeling-hip-flexor', 'wrist-flexor-extensor'],
}
BEFORE = {
    'marching-in-place': ['Walking Lunge', 'Back Squat', 'Leg Press'],
    'arm-circles': ['Barbell Overhead Press', 'Dumbbell Lateral Raise', 'Push-Up'],
    'standing-trunk-rotation': ['Dumbbell Row', 'Plank', 'Barbell Bent-Over Row'],
    'hip-hinge': ['Romanian Deadlift', 'Deadlift', 'Barbell Bent-Over Row'],
    'knee-to-wall-ankle': ['Goblet Squat', 'Back Squat', 'Walking Lunge'],
    'front-back-leg-swings': ['Deadlift', 'Romanian Deadlift', 'Back Squat'],
    'lateral-leg-swings': ['Goblet Squat', 'Bulgarian Split Squat', 'Walking Lunge'],
    'reverse-lunge-reach': ['Walking Lunge', 'Bulgarian Split Squat', 'Back Squat'],
    'worlds-greatest': ['Back Squat', 'Deadlift', 'Walking Lunge'],
    'adductor-rock-back': ['Goblet Squat', 'Back Squat', 'Leg Press'],
    'cat-cow': ['Deadlift', 'Romanian Deadlift', 'Plank'],
    'open-book': ['Barbell Bench Press', 'Barbell Overhead Press', 'Face Pull'],
    'lower-trunk-rotation': ['Deadlift', 'Barbell Hip Thrust', 'Plank'],
    'wall-angels': ['Barbell Overhead Press', 'Lat Pulldown', 'Face Pull'],
}
LOOPS = json.loads((HERE / 'stretches/loops.json').read_text())


@functools.lru_cache(None)
def catalog():
    """The stretches on the site: group id -> stretches, and stretch id -> (group id, stretch)."""
    zones = C.stretches(B.WEB_REV)
    return zones, {s['id']: (z, s) for z, every in zones.items() for s in every}


def zone_path(z):
    return f'{B.PRE}{STRETCHES}{page_text.en.ZONES[z]["slug"]}/'


def stretch_slug(s):
    return re.sub(r'[^a-z0-9]+', '-', s['name'].lower().replace("'", '')).strip('-')


def has_page(s):
    """English gives each stretch a page. The hip hinge has its x-ray lesson instead."""
    return B.LANG == 'en' and s['id'] != 'hip-hinge'


def stretch_path(s):
    return f'{STRETCHES}{stretch_slug(s)}/' if has_page(s) else f'{zone_path(catalog()[1][s["id"]][0])}#{s["id"]}'


def seconds_of(s):
    return B.T('{s} seconds each side', s=s['seconds']) if s['both'] else B.T('{s} seconds', s=s['seconds'])


def stretch_alt(s):
    return B.T('{name} on a 3D body, stretching the {target}', name=s['name'], target=B.inside(I(s['target'])))


def loop(s, eager=False):
    return (f'<div class="loop" data-loop><img src="{media(STRETCHES, s["id"])}.webp" alt="{B.e(stretch_alt(s))}" width="540" height="540"'
            f'{"" if eager else " loading=lazy"} decoding="async">'
            f'<video src="{media(STRETCHES, s["id"])}.mp4" muted loop playsinline preload="none" tabindex="-1" aria-hidden="true"></video></div>')


def wall(stretches, cls=''):
    """Pictures of stretches, each a link to where it is explained."""
    tiles = ''.join(f'<li><a href="{stretch_path(s)}"><span class="still"><img src="{media(STRETCHES, s["id"])}.webp" alt="{B.e(stretch_alt(s))}" width="270" height="270" loading="lazy" decoding="async"></span>'
                    f'<strong>{B.e(s["name"])}</strong><small>{B.soft(I(s["target"]))}</small></a></li>' for s in stretches)
    return f'<ul class="wall{cls and " " + cls}">{tiles}</ul>'


def after(x):
    """On an exercise page: what to stretch when the lift is done."""
    by_id = catalog()[1]
    return f'''<section class="section" aria-labelledby="after">
        <h2 id="after">{B.T('Stretch afterwards')}</h2>
        {wall([by_id[i][1] for i in AFTER[x['name']]], 'three')}
      </section>'''


def stretches_page(app_count):
    T, e = B.T, B.e
    path = B.PRE + STRETCHES
    zones, by_id = catalog()
    every = [s for z in zones.values() for s in z]
    n = len(every)
    title = T('Gym Stretches and Warm-Up Drills by Muscle, in 3D | MUSQ')
    desc = T('{n} stretches and warm-up drills on a moving 3D body, sorted by muscle: neck, shoulders, chest, back, hips, hamstrings and calves, with cues and hold times.', n=n)
    faqs = [
        (T('Should I stretch before or after a workout?'),
         T('Before training, use drills that keep moving, such as leg swings and arm circles: they warm the joints you are about to load. Save the still holds for after, or for a rest day. A long hold right before heavy lifting can leave the muscle a little weaker for a while.')),
        (T('How long should I hold a stretch?'),
         T('Most holds in MUSQ last 30 seconds a side. Common guidelines for adults are 10 to 30 seconds, two to four times, on two or three days a week.')),
        (T('Are the stretches in the app free?'),
         T('They come with MUSQ Pro, with a timer for each side and a 3D body you can turn. The exercises in 3D and the Foundations lessons are free.')),
    ]
    crumb, crumb_data = crumbs((T('Stretches'), path))
    data = [{'@context': 'https://schema.org', '@type': 'CollectionPage', 'name': title.split(' | ')[0], 'description': desc,
             'inLanguage': lang_code(), 'url': B.ORIGIN + path, 'publisher': {'@type': 'Organization', 'name': 'MUSQ'},
             'mainEntity': {'@type': 'ItemList', 'numberOfItems': len(zones), 'itemListElement': [
                 {'@type': 'ListItem', 'position': i + 1, 'name': own('ZONES')[z]['h1'], 'url': B.ORIGIN + zone_path(z)} for i, z in enumerate(zones)]}},
            crumb_data, faq_data(faqs)]
    mosaic = ''.join(loop(by_id[i][1], eager=True) for i in HERO_LOOPS)
    tips = [(T('Before you lift'), T('Use the warm-up drills. Keep moving for the whole time instead of holding the end position.')),
            (T('After you lift'), T('Use the holds. Ease in, breathe slowly and stay for the time shown, then change sides.')),
            (T('Never into pain'), T('A stretch feels tight, not sharp. If it hurts, ease off or stop.'))]
    tips = ''.join(f'<div class="feature"><h3>{e(t)}</h3><p>{e(d)}</p></div>' for t, d in tips)
    jump = ''.join(f'<a href="#{z}">{e(T(heading))} <span>{len(zones[z])}</span></a>' for z, heading, _ in C.ZONES)
    body = ''.join(f'''<section class="zone" id="{z}" aria-labelledby="z-{z}">
  <div class="group-head"><h2 id="z-{z}"><a href="{zone_path(z)}">{e(own('ZONES')[z]['h1'])}</a></h2><a class="btn small ghost" href="{zone_path(z)}">{T('See how to do them')}</a></div>
  {wall(zones[z])}
</section>
''' for z in zones)
    page = f'''{B.header()}
<main class="wrap">
  {crumb}
  <section class="found-hero">
    <div>
      <p class="eyebrow"><span class="dot">●</span> {T('{n} stretches and warm-up drills', n=n)}</p>
      <h1>{T('Stretches for the muscles you train')}</h1>
      <p class="lead">{T('Find the muscle that feels tight and watch the stretch on a moving 3D body. The orange muscle is the one you should feel.')}</p>
      <div class="cta"><a class="btn" href="{zone_path('warm-up')}">{T('Start with the warm-ups')}</a><a class="btn ghost" href="{e(B.APP_STORE)}">{T('Get the app')}</a></div>
    </div>
    <div class="mosaic">{mosaic}</div>
  </section>
  <nav class="chips jump wrapchips" aria-label="{T('Muscle groups')}">{jump}</nav>
  {body}
  <section class="section" aria-labelledby="how-to"><h2 id="how-to">{T('How to stretch')}</h2><div class="features">{tips}</div></section>
  {faq_block(T('Stretching: common questions'), faqs)}
  {band('stretch', app_count)}
</main>
{B.footer()}'''
    return B.head(title, desc, path, STRETCHES + 'og.jpg', data) + '\n' + page


def zone_page(z, rows, app_count):
    """The stretches of one muscle group, or the warm-up drills."""
    T, e = B.T, B.e
    zones, _ = catalog()
    mine, w, warm = zones[z], own('ZONES')[z], z == 'warm-up'
    path, og = zone_path(z), media(STRETCHES, f'{z}-og.jpg')
    crumb, crumb_data = crumbs((T('Stretches'), B.PRE + STRETCHES), (w['h1'], path))
    data = [crumb_data, article_data(path, w['h1'], w['desc'], og),
            {'@context': 'https://schema.org', '@type': 'ItemList', 'name': w['h1'], 'numberOfItems': len(mine), 'itemListElement': [
                {'@type': 'ListItem', 'position': i + 1, 'name': s['name'], 'url': B.ORIGIN + (stretch_path(s) if has_page(s) else f'{path}#{s["id"]}')}
                for i, s in enumerate(mine)]},
            faq_data(w['faqs'])]
    cards = ''
    for s in mine:
        cues = ''.join(f'<li>{e(I(c))}</li>' for c in s['cues'])
        name, more = e(s['name']), ''
        if has_page(s):
            name = f'<a href="{stretch_path(s)}">{name}</a>'
            more = f'<a class="go" href="{stretch_path(s)}">{T("Steps and mistakes")} →</a>'
        elif s['id'] == 'hip-hinge':
            more = f'<a class="go" href="{B.PRE}{FOUNDATIONS}hip-hinge/">{e(T("Watch it in x-ray"))} →</a>'
        cards += f'''
    <article class="move" id="{s['id']}">{loop(s)}
      <div class="move-text"><h2>{name}</h2><p class="target">{e(I(s['target']))}</p><p class="hold">{e(seconds_of(s))}</p><ul>{cues}</ul>{more}</div>
    </article>'''
    guides = {r['name']: r for r in rows}
    lifts = ''.join(B.card(guides[n]) for n in page_text.en.ZONES[z]['lifts'])
    others = ''.join(f'<a href="{zone_path(k)}">{e(own("ZONES")[k]["h1"])} <span>{len(zones[k])}</span></a>' for k in zones if k != z)
    page = f'''{B.header()}
<main class="wrap">
  {crumb}
  <header class="ex-head zone-head">
    <p class="eyebrow"><span class="dot">●</span> {T('{n} drills', n=len(mine)) if warm else T('{n} stretches', n=len(mine))} · {T('on a moving 3D body')}</p>
    <h1>{e(w['h1'])}</h1>
    <p class="lead">{e(w['intro'])}</p>
  </header>
  <div class="moves">{cards}
  </div>
  <p class="viewer-note">{T('The orange muscle is the one you should feel. A stretch feels tight, not sharp: if it hurts, ease off or stop.')}</p>
  <section class="section" aria-labelledby="lifts">
    <h2 id="lifts">{T('Good before these lifts') if warm else T('Good after these lifts')}</h2>
    <div class="cards few">{lifts}</div>
  </section>
  {faq_block(T('{name}: common questions', name=w['h1']), w['faqs'])}
  <section class="section" aria-labelledby="others">
    <h2 id="others">{T('More stretches by muscle')}</h2>
    <nav class="chips wrapchips" aria-label="{T('Muscle groups')}">{others}</nav>
  </section>
  {band('stretch', app_count)}
</main>
{B.footer()}'''
    return B.head(w['title'], w['desc'], path, og, data) + '\n' + page


def stretch_page(z, s, rows, app_count):
    """One stretch, in English only: its name is English in every language, and the groups' pages cover the others."""
    e = B.e
    zones, by_id = catalog()
    why, steps, mistakes = STEPS[s['id']]
    name, path, og = s['name'], stretch_path(s), media(STRETCHES, f'{s["id"]}-og.jpg')
    film_file, target = media(STRETCHES, s['id']), s['target']
    title = next(t for t in (f'{name}: How to Do It, Shown in 3D | MUSQ', f'{name}: How to Do It in 3D | MUSQ', f'{name}: How to Do It | MUSQ') if len(t) < 63)
    ends = (f' See the steps, two mistakes and the muscle to feel on a moving 3D body.', ' Steps, mistakes and the muscle to feel, on a moving 3D body.', ' Steps and mistakes on a moving 3D body.')
    desc = next((why + t for t in ends if len(why + t) < 158), why)
    time = seconds_of(s)
    zone_name = page_text.en.ZONES[z]['h1']
    crumb, crumb_data = crumbs(('Stretches', STRETCHES), (zone_name, zone_path(z)), (name, path))
    loop_info = LOOPS[s['id']]
    data = [crumb_data, article_data(path, f'How to do the {name}', desc, og),
            video_data(path, f'{name} on a 3D body', desc, film_file, loop_info['frames'] / loop_info['fps'])]
    guides = {r['name']: r for r in rows}
    if s['dynamic']:
        when = f'Before training, while you warm up. Keep moving for {time}, then do a light set of your first lift.'
        lifts, heading = BEFORE[s['id']], 'Good before these lifts'
    else:
        rounds = 'one to three rounds' if s['id'] != 'dead-hang' else 'two or three times'
        when = f'After training or on a rest day, when you are warm. Hold for {time}, {rounds}, and breathe slowly.'
        lifts = [n for n, ids in AFTER.items() if s['id'] in ids]
        lifts, heading = (lifts + [n for n in page_text.en.ZONES[z]['lifts'] if n not in lifts])[:4], 'Good after these lifts'
    others = [o for o in zones[z] if o['id'] != s['id']]
    at = zones[z].index(s)
    others = (others[at:] + others[:at])[:5]
    page = f'''{B.header()}
<main class="wrap">
  {crumb}
  <article class="lesson stretch">
    <header class="lesson-head">
      <p class="eyebrow"><span class="dot">●</span> {e(zone_name)}</p>
      <h1>{e(name)}</h1>
      <p class="lead">{e(why)}</p>
    </header>
    <div class="film-dock">{loop(s, eager=True)}</div>
    <div class="lesson-text">
      <dl class="facts">
        <div><dt>You should feel</dt><dd>{e(target)}</dd></div>
        <div><dt>{'Keep moving' if s['dynamic'] else 'Hold'}</dt><dd>{e(time[0].upper() + time[1:])}</dd></div>
      </dl>
      <h2>How to do it</h2>
      <ol class="steps">{''.join(f'<li>{e(x)}</li>' for x in steps)}</ol>
      <h2>Common mistakes</h2>
      <div class="rows">{''.join(f'<div class="row bad">{B.ICON["bad"]}<p>{e(x)}</p></div>' for x in mistakes)}</div>
      <h2>When to do it</h2>
      <p>{e(when)}</p>
      <p class="lesson-note"><b>On the screen in the app</b> {e(' · '.join(s['cues']))}</p>
    </div>
  </article>
  <section class="section" aria-labelledby="lifts">
    <h2 id="lifts">{heading}</h2>
    <div class="cards few">{''.join(B.card(guides[n]) for n in lifts[:4])}</div>
  </section>
  <section class="section" aria-labelledby="others">
    <div class="group-head"><h2 id="others">More {e(zone_name[0].lower() + zone_name[1:])}</h2><a class="btn small ghost" href="{zone_path(z)}">See all {len(zones[z])}</a></div>
    {wall(others, 'five')}
  </section>
  {band('stretch', app_count)}
</main>
{B.footer()}'''
    return B.head(title, desc, path, og, data) + '\n' + page
