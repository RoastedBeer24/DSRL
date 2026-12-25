// 아스트레아 별자리 별이 박힘(한 번): 별이 적 위에 박히는 순간. 길게 뻗는 네 갈래 금빛 빛살이 번쩍였다 줄어들고,
// 흰 고리가 퍼지며, 작은 반짝이 여섯이 둘레에서 깜빡인다. 0.45초.
import { fit, ease, WHITE, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea constellation pin", desc: "A star pinning into place: four long gold rays flash and shrink, a white ring spreads, and six tiny twinkles blink around it.",
  tags: ["dsrl", "library", "star", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a3090", "#8a6ae0", "#c8b8ff", "#ffd060", "#fff0b0"], seed: 9 },
};

function bring(p, r, col, a) {
  const n = Math.ceil(r * 7);
  for (let i = 0; i < n; i++) { const g = (i / n) * Math.PI * 2; p.blend(Math.cos(g) * r, Math.sin(g) * r, col, a); }
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.97) return;
  const f = 1 - k;
  // 빛살: 처음에 길게 번쩍였다가 줄어든다
  const L = 18 * (1 - ease.inQuad(k)) + 3;
  for (let i = 1; i <= L; i++) {
    const a = (1 - i / (L + 1)) * (0.4 + 0.6 * f);
    const c = i < 3 ? WHITE : i < 7 ? C[4] : C[3];
    p.blend(0, -i, c, a); p.blend(0, i, c, a);
    if (i < L * 0.7) { p.blend(-i, 0, c, a); p.blend(i, 0, c, a); }
  }
  const D = 5 * (1 - k) + 1;
  for (let i = 1; i <= D; i++) for (const [dx, dy] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) p.blend(dx * i, dy * i, C[2], 0.6 * f);
  p.each(-2, -2, 2, 2, (x, y, sx, sy) => { if (Math.hypot(x + 0.5, y + 0.5) < 2.2) p.blendPx(sx, sy, WHITE, f); });
  // 고리
  const rr = 3 + 14 * ease.outCubic(clamp(k / 0.7));
  bring(p, rr, k < 0.3 ? WHITE : C[2], 0.8 * (1 - clamp(k / 0.7)));
  // 반짝이
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3 + 0.5, d = R.range(8, 15), on = Math.sin(k * 20 + i * 2) > 0 ? 1 : 0.3;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, C[4], f * on);
    p.blend(x + 1, y, C[3], f * on * 0.5); p.blend(x - 1, y, C[3], f * on * 0.5);
    p.blend(x, y + 1, C[3], f * on * 0.5); p.blend(x, y - 1, C[3], f * on * 0.5);
  }
}
