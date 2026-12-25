// 홍란 '둔갑': 적 탄이 엽전으로 둔갑하는 순간의 작은 연기. 금빛·붉은 김이 몽글 부풀었다 사라지고 가운데가 반짝. 0.35초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran poof", desc: "A small transformation puff: gold and red smoke balls swell and fade, a tiny glint in the middle.",
  tags: ["dsrl", "dokkaebi", "smoke", "one-shot"],
  size: [44, 44], density: 2, origin: [22, 22], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a1a3a", "#e0483e", "#ffc44a", "#fff0a8"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  for (let i = 0; i < 6; i++) {
    const a = i * TAU / 6 + R.range(-0.3, 0.3), q = ease.outCubic(clamp(k / 0.8)), d = 1.5 + R.range(3, 5) * q;
    const cx = Math.cos(a) * d, cy = Math.sin(a) * d - 2 * q, r = (1.6 + R.range(0, 1.2)) * (0.7 + 0.9 * q);
    const fade = 1 - ease.inQuad(clamp((k - 0.25) / 0.7));
    p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
      const dd = Math.hypot(x + 0.5 - cx, y + 0.5 - cy) / r;
      if (dd > 1) return;
      p.blendPx(sx, sy, dd < 0.5 ? (k < 0.3 ? C[3] : C[2]) : i % 2 ? C[1] : C[0], 0.85 * fade);
    });
  }
  if (k < 0.4) {
    const L = 4 * (1 - k / 0.4);
    for (let s = -L; s <= L; s += 0.5) { p.blend(s, 0, WHITE, 1 - Math.abs(s) / (L + 0.5)); p.blend(0, s, WHITE, 1 - Math.abs(s) / (L + 0.5)); }
  }
}
