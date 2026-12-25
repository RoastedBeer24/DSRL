// 바리의 초승달 작두: 금빛 초승달 날이 오른쪽(+x)으로 한 번 크게 긋고 지나간 뒤, 날의 자취가 얇아지며 달빛 부스러기로 흩어진다. 0.35초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bari cut", desc: "A golden crescent-moon blade slashes to the right; the arc thins from its tail and breaks into moonlit slivers.",
  tags: ["dsrl", "dokkaebi", "slash", "moon", "one-shot"],
  size: [136, 152], density: 2, origin: [52, 76], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a2a08", "#c87a18", "#ffc84a", "#fff0b0", "#ffffff"], seed: 4 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.96) return;
  const sw = ease.outCubic(clamp(k / 0.35)), out = clamp((k - 0.35) / 0.62), r1 = 32, cx = -2 + 6 * k;
  p.each(-26, -37, 42, 37, (x, y, sx, sy) => {
    const X = x - cx, d = Math.hypot(X, y), a = Math.atan2(y, X), u = (a + 1.35) / 2.7;
    if (u < 0 || u > sw || d > r1) return;
    const d2 = Math.hypot(X + 13 - 9 * out, y), in0 = r1 * (0.985 + 0.0 * out);
    if (d2 < in0 - 0.0) return;                     // 초승달: 두 원의 차
    const e = (d2 - in0) / 12.5, tail = clamp((u - out * 0.9) * 4);
    if (tail <= 0) return;
    p.blendPx(sx, sy, d > r1 - 1.3 ? WHITE : e > 0.5 ? C[4] : e > 0.22 ? C[3] : C[2], tail * (1 - out * 0.6));
  });
  for (let i = 0; i < 20; i++) {
    const a = R.range(-1.2, 1.2), s = clamp((k - 0.12 - (a + 1.2) * 0.1) / 0.55);
    if (s <= 0 || s >= 1) continue;
    const d = r1 + R.range(-6, 2) + 12 * ease.outCubic(s), x = cx + Math.cos(a) * d, y = Math.sin(a) * d, z = 2.4 * (1 - s);
    p.poly([[x - z * 0.4, y - z], [x + z, y], [x - z * 0.4, y + z]], i % 2 ? C[3] : C[2]);
  }
}
