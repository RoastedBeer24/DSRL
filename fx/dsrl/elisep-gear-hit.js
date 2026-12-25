// 엘리제(플레이어) 톱니 명중: 금빛 불티가 톱니 끝에서 튕기듯 갈려 나간다. 첫 프레임 흰 점, 작은 금 고리가 각지게 퍼지고
// (톱니 여덟 칸 모양), 짧은 불티 일곱이 휘며 흩어진다. 반지름 10 안팎. 0.3초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL elisep gear hit", desc: "A gold grinding spark: white pip, a small cog-toothed ring snapping out, seven curving sparks.",
  tags: ["dsrl", "impact", "gear", "one-shot"],
  size: [52, 52], density: 2, origin: [26, 26], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  if (t < 0.05) { p.disc(0, 0, 3, WHITE, 1); p.disc(0, 0, 4.4, C[3], 0.55); }
  else if (t < 0.1) p.disc(0, 0, 2, C[3], 0.85);
  const u = clamp(t / 0.2);
  if (u < 1) {
    const rr = 2 + 7 * ease.outExpo(u), al = 1.1 - u;
    p.each(-rr - 3, -rr - 3, rr + 3, rr + 3, (x, y, sx, sy) => {
      const a = Math.atan2(y, x);
      let v = (a / (Math.PI * 2)) * 8 + u * 2; v -= Math.floor(v);
      const r = rr + (v < 0.45 ? 1.5 : 0), e = Math.abs(Math.hypot(x, y) - r);
      if (e < 0.9) p.blendPx(sx, sy, u < 0.3 ? WHITE : C[3], Math.min(1, al) * (1 - e / 0.9));
    });
  }
  for (let i = 0; i < 7; i++) {
    const a0 = (i / 7) * Math.PI * 2 + R.range(-0.3, 0.3), v = R.range(7, 12), life = R.range(0.55, 0.95), cv = R.range(0.5, 1.1);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 2 + v * ease.outQuart(s), a = a0 + cv * s;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, s < 0.35 ? WHITE : C[3], 1 - s);
    p.blend(Math.cos(a - 0.12) * (d - 1.2), Math.sin(a - 0.12) * (d - 1.2), C[2], 0.6 * (1 - s));
  }
}
