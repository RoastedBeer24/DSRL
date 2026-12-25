// 해일: 위가 앞. 말려드는 흰 물마루 아래로 물결이 겹겹이 밝아졌다 깊어진다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-tide", desc: "Tsunami front: curling white crest on top, layered translucent water deepening below.",
  tags: ["dsrl", "strip", "tile"], size: [256, 128], origin: [128, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#0a2250", "#155a9e", "#2fa6d8", "#9cecff", "#ffffff"] },
};
const W = 256, H = 128;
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
  p.each(-128, -64, W - 128, H - 64, (px, py, sx, sy) => {
    const x = px + 128, y = py + 64, v = (y + 0.5 - H / 2) / (H / 2), av = Math.abs(v);
    const u = (x / W) * TAU, top = 15 + 5 * Math.sin(u * 2) + 3 * Math.sin(u * 5 + 1) + 1.5 * Math.sin(u * 9 + 2), d = y - top;
    // 튀는 물방울
    if (d < -1) { const c = Math.floor(x / 8), r = hash(c, 0, 3); const q = Math.hypot(x % 8 - 4, y - (top - 3 - r * 11)); if (r > 0.45 && q < 0.7 + r * 1.1) p.blendPx(sx, sy, r > 0.75 ? WHITE : C[3], 0.9); return; }
    const foam = 5 + 5 * noise(x, 2, 16, 9, 1) + 3 * noise(x, 2, 8, 9, 2);
    if (d < foam) { const h = noise(x, y, 8, 5, 4); p.blendPx(sx, sy, h > 0.34 || d < 3 ? WHITE : C[3], 1); return; }
    const k = (d - foam) / (H - 26), fade = clamp((1 - k) * 1.35, 0, 1);
    // 아래로 겹겹이 흐르는 물결 무늬
    const w1 = Math.sin(d * 0.36 - 2.2 * Math.sin(u * 2 + d * 0.05) - 1.3 * Math.sin(u * 5)), s = noise(x, y, 32, 6, 6);
    const lit = clamp((w1 - 0.72) / 0.28, 0, 1) * (1 - k);
    p.blendPx(sx, sy, ramp([C[3], C[2], C[1], C[0], C[0]], k * 1.15 + (s - 0.5) * 0.22), fade * 0.9);
    if (lit > 0) p.blendPx(sx, sy, C[3], lit * 0.75 * fade);
    if (d < foam + 14 && noise(x, y, 8, 6, 9) > 0.7) p.blendPx(sx, sy, WHITE, 0.7);
  });
}
