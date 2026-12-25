"""Writes capture/jobs.json from exercises.tsv and the thumbnails' pose times.

A lift opens at the app's own framing, unless web_orbit.json gives it a clearer
angle for the page (a post or the stack covers the lifter in the app's)."""
import json, math
from pathlib import Path

HERE = Path(__file__).resolve().parent
poses = json.loads((HERE.parent.parent / 'thumbnails/posetimes.json').read_text())
turned = json.loads((HERE.parent / 'web_orbit.json').read_text())
jobs = []
for line in (HERE.parent / 'exercises.tsv').read_text().splitlines():
    if line.strip():
        slug, name, model, body, yaw = line.split('\t')
        jobs.append(dict(slug=slug, orbit=f'{turned.get(slug, round(-math.degrees(float(yaw))))}deg 75deg auto',
                         pose=poses.get(name, {}).get('time', 1.33)))
(HERE / 'jobs.json').write_text(json.dumps(jobs, indent=1))
print(len(jobs), 'jobs')
