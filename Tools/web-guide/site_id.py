"""Indonesian for the web guide's /id/ pages (see site_vi.py for how languages work).

Interface text and equipment names come from id_src/ui_id.json, the
coaching cues from id_src/cues_id_*.json (keyed by the English), the page
copy from page_copy_id_*.py, cue titles, mistakes and muscles from the app.
Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'id_src/ui_id.json').read_text())
UI = _UI['ui']
_DATA = dict(_UI['equipment'])
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'id_src/cues_id_{n}.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('id').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_id_{n}').COPY_ID)
    return out


LEVEL = {'beginner': 'Pemula', 'intermediate': 'Menengah', 'advanced': 'Mahir'}
RANK = {'primary': 'utama', 'secondary': 'sekunder'}
GROUPS = {'chest': 'Dada', 'legs': 'Kaki', 'back': 'Punggung', 'shoulders': 'Bahu', 'arms': 'Lengan', 'core': 'Perut'}
SHORT = {'chest': 'Dada', 'back': 'Punggung', 'shoulders': 'Bahu', 'biceps': 'Biseps', 'triceps': 'Triseps',
         'forearms': 'Lengan bawah', 'abs': 'Perut', 'obliques': 'Oblik', 'quads': 'Kuadriseps',
         'glutes': 'Bokong & pinggul', 'hamstrings': 'Hamstring', 'calves': 'Betis & tulang kering'}
SECTION_HEADINGS = {'chest': 'Latihan dada', 'back': 'Latihan punggung', 'shoulders': 'Latihan bahu',
                    'biceps': 'Latihan biseps', 'triceps': 'Latihan triseps', 'forearms': 'Latihan lengan bawah',
                    'abs': 'Latihan perut', 'obliques': 'Latihan oblik', 'quads': 'Latihan kuadriseps',
                    'glutes': 'Latihan bokong dan pinggul', 'hamstrings': 'Latihan hamstring',
                    'calves': 'Latihan betis dan tulang kering'}
EQUIP_CHIPS = {'All': 'Semua', 'Barbell': 'Barbel', 'Dumbbell': 'Dumbel', 'Cable': 'Kabel', 'Machine': 'Mesin',
               'Bodyweight': 'Beban tubuh', 'Kettlebell': 'Kettlebell', 'Other': 'Lainnya'}
