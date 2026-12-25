"""Looks over the built site before it goes online, and the translations before a build.

    python3 check_site.py [--site ../../../musq-site]     every page: links, anchors, pictures, films, structured data,
                                                          sitemap, hreflang, canonical, titles, headings, left-over {fields}
    python3 check_site.py --texts                         page_text/: sentences left out, lost {fields}, long titles

Prints only what is wrong, then how much was looked at.
"""
import collections
import html
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
SITE = Path(sys.argv[sys.argv.index('--site') + 1]) if '--site' in sys.argv else HERE.parent.parent.parent / 'musq-site'
ORIGIN = 'https://musq.app'
NS = {'s': 'http://www.sitemaps.org/schemas/sitemap/0.9', 'v': 'http://www.google.com/schemas/sitemap-video/1.1'}
FIELD = re.compile(r'\{(?:n|all|g|v|s|name|target|what)\}')
wrong = []


def bad(*what):
    wrong.append(what)
    print('  !', *what)


def page_of(url):
    """The file behind an address of the site."""
    path = url.split('#')[0].split('?')[0].replace(ORIGIN, '').lstrip('/')
    return path if path.endswith('.html') else f'{path.rstrip("/")}/index.html'.lstrip('/')


def exists(url):
    path = url.split('#')[0].split('?')[0].replace(ORIGIN, '').lstrip('/')
    return not path or (SITE / path).is_file() or (SITE / path / 'index.html').is_file()


