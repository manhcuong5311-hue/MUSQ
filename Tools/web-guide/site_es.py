"""Spanish for the web guide's /es/ pages (see site_vi.py for how languages work).

Interface text, muscle and equipment names come from es_src/ui_es.json, the
coaching cues from es_src/cues_es_*.json (keyed by the English), the page copy
from page_copy_es_*.py. Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'es_src/ui_es.json').read_text())
UI = _UI['ui']
_DATA = {**_UI['muscles'], **_UI['equipment']}
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'es_src/cues_es_{n}.json').read_text()))
_DATA.update(json.loads((HERE / 'es_src/cue_fixes_es.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('es').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_es_{n}').COPY_ES)
    return out


LEVEL = {'beginner': 'Principiante', 'intermediate': 'Intermedio', 'advanced': 'Avanzado'}
RANK = {'primary': 'principal', 'secondary': 'secundario'}
GROUPS = {'chest': 'Pecho', 'legs': 'Piernas', 'back': 'Espalda', 'shoulders': 'Hombros', 'arms': 'Brazos', 'core': 'Abdomen'}
SHORT = {'chest': 'Pecho', 'back': 'Espalda', 'shoulders': 'Hombros', 'biceps': 'Bíceps', 'triceps': 'Tríceps',
         'forearms': 'Antebrazos', 'abs': 'Abdomen', 'obliques': 'Oblicuos', 'quads': 'Cuádriceps',
         'glutes': 'Glúteos y cadera', 'hamstrings': 'Isquiotibiales', 'calves': 'Pantorrillas y tibiales'}
SECTION_HEADINGS = {'chest': 'Ejercicios de pecho', 'back': 'Ejercicios de espalda', 'shoulders': 'Ejercicios de hombro',
                    'biceps': 'Ejercicios de bíceps', 'triceps': 'Ejercicios de tríceps', 'forearms': 'Ejercicios de antebrazo',
                    'abs': 'Ejercicios de abdomen', 'obliques': 'Ejercicios de oblicuos', 'quads': 'Ejercicios de cuádriceps',
                    'glutes': 'Ejercicios de glúteos y cadera', 'hamstrings': 'Ejercicios de isquiotibiales',
                    'calves': 'Ejercicios de pantorrillas y tibiales'}
EQUIP_CHIPS = {'All': 'Todos', 'Barbell': 'Barra', 'Dumbbell': 'Mancuerna', 'Cable': 'Polea', 'Machine': 'Máquina',
               'Bodyweight': 'Peso corporal', 'Kettlebell': 'Pesa rusa', 'Other': 'Otros'}
