// 빛 구슬 (보스 카드): 왼쪽 칸은 색을 입힐 몸(회색 농담), 오른쪽 칸은 흰 심지. relics.gd 의 _draw_orb 가 겹쳐 그린다.
import { WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-orb", desc: "Light orb in two cells: tintable body with a bright lower rim, and its white core.",
  tags: ["dsrl", "strip"], size: [64, 32], origin: [32, 16], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const W = 64;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
const grey = (k) => { const g = Math.round(255 * clamp(k)); return (g << 16) | (g << 8) | g; };
export function draw(p) {
  p.each(-32, -16, 32, 16, (x, y, sx, sy) => {
    if (x < 0) { const d = Math.hypot(x + 16, y) / 14.5; if (d < 1) p.blendPx(sx, sy, grey(0.7 + 0.3 * d + 0.25 * clamp((y / 14 + d) - 0.9)), clamp((1 - d) * 7)); return; }
    const d = Math.hypot(x - 16 + 1.5, y + 1.5) / 9; if (d < 1) p.blendPx(sx, sy, WHITE, clamp((1 - d) * 1.9));
  });
}
