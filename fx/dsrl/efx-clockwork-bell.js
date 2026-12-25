// 태엽 공중 도시: 종소리 (종지기의 종이 울릴 때, 자정의 종). 한 프레임 하얀 타격 뒤 굵은 금빛 고리 셋이
// 차례로 퍼지며 가늘어지고, 고리마다 바깥으로 짧은 떨림 선이 돋았다 사라진다. 0.75초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL clockwork bell", desc: "A bell toll: a white strike, three golden rings spreading one after another and thinning, short vibration ticks bristling off each ring.",
  tags: ["dsrl", "bell", "sound", "one-shot"],
  size: [184, 184], density: 2, origin: [92, 92], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1e06", "#8a6210", "#ffc860", "#fff0b0", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), ph = R.range(0, 1);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 6 + 3 * f, WHITE, 0.9);
    p.disc(0, 0, 10 + 3 * f, C[3], 0.4 * f);
    p.glow(0, 0, 20, C[3], 0.9 * f);
  }
  for (let j = 0; j < 3; j++) {
    const u = clamp((t - j * 0.12) / 0.5);
    if (u <= 0 || u >= 1) continue;
    const r = 6 + 36 * ease.outCubic(u), w = 2.6 * (1 - u) + 0.9, al = (1 - u) * (j === 0 ? 1 : 0.7);
    sring(p, r, w, u < 0.15 ? WHITE : j === 0 ? C[3] : C[2], al);
    // 떨림 선: 고리 바깥에 짧게, 종의 진동처럼 번갈아
    const n = 16;
    for (let i = 0; i < n; i++) {
      if ((i + j) % 2) continue;
      const a = ((i + ph + j * 0.5) / n) * Math.PI * 2, L = 2 + 3 * (1 - u);
      for (let q = 1; q <= L; q++) p.blend(Math.cos(a) * (r + 1 + q), Math.sin(a) * (r + 1 + q), q < 2 ? C[3] : C[2], al * 0.7 * (1 - q / (L + 1)));
    }
    for (let i = 0; i < 12; i++) p.light(Math.cos(i * 0.5236) * r, Math.sin(i * 0.5236) * r, C[2], 0.15 * al);
  }
}
