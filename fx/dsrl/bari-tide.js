// 서천꽃밭의 물결: 화면 폭을 가득 채운 꽃의 파도. 앞자락에 네 빛깔 서천꽃이 빽빽이 피어 넘실대고 빛 거품이 앞서며, 뒤로 꽃잎과 줄기가 옅어진다. 반복. 원점은 물결 앞자락 가운데.
import { fit, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bari tide", desc: "A surging wave of blossoms filling the screen width: four colours of sacred flowers crowd the crest behind a foam of light, petals thinning out behind.",
  tags: ["dsrl", "dokkaebi", "flower", "wave", "loop"],
  size: [600, 220], density: 2, origin: [300, 36], duration: 0.6, loop: true, fps: 10, bg: "dark",
  options: { bone: ["#a8906a", "#f4ecd8", "#ffffff"], flesh: ["#c23a6c", "#ff96b8", "#ffe2ec"], blood: ["#8a0c22", "#ff4a4e", "#ffc0b0"], breath: ["#1e4cae", "#6ab4ff", "#dcf4ff"], leaf: ["#1c5a4a", "#48a878"], gold: ["#ffc84a", "#fff4c0"], seed: 12 },
};
function flower(p, x0, y0, r, th, C, G, a) {
  p.each(x0 - r - 1, y0 - r - 1, x0 + r + 1, y0 + r + 1, (x, y, sx, sy) => {
    const dx = x + 0.25 - x0, dy = y + 0.25 - y0, d = Math.hypot(dx, dy) / r; if (d > 1) return;
    const u = ((((Math.atan2(dy, dx) - th) / (Math.PI * 2) * 5) % 1) + 1) % 1, v = Math.abs(u - 0.5) * 2;      // 0 = 꽃잎 가운데
    const lim = 0.52 + 0.48 * Math.sqrt(Math.max(0, 1 - v ** 2.2)) - 0.09 * clamp(1 - v * 5);
    if (d > lim) return;
    p.blendPx(sx, sy, d < 0.2 ? G[1] : d < 0.28 ? G[0] : d > lim - 0.12 ? C[0] : v > 0.86 ? C[0] : d < 0.45 ? C[1] : v < 0.12 ? C[1] : d > 0.7 ? C[2] : C[1], a);
  });
}
export function draw(p, t, o) {
  p = hd(p);
  const k = t / meta.duration, T = Math.PI * 2, R = new Rng(o.seed), G = fit(o.gold, 2), L = fit(o.leaf, 2);
  const S = [fit(o.bone, 3), fit(o.flesh, 3), fit(o.blood, 3), fit(o.breath, 3)];
  const crest = (x) => 5.5 * Math.sin(x * 0.045 + 0.6) + 2.5 * Math.sin(x * 0.11 + k * T);
  // 뒤로 흩날리는 꽃잎
  for (let i = 0; i < 120; i++) {
    const x = R.range(-148, 148), q = R.next(), y = crest(x) + 14 + q * 70, s = Math.sin(k * T + i), al = (1 - q) ** 1.2 * 0.95, z = R.range(1.8, 3.6) * (1 - q * 0.4), th = R.range(0, T) + 0.5 * s, C = S[i % 4];
    const ca = Math.cos(th), sa = Math.sin(th), X = x + 2.5 * s;
    p.poly([[X + ca * z * 1.4, y + sa * z * 1.4], [X - sa * z * 0.8, y + ca * z * 0.8], [X - ca * z, y - sa * z], [X + sa * z * 0.8, y - ca * z * 0.8]], C[i % 3 ? 1 : 2], al);
  }
  // 꽃 아래 잎과 그늘
  p.each(-150, -14, 150, 40, (x, y, sx, sy) => {
    const e = y - crest(x); if (e < 1 || e > 26) return;
    const n = Math.sin(x * 0.9 + Math.sin(e * 0.5) * 2) * Math.sin(e * 0.8 + x * 0.2);
    p.blendPx(sx, sy, n > 0.25 ? L[1] : L[0], (1 - e / 26) * 0.75);
  });
  // 앞자락의 꽃 세 줄 (뒤 → 앞)
  for (let row = 2; row >= 0; row--) for (let i = 0; i < 24; i++) {
    const x = -150 + i * 13 + (row % 2) * 6.5 + R.range(-2, 2), r = R.range(6.2, 9) * (1 - row * 0.1), c = Math.floor(R.next() * 4), ph = R.range(0, T);
    flower(p, x + 1.2 * Math.sin(k * T + ph), crest(x) + 7 + row * 9 + 1.3 * Math.cos(k * T + ph), r, ph + 0.18 * Math.sin(k * T + ph), S[(c + i + row) % 4], G, row === 2 ? 0.85 : 1);
  }
  // 물마루의 빛 거품
  p.each(-150, -18, 150, 12, (x, y, sx, sy) => {
    const e = y - crest(x) + 1.5 + 1.5 * Math.sin(x * 0.35 - k * T); 
    if (e < 0 && e > -9) p.blendPx(sx, sy, e > -1.4 ? WHITE : e > -3 ? S[1][2] : S[1][1], e > -1.4 ? 0.95 : (1 + e / 9) * 0.55);
  });
  for (let i = 0; i < 34; i++) {
    const x = R.range(-148, 148), s = (k + R.next()) % 1, y = crest(x) - 3 - 14 * s;
    p.disc(x, y, 1.5 * (1 - s) + 0.3, i % 3 ? G[1] : S[1][2], (1 - s) * 0.95);
  }
}
