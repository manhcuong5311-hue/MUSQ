#!/usr/bin/env python3
"""asc_pack.py FOLDER OUT: one pack per store page and device, for asc_page.js (see the README, "On App Store Connect").

FOLDER is a finished set (out5, or the folder of sets on the Desktop); every picture is <device>-<tag>-NN-Name.png.
A pack is a length (uint32, little endian), a JSON list of {name, size, sha}, then the PNG files one after another.
pixels.json holds a fingerprint of each picture's pixels: Apple keeps a PNG as it is, so the page can be compared exactly.
"""
import hashlib, json, os, re, struct, sys
from PIL import Image

SIZE = {"iPhone": (1290, 2796), "iPad": (2064, 2752)}
LIMIT = 10_000_000          # one file for the browser's upload tool


def main():
    folder, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    sets = {}
    for where, _, files in os.walk(folder):
        if "/." in where:
            continue
        for name in files:
            m = re.match(r"^(iPhone|iPad)-(.+)-(\d\d)-.+\.png$", name)
            if m:
                sets.setdefault((m[1], m[2]), []).append((m[3], name, os.path.join(where, name)))
    counts = {len(v) for v in sets.values()}
    if len(counts) != 1:
        sys.exit(f"the sets differ in length: { {'-'.join(k): len(v) for k, v in sets.items()} }")
    pixels = {}
    for (device, tag), pictures in sorted(sets.items()):
        pictures.sort()
        if [p[0] for p in pictures] != [f"{i:02d}" for i in range(1, len(pictures) + 1)]:
            sys.exit(f"{device}-{tag}: numbers missing or double: {[p[1] for p in pictures]}")
        head, body = [], []
        for _, name, path in pictures:
            data = open(path, "rb").read()
            image = Image.open(path)
            if image.size != SIZE[device] or image.mode != "RGB":
                sys.exit(f"{name}: {image.size} {image.mode}, the store wants {SIZE[device]} RGB")
            head.append({"name": name, "size": len(data), "sha": hashlib.sha256(data).hexdigest()})
            body.append(data)
            pixels.setdefault(f"{device}-{tag}", []).append(
                hashlib.sha256(image.convert("RGBA").tobytes()).hexdigest()[:16])
        head = json.dumps(head).encode()
        pack = struct.pack("<I", len(head)) + head + b"".join(body)
        if len(pack) > LIMIT:
            sys.exit(f"{device}-{tag}: {len(pack):,} bytes, over the {LIMIT:,} of one upload")
        with open(os.path.join(out, f"{device}-{tag}.bin"), "wb") as f:
            f.write(pack)
    with open(os.path.join(out, "pixels.json"), "w") as f:
        json.dump(pixels, f, separators=(",", ":"))
    print(len(sets), "packs of", counts.pop(), "pictures in", out)


main()
