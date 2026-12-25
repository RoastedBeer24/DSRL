// 룬 검기사: 새긴 룬이 터질 때. 대각선 넷으로 가는 빛 칼날이 뻗어(룬 탄이 나가는 네 방향) 끝이 뾰족하게 사라지고,
// 하얀 섬광과 마름모 고리가 퍼지며, 룬 조각 같은 짧은 획 몇 개가 흩어진다. 0.42초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL fantasy rune cross", desc: "A carved rune bursting: four thin light blades shoot out along the diagonals and taper away, a white flash, a diamond ring spreading, short rune fragments scattering.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1430", "#1f3f9a", "#5a8aff", "#b8ccff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.95);
    p.disc(0, 0, 6 + 2 * f, C[3], 0.4 * f);
  }
  // 빛 칼날: 길이는 빠르게 뻗고, 뒤에서부터 사라진다(앞끝은 날카롭게)
  const L = 4 + 20 * ease.outExpo(Math.min(1, t / 0.16)), tail = 3 + 20 * ease.inQuad(Math.min(1, k / 0.85));
  for (let i = 0; i < 4; i++) {
    const a = Math.PI / 4 + i * Math.PI / 2, ca = Math.cos(a), sa = Math.sin(a);
    for (let d = tail; d <= L; d += 0.5) {
      const q = (d - tail) / Math.max(1, L - tail);           // 0 뒤 → 1 앞끝
      const w = Math.max(0, 1.6 * (1 - q * q));
      const c = q > 0.75 ? WHITE : q > 0.35 ? C[3] : C[2];
      p.blend(ca * d, sa * d, c, 1 - k * 0.5);
      if (w > 0.8) { p.blend(ca * d - sa, sa * d + ca, C[2], 0.5 * (1 - k)); p.blend(ca * d + sa, sa * d - ca, C[2], 0.5 * (1 - k)); }
    }
  }
  // 마름모 고리: |x| + |y| = r
  const u = Math.min(1, t / 0.3), rr = 3 + 15 * ease.outExpo(u);
  if (u < 1) p.each(-rr - 2, -rr - 2, rr + 2, rr + 2, (x, y, sx, sy) => {
    const e = Math.abs(Math.abs(x) + Math.abs(y) - rr);
    if (e < 1.1) p.blendPx(sx, sy, u < 0.25 ? WHITE : C[3], 0.8 * (1 - u) * (1 - e / 1.1));
  });
  // 룬 조각: 짧은 획이 돌며 흩어진다
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, 6.28), v = R.range(10, 18), sp = R.range(-9, 9), life = R.range(0.6, 0.95);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 4 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d, r = a + sp * t;
    for (let j = -1; j <= 1; j++) p.blend(x + Math.cos(r) * j * 1.2, y + Math.sin(r) * j * 1.2, j ? C[2] : C[3], 1 - s);
  }
}
