// 아우렐리아: 금화 더미가 와르르 무너짐 (0.75초, 원점이 더미 가운데). 하얀 섬광과 함께 금화들이 사방으로 튀어 올랐다가
// 무게에 끌려 떨어지며 빙글빙글 돌고(옆으로 서면 가는 막대), 루비·에메랄드 조각이 반짝이며 섞여 날고,
// 금가루 먼지가 반투명하게 피어올랐다 가라앉는다. 색: palette(금, 어두운 → 밝은), gem(루비·에메랄드, 각 어두운·밝은), dust
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurelia hoard collapse", desc: "A heap of gold coins collapses: a white flash, coins burst out and tumble down under gravity flipping edge-on, ruby and emerald chips glitter among them, and a translucent gold dust cloud puffs up and settles.",
  tags: ["dsrl", "gold", "impact", "one-shot"],
  size: [168, 144], density: 2, origin: [84, 80], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#4a2a04", "#8a5a0c", "#d09a1c", "#ffd24a", "#fff4c0"],
    gem: ["#7a0a1e", "#ff4a6a", "#0a6a3a", "#4aff9a"], dust: ["#8a6420", "#e8c070"], seed: 11,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gem, 4), U = fit(o.dust, 2), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D, end = 1 - ease.inQuad(clamp((t - 0.45) / 0.29));
  // 금가루 먼지 (반투명, 위가 밝다)
  for (let i = 0; i < 10; i++) {
    const R = rng(o.seed, 50 + i);
    const a = R.range(Math.PI * 1.05, Math.PI * 1.95), sp = R.range(10, 24);
    const q = ease.outCubic(clamp(t / 0.6));
    const x = Math.cos(a) * sp * q * 1.3, y = Math.sin(a) * sp * q * 0.6 + 6 - 4 * q;
    const r = R.range(5, 8) * (0.6 + 0.6 * q);
    p.disc(x, y, r, (d, ang) => (Math.sin(ang) < -0.2 ? U[1] : U[0]), (d) => (1 - d) * 0.32 * end);
  }
  // 섬광
  if (t < 0.12) {
    const fr = 14 * (1 - t / 0.12) + 4;
    p.each(-fr, -fr, fr, fr, (x, y, sx, sy) => {
      const d = Math.hypot(x, y * 1.3) / fr;
      if (d < 1) p.blendPx(sx, sy, d < 0.5 ? WHITE : C[4], (1 - d) * 0.95);
    });
  }
  p.light(0, 0, C[3], 0.7 * (1 - k));
  // 금화: 위로·옆으로 튀었다가 떨어진다. 돌면서 폭이 바뀐다
  for (let i = 0; i < 22; i++) {
    const R = rng(o.seed, i);
    const a = R.range(Math.PI * 1.08, Math.PI * 1.92) + (i % 5 === 0 ? R.range(-0.9, 0.9) : 0);
    const sp = R.range(80, 150), st = R.range(0, 0.06), spin = R.range(10, 22), ph0 = R.range(0, 6.28);
    if (t < st) continue;
    const tt = t - st;
    const x = Math.cos(a) * sp * tt * 0.9, y = Math.sin(a) * sp * tt + 240 * tt * tt;
    const al = 1 - ease.inQuad(clamp((tt - 0.38) / 0.3));
    if (al <= 0.02) continue;
    const w = Math.abs(Math.cos(ph0 + tt * spin));
    const rr = 2.4;
    for (let yy = -2; yy <= 2; yy++) for (let xx = -2; xx <= 2; xx++) {
      const u = xx / Math.max(0.35, w * rr), v = yy / rr;
      if (u * u + v * v > 1.1) continue;
      const rim = u * u + v * v > 0.55;
      p.blend(x + xx, y + yy, rim ? C[1] : (xx + yy < 0 ? C[4] : C[3]), al);
    }
    if (w > 0.85 && (i & 1)) p.light(x, y, C[4], 0.35 * al);
  }
  // 보석 조각
  for (let i = 0; i < 9; i++) {
    const R = rng(o.seed, 100 + i);
    const a = R.range(0, Math.PI * 2), sp = R.range(30, 60), st = R.range(0.02, 0.1);
    if (t < st) continue;
    const tt = t - st, q = ease.outCubic(clamp(tt / 0.55));
    const x = Math.cos(a) * sp * q * 0.9, y = Math.sin(a) * sp * q * 0.7 - 6 * q + 30 * tt * tt;
    const g = (i & 1) ? 0 : 2, al = 1 - ease.inQuad(q);
    const tw = Math.sin(tt * 45 + i) > 0.3;
    p.blend(x, y, tw ? WHITE : G[g + 1], al); p.blend(x + 1, y, G[g + 1], al);
    p.blend(x, y + 1, G[g], al); p.blend(x + 1, y + 1, G[g], al);
    p.blend(x - 1, y, G[g], al * 0.8); p.blend(x + 2, y, G[g], al * 0.8); p.blend(x, y - 1, G[g + 1], al * 0.8); p.blend(x + 1, y + 2, G[g], al * 0.8);
    p.light(x, y, G[g + 1], 0.3 * al);
  }
}
