// 우로보로스(플레이어) 버스트 '한입': 고리가 탄 하나를 삼키는 순간(한 번). 금빛 빛줄기가 한 점으로 빨려들고,
// 조여 드는 고리와 함께 십자 반짝임이 번쩍였다 꺼진다. 0.24초. 망점 없이 진짜 알파(흰 심지 → 흰 금 → 금 → 호박).
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL ouro gulp", desc: "A projectile swallowed by the serpent ring: gold streaks pulled into a point, a ring collapsing inward, a four-point glint that flashes and dies.",
  tags: ["dsrl", "dragon", "gold", "impact", "one-shot"],
  size: [72, 72], density: 2, origin: [36, 36], duration: 0.24, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a3208", "#b87414", "#f0ae2c", "#ffd95e", "#fff6cc"], seed: 3 },
};

// 매끈한 띠 고리 (진짜 알파)
const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  if (u >= 0.97) return;
  // 조여 드는 고리: 바깥에서 한 점으로
  const k = ease.inQuad(clamp(u / 0.6));
  if (u < 0.6) { sring(p, 12 - 10.5 * k, 1.5, C[2], 0.75 * (0.35 + 0.65 * k)); sring(p, 12 - 10.5 * k, 0.8, C[4], 0.9 * (0.35 + 0.65 * k)); }
  // 빨려드는 빛줄기: 머리(안쪽)가 하얗고 꼬리가 호박빛
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * Math.PI * 2 + R.range(-0.35, 0.35), d0 = R.range(9, 15), dl = R.range(0, 0.18);
    const s = clamp((u - dl) / 0.5);
    if (s <= 0 || s >= 1) continue;
    const head = d0 * (1 - ease.inCubic(s)), len = 2.5 + 5 * s;
    for (let j = 0; j <= len; j += 0.5) {
      const d = head + j, q = j / len;
      p.blend(Math.cos(a) * d, Math.sin(a) * d, q < 0.25 ? WHITE : q < 0.6 ? C[3] : C[1], (1 - q) * (0.5 + 0.5 * s));
    }
  }
  // 삼킨 자리의 반짝임: 네 갈래 십자 + 흰 심지 (0.4~0.8 사이에 가장 밝다)
  const f = clamp((u - 0.3) / 0.2) * (1 - clamp((u - 0.62) / 0.35));
  if (f > 0) {
    const arm = 2 + 7 * f;
    p.each(-arm - 1, -arm - 1, arm + 1, arm + 1, (x, y, sx, sy) => {
      const ax = Math.abs(x), ay = Math.abs(y);
      const e = Math.min(ax, ay) * 1.9 + Math.max(ax, ay) / arm;   // 축을 따라 가늘고 긴 별
      if (e < 1) p.blendPx(sx, sy, e < 0.4 ? WHITE : e < 0.7 ? C[4] : C[3], (1 - e * 0.6) * f);
    });
    p.disc(0, 0, 2.2 + 1.5 * f, C[3], 0.7 * f);
    p.disc(0, 0, 1.3 + f, WHITE, f);
  }
}
