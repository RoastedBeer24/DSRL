// 사하 칼날: 빙글빙글 도는 휜 단검. 한 바퀴 반복. 금빛 날(흰 심지) 두 개가 마주 보는 낫 모양으로 돈다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL saha blade", desc: "A spinning curved dagger of golden light: two hooked edges circling around a bright hub.",
  tags: ["dsrl", "projectile", "loop"],
  size: [32, 32], origin: [16, 16], density: 2, duration: 0.25, loop: true, fps: 24, bg: "dark",
  options: { palette: ["#5a2e0a", "#c0761a", "#ffc24a", "#fff0c0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), rot = (t / meta.duration) * Math.PI * 2;
  paint(p, -8, -8, 8, 8, (x, y) => {
    const d = Math.hypot(x, y);
    if (d < 1.6) return [WHITE, 1];
    if (d < 2.4) return [C[3], 1];
    if (d > 7.4) return;
    let a = Math.atan2(y, x) - rot;
    a = ((a % Math.PI) + Math.PI) % Math.PI;                 // 날 두 개 (180도 대칭)
    // 날: 각도가 커질수록 바깥으로 휘며 가늘어진다
    const r0 = 3 + a * 1.4, w = 1.8 * (1 - a / Math.PI);
    const e = Math.abs(d - r0);
    if (a > Math.PI * 0.95 || e > w) {
      const tr = a < 0.6 && d > 2.4 && d < 6 ? (0.6 - a) : 0;   // 도는 잔상
      if (tr > 0) return [C[1], tr * 0.8];
      return;
    }
    const v = e / w;
    return [v < 0.35 ? (a < 1.2 ? WHITE : C[3]) : v < 0.7 ? C[2] : C[1], 1];
  });
}
