"""Vietnamese for the web guide's /vi/ pages.

build_site.py writes every page twice: English at the usual paths and
Vietnamese under /vi/. Interface text is translated here (UI, keyed by the
English template string); muscle names, equipment and the coaching cues come
from the app's own Vietnamese (GymWorkout/Localization/vi.lproj/
Content.strings, keyed by the English); the page copy lives in
page_copy_vi_*.py. Style: Tools/localization/vi_glossary.md (exercise names
stay English).
"""
import json
import re
import subprocess
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
STRINGS = 'GymWorkout/Localization/vi.lproj/Content.strings'
_PAIR = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', re.M)


def _load(text):
    return {k.replace('\\"', '"').replace('\\n', '\n'): v.replace('\\"', '"').replace('\\n', '\n')
            for k, v in _PAIR.findall(text)}


_TABLES = {}


def _table(rev):
    if rev not in _TABLES:
        text = ((REPO / STRINGS).read_text() if rev is None else
                subprocess.run(['git', '-C', str(REPO), 'show', f'{rev}:{STRINGS}'],
                               capture_output=True, text=True, check=True).stdout)
        _TABLES[rev] = _load(text)
    return _TABLES[rev]


_FIXES = json.loads((Path(__file__).resolve().parent / 'vi_src/cue_fixes_vi.json').read_text())


def content(s, rev=None):
    """The app's Vietnamese for an English data string (current table first,
    then the table at rev, which still has the full cue text)."""
    for table in (_table(None), _FIXES) + ((_table(rev),) if rev else ()):
        if s in table:
            return table[s]
    return s


LEVEL = {'beginner': 'Cơ bản', 'intermediate': 'Trung cấp', 'advanced': 'Nâng cao'}
RANK = {'primary': 'chính', 'secondary': 'phụ'}
GROUPS = {'chest': 'Ngực', 'legs': 'Chân', 'back': 'Lưng', 'shoulders': 'Vai', 'arms': 'Tay', 'core': 'Bụng'}
SHORT = {'chest': 'Ngực', 'back': 'Lưng', 'shoulders': 'Vai', 'biceps': 'Tay trước', 'triceps': 'Tay sau',
         'forearms': 'Cẳng tay', 'abs': 'Bụng', 'obliques': 'Cơ liên sườn', 'quads': 'Đùi trước',
         'glutes': 'Mông & hông', 'hamstrings': 'Gân kheo', 'calves': 'Bắp chân & ống chân'}
SECTION_HEADINGS = {'chest': 'Bài tập ngực', 'back': 'Bài tập lưng', 'shoulders': 'Bài tập vai',
                    'biceps': 'Bài tập tay trước', 'triceps': 'Bài tập tay sau', 'forearms': 'Bài tập cẳng tay',
                    'abs': 'Bài tập bụng', 'obliques': 'Bài tập cơ liên sườn', 'quads': 'Bài tập đùi trước',
                    'glutes': 'Bài tập mông và hông', 'hamstrings': 'Bài tập gân kheo',
                    'calves': 'Bài tập bắp chân và ống chân'}
EQUIP_CHIPS = {'All': 'Tất cả', 'Barbell': 'Tạ đòn', 'Dumbbell': 'Tạ đơn', 'Cable': 'Máy cáp', 'Machine': 'Máy',
               'Bodyweight': 'Không dụng cụ', 'Kettlebell': 'Tạ ấm', 'Other': 'Khác'}

