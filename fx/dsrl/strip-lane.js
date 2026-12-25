// 광선·돌진 예고 띠의 결: 쏘는 쪽(오른쪽)으로 흐르는 빛 화살촉과 가는 빛줄기. 흰 농담으로 그려 게임(draw.gd 의 lane)이 보스 색을 입힌다.
// 속이 비쳐야 하므로 옅게. 흰 심지가 꽉 찬 실제 광선(strip-beam)과 헷갈리지 않아야 한다.
import { WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-lane", desc: "Telegraph lane grain: soft glowing chevrons and thin streaks flowing right, brighter toward both rims. White, tinted by the game.",
  tags: ["dsrl", "strip", "tile"], size: [256, 64], origin: [128, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const W = 256;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 가로로 이어지는 부드러운 얼룩 (칸 크기 cx × cy, 가로 칸 수 W/cx 가 정수)
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
export function draw(p) {
  p.each(-128, -32, 128, 32, (px, py, sx, sy) => {
    const x = px + 128, v = Math.abs(py + 0.0) / 32;
    // 화살촉: 앞이 또렷하고 뒤로 길게 스러진다. 가장자리로 갈수록 뒤로 처진다
    const q = (((x + v * 34) % 128) + 128) % 128, head = clamp((128 - q) / 3), body = Math.exp(-(128 - q) / 15), thin = clamp((0.86 - v) / 0.16);
    const chev = head * body * thin * (0.75 + 0.25 * (1 - v));
    const st = clamp((noise(x, py + 40, 64, 2.5, 1) - 0.62) / 0.3) * (1 - v * 0.6), rim = Math.exp(-(((1 - v) / 0.16) ** 2));
    const a = 0.16 + 0.34 * rim + 0.85 * chev + 0.28 * st;
    p.blendPx(sx, sy, WHITE, clamp(a));
  });
}
