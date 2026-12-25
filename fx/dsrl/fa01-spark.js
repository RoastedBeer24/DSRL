// FA-01 유도 스파크: 아주 작은 별빛. 방향이 없으니 회전시키지 않아도 된다.
// 흰 점을 중심으로 대칭인 십자 빛살(흰색 → 연노랑 → 호박색, 끝은 진짜 알파로 옅어짐)과 옅은 대각선.
// 빛살 길이가 매끈하게 늘었다 줄며 반짝인다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 spark", desc: "A tiny clean homing spark: a white point with a symmetric plus of rays that smoothly breathe.",
  tags: ["dsrl", "projectile", "loop"],
  size: [20, 20], origin: [10, 10], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 4 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.5 + 0.5 * Math.cos(k * Math.PI * 2);
  const L = 2.6 + 1.4 * s;                                  // 십자 빛살 길이
  paint(p, -5, -5, 5, 5, (x, y) => {
    const ax = Math.abs(x + 0.5), ay = Math.abs(y + 0.5);   // 가운데 칸(-1, -1) 기준, 정수 거리
    if (ax + ay === 0) return [WHITE, 1];
    if (ax <= 1 && ay <= 1) return [ax + ay === 1 ? C[3] : C[2], ax + ay === 1 ? 1 : 0.55 + 0.3 * s];
    if (ax === 0 || ay === 0) {
      const d = ax + ay, q = d / L;
      if (q > 1) return;
      return [q < 0.6 ? C[2] : C[1], Math.min(1, (1 - q) * 2.2)];
    }
  });
}
