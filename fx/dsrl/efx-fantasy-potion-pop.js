// 노엘: 던진 물약병이 깨질 때. 하얀 섬광, 유리 조각(가는 빛 조각)이 빙글 돌며 튀어 떨어지고,
// 물약 물보라가 사방으로 튀며, 작은 거품 고리 몇 개가 흔들리며 떠오르다 톡 꺼진다. 0.65초.
// 색은 팔레트(어두운 → 밝은). 기본은 초록 물약, 니힐이 연 차원에서는 보랏빛 변형. 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, x0, y0, r, w, c, a) => p.each(x0 - r - w - 1, y0 - r - w - 1, x0 + r + w + 1, y0 + r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x - x0, y - y0) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL fantasy potion pop", desc: "A potion bottle shatters: a white flash, glass slivers spinning out and falling, a splash of potion, little bubble rings wobbling up and popping.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [112, 132], density: 2, origin: [56, 60], duration: 0.65, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a2a10", "#1a7a2a", "#5ae86a", "#c8ffc0", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.95);
    p.disc(0, 0, 7 + 2 * f, C[3], 0.4 * f);
  }
  // 물약 물보라: 사방으로 튀는 짧은 줄기
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + R.range(-0.25, 0.25), v = R.range(12, 19), life = R.range(0.4, 0.6);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), len = 4 * (1 - s) + 1, cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= len; j++) p.blend(cx * (d - j), cy * (d - j) + 6 * s * s, j === 0 ? (s < 0.3 ? WHITE : C[3]) : C[2], (1 - s) * (1 - j / (len + 1)));
  }
  // 유리 조각: 짧은 빛 막대가 돌며 날아가 아래로 떨어진다
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), v = R.range(70, 110), life = R.range(0.35, 0.55), spin = R.range(-22, 22), len = R.range(1.5, 3);
    if (t >= life) continue;
    const s = t / life, drag = 4, f = (1 - Math.exp(-drag * t)) / drag;
    const x = Math.cos(a) * v * f, y = Math.sin(a) * v * f + 70 * t * t;
    const r = a + spin * t, cx = Math.cos(r) * len, cy = Math.sin(r) * len;
    const glint = Math.cos(r * 2) > 0.3;                       // 돌다가 빛을 받는 순간
    for (let j = -1; j <= 1; j += 0.5) p.blend(x + cx * j, y + cy * j, glint ? WHITE : C[3], (1 - s) * (glint ? 1 : 0.8));
  }
  // 거품 고리: 흔들리며 떠올라 톡 꺼진다
  for (let i = 0; i < 6; i++) {
    const x0 = R.range(-9, 9), st = R.range(0.08, 0.3), life = R.range(0.35, 0.55), rr = R.range(1.2, 2.2), ph = R.range(0, 6.28);
    const s = (k - st) / life;
    if (s <= 0 || s >= 1) continue;
    const x = x0 + Math.sin(ph + s * 9) * 1.5, y = R.range(-2, 4) - 18 * ease.outCubic(s);
    if (s > 0.85) { p.blend(x - rr - 1, y, C[3], 0.8); p.blend(x + rr + 1, y, C[3], 0.8); continue; }   // 톡
    sring(p, x, y, rr, 0.8, C[3], 0.9);
    p.blend(x - 0.6, y - 0.6, WHITE, 0.9);
  }
}
