# Builds the gallery page from the packaged moves (../frames, package.py): names and groups below,
# the head/height ratio that flags sheets drawn taller than the original mascot (0.34), the strips,
# and index.html from page.tpl.html.   python3 build.py   (run from this folder)
import glob, json, os, shutil, sys
from PIL import Image
sys.path.insert(0, '..')
from headprobe import head_d

NAMES = {
 'bow': 'Cúi chào', 'celebrate_jump': 'Ăn mừng, nhảy cẫng', 'clap': 'Vỗ tay', 'curl': 'Curl tạ', 'drink': 'Uống nước',
 'eat_a': 'Ăn cơm A', 'eat_b': 'Ăn cơm B',
 'fall_getup': 'Ngã rồi đứng dậy', 'flex': 'Gồng tay', 'head_pat_love': 'Được khen, thả tim', 'jump_a': 'Bật nhảy A', 'jump_b': 'Bật nhảy B',
 'point_side': 'Chỉ sang bên', 'point_up': 'Chỉ lên trên', 'push_away': 'Xua tay, đẩy ra', 'pushup': 'Chống đẩy',
 'run_a': 'Chạy A', 'run_b': 'Chạy B', 'run_c': 'Chạy C', 'shy': 'Ngại ngùng', 'sleep_cycle': 'Ngáp rồi ngủ gật',
 'sleepy': 'Buồn ngủ, dụi mắt', 'sleepy_stretch_a': 'Ngáp, vươn vai A', 'sleepy_stretch_b': 'Ngáp, vươn vai B', 'sleepy_stretch_c': 'Ngáp, vươn vai C',
 'squat': 'Squat', 'startled': 'Giật mình', 'stomp_angry': 'Dậm chân giận dỗi', 'stretch_overhead': 'Vươn người',
 'think_a': 'Suy nghĩ A', 'think_b': 'Suy nghĩ B', 'think_cheer': 'Gãi đầu rồi ăn mừng', 'thumbs_up': 'Giơ ngón cái', 'tickled': 'Bị nhột',
 'wave': 'Vẫy tay chào',
}
GROUPS = {
 'Ăn, uống, ngủ': ['eat_a', 'eat_b', 'drink', 'sleepy', 'sleep_cycle', 'sleepy_stretch_a', 'sleepy_stretch_b', 'sleepy_stretch_c'],
 'Tập luyện': ['curl', 'squat', 'pushup', 'run_a', 'run_b', 'run_c', 'jump_a', 'jump_b', 'flex', 'stretch_overhead'],
 'Chào, khen, ăn mừng': ['wave', 'thumbs_up', 'clap', 'celebrate_jump', 'think_cheer', 'head_pat_love', 'bow'],
 'Suy nghĩ, chỉ dẫn': ['think_a', 'think_b', 'point_side', 'point_up'],
 'Khi bị chạm': ['tickled', 'startled', 'shy', 'push_away', 'stomp_angry', 'fall_getup'],
}

man = json.load(open('../frames/manifest.json'))
listed = sum(GROUPS.values(), [])
assert sorted(listed) == sorted(man), set(man) ^ set(listed)


def ratio(a):
    if a == 'pushup': return None
    hs = []
    for p in sorted(glob.glob(f'../frames/{a}/{a}_[0-9][0-9].png')):
        f = Image.open(p); bb = f.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox()
        hs.append((bb[3] - bb[1], head_d(f)))
    hs.sort(reverse=True); top = hs[:4]
    return round(sum(h for _, h in top) / sum(H for H, _ in top), 3)


data = {'groups': [{'title': g, 'items': [dict(id=a, name=NAMES[a], frames=man[a]['frames'], w=man[a]['w'], h=man[a]['h'], ratio=ratio(a))
                                         for a in items]} for g, items in GROUPS.items()]}
json.dump(data, open('moves.json', 'w'), ensure_ascii=False)
os.makedirs('strips', exist_ok=True)
for old in glob.glob('strips/*.webp'): os.remove(old)
for a in man: shutil.copy(f'../frames/{a}/{a}_strip.webp', f'strips/{a}.webp')
tpl = open('page.tpl.html').read()
# JSON inside <script>: escape "<" so no value can close the tag
open('index.html', 'w').write(tpl.replace('__DATA__', json.dumps(data, ensure_ascii=False).replace('<', '\\u003c')))
print(len(man), 'moves')
