// 마법 왕국의 마법 고리(구역 환경): 세워 둔 고리. 금빛 두 겹 테 사이로 룬이 흐르고 속에 옅은 보랏빛 막이 일렁인다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env ring", desc: "An upright magic hoop: two gold rims with runes sliding between them, a faint violet film inside and orbiting sparks.",
  tags: ["dsrl", "env", "loop"], size: [88, 72], density: 2, origin: [44, 36], duration: 1.2, loop: true, fps: 20, bg: "dark", options: {},
};
const G = ["#8a5a1e", "#f0b83a", "#fff0b0"].map(hex), V = ["#5a2ab8", "#a06aff", "#e0c8ff"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, RX = 19, RY = 15;
  p.each(-21, -17, 21, 17, (x, y, sx, sy) => {
    const d = Math.hypot(x / RX, y / RY), a = Math.atan2(y / RY, x / RX), e = (1 - d) * 16;
    if (e < -0.4) return;
    const lit = clamp(0.5 - Math.sin(a + 0.9) * 0.6);
    if (e < 1.3 || (e > 3.9 && e < 4.7)) { p.blendPx(sx, sy, lit > 0.72 ? G[2] : lit > 0.3 ? G[1] : G[0], clamp(e + 0.6)); return; }
    if (e < 3.9) {   // 룬: 도는 쐐기와 점
      const u = ((a / TAU + ph / 12) * 12 % 1 + 1) % 1, k = Math.floor((a / TAU + ph / 12) * 12 + 24) % 3, m = (e - 2.6) / 1.2;
      const on = k === 0 ? Math.abs(u - 0.5) < 0.12 || (Math.abs(m) < 0.3 && Math.abs(u - 0.5) < 0.3) : k === 1 ? Math.abs(Math.abs(u - 0.5) - 0.16) < 0.06 : Math.hypot((u - 0.5) * 6, m) < 0.8;
      p.blendPx(sx, sy, on ? V[2] : V[0], on ? 1 : 0.55); return;
    }
    const w = 0.5 + 0.5 * Math.sin(a * 3 + d * 6 - ph * TAU * 2), q = clamp((d - 0.15) / 0.6);
    p.blendPx(sx, sy, mix(V[1], V[2], w * 0.6), 0.10 + 0.24 * q * (0.6 + 0.4 * w));
  });
  for (let i = 0; i < 6; i++) {   // 둘레를 도는 별빛
    const a = (i / 6 + ph / 6) * TAU, r = 1.09 + 0.05 * Math.sin(ph * TAU + i * 2), x = Math.cos(a) * RX * r, y = Math.sin(a) * RY * r, k = 0.55 + 0.45 * Math.sin(ph * TAU * 2 + i * 1.7);
    p.line(x - 1.8 * k, y, x + 1.8 * k, y, V[2], 0.8 * k); p.line(x, y - 1.8 * k, x, y + 1.8 * k, V[2], 0.8 * k); p.disc(x, y, 0.7, WHITE, k);
  }
}
