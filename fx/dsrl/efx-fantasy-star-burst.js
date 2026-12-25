// 마법 왕국: 별빛 폭죽 (노엘의 별 고리, 물약이 별로 터질 때, 별창 끝에서 별이 흩어질 때, 별똥별이 쏟아질 때).
// 하얀 섬광 뒤 네 갈래 반짝임 여덟 개가 사방으로 날아가 감속하며 반짝반짝 깜빡이고, 얇은 고리가 번진다.
// 다섯 뿔 별탄과 헷갈리지 않게 반짝임은 가는 십자 빛으로만 그린다. 0.6초. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 네 갈래 반짝임: 가운데 흰 점, 팔 길이 L, 끝으로 갈수록 옅다
const twinkle = (p, x, y, L, C, a) => {
  p.blend(x, y, WHITE, a);
  for (let i = 1; i <= L; i++) {
    const q = 1 - i / (L + 1), c = i === 1 ? C[3] : C[2];
    p.blend(x + i, y, c, a * q); p.blend(x - i, y, c, a * q);
    p.blend(x, y + i, c, a * q); p.blend(x, y - i, c, a * q);
  }
};

export const meta = {
  name: "DSRL fantasy star burst", desc: "A starry firework: a white flash, eight four-point twinkles flying out, braking and blinking, a thin ring spreading.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1e06", "#8a6210", "#ffd24a", "#fff0a0", "#ffffff"], seed: 11 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.95);
    p.disc(0, 0, 6 + 2 * f, C[3], 0.35 * f);
    twinkle(p, 0, 0, 7, C, f);
  }
  // 고리
  const u = Math.min(1, t / 0.3);
  if (u < 1) sring(p, 3 + 17 * ease.outExpo(u), 1.0, u < 0.2 ? WHITE : C[3], 0.7 * (1 - u));
  // 반짝임: 감속하며 흩어지고, 저마다 다른 박자로 깜빡인다
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2 + R.range(-0.25, 0.25), v = R.range(13, 22), life = R.range(0.7, 1);
    const ph = R.range(0, 6.28), sp = R.range(30, 46);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s);
    const blink = 0.55 + 0.45 * Math.cos(ph + t * sp);
    const L = Math.round((3.2 - 1.8 * s) * blink);
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    twinkle(p, x, y, Math.max(0, L), C, (1 - s * s) * (0.6 + 0.4 * blink));
    // 지나온 자리에 옅은 꼬리
    p.blend(x - Math.cos(a) * 2, y - Math.sin(a) * 2, C[2], 0.4 * (1 - s));
  }
  // 늦게 피는 작은 반짝임 몇 점 (여운)
  for (let i = 0; i < 5; i++) {
    const a = R.range(0, 6.28), d = R.range(6, 18), st = R.range(0.25, 0.55), life = 0.25;
    const s = (k - st) / life;
    if (s <= 0 || s >= 1) continue;
    twinkle(p, Math.cos(a) * d, Math.sin(a) * d, s < 0.5 ? 2 : 1, C, Math.sin(Math.PI * s));
  }
}
