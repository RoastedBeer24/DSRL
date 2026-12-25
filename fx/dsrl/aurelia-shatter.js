// 아우렐리아: 금 조각상이 부서짐 (0.45초, 원점이 조각상 자리). 금이 하얗게 번쩍이며 금이 가고,
// 모난 금박 조각들이 돌며 사방으로 튀어 떨어지고, 금가루가 잠깐 흩날린다. 색: palette(금, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurelia gold statue shatter", desc: "A small gold statue shatters: a white crack flash, angular gold-leaf shards spin outward and fall, and a pinch of gold dust glitters away.",
  tags: ["dsrl", "gold", "impact", "one-shot"],
  size: [72, 72], density: 2, origin: [36, 36], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a3806", "#a87010", "#e8b028", "#ffe070", "#fff8d8"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  // 금 가는 섬광: 가운데에서 갈라지는 흰 금 넷
  if (t < 0.12) {
    const k = 1 - t / 0.12;
    for (let i = 0; i < 4; i++) {
      const R = rng(o.seed, 300 + i);
      const a = i * Math.PI / 2 + R.range(-0.5, 0.5), L = R.range(4, 7);
      p.line(0, 0, Math.cos(a) * L, Math.sin(a) * L, WHITE, 1);
    }
    p.each(-4, -4, 4, 4, (x, y, sx, sy) => { const d = Math.hypot(x, y) / 4; if (d < 1) p.blendPx(sx, sy, d < 0.5 ? WHITE : C[4], (1 - d) * k); });
    p.light(0, 0, C[4], 0.7 * k);
  }
  // 조각
  for (let i = 0; i < 8; i++) {
    const R = rng(o.seed, i);
    const a = i * Math.PI / 4 + R.range(-0.35, 0.35), sp = R.range(30, 52), st = R.range(0.02, 0.06), spin = R.range(-14, 14);
    if (t < st) continue;
    const tt = t - st, q = ease.outCubic(clamp(tt / 0.3));
    const x = Math.cos(a) * sp * q * 0.42, y = Math.sin(a) * sp * q * 0.42 + 40 * tt * tt;
    const al = 1 - ease.inQuad(clamp((tt - 0.18) / 0.2));
    if (al <= 0) continue;
    const r = spin * tt, cs = Math.cos(r), sn = Math.sin(r), s = R.range(1.6, 2.6);
    const pts = [[-s, -s * 0.5], [s * 0.4, -s * 0.9], [s, s * 0.3], [-s * 0.5, s * 0.7]].map(([u, v]) => [x + u * cs - v * sn, y + u * sn + v * cs]);
    p.poly(pts, (i & 1) ? C[3] : C[2], 1 * (al > 0.5 ? 1 : 0));
    if (al <= 0.5) for (const [u, v] of pts) p.blend(u, v, C[2], al * 1.6);
    p.blend(pts[1][0], pts[1][1], WHITE, al);
  }
  // 금가루
  for (let i = 0; i < 10; i++) {
    const R = rng(o.seed, 100 + i);
    const a = R.range(0, Math.PI * 2), sp = R.range(14, 30), st = R.range(0.04, 0.12);
    if (t < st) continue;
    const tt = t - st, q = ease.outCubic(clamp(tt / 0.3));
    const al = 1 - q;
    p.blend(Math.cos(a) * sp * q * 0.5, Math.sin(a) * sp * q * 0.5 + 10 * tt, Math.sin(tt * 40 + i) > 0 ? WHITE : C[3], al);
  }
}
