#!/usr/bin/env python3
"""The App Store pictures of every language, for iPhone (1290x2796) and iPad (2064x2752): the five of 2026-12-25 on the app's
new pages, and a sixth, the workout. The seven of 1.8 (2026-12-23) are --set 1.8.

  make_set.py iphone|ipad|both [--lang en,vi,...] [--raw raw] [--out out] [--theme orange|green] [--set new|1.8]
                                      composes raw/<device>_<language>_<n>.png
  make_set.py check [--lang ...]      the words alone: does each headline and subtitle keep its size? No picture needed.
  make_set.py sheet FILE.jpg --device iphone --lang en,vi,...   one row a language, to look at

The words are in words/<language>.json: "pictures" has line1 / line2 (orange) / sub (two lines) for each screen; "scan" and
"chat" are what shoot.py puts into the app. The look is compose.py's: SF Pro, Vietnamese in capitals; Korean, Japanese and
Traditional Chinese are drawn by the system (systemtext.swift)."""
import functools
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

import compose as C

HERE = os.path.dirname(os.path.abspath(__file__))
LANGS = ["en", "vi", "es", "es-MX", "pt-BR", "de", "fr", "it", "id", "ko", "ja", "zh-Hant"]
WORDS = {"es-MX": "es"}         # the same words over a phone with Mexico's numbers and times
# In the App Store's order; the raw pictures keep the numbers shoot.py gives them.
SETS = {"new": [("lift", "3D-Lifts"), ("stretch", "Stretches"), ("lesson", "Foundations"), ("today", "Today"), ("scan", "AI-Meal-Scan"),
                ("player", "Workout")],
        "1.8": [("lift", "3D-Lifts"), ("xray", "X-Ray"), ("day", "Today"), ("scan", "Meal-Scan"), ("coach", "AI-Coach"),
                ("food", "Food-Plan"), ("progress", "Progress")]}
SCREENS = SETS["new"]
RAW = {"today": 1, "day": 1, "scan": 2, "coach": 3, "food": 4, "lift": 5, "progress": 6, "xray": 7, "stretch": 8, "lesson": 9, "player": 10}
THEME = "orange"
SYSTEM = {"ko", "ja", "zh-Hant"}
# Their letters fill the whole line, so the same size looks bigger than a Latin capital's: a little smaller, more room between.
SYSTEM_HEAD, SYSTEM_SUB, SYSTEM_PITCH, SYSTEM_SUB_PITCH = 0.88, 0.92, 1.17, 1.28


def words(lang):
    return json.load(open(os.path.join(HERE, "words", WORDS.get(lang, lang) + ".json"), encoding="utf-8"))


def system_lines(lines):
    """Measures (and with "out" draws) lines with systemtext.swift; compiled into raw/, which git ignores."""
    src, exe = os.path.join(HERE, "systemtext.swift"), os.path.join(HERE, "raw", ".systemtext")
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
        os.makedirs(os.path.dirname(exe), exist_ok=True)
        subprocess.run(["swiftc", "-O", src, "-o", exe], check=True)
    return json.loads(subprocess.run([exe], input=json.dumps(lines), capture_output=True, text=True, check=True).stdout)


def system_fit(texts, lang, weight, size, track, max_w):
    line = lambda t, s: dict(text=t, lang=lang, size=s, weight=weight, track=track, color=[0, 0, 0])
    widest = max(m["width"] for m in system_lines([line(t, size) for t in texts]))
    return size if widest <= max_w else int(size * max_w / widest)


def system_text(canvas, item, L, lang):
    """The headline and the subtitle in the system font; returns where the subtitle ends."""
    W, track = L["W"], -0.01
    T = C.THEMES[item["theme"]]
    head = item.get("head") or system_fit([item["line1"], item["line2"]], lang, "heavy", round(L["head"] * SYSTEM_HEAD), track, L["max_text"])
    sub = item.get("sub_size") or system_fit(item["sub"], lang, "medium", round(L["sub"] * SYSTEM_SUB), 0, L["max_text"])
    rows = [(item["line1"], head, "heavy", track, T["ink"]), (item["line2"], head, "heavy", track, T["accent"])]
    rows += [(t, sub, "medium", 0, T["sub"]) for t in item["sub"]]
    tmp = [os.path.join(HERE, "raw", ".line%d_%d.png" % (os.getpid(), i)) for i in range(len(rows))]
    sizes = system_lines([dict(text=t, lang=lang, size=s, weight=w, track=k, color=list(c), out=o)
                          for (t, s, w, k, c), o in zip(rows, tmp)])
    # Line 1's baseline: its letters are about 0.84 of the size tall. They start a little higher than a Latin headline,
    # so that the subtitle ends as far above the phone as in the other languages.
    y = L["cap_top"] + round(0.71 * head)
    for i, ((t, s, w, k, c), m, o) in enumerate(zip(rows, sizes, tmp)):
        if i == 1:
            y += round(head * SYSTEM_PITCH)
        elif i == 2:
            y += round(0.05 * head) + L["sub_gap"] + round(0.84 * sub)
        elif i > 2:
            y += round(sub * SYSTEM_SUB_PITCH)
        img = Image.open(o).convert("RGBA")
        canvas.alpha_composite(img, (round((W - m["width"]) / 2) - 20, round(y - m["baseline"])))
        os.remove(o)
    return y + round(0.12 * sub)


