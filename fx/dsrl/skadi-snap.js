// 스카디: 덫이 닫힘 (0.45초, 위에서 본 모습. 원점이 덫 가운데). 벌어진 두 턱이 가운데로 철컥 닫히며(0.08초) 하얗게 번쩍이고,
// 맞물린 이빨 줄에서 얼음 가시가 위아래로 튀고 눈가루가 퍼졌다가, 닫힌 덫이 흐려지며 사라진다.
// 색: palette(얼음, 어두운 → 밝은), navy(쇠틀)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi trap snap", desc: "The ice trap's jaws slam shut with a white flash, ice spikes burst from the meshed teeth, snow dust spreads and the closed trap fades.",
  tags: ["dsrl", "ice", "impact", "one-shot"],
  size: [96, 80], density: 2, origin: [48, 40], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a", "#4a62b8"], seed: 7,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 3), D = meta.duration;
  if (t >= D - 0.01) return;
  const shut = ease.inQuad(clamp(t / 0.08));
  const fade = 1 - ease.inQuad(clamp((t - 0.18) / 0.26));
  // 두 턱: 높이가 줄며 가운데로 닫힌다
  const h = 7.5 * (1 - shut) + 1.6;
  p.each(-15, -10, 15, 10, (x, y, sx, sy) => {
    const e = (x / 13) ** 2 + (y / h) ** 2;
    if (e > 1.12 || e < (shut > 0.95 ? 0 : 0.62)) return;
    p.blendPx(sx, sy, e > 0.98 ? N[0] : y < 0 ? N[2] : N[1], fade);
  });
  for (let i = 0; i < 9; i++) {
    const x = (i - 4) * 2.4;
    p.blend(x, -0.6, shut > 0.95 ? WHITE : C[3], fade);
    p.blend(x + 1.2, 0.6, C[2], fade);
  }
  // 번쩍임
  if (t > 0.07 && t < 0.15) {
    const k = (t - 0.07) / 0.08;
    p.each(-16, -4, 16, 4, (x, y, sx, sy) => { if ((x / 16) ** 2 + (y / 4) ** 2 < 1) p.blendPx(sx, sy, WHITE, 0.85 * (1 - k)); });
  }
  // 얼음 가시: 맞물린 줄에서 위아래로 튄다
  const R = rng(o.seed);
  for (let i = 0; i < 8; i++) {
    const x = R.range(-11, 11), sd = i % 2 ? 1 : -1, L = R.range(5, 10);
    const g = ease.outQuart(clamp((t - 0.07) / 0.1)) * fade;
    if (g <= 0) continue;
    for (let l = 0; l < L * g; l++) p.blend(x + sd * l * 0.25, sd * (1 + l), l > L * g - 2 ? WHITE : C[2], fade);
  }
  // 눈가루
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(10, 22);
    const q = ease.outCubic(clamp((t - 0.08) / 0.34));
    if (q <= 0) continue;
    p.blend(Math.cos(a) * (8 + sp * q), Math.sin(a) * (3 + sp * q * 0.6), q < 0.4 ? WHITE : C[3], (1 - q) * 0.8);
  }
  p.light(0, 0, C[2], 0.6 * fade);
}
