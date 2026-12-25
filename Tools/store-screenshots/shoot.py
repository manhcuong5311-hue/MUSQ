#!/usr/bin/env python3
"""shoot.py iphone|ipad [--lang en,vi,...] [--screens today,scan,...] [--out raw] [--like vi]
The App Store pictures' screens, one launch each and no taps, in every language (2026-12-23).

Build first: TOUR=1 PROGRESS=1 STORE=1 HEALTH=1 JOBS=2 zsh Tools/lab/build.sh (LAB and SIM as for the other lab scripts),
and install the app on the iPad simulator too: xcrun simctl install <iPad> <LAB>/dd/Build/Products/Debug-iphonesimulator/GymWorkout.app
The simulator comes from SIM. The app gets a time zone in which it is 9:41 (12:41 on the Food page, after lunch: a time
written alike with a 12- and a 24-hour clock), so the greeting, the meals and the clock agree at any hour of the day. The simulator itself is set to each language in turn, so the clock and the
iPad's date are written as in that country. A picture is taken once the screen has stopped changing, and, with --like, once it
looks like the one of that language, which has to be in <out> and has to be right: on a busy Mac a model or a sheet comes late.
The iPad's status bar shows the date too, so the script starts the iPad again by itself, in a time zone where it is the
pictures' day, and the iPad writes the date in its own language. Korean and Chinese then need own_clock.py for the clock.
Writes <out>/<device>_<language>_<number>.png, the numbers of iphone.json and ipad.json."""
import datetime
import os
import subprocess
import sys
import time

from PIL import Image, ImageChops, ImageStat

HERE = os.path.dirname(os.path.abspath(__file__))
APP = "com.SamCorp.GymWorkout"
REGION = {"en": "en_US@measure=metric", "vi": "vi_VN", "es": "es_ES", "pt-BR": "pt_BR", "ko": "ko_KR", "ja": "ja_JP", "zh-Hant": "zh_TW",
          "de": "de_DE", "fr": "fr_FR", "it": "it_IT", "id": "id_ID", "es-MX": "es_MX"}
# The App Store has two Spanish pages; Latin America reads the Mexican one, with its own way of writing numbers and times.
WORDS = {"es-MX": "es"}
# English is read all over the world: kilometres beside its kilograms and millilitres.
SCREENS = {"today": 1, "scan": 2, "coach": 3, "food": 4, "lift": 5, "progress": 6, "xray": 7, "stretch": 8, "lesson": 9, "player": 10}
# What each screen of the five pictures of 2026-12-25 opens on. Today's history: twelve kept days, slept, weighed in, breakfast
# eaten, two glasses, a walk and the lower-body workout next.
OPENS = {"today": {"HARNESS_PROGRESS_APP": "12w+whole12+water4+walked+plan+stepfull"},
         "stretch": {"HARNESS_STORE_LIFT": "worlds-greatest", "HARNESS_STILL": "4"},
         "lesson": {"HARNESS_STORE_LIFT": "keo_doc", "HARNESS_FRAME": "372"},   # "Pull your shoulder blades down first"
         "player": {"HARNESS_PROGRESS_APP": "12w+plan", "HARNESS_STORE_LIFT": "quads", "HARNESS_STILL": "1.4"}}   # Leg Press, half way
# The phone's stage is low: the figure comes closer (yaw, pitch, pinch).
OPENS_ON = {("iphone", "lesson"): {"HARNESS_LESSON_TURN": "0,0,1.2"}}
ALWAYS = ["-steps.demo", "5430", "-today.reminderOffer.dismissed", "YES", "-today.foundations.hidden", "YES",
          "-today.goalInvite.dismissed", "YES", "-today.healthInvite.dismissed", "YES",
          "-mealscan.photo", os.path.join(HERE, "raw", "pho.jpg")]
# Today: enough steps already, so that one of its three rings is green.
ARGS = {"today": ["-app.tab", "today", "-steps.demo", "8214"], "scan": ["-app.tab", "today", "-mealscan.preview", "phoBowl"],
        "coach": ["-app.tab", "today", "-coach.open"], "food": ["-app.tab", "today"], "progress": ["-app.tab", "muscles"]}
# Seconds before the first look: the 3D models and the x-ray's clip need theirs.
FIRST = {"iphone": {"lift": 6, "xray": 9, "stretch": 6, "lesson": 9, "player": 9}, "ipad": {"lift": 13, "xray": 14, "stretch": 12, "lesson": 14, "player": 14, "scan": 9, "coach": 8, "food": 8, "today": 8}}
# The x-ray's camera: a wide view comes closer by itself, so the pinch is smaller.
TURN = {"iphone": "-0.344,-0.118,1.5", "ipad": "-0.344,-0.118,1.02"}
# The Indonesian legend takes two rows on the iPhone, so the view is lower: a smaller pinch keeps the shoe's sole in it.
TURN_IN = {("iphone", "id"): "-0.344,-0.118,1.42"}


