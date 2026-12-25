// 종지기 소녀 머리 위의 작은 금종. 원점은 매달린 고리라 게임이 그 둘레로 흔든다.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL bell-gold", desc: "A small golden bell hanging from its loop: lit left, shaded right, engraved band, clapper below.",
  tags: ["dsrl", "boss"], size: [48, 56], origin: [24, 10], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#5a3208", "#b0701c", "#f0b840", "#ffe490", "#fffbe8"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  p.each(-12, -5, 12, 23, (x, y, sx, sy) => {
    const lp = Math.abs(Math.hypot(x, y + 1.5) - 2.2); if (lp < 0.8 && y < 0.5) { p.blendPx(sx, sy, x < 0 ? C[3] : C[1], clamp(1.6 - lp * 2)); return; }
    if (Math.hypot(x, y - 16) < 2.1) { p.blendPx(sx, sy, x < 0 ? C[3] : C[1], 1); }
    if (y < 0 || y > 15) return;
    const h = y / 15, half = y > 13 ? 9 : 3 + 1.5 * Math.sqrt(h) + 4 * h ** 2.4, e = half - Math.abs(x); if (e < 0) return;
    const u = x / half; let c = u < -0.7 ? C[2] : u < -0.35 ? C[4] : u < 0.15 ? C[3] : u < 0.6 ? C[2] : C[1];
    if (e < 0.9) c = u < 0 ? C[1] : C[0];
    if (Math.abs(y - 10.5) < 0.6 || Math.abs(y - 8) < 0.45) c = u < 0.2 ? C[1] : C[0];
    if (y > 13) c = u < 0 ? C[4] : C[2]; if (y > 14.3) c = C[0];
    p.blendPx(sx, sy, c, clamp(e * 2 + 0.4));
  });
}