def site():
    pages = {str(p.relative_to(SITE)): p.read_text() for p in SITE.rglob('*.html') if '.git' not in p.parts}
    ids = {p: set(re.findall(r'\bid="([^"]+)"', t)) for p, t in pages.items()}
    kinds, info = collections.Counter(), {}
    titles, abouts = collections.defaultdict(list), collections.defaultdict(list)

    def count(o):
        if isinstance(o, dict):
            kinds[str(o.get('@type'))] += '@type' in o
            o = list(o.values())
        for v in o if isinstance(o, list) else []:
            count(v)

    for p, t in pages.items():
        for attr, url in re.findall(r'\b(href|src|poster|content)="((?:https://musq\.app)?/[^"]*|#[^"]+)"', t):
            url = html.unescape(url)
            if url.startswith('//'):
                continue
            if not url.startswith('#') and not exists(url):
                bad(p, 'leads to a missing', url)
            elif attr == 'href' and '#' in url:
                there = p if url.startswith('#') else page_of(url)
                if there in pages and url.split('#')[1] and url.split('#')[1] not in ids[there]:
                    bad(p, 'leads to a missing place', url)
        for block in re.findall(r'<script type="application/ld\+json">(.*?)</script>', t, re.S):
            try:
                count(json.loads(block))
            except ValueError as error:
                bad(p, 'structured data', error)
                continue
            for url in re.findall(r'"https://musq\.app(/[^"]*)"', block):
                if not exists(url):
                    bad(p, 'structured data names a missing', url)
            for lang in re.findall(r'"inLanguage": "([^"]+)"', block):
                if f'<html lang="{lang}"' not in t:
                    bad(p, 'structured data says the page is in', lang)
            for date in re.findall(r'"(?:datePublished|dateModified|uploadDate)": "([^"]+)"', block):
                if not re.fullmatch(r'\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d[+-]\d\d:\d\d', date):
                    bad(p, 'structured data: a date without time and zone', date)
        words = re.sub(r'<script.*?</script>|<style.*?</style>', '', t, flags=re.S)
        if FIELD.search(words):
            bad(p, 'left-over field', FIELD.search(words)[0])
        if re.search(r'<img(?![^>]*\balt=)[^>]*>', t):
            bad(p, 'a picture without alt')
        canonical = re.search(r'rel="canonical" href="([^"]+)"', t)
        info[p] = (canonical and canonical[1], dict(re.findall(r'<link rel="alternate" hreflang="([^"]+)" href="([^"]+)"', t)))
        if 'http-equiv="refresh"' in t or 'noindex' in t[:4000]:
            info[p] = None
            continue
        titles[re.search('<title>(.*?)</title>', t)[1]].append(p)
        about = re.search(r'name="description" content="(.*?)"', t)
        abouts[about and about[1]].append(p)
        if len(re.findall('<h1', t)) != 1:
            bad(p, 'does not have exactly one h1')
        if p.startswith('fr/'):  # French puts a no-break space before : ? ! ;
            shown = re.findall(r'\b(?:aria-label|alt|content)="([^"]*)"', t) + re.split('<[^>]+>', words)
            for line in {html.unescape(x).strip() for x in shown}:
                if re.search(r'[^\u00a0\u202f][:?!;](?=\s|$)', line):
                    bad(p, 'no no-break space before the mark:', line[:80])

    # sitemap.xml names one sitemap per language.
    maps = [m.find('s:loc', NS).text for m in ET.parse(SITE / 'sitemap.xml').getroot().findall('s:sitemap', NS)]
    roots = [ET.parse(SITE / m.replace(ORIGIN, '').lstrip('/')).getroot() for m in maps]
    listed = [u.find('s:loc', NS).text for root in roots for u in root.findall('s:url', NS)]
    if len(set(listed)) != len(listed):
        bad('sitemaps list twice', [u for u, n in collections.Counter(listed).items() if n > 1][:5])
    for url in listed:
        if not exists(url):
            bad('sitemap lists a missing', url)
    videos = [v for root in roots for v in root.findall('.//v:video', NS)]
    for v in videos:
        get = lambda k: v.find(f'v:{k}', NS).text
        if not (exists(get('thumbnail_loc')) and exists(get('content_loc'))):
            bad('sitemap: film or still missing', get('title'))
        if not 0 < int(get('duration')) < 28800 or len(get('description')) > 2048 or len(get('title')) > 100:
            bad('sitemap: video limits', get('title'))
    for p, x in info.items():
        if not x:
            continue
        me = f'{ORIGIN}/{p.replace("index.html", "")}'
        if me not in listed:
            bad(p, 'is not in the sitemap')
        if x[0] and x[0] != me:
            bad(p, 'canonical', x[0])
        for lang, url in x[1].items():
            other = info.get(page_of(url))
            if not other or other[1] != x[1]:
                bad(p, 'hreflang is not answered by', lang, url)
    for what, found in (('title', titles), ('description', abouts)):
        for text, on in found.items():
            if len(on) > 1:
                bad('the same', what, 'on', *on)
    print(len(pages), 'files,', len(listed), 'in', len(maps), 'sitemaps with', len(videos), 'videos; structured data:', dict(kinds))


def texts():
    import page_text
    from page_text import vi
    wide = lambda s: sum(2 if ord(c) > 0x2e80 else 1 for c in s)  # Japanese and Chinese letters take two places
    for lang in sorted(p.stem for p in (HERE / 'page_text').glob('??.py') if p.stem != 'en'):
        m = page_text.text(lang)
        for key, x in [*m.LESSONS.items(), *m.ZONES.items()]:
            if wide(x['title']) > 66 or wide(x['desc']) > 165:
                bad(lang, key, 'title', wide(x['title']), 'description', wide(x['desc']))
            if not x['title'].endswith('| MUSQ'):
                bad(lang, key, 'title without the name')
        for s in set(vi.UI) ^ set(m.UI):
            bad(lang, 'not in both', s[:70])
        for s, t in m.UI.items():
            if sorted(re.findall(r'\{\w+\}', s)) != sorted(re.findall(r'\{\w+\}', t)):
                bad(lang, 'lost a field', s[:70])
        print(lang, len(m.UI), 'sentences')


if __name__ == '__main__':
    texts() if '--texts' in sys.argv else site()
    print('all good' if not wrong else f'{len(wrong)} to look at')
    sys.exit(bool(wrong))
