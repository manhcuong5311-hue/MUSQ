"""The app's own translations, for the web guide.

    content('es')      GymWorkout/Localization/es.lproj/Content.strings (exercise data: cues, muscles)
    lessons('es')      .../es.lproj/Foundations.strings (the x-ray course)
    interface('es')    Localizable.xcstrings (buttons, stretch cues, stretch muscles)

Each returns a dict keyed by the English. The web's short codes are mapped to
the app's folders (pt -> pt-BR, zh -> zh-Hant).
"""
import functools
import json
import re
from pathlib import Path

LOC = Path(__file__).resolve().parent.parent.parent / 'GymWorkout/Localization'
FOLDER = {'pt': 'pt-BR', 'zh': 'zh-Hant'}
_PAIR = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', re.M)


def parse(text):
    clean = lambda s: s.replace('\\"', '"').replace('\\n', '\n')
    return {clean(k): clean(v) for k, v in _PAIR.findall(text)}


@functools.lru_cache(None)
def content(lang):
    return parse((LOC / f'{FOLDER.get(lang, lang)}.lproj/Content.strings').read_text())


@functools.lru_cache(None)
def lessons(lang):
    return parse((LOC / f'{FOLDER.get(lang, lang)}.lproj/Foundations.strings').read_text())


@functools.lru_cache(None)
def interface(lang):
    code = FOLDER.get(lang, lang)
    out = {}
    for key, entry in json.loads((LOC / 'Localizable.xcstrings').read_text())['strings'].items():
        value = entry.get('localizations', {}).get(code, {}).get('stringUnit', {}).get('value')
        if value:
            out[key] = value
    return out
