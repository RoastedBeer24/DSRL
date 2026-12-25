// 노엘의 얼음 물약이 터질 때: 하늘빛 서리 고리가 퍼지며 바닥에서 얼음 결정 여섯이 솟았다가 반짝이고 부서져 가루가 되고,
// 눈 결정 반짝이가 흩날린다. 0.8초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TR = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => { const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, a); });

export const meta = {
  name: "DSRL noel frost potion", desc: "An ice potion bursts: a sky-blue frost ring spreads, six ice crystals jut out, glint, crumble into powder, and snow sparkles drift.",
  tags: ["dsrl", "ice", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a2a5a", "#2a7ad0", "#6ad0ff", "#c8f4ff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.06) p.disc(0, 0, 5, WHITE, 0.9);
  const q = clamp(k / 0.5);
  if (q < 1) { const rr = 5 + 20 * ease.outCubic(q); TR(p, 0, 0, rr, 2 * (1 - q) + 0.5, C[2], 0.85 * (1 - q)); TR(p, 0, 0, rr - 2, 1, C[3], 0.5 * (1 - q)); p.disc(0, 0, rr * 0.8, C[1], 0.15 * (1 - q)); }
  // 얼음 결정: 바깥으로 뻗은 마름모
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * 6.28 + 0.3 + R.range(-0.15, 0.15), L = R.range(9, 14), grow = ease.outBack ? ease.outBack(clamp(k / 0.2)) : ease.outCubic(clamp(k / 0.2));
    const brk = clamp((k - 0.5) / 0.3);
    if (brk >= 1) continue;
    const len = L * Math.min(1.1, grow), w = 2.4;
    const ca = Math.cos(a), sa = Math.sin(a);
    p.each(-16, -16, 16, 16, (x, y, sx, sy) => {
      const u = x * ca + y * sa, v = -x * sa + y * ca;
      if (u < 2 || u > len) return;
      const half = w * (1 - Math.abs((u - 2) / (len - 2) - 0.35) / 0.65);
      if (Math.abs(v) > half) return;
      const hl = v < 0 ? C[3] : C[2];
      p.blendPx(sx, sy, Math.abs(v) > half - 0.8 ? C[1] : (k > 0.25 && k < 0.35 && Math.abs(u - len * 0.6) < 1 ? WHITE : hl), 1 - brk);
    });
    // 부서진 가루
    if (brk > 0) for (let j = 0; j < 4; j++) { const d = L * (0.4 + j * 0.18), x = ca * d + R.range(-2, 2) * brk * 3, y = sa * d + 8 * brk * brk; p.blend(x, y, C[3], 1 - brk); }
  }
  // 눈 반짝이
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), st = R.range(0.1, 0.4), u = clamp((k - st) / 0.5); if (u <= 0 || u >= 1) continue;
    const d = 6 + 18 * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 4 * u;
    p.blend(x, y, WHITE, 1 - u); p.blend(x + 1, y, C[3], 0.6 * (1 - u)); p.blend(x - 1, y, C[3], 0.6 * (1 - u)); p.blend(x, y - 1, C[3], 0.6 * (1 - u)); p.blend(x, y + 1, C[3], 0.6 * (1 - u));
  }
}
