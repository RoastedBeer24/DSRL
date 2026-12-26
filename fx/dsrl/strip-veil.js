// 오로라 장막(빙하 성채 구역 환경): 위쪽 끝이 밝은 커튼 결이 세로로 나부낀다. 초록에서 청록, 보라로 물든다. 가로로 끝이 이어진다.
import { clamp, mix, hex, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-veil", desc: "An aurora curtain: vertical folds of light, bright lower hem fading upward, green to teal to violet. Tiles along x.",
  tags: ["dsrl", "strip"], size: [512, 148], origin: [256, 74], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const C = ["#46f0a0", "#3ad0e0", "#9a7aff"].map(hex);
export function draw(p) {
  p.each(-256, -74, 256, 74, (x, y, sx, sy) => {
    const u = (x + 256) / 512, f = u * TAU;
    const hem = 48 + 12 * Math.sin(f * 2) + 7 * Math.sin(f * 5 + 1.2), h = hem - y;   // 아랫단에서 위로 h
    if (h < -5) return;
    const top = 96 + 20 * Math.sin(f * 3 + 0.8), v = clamp(h / top);
    const ray = 0.5 + 0.28 * Math.sin(f * 24 + 3 * Math.sin(f * 2)) + 0.22 * Math.sin(f * 41 + 2 * Math.sin(f * 3));
    const a = h < 0 ? (1 + h / 5) * 0.8 : (Math.pow(1 - v, 0.95) * (0.42 + 0.58 * ray) + clamp(1 - h / 7) * 0.4) * clamp((y + 74) / 14);
    p.blendPx(sx, sy, v < 0.4 ? mix(C[0], C[1], v / 0.4) : mix(C[1], C[2], (v - 0.4) / 0.6), clamp(a) * clamp((74 - y) / 8));
  });
}
