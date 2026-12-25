// 시그리 얼음 깨짐(한 번): 창이 박힌 자리. 흰 섬광과 서리 안개가 번지고, 날카로운 얼음 조각(가늘고 긴 삼각)이
// 바깥으로 튀며 돈다. 바닥 쪽으로 서리 가루가 내려앉는다. 0.45초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri ice shatter", desc: "An ice shatter where a spear strikes: a white flash and a puff of frost mist, long sharp ice slivers flying out and spinning, frost dust settling.",
  tags: ["dsrl", "ice", "shatter", "impact", "one-shot"],
  size: [104, 104], density: 2, origin: [52, 52], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], seed: 11 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, u = t / D;
  if (u >= 0.96) return;
  const R = new Rng(o.seed);
  // 서리 안개
  const m = clamp(1 - u * 1.25);
  if (m > 0) p.disc(0, 0, 3 + 8 * ease.outCubic(u), C[3], 0.18 * m * m);
  // 섬광
  const f = 1 - clamp(t / 0.07);
  if (f > 0) { p.disc(0, 0, 3 + 5 * f, WHITE, f); p.disc(0, 0, 6 + 5 * f, C[3], 0.3 * f); }
  // 고리
  const rk = ease.outQuart(clamp(t / 0.22)), ra = 1 - clamp((t - 0.06) / 0.2);
  if (ra > 0) {
    const r = 4 + 15 * rk, n = Math.ceil(r * 7);
    for (let i = 0; i < n; i++) { const g = (i / n) * Math.PI * 2; p.blend(Math.cos(g) * r, Math.sin(g) * r, C[3], ra); }
  }
  // 얼음 조각: 가늘고 긴 삼각이 날아가며 돈다
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * Math.PI * 2 + R.range(-0.25, 0.25), sp = R.range(14, 22), L = R.range(3, 6), spin = R.range(-9, 9);
    const k = ease.outCubic(clamp(u * 1.1)), d = 3 + sp * k;
    const x = Math.cos(a) * d, y = Math.sin(a) * d + 4 * u * u;
    const fade = 1 - clamp((u - 0.4) / 0.55);
    if (fade <= 0) continue;
    const ang = a + spin * u, cx = Math.cos(ang), cy = Math.sin(ang), Lf = L * (0.3 + 0.7 * fade);
    const c = u < 0.2 ? WHITE : C[3];
    p.tri(x + cx * Lf, y + cy * Lf, x - cx * Lf * 0.5 - cy * 1.2, y - cy * Lf * 0.5 + cx * 1.2, x - cx * Lf * 0.5 + cy * 1.2, y - cy * Lf * 0.5 - cx * 1.2, c, 1);
    p.blend(x + cx * L, y + cy * L, WHITE, fade);
  }
  // 가라앉는 서리 가루
  for (let i = 0; i < 8; i++) {
    const x0 = R.range(-12, 12), st = R.range(0.08, 0.2), s = clamp((t - st) / 0.25);
    if (s <= 0 || s >= 1) continue;
    p.blend(x0 + Math.sin(s * 6 + i) * 1.5, R.range(-6, 2) + 10 * s, s < 0.4 ? WHITE : C[3], 0.8 * (1 - s));
  }
}
