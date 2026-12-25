#!/usr/bin/env python3
"""tour.py <views.json> <out dir> [--lang vi] [--sheets [cols]]
One launch of the lab app, one screenshot per view (~4 s each instead of ~12 s with a launch each). Build with TOUR=1 first.

views.json: a list of [file name, exercise, stance, cue, still seconds, kind, width]; the last two may be left out.
  stance  the picker's index (0 = the first), or its label for kind "map"
  cue     "" = the plain trainer, else that cue's mistake view
  kind    "" trainer | "setup" its Setup drawer open | "map" Muscles Worked | "hist" the exercise's history page |
          "log" the workout's page of it | "xray" the x-ray demo of the cue | "lib" the Exercises tab searched for the name |
          "stretch" a stretch's player (exercise = its id, stance 1 = the second side) |
          "tile" its library tile on white (cue = "yaw,zoom,x,y,z,pitch") | "stretches" the Exercises tab on its stretches
  width   "" this phone | 375 a narrower phone | "pad820" the iPad layout in a column of 820 pt
--lang    vi, es, pt-BR, ko, ja, zh-Hant, de, fr, it, id (English without it)
--sheets  a contact sheet per exercise and stance as well: <out dir>/sheet_NN.jpg

Holds the lab's lock ($LAB/lock, like lock.sh). LAB and SIM come from the environment, as for the other lab scripts."""
import json
import os
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
APP = "com.SamCorp.GymWorkout"
REGION = {"en": "en_US", "vi": "vi_VN", "es": "es_ES", "pt-BR": "pt_BR", "ko": "ko_KR", "ja": "ja_JP", "zh-Hant": "zh_TW",
          "de": "de_DE", "fr": "fr_FR", "it": "it_IT", "id": "id_ID"}


def setting(name):
    """LAB / SIM as env.sh works them out."""
    return subprocess.run(["zsh", "-c", f"source '{HERE}/../env.sh' >/dev/null 2>&1; print -r -- ${name}"],
                          capture_output=True, text=True).stdout.strip()


def simctl(*args, env=None):
    return subprocess.run(["xcrun", "simctl", *args], capture_output=True, text=True, env=env)


def blank(png):
    """A white tile without its model: on a busy Mac the model can come in after the view has reported itself."""
    from PIL import Image
    im = Image.open(png).convert("L")
    lo, hi = im.crop((im.width // 4, im.height // 3, im.width * 3 // 4, im.height * 2 // 3)).getextrema()
    return hi - lo < 40


def shoot(views, out, lang, lab, sim):
    spec = os.path.join(lab, "tour_%d.txt" % os.getpid())
    with open(spec, "w", encoding="utf-8") as f:
        for v in views:
            name, exercise, stance, cue, still, kind, width = (list(v) + ["", ""])[:7]
            f.write("|".join(str(x) for x in (exercise, stance, cue, still, kind, width)) + "\n")
    lock = os.path.join(lab, "lock")
    while True:
        try:
            os.mkdir(lock)
            break
        except FileExistsError:
            time.sleep(1.5)
    late = []
    try:
        env = {**os.environ, "SIMCTL_CHILD_HARNESS_TOUR": spec, "SIMCTL_CHILD_DEBUG_PREMIUM": "1"}
        if any(len(v) > 5 and v[5] == "stretches" for v in views):  # the stretches come with Pro
            env["SIMCTL_CHILD_DEBUG_PRO"] = "1"
        for _ in range(2):  # the first launch after an install ignores the language
            simctl("launch", "--terminate-running-process", sim, APP, "-AppleLanguages", f"({lang})", "-AppleLocale", REGION[lang], env=env)
            time.sleep(1.5)
        start = time.time()
        for i, v in enumerate(views):
            with open(spec + ".step", "w") as f:
                f.write(str(i))
            asked = time.time()
            while time.time() - asked < 30:
                try:
                    if open(spec + ".ready").read().strip() == str(i):
                        break
                except OSError:
                    pass
                time.sleep(0.1)
            else:
                late.append(v[0])
            time.sleep((1.6 if v[3] else 1.1) + (0 if i else 2))  # the yellow figure and the sheet come in after the model; the first view also warms up the 3D
            png = os.path.join(out, v[0] + ".png")
            for _ in range(6):
                simctl("io", sim, "screenshot", "--type=png", png)
                if len(v) < 6 or v[5] != "tile" or not blank(png):
                    break
                time.sleep(1)
        print("%d views in %.0f s; never reported ready: %s" % (len(views), time.time() - start, late or "none"))
        simctl("terminate", sim, APP)
    finally:
        os.rmdir(lock)
        for f in (spec, spec + ".step", spec + ".ready"):
            if os.path.exists(f):
                os.unlink(f)


def sheets(views, out, cols):
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", 15)
    groups = {}
    for v in views:
        groups.setdefault((v[1], str(v[2])), []).append(v[0])
    for n, ((exercise, stance), names) in enumerate(groups.items(), 1):
        c = cols or min(len(names), 9)
        w = 290 if c < 9 else 236
        cells = []
        for name in names:
            im = Image.open(os.path.join(out, name + ".png")).convert("RGB")
            im = im.crop((0, int(im.height * .055), im.width, int(im.height * .985)))  # without the clock and the home bar
            im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
            cell = Image.new("RGB", (w, im.height + 20), "white")
            cell.paste(im, (0, 20))
            ImageDraw.Draw(cell).text((4, 1), re.sub(r"^.*?__", "", name), font=font, fill=(180, 0, 0))
            cells.append(cell)
        h = max(x.height for x in cells)
        sheet = Image.new("RGB", (c * (w + 6), ((len(cells) + c - 1) // c) * (h + 6)), "white")
        for i, cell in enumerate(cells):
            sheet.paste(cell, ((i % c) * (w + 6), (i // c) * (h + 6)))
        p = os.path.join(out, "sheet_%02d.jpg" % n)
        sheet.save(p, quality=88)
        print(p, exercise, stance)


def main():
    a = sys.argv[1:]
    lang = a[a.index("--lang") + 1] if "--lang" in a else "en"
    views, out = json.load(open(a[0], encoding="utf-8")), a[1]
    lab, sim = setting("LAB"), setting("SIM")
    assert lab and sim, "LAB / SIM"
    os.makedirs(out, exist_ok=True)
    shoot(views, out, lang, lab, sim)
    if "--sheets" in a:
        rest = a[a.index("--sheets") + 1:]
        sheets(views, out, int(rest[0]) if rest and rest[0].isdigit() else 0)


if __name__ == "__main__":
    main()
