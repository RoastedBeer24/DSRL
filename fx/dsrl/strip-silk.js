// 비단 천의 결: 양 가장자리에 도톰한 단, 가운데로 부드러운 주름과 윤기. 흰 바탕이라 게임이 오방색을 입힌다. 가로로 끝이 이어진다.
import { clamp, hex } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-silk", desc: "A silk ribbon weave: thick hems on both edges, soft folds and sheen; white so the game tints it. Tiles along x.",
  tags: ["dsrl", "strip"], size: [128, 24], origin: [64, 12], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p) {
  const T = Math.PI * 2;
  p.each(-64, -12, 64, 12, (x, y, sx, sy) => {
    const u = (x + 64) / 128, v = (y + 0.5) / 12, av = Math.abs(v), f = u * T;
    const fold = 0.5 + 0.32 * Math.sin(f * 2 + v * 1.6) + 0.18 * Math.sin(f * 5 - v * 2.4 + 1);     // 주름
    const sheen = clamp(1 - Math.abs(v + 0.25 - 0.45 * Math.sin(f * 2 + 0.7)) * 2.6);               // 윤기
    let l = 0.52 + 0.34 * fold + 0.3 * sheen;
    if (av > 0.8) l = av > 0.93 ? 0.42 : 0.98;                                                       // 단
    else if (av > 0.7) l *= 0.74;
    if (Math.floor((x + 64) / 2 + (y + 12) / 2) % 4 === 0) l *= 0.95;                               // 올
    const c = Math.round(255 * clamp(l));
    p.blendPx(sx, sy, hex(`#${c.toString(16).padStart(2, "0").repeat(3)}`), av > 0.96 ? 0.6 : 1);
  });
}
