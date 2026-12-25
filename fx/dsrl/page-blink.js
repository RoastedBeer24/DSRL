// 페이지 순간이동 반짝임: 출발점과 도착점에 터지는 별빛. 가운데 흰 십자 별이 번쩍 컸다가 줄어들고,
// 보랏빛 고리 하나가 퍼지며, 작은 금빛 별 여덟이 대칭으로 흩어져 반짝이다 꺼진다. 망점 없이 진짜 알파로 옅어진다. 무작위 없음.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL page blink", desc: "A fairy blink: a white four-point star flashes and shrinks, a violet ring spreads, eight tiny golden twinkles drift out and wink off.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [88, 88], origin: [44, 44], density: 2, duration: 0.38, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#24164a", "#5a3a9a", "#a08aff", "#ffd76a", "#ffe9a0"], seed: 1 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

// 십자 별 한 점: 가운데 (cx, cy), 팔 길이 L. 팔은 가운데서 멀수록 가늘어진다
function star(x, y, cx, cy, L) {
  const dx = Math.abs(x - cx), dy = Math.abs(y - cy);
  if (dx < 0.5 && dy <= L) return 1 - dy / (L + 1);
  if (dy < 0.5 && dx <= L) return 1 - dx / (L + 1);
  if (L >= 4 && dx < 1.5 && dy < 1.5 && dx + dy < 2) return 0.9;     // 큰 별은 가운데가 도톰하다
  return 0;
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  // 가운데 별: 0.06초 만에 크게 번쩍였다가 줄어든다
  const L = t < 0.06 ? 4 + 9 * (t / 0.06) : 13 * (1 - ease.inQuad(Math.min(1, (t - 0.06) / 0.24)));
  const ring = 3 + 15 * ease.outCubic(Math.min(1, k / 0.7));
  const ra = Math.max(0, 1 - k / 0.7);
  const sd = 4 + 14 * ease.outCubic(k);
  paint(p, -22, -22, 22, 22, (fx, fy) => {
    const x = Math.floor(fx), y = Math.floor(fy);
    if (L > 0.5) {
      const s = star(x, y, 0, 0, Math.round(L));
      if (s > 0) {
        const col = s > 0.7 || t < 0.05 ? WHITE : s > 0.4 ? C[4] : C[3];
        return [col, Math.min(1, s * 1.6)];
      }
    }
    // 작은 별 여덟: 비스듬한 넷과 곧은 넷이 다른 거리로 흩어지며, 차례로 깜빡이다 꺼진다
    for (let i = 0; i < 8; i++) {
      const a = (i * Math.PI) / 4 + Math.PI / 8;
      const d = sd * (i % 2 ? 0.75 : 1.0);
      const cx = Math.round(Math.cos(a) * d), cy = Math.round(Math.sin(a) * d - 3 * k);
      const life = Math.max(0, 1 - Math.max(0, k - 0.15 - 0.05 * (i % 3)) / 0.6);
      if (k < 0.08 || life <= 0) continue;
      const tw = 0.5 + 0.5 * Math.cos((t * 30 + i * 1.7));
      const s = star(x, y, cx, cy, tw > 0.5 ? 2 : 1);
      if (s > 0) return [s > 0.6 ? WHITE : (i % 2 ? C[4] : C[2]), life];
    }
    const r = Math.hypot(fx, fy);
    if (ra > 0 && Math.abs(r - ring) < 0.6) return [C[2], Math.min(1, 1.2 * ra)];
    if (ra > 0 && Math.abs(r - ring + 1.2) < 0.6) return [C[1], 0.5 * ra];
  });
}
