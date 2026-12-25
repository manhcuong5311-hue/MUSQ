#!/usr/bin/env python3
"""Puts translations of UI strings into Localizable.xcstrings, all languages at
once and without a build (2026-12-23, the new stretches' cues; the same day,
for the Progress tab, format specifiers, plurals and keys of their own).

  merge_keys.py FILE.json [--replace] [--dry]

FILE.json: {key: {"vi": text, "es": text, ...}}, the key exactly as the code has
it ("%lld", "%@" and "%%" as the compiler writes them: take them from a build,
`ui.py keys`). A text is a string, or plural forms {"one": ..., "other": ...},
or, where only one of several numbers has forms, {"format": "%1$lld of
%#@count@", "count": 2, "one": "%arg workout", "other": "%arg workouts"}
("count": which argument, 2026-12-24).
Two entries are not languages: "en", for a key with a `defaultValue` or an
English plural, and "comment", written only when the key is new. A text keeps
the key's own specifiers (`check` below).

Only the languages named are touched; one left out must be in the catalog
already. A translation that is there already is left alone, and named, unless
--replace. The file is written in Xcode's own
order and layout (ui.py's), so a later Xcode build changes nothing in it.
"""
import json, os, re, sys
from collections import OrderedDict as OD

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui

LANGS = ('vi', 'es', 'pt-BR', 'ko', 'ja', 'zh-Hant', 'de', 'fr', 'it', 'id')


SPEC = re.compile(r'%(?:(\d+)\$)?[-+ #0]*\d*(?:\.\d+)?(lld|ld|d|f|lf|@)')


def specs(text):
    """The arguments a text uses, in the order they are passed: ['lld', '@']."""
    found, n = {}, 0
    for m in SPEC.finditer(text.replace('%%', '')):
        n += 1
        found[int(m.group(1) or n)] = m.group(2)
    return [found[i] for i in sorted(found)]


def unit(text):
    return {'stringUnit': OD([('state', 'translated'), ('value', text)])}


FORMS = ('zero', 'one', 'two', 'few', 'many', 'other')


def entry_of(text):
    """The catalog's shape of a string or of plural forms."""
    if isinstance(text, str): return unit(text)
    if 'format' in text:
        forms = {'plural': OD((f, unit(text[f])) for f in sorted(FORMS) if f in text)}
        return OD(unit(text['format']), substitutions={'count': OD([
            ('argNum', text['count']), ('formatSpecifier', 'lld'), ('variations', forms)])})
    return {'variations': {'plural': OD((f, unit(text[f])) for f in sorted(text))}}


def text_of(loc):
    """The other way round; None when there is nothing."""
    if not loc: return None
    if 'substitutions' in loc and set(loc['substitutions']) == {'count'}:
        s = loc['substitutions']['count']
        return {'format': loc['stringUnit']['value'], 'count': s['argNum'],
                **{f: x['stringUnit']['value'] for f, x in s['variations']['plural'].items()}}
    if 'stringUnit' in loc: return loc['stringUnit']['value']
    forms = loc.get('variations', {}).get('plural')
    return {f: x['stringUnit']['value'] for f, x in forms.items()} if forms else None


def spelled(text):
    """{plural form: the whole sentence}; '' for a text without forms."""
    if isinstance(text, str): return {'': text}
    if 'format' not in text: return text
    assert text['format'].count('%#@count@') == 1, text
    return {f: text['format'].replace('%#@count@', text[f].replace('%arg', f"%{text['count']}$lld"))
            for f in FORMS if f in text}


def check(key, lang, text, english):
    """The same arguments as the English, in every plural form ("one" may
    leave its number out where the words say it)."""
    source = spelled(english)
    want = specs(source.get('other') or source[''])
    for form, t in spelled(text).items():
        assert t.strip(), (key, lang, form, 'is empty')
        got = specs(t)
        assert got == want or form == 'one' and len(got) < len(want), (key, lang, form, got, 'not', want)
        if '%' in t.replace('%%', '') and not got: assert not want, (key, lang, form, 'a lone %')


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    replace, dry = '--replace' in sys.argv, '--dry' in sys.argv
    new = json.load(open(args[0], encoding='utf-8'))
    raw = open(ui.CATALOG, encoding='utf-8').read()
    data = json.loads(raw, object_pairs_hook=OD)
    strings = data['strings']
    added = changed = same = 0
    kept = []
    for key, texts in new.items():
        texts = dict(texts)
        comment = texts.pop('comment', None)
        there = strings.get(key, {}).get('localizations', {})
        missing = [l for l in LANGS if not texts.get(l) and not text_of(there.get(l))]
        assert not missing, (key, 'has no', missing)
        fresh = key not in strings
        entry = strings.setdefault(key, OD())
        if fresh and comment: entry['comment'] = comment
        locs = entry.setdefault('localizations', OD())
        english = texts.get('en') or text_of(locs.get('en')) or key
        for lang, text in texts.items():
            assert lang in LANGS + ('en',), lang
            check(key, lang, text, english)
            now = text_of(locs.get(lang))
            if now == text:
                same += 1
            elif now is not None and not replace:
                kept.append(f'{lang} | {key} | {now}')
            else:
                added += now is None
                changed += now is not None
                locs[lang] = entry_of(text)
                # A key with a `defaultValue`: Xcode marks its English "new".
                if lang == 'en' and isinstance(text, str) and now is None:
                    locs[lang]['stringUnit']['state'] = 'new'
                    entry['extractionState'] = 'extracted_with_value'
        entry['localizations'] = OD(sorted(locs.items()))
        strings[key] = OD(sorted(entry.items()))
    data['strings'] = OD((k, strings[k]) for k in ui.xcode_sorted(list(strings)))
    if not dry:
        open(ui.CATALOG, 'w', encoding='utf-8').write(ui.xcode_json(data) + ('\n' if raw.endswith('\n') else ''))
    print(f'{len(new)} keys: {added} translations added, {changed} changed, {same} there already'
          f'{", nothing written" if dry else ""}; {len(strings)} keys in the catalog')
    for k in kept:
        print('left as it is:', k)


main()
