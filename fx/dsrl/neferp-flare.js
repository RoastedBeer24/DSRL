// 네페르 버스트 '라의 눈'이 감기는 순간의 태양 섬광: 흰 원반이 번쩍 부풀고 긴 빛살 열여섯이 사방으로 뻗었다 사라지며,
// 금·주황 두 겹 테가 크게 퍼지고, 불티가 흩어져 느려진다. 0.8초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer solar flare", desc: "A white disc flashes and swells, sixteen long rays shoot out and fade, gold and orange double rings spread wide, embers scatter and slow.",
  tags: ["dsrl", "sun", "explosion", "one-shot", "burst"],
  size: [288, 288], density: 2, origin: [144, 144], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#b0480c", "#ff8a2a", "#ffc030", "#fff0a0"], seed: 41 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.98) return;
  // 원반
  const dr = 6 + 14 * ease.outCubic(clamp(k / 0.15)), da = 1 - ease.inQuad(clamp((k - 0.1) / 0.35));
  if (da > 0) { p.disc(0, 0, dr + 3, C[2], da * 0.8); p.disc(0, 0, dr, C[3], da); p.disc(0, 0, dr * 0.65, WHITE, da); }
  // 빛살
  const L = 64 * ease.outCubic(clamp(k / 0.3)), fa = 1 - ease.inQuad(clamp((k - 0.2) / 0.6));
  for (let i = 0; i < 16; i++) {
    const a = i * TAU / 16 + 0.1, big = i % 2 === 0, LL = L * (big ? 1 : 0.6), w = big ? 2.2 : 1.4;
    const ca = Math.cos(a), sa = Math.sin(a);
    for (let d = 4; d <= LL; d += 0.5) {
      const q = d / Math.max(LL, 1), half = w * (1 - q);
      for (let v = -half; v <= half; v += 0.5) p.blend(ca * d - sa * v, sa * d + ca * v, Math.abs(v) < half * 0.4 && q < 0.5 ? WHITE : q < 0.6 ? C[3] : C[2], fa * (1 - q * 0.8));
    }
  }
  // 두 겹 테
  const r1 = 8 + 58 * ease.outCubic(clamp(k / 0.7)), r2 = 6 + 46 * ease.outCubic(clamp((k - 0.08) / 0.7));
  p.ring(0, 0, r1, 1.6 * (1 - k) + 1.3, k < 0.15 ? WHITE : C[2], 1 - ease.inQuad(clamp(k / 0.8)));
  if (k > 0.08) p.ring(0, 0, r2, 1.0 * (1 - k) + 1.2, C[1], 0.85 * (1 - ease.inQuad(clamp(k / 0.85))));
  // 불티
  for (let i = 0; i < 28; i++) {
    const a = R.range(0, TAU), v = R.range(24, 60), life = R.range(0.5, 1), q = clamp(k / life);
    if (q >= 1) continue;
    const d = 8 + v * ease.outQuart(q);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 8 * q * q, q < 0.1 ? WHITE : i % 3 ? C[2] : C[1], 1 - q * q);
  }
}
