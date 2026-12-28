// 폭주 마법진(마법 왕국 구역 환경): 금이 간 붉은 보랏빛 진. 여섯 꼭짓점에서 불티가 새어 나온다. 이득이 되는 마법 고리(연보라)와 색을 갈랐다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env rune", desc: "A runaway magic circle: cracked crimson-magenta double ring with a hexagram, sparks leaking from six tips.",
  tags: ["dsrl", "env", "loop"], size: [120, 120], density: 2, origin: [60, 60], duration: 0.8, loop: true, fps: 15, bg: "dark", options: {},
};
const C = ["#5a0a3a", "#d82a78", "#ff7ab0", "#ffe0ee"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, fl = 0.75 + 0.25 * Math.sin(ph * TAU * 2);
  p.each(-29, -29, 29, 29, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    if (d > 28) return;
    let k = 0.16 * (1 - d / 30), c = C[0];
    const gap = Math.sin(a * 7 + 1) > 0.9;   // 끊어진 자리
    const e1 = clamp(1.25 - Math.abs(d - 23.4) * 1.3), e2 = clamp(1.2 - Math.abs(d - 17.6) * 1.7);
    if (!gap && e1 > k) { k = e1; c = mix(C[1], C[2], e1); }
    if (e2 * 0.85 > k) { k = e2 * 0.85; c = C[1]; }
    if (d > 18.6 && d < 22.4) { const q = Math.floor((a + Math.PI) / TAU * 24), r = Math.sin(q * 91.7 + Math.floor((d - 18.6) / 1.3) * 37.1 + Math.floor(((a + Math.PI) / TAU * 24 % 1) * 3) * 13); if (r > 0.25) { k = 0.75; c = C[2]; } }
    p.blendPx(sx, sy, c, k);
  });
  for (let i = 0; i < 6; i++) {
    const a = i * TAU / 6, b = a + TAU / 3, x = Math.cos(a) * 17.4, y = Math.sin(a) * 17.4;
    p.line(x, y, Math.cos(b) * 17.4, Math.sin(b) * 17.4, C[2], 0.85);
    p.disc(Math.cos(a) * 23.4, Math.sin(a) * 23.4, 2.2, C[1], 1); p.disc(Math.cos(a) * 23.4, Math.sin(a) * 23.4, 1.1 + 0.3 * fl, WHITE, 1);
    const u = (ph + i * 0.37) % 1, s = 24.5 + u * 5;
    p.disc(Math.cos(a + 0.12 * Math.sin(u * 6)) * s, Math.sin(a + 0.12 * Math.sin(u * 6)) * s, 1.1 * (1 - u) + 0.2, C[3], 1 - u);
  }
  p.disc(0, 0, 6.4 * fl, C[1], 0.55); p.disc(0, 0, 4 * fl, C[2], 0.9); p.disc(0, 0, 2.1, WHITE, 1);
}