def type_sizes(lang, p, L):
    """How large one picture's headline and subtitle can be set."""
    if lang in SYSTEM:
        return (system_fit([p["line1"], p["line2"]], lang, "heavy", round(L["head"] * SYSTEM_HEAD), -0.01, L["max_text"]),
                system_fit(p["sub"], lang, "medium", round(L["sub"] * SYSTEM_SUB), 0, L["max_text"]))
    up = lang == "vi"
    two = [p[k].upper() if up else p[k] for k in ("line1", "line2")]
    font = "/Library/Fonts/SF-Pro-Display-Black.otf" if up else C.BLACK_FONT
    return (C.fit(two, font, L["head"], -0.03 if up else L["track"], L["max_text"]).size,
            C.fit(p["sub"], C.SUB_FONT, L["sub"], -0.005, L["max_text"]).size)


@functools.lru_cache(None)
def one_size(lang, kind):
    """The pictures stand side by side in the App Store: every headline of a language in the size of its longest one, the
    subtitles too."""
    pictures = words(lang)["pictures"]
    both = [type_sizes(lang, pictures[s], C.LAYOUT[kind]) for s, _ in SCREENS if s in pictures]
    return {"head": min(h for h, _ in both), "sub_size": min(s for _, s in both)}


def picture(device, lang, screen, shot):
    """One finished picture. `shot`: the raw screenshot's path."""
    kind = {"iphone": "iphone", "ipad": "ipadp"}[device]
    item = dict(words(lang)["pictures"][screen], shot=shot, device=kind, upper=lang == "vi", theme=THEME)
    if SCREENS is not SETS["1.8"]:
        item.update(one_size(lang, kind))
    if device == "ipad":
        # iPadOS's own mark for resizing the window, in the corner. The clock and the date stay: each language's own.
        # Two boxes, clear of a button that ends just above and beside it.
        item["mend"] = [[2030, 2690, 2058, 2746], [2003, 2699, 2036, 2746]]
    return C.compose(item, "", text=(lambda canvas, L: system_text(canvas, item, L, lang)) if lang in SYSTEM else None)


def check(langs):
    bad = 0
    L = C.LAYOUT["iphone"]
    for lang in langs:
        w = words(lang)
        for screen, _ in SCREENS:
            p = w["pictures"][screen]
            notes = []
            if len(p["sub"]) != 2:
                notes.append("the subtitle needs two lines")
            full, sub_full = (round(L["head"] * SYSTEM_HEAD), round(L["sub"] * SYSTEM_SUB)) if lang in SYSTEM else (L["head"], L["sub"])
            head, sub = type_sizes(lang, p, L)
            if head < (0.66 if lang == "vi" else 0.76) * full:
                notes.append("headline too long")
            if sub < 0.86 * sub_full:
                notes.append("subtitle too long")
            bad += bool(notes)
            print("%-8s %-9s headline %3d of %d  subtitle %2d of %d  %s | %s | %s   %s" % (
                lang, screen, head, full, sub, sub_full, p["line1"], p["line2"], " / ".join(p["sub"]),
                "<- " + ", ".join(notes) if notes else "ok"))
    print("to fix:", bad)
    return bad


def sheet(path, device, langs, out):
    rows = []
    h = 900
    for lang in langs:
        row = [Image.open(os.path.join(out, name(device, lang, i))).convert("RGB") for i in range(len(SCREENS))]
        rows.append([r.resize((round(r.width * h / r.height), h), Image.LANCZOS) for r in row])
    w = rows[0][0].width
    c = Image.new("RGB", (len(SCREENS) * (w + 16) + 16, len(langs) * (h + 60) + 16), (120, 120, 124))
    d = ImageDraw.Draw(c)
    f = ImageFont.truetype(C.SUB_FONT, 34)
    for y, (lang, row) in enumerate(zip(langs, rows)):
        d.text((18, y * (h + 60) + 12), lang, font=f, fill="white")
        for x, r in enumerate(row):
            c.paste(r, (16 + x * (w + 16), y * (h + 60) + 58))
    c.save(path, quality=88)
    print(path, c.size)


def name(device, lang, i):
    return os.path.join(lang, "%s-%s-%02d-%s.png" % ({"iphone": "iPhone", "ipad": "iPad"}[device], lang, i + 1, SCREENS[i][1]))


def main():
    global SCREENS, THEME
    a = sys.argv[1:]

    def option(key, default):
        return a[a.index(key) + 1] if key in a else default
    langs = option("--lang", ",".join(LANGS)).split(",")
    out = os.path.join(HERE, option("--out", "out"))
    SCREENS, THEME = SETS[option("--set", "new")], option("--theme", THEME)
    if a[0] == "check":
        sys.exit(1 if check(langs) else 0)
    if a[0] == "sheet":
        return sheet(a[1], option("--device", "iphone"), langs, out)
    only = option("--screens", "").split(",") if "--screens" in a else [s for s, _ in SCREENS]
    for device in ("iphone", "ipad") if a[0] == "both" else (a[0],):
        for lang in langs:
            os.makedirs(os.path.join(out, lang), exist_ok=True)
            for i, (screen, _) in enumerate(SCREENS):
                if screen not in only:
                    continue
                shot = os.path.join(HERE, option("--raw", "raw"), "%s_%s_%d.png" % (device, lang, RAW[screen]))
                img = picture(device, lang, screen, shot)
                assert img.size == {"iphone": (1290, 2796), "ipad": (2064, 2752)}[device]
                img.save(os.path.join(out, name(device, lang, i)))
            print(device, lang, "done", flush=True)


if __name__ == "__main__":
    main()
