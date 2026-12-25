// 아스트레아 책갈피(반복, 오른쪽으로 날아감): 남보라 비단 책갈피 끈. 머리에 금빛 초승달 장식이 달려 있고,
// 끈 꼬리는 둘로 갈라져 물결치며 뒤로 흐른다. 끈에는 금실 별 자수. 0.4초.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea bookmark", desc: "A flying indigo silk bookmark ribbon heading right, a gold crescent charm at its head, the forked tail rippling behind, gold star stitches along the ribbon.",
  tags: ["dsrl", "library", "projectile", "loop"],
  size: [88, 36], density: 2, origin: [64, 18], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1c1840", "#3a3090", "#8a6ae0", "#c8b8ff", "#ffd060", "#fff0b0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = (t / meta.duration) * Math.PI * 2;
  // 끈: 머리(x=0)에서 뒤로 28, 폭 4 → 꼬리에서 갈라진다
  for (let x = 0; x > -30; x--) {
    const v = -x / 30;
    const y0 = Math.sin(ph - v * 6) * 3 * v;
    const half = v < 0.75 ? 2 : 2 + (v - 0.75) * 6;
    for (let dy = -half; dy <= half; dy += 0.5) {
      if (v >= 0.75 && Math.abs(dy) < (v - 0.75) * 5) continue;   // 갈라진 꼬리
      const edge = Math.abs(Math.abs(dy) - half) < 0.6;
      const c = edge ? C[2] : dy < 0 ? C[2] : C[1];
      p.blend(x, y0 + dy, mix(c, C[0], v * 0.3), 0.95 * (1 - v * 0.35));
    }
    // 가운데 금실
    if (x % 6 === -3 && v < 0.75) { p.blend(x, y0, C[4], 1); p.blend(x - 1, y0, C[5], 0.6); }
  }
  // 초승달 장식
  p.each(0, -6, 10, 6, (x, y, sx, sy) => {
    const a = Math.hypot(x - 5, y), b = Math.hypot(x - 7, y - 1.5);
    if (a < 5 && b > 4) p.blendPx(sx, sy, a > 4.2 ? C[5] : C[4], 1);
  });
  p.blend(0, 0, C[3], 1); p.blend(1, 0, WHITE, 0.8);
  // 반짝임
  const gx = (t / meta.duration) * 30;
  p.blend(-gx, Math.sin(ph - gx / 5) * 3 * gx / 30, WHITE, 0.7);
}
