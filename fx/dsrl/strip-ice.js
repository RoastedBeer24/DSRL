// 얼음길(빙하 성채 구역 환경): 옆으로 뻗은 매끈한 얼음 띠. 가장자리엔 서리가 돋고 안쪽엔 미끄러진 자국과 금이 있다. 가로로 끝이 이어진다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-ice", desc: "A slick ice road: translucent blue band with frosted crystal edges, long gloss streaks and hairline cracks. Tiles along x.",
  tags: ["dsrl", "strip"], size: [512, 128], origin: [256, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const C = ["#14406e", "#3a8ed0", "#9adcff"].map(hex);
const h1 = (n) => { const s = Math.sin(n * 127.1) * 43758.5453; return s - Math.floor(s); };
export function draw(p) {
  p.each(-256, -64, 256, 64, (x, y, sx, sy) => {
    const u = (x + 256) / 512, av = Math.abs(y + 0.5), top = y < 0 ? 0 : 9;
    const q = Math.floor(u * 64), f = (u * 64) % 1, tip = 50 + 11 * h1(q + top) * (1 - Math.abs(f - 0.5) * 2) + 2 * Math.sin(u * TAU * 5 + top);   // 서리 결정
    if (av > tip) return;
    let c = mix(C[1], C[0], clamp(0.55 + 0.45 * Math.sin(u * TAU * 2 + y / 26))), a = 0.5;
    if (av > tip - 2.4) { c = WHITE; a = 0.95; } else if (av > 45) { c = mix(C[2], WHITE, 0.4); a = 0.72; }
    for (let i = 0; i < 12; i++) {   // 윤기: 비스듬히 누운 긴 빛줄
      const w = ((u - h1(i + 3) - y / 512 * 0.8) % 1 + 1) % 1, L = 0.1 + 0.12 * h1(i + 17), vy = -40 + 80 * (i + 0.5) / 12;
      if (w < L) { const k = clamp(1.8 - Math.abs(y - vy)) * Math.sin(w / L * Math.PI); if (k * 0.85 > 0.25) { c = mix(C[2], WHITE, k); a = Math.max(a, k * 0.85); } }
    }
    for (let i = 0; i < 5; i++) {   // 금
      const cx = h1(i + 50) * 512 - 256, g = cx + 9 * Math.sin(y / 9 + i * 2) + y * (h1(i + 60) - 0.5), d = Math.abs(((x - g + 768) % 512) - 256);
      if (d < 0.8 && av < 40 * h1(i + 70) + 12) { c = WHITE; a = 0.7; }
    }
    p.blendPx(sx, sy, c, a);
  });
}
