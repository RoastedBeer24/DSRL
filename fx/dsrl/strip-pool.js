// 웅덩이 (보스 카드·독 웅덩이): 가장자리가 일렁이는 고인 액체. 회색 농담으로 그려 게임이 색을 곱한다.
import { clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-pool", desc: "A puddle seen from above at a slant: wobbly bright rim, deep middle, curved highlights. Grey, tinted by the game.",
  tags: ["dsrl", "strip"], size: [160, 112], origin: [80, 56], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const W = 160;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
const grey = (k) => { const g = Math.round(255 * clamp(k)); return (g << 16) | (g << 8) | g; };
export function draw(p) {
  p.each(-80, -56, 80, 56, (x, y, sx, sy) => {
    const dx = x / 74, dy = y / 51, a = Math.atan2(dy, dx), wob = 0.05 * Math.sin(a * 3 + 1) + 0.035 * Math.sin(a * 5 + 2.2) + 0.02 * Math.sin(a * 9), d = Math.hypot(dx, dy) / (0.92 + wob);
    if (d > 1) return;
    const rim = Math.exp(-(((d - 0.94) / 0.035) ** 2)), inner = Math.exp(-(((d - 0.82) / 0.05) ** 2)) * (dy < 0 ? 0.55 : 0.15);
    const w = Math.sin(y * 0.34 + 5 * noise(x + 80, y + 60, 40, 18, 3)), glint = clamp((w - 0.86) / 0.1) * clamp((0.75 - d) * 5) * (noise(x + 80, y + 60, 20, 9, 5) > 0.52 ? 1 : 0);
    p.blendPx(sx, sy, grey(0.34 + 0.12 * d + 0.7 * rim + 0.35 * inner + 0.6 * glint), clamp(0.55 + 0.45 * rim + 0.3 * glint) * clamp((1 - d) * 26));
  });
}
