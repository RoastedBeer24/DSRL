// 셀레스 버스트 '빛의 일섬': 화면을 가로지르는 넓은 검기 띠의 한 조각. 가로 40 간격으로 이어 붙인다. 위로 쓸고 올라간다.
// 밝은 앞날, 흰 몸통, 뒤로 흩어지며 옅어지는 빛(망점으로 사라진다)과 반짝이.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes slash", desc: "One 40px-wide tile of a broad horizontal blade of light sweeping upward, with a dithered golden wake; tiles left to right.",
  tags: ["dsrl", "burst", "loop", "tile"],
  size: [40, 36], origin: [20, 9], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 6 },
};

const W = 40;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  p.shade(-19.5, -8.5, 19.4, 26.4, (x, y, out) => {
    const u = ((x + 20) / W) * TAU;               // 가로로 한 조각에 한 바퀴: 좌우가 이어진다
    const top = -4.5 + 1.0 * Math.sin(u + ph) + 0.5 * Math.sin(u * 3 - ph);
    if (y < top - 2) return;
    if (y < top - 1) { out.a = 0.45; return C[2]; }   // 앞날 위로 번지는 빛
    if (y < top) return C[2];
    if (y < top + 4) return WHITE;                 // 칼날
    if (y < top + 6) return Math.sin(u * 2 - ph) > 0.1 ? WHITE : C[3];
    if (y < top + 8) return C[3];
    // 뒤따르는 빛: 아래로 갈수록 망점으로 옅어진다. 끝자락은 완만하게 물결친다
    const len = 15 + 2.5 * Math.sin(u * 2 + ph) + 1.5 * Math.sin(u * 5 - ph);
    const d = (y - top - 8) / len;
    if (d > 1) return;
    out.a = (1 - d) * (1 - d) * 0.95;
    // 반짝이: 흘러내리는 밝은 점
    if (Math.sin(u * 4 + y * 1.3 + ph * 2) > 0.93 && d < 0.8) { out.a = 1; return C[3]; }
    return d < 0.25 ? C[2] : d < 0.6 ? C[1] : C[0];
  });
}
