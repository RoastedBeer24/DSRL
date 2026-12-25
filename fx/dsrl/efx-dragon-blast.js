// 용암 용의 둥지: 운석이 떨어져 터진다. 하얀 섬광, 불덩이 뭉치가 부풀며 노랑 → 주황 → 붉게 식어 검은 연기로 오르고,
// 충격 고리와 용암 덩어리가 포물선으로 튄다. 이그나 '용암 분화' 운석, 니힐 차원, 화산 거북 화산탄 등. 0.8초.
// 불과 연기는 진짜 알파 원판(위쪽을 밝게), 덩어리는 빛나는 심지의 검붉은 돌.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL dragon blast", desc: "A meteor blast: white flash, fire puffs swelling and cooling yellow to orange to red to rising black smoke, a shock ring, lava chunks arcing out.",
  tags: ["dsrl", "dragon", "explosion", "one-shot"],
  size: [192, 200], density: 2, origin: [96, 96], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0a08", "#a8240e", "#ff6a1a", "#ffb43a", "#fff0a0"], seed: 4 },
};

const SMOKE = hex("#2a1a1e"), SMOKE2 = hex("#4a3434");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 섬광
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 7 + 3 * f, WHITE, 0.95);
    p.glow(0, 0, 24, C[3], 0.9 * f);
  }
  // 충격 고리
  if (k < 0.45) { const u = k / 0.45; sring(p, 4 + 18 * ease.outExpo(u), u < 0.3 ? 1.8 : 1.1, u < 0.25 ? C[4] : C[2], 1 - u); }
  // 불덩이 뭉치: 바깥으로 밀려나며 부풀고, 식으며 오른다
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * Math.PI * 2 + R.range(-0.4, 0.4), dist = R.range(4, 11), r0 = R.range(3.5, 6), life = R.range(0.55, 0.95);
    const u = clamp(k / life);
    if (u >= 1) continue;
    const d = dist * ease.outQuart(u), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.8 - 9 * u * u;
    const r = r0 * (0.7 + 0.6 * ease.outCubic(u));
    const heat = 1 - u * 1.9;                                   // 1 하얗게 뜨겁다 → 0 아래는 연기
    if (heat > 0) {
      const c0 = heat > 0.75 ? C[4] : heat > 0.5 ? C[3] : heat > 0.25 ? C[2] : C[1];
      p.disc(x + 0.5, y + 0.7, r, C[1], 0.6);
      p.disc(x, y, r * 0.85, (dd, an) => (Math.sin(an) < -0.2 && dd > 0.4 ? C[Math.min(4, (heat > 0.5 ? 4 : 3))] : c0), 0.92);
      p.light(x, y, C[2], 0.35 * heat);
    } else {
      const f = 1 - u;
      p.disc(x, y, r * 1.05, (dd, an) => (Math.sin(an) < -0.3 && dd > 0.5 ? SMOKE2 : SMOKE), 0.7 * f);
    }
  }
  // 용암 덩어리: 포물선으로 튀어 떨어진다
  for (let i = 0; i < 7; i++) {
    const a = -Math.PI / 2 + R.range(-1.3, 1.3), sp = R.range(40, 70), st = R.range(0, 0.05);
    const tt = Math.max(0, t - st), x = Math.cos(a) * sp * tt, y = Math.sin(a) * sp * tt + 0.5 * 260 * tt * tt;
    const s = clamp(tt / (D * 0.85));
    if (s >= 1 || tt <= 0) continue;
    const r = R.range(1, 1.8);
    p.disc(x, y, r + 0.6, C[0], 1 - s);
    p.disc(x, y, r, s < 0.5 ? C[3] : C[2], 1 - s);
    // 꼬리
    p.blend(x - Math.cos(a) * 2, y - Math.sin(a) * 2 - 1, C[2], 0.5 * (1 - s));
    p.light(x, y, C[2], 0.3 * (1 - s));
  }
  if (k < 0.5) p.glow(0, -2, 22, C[2], 0.5 * (1 - k / 0.5));
}
