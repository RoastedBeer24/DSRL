// 흑철 고리를 잇는 쇳물 사슬: 반지름 29 의 얇은 고리. 마디마다 붉은 전류가 튀고 빛이 한 바퀴 돈다. 반복. 게임이 먹은 단계만큼 밝힌다.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari chain", desc: "A thin molten chain ring with crackling red arcs between nodes and a light running around it.",
  tags: ["dsrl", "dokkaebi", "ring", "loop"],
  size: [152, 152], density: 2, origin: [76, 76], duration: 0.8, loop: true, fps: 12, bg: "dark",
  options: { palette: ["#6a0c18", "#ff4636", "#ff9a5a", "#fff0d0"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, T = Math.PI * 2;
  p.each(-37, -37, 37, 37, (x, y, sx, sy) => {
    const r = Math.hypot(x, y); if (r < 21 || r > 37) return;
    const u = (Math.atan2(y, x) / T + 1) % 1, node = Math.abs(((u * 10) % 1) - 0.5) * 2;       // 1 = 마디
    const wob = 1.5 * (1 - node) * Math.sin(u * T * 20 + Math.sin(k * T) * 2.2) , run = clamp(1 - Math.abs((((u - k) % 1) + 1.5) % 1 - 0.5) * 5);
    const d = Math.abs(r - 29 - wob), w = 0.75 + 0.9 * node ** 4 + 0.9 * run;
    if (d < w) p.blendPx(sx, sy, d < w * 0.45 ? C[3] : C[2], 0.75 + 0.25 * run);
    else if (d < w + 1.3) p.blendPx(sx, sy, C[1], 0.7);
    else if (d < w + 5) p.blendPx(sx, sy, C[0], (1 - (d - w) / 5) * 0.45);
    const d2 = Math.abs(r - 29 + wob * 1.4);
    if (d2 < 0.45 && node < 0.85) p.blendPx(sx, sy, C[1], 0.7);
  });
}
