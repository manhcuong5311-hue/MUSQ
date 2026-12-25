#!/usr/bin/env python3
"""own_clock.py [--lang ko,zh-Hant] [--out raw]
The iPad's clock in Korean and Chinese (2026-12-24). An iPad writes "오전 9:41" and "上午9:41" there, but simctl takes only
"9:41" and then writes "9:41 AM". So this looks at the iPad's own clock in the minute it says 9:41 (12:41 for the Food
page) and sets that strip (time, date, app name) into the pictures shoot.py took, those there are in <out>. Run it right
after shoot.py ipad, with the same SIM and --out, before make_set.py. About 2 minutes a language."""
import datetime
import os
import sys
import time

from PIL import Image, ImageChops, ImageStat

import shoot

HERE = shoot.HERE
BOX = (0, 0, 760, 56)   # the strip's left part on a 2064-pixel-wide picture; nothing of a page reaches it


def own(sim, lang, hour):
    """A picture of the strip with the iPad's own clock at that hour and 41 minutes, on the Food page's plain ground."""
    now = datetime.datetime.now(datetime.timezone.utc)
    soon = now + datetime.timedelta(seconds=50)   # the home screen's start and the app's first pictures fit before it
    off = hour * 60 + 41 - (soon.hour * 60 + soon.minute)
    if off < -12 * 60:
        off += 24 * 60
    elif off > 13 * 60:
        off -= 24 * 60
    tz = "GMT%s%02d%02d" % ("-" if off < 0 else "+", abs(off) // 60, abs(off) % 60)
    begins = soon.replace(second=0, microsecond=0)
    # Only the home screen, which writes the clock, gets that zone, and only for its next start.
    shoot.simctl("spawn", sim, "launchctl", "debug", "system/com.apple.SpringBoard", "--environment", "TZ=" + tz)
    shoot.speak(sim, lang)
    shoot.simctl("status_bar", sim, "clear")
    shoot.simctl("status_bar", sim, "override", "--batteryState", "discharging", "--batteryLevel", "100", "--wifiBars", "3",
                 "--dataNetwork", "wifi")
    env = dict(os.environ, SIMCTL_CHILD_TZ=tz, SIMCTL_CHILD_HARNESS_TZ=tz, SIMCTL_CHILD_DEBUG_PRO="1", SIMCTL_CHILD_HARNESS_STORE="food",
               SIMCTL_CHILD_HARNESS_STORE_WORDS=os.path.join(HERE, "words", lang + ".json"))
    shoot.simctl("launch", sim, shoot.APP, "-AppleLanguages", '("%s")' % lang, "-AppleLocale", shoot.REGION[lang], "-app.tab", "today",
                 *shoot.ALWAYS, env=env)
    probe = os.path.join(HERE, "raw", ".own.png")
    time.sleep(max(0, (begins - datetime.datetime.now(datetime.timezone.utc)).total_seconds()) + 4)
    for _ in range(12):
        shoot.simctl("io", sim, "screenshot", probe)
        if shoot.clock_shows(probe):
            break
        time.sleep(2.5)
    late = (datetime.datetime.now(datetime.timezone.utc) - begins).total_seconds()
    if late > 58:
        sys.exit("%s %d:41 came too late (%d s)" % (lang, hour, late))
    strip = Image.open(probe).convert("L").crop(BOX)
    os.remove(probe)
    return strip


def ink(strip):
    """How much of each pixel the letters cover: the strip has one plain ground and one ink."""
    ground = strip.getpixel((BOX[2] - 1, 30))
    dark = ground > 128
    deep = strip.getextrema()[0 if dark else 1]
    return strip.point(lambda v: max(0, min(255, round(255 * (ground - v) / (ground - deep))))), dark


def put(path, cover):
    """The strip's letters taken out of the picture and those of `cover` set in, in the picture's own ink. The ground may
    change evenly from left to right (the workout's stage)."""
    i = Image.open(path).convert("RGB")
    old = i.crop(BOX)
    w, h = old.size
    ends = [old.crop((x, 0, x + 1, h)).resize((w, h)) for x in (2, w - 1)]
    plain = Image.composite(ends[1], ends[0], Image.linear_gradient("L").rotate(90).resize((w, h)))
    # The letters cover the smaller part of the strip, so half its pixels must be ground, and the ground as reckoned.
    if max(ImageStat.Stat(ImageChops.difference(old, plain)).median) > 3:
        sys.exit("the ground is not plain: " + path)
    dark = ImageStat.Stat(plain.convert("L")).mean[0] > 90
    letters = Image.new("RGB", plain.size, (0, 0, 0) if dark else (255, 255, 255))
    i.paste(Image.composite(letters, plain, cover), (0, 0))
    i.save(path)


def main():
    a = sys.argv[1:]
    langs = (a[a.index("--lang") + 1] if "--lang" in a else "ko,zh-Hant").split(",")
    out = os.path.join(HERE, a[a.index("--out") + 1] if "--out" in a else "raw")
    sim = os.environ["SIM"]
    for lang in langs:
        # The same letters on a light and on a dark page: how well does a mask taken from the one fit the other?
        shots = {screen: os.path.join(out, "ipad_%s_%d.png" % (lang, n)) for screen, n in shoot.SCREENS.items()}
        shots = {screen: path for screen, path in shots.items() if os.path.exists(path)}
        light, dark = (Image.open(shots[s]).convert("L").crop(BOX) for s in ("lift", "lesson" if "lesson" in shots else "xray"))
        far = ImageStat.Stat(ImageChops.difference(ink(light)[0], ink(dark)[0])).extrema[0][1]
        covers = {hour: ink(own(sim, lang, hour))[0] for hour in ((9, 12) if "food" in shots else (9,))}
        for screen, path in shots.items():
            put(path, covers[12 if screen == "food" else 9])
        print(lang, "own clock set in (light and dark masks differ by at most %d of 255)" % far, flush=True)


if __name__ == "__main__":
    main()
