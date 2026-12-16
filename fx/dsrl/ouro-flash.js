// 우로보로스(플레이어) 버스트 '한입': 제 꼬리를 문 금빛 고리가 번쩍이는 순간(한 번). 고리 그림(반지름 58) 위에 겹쳐 그린다.
// 고리가 흰 빛으로 타오르고, 안팎으로 빛살이 뻗으며, 물결 고리가 퍼지고 불티가 고리를 따라 돌며 흩어진다. 가운데는 비운다. 0.6초.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";

export const meta = {
  name: "DSRL ouro flash", desc: "The golden ouroboros igniting: the ring blazes white, rays shoot outward and inward, a shock ring expands, sparks whirl off along the tangent. Hollow centre.",
  tags: ["dsrl", "dragon", "gold", "burst", "one-shot"],
  size: [260, 260], origin: [130, 130], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a3208", "#b87414", "#f0ae2c", "#ffd95e", "#fff6cc"], seed: 5, radius: 58 },
};

const TAU = Math.PI * 2;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed), R0 = o.radius;
  if (u >= 0.97) return;
  // 타오르는 고리: 처음 두 칸은 새하얗고 굵다가 가늘어지며 금빛으로
  const f = 1 - clamp((u - 0.06) / 0.5), w = 2 + 9 * (1 - clamp(u / 0.35)) ** 1.5;
  // 퍼지는 물결 고리
  const s = ease.outCubic(clamp(u / 0.85)), rr = R0 + 62 * s, ra = (1 - clamp((u - 0.2) / 0.7)), rw = 1.2 + 3.5 * (1 - s);
  p.each(-128, -128, 128, 128, (x, y, sx, sy) => {
    const d = Math.hypot(x, y);
    if (f > 0) {
      const e = Math.abs(d - R0) / w;
      if (e < 1) p.blendPx(sx, sy, e < 0.45 ? WHITE : e < 0.75 ? C[4] : C[3], f * (1 - e * e * 0.7));
    }
    if (ra > 0) {
      const e2 = Math.abs(d - rr) / rw;
      if (e2 < 1) p.blendPx(sx, sy, e2 < 0.35 ? C[4] : C[2], ra * (1 - e2) * 0.9);
    }
  });
  // 빛살: 고리에서 바깥으로 길게, 안으로 짧게
  for (let i = 0; i < 28; i++) {
    const a = (i / 28) * TAU + R.range(-0.06, 0.06), out = i % 2 === 0, L = out ? R.range(22, 52) : R.range(8, 20), dl = R.range(0, 0.12);
    const k = clamp((u - dl) / 0.5);
    if (k <= 0 || k >= 1) continue;
    const len = L * ease.outQuart(clamp(k / 0.35)), fade = 1 - ease.inQuad(clamp((k - 0.2) / 0.8));
    const ca = Math.cos(a), sa = Math.sin(a), dir = out ? 1 : -1, wd = out ? 1.8 : 1.1;
    for (let j = 0; j <= len; j += 0.5) {
      const q = j / Math.max(len, 0.5), d = R0 + dir * (3 + j), ww = wd * (1 - q);
      for (let v = -ww; v <= ww; v += 0.5) p.blend(ca * d - sa * v, sa * d + ca * v, q < 0.25 ? WHITE : q < 0.6 ? C[4] : C[2], fade * (1 - q));
    }
  }
  // 불티: 고리를 따라 돌며 바깥으로 흩어진다
  for (let i = 0; i < 54; i++) {
    const a0 = R.range(0, TAU), v = R.range(18, 58), spin = R.range(0.5, 1.1), life = R.range(0.55, 1.0), dl = R.range(0, 0.1);
    const k = clamp((u - dl) / life);
    if (k <= 0 || k >= 1) continue;
    const e = ease.outCubic(k), d = R0 + v * e, a = a0 + spin * e;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, k < 0.3 ? WHITE : k < 0.6 ? C[4] : C[2], 1 - k);
    const a2 = a0 + spin * ease.outCubic(Math.max(0, k - 0.04)), d2 = R0 + v * ease.outCubic(Math.max(0, k - 0.04));
    p.blend(Math.cos(a2) * d2, Math.sin(a2) * d2, C[2], (1 - k) * 0.6);
    if (i % 4 === 0 && k > 0.3) { p.blend(x + 1, y, C[3], (1 - k) * 0.7); p.blend(x - 1, y, C[3], (1 - k) * 0.7); p.blend(x, y + 1, C[3], (1 - k) * 0.7); p.blend(x, y - 1, C[3], (1 - k) * 0.7); }
  }
}
