// 판결의 햇빛: 금빛 빛발이 결을 이뤄 내리꽂힌다. 속은 비치고 가장자리가 또렷하다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-sun", desc: "Judgement sunlight: translucent golden shafts, crisp luminous rims.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#8a5a10", "#d89a26", "#ffd766", "#fff2bc", "#ffffff"] },
};
const W = 256, H = 96;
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
  p.each(-128, -48, W - 128, H - 48, (px, py, sx, sy) => {
    const x = px + 128, y = py + 48, v = (y + 0.5 - H / 2) / (H / 2), av = Math.abs(v);
    const s = noise(x, y, 128, 7, 1) * 0.65 + noise(x, y, 64, 4, 2) * 0.35, rim = Math.exp(-(((av - 0.93) / 0.045) ** 2));
    if (av > 0.985) return;
    const L = clamp((s - 0.32) * 1.5, 0, 1);
    p.blendPx(sx, sy, ramp(C, 0.2 + 0.55 * L + 0.6 * rim), clamp(0.55 + 0.35 * L + 0.4 * rim, 0, 1));
    if (hash(x >> 1, y >> 1, 9) > 0.996) p.blendPx(sx, sy, C[4], 0.9);
  });
}
