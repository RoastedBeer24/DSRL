// 보스 패턴 공용: 광선 섬광 (광선이 나가는 순간, 출발점). 오른쪽을 본다(게임이 광선 방향으로 돌린다).
// 하얀 렌즈 섬광이 앞쪽으로 길게 찢어지고, 앞쪽 부채꼴로 불티가 튀며, 출발점 둘레에 짧은 고리. 0.3초.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 고리: 반지름 r, 굵기 w 의 띠를 진짜 알파로 (망점 없이)
const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL efx flash", desc: "Beam muzzle flash facing right: a white lens flare stretched forward, a quick ring at the origin, sparks sprayed in a forward cone.",
  tags: ["dsrl", "beam", "one-shot"],
  size: [96, 68], density: 2, origin: [24, 34], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#8a1f3a", "#ff4a5a", "#ffa0a8", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.95) return;
  const R = new Rng(o.seed);
  const f = Math.max(0, 1 - k / 0.55);
  // 앞으로 찢어진 섬광: 가로로 긴 마름모
  if (f > 0) {
    const L = 8 + 24 * ease.outCubic(Math.min(1, k / 0.25)), H = 3.5 * f + 0.6;
    p.shade(-6, -6, 36, 6, (x, y) => {
      const ax = x < 0 ? -x / 5 : x / L, ay = Math.abs(y) / H;
      const e = ax + ay;
      if (e > 1) return null;
      return e < 0.35 ? WHITE : e < 0.7 ? C[3] : C[2];
    });
    p.disc(0, 0, 3 + 2 * f, WHITE, f);
    p.glow(4, 0, 14, C[3], 0.8 * f);
  }
  // 출발점 고리
  const u = Math.min(1, t / 0.18);
  if (u < 1) sring(p, 3 + 7 * ease.outExpo(u), 1.1, C[3], 1 - u);
  // 앞쪽 부채꼴 불티
  for (let i = 0; i < 7; i++) {
    const a = R.range(-0.9, 0.9), v = R.range(12, 22), life = R.range(0.5, 0.9);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 2 + v * ease.outQuart(s);
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, s < 0.35 ? WHITE : C[3], 1 - s);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], (1 - s) * 0.6);
  }
}
