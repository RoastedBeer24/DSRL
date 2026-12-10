// 보스 격파: 가운데 큰 불덩이에 이어 둘레 여섯 자리에서 차례로 터지는 불덩이, 큰 고리 두 겹, 열여섯 방향으로 뻗는 빛줄기.
// 전부 대칭 배치·정해진 박자라 무작위가 없다. 불덩이는 흰 심지 → 노랑 → 주황 → 빨강 테의 동심 띠로 또렷하게 칠하고 식으며 오그라든다.
// 고리와 빛줄기 끝은 진짜 알파로 옅어진다. 연기·망점 없음. 바깥 빛 번짐은 게임이 더한다.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL boom", desc: "Clean boss kill: a big banded fireball, six staggered fireballs around it, two big fading rings, sixteen symmetric light streaks.",
  tags: ["dsrl", "explosion", "one-shot"],
  size: [152, 152], origin: [76, 76], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#7a1626", "#d8342c", "#ff8a2a", "#ffd24a", "#fff3b0", "#ffffff"], seed: 9 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

// 불덩이: [x, y, 시작, 최대 반지름, 수명]. 가운데 하나, 둘레 여섯은 육각형 자리에 차례로
const BLASTS = [[0, 0, 0, 22, 0.6]];
for (let i = 0; i < 6; i++) {
  const a = -Math.PI / 2 + (i * Math.PI * 2) / 6, d = i % 2 ? 26 : 20;
  BLASTS.push([Math.cos(a) * d, Math.sin(a) * d, 0.08 + [0, 3, 1, 4, 2, 5][i] * 0.07, i % 2 ? 10 : 12, 0.42]);
}
const RINGS = [[0, 0.5, 66, 2], [0.14, 0.6, 48, 1]];   // [시작, 길이, 반지름, 굵기]

export function draw(p, t, o) {
  const C = fit(o.palette, 7);
  if (t >= meta.duration * 0.97) return;
  const live = BLASTS.map(([bx, by, d, R, L]) => {
    const a = t - d;
    if (a < 0 || a > L) return null;
    const q = a / L, r = q < 0.12 ? R * (0.45 + 0.55 * ease.outCubic(q / 0.12)) : R * (1 - ((q - 0.12) / 0.88) ** 1.6);
    return { bx, by, r, heat: q };
  }).filter(Boolean);
  const sk = Math.min(1, t / 0.7), head = 8 + 62 * ease.outCubic(sk), tail = 22 * (1 - sk) + 3;
  paint(p, -76, -76, 76, 76, (x, y) => {
    const dx = x + 0.5, dy = y + 0.5, r = Math.hypot(dx, dy);
    if (t < 0.06 && r < 30 * (1 - t / 0.06) + 8) return [WHITE, 1];     // 첫 섬광
    // 불덩이 (나중에 터진 것이 위)
    for (let i = live.length - 1; i >= 0; i--) {
      const b = live[i], d = Math.hypot(dx - b.bx, dy - b.by);
      if (d >= b.r) continue;
      const v = d / b.r, I = (1 - v) * (1 - b.heat * 0.7) + (1 - b.heat) * 0.3;
      const c = I > 0.78 ? WHITE : I > 0.6 ? C[5] : I > 0.42 ? C[4] : I > 0.26 ? C[3] : I > 0.13 ? C[2] : C[1];
      return [c, 1];
    }
    for (const [d, L, R, w] of RINGS) {
      const u = (t - d) / L;
      if (u < 0 || u >= 1) continue;
      const rr = 6 + R * ease.outExpo(u);
      if (Math.abs(r - rr) < (u < 0.35 ? w : w * 0.6)) return [u < 0.25 ? WHITE : C[5], Math.min(1, 1.4 - u * 1.4)];
    }
    // 열여섯 방향 빛줄기
    if (sk < 1) {
      const ang = Math.atan2(dy, dx), sec = Math.round(ang / (Math.PI / 8)) * (Math.PI / 8);
      const perp = Math.abs(r * Math.sin(ang - sec));
      if (perp < 0.6) {
        const q = (head - r) / tail;
        if (q >= -0.05 && q <= 1) {
          const c = q < 0.2 ? (sk < 0.45 ? WHITE : C[5]) : q < 0.55 ? C[5] : C[4];
          return [c, (1 - q * 0.6) * Math.min(1, (1 - sk) * 2.5)];
        }
      }
    }
  });
}
