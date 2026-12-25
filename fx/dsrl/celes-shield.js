// 셀레스 빛의 방패: 기체 앞(위)에 뜨는 호 모양 방패. 위로 볼록하다. 회전시키지 않고 그대로 그린다.
// 바깥 테는 흰 심지 → 연금빛 → 금빛으로 또렷하게, 안쪽 막은 진짜 알파의 옅은 금빛. 양 끝은 가늘어지며 사라진다.
// 움직임: 테를 따라 왕복하는 하이라이트 하나와 막의 은은한 밝기 맥동.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes shield", desc: "An arc-shaped shield of light, convex upward: crisp bright rim, translucent golden membrane, one highlight gliding along the rim.",
  tags: ["dsrl", "shield", "loop"],
  size: [80, 36], origin: [40, 30], density: 2, duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 4 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, ph = k * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  const R = 16.7, cy = 4.7, half = Math.PI / 2 - 0.29;     // 위쪽 호, 가운데에서 좌우로 half 라디안
  const hu = 0.5 + 0.42 * Math.sin(ph);                    // 하이라이트: 좌우로 매끈하게 왕복
  paint(p, -20, -15, 20, 3, (x, y) => {
    const dx = x, dy = y - cy, d = Math.hypot(dx, dy), ang = Math.atan2(dx, -dy);   // 0 = 정수리
    if (Math.abs(ang) > half) return;
    const u = (ang + half) / (2 * half), end = Math.sin(Math.PI * u);
    const w = 0.9 + 1.9 * end;                             // 테 두께: 가운데 굵고 끝으로 가늘다
    if (d <= R && d >= R - w) {
      const v = (d - (R - w)) / w;                         // 0 안쪽 → 1 바깥
      const hl = Math.abs(u - hu) < 0.06;
      const I = (1 - Math.abs(v - 0.55) * 1.3) * (0.45 + 0.55 * end) + (hl ? 0.35 : 0);
      if (I > 0.78) return [WHITE, 1];
      if (I > 0.5) return [C[3], 1];
      if (I > 0.28) return [C[2], 1];
      return [C[1], Math.min(1, 0.4 + end)];
    }
    if (d < R - w && d > R - w - 4.5) {                    // 안쪽 막
      const v = (d - (R - w - 4.5)) / 4.5;
      return [C[2], v * v * end * (0.22 + 0.1 * pulse)];
    }
    if (d > R && d < R + 1) return [C[1], 0.3 * end];      // 바깥 한 칸의 옅은 테
  });
}