# Where a screen shows no words, or few (left, top, right, bottom), and how far that part may be from the same screen in another
# language: a model or a sheet that isn't there yet is much farther (`unlike`).
PART = {"iphone": {"lift": (0, .40, 1, .80), "stretch": (0, .14, 1, .68), "lesson": (0, .13, 1, .48), "player": (0, .15, 1, .48), "scan": (0, .10, 1, .55)},
        "ipad": {"lift": (0, .35, .8, .80), "stretch": (0, .07, 1, .80), "lesson": (0, .07, 1, .60), "player": (0, .08, 1, .66), "scan": (0, .03, 1, .97)}}
FAR = 0.045


def simctl(*args, env=None):
    return subprocess.run(["xcrun", "simctl", *args], capture_output=True, text=True, env=env)


def zone(hour, minute):
    """A time zone in which it is that time now ("GMT-0606"), and the date there."""
    now = datetime.datetime.now(datetime.timezone.utc)
    off = hour * 60 + minute - (now.hour * 60 + now.minute)
    if off < -12 * 60:
        off += 24 * 60
    elif off > 13 * 60:
        off -= 24 * 60
    return "GMT%s%02d%02d" % ("-" if off < 0 else "+", abs(off) // 60, abs(off) % 60), (now + datetime.timedelta(minutes=off)).date()


def restart(sim):
    """The iPad started again in a time zone where it is the pictures' day. A date sent with the clock (below) is always
    written in English; the iPad's own date is in its language, but follows the Mac's day, which past midnight is the next."""
    tz, day = zone(9, 41)
    has = simctl("getenv", sim, "TZ").stdout.strip()
    if len(has) == 8 and has.startswith("GMT"):
        off = datetime.timedelta(minutes=int(has[3] + "1") * (int(has[4:6]) * 60 + int(has[6:])))
        if (datetime.datetime.now(datetime.timezone.utc) + off).date() == day:
            return  # started that way before
    simctl("shutdown", sim)
    simctl("boot", sim, env=dict(os.environ, SIMCTL_CHILD_TZ=tz))
    simctl("bootstatus", sim, "-b")
    # The first minutes after a start are slow: a sheet not open yet, a meal not logged yet, 9:42 beside a clock at 9:41.
    end = time.time() + 150
    time.sleep(60)
    while time.time() < end and os.getloadavg()[0] > 8:
        time.sleep(5)


def clock(sim, day, hour, minute, ipad):
    flags = ["--batteryState", "discharging", "--batteryLevel", "100", "--wifiBars", "3", "--dataNetwork", "wifi"]
    if ipad:
        simctl("status_bar", sim, "override", *flags, "--time", "%d:%02d" % (hour, minute))
        return
    # simctl takes only this form, milliseconds included; the status bar shows it in the Mac's own time zone. It has to
    # come alone and last: sent together with the other flags, the year is lost and the weekday is wrong.
    when = datetime.datetime(day.year, day.month, day.day, hour, minute).astimezone().isoformat(timespec="milliseconds")
    simctl("status_bar", sim, "override", *flags, "--cellularMode", "active", "--cellularBars", "4")
    simctl("status_bar", sim, "override", "--time", when)


def speak(sim, lang):
    """The simulator in that language and region (its status bar too), the home screen started again.
    The two services that write the clock start again with it: they keep the first language's way of writing the time
    (after English "9:41 AM" in Japanese, after Indonesian "09.41" in every language)."""
    simctl("terminate", sim, APP)
    simctl("spawn", sim, "defaults", "write", "-g", "AppleLanguages", "-array",
           lang if lang in ("pt-BR", "es-MX") else lang + "-" + REGION[lang].split("@")[0].split("_")[1])
    simctl("spawn", sim, "defaults", "write", "-g", "AppleLocale", REGION[lang])
    for job in ("com.apple.CoreSimulator.bridge", "com.apple.systemstatusd", "com.apple.SpringBoard"):
        simctl("spawn", sim, "launchctl", "stop", job)
    time.sleep(9)


def grab(sim, path):
    simctl("io", sim, "screenshot", path)
    return Image.open(path).convert("RGB").resize((201, 437))


def home(small):
    """The home screen's brown wallpaper instead of the app: the app's own top edge is grey, green or black."""
    top = [small.getpixel((x, 2)) for x in range(75, 130, 5)]
    return sum(p[0] - p[2] for p in top) / len(top) > 12


def clock_shows(path):
    """Is the status bar there? For a while after a restart of the home screen it isn't."""
    i = Image.open(path).convert("L")
    w, h = i.size
    box = (.01, .004, .10, .016) if w > 1500 else (.09, .022, .25, .048)
    return ImageStat.Stat(i.crop((int(w * box[0]), int(h * box[1]), int(w * box[2]), int(h * box[3])))).stddev[0] > 20


def moved(a, b):
    """The share of the screen that changed between two looks."""
    d = ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v > 14 else 0)
    return d.histogram()[255] / (d.width * d.height)


def blank(small):
    """A page that has not drawn anything yet: on a busy Mac an empty Today stood still long enough to be taken."""
    return ImageStat.Stat(small.convert("L").crop((10, 60, 190, 380))).stddev[0] < 4


