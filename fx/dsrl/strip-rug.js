// 칙령 융단 (발레리): 마름모 무늬를 짠 천과 놋쇠 테두리. 흰색 농담으로 그려 게임이 색을 곱한다. 가로로 이어진다.
import { WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-rug", desc: "Imperial carpet: woven lozenges and double braid borders. White, tinted by the game. Tiles across.",
  tags: ["dsrl", "strip"], size: [256, 176], origin: [128, 88], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, n, s) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v), h = (q, r) => hash(((q % n) + n) % n, r, s); return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b; };
export function draw(p) {
  p.each(-128, -88, 128, 88, (px, y, sx, sy) => {
    const x = px + 128, e = 88 - Math.abs(y + 0.5);
    const weave = 0.03 * ((x + Math.floor(y)) & 1);
    if (e < 3) return p.blendPx(sx, sy, WHITE, 0.95);
    if (e > 6 && e < 13) return p.blendPx(sx, sy, WHITE, ((x + Math.floor(e)) % 16) < 8 ? 0.55 : 0.22);
    if (e > 15 && e < 17) return p.blendPx(sx, sy, WHITE, 0.4);
    const mx = Math.abs((x % 64) - 32) / 32, my = Math.abs(((y + 88 + 1000 * 48) % 48) - 24) / 24, m = mx + my;
    const line = Math.abs(m - 1) < 0.05 ? 0.2 : Math.abs(m - 0.62) < 0.04 ? 0.13 : m < 0.24 ? 0.2 : 0;
    p.blendPx(sx, sy, WHITE, 0.09 + weave + line);
  });
}
