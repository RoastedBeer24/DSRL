// 엘리제(플레이어) 기본 공격: 따라가는 톱니. 2배 밀도(24×24 → 게임에서 0.5배로 그린다). 톱니 여덟 개 달린 놋쇠 바퀴,
// 왼쪽 위가 밝은 금, 오른쪽 아래가 짙은 구리. 바퀴살 넷과 구리 축, 축 구멍. 테를 따라 흰 반짝임이 한 바퀴 돈다(고리 없음).
// 바퀴 자체의 회전은 게임이 돌려 그린다(돌려 그려도 톱니가 읽히게 각진 톱니). 0.3초 반복.
import { fit, WHITE, hex } from "../../core/index.js";

export const meta = {
  name: "DSRL elisep gear", desc: "A small brass cog projectile (2x density): eight square teeth, four spokes, a copper hub, a white glint running round the rim.",
  tags: ["dsrl", "projectile", "gear", "loop"],
  size: [24, 24], origin: [12, 12], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 1, teeth: 8 },
};

const COPPER = hex("#c8582a"), COPPER_D = hex("#6a2a12");

export function draw(p, t, o) {
  const C = fit(o.palette, 5), N = o.teeth, ph = (t / meta.duration) * Math.PI * 2;
  const R0 = 7.2, TH = 2.6;
  p.each(-12, -12, 12, 12, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    let u = (a / (Math.PI * 2)) * N; u -= Math.floor(u);
    const tooth = u > 0.12 && u < 0.5;                     // 각진 톱니
    const rim = R0 + (tooth ? TH : 0);
    if (d > rim) return;
    const lit = Math.cos(a + 2.36);                        // 왼쪽 위가 밝다
    // 축 구멍
    if (d < 1.4) { p.blendPx(sx, sy, C[0], 1); return; }
    // 구리 축
    if (d < 3.2) { p.blendPx(sx, sy, lit > 0.2 ? COPPER : COPPER_D, 1); return; }
    // 바퀴살 넷 사이는 비운다 (속이 보이는 바퀴)
    if (d < R0 - 1.8) {
      let v = ((a + Math.PI / 4) / (Math.PI * 2)) * 4; v -= Math.floor(v);
      if (Math.abs(v - 0.5) > 0.13) return;
      p.blendPx(sx, sy, lit > 0 ? C[3] : C[2], 1);
      return;
    }
    // 테와 톱니: 바깥 한 줄은 짙게(윤곽), 안쪽은 밝기 따라
    const edge = rim - d < 1.0;
    let c = lit > 0.45 ? C[3] : lit > -0.35 ? C[2] : C[1];
    if (edge) c = lit > 0.3 ? C[2] : C[0];
    // 흰 반짝임: 테를 따라 돈다
    const g = Math.cos(a - ph);
    if (!edge && g > 0.86) c = g > 0.95 ? WHITE : C[3];
    p.blendPx(sx, sy, c, 1);
  });
  p.light(-3, -3, C[3], 0.25);
}
