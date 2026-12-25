// 빛기둥·벽 둘레의 번짐: 가운데가 밝고 가장자리로 갈수록 스르르 사라진다 (더하기 합성으로 쓴다)
// 띠 그림: 한 장이고 가로 32(=화면 16)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-halo", desc: "Soft gaussian falloff band for additive glow around beams.",
  tags: ["dsrl", "strip", "tile"], size: [32, 64], origin: [16, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#000000", "#ffffff"] },
};
const W = 32, H = 64;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 가로로 이어지는 부드러운 얼룩 (칸 크기 cx × cy, 가로 칸 수 W/cx 가 정수)
const noise = (x, y, cx, cy, s) => {
  const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j;
  const su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s);
  return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv;
};
const ramp = (C, k) => { const q = clamp(k, 0, 1) * (C.length - 1), i = Math.min(C.length - 2, Math.floor(q)); return mix(C[i], C[i + 1], q - i); };
export function draw(p, t, o) {
  const C = fit(o.palette, 2);
  p.each(-16, -32, W - 16, H - 32, (px, py, sx, sy) => {
    const x = px + 16, y = py + 32, v = (y + 0.5 - H / 2) / (H / 2), av = Math.abs(v);
    const g = Math.exp(-av * av * 5.2) - Math.exp(-5.2);
    if (g > 0.004) p.blendPx(sx, sy, WHITE, g);
  });
}
