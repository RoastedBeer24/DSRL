// 홍란 도깨비불이 쏘는 불덩이(반복): 오른쪽으로 날아가는 작은 푸른 불덩이. 머리는 흰 심지, 꼬리는 두 갈래로 너울대며 흩어진다.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran fire bolt", desc: "A small blue fire bolt flying right, looping: white-hot round head, a short flickering forked tail.",
  tags: ["dsrl", "dokkaebi", "fire", "projectile", "loop"],
  size: [40, 20], density: 2, origin: [28, 10], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a1a6a", "#2a4ac8", "#3ac8ff", "#a8fff4"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = (t / meta.duration) * Math.PI * 2;
  p.each(-13, -4, 3, 4, (x, y, sx, sy) => {
    if (x > 0) return;
    const v = clamp(-x / 12);
    let best = 9;
    for (let f = 0; f < 2; f++) best = Math.min(best, Math.abs(y + 0.5 - (Math.sin(ph * (f ? -1 : 1) + v * 5) * 1.4 * v + (f ? 0.8 : -0.8) * v)));
    const half = 2.6 * (1 - v) ** 0.8 + 0.3;
    if (best > half) return;
    const heat = (1 - best / half) * (1 - v);
    p.blendPx(sx, sy, heat > 0.55 ? C[3] : heat > 0.25 ? C[2] : C[1], v > 0.7 ? 0.5 : 0.9);
  });
  p.each(-4, -4, 4, 4, (x, y, sx, sy) => {
    const d = Math.hypot(x + 0.5, y + 0.5);
    if (d > 3) return;
    p.blendPx(sx, sy, d < 1.3 ? WHITE : d < 2.2 ? C[3] : C[2], 1);
  });
}
