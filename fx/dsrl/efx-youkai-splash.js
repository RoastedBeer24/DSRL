// 가라카사 소녀: 표식이 터져 물방울 고리가 퍼질 때. 하얀 섬광 뒤 물기둥 왕관이 사방으로 튀고(가는 줄기),
// 두 겹의 물결 고리가 빠르게 번지며 얇아진다. 0.55초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL youkai splash", desc: "A water burst: a white flash, a crown of thin spray streaks thrown all around, two ripple rings racing out and thinning.",
  tags: ["dsrl", "water", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06222a", "#107a8a", "#4ae8ff", "#b0f8ff", "#ffffff"], seed: 9 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 3 + 3 * f, WHITE, 0.95);
    p.disc(0, 0, 7 + 2 * f, C[3], 0.35 * f);
  }
  // 물결 고리 두 겹
  for (let i = 0; i < 2; i++) {
    const s = Math.min(1, Math.max(0, (t - i * 0.07) / 0.42));
    if (s <= 0 || s >= 1) continue;
    const rr = 3 + (i ? 16 : 24) * ease.outExpo(s);
    sring(p, rr, s < 0.3 ? 1.4 : 1.0, s < 0.15 ? WHITE : i ? C[2] : C[3], (i ? 0.45 : 0.7) * (1 - s));
  }
  // 물보라 줄기: 사방으로, 감속하며 짧아진다
  for (let i = 0; i < 14; i++) {
    const a = (i / 14) * Math.PI * 2 + R.range(-0.2, 0.2), v = R.range(16, 27), life = R.range(0.55, 0.95);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 4 + v * ease.outQuart(s), len = 6 * (1 - s) + 1;
    const cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= len; j++)
      p.blend(cx * (d - j), cy * (d - j), j === 0 ? (s < 0.4 ? WHITE : C[4]) : j < 3 ? C[3] : C[2], Math.min(1, 1.4 * (1 - s)) * (1 - j / (len + 1)));
  }
}
