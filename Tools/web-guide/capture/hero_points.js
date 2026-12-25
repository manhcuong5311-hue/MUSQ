// Finds the points of hero_points.json: for each label of the home page's phone, the spot on the web model's skin that
// stays on the joint the app pins the label to. Run it in the console of http://localhost:4174/ (capture/server.py)
// after the lifter has loaded, whenever the hero's model or camera changes. Joints: the lift's CueAnnotations.
const JOINTS = { bar: 'support_TrapeziusUpper_L', shelf: 'CTRL_finger_middle_01_L', brace: 'spine', knee: 'patella_R', depth: 'pelvis', drive: 'foot_L' };
const mv = document.querySelector('.stage model-viewer');
const symbols = (o) => Object.getOwnPropertySymbols(o);
const scene = mv[symbols(mv).concat(symbols(Object.getPrototypeOf(mv))).find((s) => s.description === 'scene')];
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const bones = {};
scene.traverse((o) => { for (const k in JOINTS) if (o.name === JOINTS[k]) bones[k] = o; });
const camera = scene.getCamera(), V = camera.position.constructor;
const at = (k) => {
  const p = new V();
  bones[k].updateWorldMatrix(true, false);
  p.setFromMatrixPosition(bones[k].matrixWorld).project(camera);
  return [(p.x + 1) / 2 * mv.clientWidth, (1 - p.y) / 2 * mv.clientHeight];
};
const found = [];
mv.scrollIntoView({ block: 'center' });
mv.pause();
for (const t of [0, 0.6, 1.2, 1.8, 2.6, 3.3]) {
  mv.currentTime = t;
  await wait(150);
  const r = mv.getBoundingClientRect();
  for (const k in bones) {
    const [x, y] = at(k);
    for (const [dx, dy] of [[0, 0], [4, 0], [-4, 0], [0, 4], [0, -4], [7, 3], [-7, 3], [3, -7]]) {
      const surface = mv.surfaceFromPoint(r.left + x + dx, r.top + y + dy);
      if (surface && !found.some((c) => c.surface === surface)) found.push({ k, surface, sum: 0, worst: 0 });
    }
  }
}
found.forEach((c, i) => {
  const el = document.createElement('span');
  el.slot = c.slot = 'hotspot-try-' + i;
  el.dataset.surface = c.surface;
  mv.append(el);
});
// Surface points move only while the clip plays: compare them with the joints over one rep.
mv.currentTime = 0;
mv.play();
let n = 0;
for (const start = performance.now(); performance.now() - start < 4600; n += 1) {
  await wait(80);
  await new Promise((r) => requestAnimationFrame(r));
  found.forEach((c) => {
    const p = mv.queryHotspot(c.slot).canvasPosition, [x, y] = at(c.k), d = Math.hypot(p.x - x, p.y - y);
    c.sum += d;
    c.worst = Math.max(c.worst, d);
  });
}
mv.querySelectorAll('[slot^="hotspot-try"]').forEach((el) => el.remove());
console.log(JSON.stringify(Object.fromEntries(Object.keys(bones).map((k) => [k, found.filter((c) => c.k === k)
  .sort((a, b) => a.sum - b.sum).slice(0, 3).map((c) => [+(c.sum / n).toFixed(1), +c.worst.toFixed(1), c.surface])])), null, 1));
