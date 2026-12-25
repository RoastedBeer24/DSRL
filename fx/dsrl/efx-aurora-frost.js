// 오로라 빙하 성채 시그리 '서리 결계': 수정이 맺히는 자리에 여섯 갈래 서리꽃이 가운데서부터 자라나고
// 가지 끝이 반짝인 뒤, 수정이 굳을 때 하얗게 번쩍이며 사라진다. 0.75초 (맺힘 0.7초에 맞춘다).
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurora frost", desc: "A six-armed frost flower grows from the center where a crystal forms, branch tips twinkle, then it flashes white as the crystal sets.",
  tags: ["dsrl", "aurora", "ice", "one-shot"],
  size: [72, 72], density: 2, origin: [36, 36], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c2a4a", "#2f7fcc", "#7fd0f0", "#d8f4ff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const g = ease.outCubic(clamp(k / 0.75)), out = clamp((k - 0.86) / 0.1), flash = k > 0.82 && k < 0.92;
  const L = 11 * g;
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3 - Math.PI / 2, cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 1; j <= L; j++) {
      const q = j / Math.max(L, 1);
      p.blend(cx * j, cy * j, flash ? WHITE : q > 0.85 ? WHITE : q > 0.4 ? C[3] : C[2], (0.95 - 0.3 * q) * (1 - out));
    }
    // 곁가지 둘 (가지의 반쯤과 3/4 쯤)
    for (const [pos, bl] of [[0.45, 3.5], [0.72, 2.5]]) {
      if (L * pos < 2) continue;
      const bx = cx * L * pos, by = cy * L * pos, n = bl * g;
      for (const s of [-1, 1]) {
        const ba = a + s * Math.PI / 3;
        for (let j = 1; j <= n; j++) p.blend(bx + Math.cos(ba) * j, by + Math.sin(ba) * j, flash ? WHITE : C[3], 0.85 * (1 - out));
      }
    }
    // 가지 끝 반짝
    if (g > 0.3) p.light(cx * L, cy * L, C[3], 0.35 * (1 - out));
  }
  p.disc(0, 0, 1.5 + g, WHITE, 0.9 * (1 - out));
  p.glow(0, 0, 6 + 8 * g, C[2], (flash ? 0.7 : 0.25) * (1 - out));
}
