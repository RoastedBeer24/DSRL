// 사하 대시 '모래바람': 돌진한 길에 여러 개를 남긴다. 금빛 모래 띠가 소용돌이처럼 휘감아 돌며 퍼지고,
// 모래알이 밖으로 흩날리다 옅어진다. 한 번. 흰 부분은 처음 띠 가운데에만, 나머지는 진짜 알파로 옅어진다.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL saha sand gust",
  desc: "A small swirling gust of golden sand: two curling sand bands spin out and fade, grains fling outward and thin away.",
  tags: ["dsrl", "wind", "one-shot"],
  size: [96, 96], origin: [48, 48], density: 2, duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#4a2a10", "#a8641c", "#e8a640", "#ffe6a8", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

// 모래알: 고정된 방향과 빠르기 (무작위 없이 황금각으로 흩는다)
const GRAINS = Array.from({ length: 14 }, (_, i) => ({ a: i * 2.39996, v: 0.6 + ((i * 37) % 10) / 22, s: (i % 3) === 0 }));

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const R = 5 + 14 * ease.outCubic(Math.min(1, k * 1.4));       // 띠가 퍼진 반지름
  const spin = k * Math.PI * 2.2;                                // 감아 도는 각
  const fade = k < 0.5 ? 1 : 1 - (k - 0.5) / 0.48;
  paint(p, -24, -24, 24, 24, (x, y) => {
    const dx = x + 0.5, dy = (y + 0.5) * 1.25, r = Math.hypot(dx, dy);   // 살짝 납작한 소용돌이
    if (r < 1 || r > R + 3) return;
    const ang = Math.atan2(dy, dx);
    // 나선 띠 두 줄: 반지름이 커질수록 각이 밀린다
    const band = Math.cos(2 * (ang - spin) + r * 0.32);
    const shell = 1 - Math.abs(r - R * 0.75) / (R * 0.6);          // 고리 쪽이 진하다
    if (shell <= 0) return;
    const v = band * shell;
    if (v > 0.72) return [k < 0.25 ? WHITE : C[3], fade];
    if (v > 0.45) return [C[2], 0.85 * fade];
    if (v > 0.15) return [C[1], 0.5 * fade];
    if (v > -0.1 && shell > 0.4) return [C[0], 0.25 * fade];
  });
  // 흩날리는 모래알
  for (const g of GRAINS) {
    const d = 3 + 22 * g.v * ease.outQuad(k);
    const a = g.a + k * 1.6;
    const gx = Math.round(Math.cos(a) * d), gy = Math.round(Math.sin(a) * d * 0.8);
    const al = Math.max(0, 1 - k * 1.1);
    if (al <= 0) continue;
    p.each(gx, gy, gx + 1, gy + 1, (_x, _y, sx, sy) => p.blendPx(sx, sy, g.s ? C[3] : C[2], al));
  }
}
