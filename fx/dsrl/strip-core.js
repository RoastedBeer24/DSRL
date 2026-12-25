// 빛기둥의 흰 심지: 가운데 곧은 심 둘레로 불꽃 같은 결이 길게 찢어지며 흐른다. 몸과 다른 빠르기로 흘려 살아 있게 보인다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-core", desc: "White-hot beam core with long tearing filaments that stream along the beam.",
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
    const wv = 0.05 * Math.sin((x / W) * TAU * 2) + 0.035 * Math.sin((x / W) * TAU * 5 + 1.3);
    const q = Math.abs(v - wv * 0.4), s = noise(x, y, 64, 4, 5) * 0.6 + noise(x, y, 32, 3, 6) * 0.4;
    const core = clamp((0.34 + 0.16 * noise(x, 3, 32, 9, 8) - q) / 0.14, 0, 1);
    const fil = clamp((s - 0.56 - q * 0.22) / 0.16, 0, 1) * clamp((0.82 - q) / 0.2, 0, 1) * 0.75;
    const a = Math.max(core, fil);
    if (a > 0.02) p.blendPx(sx, sy, WHITE, a);
  });
}
