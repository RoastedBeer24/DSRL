// FA-01 충전 임박: 기체 둘레에서 빛 줄기가 안으로 모여든다. 가운데는 비워 기체가 보이게 한다.
// 고르게 둘러선 여덟 줄기(대칭, 두 무리가 반 박자 엇갈림)가 바깥에서 안쪽 고리로 빨려든다:
// 머리는 흰 점, 꼬리는 바깥쪽으로 호박색 → 주황, 진짜 알파로 옅어진다. 안쪽 고리는 은은하게 맥동한다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 charge", desc: "Eight symmetric streaks of amber light converge inward around the ship onto a softly pulsing inner ring.",
  tags: ["dsrl", "charge", "loop"],
  size: [64, 64], origin: [32, 32], density: 2, duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 5 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
const N = 8;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 4);
  // 여덟 줄기: 가로·세로·대각선 위의 한 칸 굵기 선이라 계단 없이 또렷하다
  const rays = [];
  for (let i = 0; i < N; i++) {
    const q = (k * 2 + (i % 2) * 0.5) % 1;                // 한 바퀴에 두 번, 두 무리가 반 박자 엇갈림
    const e = q * q;                                       // 점점 빨라진다
    rays.push({ r: 14 - 8 * e, len: 1 + 4 * e, q, fade: q < 0.15 ? q / 0.15 : q > 0.85 ? (1 - q) / 0.15 : 1 });
  }
  paint(p, -16, -16, 16, 16, (x, y) => {
    const dx = x + 0.5, dy = y + 0.5, ax = Math.abs(dx), ay = Math.abs(dy);   // 가운데 칸 기준 정수 거리
    const rr = Math.hypot(dx, dy);
    let i = -1, d = 0;
    if (ay === 0 && ax > 0) { i = dx > 0 ? 0 : 4; d = ax; }
    else if (ax === 0 && ay > 0) { i = dy > 0 ? 2 : 6; d = ay; }
    else if (ax === ay) { i = dx > 0 ? (dy > 0 ? 1 : 7) : (dy > 0 ? 3 : 5); d = ax * Math.SQRT2; }
    if (i >= 0) {
      const R = rays[i], u = (d - R.r) / R.len;
      if (u >= -0.35 && u <= 1) {
        const c = u < 0.25 ? (R.q > 0.45 ? WHITE : C[3]) : u < 0.6 ? C[2] : C[1];
        return [c, R.fade * (1 - Math.max(0, u) * 0.6)];
      }
    }
    // 안쪽 고리 (반지름 6): 은은하게 맥동
    if (Math.abs(rr - 6) < 0.5) return [C[2], 0.4 + 0.45 * pulse];
  });
}
