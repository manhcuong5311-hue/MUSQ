"""Brazilian Portuguese for the web guide's /pt/ pages (see site_vi.py for how languages work).

Interface text, muscle and equipment names come from pt_src/ui_pt.json, the
coaching cues from pt_src/cues_pt_*.json (keyed by the English), the page copy
from page_copy_pt_*.py. Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'pt_src/ui_pt.json').read_text())
UI = _UI['ui']
_DATA = {**_UI['muscles'], **_UI['equipment']}
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'pt_src/cues_pt_{n}.json').read_text()))
_DATA.update(json.loads((HERE / 'pt_src/cue_fixes_pt.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('pt').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_pt_{n}').COPY_PT)
    return out


LEVEL = {'beginner': 'Iniciante', 'intermediate': 'Intermediário', 'advanced': 'Avançado'}
RANK = {'primary': 'principal', 'secondary': 'secundário'}
GROUPS = {'chest': 'Peito', 'legs': 'Pernas', 'back': 'Costas', 'shoulders': 'Ombros', 'arms': 'Braços', 'core': 'Abdômen'}
SHORT = {'chest': 'Peito', 'back': 'Costas', 'shoulders': 'Ombros', 'biceps': 'Bíceps', 'triceps': 'Tríceps',
         'forearms': 'Antebraços', 'abs': 'Abdômen', 'obliques': 'Oblíquos', 'quads': 'Quadríceps',
         'glutes': 'Glúteos e quadril', 'hamstrings': 'Posteriores de coxa', 'calves': 'Panturrilhas e canelas'}
SECTION_HEADINGS = {'chest': 'Exercícios para peito', 'back': 'Exercícios para costas', 'shoulders': 'Exercícios para ombros',
                    'biceps': 'Exercícios para bíceps', 'triceps': 'Exercícios para tríceps', 'forearms': 'Exercícios para antebraço',
                    'abs': 'Exercícios para abdômen', 'obliques': 'Exercícios para oblíquos', 'quads': 'Exercícios para quadríceps',
                    'glutes': 'Exercícios para glúteos e quadril', 'hamstrings': 'Exercícios para posteriores de coxa',
                    'calves': 'Exercícios para panturrilhas e canelas'}
EQUIP_CHIPS = {'All': 'Todos', 'Barbell': 'Barra', 'Dumbbell': 'Halter', 'Cable': 'Polia', 'Machine': 'Máquina',
               'Bodyweight': 'Peso corporal', 'Kettlebell': 'Kettlebell', 'Other': 'Outros'}
