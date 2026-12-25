"""French for the web guide's /fr/ pages (see site_vi.py for how languages work).

Interface text and equipment names come from fr_src/ui_fr.json, the
coaching cues from fr_src/cues_fr_*.json (keyed by the English), the page
copy from page_copy_fr_*.py, cue titles, mistakes and muscles from the app.
Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'fr_src/ui_fr.json').read_text())
UI = _UI['ui']
_DATA = dict(_UI['equipment'])
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'fr_src/cues_fr_{n}.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('fr').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_fr_{n}').COPY_FR)
    return out


LEVEL = {'beginner': 'Débutant', 'intermediate': 'Intermédiaire', 'advanced': 'Avancé'}
RANK = {'primary': 'principal', 'secondary': 'secondaire'}
GROUPS = {'chest': 'Pectoraux', 'legs': 'Jambes', 'back': 'Dos', 'shoulders': 'Épaules', 'arms': 'Bras',
          'core': 'Abdos'}
SHORT = {'chest': 'Pectoraux', 'back': 'Dos', 'shoulders': 'Épaules', 'biceps': 'Biceps', 'triceps': 'Triceps',
         'forearms': 'Avant-bras', 'abs': 'Abdos', 'obliques': 'Obliques', 'quads': 'Quadriceps',
         'glutes': 'Fessiers et hanches', 'hamstrings': 'Ischio-jambiers', 'calves': 'Mollets et tibias'}
SECTION_HEADINGS = {'chest': 'Exercices pour les pectoraux', 'back': 'Exercices pour le dos',
                    'shoulders': 'Exercices pour les épaules', 'biceps': 'Exercices pour les biceps',
                    'triceps': 'Exercices pour les triceps', 'forearms': 'Exercices pour les avant-bras',
                    'abs': 'Exercices pour les abdos', 'obliques': 'Exercices pour les obliques',
                    'quads': 'Exercices pour les quadriceps', 'glutes': 'Exercices pour les fessiers et les hanches',
                    'hamstrings': 'Exercices pour les ischio-jambiers',
                    'calves': 'Exercices pour les mollets et les tibias'}
EQUIP_CHIPS = {'All': 'Tous', 'Barbell': 'Barre', 'Dumbbell': 'Haltère', 'Cable': 'Poulie', 'Machine': 'Machine',
               'Bodyweight': 'Poids du corps', 'Kettlebell': 'Kettlebell', 'Other': 'Autre'}
