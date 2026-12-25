// 불벽: 양 가장자리에서 불꽃 혀가 날름거리고 속은 흰 노랑까지 달아오른다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-fire", desc: "A wall of fire seen as a band: tongues lick along both edges, white-yellow heat inside.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#5a1206", "#b8300e", "#f0681c", "#ffb63e", "#fff0b0"] },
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
    const n = noise(x, y, 32, 14, 1) * 0.55 + noise(x, y, 16, 7, 2) * 0.3 + noise(x, y, 8, 4, 3) * 0.15;
    const edge = 0.8 + 0.16 * noise(x, v > 0 ? 7 : 60, 16, 40, 4) + 0.06 * noise(x, v > 0 ? 7 : 60, 8, 40, 5);
    if (av > edge) return;
    const heat = clamp((n - 0.28) * 1.7 + 0.3 * (1 - av), 0, 1), rim = clamp((edge - av) / 0.07, 0, 1);
    p.blendPx(sx, sy, rim < 1 ? C[3] : ramp(C, 0.12 + heat * 0.95), rim < 1 ? 0.95 : 0.92);
  });
}
