// 눈사태의 앞머리 (로키): 위가 앞. 겹겹이 부푼 눈구름과 튀는 눈가루. 아래로 갈수록 몸(strip-snow)에 녹아든다. 가로로 이어진다.
import { fit, WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-snowhead", desc: "Avalanche front, top edge leading: layered billowing powder with blue undersides, flying flecks, dissolving downward. Tiles across.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#5f97d2", "#a4d0f2", "#dcf2ff", "#ffffff"] },
};
const W = 256;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 가로로 이어지는 부드러운 얼룩 (칸 크기 cx × cy, 가로 칸 수 W/cx 가 정수)
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
export function draw(p, t, o) {
  const C = fit(o.palette, 4), puffs = [];
  for (let l = 0; l < 3; l++) for (let i = 0; i < 12 - l * 2; i++) { const n = 12 - l * 2; puffs.push([(i + 0.7 * hash(i, l, 1)) * W / n, 34 + l * 15 - 9 * hash(i, l, 2), 13 + l * 3 + 6 * hash(i, l, 3)]); }
  p.each(-128, -48, 128, 48, (px, py, sx, sy) => {
    const x = px + 128, y = py + 48, wob = (noise(x, y, 16, 7, 4) - 0.5) * 7 + (noise(x, y, 8, 4, 6) - 0.5) * 3;
    let best = 0, deep = 0, lit = 0;
    for (const [bx, by, r] of puffs) { let dx = x - bx; if (dx > W / 2) dx -= W; if (dx < -W / 2) dx += W; const d = r + wob - Math.hypot(dx, y - by); if (d > 0) { best = d; deep = Math.max(deep, d); lit = 0.55 - (y - by) / r * 0.55 - dx / r * 0.15 + (d < 2.5 ? 0.15 : 0); } }
    if (best > 0) { p.blendPx(sx, sy, lit > 0.72 ? WHITE : lit > 0.45 ? C[2] : lit > 0.2 ? C[1] : C[0], clamp(deep / 1.5) * clamp((92 - y) / 26)); return; }
    if (y < 34) { const c = Math.floor(x / 8), r = hash(c, 1, 8), cy = 6 + 22 * hash(c, 2, 8), q = Math.hypot(x - c * 8 - 4, y - cy); if (r > 0.35 && q < 0.8 + r * 1.3) p.blendPx(sx, sy, WHITE, 0.9 * (1 - (30 - cy) / 40)); }
    else if (y > 60) p.blendPx(sx, sy, C[1], 0.5 * clamp((92 - y) / 26));
  });
}
