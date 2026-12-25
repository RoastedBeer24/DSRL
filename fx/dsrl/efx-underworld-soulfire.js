// 저승 등불 거리: 혼불 (혼이 풀려 나올 때). 푸른 도깨비불이 확 피어올라 혀처럼 갈라진 불꽃이 너울거리고,
// 위로 꼬리를 끌며 가는 혼 조각이 떨어져 나가 사라진다. 아래에 옅은 푸른 고리. 0.7초. 가운데는 하양 → 연파랑 → 파랑.
import { fit, ease, WHITE, Rng, clamp, noise2 } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a, sy = 1) => p.each(-r - w - 1, -r * sy - w - 1, r + w + 1, r * sy + w + 1, (x, y, sx, sy2) => {
  const d = Math.abs(Math.hypot(x, y / sy) - r);
  if (d < w) p.blendPx(sx, sy2, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL underworld soulfire", desc: "A will-o'-wisp flares up: a blue ghost flame with forked tongues licking upward, soul wisps peeling off and rising away, a faint ring at its foot.",
  tags: ["dsrl", "ghost", "fire", "soul", "one-shot"],
  size: [80, 112], density: 2, origin: [40, 76], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), sd = o.seed * 7;
  const grow = ease.outBack ? ease.outBack(clamp(t / 0.15)) : ease.outCubic(clamp(t / 0.15));
  const die = clamp((k - 0.35) / 0.6), H = (14 + 6 * grow) * (1 - 0.5 * die), W = 6 * grow * (1 - 0.6 * die);
  // 발밑 고리
  const u = clamp(t / 0.4);
  if (u < 1) sring(p, 3 + 9 * ease.outCubic(u), 1.1, C[3], 0.7 * (1 - u), 0.45);
  // 불꽃 몸: 아래가 둥글고 위로 갈라지는 혀. 노이즈로 너울댄다
  if (W > 0.3) p.each(-W - 3, -H - 4, W + 3, W + 1, (x, y, sx, sy) => {
    const v = clamp(-y / H, 0, 1.2);                               // 0 밑 → 1 꼭대기
    const sway = (noise2(v * 2.5, t * 6, sd) - 0.5) * 4 * v;
    const fork = 1 - 0.45 * Math.max(0, Math.sin((x - sway) * 0.9 + t * 9)) * v;   // 위로 갈수록 혀가 갈라진다
    const half = (y > 0 ? Math.sqrt(Math.max(0, 1 - (y / (W * 0.9)) ** 2)) * W : W * (1 - v ** 1.6) * fork);
    const dx = Math.abs(x - sway);
    if (dx > half || v > 1) return;
    const q = dx / (half + 0.01), hot = (1 - q) * (1 - v * 0.8);
    const c = hot > 0.62 ? WHITE : hot > 0.38 ? C[3] : hot > 0.16 ? C[2] : C[1];
    p.blendPx(sx, sy, c, (1 - die * 0.9) * (hot > 0.16 ? 0.95 : 0.55));
  });
  p.glow(0, -H * 0.35, 10 + 4 * grow, C[2], 0.45 * (1 - die));
  // 떨어져 나가는 혼 조각: 위로 흔들리며 올라 꼬리를 끈다
  for (let i = 0; i < 6; i++) {
    const st = 0.08 + R.range(0, 0.3), life = R.range(0.3, 0.45), x0 = R.range(-4, 4), ph = R.range(0, 6);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const y = -8 - 22 * ease.outQuad(s), x = x0 + Math.sin(ph + s * 7) * 2.5;
    for (let j = 0; j < 4; j++) {
      const yy = y + j * 1.2, xx = x0 + Math.sin(ph + (s - j * 0.04) * 7) * 2.5;
      p.blend(xx, yy, j === 0 ? (s < 0.5 ? WHITE : C[3]) : C[2], (1 - s) * (1 - j / 4));
    }
    p.light(x, y, C[2], 0.2 * (1 - s));
  }
}
