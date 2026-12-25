// 벼락 줄기: 가로로 이어지는 들쭉날쭉한 번개. 흰 심지와 회색 겉빛 (게임이 색을 곱한다).
import { WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-bolt", desc: "A jagged lightning strand with little forks. Tiles across; grey sheath, white core.",
  tags: ["dsrl", "strip", "tile"], size: [256, 48], origin: [128, 24], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const W = 256;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
const grey = (k) => { const g = Math.round(255 * clamp(k)); return (g << 16) | (g << 8) | g; };
const seg = (x, y, a, b) => { const dx = b[0] - a[0], dy = b[1] - a[1], u = clamp(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy)); return Math.hypot(a[0] + dx * u - x, a[1] + dy * u - y); };
export function draw(p) {
  const P = []; for (let i = 0; i <= 16; i++) P.push([i * 16 - 128, (hash(i % 16, 1, 4) - 0.5) * 26 * (i % 2 ? 1 : 0.6)]);
  const F = [2, 6, 9, 13].map((i, n) => [P[i], [P[i][0] + 13, P[i][1] + (n % 2 ? 13 : -13)]]);
  p.each(-128, -24, 128, 24, (x, y, sx, sy) => {
    let d = 99; for (let i = 0; i < 16; i++) d = Math.min(d, seg(x, y, P[i], P[i + 1]));
    let f = 99; for (const [a, b] of F) f = Math.min(f, seg(x, y, a, b) + clamp((x - a[0]) / 13) * 1.2);
    const k = clamp(1.9 - d), g = Math.max(clamp(1 - d / 5) * 0.55, clamp(1.6 - f) * 0.8);
    if (g > 0.01) p.blendPx(sx, sy, grey(0.85), g);
    if (k > 0) p.blendPx(sx, sy, WHITE, k);
  });
}
