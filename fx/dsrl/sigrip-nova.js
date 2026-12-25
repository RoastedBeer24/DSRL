// 시그리 버스트 충격(한 번): 오로라 창이 하늘 끝에 닿아 터진다. 흰 섬광, 여덟 갈래 빛살(발할라의 별),
// 오로라빛 고리 두 겹이 퍼지고, 얼음 결정 조각이 사방으로 흩어진다. 0.7초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri valhalla nova", desc: "The aurora lance bursting at the top of the sky: a white flash, an eight-point star of light rays, two aurora rings spreading, ice crystal shards scattering everywhere.",
  tags: ["dsrl", "ice", "aurora", "holy", "explosion", "one-shot"],
  size: [224, 224], density: 2, origin: [112, 112], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], aurora: ["#5affc0", "#40e0d0", "#b080ff"], seed: 3 },
};

// 진짜 반투명 선·고리 (알파 있는 p.line·p.arc 는 망점이 된다)
function bline(p, x0, y0, x1, y1, c, a) {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
}
function bring(p, r, w, col, a) {
  const n = Math.ceil(r * 7);
  for (let i = 0; i < n; i++) {
    const g = (i / n) * Math.PI * 2;
    for (let k = -w / 2; k <= w / 2; k += 0.7) p.blend(Math.cos(g) * (r + k), Math.sin(g) * (r + k), typeof col === "function" ? col(g) : col, a);
  }
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, u = t / D;
  if (u >= 0.97) return;
  const AU = o.aurora.map(hex), R = new Rng(o.seed);
  // 섬광
  const f = 1 - clamp(t / 0.1);
  if (f > 0) { p.disc(0, 0, 5 + 12 * f, WHITE, f); p.disc(0, 0, 12 + 10 * f, C[3], 0.25 * f); }
  // 빛살: 길쭉한 마름모 여덟 (네 개는 길게)
  const rs = ease.outExpo(clamp(t / 0.18)), ra = 1 - clamp((t - 0.12) / 0.35);
  if (ra > 0) {
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2, L = (i % 2 ? 26 : 46) * rs * (0.4 + 0.6 * ra), w = (i % 2 ? 2.2 : 3.4) * ra;
      const ca = Math.cos(a), sa = Math.sin(a);
      p.poly([[ca * L, sa * L], [-sa * w, ca * w], [-ca * 4, -sa * 4], [sa * w, -ca * w]], C[3], 1);
      bline(p, 0, 0, ca * L * 0.9, sa * L * 0.9, WHITE, ra);
    }
  }
  // 오로라 고리 두 겹
  for (let j = 0; j < 2; j++) {
    const s = clamp((t - j * 0.08) / 0.45);
    if (s <= 0 || s >= 1) continue;
    const r = 8 + 44 * ease.outCubic(s), w = 3 * (1 - s) + 0.8;
    bring(p, r, w, (g) => AU[Math.floor(((g + Math.PI) / (Math.PI * 2)) * 6 + j) % 3], 0.85 * (1 - s));
    bring(p, r - w, 0.6, WHITE, 0.6 * (1 - s));
  }
  // 결정 조각
  for (let i = 0; i < 16; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(28, 50), L = R.range(2.5, 5);
    const k = ease.outCubic(clamp(u * 1.15)), d = 6 + sp * k;
    const fade = 1 - clamp((u - 0.4) / 0.55);
    if (fade <= 0) continue;
    const x = Math.cos(a) * d, y = Math.sin(a) * d + 6 * u * u;
    const ca = Math.cos(a + u * 6), sa = Math.sin(a + u * 6);
    p.poly([[x + ca * L, y + sa * L], [x - sa * 1.3, y + ca * 1.3], [x - ca * L, y - sa * L], [x + sa * 1.3, y - ca * 1.3]], i % 4 === 0 ? AU[i % 3] : C[3], fade);
    p.blend(x, y, WHITE, fade);
  }
}
