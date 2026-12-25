// 눈사태의 몸 (로키): 오른쪽으로 쏟아지는 눈. 푸른 그늘 위로 뭉친 눈덩이가 길게 끌리고 흰 눈결이 흐른다. 가로로 이어진다.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-snow", desc: "Avalanche body rushing right: blue shaded depths, dragged billows of powder, bright streaks. Tiles across.",
  tags: ["dsrl", "strip", "tile"], size: [512, 192], origin: [256, 96], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#24508c", "#4d86c4", "#93c4ec", "#d6efff", "#ffffff"] },
};
const W = 512;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 가로로 이어지는 부드러운 얼룩 (칸 크기 cx × cy, 가로 칸 수 W/cx 가 정수)
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
const ramp = (C, k) => { const q = clamp(k) * (C.length - 1), i = Math.min(C.length - 2, Math.floor(q)); return mix(C[i], C[i + 1], q - i); };
export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  // 눈덩이: 앞(오른쪽)이 둥글고 뒤로 꼬리가 끌린다
  const clumps = [];
  for (let i = 0; i < 46; i++) clumps.push([hash(i, 1, 2) * W, 8 + hash(i, 2, 2) * 176, 9 + 17 * hash(i, 3, 2) ** 1.5]);
  p.each(-256, -96, 256, 96, (px, py, sx, sy) => {
    const x = px + 256, y = py + 96, v = Math.abs(py) / 96;
    const warp = (noise(x, y, 32, 14, 7) - 0.5) * 14;
    let k = 0.16 + 0.30 * noise(x, y + warp, 128, 11, 1) + 0.22 * noise(x, y + warp, 64, 5, 2) + 0.12 * v * v;
    for (const [bx, by, r] of clumps) {
      let dx = x - bx; if (dx > W / 2) dx -= W; if (dx < -W / 2) dx += W;
      const dy = y - by + (noise(x, y, 16, 8, 5) - 0.5) * 7, lx = dx > 0 ? dx : dx / 3.4, d = 1 - Math.hypot(lx, dy) / r;
      if (d > 0) k = Math.max(k, (0.42 + 0.5 * clamp(d * 1.7) - dy / r * 0.24) * clamp(d * 4) * (dx > 0 ? 1 : clamp(1 + dx / (r * 3.4)) * 0.45 + 0.55));
    }
    const st = clamp((noise(x, y, 64, 2.2, 9) - 0.68) / 0.2); k += 0.4 * st * st;
    // 네 단으로 끊어 뭉게뭉게한 결을 남긴다
    const q = Math.round(clamp(k) * 9) / 9;
    p.blendPx(sx, sy, ramp(C, q), clamp(0.62 + 0.4 * q));
  });
}
