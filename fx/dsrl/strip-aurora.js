// 오로라 장막: 위가 밝은 주름이고 아래로 빛살이 늘어진다. 흰색으로 그려 게임이 색을 곱한다. 가로로 이어진다.
import { WHITE, clamp, tileNoise } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-aurora", desc: "Aurora curtain: a bright fold on top, vertical rays trailing down. White, tinted by the game. Tiles across.",
  tags: ["dsrl", "strip"], size: [512, 128], origin: [256, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p) {
  p.each(-256, -64, 256, 64, (px, py, sx, sy) => {
    const x = px + 256, y = (py + 64) / 128;
    const ray = 0.5 + 0.5 * (tileNoise(x / 8, 0.5, 64, 0, 1) * 0.55 + tileNoise(x / 32, 0.5, 16, 0, 2) * 0.6), len = 0.25 + 0.75 * clamp(ray);
    const fold = Math.exp(-(((y - 0.07) / 0.035) ** 2));
    const a = y < 0.07 ? fold : Math.max(fold * 0.9, clamp(1 - (y - 0.07) / len) ** 1.7 * (0.25 + 0.6 * ray));
    if (a > 0.01) p.blendPx(sx, sy, WHITE, clamp(a));
  });
}