def unlike(path, model, screen):
    """How far a picture's part without words (`PART`) is from the same screen in another language, 0...1."""
    a, b = (Image.open(p).convert("RGB") for p in (path, model))
    part = PART["ipad" if a.width > 1500 else "iphone"].get(screen, (0, .05, 1, .45))
    a, b = (i.crop(tuple(round(v * s) for v, s in zip(part, i.size * 2))).resize((80, 80), Image.BOX) for i in (a, b))
    return ImageStat.Stat(ImageChops.difference(a, b).convert("L")).mean[0] / 255


def shoot(sim, device, lang, screen, out, again=True, like=None):
    hour = 12 if screen == "food" else 9
    # The app's own clock runs: started late in a minute it would say 9:42 under a status bar at 9:41.
    late = datetime.datetime.now().second - (44 if os.getloadavg()[0] < 12 else 30)
    if late > 0 and screen in ("today", "scan", "food") and out:
        time.sleep(62 - datetime.datetime.now().second)
    tz, day = zone(hour, 41)
    clock(sim, day, hour, 41, device == "ipad")
    env = dict(os.environ, SIMCTL_CHILD_TZ=tz, SIMCTL_CHILD_HARNESS_TZ=tz, SIMCTL_CHILD_DEBUG_PRO="1", SIMCTL_CHILD_HARNESS_STORE=screen,
               SIMCTL_CHILD_HARNESS_STORE_WORDS=os.path.join(HERE, "words", WORDS.get(lang, lang) + ".json"),
               SIMCTL_CHILD_HARNESS_XRAY_TURN=TURN_IN.get((device, lang), TURN[device]))
    env.update({"SIMCTL_CHILD_" + k: v for k, v in {**OPENS.get(screen, {}), **OPENS_ON.get((device, screen), {})}.items()})
    # To try another lift, frame or view by hand: SIMCTL_CHILD_HARNESS_… of this shell wins.
    env.update({k: v for k, v in os.environ.items() if k.startswith("SIMCTL_CHILD_HARNESS_")})
    simctl("terminate", sim, APP)
    r = simctl("launch", sim, APP, "-AppleLanguages", '("%s")' % lang, "-AppleLocale", REGION[lang], *ARGS.get(screen, []), *ALWAYS, env=env)
    if r.returncode:
        sys.exit("launch failed: " + r.stderr.strip())
    if out is None:
        probe = os.path.join(HERE, "raw", ".probe-%s.png" % device)   # two devices may shoot at once
        for _ in range(12):
            time.sleep(2.5)
            grab(sim, probe)
            if clock_shows(probe):
                break
        else:
            print("  no status bar after 30 s", flush=True)
        os.remove(probe)
        return
    time.sleep(FIRST[device].get(screen, 5))
    last = grab(sim, out)
    for _ in range(12):
        time.sleep(0.7)
        now = grab(sim, out)
        # The mascot and the next meal's tile never stop breathing: a hundredth of the screen may move.
        if moved(last, now) < 0.012 and not blank(now):
            break
        last = now
    else:
        print("  still moving:", out)
    far = 0
    if like and os.path.exists(like) and os.path.abspath(like) != os.path.abspath(out):
        end = time.time() + 40
        while (far := unlike(out, like, screen)) > FAR and time.time() < end:
            time.sleep(1.5)
            now = grab(sim, out)
        if far > FAR and not again:
            print("  not like %s (%.3f): LOOK AT IT: %s" % (os.path.basename(like), far, out), flush=True)
    if home(now) or not clock_shows(out) or far > FAR:
        if far <= FAR:
            print("  the app was not in front, or no status bar:", out, "- once more" if again else "- LOOK AT IT", flush=True)
        if again:
            shoot(sim, device, lang, screen, out, again=False, like=like)


def main():
    a = sys.argv[1:]

    def option(name, default):
        return a[a.index(name) + 1] if name in a else default
    device = a[0]
    langs = option("--lang", ",".join(REGION)).split(",")
    screens = option("--screens", ",".join(SCREENS)).split(",")
    out, like = os.path.join(HERE, option("--out", "raw")), option("--like", None)
    os.makedirs(out, exist_ok=True)
    sim = os.environ["SIM"]
    missing = [l for l in langs if not os.path.exists(os.path.join(HERE, "words", WORDS.get(l, l) + ".json"))]
    if missing:
        print("no words for", missing, "(words/<language>.json): the scan and the chat stay in English")
    t = time.time()
    if device == "ipad":
        restart(sim)
    for lang in langs:
        speak(sim, lang)
        shoot(sim, device, lang, "today", None)   # the first launch after an install or a restart is not to be trusted
        for screen in screens:
            shoot(sim, device, lang, screen, os.path.join(out, "%s_%s_%d.png" % (device, lang, SCREENS[screen])),
                  like=like and os.path.join(out, "%s_%s_%d.png" % (device, like, SCREENS[screen])))
        print(lang, "%d s" % (time.time() - t), flush=True)


if __name__ == "__main__":
    main()
