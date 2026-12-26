// 가시 폭발: 대검이 꽂힌 자리에서 검은 가시가 사방으로 솟고 가운데 장미가 활짝 피었다 꽃잎으로 흩어진다. 0.75초. 반지름 약 46.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild bloom", desc: "Black thorn spikes erupt outward in a crown with white-hot tips; a rose opens in the middle and blows apart into petals.",
  tags: ["dsrl", "dragon", "impact", "one-shot"], size: [224, 224], density: 2, origin: [112, 112], duration: 0.75, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#14060e", "#5a1228", "#c42244", "#ff5a70", "#ffe0e4"], seed: 3 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.96) return;
  const g = ease.outCubic(clamp(k / 0.2)), out = clamp((k - 0.45) / 0.5), T = [];
  for (let i = 0; i < 22; i++) T.push({ a: (i / 22) * TAU + R.range(-0.1, 0.1), l: (i % 2 ? 46 : 33) * R.range(0.85, 1.05) * g * (1 - out * 0.35), w: R.range(3.2, 4.6), b: R.range(-0.16, 0.16) });
  const fl = clamp(1 - k / 0.22);
  p.each(-54, -54, 54, 54, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x);
    if (fl > 0 && r < 50 * (1 - fl * 0.5)) p.blendPx(sx, sy, C[3], fl * 0.55 * (1 - r / 50));
    for (const q of T) {
      const u = r / q.l; if (u >= 1 || u < 0.12) continue;
      const da = Math.atan2(Math.sin(a - q.a - q.b * u * u), Math.cos(a - q.a - q.b * u * u)), d = Math.abs(da) * r, w = q.w * (1 - u) + 0.35;
      if (d < w) { p.blendPx(sx, sy, u > 0.88 ? C[4] : d > w - 0.8 ? C[2] : da < 0 ? C[1] : C[0], 1 - out ** 1.5); return; }
    }
  });
  const ro = ease.outCubic(clamp((k - 0.05) / 0.3)), RR = 15 * ro, gone = clamp((k - 0.4) / 0.3);
  if (gone < 1) p.each(-17, -17, 17, 17, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x), ed = RR * (0.9 + 0.1 * Math.cos(a * 5 + 1));
    if (r > ed || r < gone * 15) return;
    const sp = (((a / TAU) * 2 + r / 4.4 - k * 1.4) % 1 + 1) % 1, l = 1 - (r / (RR + 0.1)) * 0.5 - y * 0.012;
    p.blendPx(sx, sy, r > ed - 0.8 ? C[1] : sp < 0.24 ? C[1] : l > 0.9 ? C[4] : l > 0.62 ? C[3] : C[2], 1);
  });
  for (let i = 0; i < 34; i++) {
    const a = R.next() * TAU, s = clamp((k - 0.16 - R.next() * 0.2) / 0.6), v = R.range(24, 50), z0 = R.range(2, 3.6);
    if (s <= 0 || s >= 1) continue;
    const d = 8 + v * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 6 * s * s, z = z0 * (1 - s) ** 0.6, q = a + s * 6;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.55, y + Math.cos(q) * z * 0.55], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.55, y - Math.cos(q) * z * 0.55]], i % 3 === 0 ? C[3] : C[2]);
  }
}
