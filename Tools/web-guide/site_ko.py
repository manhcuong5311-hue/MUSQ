"""Korean for the web guide's /ko/ pages (see site_vi.py for how languages work).

Interface text, muscle and equipment names come from ko_src/ui_ko.json, the
coaching cues from ko_src/cues_ko_*.json (keyed by the English), the page copy
from page_copy_ko_*.py. Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'ko_src/ui_ko.json').read_text())
UI = _UI['ui']
_DATA = {**_UI['muscles'], **_UI['equipment']}
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'ko_src/cues_ko_{n}.json').read_text()))
_DATA.update(json.loads((HERE / 'ko_src/cue_fixes_ko.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('ko').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_ko_{n}').COPY_KO)
    return out


LEVEL = {'beginner': '초급', 'intermediate': '중급', 'advanced': '고급'}
RANK = {'primary': '주동근', 'secondary': '보조근'}
GROUPS = {'chest': '가슴', 'legs': '하체', 'back': '등', 'shoulders': '어깨', 'arms': '팔', 'core': '복근'}
SHORT = {'chest': '가슴', 'back': '등', 'shoulders': '어깨', 'biceps': '이두', 'triceps': '삼두',
         'forearms': '전완', 'abs': '복근', 'obliques': '옆구리', 'quads': '대퇴사두',
         'glutes': '엉덩이·고관절', 'hamstrings': '햄스트링', 'calves': '종아리·정강이'}
SECTION_HEADINGS = {'chest': '가슴 운동', 'back': '등 운동', 'shoulders': '어깨 운동', 'biceps': '이두 운동',
                    'triceps': '삼두 운동', 'forearms': '전완 운동', 'abs': '복근 운동', 'obliques': '옆구리 운동',
                    'quads': '대퇴사두 운동', 'glutes': '엉덩이·고관절 운동', 'hamstrings': '햄스트링 운동',
                    'calves': '종아리·정강이 운동'}
EQUIP_CHIPS = {'All': '전체', 'Barbell': '바벨', 'Dumbbell': '덤벨', 'Cable': '케이블', 'Machine': '머신',
               'Bodyweight': '맨몸', 'Kettlebell': '케틀벨', 'Other': '기타'}
