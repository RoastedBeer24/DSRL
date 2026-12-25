// 뇌수 수인: 몸에서 전기가 튀는 순간 (번개를 부를 때, 탄을 쏠 때, 번개 격자가 내리꽂힐 때).
// 가운데 하얀 섬광에서 짧은 지그재그 전기 갈래 대여섯이 뻗어 두 프레임마다 모양을 바꾸며 깜빡이고,
// 끝에서 작은 불티가 튄다. 둥근 알갱이는 없다. 0.32초. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng, bolt } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const zap = (p, pts, core, rim, a) => {
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1], [x1, y1] = pts[i], n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
    for (let j = 0; j <= n; j++) {
      const x = x0 + (x1 - x0) * j / n, y = y0 + (y1 - y0) * j / n;
      p.blend(x, y - 1, rim, 0.22 * a);
      p.blend(x, y + 1, rim, 0.22 * a);
    }
  }
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1], [x1, y1] = pts[i], n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
    for (let j = 0; j <= n; j++) p.blend(x0 + (x1 - x0) * j / n, y0 + (y1 - y0) * j / n, core, a);
  }
};

export const meta = {
  name: "DSRL youkai spark", desc: "An electric crackle: from a white flash five or six short jagged arcs reach out, re-forming every two frames, tiny sparks flying off their tips.",
  tags: ["dsrl", "lightning", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 0.32, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a04", "#8a6a10", "#ffe04a", "#fff6b0", "#ffffff"], seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.95) return;
  if (t < 0.06) {
    const f = 1 - t / 0.06;
    p.disc(0, 0, 2 + 2 * f, WHITE, 0.95);
    p.disc(0, 0, 4 + 2 * f, C[3], 0.35 * f);
  }
  // 전기 갈래: 길이는 빠르게 뻗고, 두 프레임마다 다시 그린다
  const fr = Math.floor(t * 15), Q = new Rng(o.seed * 13 + fr);
  const reach = ease.outExpo(Math.min(1, t / 0.08)), a0 = k < 0.5 ? 1 : Math.max(0, 1 - (k - 0.5) / 0.4);
  const N = 6;
  for (let i = 0; i < N; i++) {
    const R = new Rng(o.seed * 5 + i);
    const ang = (i / N) * Math.PI * 2 + R.range(-0.35, 0.35), L = R.range(12, 20) * reach;
    if (L < 2) continue;
    const pts = bolt(Q, Math.cos(ang) * 2, Math.sin(ang) * 2, Math.cos(ang) * L, Math.sin(ang) * L, { jag: 0.28, depth: 3 });
    zap(p, pts, fr % 2 ? C[3] : WHITE, C[2], a0 * (fr % 2 ? 0.75 : 1));
  }
  // 불티: 갈래 끝에서 튀어 감속
  const R = new Rng(o.seed);
  for (let i = 0; i < 8; i++) {
    const ang = R.range(0, 6.28), v = R.range(14, 22), st = R.range(0.03, 0.1), life = R.range(0.5, 0.8);
    const s = Math.min(1, Math.max(0, (k - st) / life));
    if (s <= 0 || s >= 1) continue;
    const d = 8 + v * ease.outCubic(s);
    p.blend(Math.cos(ang) * d, Math.sin(ang) * d, s < 0.3 ? WHITE : C[3], 1 - s);
    p.blend(Math.cos(ang) * (d - 1.2), Math.sin(ang) * (d - 1.2), C[2], 0.6 * (1 - s));
  }
}
