// 이그나(플레이어) 불꽃 비늘이 맞은 자리(한 번): 흰 섬광이 번쩍이고 비늘이 루비 조각으로 깨져 튀며, 불꽃 고리가 퍼졌다 꺼진다. 0.3초.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna scale pop", desc: "A flame scale hitting: a white flash, the scale cracks into ruby shards that spin out, a thin fire ring spreads and dies, embers drift.",
  tags: ["dsrl", "fire", "dragon", "impact", "one-shot"],
  size: [60, 60], density: 2, origin: [30, 30], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), u = t / meta.duration, R = new Rng(o.seed);
  const f = 1 - clamp(t / 0.08);
  if (f > 0) { p.disc(0, 0, 4 + 3 * f, C[4], 0.6 * f); p.disc(0, 0, 1.5 + 3 * f, WHITE, f); }
  // 불꽃 고리
  const rr = 3 + 10 * ease.outCubic(clamp(u / 0.7)), ra = 1 - clamp((u - 0.25) / 0.5);
  if (ra > 0) { p.ring(0, 0, rr, 1.8, C[3], 0.85 * ra); p.ring(0, 0, rr - 0.6, 1.0, C[5], 0.8 * ra); }
  // 루비 조각: 작은 마름모가 돌며 튄다
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.3, 0.3), sp = R.range(9, 14), s = ease.outQuad(clamp(u / 0.85));
    const x = Math.cos(a) * sp * s, y = Math.sin(a) * sp * s + 4 * u * u, al = 1 - clamp((u - 0.5) / 0.5);
    if (al <= 0) continue;
    const r = 2.2 * (1 - u * 0.4), sp2 = u * 9 + i;
    const ca = Math.cos(sp2) * r, sa = Math.sin(sp2) * r;
    p.poly([[x + ca, y + sa], [x - sa * 0.6, y + ca * 0.6], [x - ca, y - sa], [x + sa * 0.6, y - ca * 0.6]], i % 2 ? C[2] : C[3], al);
    p.blend(x, y, u < 0.3 ? WHITE : C[4], al);
  }
  // 불티
  for (let i = 0; i < 5; i++) {
    const a = R.range(0, Math.PI * 2), d = R.range(4, 11) * ease.outQuad(clamp(u));
    p.blend(Math.cos(a) * d, Math.sin(a) * d - 5 * u, C[4], 0.8 * (1 - u));
  }
}
