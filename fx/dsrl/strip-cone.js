// 조명 기둥: 왼쪽(등)에서 오른쪽(바닥)으로 사라지는 빛. 속에 떠다니는 먼지결이 있다. 사다리꼴에 입힌다(draw.gd 의 cone).
import { WHITE, clamp, tileFbm } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-cone", desc: "A spotlight shaft fading along its length, soft on both rims, with faint dust streaks.",
  tags: ["dsrl", "strip"], size: [256, 64], origin: [128, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p) {
  p.each(-128, -32, 128, 32, (x, y, sx, sy) => {
    const u = (x + 128) / 256, v = Math.abs(y + 0.5) / 32, n = tileFbm(x / 40, y / 5, 0, 0, 3, 2);
    p.blendPx(sx, sy, WHITE, clamp((1 - v * v) ** 1.4 * (1 - u) ** 0.8 * (0.8 + 0.35 * n) * clamp(u * 12 + 0.4)));
  });
}
