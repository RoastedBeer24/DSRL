// 차원 틈 안쪽: 소용돌이치는 성운. 사방으로 이어진다. 흰색(농담)으로 그려 게임이 세계 색을 곱한다.
import { WHITE, clamp, tileFbm, rand, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-rift", desc: "Swirling nebula inside a dimensional rift. Tiles both ways, tinted by the game.",
  tags: ["dsrl", "strip"], size: [256, 256], origin: [128, 128], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p) {
  p.each(-128, -128, 128, 128, (px, py, sx, sy) => {
    const x = (px + 128) / 32, y = (py + 128) / 32, a = tileFbm(x, y, 8, 8, 1, 3), b = tileFbm(x + 3, y + 5, 8, 8, 7, 3);
    const n = tileFbm(x + a * 1.6, y + b * 1.6, 8, 8, 4, 3), v = clamp(0.5 + n * 1.3), r = 1 - Math.abs(tileFbm(x + b * 1.4, y + a * 1.4, 8, 8, 12, 2)) * 5;
    const k = Math.round(clamp(v * 0.75 + clamp(r) * 0.35) * 9) / 9;
    p.blendPx(sx, sy, WHITE, k * k);
  });
  for (let i = 0; i < 26; i++) { const x = Math.floor(rand(i, 1) * 248) - 124, y = Math.floor(rand(i, 2) * 248) - 124; p.blend(x, y, WHITE, 1); if (i % 4 === 0) for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + a, y + b, WHITE, 0.6); }
}
