// 빛기둥의 몸: 잿빛으로 그려 두고 게임이 광선 색을 입힌다. 가장자리는 곧고 또렷하며(판정 폭), 안에 길게 흐르는 빛결이 있다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-beam", desc: "Grayscale beam body: crisp straight edges, bright rims and long streaming filaments inside, tinted in-game.",
  tags: ["dsrl", "strip", "tile"], size: [256, 64], origin: [128, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#000000", "#ffffff"] },
};
const W = 256, H = 64;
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
  p.each(-128, -32, W - 128, H - 32, (px, py, sx, sy) => {
    const x = px + 128, y = py + 32, v = (y + 0.5 - H / 2) / (H / 2), av = Math.abs(v);
    const s1 = noise(x, y, 64, 5, 1), s2 = noise(x, y, 32, 3, 2), st = clamp(s1 * 0.65 + s2 * 0.5 - 0.15, 0, 1);
    const rim = Math.exp(-(((av - 0.84) / 0.07) ** 2)), inn = Math.exp(-av * av * 2.6);
    const L = clamp(0.36 + 0.42 * inn + 0.5 * (st - 0.4) * (1 - av * 0.4) + 0.5 * rim, 0.25, 1);
    const a = av < 0.92 ? 0.8 + 0.18 * rim + 0.12 * inn : clamp((1 - av) / 0.08, 0, 1) * 0.75;
    p.blendPx(sx, sy, ramp(C, L), Math.min(1, a));
  });
}
