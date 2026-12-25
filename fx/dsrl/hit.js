// 탄 명중: 가늘게 뾰족한 네 갈래 별빛이 번쩍하고, 짧은 불티 다섯이 튄다. 작고 짧다(자주 겹친다). 2배 밀도.
import { fit, ease, rand, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL hit", desc: "A tiny hit glint: a needle-sharp four-point star flashes and shrinks, five short tapered sparks fly.", tags: ["dsrl", "impact", "one-shot"],
  size: [48, 48], origin: [24, 24], density: 2, duration: 0.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a1626", "#ff6a5a", "#ffd0c0", "#ffffff"], seed: 2 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn((x + 0.5) / 2, (y + 0.5) / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
export function draw(p, t, o) {
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.95) return;
  const L = k < 0.15 ? 4.4 + 18 * k : 7.1 * Math.max(0, 1 - (k - 0.15) / 0.6);
  for (let i = 0; i < 5; i++) {
    const a = (i + 0.35 + (rand(i, 2) - 0.5) * 0.7) / 5 * TAU, h = 5 + 17 * ease.outCubic(k) * (0.6 + 0.4 * rand(i, 3)), n = Math.ceil(6 * (1 - k)) + 1;
    for (let j = 0; j < n; j++) p.blend(Math.cos(a) * (h - j), Math.sin(a) * (h - j), j < 2 ? WHITE : j < 4 ? C[2] : C[1], (1 - j / n) * Math.min(1, 2 - 2 * k));
  }
  if (L > 0.4) paint(p, -12, -12, 12, 12, (x, y) => {
    const ax = Math.abs(x), ay = Math.abs(y), v = Math.sqrt(ax / L) + Math.sqrt(ay / L);   // 오목한 네 갈래 별
    if (v < 1.02) return [v < 0.8 ? WHITE : v < 0.92 ? C[2] : C[1], 1];
  });
}
