"""Traditional Chinese (Taiwan, Hong Kong) for the web guide's /zh/ pages (see site_vi.py for how languages work).

Interface text, muscle and equipment names come from zh_src/ui_zh.json, the
coaching cues from zh_src/cues_zh_*.json (keyed by the English), the page copy
from page_copy_zh_*.py. Exercise names stay English.
"""
import json
from pathlib import Path

import app_strings

HERE = Path(__file__).resolve().parent
_UI = json.loads((HERE / 'zh_src/ui_zh.json').read_text())
UI = _UI['ui']
_DATA = {**_UI['muscles'], **_UI['equipment']}
for n in (1, 2):
    _DATA.update(json.loads((HERE / f'zh_src/cues_zh_{n}.json').read_text()))
_DATA.update(json.loads((HERE / 'zh_src/cue_fixes_zh.json').read_text()))


def content(s, rev=None):
    return _DATA.get(s) or app_strings.content('zh').get(s, s)


def copy():
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_zh_{n}').COPY_ZH)
    return out


LEVEL = {'beginner': '初階', 'intermediate': '中階', 'advanced': '進階'}
RANK = {'primary': '主要', 'secondary': '輔助'}
GROUPS = {'chest': '胸部', 'legs': '腿部', 'back': '背部', 'shoulders': '肩部', 'arms': '手臂', 'core': '腹部'}
SHORT = {'chest': '胸部', 'back': '背部', 'shoulders': '肩部', 'biceps': '二頭肌', 'triceps': '三頭肌',
         'forearms': '前臂', 'abs': '腹肌', 'obliques': '腹斜肌', 'quads': '股四頭肌',
         'glutes': '臀部與髖', 'hamstrings': '大腿後側', 'calves': '小腿與脛前'}
SECTION_HEADINGS = {'chest': '胸部訓練', 'back': '背部訓練', 'shoulders': '肩部訓練', 'biceps': '二頭肌訓練',
                    'triceps': '三頭肌訓練', 'forearms': '前臂訓練', 'abs': '腹肌訓練', 'obliques': '腹斜肌訓練',
                    'quads': '股四頭肌訓練', 'glutes': '臀部與髖訓練', 'hamstrings': '大腿後側訓練',
                    'calves': '小腿與脛前訓練'}
EQUIP_CHIPS = {'All': '全部', 'Barbell': '槓鈴', 'Dumbbell': '啞鈴', 'Cable': '滑輪', 'Machine': '器械',
               'Bodyweight': '徒手', 'Kettlebell': '壺鈴', 'Other': '其他'}
