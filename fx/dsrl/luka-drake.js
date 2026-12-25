// 루카의 새끼 용: 어깨 위에서 날갯짓하며 떠 있는 작은 붉은 용. 위를 보는 뒷모습(플레이어와 같은 방향).
// 둥근 몸통과 머리, 작은 뿔 둘, 아래로 늘어진 꼬리, 양옆 날개가 위아래로 퍼덕인다. 배는 밝은 살구색.
import { fit } from "../../core/index.js";

export const meta = {
  name: "DSRL luka drake", desc: "A tiny red baby dragon seen from behind, flapping its wings, horns up and a curled tail.",
  tags: ["dsrl", "creature", "loop"],
  size: [40, 32], origin: [20, 16], density: 2, duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a0a14", "#a02a2a", "#e0503a", "#ffb070", "#ffe8b0"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const flap = Math.sin(ph);            // 1 날개 위, -1 아래
  paint(p, -10, -8, 10, 8, (x, y) => {
    const ax = Math.abs(x);
    // 머리
    const hd = Math.hypot(x / 2.4, (y + 4.2) / 2.2);
    if (hd <= 1) return [hd < 0.55 && x < 0.5 && y < -4 ? C[3] : C[2], 1];
    // 뿔
    if ((Math.floor(ax) === 1) && y < -5.5 && y > -7.6) return [C[4], 1];
    // 몸통
    const bd = Math.hypot(x / 2.6, (y - 0.6) / 3.2);
    if (bd <= 1) return [bd < 0.5 && x < 0.6 ? C[3] : bd < 0.85 ? C[2] : C[1], 1];
    // 꼬리: 아래로 늘어졌다 옆으로 말린다
    const ty = y - 3.6;
    if (ty > 0 && ty < 4.2) {
      const cx = Math.sin(ty * 0.9 + ph) * 1.2 * (ty / 4.2);
      if (Math.abs(x - cx) < 0.9 - ty * 0.12) return [ty > 3.2 ? C[3] : C[1], 1];
    }
    // 날개: 어깨(±2.2, -1)에서 바깥으로. 끝이 퍼덕임에 따라 오르내린다
    if (ax > 2.2 && ax < 9.2) {
      const u = (ax - 2.2) / 7.0;                     // 0 어깨 → 1 끝
      const top = -1.4 - flap * 2.6 * u - 1.4 * u;     // 날개 윗선
      const bot = top + 4.2 * (1 - u * 0.75) + 0.6;    // 날개 아랫선 (끝으로 갈수록 좁다)
      if (y >= top && y <= bot) {
        if (y - top < 1.0) return [C[1], 1];           // 날개 뼈
        // 날개막: 뼈 사이로 밝은 막, 아래 가장자리는 어둡게
        if (bot - y < 0.9) return [C[1], 0.9];
        return [Math.floor(ax) % 3 === 0 ? C[2] : C[3], 0.9];
      }
    }
  });
}
