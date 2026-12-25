"""The app's Foundations course and stretches, as the website shows them.

moves(rev)      the ten base moves of the x-ray course, in the order of the page
opening()       the course's opening film (each move as an everyday one)
others()        the rest of the course: free lessons and training tips
stretches(rev)  the stretch catalog of an app version, sorted into ZONES

Text comes from the app in English; app_strings.lessons() / .interface() has
every other language. Films: lessons/make_films.sh.
"""
import functools
import json
import re
import subprocess
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
COURSE = 'GymWorkout/Resources/Models/Foundations/FoundationsCourse.json'
CATALOG = 'GymWorkout/Models/StretchCatalog.swift'
LIBRARY = 'GymWorkout/Models/SampleData.swift'

# Lesson id, its anchor on the page, the group it belongs to, the poster's frame.
GROUPS = ['Start here', 'Push', 'Pull', 'Step, turn, carry']
MOVES = [
    ('squat', 'squat', 0, 613),
    ('gong_bung', 'bracing', 0, 380),
    ('hip_hinge', 'hip-hinge', 0, 586),
    ('day_ngang', 'push-forward', 1, 740),
    ('day_doc', 'push-overhead', 1, 953),
    ('keo_ngang', 'pull-toward-you', 2, 748),
    ('keo_doc', 'pull-down', 2, 345),
    ('lunge', 'lunge', 3, 960),
    ('xoay_than', 'rotation', 3, 765),
    ('mang_vac', 'carry', 3, 857),
]
OPENING = ('mo_dau', 125)
# The few seconds of each lesson that move on its card: first and last frame of a clean loop of the right form.
CARDS = {'squat': (818, 913), 'gong_bung': (382, 466), 'hip_hinge': (736, 831), 'day_ngang': (251, 328), 'day_doc': (859, 948),
         'keo_ngang': (526, 631), 'keo_doc': (240, 386), 'lunge': (800, 901), 'xoay_than': (672, 806), 'mang_vac': (760, 807)}
FREE_EXTRAS = ['hip_hinge_cong_lung', 'squat_hip_hinge', 'day_hai_huong', 'keo_hai_huong']


@functools.lru_cache(None)
def at(rev, path):
    """A file of the app as it was at a commit."""
    return subprocess.run(['git', '-C', str(REPO), 'show', f'{rev}:{path}'],
                          capture_output=True, text=True, check=True).stdout


@functools.lru_cache(None)
def course(rev):
    data = json.loads(at(rev, COURSE))
    return data['fps'], {l['id']: l for l in data['lessons']}


@functools.lru_cache(None)
def exercise_names(rev):
    lib = at(rev, LIBRARY)
    lib = lib[lib.index('static let exercises: [Exercise] = ['):]
    return set(re.findall(r'Exercise\(name: "([^"]+)"', lib[:lib.index('\n    ]\n')]))


def _parts(lesson, fps):
    return [dict(type=p['type'], line=p['line'], sub=p.get('sub'), label=p['label'],
                 start=round((p['start'] - 1) / fps, 2), end=round(p['end'] / fps, 2)) for p in lesson['parts']]


def moves(rev):
    fps, lessons = course(rev)
    names = exercise_names(rev)
    # What each move is in daily life, from the opening lesson.
    daily = {p['label']: p['line'] for p in lessons['mo_dau']['parts']}
    out = []
    for lid, slug, group, frame in MOVES:
        l = lessons[lid]
        lifts = [n for n in dict.fromkeys(l['lifts'] + l['alsoLifts']) if n in names]
        out.append(dict(id=lid, slug=slug, group=group, frame=frame, title=l['title'], daily=daily[l['title']],
                        seconds=l['seconds'], note=l.get('note'), lifts=lifts, own=set(l['lifts']), parts=_parts(l, fps)))
    return out


def covered(rev):
    """How many exercises the ten moves carry: the app's own count."""
    _, lessons = course(rev)
    names = exercise_names(rev)
    return len({n for l in lessons.values() if l['kind'] == 'basic' for n in l['lifts'] + l['alsoLifts']} & names)


def opening(rev):
    fps, lessons = course(rev)
    l = lessons[OPENING[0]]
    return dict(id=l['id'], title=l['title'], seconds=l['seconds'], parts=_parts(l, fps))


