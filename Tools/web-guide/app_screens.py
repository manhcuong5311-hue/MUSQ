"""The app's real screens for the home page's phones, in every language of the site.

    python3 app_screens.py [--site ../../../musq-site]

Takes the raw screens of the App Store pictures (Tools/store-screenshots/raw5 and raw, shot by shoot.py) and writes
exercises/assets/app/<lang>-<screen>.webp, plus the approved pictures' own phone, empty, as app/phone.webp: the pages
lay it over whatever is on the screen (a picture, a film or the live 3D lifter). The words beside each phone come from
Tools/store-screenshots/words/, the ones the owner approved for the store.
"""
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
STORE = HERE.parent / 'store-screenshots'
sys.path.insert(0, str(STORE))
import compose  # noqa: E402

SITE = Path(sys.argv[sys.argv.index('--site') + 1]) if '--site' in sys.argv else HERE.parent.parent.parent / 'musq-site'
OUT = SITE / 'exercises/assets/app'
LANGS = {'en': 'en', 'es': 'es', 'pt': 'pt-BR', 'fr': 'fr', 'de': 'de', 'it': 'it', 'id': 'id', 'vi': 'vi', 'ja': 'ja', 'ko': 'ko', 'zh': 'zh-Hant'}
# Screen -> where its raw picture is. The words use the same names.
SCREENS = {'stretch': 'raw5/iphone_{}_8', 'lesson': 'raw5/iphone_{}_9', 'today': 'raw5/iphone_{}_1', 'player': 'raw5/iphone_{}_10',
           'scan': 'raw5/iphone_{}_2', 'progress': 'raw/iphone_{}_6', 'coach': 'raw/iphone_{}_3', 'xray': 'raw/iphone_{}_7',
           'lift': 'raw5/iphone_{}_5'}
WIDTH = 620  # twice the widest phone on the page


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    total = 0
    for lang, folder in LANGS.items():
        for name, raw in SCREENS.items():
            im = Image.open(STORE / (raw.format(folder) + '.png')).convert('RGB')
            out = OUT / f'{lang}-{name}.webp'
            im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS).save(out, quality=82, method=6)
            total += out.stat().st_size
    # The device at the size compose.py was measured for, its screen cut out, the Dynamic Island laid in.
    w, h = 942, round(942 * 2622 / 1206)
    body, at, mask, over = compose.frame('iphone', w, h)
    hole = Image.new('L', body.size, 255)
    hole.paste(mask.point(lambda a: 255 - a), at)
    alpha = Image.composite(body.split()[-1], Image.new('L', body.size, 0), hole)
    body.putalpha(alpha)
    body.alpha_composite(over, at)
    print('screen inside the phone: left %.3f%%, top %.3f%%, width %.3f%%, height %.3f%%, phone %d x %d' % (
        at[0] / body.width * 100, at[1] / body.height * 100, w / body.width * 100, h / body.height * 100, *body.size))
    body.resize((708, round(708 * body.height / body.width)), Image.LANCZOS).save(OUT / 'phone.webp', quality=90, method=6)
    print(len(LANGS) * len(SCREENS), 'screens, %.1f MB' % (total / 1e6), 'phone', (OUT / 'phone.webp').stat().st_size)


main()
