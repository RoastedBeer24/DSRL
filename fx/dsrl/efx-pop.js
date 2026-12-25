// 보스 패턴 공용: 터짐 (표식이 터질 때). 하얀 섬광, 빠르게 퍼지며 옅어지는 고리, 감속하며 흩어지는 불티.
// 탄보다 크게 보이지 않도록 반지름 16 안팎. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 고리: 반지름 r, 굵기 w 의 띠를 진짜 알파로 (망점 없이)
const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL efx pop", desc: "A compact burst: one white hero frame, a ring snapping out and thinning, sparks that brake and fade.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#8a1f3a", "#ff4a5a", "#ffa0a8", "#ffffff"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 섬광 (첫 두 프레임)
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95);
    p.disc(0, 0, 7 + 3 * f, C[3], 0.45 * f);
    p.glow(0, 0, 18, C[3], 0.9 * f);
  }
  // 고리
  const u = Math.min(1, t / 0.3), rr = 3 + 15 * ease.outExpo(u);
  if (u < 1) {
    sring(p, rr, u < 0.3 ? 1.6 : 1.1, u < 0.25 ? WHITE : C[3], Math.min(1, 1.3 - u * 1.3));
    for (let i = 0; i < 12; i++) p.light(Math.cos(i * 0.5236) * rr, Math.sin(i * 0.5236) * rr, C[2], 0.18 * (1 - u));
  }
  // 불티: 감속하며 흩어진다
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * Math.PI * 2 + R.range(-0.3, 0.3), vmax = R.range(11, 18), life = R.range(0.55, 0.95);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 3 + vmax * ease.outQuart(s), tail = 3 * (1 - s) + 0.5;
    const cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= tail; j++) p.blend(cx * (d - j), cy * (d - j), j === 0 ? (s < 0.4 ? WHITE : C[3]) : C[2], (1 - s) * (1 - j / (tail + 1)));
    p.light(cx * d, cy * d, C[2], 0.2 * (1 - s));
  }
}
