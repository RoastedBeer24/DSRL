// 배경 구름 여섯 송이 (세로로 한 줄씩). 위가 밝고 아래로 흩어지는 뭉게구름. 회색 농담으로 그려 게임(bg.gd)이 세계 색을 곱한다.
// 탄이 잘 보이도록 농담 차이를 작게 둔다.
import { clamp, rand, mix, ease } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-clouds", desc: "Six background cloud banks: lit crowns, soft shaded undersides dissolving downward. Grey, tinted by the game.",
  tags: ["dsrl", "strip"], size: [256, 576], origin: [128, 288], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, s) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v); return (hash(i, j, s) * (1 - a) + hash(i + 1, j, s) * a) * (1 - b) + (hash(i, j + 1, s) * (1 - a) + hash(i + 1, j + 1, s) * a) * b; };
export function draw(p) {
  for (let c = 0; c < 6; c++) {
    const base = -288 + c * 96 + 62, puffs = [];
    const n = 9 + (c % 3) * 2;
    for (let i = 0; i < n; i++) { const u = (i + 0.5) / n * 2 - 1, r = (10 + 20 * (1 - u * u) * (0.55 + 0.6 * rand(i, c, 1))); puffs.push([u * (92 + 10 * (c % 2)), -r * 0.35 - 8 * (1 - u * u) * rand(i, c, 2), r]); }
    p.each(-126, base - 60, 126, base + 32, (x, y, sx, sy) => {
      const ly = y - base, wob = (nz(x / 9, y / 7, c + 3) - 0.5) * 7 + (nz(x / 4, y / 3.5, c + 9) - 0.5) * 3;
      let best = -1, lit = 0;
      for (const [bx, by, r] of puffs) { const dx = (x - bx) * 0.72, dy = (ly - by) * (ly > by ? 1.5 : 1), d = r + wob - Math.hypot(dx, dy); if (d > best) { best = d; lit = clamp(0.5 - (ly - by) / r * 0.55 - (x - bx) / r * 0.18); } }
      if (best <= 0) return;
      const fade = clamp(1 - (ly - 2) / 20) * clamp((122 - Math.abs(x)) / 26), v = lit > 0.86 && best < 9 ? 1 : lit > 0.6 ? 0.88 : lit > 0.36 ? 0.78 : 0.68, g = Math.round(255 * v);
      p.blendPx(sx, sy, (g << 16) | (g << 8) | g, clamp(best / 2.5) * fade);
    });
  }
}
