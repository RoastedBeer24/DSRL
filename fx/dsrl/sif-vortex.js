// 시페르비아: 왕좌의 끌어당김 (1.2초 반복). 원점이 왕좌 자리. 바닥에 깔린다.
// 금빛 소용돌이 팔 넷이 가운데로 감겨 들고, 금가루가 바깥에서 빨려 들어온다. 가운데는 남색으로 깊다.
import { fit, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia throne vortex", desc: "Four golden spiral arms wind into the throne while gold motes are sucked in from outside; the core is deep navy.",
  tags: ["dsrl", "vortex", "gold", "loop", "ground"], size: [256, 256], density: 2, origin: [128, 128], duration: 1.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0c1534", "#2a3a8a", "#8a5a10", "#e8c060", "#fff0b0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = t / meta.duration;
  // 깊은 가운데
  p.each(-14, -14, 14, 14, (x, y, sx, sy) => { const d = Math.hypot(x, y); if (d < 13) p.blendPx(sx, sy, d < 6 ? C[0] : C[1], 0.55 * (1 - d / 13)); });
  // 소용돌이 팔
  for (let i = 0; i < 4; i++) {
    for (let s = 0; s < 60; s++) {
      const u = s / 60, r = 60 * (1 - u) + 4, th = i / 4 * TAU + u * 4.2 + ph * TAU;
      const x = Math.cos(th) * r, y = Math.sin(th) * r * 0.9;
      const band = (u * 3 - ph * 3) % 1;
      const hot = band < 0.15 || band > 0.95;
      p.blend(x, y, hot ? C[4] : C[3], Math.min(1, (0.55 + 0.6 * u) * (hot ? 1.2 : 0.85)));
      if (u > 0.25) p.blend(x * 1.04, y * 1.04, C[2], 0.5 * u);
    }
  }
  // 빨려 드는 금가루
  for (let i = 0; i < 26; i++) {
    const q = (ph + rand(i, 1)) % 1, r = 62 * (1 - q * q) + 3, th = rand(i, 2) * TAU + q * 2.5;
    p.blend(Math.cos(th) * r, Math.sin(th) * r * 0.9, q > 0.8 ? WHITE : C[3], Math.sin(q * Math.PI));
  }
  p.glow(0, 0, 9, C[3], 0.6);
}
