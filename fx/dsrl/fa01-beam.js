// FA-01 주포 빔 몸통: 세로로 32 간격으로 이어 붙이는 조각. 기본 너비 16, 가로로 늘려 쓴다. 에너지가 위로 흐른다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 beam", desc: "One 32px-tall tile of a vertical amber beam with energy bands streaming upward; tiles top to bottom.",
  tags: ["dsrl", "beam", "loop", "tile"],
  size: [16, 32], origin: [8, 16], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 2 },
};

const H = 32;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.shade(-7.5, -15.5, 7.4, 15.4, (x, y, out) => {
    const ax = Math.abs(x);
    const v = ((y + 16) / H + k) * TAU;            // 위로 흐른다(무늬가 -y 로 움직임). 세로 한 조각에 정수 바퀴
    const edge = 6.2 + 0.5 * Math.sin(v * 2) + 0.3 * Math.sin(v * 5 + 1.7);
    if (ax > edge + 1) return;
    if (ax > edge) { out.a = 0.5; return C[0]; }
    const core = 2.5 + 0.6 * Math.sin(v * 2 + 2.4);
    if (ax < core) return Math.sin(v * 3 + ax * 1.2) > -0.5 ? WHITE : C[3];
    if (ax < core + 1.6) return C[3];
    if (ax < edge - 1.3) return Math.sin(v * 4 + ax * 1.1) > 0.6 ? C[3] : C[2];
    return C[1];
  });
}
