// 지워진 갈래의 정지 구역(보스전 환경): 모서리 꺾쇠와 옅은 주사선, 가운데의 일시정지 표시. 켜진 동안 안에 든 탄이 멈춘다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env stasis", desc: "A selection box with corner brackets, scan lines, tick marks and a pause glyph in the middle.",
  tags: ["dsrl", "env", "loop"], size: [248, 200], density: 2, origin: [124, 100], duration: 1.0, loop: true, fps: 12, bg: "dark", options: {},
};
const C = ["#0e3a4a", "#2aa8c0", "#8af0ff"].map(hex), P = hex("#ff6ab0");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, W = 58, H = 46;
  p.each(-W, -H, W, H, (x, y, sx, sy) => {
    const ex = W - Math.abs(x), ey = H - Math.abs(y), sc = ((y + H) / (H * 2) - ph + 2) % 1;
    let a = 0.10 + (((y * 2) | 0) % 6 === 0 ? 0.08 : 0) + 0.22 * Math.max(0, 1 - sc * 7);
    p.blendPx(sx, sy, C[1], a);
    const cor = Math.abs(x) > W - 14 && Math.abs(y) > H - 14;
    if (Math.min(ex, ey) < (cor ? 2 : 0.6)) p.blendPx(sx, sy, cor ? C[2] : C[1], cor ? 1 : 0.55);
  });
  for (let i = -5; i <= 5; i++) { p.rect(i * 9 - 0.3, -H, 0.6, 2.6, C[2], 0.7); p.rect(i * 9 - 0.3, H - 2.6, 0.6, 2.6, C[2], 0.7); }
  const b = 0.6 + 0.4 * Math.cos(ph * TAU);
  for (const s of [-1, 1]) { p.rect(s * 5 - 2.2, -8, 4.4, 16, C[0], 0.9); p.rect(s * 5 - 1.6, -7.4, 3.2, 14.8, C[2], 0.55 + 0.4 * b); }
  for (let i = 0; i < 7; i++) { const x = (rand(i, 3) - 0.5) * W * 1.7, y = (rand(i, 4) - 0.5) * H * 1.7; p.rect(x, y, 3 + 5 * rand(i, 5), 1, i % 2 ? P : C[2], 0.55 * Math.abs(Math.sin((ph + rand(i, 6)) * Math.PI))); }
}
