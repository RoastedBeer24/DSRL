// 스카디: 하늘로 쏘아 올림 (0.5초. 원점이 활, 위로 쏜다). 시위가 튕기며 하얗게 번쩍이고,
// 얼음 화살 다섯이 부채꼴로 하늘로 솟구치며 빛줄기를 남기고 사라진다.
// 색: palette(얼음, 어두운 → 밝은)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi skyward volley", desc: "Arrows loosed at the sky: a white bowstring flash, five ice arrows shoot upward in a narrow fan leaving light streaks, vanishing high above.",
  tags: ["dsrl", "ice", "projectile", "one-shot"],
  size: [96, 192], density: 2, origin: [48, 168], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  if (t < 0.08) {
    const k = t / 0.08;
    p.each(-8, -8, 8, 8, (x, y, sx, sy) => { if (Math.hypot(x, y) < 7 * (1 - k)) p.blendPx(sx, sy, WHITE, 0.9); });
  }
  for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + (i - 2) * 0.12, c = Math.cos(a), s = Math.sin(a);
    const st = Math.abs(i - 2) * 0.03, k = clamp((t - st) / 0.42);
    if (k <= 0 || k >= 1) continue;
    const head = 6 + 86 * ease.inQuad(k) + 20 * k, tail = Math.max(0, head - 22);
    const a2 = 1 - ease.inQuad(clamp((k - 0.6) / 0.4));
    for (let l = tail; l <= head; l++) {
      const u = (l - tail) / Math.max(1, head - tail);
      p.blend(c * l, s * l, u > 0.85 ? WHITE : u > 0.5 ? C[3] : C[2], a2 * (0.2 + 0.8 * u));
    }
    p.light(c * head, s * head, C[2], 0.4 * a2);
  }
}
