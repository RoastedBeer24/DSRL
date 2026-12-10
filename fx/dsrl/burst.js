// 버스트 '구미' 발동: 흰 섬광, 발밑에서 퍼지며 옅어지는 고리 두 겹, 위쪽 부채꼴로 좌우 대칭으로 뻗는 아홉 갈래 빛줄기.
// 빛줄기는 흰 심지 → 하늘색 → 푸른 테로 또렷하게, 끝으로 갈수록 가늘어지며 진짜 알파로 옅어진다. 무작위 알갱이 없음.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL burst", desc: "Clean nine-tails burst cast: white flash, two fading rings, nine symmetric tapered rays fanning upward.",
  tags: ["dsrl", "burst", "one-shot"],
  size: [200, 212], origin: [100, 120], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff", "#ff7aa8"], seed: 4 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });
const RINGS = [[0, 0.45, 84, 2.2, 3], [0.08, 0.55, 64, 1.4, 5]];   // [시작, 길이, 반지름, 굵기, 색 번호]

export function draw(p, t, o) {
  const C = fit(o.palette, 6);
  if (t >= meta.duration * 0.97) return;
  const u = Math.min(1, t / 0.5), L = 112 * ease.outCubic(u), S = Math.max(0, L - 60 * (1 - u) - 50 * u * u);
  const W = 4.5 * (1 - u) + 1, fade = Math.min(1, (1 - u) * 2.5);
  paint(p, -100, -120, 100, 92, (x, y) => {
    const dx = x, dy = y, r = Math.hypot(dx, dy);
    if (t < 0.09 && r < 24 * (1 - t / 0.09) + 5) return [WHITE, 1];     // 섬광
    // 아홉 갈래 빛줄기: 위쪽(-90°)을 가운데로 0.36 라디안 간격
    if (u < 1 && dy < 0) {
      const ang = Math.atan2(dy, dx) + Math.PI / 2, i = Math.round(ang / 0.36);
      if (Math.abs(i) <= 4 && r > S && r < L) {
        const perp = Math.abs(r * Math.sin(ang - i * 0.36)), q = (r - S) / Math.max(1, L - S);  // 0 뿌리 → 1 끝
        const w = W * (0.35 + 0.65 * Math.sin(Math.PI * Math.min(1, q * 1.15)));
        if (perp < w) {
          const v = perp / w;
          return [v < 0.35 && u < 0.6 ? WHITE : v < 0.65 ? C[3] : C[2], fade * (v > 0.8 ? 0.6 : 1)];
        }
      }
    }
    for (const [d, Ln, R, w, ci] of RINGS) {
      const q = (t - d) / Ln;
      if (q < 0 || q >= 1) continue;
      const rr = 6 + R * ease.outExpo(q);
      if (Math.abs(r - rr) < (q < 0.35 ? w : w * 0.6)) return [q < 0.2 ? WHITE : C[ci], Math.min(1, 1.4 - q * 1.4)];
    }
  });
}
