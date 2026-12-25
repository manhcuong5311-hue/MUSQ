#!/usr/bin/env python3
"""MUSQ food table: checks the group files in src/ and compiles the table the
meal scan (server) and the app read.

  python3 -I build.py check src/vn-1.json [more files]   checks files, prints every item
  python3 -I build.py compile                            checks all of src/*.json, writes the outputs
  python3 -I build.py names-template es [--out FILE]     writes FoodNames-es.json to translate
  python3 -I build.py names-check es [FILE]              checks FoodNames-es.json

Every number comes from USDA FoodData Central rows (usda/usda_index.tsv, public
domain) or, rarely, an explicit per-100 g value with its source. See SPEC.md.
The food names in a third language (app only) are in README.md.
"""
import glob
import hashlib
import json
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
INDEX = os.path.join(HERE, "usda", "usda_index.tsv")
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUTPUTS = [
    os.path.join(ROOT, "functions", "src", "data", "foodTable.json"),
    os.path.join(ROOT, "GymWorkout", "Resources", "FoodTable.json"),
]

ITEM_ID = re.compile(r"^([a-z]{2,4}\.)?[a-z0-9]+(_[a-z0-9]+)*$")
COMPONENT_ID = re.compile(r"^[a-z0-9-]+\.c\.[a-z0-9]+(_[a-z0-9]+)*$")
HIDDEN = ("oil", "sugar", "sauce")
MACROS = ("kcal", "p", "f", "c")

# Size words follow a count: the app writes "2 <word>s", "½ <word>" and
# "≈ ¾ <word>", and the server prints "1 <word> 125 g" in the prompt and cuts
# words at 20 characters. So a size word is one plain noun phrase.
SIZE_WORD_MAX = 20
QUANTITY_WORDS = {"a", "an", "about", "approx", "approximately", "around", "half", "quarter", "one", "two",
                  "some", "few", "several", "một", "hai", "nửa", "khoảng", "vài", "mấy"}
CONNECTORS = {"with", "without", "and", "or", "in", "on", "for", "per", "plus",
              "kèm", "với", "và", "hoặc", "có", "không", "cho", "trong", "trên"}
# The server cuts names at 80 characters.
NAME_MAX = 80


class Problems:
    def __init__(self):
        self.errors, self.warnings = [], []

    def error(self, where, text):
        self.errors.append(f"ERROR {where}: {text}")

    def warn(self, where, text):
        self.warnings.append(f"warn  {where}: {text}")


def load_usda():
    usda = {}
    with open(INDEX, encoding="utf-8") as fh:
        next(fh)
        for line in fh:
            fid, _ds, kcal, p, f, c, desc, _cat = line.rstrip("\n").split("\t")
            usda[fid] = {"kcal": float(kcal), "p": float(p), "f": float(f), "c": float(c), "desc": desc}
    return usda