# Interface text, keyed by the English template string ({} fields keep their names).
UI = {
    'Get the app': 'Tải app',
    'MUSQ exercise guide home': 'Trang chủ hướng dẫn tập MUSQ',
    '3D guides': 'Hướng dẫn 3D',
    'All exercises': 'Tất cả bài tập',
    'App demos': 'Demo app',
    'Follow MUSQ': 'Theo dõi MUSQ',
    '3D exercise guide': 'Hướng dẫn tập 3D',
    'Support': 'Hỗ trợ',
    'Privacy': 'Quyền riêng tư',
    'Terms': 'Điều khoản',
    '© 2026 MUSQ by Cuong Sam Manh. 3D models, animations and form content are the property of MUSQ and may not be reused or redistributed.':
        '© 2026 MUSQ by Cuong Sam Manh. Mô hình 3D, chuyển động và nội dung kỹ thuật thuộc về MUSQ, không được dùng lại hay phân phối lại.',
    '3D model of the {name} with the worked muscles highlighted in orange': 'Mô hình 3D bài {name}, các cơ hoạt động được tô màu cam',
    'View in 3D': 'Xem 3D',
    '3D · drag to turn': '3D · kéo để xoay',
    'Pause': 'Tạm dừng',
    'Reset view': 'Đặt lại góc nhìn',
    'Worked': 'Cơ hoạt động',
    'Download on the App Store': 'Tải trên App Store',
    'Close': 'Đóng',
    'In the MUSQ app': 'Có trong app MUSQ',
    'This exercise': 'Bài tập này',
    'See it on the 3D lifter with the muscles it works, the form cues and the common mistakes. Get MUSQ on the App Store.':
        'Xem bài trên người mẫu 3D cùng các cơ hoạt động, lưu ý kỹ thuật và lỗi thường gặp. Tải MUSQ trên App Store.',
    'Train every lift in 3D with MUSQ': 'Tập mọi bài với người mẫu 3D cùng MUSQ',
    'Nearly 500 exercises in 3D, x-ray set-up demos, stretching and a plan built around the days you train. MUSQ is free on iPhone.':
        'Gần 500 bài tập 3D, demo tư thế chuẩn bị dạng X-quang, giãn cơ và lịch tập theo đúng những ngày bạn tập. MUSQ miễn phí trên iPhone.',
    'Free on the App Store': 'Miễn phí trên App Store',
    'Inside the app': 'Bên trong app',
    'See it the way MUSQ shows it': 'Xem như cách MUSQ hướng dẫn',
    'Screen recordings from the MUSQ app on iPhone.': 'Quay màn hình app MUSQ trên iPhone.',
    'Form cues pinned to the lifter': 'Lưu ý kỹ thuật gắn ngay trên người mẫu',
    "Each coaching cue rides on the joint it's about, so “Elbows lead the sweep” stays on the elbow through the whole rep, whichever way you turn the lifter. Tap a cue for why it matters, then see its common mistake drawn in yellow on the lifter. Shown: the Low-to-High Cable Fly.":
        'Mỗi lưu ý nằm ngay trên khớp nó nói tới và đi theo suốt cả lần tập, dù bạn xoay người mẫu theo hướng nào. Chạm vào lưu ý để xem vì sao quan trọng, rồi xem lỗi thường gặp vẽ màu vàng trên người mẫu. Trong video: Low-to-High Cable Fly.',
    'X-ray set-up demos': 'Demo tư thế chuẩn bị dạng X-quang',
    'The muscles fade to glass to show what makes the set-up: the shoulder blades locking on the bench (shown), the grip and lats before a deadlift, and a bar settling onto your back for a squat.':
        'Các cơ trong suốt như kính để thấy rõ phần quyết định tư thế: xương bả vai khoá trên ghế (trong video), tay cầm và cơ lưng rộng trước khi deadlift, thanh tạ đặt lên lưng khi squat.',
    'MUSQ app screen recording: {shows}': 'Quay màn hình app MUSQ: {shows}',
    '{name} 3D model': 'Mô hình 3D {name}',
    # exercise page
    '{name}: Form Guide & Muscles Worked in 3D | MUSQ': '{name}: Hướng Dẫn Kỹ Thuật & Cơ Hoạt Động (3D) | MUSQ',
    '3D Exercise Guide': 'Hướng Dẫn Tập 3D',
    '{group} exercises': 'Bài tập {group}',
    'How to do the {name}': 'Cách tập {name}',
    'Breadcrumb': 'Điều hướng',
    'Orange = the muscles this lift works. The same 3D lifter you train with in the MUSQ app.':
        'Màu cam = các cơ bài này tác động. Đúng người mẫu 3D bạn tập cùng trong app MUSQ.',
    'Primary muscles': 'Cơ chính',
    'Equipment': 'Dụng cụ',
    'Level': 'Cấp độ',
    'Sets × reps': 'Hiệp × lần',
    'Rest': 'Nghỉ',
    'Muscles worked': 'Cơ hoạt động',
    'Estimated activation, matching the orange paint on the 3D model.': 'Mức hoạt động ước tính, khớp với màu cam trên mô hình 3D.',
    '{name}: {rank}, about {pct}% activation': '{name}: cơ {rank}, hoạt động khoảng {pct}%',
    'Form cues and common mistakes': 'Lưu ý kỹ thuật và lỗi thường gặp',
    'The same coaching points MUSQ shows on the lifter in the app.': 'Đúng những lưu ý MUSQ hiện trên người mẫu trong app.',
    'Why it matters': 'Vì sao quan trọng',
    'Common mistake': 'Lỗi thường gặp',
    'Do this instead': 'Làm đúng',
    '{name} FAQ': 'Hỏi đáp về {name}',
    'More {group} exercises': 'Bài tập {group} khác',
    'All {group}': 'Tất cả bài {group}',
    'More 3D form guides:': 'Hướng dẫn 3D khác:',
    'Browse all {n} exercises in the app →': 'Xem cả {n} bài tập trong app →',
    # library
    'Gym Exercise List by Muscle Group: {n} Exercises | MUSQ': 'Danh Sách Bài Tập Gym Theo Nhóm Cơ: {n} Bài | MUSQ',
    'All {n} exercises in the MUSQ app by muscle and equipment: chest, back, shoulders, arms, abs and legs, each on a 3D lifter. Free 3D guides for {g} lifts.':
        'Cả {n} bài tập trong app MUSQ theo nhóm cơ và dụng cụ: ngực, lưng, vai, tay, bụng và chân, bài nào cũng có người mẫu 3D. Hướng dẫn 3D miễn phí cho {g} bài.',
    'MUSQ exercise library': 'Thư viện bài tập MUSQ',
    'Exercise library': 'Thư viện bài tập',
    '3D guide': 'Hướng dẫn 3D',
    'In app': 'Trong app',
    'exercises': 'bài',
    'MUSQ · {n} exercises in 3D': 'MUSQ · {n} bài tập 3D',
    'Gym exercise list by muscle group': 'Danh sách bài tập gym theo nhóm cơ',
    'Every exercise in the MUSQ app, sorted by the muscle it trains. {g} have free 3D form guides on this site; the rest are in the app with their 3D lifter, the muscles they work and their form cues.':
        'Mọi bài tập trong app MUSQ, xếp theo nhóm cơ. {g} bài có hướng dẫn 3D miễn phí trên web này; các bài còn lại có trong app với người mẫu 3D, các cơ hoạt động và lưu ý kỹ thuật.',
    'Muscle groups': 'Nhóm cơ',
    'Search exercises': 'Tìm bài tập',
    'Search {n} exercises': 'Tìm trong {n} bài tập',
    'No exercise matches. Try another name or equipment.': 'Không có bài nào khớp. Thử tên hoặc dụng cụ khác.',
    'All {n} exercises, in 3D, in your pocket': 'Cả {n} bài tập 3D, ngay trong túi bạn',
    # hub
    '3D Exercise Guide: Proper Form for Every Muscle Group | MUSQ': 'Hướng Dẫn Tập Gym 3D: Kỹ Thuật Đúng Cho Mọi Nhóm Cơ | MUSQ',
    'Free 3D form guides for {n} key gym exercises for chest, back, legs, shoulders, arms and abs: watch each lift from any angle, see the muscles it works and avoid the common mistakes. From MUSQ, free on iPhone.':
        'Hướng dẫn kỹ thuật 3D miễn phí cho {n} bài tập gym chính: ngực, lưng, chân, vai, tay và bụng. Xem từng bài ở mọi góc, biết cơ nào hoạt động và tránh lỗi thường gặp. Từ MUSQ, miễn phí trên iPhone.',
    'Nearly 500 exercises in 3D': 'Gần 500 bài tập 3D',
    'Every lift on a moving 3D lifter you can turn to any angle, with the worked muscles lit up.':
        'Mọi bài tập trên người mẫu 3D chuyển động, xoay được mọi góc, các cơ hoạt động sáng lên.',
    'See the shoulder blades, grip and spine through glass-clear muscles before you load the bar.':
        'Nhìn xuyên qua lớp cơ trong suốt để thấy xương bả vai, tay cầm và cột sống trước khi đặt tạ.',
    'Mistakes drawn on the lifter': 'Lỗi sai vẽ ngay trên người mẫu',
    'Yellow ghost limbs show the classic errors right next to the correct form.': 'Tay chân mờ màu vàng cho thấy lỗi kinh điển ngay cạnh tư thế đúng.',
    'Stretching in 3D': 'Giãn cơ 3D',
    'Guided stretches for every muscle group on the same 3D lifter.': 'Bài giãn cơ có hướng dẫn cho mọi nhóm cơ trên cùng người mẫu 3D.',
    'Recovery and a weekly plan': 'Phục hồi và lịch tập tuần',
    'Log your sets, see which muscles have recovered and get a plan built around the days you train.':
        'Ghi lại các hiệp, xem cơ nào đã phục hồi và nhận lịch tập theo đúng những ngày bạn tập.',
    'MUSQ · 3D exercise guide': 'MUSQ · Hướng dẫn tập 3D',
    'Learn every lift <em>in 3D.</em>': 'Học mọi bài tập <em>bằng 3D.</em>',
    'Turn the lifter, slow the rep down and see exactly which muscles do the work. Free 3D form guides for {n} key exercises for chest, back, legs, shoulders, arms and abs, from the MUSQ app.':
        'Xoay người mẫu, làm chậm từng lần tập và thấy chính xác cơ nào đang làm việc. Hướng dẫn kỹ thuật 3D miễn phí cho {n} bài tập chính cho ngực, lưng, chân, vai, tay và bụng, từ app MUSQ.',
    'Browse exercises': 'Xem bài tập',
    'exercises in the app →': 'bài tập trong app →',
    'every rep, any angle': 'mọi lần tập, mọi góc nhìn',
    'set-up demos': 'demo tư thế chuẩn bị',
    '{name} form guide →': 'Hướng dẫn {name} →',
    'What MUSQ does': 'MUSQ làm được gì',
    'The full library: {n} exercises': 'Toàn bộ thư viện: {n} bài tập',
    'Browse all': 'Xem tất cả',
    'Every exercise in the MUSQ app, by the muscle it trains. {g} have free 3D guides here; the rest are in the app.':
        'Mọi bài tập trong app MUSQ theo nhóm cơ. {g} bài có hướng dẫn 3D miễn phí ở đây; các bài còn lại có trong app.',
    'Exercise library by muscle': 'Thư viện bài tập theo nhóm cơ',
    'English': 'English',
    'Tiếng Việt': 'Tiếng Việt',
}


def copy():
    """The Vietnamese page copy, keyed by the English exercise name."""
    out = {}
    for n in (1, 2, 3):
        out.update(__import__(f'page_copy_vi_{n}').COPY_VI)
    return out
