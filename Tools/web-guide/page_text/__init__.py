"""The words /foundations/ and /stretches/ say beside the app's own lines: en.py, and the same shape in vi.py, es.py, …

text(lang) checks that a translation says everything English says, so a page never mixes two languages.
"""
import functools
import importlib

from . import en

WAITING = set()  # languages without a file yet: their pages are in English


def _check(a, b, where):
    if isinstance(a, dict):
        assert set(b) == set(a), f'{where}: {sorted(set(a) ^ set(b))}'
        for k in a:
            _check(a[k], b[k], f'{where} {k}')
    elif isinstance(a, (list, tuple)):
        assert len(a) == len(b), f'{where}: {len(b)} instead of {len(a)}'
        for i, (x, y) in enumerate(zip(a, b)):
            _check(x, y, f'{where} {i + 1}')
    else:
        assert isinstance(b, str) and b.strip(), f'{where}: empty'


@functools.lru_cache(None)
def text(lang):
    if lang == 'en':
        return en
    try:
        mod = importlib.import_module(f'{__name__}.{lang}')
    except ModuleNotFoundError:
        WAITING.add(lang)
        return en
    _check(en.LESSONS, mod.LESSONS, lang)
    # The addresses and the chosen lifts are the same in every language.
    _check({z: {k: v for k, v in t.items() if k not in ('slug', 'lifts')} for z, t in en.ZONES.items()}, mod.ZONES, lang)
    return mod


def interface(lang):
    """The pages' other sentences in a language, by their English."""
    return getattr(text(lang), 'UI', {})
