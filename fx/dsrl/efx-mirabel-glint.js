// 마법 왕국 미라벨: 거울이 빛을 되받아치는 순간의 반짝임. 흰 점이 번쩍이며 긴 가로·세로 빛살과 짧은 대각 빛살이 뻗고,
// 납작한 은빛 고리가 퍼지며, 작은 반짝이 셋이 늦게 깜빡인다. 광선이 꺾이는 점, 탄이 반사되는 점, 거울이 맺히는 점에. 0.45초.
import { fit, ease, WHITE, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mirabel glint", desc: "A mirror glint: a white point flashes, long horizontal and vertical rays with short diagonals shoot out, a flat silver ring spreads and three tiny sparkles blink late.",
  tags: ["dsrl", "fantasy", "mirror", "sparkle", "one-shot"],
  size: [72, 72], density: 2, origin: [36, 36], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1450", "#6a44b0", "#b48aff", "#e6dcff", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  // 빛살: 빠르게 뻗고 천천히 가늘어진다
  const g = ease.outExpo(clamp(k / 0.25)), f = 1 - ease.inQuad(clamp((k - 0.15) / 0.8));
  const L = 15 * g * (0.4 + 0.6 * f), l2 = L * 0.4;
  for (const [dx, dy, len] of [[1, 0, L], [-1, 0, L], [0, 1, L * 0.85], [0, -1, L * 0.85], [0.71, 0.71, l2], [-0.71, 0.71, l2], [0.71, -0.71, l2], [-0.71, -0.71, l2]]) {
    for (let j = 1; j <= len; j++) {
      const u = j / (len + 1);
      p.blend(dx * j, dy * j, u < 0.3 ? WHITE : u < 0.65 ? C[3] : C[2], (1 - u) * f);
    }
  }
  // 심지
  p.disc(0, 0, 2.6 * (1 - k) + 0.6, WHITE, Math.min(1, 1.6 * f));
  if (k < 0.12) p.disc(0, 0, 4.5, C[3], 0.6 * (1 - k / 0.12));
  // 납작한 은빛 고리
  if (k < 0.75) {
    const u = k / 0.75, r = 3 + 11 * ease.outCubic(u);
    for (let i = 0; i < 72; i++) {
      const a = i / 72 * Math.PI * 2;
      p.blend(Math.cos(a) * r, Math.sin(a) * r * 0.55, u < 0.3 ? WHITE : C[3], 0.7 * (1 - u));
    }
  }
  // 늦게 깜빡이는 작은 반짝이
  for (let i = 0; i < 3; i++) {
    const t0 = 0.25 + 0.15 * i, s = (k - t0) / 0.3;
    if (s < 0 || s > 1) continue;
    const a = rand(i, o.seed) * Math.PI * 2, d = 7 + 5 * rand(i + 9, o.seed);
    const x = Math.round(Math.cos(a) * d), y = Math.round(Math.sin(a) * d), b = Math.sin(s * Math.PI);
    p.blend(x, y, WHITE, b);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + dx, y + dy, C[3], 0.6 * b);
  }
}
