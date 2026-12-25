"""Japanese for the web guide's /ja/ pages (see site_vi.py for how languages work).

Interface text, muscle and equipment names come from ja_src/ui_ja.json, the
coaching cues from ja_src/cues_ja_*.json (keyed by the English), the page copy
from page_copy_ja_*.py. Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'ja_src/ui_ja.json').read_text())
UI = _UI['ui']
_DATA = {**_UI['muscles'], **_UI['equipment']}
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'ja_src/cues_ja_{n}.json').read_text()))
_DATA.update(json.loads((HERE / 'ja_src/cue_fixes_ja.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('ja').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_ja_{n}').COPY_JA)
    return out


LEVEL = {'beginner': '初級', 'intermediate': '中級', 'advanced': '上級'}
RANK = {'primary': 'メイン', 'secondary': 'サブ'}
GROUPS = {'chest': '胸', 'legs': '脚', 'back': '背中', 'shoulders': '肩', 'arms': '腕', 'core': '腹筋'}
SHORT = {'chest': '胸', 'back': '背中', 'shoulders': '肩', 'biceps': '上腕二頭筋', 'triceps': '上腕三頭筋',
         'forearms': '前腕', 'abs': '腹筋', 'obliques': '腹斜筋', 'quads': '大腿四頭筋',
         'glutes': 'お尻・股関節', 'hamstrings': 'ハムストリングス', 'calves': 'ふくらはぎ・すね'}
SECTION_HEADINGS = {'chest': '胸のトレーニング', 'back': '背中のトレーニング', 'shoulders': '肩のトレーニング',
                    'biceps': '上腕二頭筋のトレーニング', 'triceps': '上腕三頭筋のトレーニング', 'forearms': '前腕のトレーニング',
                    'abs': '腹筋のトレーニング', 'obliques': '腹斜筋のトレーニング', 'quads': '大腿四頭筋のトレーニング',
                    'glutes': 'お尻・股関節のトレーニング', 'hamstrings': 'ハムストリングスのトレーニング',
                    'calves': 'ふくらはぎ・すねのトレーニング'}
EQUIP_CHIPS = {'All': 'すべて', 'Barbell': 'バーベル', 'Dumbbell': 'ダンベル', 'Cable': 'ケーブル', 'Machine': 'マシン',
               'Bodyweight': '自重', 'Kettlebell': 'ケトルベル', 'Other': 'その他'}
