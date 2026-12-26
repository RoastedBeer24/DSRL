// 가시 장미 덩굴 벽: 검은 줄기 넷이 꼬이고 진홍 가시와 장미가 돋는다. 가로 256(=화면 128)로 끝이 이어진다.
import { fit, clamp, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-thorn", desc: "A wall of black briar stems braided together, crimson thorns, roses opening every 64px. Tiles along x.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#0e060c", "#381624", "#7a1c38", "#e03a58", "#ffc2cc"] },
};
const W = 256;
export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  const roses = [[34, 14, 15], [98, -17, 12], [160, 10, 17], [222, -12, 13]];
  p.each(-128, -48, 128, 48, (px, y, sx, sy) => {
    const x = px + 128, v = y / 48;
    let best = null;
    for (let i = 0; i < 4; i++) {
      const ph = (x / W) * TAU * 2 + (i * TAU) / 4, cy = Math.sin(ph) * 25 + Math.sin(ph * 1.5 + i) * 0, z = Math.cos(ph) + i * 0.01, r = 6.6 + z;
      const d = (y - cy) / r;
      if (Math.abs(d) < 1 && (!best || z > best.z)) best = { d, z };
      // 가시: 줄기 바깥쪽으로 16칸마다
      const k = Math.floor((x + i * 5) / 16), lx = ((x + i * 5) % 16) - 8, sd = k % 2 ? 1 : -1, h = (y - cy) * sd - r + 1;
      if (h > 0 && h < 11 && Math.abs(lx - h * 0.35) < 3.4 * (1 - h / 11)) { p.blendPx(sx, sy, h > 5.5 ? C[4] : h > 2 ? C[3] : C[2], 1); best = null; return; }
    }
    if (best) {
      const l = 0.6 - best.d * 0.5 + best.z * 0.16;
      p.blendPx(sx, sy, Math.abs(best.d) > 0.84 ? C[0] : l > 0.78 ? C[2] : l > 0.4 ? C[1] : C[0], 1);
    } else if (Math.abs(v) < 0.6) p.blendPx(sx, sy, C[0], 0.72 * clamp((0.6 - Math.abs(v)) * 6));
    for (const [rx, ry, R] of roses) {
      const dx = x - rx, dy = y - ry, r = Math.hypot(dx, dy), a = Math.atan2(dy, dx), ed = R * (0.9 + 0.1 * Math.cos(a * 5 + rx));
      if (r > ed) continue;
      const sp = (((a / TAU) * 2 + r / 4.6 + rx) % 1 + 1) % 1, l = 0.95 - r / R * 0.45 - (dy / R) * 0.22;
      p.blendPx(sx, sy, r > ed - 1.2 ? C[0] : sp < 0.24 ? C[1] : l > 0.88 ? C[4] : l > 0.5 ? C[3] : C[2], 1);
    }
  });
}
