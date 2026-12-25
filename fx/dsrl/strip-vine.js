// 덩굴 벽: 굵은 줄기 셋이 서로 꼬이고, 바깥으로 가시와 잎이 돋는다
// 띠 그림: 한 장이고 가로 256(=화면 128)로 끝이 이어진다. 게임(draw.gd 의 strip)이 가로로 흘려 움직임을 만든다. 2배 밀도.
import { fit, WHITE, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-vine", desc: "A wall of braided vines: three thick stems twisting over each other with leaves and thorns.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#12280f", "#24501f", "#3f8a34", "#86d060", "#dcffb0"] },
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
    let best = null;
    if (av < 0.8) p.blendPx(sx, sy, C[0], 0.9);
    for (let i = 0; i < 5; i++) {
      const ph = (x / W) * TAU * 2 + (i * TAU) / 5, cy = Math.sin(ph) * 0.62, z = Math.cos(ph) + i * 0.01, r = 0.24 + 0.03 * z;
      const d = (v - cy) / r;
      if (Math.abs(d) < 1 && (!best || z > best.z)) best = { z, d, i };
    }
    // 가시와 잎: 32칸마다 하나씩, 위아래 번갈아
    const cell = Math.floor(x / 32), lx = (x % 32) - 16, sd = cell % 2 ? 1 : -1, e = v * sd;
    const leaf = Math.hypot((lx + (e - 0.86) * 30) / 9, (e - 0.86) / 0.13);
    if (leaf < 1) { p.blendPx(sx, sy, Math.abs(lx + (e - 0.86) * 60) < 1.6 ? C[1] : lx < 0 ? C[3] : C[2], 1); return; }
    const th = -v * sd - 0.78; if (th > 0 && th < 0.2 && Math.abs(lx - 4) < 4 * (1 - th / 0.2)) { p.blendPx(sx, sy, C[4], 1); return; }
    if (best) {
      const l = clamp(0.62 - best.d * 0.5 + best.z * 0.12 + (noise(x, y, 16, 3, best.i) - 0.5) * 0.35, 0, 1);
      p.blendPx(sx, sy, Math.abs(best.d) > 0.86 ? C[0] : ramp(C.slice(0, 4), l), 1);
      if (best.d > -0.62 && best.d < -0.44 && noise(x, 1, 16, 9, best.i + 9) > 0.45) p.blendPx(sx, sy, C[4], 0.8);
    }
  });
}
