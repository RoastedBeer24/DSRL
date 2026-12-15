// 엘리제(플레이어) 시곗바늘 칼날: 멈춘 시간 속에 꽂아 두었다가 시간이 흐르면 날아드는 금빛 바늘. 오른쪽이 끝.
// 2배 밀도(56×16 → 게임에서 0.5배). 뒤쪽 균형추 고리, 가는 대, 끝 가까이 달 모양 고리(브레게 바늘), 마름모 칼끝.
// 윗날은 흰 금, 아랫날은 짙은 금으로 각을 세우고, 흰 반짝임이 뿌리에서 끝으로 훑는다. 0.5초 반복.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL elisep hand", desc: "A golden clock-hand blade facing right (2x density): counterweight ring at the back, thin shaft, a moon ring near the tip, a diamond point; a white glint sweeps along it.",
  tags: ["dsrl", "projectile", "clock", "loop"],
  size: [56, 16], origin: [30, 8], duration: 0.5, loop: true, fps: 16, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const gx = -30 + k * 80;                                 // 반짝임 자리
  const col = (x, y, top) => {
    if (Math.abs(x - gx) < 2.5) return WHITE;
    return top ? C[3] : C[1];
  };
  const ringAt = (cx, cy, r, w) => p.each(cx - r - w, cy - r - w, cx + r + w, cy + r + w, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x - cx, y - cy) - r);
    if (d < w) p.blendPx(sx, sy, d > w * 0.5 ? (y < cy ? C[2] : C[0]) : col(x, y, y < cy), 1);
  });
  // 균형추 고리 (뒤)
  ringAt(-22, 0, 3.6, 1.6);
  p.disc(-22, 0, 1.2, C[2], 1);
  // 대: 뒤가 조금 굵고 끝으로 가늘다
  p.each(-19, -3, 13, 3, (x, y, sx, sy) => {
    const h = 1.8 - (x + 19) * 0.025;
    if (Math.abs(y) > h) return;
    p.blendPx(sx, sy, Math.abs(y) > h - 0.6 ? (y < 0 ? C[2] : C[0]) : col(x, y, y < 0), 1);
  });
  // 달 고리 (끝 가까이)
  ringAt(12, 0, 3.4, 1.4);
  // 마름모 칼끝
  p.each(15, -5, 26, 5, (x, y, sx, sy) => {
    const u = (x - 15) / 11, h = 4.2 * (u < 0.3 ? u / 0.3 : 1 - (u - 0.3) / 0.7);
    if (Math.abs(y) > h) return;
    const edge = Math.abs(y) > h - 0.8;
    p.blendPx(sx, sy, edge ? (y < 0 ? C[3] : C[0]) : y < 0 ? (Math.abs(x - gx) < 2.5 ? WHITE : C[4]) : C[2], 1);
  });
  p.light(24, 0, C[3], 0.35);
}
