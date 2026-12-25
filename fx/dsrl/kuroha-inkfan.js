// 쿠로하가 먹물 부채를 휘두를 때 부채 앞에서 뿜어지는 먹. 오른쪽(쏘는 방향)으로 부채꼴 먹 물보라가 확 퍼지고,
// 부채가 지나간 자리에 붓으로 그은 듯한 먹 호가 휙 그어졌다가 마르며 옅어진다. 붓 자국 끝에는 붉은 먹이 맺힌다.
// 물보라 줄기는 머리가 보랏빛으로 빛나 어두운 하늘에서도 읽힌다. 0.35초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TA = (p, cx, cy, r, w, a0, a1, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy); if (d > r) return;
  let g = Math.atan2(dy, dx) - a0; g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2; if (g > a1 - a0) return;
  const u = g / (a1 - a0 || 1), ww = typeof w === "function" ? w(u) : w; if (ww <= 0 || d < r - ww) return;
  p.blendPx(sx, sy, c, typeof a === "function" ? a(u) : a);
});

export const meta = {
  name: "DSRL kuroha ink fan", desc: "An ink fan swing facing right: a cone of ink spray bursts forward with violet-lit heads, and a brushed arc of ink sweeps across, tipped with crimson, drying away.",
  tags: ["dsrl", "liquid", "muzzle", "one-shot"],
  size: [120, 112], density: 2, origin: [20, 56], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#07040b", "#1c1028", "#5a3a8a", "#c8a8ff", "#ff4a6a"], seed: 9 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const fade = 1 - ease.inQuad(k);
  // 붓 자국: 위에서 아래로 그어지는 먹 호 (가운데가 굵다)
  const sweep = ease.outCubic(clamp(k / 0.35)), a0 = -0.75, a1 = a0 + 1.5 * sweep;
  const w = (u) => 3.2 * Math.sin(Math.PI * clamp(u * 1.1)) + 0.3;
  TA(p, 4, 0, 17, (u) => w(u) + 1, a0, a1, C[2], 0.75 * fade);
  TA(p, 4, 0, 16.5, w, a0, a1, C[0], 0.95 * fade);
  TA(p, 4, 0, 17, 0.9, a0, a1, C[3], (u) => 0.7 * fade * u);
  if (sweep > 0.1 && sweep < 1) { const ae = a1; p.disc(4 + Math.cos(ae) * 15.5, Math.sin(ae) * 15.5, 1.6, C[4], 0.9); }
  // 물보라 줄기
  for (let i = 0; i < 18; i++) {
    const a = R.range(-0.55, 0.55), sp = R.range(24, 40), life = R.range(0.5, 1), st = R.range(0, 0.15);
    const s = clamp((k - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 10 + sp * ease.outCubic(s), len = 6 * (1 - s) + 1;
    for (let j = 0; j <= len; j += 0.5) {
      const dd = d - j;
      p.blend(Math.cos(a) * dd, Math.sin(a) * dd + 3 * s * s, j < 1.5 ? C[2] : C[1], (1 - s) * (1 - j / (len + 1)));
    }
    p.disc(Math.cos(a) * d, Math.sin(a) * d + 3 * s * s, 1.6 * (1 - s * 0.5), C[2], 0.6 * (1 - s));
    p.disc(Math.cos(a) * d, Math.sin(a) * d + 3 * s * s, 1.1 * (1 - s * 0.5), C[0], 1 - s * 0.5);
    p.blend(Math.cos(a) * d, Math.sin(a) * d - 0.5 + 3 * s * s, i % 4 === 0 ? C[4] : C[3], 0.9 * (1 - s));
  }
  if (t < 0.04) p.disc(12, 0, 2.2, WHITE, 0.9);
}
