// 적 격파: 흰 섬광, 빠르게 퍼지며 옅어지는 고리, 여덟 방향으로 감속하며 사라지는 빛줄기, 식어 가며 오그라드는 불덩이.
// 공중 이펙트라 바닥이 없다. 전부 대칭이고 무작위가 없다. 불덩이는 흰 심지 → 노랑 → 주황 → 빨강 테의 동심 띠로 또렷하게,
// 고리와 빛줄기 끝은 진짜 알파로 옅어진다. 연기 없음.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL pop",
  desc: "Clean airborne enemy pop: white flash, a ring snapping out and fading, eight symmetric streaks that brake and fade, a banded fireball cooling and shrinking.",
  tags: ["dsrl", "explosion", "one-shot"],
  size: [64, 64], origin: [32, 32], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#7a1626", "#d8342c", "#ff8a2a", "#ffd24a", "#fff3b0", "#ffffff"], seed: 5 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 7), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  // 불덩이: 0.04 초 만에 커졌다가 식으며 오그라든다
  const fb = t < 0.04 ? 7 + 150 * t : 13 * Math.max(0, 1 - (t - 0.04) / 0.36) ** 0.8;
  const heat = Math.min(1, t / 0.36);                     // 0 뜨거움 → 1 식음
  // 고리
  const u = t / 0.28, ring = 3 + 22 * ease.outExpo(Math.min(1, u));
  // 빛줄기: 머리 거리와 꼬리 길이
  const sk = Math.min(1, t / 0.4), head = 4 + 24 * ease.outCubic(sk), tail = 10 * (1 - sk) + 2;
  paint(p, -32, -32, 32, 32, (x, y) => {
    const dx = x + 0.5, dy = y + 0.5, r = Math.hypot(dx, dy);   // 가운데 칸(-1, -1) 기준
    if (r < fb) {
      const v = r / fb, I = (1 - v) * (1 - heat * 0.75) + (1 - heat) * 0.25;
      const c = I > 0.75 ? WHITE : I > 0.55 ? C[5] : I > 0.38 ? C[4] : I > 0.22 ? C[3] : I > 0.1 ? C[2] : C[1];
      return [c, v > 0.85 && heat > 0.5 ? 0.6 : 1];
    }
    if (u < 1 && Math.abs(r - ring) < (u < 0.35 ? 1 : 0.55)) return [u < 0.3 ? WHITE : C[5], Math.min(1, 1.4 - u * 1.4)];
    // 여덟 방향 빛줄기 (가로·세로·대각선 위의 한 칸 굵기)
    const ax = Math.abs(dx), ay = Math.abs(dy);
    if (sk < 1 && (ax === 0 || ay === 0 || ax === ay)) {
      const q = (head - r) / tail;                         // 0 머리 → 1 꼬리 끝
      if (q >= -0.1 && q <= 1) {
        const c = q < 0.25 ? (sk < 0.5 ? WHITE : C[5]) : q < 0.6 ? C[5] : C[4];
        return [c, (1 - q * 0.6) * Math.min(1, (1 - sk) * 3)];
      }
    }
  });
}
