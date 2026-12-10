// 셀레스 버스트 '빛의 일섬': 화면을 가로지르는 칼날 띠의 한 조각. 가로 40 간격으로 이어 붙인다. 위로 쓸고 올라간다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes slash", desc: "One 40px-wide tile of a horizontal blade of light sweeping upward; tiles left to right.",
  tags: ["dsrl", "burst", "loop", "tile"],
  size: [40, 24], origin: [20, 7], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 6 },
};

const W = 40;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  p.shade(-19.5, -6.5, 19.4, 16.4, (x, y, out) => {
    const u = ((x + 20) / W) * TAU;               // 가로로 한 조각에 한 바퀴: 좌우가 이어진다
    const top = -3.2 + 0.8 * Math.sin(u * 2 + ph);
    if (y < top - 2) return;
    if (y < top) { out.a = 0.55; return C[2]; }   // 앞날의 옅은 빛
    if (y < top + 3) return WHITE;
    if (y < 1) return Math.sin(u * 3 - ph) > 0.2 ? WHITE : C[3];
    if (y < 3) return Math.sin(u * 4 + ph) > 0.5 ? C[3] : C[2];
    // 뒤로 끌리는 빛줄기: 줄마다 길이가 다르다
    const len = 6 + 5 * Math.sin(u * 3 + ph) + 3 * Math.sin(u * 7 - ph * 2);
    if (Math.sin(u * 10 + 1) < -0.35) return;     // 줄 사이를 비워 결을 만든다
    const d = (y - 3) / Math.max(1, len);
    if (d > 1) return;
    out.a = 1 - d * 0.9;
    return d < 0.3 ? C[2] : d < 0.65 ? C[1] : C[0];
  });
}
