// 스카디: 늑대 발자국 (1.2초. 원점이 발자국 가운데, 오른쪽이 늑대가 간 쪽). 눈이 눌려 남색 그늘이 생기고(0.15초),
// 발자국 안쪽이 얼음빛으로 차올라 빛나다가, 서리가 살짝 피고 흐려진다.
// 색: palette(얼음, 어두운 → 밝은), navy(그늘)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi paw print", desc: "A wolf paw print pressed into snow: a navy hollow appears, fills with glowing ice light, frosts over and fades.",
  tags: ["dsrl", "ice", "decal", "one-shot"],
  size: [40, 40], density: 2, origin: [20, 20], duration: 1.2, loop: false, fps: 20, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 2), D = meta.duration;
  if (t >= D - 0.02) return;
  const press = ease.outCubic(clamp(t / 0.15));
  const glow = clamp((t - 0.15) / 0.5);
  const fade = 1 - ease.inQuad(clamp((t - 0.75) / 0.43));
  // 발바닥(큰 볼록) + 발가락 넷 (앞쪽 = 오른쪽)
  const blobs = [[-2, 0, 3.4, 3.0], [2.8, -3.7, 1.5, 1.3], [4.4, -1.3, 1.5, 1.3], [4.4, 1.3, 1.5, 1.3], [2.8, 3.7, 1.5, 1.3]];
  p.each(-7, -6, 7, 6, (x, y, sx, sy) => {
    for (const [cx, cy, rx, ry] of blobs) {
      const e = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
      if (e > 1) continue;
      const c = glow > 0 ? (e < 0.45 * glow ? (glow > 0.6 ? WHITE : C[3]) : C[2]) : N[1];
      p.blendPx(sx, sy, e > 0.7 && glow < 0.5 ? N[0] : c, press * fade * (glow > 0 ? 0.95 : 0.7));
      return;
    }
  });
  if (glow > 0) p.light(1, 0, C[2], 0.5 * glow * fade);
}