def load_groups(paths, problems):
    nodes = {}  # id -> (node, file, "component" | "item")
    order = []
    for path in paths:
        name = os.path.basename(path)
        try:
            data = json.load(open(path, encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            problems.error(name, f"not valid JSON: {exc}")
            continue
        if not isinstance(data, dict) or not isinstance(data.get("items"), list):
            problems.error(name, 'needs {"group": ..., "components": [...], "items": [...]}')
            continue
        for kind_key, kind in (("components", "component"), ("items", "item")):
            for node in data.get(kind_key) or []:
                nid = node.get("id") if isinstance(node, dict) else None
                if not isinstance(nid, str):
                    problems.error(name, f"{kind} without an id: {str(node)[:80]}")
                    continue
                if nid in nodes:
                    problems.error(nid, f"duplicate id (also in {nodes[nid][1]})")
                    continue
                nodes[nid] = (node, name, kind)
                order.append(nid)
    return nodes, order


def resolve(nid, nodes, usda, problems, cache, stack=()):
    """Per-100 g macros and hidden grams per 100 g of a node or an fdc reference."""
    if nid in cache:
        return cache[nid]
    if nid.startswith("fdc:"):
        row = usda.get(nid[4:])
        if row is None:
            problems.error(stack[-1] if stack else nid, f"unknown USDA row {nid}")
            return None
        result = ({k: row[k] for k in MACROS}, {})
        cache[nid] = result
        return result
    if nid not in nodes:
        problems.error(stack[-1] if stack else nid, f"unknown reference {nid}")
        return None
    if nid in stack:
        problems.error(nid, f"reference loop: {' -> '.join(stack + (nid,))}")
        return None
    node = nodes[nid][0]
    sources = [k for k in ("per100", "src", "parts") if k in node]
    if len(sources) != 1:
        problems.error(nid, 'give exactly one of "per100", "src" (one USDA row) or "parts"')
        return None
    result = None
    if "per100" in node:
        per = node["per100"]
        if not isinstance(per, dict) or any(not isinstance(per.get(k), (int, float)) for k in MACROS):
            problems.error(nid, "per100 needs numbers kcal, p, f, c")
            return None
        if not node.get("source"):
            problems.error(nid, 'explicit per100 needs "source" (name and URL)')
        result = ({k: float(per[k]) for k in MACROS}, {})
    elif "src" in node:
        src = node["src"]
        if not isinstance(src, str) or not src.startswith("fdc:"):
            problems.error(nid, 'src must be "fdc:<id>"')
            return None
        inner = resolve(src, nodes, usda, problems, cache, stack + (nid,))
        if inner is None:
            return None
        result = (dict(inner[0]), dict(inner[1]))
    else:
        parts = node["parts"]
        if not isinstance(parts, list) or not parts:
            problems.error(nid, "parts must be a non-empty list")
            return None
        total = {k: 0.0 for k in MACROS}
        hidden = {}
        grams = 0.0
        for part in parts:
            if not (isinstance(part, list) and 2 <= len(part) <= 3 and isinstance(part[0], str)
                    and isinstance(part[1], (int, float)) and part[1] > 0):
                problems.error(nid, f'bad part {part}: use ["fdc:<id>" or an id, grams] or [..., grams, "oil"|"sugar"|"sauce"]')
                continue
            ref, g = part[0], float(part[1])
            if len(part) == 3 and part[2] not in HIDDEN:
                problems.error(nid, f'part {part}: third value must be one of {", ".join(HIDDEN)}')
                continue
            inner = resolve(ref, nodes, usda, problems, cache, stack + (nid,))
            if inner is None:
                continue
            for k in MACROS:
                total[k] += inner[0][k] * g / 100
            if len(part) == 3:
                hidden[part[2]] = hidden.get(part[2], 0.0) + g
            else:
                for k, v in inner[1].items():
                    hidden[k] = hidden.get(k, 0.0) + v * g / 100
            grams += g
        if grams <= 0:
            return None
        per100 = {k: total[k] * 100 / grams for k in MACROS}
        refs = {part[0] for part in parts if isinstance(part, list) and part and isinstance(part[0], str)}
        if len(refs) == 1:
            # One row in parts (a split component, or an item built from one):
            # its kcal and macros are that row's exactly, with no rounding noise.
            inner = cache.get(next(iter(refs)))
            if inner is not None:
                per100 = dict(inner[0])
        result = (per100, {k: v * 100 / grams for k, v in hidden.items()})
        node["_grams"] = grams
    cache[nid] = result
    return result


def size_word_problem(word):
    """Why a piece or serving word can't follow a count, or None when it's a plain noun phrase."""
    word = unicodedata.normalize("NFC", word)
    if word != " ".join(word.split()):
        return "remove the extra spaces"
    if len(word) > SIZE_WORD_MAX:
        return f"{len(word)} characters, at most {SIZE_WORD_MAX}"
    bad = sorted({ch for ch in word if not (ch.isalpha() or ch in " -")})
    if bad:
        return f"letters, spaces and hyphens only: no digits, parentheses, commas, plus signs or slashes ({''.join(bad)})"
    words = word.casefold().split()
    if words[0] in QUANTITY_WORDS:
        return f'starts with the quantity word "{words[0]}"'
    joins = [w for w in words if w in CONNECTORS]
    if joins:
        return f'"{joins[0]}" adds a second thing'
    return None


def check_item(nid, node, per100, problems):
    for lang in ("en", "vi"):
        if not isinstance(node.get(lang), str) or not node[lang].strip():
            problems.error(nid, f'needs a "{lang}" name')
        elif len(node[lang].strip()) > NAME_MAX:
            problems.error(nid, f'the "{lang}" name has {len(node[lang].strip())} characters; the server cuts names at {NAME_MAX}')
    if not ITEM_ID.match(nid):
        problems.error(nid, "item ids are lowercase ascii: a slug, or <cuisine>.<slug>")
    kind = node.get("kind")
    if kind not in ("food", "dish"):
        problems.error(nid, 'kind must be "food" or "dish"')
    if kind == "dish" and not node.get("cuisine"):
        problems.error(nid, 'a dish needs "cuisine" (ISO 3166 alpha-2 country code in lowercase, or "intl")')
    if kind == "dish" and ("." not in nid or nid.split(".")[0] != node.get("cuisine")):
        problems.error(nid, "a dish id is <cuisine>.<slug>")
    unit = node.get("unit")
    if unit not in ("piece", "g"):
        problems.error(nid, 'unit must be "piece" (counted) or "g" (by amount)')
        return None
    size_key = "piece" if unit == "piece" else "serving"
    size = node.get(size_key)
    if not isinstance(size, dict):
        problems.error(nid, f'unit "{unit}" needs "{size_key}": {{"en": ..., "vi": ...}}')
        return None
    for lang in ("en", "vi"):
        if not isinstance(size.get(lang), str) or not size[lang].strip():
            problems.error(nid, f'{size_key} needs an "{lang}" word (e.g. "bowl"/"tô", "egg"/"quả")')
            continue
        why = size_word_problem(size[lang])
        if why:
            problems.error(nid, f'{size_key} word "{size[lang]}": {why}. The app writes "2 <word>s" and '
                                f'"≈ ¾ <word>": use a plain noun ("can", "slice", "bowl", "lon", "lát", "tô") '
                                f'and move the detail into the name or "note"')
    grams = node.get("_grams")
    if grams is not None:
        if "g" in size and abs(size["g"] - grams) > max(1.0, 0.02 * grams):
            problems.error(nid, f"{size_key}.g is {size['g']} but the parts add up to {grams:g} g: parts describe exactly one {size_key}; leave g out")
        g = grams
    else:
        g = size.get("g")
        if not isinstance(g, (int, float)) or g <= 0:
            problems.error(nid, f"{size_key} needs g (edible grams per {size_key})")
            return None
    if per100 is not None:
        if per100["kcal"] > 900 or per100["kcal"] < 0:
            problems.error(nid, f"{per100['kcal']:.0f} kcal per 100 g is impossible")
        atwater = 4 * per100["p"] + 4 * per100["c"] + 9 * per100["f"]
        if per100["kcal"] > 40 and abs(atwater - per100["kcal"]) > 0.3 * per100["kcal"] and node.get("cat") not in ("alcohol", "drink"):
            problems.warn(nid, f"kcal {per100['kcal']:.0f}/100 g vs 4P+4C+9F {atwater:.0f}: check the rows")
        serving_kcal = per100["kcal"] * g / 100
        if serving_kcal > 2500:
            problems.warn(nid, f"{serving_kcal:.0f} kcal per {size_key}: too big?")
    return g


def report_line(nid, node, per100, hidden100, g, problems):
    if per100 is None or g is None:
        return f"{nid}: (not computed)"
    unit = node["unit"]
    size = node["piece"] if unit == "piece" else node["serving"]
    k = per100["kcal"] * g / 100
    line = (f"{nid} | {node.get('vi', '')} | {unit} {g:g} g ({size.get('en', '')}) | {k:.0f} kcal"
            f" P{per100['p'] * g / 100:.1f} F{per100['f'] * g / 100:.1f} C{per100['c'] * g / 100:.1f}"
            f" | {per100['kcal']:.0f}/100g")
    if hidden100:
        line += " | hidden " + ", ".join(f"{c} {v * g / 100:.0f} g" for c, v in sorted(hidden100.items()))
    for ref in node.get("check") or []:
        try:
            per = ref.get("per", "serving")
            base = k if per in ("serving", "piece") else per100["kcal"]
            dev = (base - float(ref["kcal"])) / float(ref["kcal"]) * 100
            line += f" | check {ref['kcal']}/{per} ({ref.get('src', '?')}) {dev:+.0f}%"
            if abs(dev) > 25 and not node.get("note"):
                problems.warn(nid, f"{dev:+.0f}% from {ref.get('src', '?')} ({ref['kcal']} kcal/{per}): fix, or explain in \"note\"")
        except (KeyError, TypeError, ValueError, ZeroDivisionError):
            problems.error(nid, 'check entries are {"kcal": n, "per": "serving"|"piece"|"100g", "src": "...", "url": "..."}')
    return line


def warn_repeated_names(nodes, order, problems):
    """Two items with the same English or Vietnamese name look the same in search."""
    for lang in ("en", "vi"):
        seen = {}
        for nid in order:
            node, _name, kind = nodes[nid]
            if kind != "item" or not isinstance(node.get(lang), str):
                continue
            key = " ".join(unicodedata.normalize("NFC", node[lang]).split()).casefold()
            if key in seen:
                problems.warn(nid, f'same {lang} name as {seen[key]} ("{node[lang].strip()}"): make one more specific')
            else:
                seen[key] = nid


def is_split(node):
    """One USDA row in parts with its fat or sugar share tagged: a split component."""
    parts = node.get("parts")
    if not isinstance(parts, list) or not parts or not all(isinstance(p, list) and len(p) >= 2 for p in parts):
        return False
    refs = {p[0] for p in parts}
    first = parts[0][0]
    return (len(refs) == 1 and isinstance(first, str) and first.startswith("fdc:")
            and any(len(p) == 3 and p[2] in ("oil", "sugar") for p in parts))


def warn_hidden_rows(nodes, order, usda, problems):
    """A USDA row that a split component splits, or one with the same per-100 g
    values, hides its added fat or sugar wherever it's used untagged (a recipe
    part, or a single-row item's src) and counts its whole weight when it's
    tagged "oil" or "sugar"."""
    same = {}
    for fid, row in usda.items():
        same.setdefault(tuple(row[k] for k in MACROS), []).append(fid)
    covered = {}  # "fdc:<id>" -> (the split row, a split component, what it tags)
    for nid in order:
        node, _name, kind = nodes[nid]
        if kind != "component" or not is_split(node):
            continue
        ref = node["parts"][0][0]
        tags = {p[2] for p in node["parts"] if len(p) == 3}
        what = " and ".join(w for t, w in (("oil", "added fat"), ("sugar", "added sugar")) if t in tags)
        row = usda.get(ref[4:])
        if row is not None:
            for fid in same[tuple(row[k] for k in MACROS)]:
                covered.setdefault("fdc:" + fid, (ref, nid, what))
    for nid in order:
        node, _name, _kind = nodes[nid]
        if is_split(node):
            continue
        natural = node.get("natural", [])
        if not (isinstance(natural, list) and all(isinstance(r, str) and r.startswith("fdc:") for r in natural)):
            problems.error(nid, '"natural" lists the rows ("fdc:<id>") a recipe uses untagged on purpose')
            natural = []
        uses = []
        if isinstance(node.get("src"), str):
            uses.append((node["src"], None, True))
        for part in node.get("parts") or []:
            if isinstance(part, list) and len(part) in (2, 3) and isinstance(part[0], str):
                uses.append((part[0], part[2] if len(part) == 3 else None, False))
        for ref in natural:
            if not any(r == ref and tag is None and not src for r, tag, src in uses):
                problems.warn(nid, f'"natural" lists {ref}, but no untagged part uses it')
        for ref, tag, src in uses:
            if ref not in covered or tag == "sauce" or (tag is None and not src and ref in natural):
                continue
            row, comp, what = covered[ref]
            alias = "" if ref == row else f" (the same values as {row})"
            if src:
                problems.warn(nid, f"is {ref}{alias} alone, so it shows none of the {what} that {comp} tags: "
                                   f"build it from a split component of your group")
            elif tag is None:
                problems.warn(nid, f"uses {ref}{alias} untagged, which hides the {what} that {comp} tags: use a "
                                   f'split component of your group, or list the row in "natural" and say why in "note"')
            else:
                problems.warn(nid, f'tags {ref}{alias} "{tag}" by its whole weight, but only its share is '
                                   f"{tag}: use a split component of your group (as {comp}), untagged")


def content_version(compiled):
    """The table's version: a number from a hash of the compiled items, so it
    changes exactly when what the server and the app read changes. 31 bits,
    so it fits a signed 32-bit integer anywhere it is stored."""
    text = json.dumps(compiled, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    return (int(hashlib.sha256(text.encode("utf-8")).hexdigest()[:8], 16) & 0x7FFFFFFF) or 1


def run(paths, compile_outputs):
    problems = Problems()
    usda = load_usda()
    nodes, order = load_groups(paths, problems)
    cache = {}
    lines, compiled = [], []
    for nid in order:
        node, name, kind = nodes[nid]
        got = resolve(nid, nodes, usda, problems, cache)
        if kind == "component":
            if not COMPONENT_ID.match(nid):
                problems.error(nid, "component ids look like <group>.c.<slug>")
            for lang in ("en", "vi"):
                if not node.get(lang):
                    problems.error(nid, f'component needs an "{lang}" name')
            continue
        per100, hidden100 = got if got else (None, {})
        g = check_item(nid, node, per100, problems)
        lines.append(report_line(nid, node, per100, hidden100, g, problems))
        if per100 is not None and g is not None:
            unit = node["unit"]
            size = dict(node["piece"] if unit == "piece" else node["serving"])
            size["g"] = round(g, 1)
            entry = {
                "id": nid, "kind": node["kind"], "en": node["en"].strip(), "vi": node["vi"].strip(),
                "unit": unit, "size": {"g": size["g"], "en": size["en"], "vi": size["vi"]},
                "per100": {k: round(per100[k], 1) for k in MACROS},
            }
            if node.get("cuisine"):
                entry["cuisine"] = node["cuisine"]
            if node.get("cat"):
                entry["cat"] = node["cat"]
            if node.get("aka"):
                entry["aka"] = [a for a in node["aka"] if isinstance(a, str)][:6]
            hidden = {c: round(v, 1) for c, v in hidden100.items() if v >= 0.05}
            if hidden:
                entry["hidden100"] = hidden
            compiled.append(entry)
    warn_repeated_names(nodes, order, problems)
    warn_hidden_rows(nodes, order, usda, problems)
    print("\n".join(lines))
    print()
    for text in problems.warnings + problems.errors:
        print(text)
    print(f"\n{len(lines)} items, {len(problems.errors)} errors, {len(problems.warnings)} warnings")
    if compile_outputs:
        if problems.errors:
            print("not written: fix the errors first")
            return 1
        table = {"version": content_version(compiled),
                 "source": "USDA FoodData Central (public domain) and MUSQ recipes", "items": compiled}
        text = json.dumps(table, ensure_ascii=False, separators=(",", ":"))
        for out in OUTPUTS:
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with open(out, "w", encoding="utf-8") as fh:
                fh.write(text)
            print("wrote", os.path.relpath(out, ROOT), f"{len(text) / 1024:.0f} KB")
        print(f"{len(compiled)} items, version {table['version']}")
    return 1 if problems.errors else 0


# MARK: Food names in a third language (2026-12-15)
#
# The table carries English and Vietnamese. Another app language gets an app-only
# file, GymWorkout/Resources/FoodNames-<tag>.json (flat, not in an .lproj), read
# by FoodNames.swift: each food's name and other names by table id, and the size
# words by their English word in the plural forms the language needs. The format
# and the steps are in README.md. FoodTable.json and its version don't change.

NAMES_VERSION = 1
NAMES_DIR = os.path.join(ROOT, "GymWorkout", "Resources")
APP_TABLE = OUTPUTS[1]
# What the template puts before every word still to translate; the app reads a
# word with it as missing and shows the English one.
UNTRANSLATED = "[translate]"
LANGUAGE_TAG = re.compile(r"^[a-z]{2,3}(-[A-Z][a-z]{3})?(-([A-Z]{2}|[0-9]{3}))?$")


def plural_categories(tag):
    """The forms a size word needs, as the app picks them (FoodLanguage.pluralCategory):
    none but "other" in Japanese, Korean and Chinese; "one" and "other" elsewhere
    (Spanish "one" for exactly 1, Brazilian Portuguese below 2, others as English, up to 1)."""
    code = tag.replace("_", "-").lower().split("-")[0]
    return ("other",) if code in ("ja", "ko", "zh") else ("one", "other")


def english_plural(word):
    """An English size word in the plural, as FoodAmount.plural writes it in the app."""
    head_end = len(word)
    for marker in (" (", ",", " of ", " with ", " in "):
        at = word.find(marker)
        if 0 <= at < head_end:
            head_end = at
    head = word[:head_end]
    noun_start = head.rfind(" ") + 1
    noun = head[noun_start:]
    if not noun:
        return word
    lower = noun.lower()
    irregular = {"leaf": "leaves", "loaf": "loaves", "half": "halves", "knife": "knives",
                 "potato": "potatoes", "tomato": "tomatoes", "mango": "mangoes",
                 "fish": "fish", "sushi": "sushi", "mochi": "mochi", "tofu": "tofu"}
    if lower in irregular:
        plural = irregular[lower]
        if noun[:1].isupper():
            plural = plural[:1].upper() + plural[1:]
    elif lower.endswith(("s", "x", "z", "ch", "sh")):
        plural = noun + "es"
    elif lower.endswith("y") and len(lower) > 1 and lower[-2] not in "aeiou":
        plural = noun[:-1] + "ies"
    else:
        plural = noun + "s"
    return head[:noun_start] + plural + word[head_end:]


def names_tag(tag):
    """The language tag as files name it, or exits with why it can't be one."""
    if not LANGUAGE_TAG.match(tag):
        sys.exit(f'"{tag}" is not a language tag like es, pt-BR, ja, ko or zh-Hant')
    if tag in ("en", "vi"):
        sys.exit(f"{tag} is in FoodTable.json itself: no FoodNames file")
    return tag


def names_path(tag, path=None):
    return path or os.path.join(NAMES_DIR, f"FoodNames-{tag}.json")


def app_table():
    """The table the app reads: its foods by id, and its English size words in order."""
    table = json.load(open(APP_TABLE, encoding="utf-8"))
    foods = {item["id"]: item for item in table["items"]}
    sizes = sorted({item["size"]["en"].strip() for item in table["items"] if item["size"]["en"].strip()},
                   key=str.casefold)
    return foods, sizes


def is_marked(text):
    return isinstance(text, str) and text.strip().startswith(UNTRANSLATED)


def names_template(tag, out):
    """Writes every food and size word, each in English after the mark. A file already
    there keeps its translated words: the template adds what the table has added."""
    foods, sizes = app_table()
    old = {}
    if os.path.exists(out):
        try:
            old = json.load(open(out, encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            sys.exit(f"{out} is not valid JSON ({exc}): fix or move it first")
    old_foods, old_sizes = old.get("foods") or {}, old.get("sizes") or {}
    kept_foods = kept_sizes = 0
    names = {}
    for fid, item in foods.items():
        before = old_foods.get(fid)
        if isinstance(before, dict) and isinstance(before.get("name"), str) and not is_marked(before["name"]):
            names[fid] = {"name": before["name"], "aka": [a for a in before.get("aka") or [] if isinstance(a, str)]}
            kept_foods += 1
        else:
            names[fid] = {"name": f"{UNTRANSLATED} {item['en'].strip()}", "aka": []}
    words = {}
    categories = plural_categories(tag)
    for english in sizes:
        before = old_sizes.get(english)
        forms = {}
        for category in categories:
            said = english_plural(english) if category == "other" and len(categories) > 1 else english
            known = before.get(category) if isinstance(before, dict) else None
            forms[category] = known if isinstance(known, str) and known.strip() and not is_marked(known) \
                else f"{UNTRANSLATED} {said}"
        if any(not is_marked(v) for v in forms.values()):
            kept_sizes += 1
        words[english] = forms
    dropped = sorted(set(old_foods) - set(foods))
    text = json.dumps({"version": NAMES_VERSION, "language": tag, "sizes": words, "foods": names},
                      ensure_ascii=False, indent=1) + "\n"
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        fh.write(text)
    print(f"wrote {out}: {len(names)} foods ({kept_foods} kept), {len(words)} size words ({kept_sizes} kept), "
          f"forms {'/'.join(categories)}")
    if dropped:
        print(f"left out {len(dropped)} foods the table no longer has: {', '.join(dropped[:10])}")
    print(f'translate every word after "{UNTRANSLATED}" and remove the mark, then: build.py names-check {tag}')
    return 0


def names_check(tag, path):
    """Checks a FoodNames file against the table. Errors stop it shipping; words still
    marked or left out are warnings (the app shows English for them)."""
    problems = Problems()
    name = os.path.basename(path)
    try:
        data = json.load(open(path, encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"ERROR {name}: not valid JSON: {exc}")
        return 1
    if not isinstance(data, dict):
        print(f'ERROR {name}: needs {{"version": 1, "language": "{tag}", "sizes": {{...}}, "foods": {{...}}}}')
        return 1
    foods, sizes = app_table()
    if data.get("version") != NAMES_VERSION:
        problems.error(name, f'"version" is {data.get("version")!r}: the app reads {NAMES_VERSION} only')
    if data.get("language") != tag:
        problems.error(name, f'"language" is {data.get("language")!r}, the file is for "{tag}"')
    for key in sorted(set(data) - {"version", "language", "sizes", "foods"}):
        problems.warn(name, f'"{key}" is not read')

    # Foods: ids the table has, names that fit and tell foods apart.
    named, marked, seen = 0, 0, {}
    file_foods = data.get("foods")
    if not isinstance(file_foods, dict):
        problems.error(name, '"foods" needs {"<food id>": {"name": "...", "aka": [...]}}')
        file_foods = {}
    for fid, food in file_foods.items():
        where = f"foods.{fid}"
        if fid not in foods:
            problems.error(where, "the table has no food with this id")
            continue
        if not isinstance(food, dict) or not isinstance(food.get("name"), str):
            problems.error(where, 'needs {"name": "...", "aka": [...]}')
            continue
        text = unicodedata.normalize("NFC", food["name"].strip())
        if is_marked(text):
            marked += 1
        elif not text:
            problems.error(where, "empty name (leave the food out to show its English name)")
        else:
            named += 1
            if len(text) > NAME_MAX:
                problems.error(where, f"name is {len(text)} characters, at most {NAME_MAX}")
            folded = text.casefold()
            if folded in seen:
                problems.error(where, f'"{text}" is also the name of {seen[folded]}: names tell foods apart')
            else:
                seen[folded] = fid
            if text.casefold() == foods[fid]["en"].strip().casefold():
                problems.warn(where, f'"{text}" is the English name: leave it out if it stays English')
        aka = food.get("aka", [])
        if not isinstance(aka, list) or not all(isinstance(a, str) for a in aka):
            problems.error(where, '"aka" needs a list of names')
            continue
        for other in aka:
            other = other.strip()
            if not other or is_marked(other):
                problems.warn(where, f'other name "{other}" is empty or marked: it is not read')
            elif len(other) > NAME_MAX:
                problems.error(where, f'other name "{other[:30]}…" is {len(other)} characters, at most {NAME_MAX}')
    missing = [fid for fid in foods if fid not in file_foods]

    # Size words: the table's English words, every form the language needs.
    categories = plural_categories(tag)
    file_sizes = data.get("sizes")
    if not isinstance(file_sizes, dict):
        problems.error(name, '"sizes" needs {"<English size word>": {"one": "...", "other": "..."}}')
        file_sizes = {}
    words, words_marked, owner = 0, 0, {}
    for english, forms in file_sizes.items():
        where = f'sizes."{english}"'
        if english not in sizes:
            problems.error(where, "no table food has this English size word")
            continue
        if not isinstance(forms, dict) or not all(isinstance(v, str) for v in forms.values()):
            problems.error(where, f'needs {{{", ".join(f"{c!r}: ..." for c in categories)}}}')
            continue
        for extra in sorted(set(forms) - set(categories)):
            problems.error(where, f'"{extra}": {tag} needs {" and ".join(categories)} only')
        done = {c: forms[c].strip() for c in categories if isinstance(forms.get(c), str)
                and forms[c].strip() and not is_marked(forms[c])}
        if not done:
            words_marked += 1
            continue
        lacking = [c for c in categories if c not in done]
        if lacking:
            problems.error(where, f'needs its "{lacking[0]}" form too ({tag}: {" and ".join(categories)})')
            continue
        words += 1
        for category, word in done.items():
            why = size_word_problem(word)
            if why:
                problems.error(f"{where}.{category}", f'"{word}": {why}')
            # The app finds a word's other forms by the word: one word, one set.
            if word in owner and file_sizes[owner[word]] != forms:
                problems.warn(f"{where}.{category}",
                              f'"{word}" is also a form of "{owner[word]}" with other forms: amounts use the first')
            owner.setdefault(word, english)
    missing_sizes = [w for w in sizes if w not in file_sizes]

    for text in problems.warnings + problems.errors:
        print(text)
    print(f"\n{name}: {named} of {len(foods)} foods named ({marked} still marked, {len(missing)} left out), "
          f"{words} of {len(sizes)} size words ({words_marked} still marked, {len(missing_sizes)} left out), "
          f"forms {'/'.join(categories)}")
    print(f"{len(problems.errors)} errors, {len(problems.warnings)} warnings")
    return 1 if problems.errors else 0


def names_arguments(args):
    """[tag, maybe a file] from `names-template es --out FILE` or `names-check es FILE`."""
    if not args:
        print(__doc__)
        sys.exit(2)
    tag = names_tag(args[0])
    rest = args[1:]
    if rest[:1] == ["--out"]:
        rest = rest[1:]
    if len(rest) > 1:
        print(__doc__)
        sys.exit(2)
    return tag, names_path(tag, rest[0] if rest else None)


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "names-template":
        sys.exit(names_template(*names_arguments(sys.argv[2:])))
    if len(sys.argv) >= 3 and sys.argv[1] == "names-check":
        sys.exit(names_check(*names_arguments(sys.argv[2:])))
    if len(sys.argv) >= 3 and sys.argv[1] == "check":
        sys.exit(run(sys.argv[2:], False))
    if len(sys.argv) == 2 and sys.argv[1] == "compile":
        sys.exit(run(sorted(glob.glob(os.path.join(HERE, "src", "*.json"))), True))
    print(__doc__)
    sys.exit(2)
