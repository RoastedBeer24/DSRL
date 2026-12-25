// 용암 못: 위가 겉면. 끓는 금빛 테두리, 갈라진 검은 껍질 사이로 빛이 샌다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-lava", desc: "Molten lava pool: boiling golden surface, dark crust plates with glowing cracks.",
  tags: ["dsrl", "strip", "tile"], size: [256, 192], origin: [128, 96], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#2a0705", "#6a140a", "#c8380e", "#ff8a22", "#ffe27a"] },
};
const W = 256, H = 192;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 가로로 이어지는 부드러운 얼룩 (칸 크기 cx × cy, 가로 칸 수 W/cx 가 정수)
const noise = (x, y, cx, cy, s) => {
  const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j;
  const su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s);
  return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv;
};
const ramp = (C, k) => { const q = clamp(k, 0, 1) * (C.length - 1), i = Math.min(C.length - 2, Math.floor(q)); return mix(C[i], C[i + 1], q - i); };
export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  p.each(-128, -96, W - 128, H - 96, (px, py, sx, sy) => {
    const x = px + 128, y = py + 96, v = (y + 0.5 - H / 2) / (H / 2), av = Math.abs(v);
    const u = (x / W) * TAU, top = 7 + 3 * Math.sin(u * 2 + 0.5) + 2 * Math.sin(u * 5), d = y - top;
    if (d < 0) return;
    if (d < 2.5) { p.blendPx(sx, sy, C[4], 1); return; }
    if (d < 5) { p.blendPx(sx, sy, C[3], 1); return; }
    // 껍질 판: 보로노이 금
    let a = 9e9, b = 9e9; const gx = x / 32, gy = (d + 8) / 22, ci = Math.floor(gx), cj = Math.floor(gy), n = W / 32;
    for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) {
      const I = (((ci + i) % n) + n) % n, X = ci + i + 0.15 + 0.7 * hash(I, cj + j, 1), Y = cj + j + 0.15 + 0.7 * hash(I, cj + j, 2), q = Math.hypot(gx - X, (gy - Y) * 0.8);
      if (q < a) { b = a; a = q; } else if (q < b) b = q;
    }
    const gap = b - a, dep = clamp(d / 170, 0, 1), wide = 0.09 + 0.2 * clamp(1 - d / 40, 0, 1);
    const hot = clamp(1 - gap / wide, 0, 1), warm = clamp(1 - gap / (wide * 2.6), 0, 1);
    const crust = ramp([C[1], C[0]], dep * 0.8 + noise(x, y, 8, 5, 5) * 0.4);
    p.blendPx(sx, sy, crust, 0.97);
    if (warm > 0) p.blendPx(sx, sy, C[2], warm * (0.7 - 0.45 * dep));
    if (hot > 0) p.blendPx(sx, sy, ramp([C[2], C[3], C[4]], hot * (1.1 - 0.75 * dep)), hot * (1 - 0.45 * dep));
  });
}
