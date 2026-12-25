// 셀레스 방패가 탄을 막는 순간: 흰 심지의 네 갈래 별빛이 번쩍 뻗었다 줄어들고, 얇은 고리가 퍼지며 진짜 알파로 옅어진다.
// 대각선 네 방향으로 작은 빛 점이 하나씩 튄다. 전부 대칭, 무작위 없음.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes shield hit", desc: "A clean block flash: a four-point star pops and shrinks, a thin ring expands and fades, four symmetric glints fly off.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [56, 56], origin: [28, 28], density: 2, duration: 0.27, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 5 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.95) return;
  const fade = 1 - k / 0.95;
  // 별빛 팔 길이: 빠르게 뻗고 천천히 줄어든다
  const L = k < 0.15 ? 5 + 70 * k : 15.5 * Math.max(0, 1 - (k - 0.15) / 0.65);
  const ring = 3 + 10 * ease.outCubic(Math.min(1, k / 0.85));
  paint(p, -14, -14, 14, 14, (x, y) => {
    const dx = x + 0.5, dy = y + 0.5, ax = Math.abs(dx), ay = Math.abs(dy), r = Math.hypot(dx, dy);
    // 네 갈래: 가로·세로 한 칸 굵기, 가운데 3칸은 굵게
    if (L > 0.5 && ((ay < 0.5 && ax < L) || (ax < 0.5 && ay < L) || (ax < 1.5 && ay < 1.5 && ax + ay < 2.5 && k < 0.5))) {
      const q = Math.max(ax, ay) / Math.max(1, L);
      return [q < 0.35 ? WHITE : q < 0.65 ? C[3] : q < 0.85 ? C[2] : C[1], 1];
    }
    // 고리
    if (k > 0.08 && Math.abs(r - ring) < 0.6) return [k < 0.4 ? C[3] : C[2], Math.min(1, 1.25 * fade)];
    // 대각선 빛 점
    if (k > 0.1) {
      const d = 3 + 9 * ease.outCubic(k);
      if (Math.abs(ax - ay) < 0.5 && Math.abs(ax - d * 0.707) < 0.5) return [k < 0.5 ? WHITE : C[2], Math.min(1, fade * 1.6)];
    }
  });
}
