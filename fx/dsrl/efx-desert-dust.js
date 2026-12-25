// 태양의 사막: 모래 먼지 (전갈이 모래에서 솟을 때, 회오리가 들어올 때). 모래가 확 터져 오르며 황토빛
// 먼지 덩이가 부풀어 퍼지고(위가 밝다), 굵은 모래알이 흩어져 떨어진다. 아래에 옅은 모래 고리. 0.8초. 진짜 알파.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a, sy = 1) => p.each(-r - w - 1, -r * sy - w - 1, r + w + 1, r * sy + w + 1, (x, y, sx, sy2) => {
  const d = Math.abs(Math.hypot(x, y / sy) - r);
  if (d < w) p.blendPx(sx, sy2, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL desert dust", desc: "A sand burst: dust erupts and swells into ochre billows lit on top, coarse grains fly out and drop, a faint ring of sand spreads underneath.",
  tags: ["dsrl", "sand", "dust", "one-shot"],
  size: [176, 128], density: 2, origin: [88, 60], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a2410", "#7a5428", "#c8904a", "#f0d090", "#fff4d8"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.06) {
    const f = 1 - t / 0.06;
    p.disc(0, 0, 4 + 3 * f, C[4], 0.9 * f);
    p.glow(0, 0, 12, C[3], 0.5 * f);
  }
  // 모래 고리
  const u = clamp(t / 0.55);
  if (u < 1) sring(p, 4 + 18 * ease.outExpo(u), 1.4, C[3], 0.55 * (1 - u), 0.6);
  // 먼지 덩이
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + R.range(-0.3, 0.3), v = R.range(4, 15), st = R.range(0, 0.1), r0 = R.range(3, 5), life = R.range(0.6, 0.9);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outQuart(s), x = Math.cos(a) * d * 1.2, y = Math.sin(a) * d * 0.7 - 6 * ease.outQuad(s);
    const r = r0 + 5 * ease.outCubic(s), al = (1 - ease.inQuad(s)) * 0.4;
    p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.2 && q > 0.35 ? C[3] : q > 0.75 ? C[1] : C[2]), (q) => al * (1 - q * q * 0.8));
  }
  // 굵은 모래알: 튀어 올랐다 떨어진다
  for (let i = 0; i < 14; i++) {
    const a = R.range(-Math.PI, 0), v = R.range(40, 90), life = R.range(0.35, 0.6), st = R.range(0, 0.06);
    const s = t - st;
    if (s <= 0 || s >= life) continue;
    const q = s / life, x = Math.cos(a) * v * s * 0.8, y = Math.sin(a) * v * s * 0.7 + 0.5 * 220 * s * s;
    p.blend(x, y, q < 0.3 ? C[4] : C[3], 1 - q);
    p.blend(x, y - 1, C[2], 0.5 * (1 - q));
  }
  void WHITE;
}
