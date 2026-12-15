// 엘리제(플레이어) 태엽 팔 주먹: 오른쪽을 보는 놋쇠 건틀릿 (2배 밀도 32×24 → 게임에서 0.5배). 둥근 손가락 마디 넷,
// 손등 리벳 두 줄, 손목의 구리 띠와 작은 피스톤. 위가 밝은 금, 아래가 짙은 구리. 손목 뒤 배기구에서 김이 가늘게 샌다. 0.3초 반복.
import { fit, WHITE, hex } from "../../core/index.js";

export const meta = {
  name: "DSRL elisep fist", desc: "A brass gauntlet fist facing right (2x density): four rounded knuckles, riveted back plate, copper wrist band and piston, a thin steam wisp from the wrist vent.",
  tags: ["dsrl", "gear", "melee", "loop"],
  size: [32, 24], origin: [14, 12], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 2 },
};

const COPPER = hex("#c8582a"), COPPER_D = hex("#6a2a12"), STEAM = hex("#f2ece0");

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const shade = (y, h) => (y < -h * 0.45 ? C[3] : y < h * 0.25 ? C[2] : C[1]);
  // 손등 판: x -4..9, 둥근 사각
  p.each(-5, -8, 10, 8, (x, y, sx, sy) => {
    if (x < -4 || x > 9) return;
    const h = 7 - Math.max(0, x - 6) * 0.6;
    if (Math.abs(y) > h) return;
    const edge = Math.abs(y) > h - 1 || x < -3;
    p.blendPx(sx, sy, edge ? (y < 0 ? C[2] : C[0]) : shade(y, h), 1);
  });
  // 손가락 마디 넷 (x 9..15): 위에서 아래로 둥근 덩이
  for (let i = 0; i < 4; i++) {
    const cy = -5.2 + i * 3.5;
    p.each(8, cy - 2, 16, cy + 2, (x, y, sx, sy) => {
      const dx = (x - 11.5) / 4, dy = (y - cy) / 1.75;
      if (dx * dx + dy * dy > 1) return;
      const rim = dx * dx + dy * dy > 0.6;
      p.blendPx(sx, sy, rim ? (dy > 0 ? C[0] : C[2]) : dy < -0.2 && dx > -0.2 ? C[4] : dy < 0.3 ? C[3] : C[2], 1);
    });
  }
  // 엄지 (위로 감싼)
  p.each(2, -10, 9, -6, (x, y, sx, sy) => {
    const dx = (x - 5.5) / 3.5, dy = (y + 7.6) / 1.8;
    if (dx * dx + dy * dy > 1) return;
    p.blendPx(sx, sy, dx * dx + dy * dy > 0.55 ? C[1] : C[3], 1);
  });
  // 리벳 두 줄
  for (const [rx, ry] of [[-1, -4], [3, -4], [7, -4], [-1, 3], [3, 3], [7, 3]]) {
    p.blend(rx, ry, WHITE, 1); p.blend(rx + 1, ry + 1, C[0], 0.8);
  }
  // 손목 구리 띠 (x -9..-4)
  p.each(-10, -6, -4, 6, (x, y, sx, sy) => {
    if (Math.abs(y) > 5.5) return;
    const band = Math.floor(x + 10) % 3 === 0;
    p.blendPx(sx, sy, Math.abs(y) > 4.5 ? COPPER_D : band ? COPPER_D : y < -1 ? hex("#f08a4a") : COPPER, 1);
  });
  // 피스톤 막대 (손목 뒤로)
  p.each(-15, -2, -10, 2, (x, y, sx, sy) => {
    if (Math.abs(y) > 1.5) return;
    p.blendPx(sx, sy, y < 0 ? C[3] : C[1], 1);
  });
  // 배기구 김: 위로 가늘게 오르며 흩어진다 (반복)
  for (let i = 0; i < 3; i++) {
    const s = (k + i / 3) % 1;
    const x = -8 - s * 4 + Math.sin(s * 6 + i) * 1.2, y = -6 - s * 5;
    p.disc(x, y, 1 + s * 1.6, s < 0.3 ? WHITE : STEAM, 0.5 * (1 - s));
  }
  p.light(12, -4, C[3], 0.3);
}
