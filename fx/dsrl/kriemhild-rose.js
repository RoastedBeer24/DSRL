// 장미 봉오리: 가시 줄기 고리에서 봉오리가 부풀어 활짝 핀다. 1.2초 (다 핀 뒤 터지는 것은 kriemhild-bloom 을 작게). 반지름 약 13.
import { fit, ease, clamp, TAU, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild rose", desc: "A rosebud swells on a ring of thorns and opens petal by petal, glowing hotter until it is about to burst.",
  tags: ["dsrl", "dragon", "telegraph", "one-shot"], size: [88, 88], density: 2, origin: [44, 44], duration: 1.2, loop: false, fps: 14, bg: "dark",
  options: { palette: ["#1a0812", "#6a1430", "#c82a48", "#ff6a7c", "#ffe4e6"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = clamp(t / 1.15), g = ease.outCubic(clamp(k / 0.15)), R = 5 + 9 * ease.inOutCubic(k), hot = clamp((k - 0.72) / 0.28);
  if (t > 1.18) return;
  p.each(-21, -21, 21, 21, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x), q = ((a / TAU) * 7 + k * 0.6) % 1, qq = ((q + 1) % 1) - 0.5, RR = 16 * g;
    const h = r - RR;
    if (Math.abs(h) < 1 + 0.3 * Math.sin(a * 9)) p.blendPx(sx, sy, Math.abs(h) > 0.6 ? C[0] : C[1], 1);
    else if (h > 0 && h < 4.4 && Math.abs(qq) * 14 < 1.8 * (1 - h / 4.4)) p.blendPx(sx, sy, h > 2 ? C[4] : C[3], 1);
    const ed = R * (0.9 + 0.1 * Math.cos(a * 5 + 0.6));
    if (r < ed) {
      const sp = (((a / TAU) * 2 + r / 4 - k * 1.2) % 1 + 1) % 1, l = 1 - (r / R) * 0.5 - y * 0.02 + hot * 0.35;
      p.blendPx(sx, sy, r > ed - 0.7 ? C[0] : sp < 0.22 ? C[1] : l > 1 ? C[4] : l > 0.66 ? C[3] : C[2], 1);
    } else if (r < ed + 5) p.blendPx(sx, sy, C[3], (1 - (r - ed) / 5) ** 2 * (0.15 + 0.6 * hot));
  });
}
