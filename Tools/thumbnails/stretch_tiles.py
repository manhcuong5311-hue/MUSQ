# Library tiles for the stretches (2026-11-28; rewritten 2026-12-23): each at its stretch's own yaw, pitch and tileStill from
# StretchCatalog.swift, in a square framing fitted to the drawn figure in that one pose (stretch_frame.py's `tile`).
#   B=/Applications/Blender.app/Contents/Resources/5.1/python/bin/python3.13
#   $B stretch_tiles.py solve [id ...]                         framings into stretch_tiles.json: the named ones, or every
#                                                              stretch that has none yet (the rows there are left alone)
#   LAB=.. SIM=.. $B stretch_tiles.py shoot OUT [id ...]       pictures from the lab app (built with TOUR=1), ~4 s each, into
#                                                              OUT/lib-stretch-<id>.png, 400 px
#   $B stretch_tiles.py install OUT [id ...]                   copies them into Assets.xcassets (a new image set if needed)
# A lab build shoots what the app has: put the model and its row into the app and build before shooting.
import json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'model-pipeline'))
import stretch_frame as sf

TABLE = os.path.join(HERE, 'stretch_tiles.json')
ASSETS = sf.ROOT + '/GymWorkout/Assets.xcassets/'
TOUR = os.path.join(HERE, '..', 'lab', 'tour', 'tour.py')


def load():
    return json.load(open(TABLE)) if os.path.exists(TABLE) else {}


def save(rows, order):
    """The rows in the catalog's order."""
    json.dump({i: rows[i] for i in order if i in rows}, open(TABLE, 'w'), indent=1)


def main():
    cmd, a = sys.argv[1], sys.argv[2:]
    all_ = sf.catalog()
    rows = load()
    if cmd == 'solve':
        for s in all_:
            if s['id'] not in a and (a or s['id'] in rows):
                continue
            z, off, e = sf.tile(s['res'], s['yaw'], s['pitch'], s['still'])
            rows[s['id']] = dict(res=s['res'], still=s['still'], yaw=s['yaw'], pitch=s['pitch'], zoom=round(z, 3),
                                 off=[round(float(v), 3) for v in off])
            print('%-28s zoom %.3f  %s' % (s['id'], z, sf.show(e)), flush=True)
        save(rows, [s['id'] for s in all_])
        return
    out, only = os.path.abspath(a[0]), a[1:]
    ids = [s['id'] for s in all_ if not only or s['id'] in only]
    if cmd == 'shoot':
        os.makedirs(out, exist_ok=True)
        views = []
        for i in ids:
            t = rows[i]
            framing = ','.join('%g' % v for v in (t['yaw'], t['zoom'], *t['off'], t.get('pitch', 0)))
            views.append(['raw-' + i, i, 0, framing, t['still'], 'tile'])
        spec = os.path.join(out, 'views.json')
        json.dump(views, open(spec, 'w'))
        subprocess.run(['python3', TOUR, spec, out], check=True)
        for i in ids:  # the middle 380 pt of a 3x screen, then 400 px
            raw, png = f'{out}/raw-{i}.png', f'{out}/lib-stretch-{i}.png'
            shutil.copyfile(raw, png)
            subprocess.run(['sips', '-c', '1140', '1140', png], check=True, capture_output=True)
            subprocess.run(['sips', '-Z', '400', png], check=True, capture_output=True)
    elif cmd == 'install':
        for i in ids:
            name = 'lib-stretch-' + i
            folder = ASSETS + name + '.imageset/'
            os.makedirs(folder, exist_ok=True)
            shutil.copyfile(f'{out}/{name}.png', folder + name + '.png')
            if not os.path.exists(folder + 'Contents.json'):
                info = {'images': [{'filename': name + '.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}
                open(folder + 'Contents.json', 'w').write(json.dumps(info, indent=2, separators=(',', ' : ')) + '\n')
        print(len(ids), 'tiles installed')


main()
