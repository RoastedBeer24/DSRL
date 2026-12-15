// 엘리제(플레이어) 시간이 다시 흐를 때: 시계판이 깨진다. 판 전체가 하얗게 번쩍이고 가운데서 금 여덟 줄이 테까지 갈라지며,
// 테가 조각 열여섯으로 부서져 돌며 날아가고, 시 표시도 튕겨 나간다. 작은 톱니 여섯이 돌며 흩어지고 금빛 불티가 떨어진다.
// 마지막으로 얇은 흰 고리가 크게 퍼진다. 0.75초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";

export const meta = {
  name: "DSRL elisep shatter", desc: "Time resumes: the dial flashes white, eight cracks race to the rim, the rim breaks into sixteen spinning shards, hour marks and little cogs fly out, a thin white ring spreads.",
  tags: ["dsrl", "clock", "time", "shatter", "one-shot"],
  size: [170, 170], origin: [85, 85], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 9 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, R = 60;
  if (k >= 0.97) return;
  const Rg = new Rng(o.seed);
  // 번쩍
  if (t < 0.07) {
    p.disc(0, 0, R, WHITE, (q) => 0.12 + 0.35 * q * q);
    p.disc(0, 0, 8, WHITE, 0.9);
  }
  // 금: 가운데서 테까지 지그재그로 (0.03~0.12 에 뻗고 0.25 까지 남는다)
  const cg = clamp((t - 0.02) / 0.1), cf = 1 - clamp((t - 0.14) / 0.12);
  if (cf > 0) {
    for (let i = 0; i < 8; i++) {
      let a = (i / 8) * Math.PI * 2 + Rg.range(-0.2, 0.2), x = 0, y = 0;
      const L = R * cg;
      for (let s = 0; s < 6; s++) {
        const nx = Math.cos(a) * L * ((s + 1) / 6), ny = Math.sin(a) * L * ((s + 1) / 6);
        const jx = nx + Rg.range(-2.5, 2.5), jy = ny + Rg.range(-2.5, 2.5);
        p.line(x, y, jx, jy, WHITE, cf);
        x = jx; y = jy;
        a += Rg.range(-0.15, 0.15);
      }
    }
  }
  // 테 조각 열여섯: 돌며 날아가 옅어진다
  for (let i = 0; i < 16; i++) {
    const a0 = (i / 16) * Math.PI * 2, half = Math.PI / 16 * 0.85, v = Rg.range(12, 22), spin = Rg.range(-5, 5), st = 0.05;
    const s = clamp((t - st) / (D - st - 0.02));
    if (s <= 0 || s >= 1) continue;
    const dist = v * ease.outQuart(s), cx = Math.cos(a0) * dist, cy = Math.sin(a0) * dist + 10 * s * s, rot = spin * s;
    const al = 1 - ease.inQuad(s);
    for (let j = -14; j <= 14; j++) {
      for (let w = 0; w < 3; w++) {
        const aa = a0 + (j / 14) * half, rr = R + 1 - w;
        const lx = Math.cos(aa) * rr - Math.cos(a0) * R, ly = Math.sin(aa) * rr - Math.sin(a0) * R;
        const rx = lx * Math.cos(rot) - ly * Math.sin(rot), ry = lx * Math.sin(rot) + ly * Math.cos(rot);
        const px = Math.cos(a0) * R + cx + rx, py = Math.sin(a0) * R + cy + ry;
        p.blend(px, py, s < 0.15 ? WHITE : w === 0 ? C[3] : w === 1 ? C[2] : C[1], al);
      }
    }
  }
  // 시 표시가 튕겨 나간다
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2 - Math.PI / 2, s = clamp((t - 0.04) / 0.5);
    if (s >= 1) continue;
    const d = R - 7 + 40 * ease.outQuart(s), L = i % 3 === 0 ? 4 : 2.5, ca = Math.cos(a), sa = Math.sin(a);
    p.line(ca * (d + L), sa * (d + L), ca * (d - L), sa * (d - L), s < 0.2 ? WHITE : C[3], 1 - s);
  }
  // 작은 톱니 여섯
  for (let i = 0; i < 6; i++) {
    const a = Rg.range(0, Math.PI * 2), v = Rg.range(30, 60), s = clamp((t - 0.05) / 0.65);
    if (s >= 1) continue;
    const d = 6 + v * ease.outCubic(s), cx = Math.cos(a) * d, cy = Math.sin(a) * d + 14 * s * s, rot = s * 8 + i, al = 1 - ease.inQuad(s);
    p.each(cx - 5, cy - 5, cx + 5, cy + 5, (x, y, sx, sy) => {
      const dd = Math.hypot(x - cx, y - cy), aa = Math.atan2(y - cy, x - cx);
      let u = ((aa - rot) / (Math.PI * 2)) * 6; u -= Math.floor(u);
      const r = 2.8 + (u < 0.45 ? 1.3 : 0);
      if (dd > r || dd < 1) return;
      p.blendPx(sx, sy, Math.cos(aa + 2.36) > 0 ? C[3] : C[2], al);
    });
  }
  // 불티
  for (let i = 0; i < 14; i++) {
    const a = Rg.range(0, Math.PI * 2), v = Rg.range(10, 24), life = Rg.range(0.4, 0.9), s = clamp(k / life);
    if (s >= 1) continue;
    const d = R * 0.5 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 18 * s * s;
    p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s);
  }
  // 퍼지는 흰 고리
  const u = clamp((t - 0.03) / 0.4);
  if (u > 0 && u < 1) {
    const rr = R + 22 * ease.outCubic(u);
    p.each(-rr - 2, -rr - 2, rr + 2, rr + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - rr);
      if (d < 1.2) p.blendPx(sx, sy, WHITE, 0.8 * (1 - u) * (1 - d / 1.2));
    });
  }
}
