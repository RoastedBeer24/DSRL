// 이그나(플레이어) 운석이 떨어진 자리(한 번): 흰 섬광 → 불덩이가 부풀었다가 식으며(흰 → 노랑 → 주황 → 진홍) 터지고,
// 충격파 고리가 퍼지며 바위 파편과 녹은 덩어리가 튀고, 검붉은 연기가 피어오르며 사라진다. 0.55초.
import { fit, WHITE, clamp, ease, hex, Rng, tileNoise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna meteor blast", desc: "A meteor impact: white flash, a fireball swells and cools white to yellow, orange and crimson, a shockwave ring spreads, rock chips and molten blobs fly out, dark red smoke rises and fades.",
  tags: ["dsrl", "fire", "dragon", "explosion", "impact", "one-shot"],
  size: [152, 152], density: 2, origin: [76, 80], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], smoke: "#2a1416", rock: "#3a1410", seed: 9 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), u = t / meta.duration, R = new Rng(o.seed), SM = hex(o.smoke), ROCK = hex(o.rock);
  // 섬광
  const f = 1 - clamp(t / 0.07);
  if (f > 0) { p.disc(0, 0, 8 + 8 * f, C[5], 0.7 * f); p.disc(0, 0, 4 + 6 * f, WHITE, f); }
  // 연기: 불덩이 뒤로 피어오른다
  const sm = clamp((u - 0.25) / 0.3) * (1 - clamp((u - 0.7) / 0.3));
  if (sm > 0) p.each(-26, -34, 26, 14, (x, y, sx, sy) => {
    const r = Math.hypot(x, (y + 10 * u) * 1.1);
    const n = tileNoise(x * 0.12, y * 0.12 + t * 3, 0, 0, 5);
    if (r > 16 + 10 * u + n * 6) return;
    p.blendPx(sx, sy, SM, 0.55 * sm);
  });
  // 불덩이
  const Rf = 4 + 17 * ease.outCubic(clamp(u / 0.35)), cool = clamp(u / 0.8);
  if (u < 0.85) p.each(-24, -26, 24, 22, (x, y, sx, sy) => {
    const r = Math.hypot(x, y + 3 * u);
    const n = tileNoise(x * 0.2, y * 0.2 - t * 8, 0, 0, 13);
    const rr = Rf * (1 + n * 0.25);
    if (r > rr) return;
    const q = r / rr, heat = (1 - q) * (1.15 - cool) + n * 0.15 - cool * 0.3;
    if (heat < -0.05 && n < 0) return;
    const c = heat > 0.8 ? WHITE : heat > 0.6 ? C[5] : heat > 0.42 ? C[4] : heat > 0.24 ? C[3] : heat > 0.05 ? C[2] : C[1];
    p.blendPx(sx, sy, c, clamp(0.95 - cool * 0.5 + heat * 0.3, 0.2, 1));
  });
  // 충격파
  const rr = 6 + 30 * ease.outCubic(clamp(u / 0.5)), ra = 1 - clamp((u - 0.1) / 0.45);
  if (ra > 0) { p.ring(0, 0, rr, 2.4, C[3], 0.8 * ra); p.ring(0, 0, rr - 1, 1.2, C[5], 0.85 * ra); p.glowRing(0, 0, rr, 4, C[3], 0.3 * ra); }
  // 파편: 바위 조각(어두움)과 녹은 덩어리(밝음)
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(18, 34), hot = i % 3 === 0;
    const s = ease.outQuad(clamp(u / 0.8)), x = Math.cos(a) * sp * s, y = Math.sin(a) * sp * s + 14 * u * u;
    const al = 1 - clamp((u - 0.55) / 0.4);
    if (al <= 0) continue;
    if (hot) { p.disc(x, y, 1.2, C[4], al); p.blend(x, y, WHITE, al); }
    else { p.rect(x - 1, y - 1, 2, 2, ROCK, al); p.blend(x, y - 1, C[3], al * 0.8); }
  }
  p.glow(0, 0, 26 * (1 - u * 0.5), C[3], 0.6 * (1 - u));
}
