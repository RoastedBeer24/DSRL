// FA-01 버스트 빔 몸통: 폭 48 로 그린 넓은 조각. 세로로 32 간격으로 이어 붙인다. 늘리지 않고 쓴다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 beam wide", desc: "One 32px-tall tile of a wide vertical amber beam: white core, flowing bands, flickering edge; tiles top to bottom.",
  tags: ["dsrl", "beam", "burst", "loop", "tile"],
  size: [56, 32], origin: [28, 16], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 2 },
};

const H = 32;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.shade(-27.5, -15.5, 27.4, 15.4, (x, y, out) => {
    const ax = Math.abs(x), sg = x < 0 ? 1.3 : 0;   // 좌우 가장자리가 똑같이 움직이지 않게
    const v = ((y + 16) / H + k) * TAU;             // 위로 흐른다. 세로 한 조각에 정수 바퀴
    const edge = 22.5 + 1.2 * Math.sin(v * 2 + sg) + 0.8 * Math.sin(v * 5 + 1.7 + sg);
    if (ax > edge + 2.5) return;
    if (ax > edge + 1) { out.a = 0.45; return C[0]; }
    if (ax > edge) return C[0];
    if (ax > edge - 2) return C[1];
    const core = 11 + 1.2 * Math.sin(v * 2 + 2.4);
    if (ax < core) return Math.sin(v * 3 + ax * 0.5) > -0.65 ? WHITE : C[3];
    if (ax < core + 3) return C[3];
    return Math.sin(v * 4 + ax * 0.6 + sg) > 0.45 ? C[3] : C[2];
  });
}
