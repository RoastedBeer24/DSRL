// 셀레스 반사 화살: 방패가 막은 탄이 되돌아가는 작은 빛 화살. 오른쪽이 진행 방향.
// 또렷한 쐐기 화살촉(흰 심지 → 연금빛 → 금빛 테)과 두 줄 굵기의 빛 자루, 뒤로 진짜 알파로 매끈하게 옅어지는 꼬리.
// 망점·무작위 없음. 움직임은 밝기 맥동과 자루를 따라 흐르는 하이라이트 하나뿐이다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes bolt", desc: "A small clean arrow of reflected light: crisp wedge head, white core to gold rim, a shaft that fades smoothly behind.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 16], origin: [26, 8], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 3 },
};

// 진짜 알파로 칠한다 (망점 없음): fn 이 [색, 알파] 를 돌려주면 그 칸에 섞는다
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  const hx = -9 + k * 9;                                   // 자루를 따라 앞으로 흐르는 하이라이트
  paint(p, -13, -4, 5, 4, (x, y) => {
    const ay = Math.abs(y);                                // 가운데 두 줄: ay = 0.5, 다음 줄 1.5 ...
    // 화살촉: 칼끝 x = 4, 뒤로 갈수록 넓어지는 쐐기 (x -1 ~ 4)
    if (x > -1.5 && x < 4) {
      const half = (4 - x) * 0.62;
      if (ay < half) {
        const d = half - ay;                               // 테에서 안쪽으로
        if (ay < 1 && x < 2.6) return [WHITE, 1];
        return [d > 1 ? C[3] : x > 2.6 ? C[3] : C[2], 1];
      }
    }
    // 자루: 두 줄, 앞쪽은 밝고 뒤로 옅어진다
    if (ay < 1 && x < -1) {
      const u = (-1 - x) / 12;                             // 0(촉 쪽) → 1(끝)
      if (u > 1) return;
      const c = Math.abs(x - hx) < 1 ? WHITE : u < 0.35 ? C[3] : u < 0.7 ? C[2] : C[1];
      return [c, Math.min(1, (1 - u) * (1.5 + 0.3 * pulse))];
    }
    // 화살촉 둘레 한 칸의 옅은 테
    if (x > -2.5 && x < 5 && ay < (5 - x) * 0.62 + 0.4) return [C[1], 0.3 + 0.15 * pulse];
  });
}
