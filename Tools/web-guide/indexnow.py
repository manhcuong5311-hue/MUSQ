"""Tells Bing, Yandex, Seznam and the other IndexNow engines about the pages of the live site.

    python3 indexnow.py [--site ../../../musq-site] [--only /de/ /fr/ …]

Run it after a push is live. Sends every address of the sitemaps but the hand-written pages (200 or 202 = accepted).
Google has no such door: resubmit sitemap.xml in Search Console.
"""
import json
import re
import sys
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
SITE = Path(sys.argv[sys.argv.index('--site') + 1]) if '--site' in sys.argv else HERE.parent.parent.parent / 'musq-site'
HOST, KEY = 'musq.app', 'ebb0140d03154f7d807e47e6b9133f88'  # the key is public: the engines read it from the site
only = sys.argv[sys.argv.index('--only') + 1:] if '--only' in sys.argv else ['/']

urls = [u for p in sorted(SITE.glob('sitemap-*.xml')) for u in re.findall(r'<loc>([^<]+)</loc>', p.read_text())]
urls = [u for u in urls if not u.endswith(('/support/', '.html')) and any(u.startswith(f'https://{HOST}{o}') for o in only)]
body = json.dumps({'host': HOST, 'key': KEY, 'keyLocation': f'https://{HOST}/{KEY}.txt', 'urlList': urls}).encode()
request = urllib.request.Request('https://api.indexnow.org/indexnow', body, {'Content-Type': 'application/json; charset=utf-8'})
with urllib.request.urlopen(request, timeout=30) as answer:
    print(len(urls), 'addresses sent, answer', answer.status)
