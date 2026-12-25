"""Italian for the web guide's /it/ pages (see site_vi.py for how languages work).

Interface text and equipment names come from it_src/ui_it.json, the
coaching cues from it_src/cues_it_*.json (keyed by the English), the page
copy from page_copy_it_*.py, cue titles, mistakes and muscles from the app.
Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'it_src/ui_it.json').read_text())
UI = _UI['ui']
_DATA = dict(_UI['equipment'])
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'it_src/cues_it_{n}.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('it').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_it_{n}').COPY_IT)
    return out


LEVEL = {'beginner': 'Principiante', 'intermediate': 'Intermedio', 'advanced': 'Avanzato'}
RANK = {'primary': 'ruolo principale', 'secondary': 'ruolo secondario'}
GROUPS = {'chest': 'Petto', 'legs': 'Gambe', 'back': 'Schiena', 'shoulders': 'Spalle', 'arms': 'Braccia',
          'core': 'Addome'}
SHORT = {'chest': 'Petto', 'back': 'Schiena', 'shoulders': 'Spalle', 'biceps': 'Bicipiti', 'triceps': 'Tricipiti',
         'forearms': 'Avambracci', 'abs': 'Addome', 'obliques': 'Obliqui', 'quads': 'Quadricipiti',
         'glutes': 'Glutei e anca', 'hamstrings': 'Femorali', 'calves': 'Polpacci e tibiali'}
SECTION_HEADINGS = {'chest': 'Esercizi per il petto', 'back': 'Esercizi per la schiena',
                    'shoulders': 'Esercizi per le spalle', 'biceps': 'Esercizi per i bicipiti',
                    'triceps': 'Esercizi per i tricipiti', 'forearms': 'Esercizi per gli avambracci',
                    'abs': 'Esercizi per gli addominali', 'obliques': 'Esercizi per gli obliqui',
                    'quads': 'Esercizi per i quadricipiti', 'glutes': 'Esercizi per glutei e anca',
                    'hamstrings': 'Esercizi per i femorali', 'calves': 'Esercizi per polpacci e tibiali'}
EQUIP_CHIPS = {'All': 'Tutti', 'Barbell': 'Bilanciere', 'Dumbbell': 'Manubrio', 'Cable': 'Cavo', 'Machine': 'Macchina',
               'Bodyweight': 'Corpo libero', 'Kettlebell': 'Kettlebell', 'Other': 'Altro'}
