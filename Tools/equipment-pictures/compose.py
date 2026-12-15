# Renders from render.py -> the app's equipment pictures: cropped, centred on
# a clear 512 px square, written into Assets.xcassets/Equipment.
#   python3 compose.py <render folder> [out folder]
import json, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '../../GymWorkout/Assets.xcassets/Equipment')
BOX = (438, 418)


def compose(source, target):
    im = Image.open(source).convert('RGBA')
    im = im.crop(im.split()[3].point(lambda a: 255 if a > 8 else 0).getbbox())
    k = min(BOX[0] / im.width, BOX[1] / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    page = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    # Tall machines stand on one line; flat ones sit in the middle.
    y = 476 - im.height if im.height >= BOX[1] - 2 else 267 - im.height // 2
    page.paste(im, (256 - im.width // 2, y), im)
    page.save(target, optimize=True)


if __name__ == '__main__':
    renders, out = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else None)
    for name in sorted(f for f in os.listdir(renders) if f.startswith('equip-') and f.endswith('.png')):
        if out:
            os.makedirs(out, exist_ok=True)
            compose(os.path.join(renders, name), os.path.join(out, name))
            continue
        folder = os.path.join(ASSETS, name[:-4] + '.imageset')
        os.makedirs(folder, exist_ok=True)
        compose(os.path.join(renders, name), os.path.join(folder, name))
        contents = {'images': [{'filename': name, 'idiom': 'universal', 'scale': '2x'}],
                    'info': {'author': 'xcode', 'version': 1}}
        with open(os.path.join(folder, 'Contents.json'), 'w') as f:
            f.write(json.dumps(contents, indent=2, separators=(',', ' : ')))
