"""German for the web guide's /de/ pages (see site_vi.py for how languages work).

Interface text and equipment names come from de_src/ui_de.json, the
coaching cues from de_src/cues_de_*.json (keyed by the English), the page
copy from page_copy_de_*.py, cue titles, mistakes and muscles from the app.
Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'de_src/ui_de.json').read_text())
UI = _UI['ui']
_DATA = dict(_UI['equipment'])
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'de_src/cues_de_{n}.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('de').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_de_{n}').COPY_DE)
    return out


LEVEL = {'beginner': 'Einstieg', 'intermediate': 'Mittel', 'advanced': 'Fortgeschritten'}
RANK = {'primary': 'primär', 'secondary': 'sekundär'}
GROUPS = {'chest': 'Brust', 'legs': 'Beine', 'back': 'Rücken', 'shoulders': 'Schultern', 'arms': 'Arme',
          'core': 'Bauch'}
SHORT = {'chest': 'Brust', 'back': 'Rücken', 'shoulders': 'Schultern', 'biceps': 'Bizeps', 'triceps': 'Trizeps',
         'forearms': 'Unterarme', 'abs': 'Bauch', 'obliques': 'Seitlicher Bauch', 'quads': 'Quadrizeps',
         'glutes': 'Gesäß und Hüfte', 'hamstrings': 'Beinbeuger', 'calves': 'Waden und Schienbeine'}
SECTION_HEADINGS = {'chest': 'Brustübungen', 'back': 'Rückenübungen', 'shoulders': 'Schulterübungen',
                    'biceps': 'Bizepsübungen', 'triceps': 'Trizepsübungen', 'forearms': 'Unterarmübungen',
                    'abs': 'Bauchübungen', 'obliques': 'Übungen für die seitlichen Bauchmuskeln',
                    'quads': 'Quadrizepsübungen', 'glutes': 'Gesäß- und Hüftübungen',
                    'hamstrings': 'Übungen für die Beinbeuger', 'calves': 'Waden- und Schienbeinübungen'}
EQUIP_CHIPS = {'All': 'Alle', 'Barbell': 'Langhantel', 'Dumbbell': 'Kurzhantel', 'Cable': 'Kabelzug',
               'Machine': 'Maschine', 'Bodyweight': 'Körpergewicht', 'Kettlebell': 'Kettlebell', 'Other': 'Andere'}
