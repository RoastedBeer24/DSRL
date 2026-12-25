// 둥근 빛 무리: 가운데가 밝고 매끈하게 사라진다. 번짐 층에 색을 곱해 쓴다(draw.gd 의 light).
import { WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-light", desc: "A smooth round pool of light, tinted by the game.",
  tags: ["dsrl", "strip"], size: [128, 128], origin: [64, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p) {
  p.each(-64, -64, 64, 64, (x, y, sx, sy) => { const v = clamp(1 - Math.hypot(x + 0.5, y + 0.5) / 63); if (v > 0) p.blendPx(sx, sy, WHITE, v * v * (3 - 2 * v)); });
}