def others(rev):
    """(free lessons beside the ten, training tips), and how many lessons are free in all."""
    _, lessons = course(rev)
    return ([lessons[i] for i in FREE_EXTRAS], [l for l in lessons.values() if l['kind'] == 'tip'],
            sum(l['kind'] != 'tip' for l in lessons.values()))


# ---------------------------------------------------------------- stretches

# (id, heading, the app's target muscles in it); drills that keep moving come first.
ZONES = [
    ('warm-up', 'Warm-up drills', None),
    ('shoulders', 'Neck and shoulders', {'Upper traps & neck', 'Shoulders', 'Rear delts', 'Rotator cuff'}),
    ('chest-arms', 'Chest and arms', {'Chest', 'Chest & front delts', 'Triceps', 'Biceps', 'Forearms'}),
    ('back-core', 'Back and core', {'Lats', 'Upper back', 'Upper back & rear delts', 'Lower back', 'Lower back & lats',
                                    'Abs', 'Obliques'}),
    ('glutes', 'Glutes and hips', {'Glutes', 'Glutes & outer hips', 'Glutes & obliques'}),
    ('hip-flexors', 'Hip flexors and quads', {'Hip flexors & quads', 'Quadriceps'}),
    ('adductors', 'Inner thighs', {'Adductors', 'Adductors & glutes', 'Adductors & hamstrings'}),
    ('hamstrings', 'Hamstrings', {'Hamstrings', 'Hamstrings & calves'}),
    ('calves', 'Calves and shins', {'Calves', 'Shins'}),
]


def _call(text, start):
    """The balanced (...) at start, strings skipped."""
    depth, i, quoted = 0, start, False
    while True:
        ch = text[i]
        if quoted:
            if ch == '\\':
                i += 1
            elif ch == '"':
                quoted = False
        elif ch == '"':
            quoted = True
        elif ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1


def stretches(rev):
    src = at(rev, CATALOG)
    src = src[src.index('static let all: [Stretch] = ['):]
    src = src[:src.index('\n    ]\n')]
    out = {z[0]: [] for z in ZONES}
    seen = 0
    for m in re.finditer(r'\bStretch\(', src):
        c = re.sub(r'(?m)^\s*//.*$', '', _call(src, m.end() - 1))
        strings = re.findall(r'"([^"]+)"', c)
        field = lambda name, default: (re.search(name + r': \.?(\w+)', c) or [None, default])[1]
        s = dict(id=strings[0], name=strings[1], target=re.search(r'target: "([^"]+)"', c).group(1),
                 dynamic=field('kind', 'hold') == 'dynamic', both=field('sides', 'one') == 'both',
                 seconds=int(field('seconds', '30')),
                 cues=re.findall(r'"([^"]+)"', re.search(r'cues: \[(.*?)\]', c, re.S).group(1)))
        assert s['cues'], s['id']
        zone = 'warm-up' if s['dynamic'] else next(z[0] for z in ZONES if z[2] and s['target'] in z[2])
        out[zone].append(s)
        seen += 1
    assert seen == len(re.findall(r'\bStretch\(', src))
    return out


LANGUAGES = [('en', 'English'), ('es', 'Español'), ('pt-BR', 'Português'), ('fr', 'Français'), ('de', 'Deutsch'), ('it', 'Italiano'),
             ('id', 'Bahasa Indonesia'), ('vi', 'Tiếng Việt'), ('ja', '日本語'), ('ko', '한국어'), ('zh-Hant', '繁體中文')]


@functools.lru_cache(None)
def languages(rev):
    """The languages the app speaks at a version, by their own names."""
    project = at(rev, 'GymWorkout.xcodeproj/project.pbxproj')
    known = set(re.findall(r'[\w-]+', re.search(r'knownRegions = \((.*?)\);', project, re.S).group(1)))
    return [name for code, name in LANGUAGES if code in known]


if __name__ == '__main__':
    for rev in ('5d1c092', 'f244f48'):
        z = stretches(rev)
        print(rev, covered(rev), 'exercises behind the moves;', [(m['slug'], len(m['lifts']), round(m['seconds'])) for m in moves(rev)])
        print('   others', [[l['title'] for l in x] for x in others(rev)[:2]], others(rev)[2])
        print('   stretches', sum(map(len, z.values())), {k: [s['name'] for s in v] for k, v in z.items()})
