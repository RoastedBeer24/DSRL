// 와카모: 침봉 바늘이 꽃으로 피어나는 순간 (0.5초). 원점이 꽃 가운데.
// 다섯 잎 매화가 확 피며 금빛 꽃술이 반짝이고, 잎이 흩어지며 희미한 고리가 퍼진다.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL wakamo bloom", desc: "A five-petal plum blossom bursts open with gold stamens, then its petals scatter and a faint ring spreads.",
  tags: ["dsrl", "flower", "burst", "one-shot"], size: [96, 96], density: 2, origin: [48, 48], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a2a5a", "#e07aa8", "#ffc8dc", "#e8c060", "#fff0b0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const g = ease.outBack ? ease.outBack(clamp(k / 0.4)) : ease.outCubic(clamp(k / 0.4)), sh = clamp((k - 0.45) / 0.55), a = 1 - ease.inQuad(sh);
  if (k < 0.2) p.glow(0, 0, 8, C[2], 0.8 * (1 - k / 0.2));
  for (let i = 0; i < 5; i++) {
    const th = i / 5 * TAU - Math.PI / 2, R = 7 * g, off = sh * 12;
    const cx = Math.cos(th) * (R + off), cy = Math.sin(th) * (R + off);
    const pr = 3.6 * Math.min(1, g) * (1 - 0.5 * sh);
    for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) {
      const d = Math.hypot(x, y);
      if (d > pr) continue;
      p.blend(Math.round(cx + x), Math.round(cy + y), d < pr * 0.45 ? C[2] : C[1], a);
    }
  }
  // 꽃술
  if (sh < 1) for (let i = 0; i < 6; i++) {
    const th = i / 6 * TAU + 0.3, r = 3 * Math.min(1, g);
    p.blend(Math.round(Math.cos(th) * r), Math.round(Math.sin(th) * r), i % 2 ? C[4] : C[3], a);
  }
  p.blend(0, 0, WHITE, a);
  if (sh > 0) for (let i = 0; i < 10; i++) {
    const th = rand(i, 1) * TAU, r = 10 + sh * (10 + rand(i, 2) * 8);
    p.blend(Math.cos(th) * r, Math.sin(th) * r + sh * 4, rand(i, 3) < 0.3 ? WHITE : C[2], a * 0.9);
  }
  p.ring(0, 0, 4 + 18 * ease.outCubic(k), 1, C[2], 0.5 * (1 - k));
}
