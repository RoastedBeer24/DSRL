// 시페르비아: 손바닥이 짓누른 칸 바닥의 충격 (0.55초). 원점은 바닥 가운데. 바닥에 깔린다.
// 바닥을 따라 은빛 충격선이 양쪽으로 갈라져 나가고, 남색 금이 번개처럼 갈라지며, 은가루가 튀었다가 가라앉는다.
import { fit, ease, WHITE, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia palm slam", desc: "Silver shockwave splits along the ground both ways, navy cracks branch out, silver dust jumps and settles.",
  tags: ["dsrl", "impact", "ground", "one-shot"],
  size: [192, 80], density: 2, origin: [96, 68], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a2460", "#2a3a8a", "#6ab8ff", "#cfe0ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const fade = 1 - ease.inQuad(clamp((k - 0.45) / 0.55));
  // 충격선: 바닥을 따라 양쪽으로
  const w = 46 * ease.outCubic(clamp(k / 0.35));
  for (let x = -w; x <= w; x++) {
    const edge = Math.abs(x) > w - 5;
    p.blend(x, 0, edge ? WHITE : C[3], (edge ? 1 : 0.7) * fade);
    p.blend(x, 1, C[2], 0.5 * fade);
    if (edge) p.light(x, -1, C[2], 0.5 * fade);
  }
  // 가운데 섬광
  if (k < 0.3) { const a = 1 - k / 0.3; p.glow(0, -2, 10 * a + 3, C[3], 0.8 * a); p.ellipse(0, 0, 14 * a + 4, 3 * a + 1, WHITE, a); }
  // 남색 금: 바닥에서 위로 갈라지는 갈래
  const cr = clamp(k / 0.25);
  for (let i = 0; i < 7; i++) {
    let x = (i - 3) * 13 + (rand(i, 3) - 0.5) * 6, y = 0;
    const n = Math.floor((5 + rand(i, 5) * 7) * cr);
    for (let s = 0; s < n; s++) {
      x += (rand(i, s, 9) - 0.5) * 3; y -= 1.4;
      p.blend(x, y, s === n - 1 && cr < 1 ? C[3] : C[1], 0.9 * fade);
    }
  }
  // 튀는 은가루
  for (let i = 0; i < 22; i++) {
    const x0 = (rand(i, 1) - 0.5) * 84, vy = 40 + rand(i, 2) * 60, vx = (rand(i, 4) - 0.5) * 30;
    const tt = k * meta.duration, y = -vy * tt + 160 * tt * tt;
    if (y > 0.5) continue;
    p.blend(x0 + vx * tt, y, rand(i, 7) < 0.3 ? WHITE : C[3], 0.9 * fade);
  }
}
