// 신당 문 안의 서천 가는 길: 문틀(80×74)에 꼭 맞는 네모 안에서 푸른 달빛과 금빛 구름결이 가운데로 감기고, 초승달과 꽃잎이 흘러나온다. 반복. 원점은 문지방 가운데.
import { fit, clamp, WHITE, tileFbm } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bari portal", desc: "The road to the western flower field seen through a shrine gate: blue moonlight and golden cloud bands spiral inward, a crescent and petals drift out.",
  tags: ["dsrl", "dokkaebi", "portal", "loop"],
  size: [168, 160], density: 2, origin: [84, 156], duration: 1.2, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#0a1240", "#1e3c9c", "#4c86ee", "#a8d8ff", "#ffffff"], gold: ["#d88a24", "#ffd06a", "#fff4c8"], pink: ["#ff86ac", "#ffd6e4"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), K = fit(o.pink, 2), k = t / meta.duration, T = Math.PI * 2, cy = -38;
  p.each(-41, -76, 41, 1, (x, y, sx, sy) => {
    if (Math.abs(x) > 40.5 || y < -75 || y > 0.5) return;
    const dx = x, dy = (y - cy) * 1.06, r = Math.hypot(dx, dy), a = Math.atan2(dy, dx), sp = a + 7.5 / (r * 0.12 + 1) * 1.6;
    const v = Math.sin(sp * 3 + k * T) * 0.5 + 0.5, w = Math.sin(sp * 5 - r * 0.16 + k * T * 2) * 0.5 + 0.5;
    const l = clamp(1 - r / 52), h = 0.18 + 0.62 * l ** 1.2 + 0.26 * (v - 0.5) + 0.2 * (w - 0.5) * (1 - l);
    let c = h > 0.78 ? C[4] : h > 0.58 ? C[3] : h > 0.36 ? C[2] : h > 0.16 ? C[1] : C[0];
    p.blendPx(sx, sy, c, 1);
    // 금빛 구름결 두 가닥
    const g = Math.abs(Math.sin(sp * 1 + k * T * 1 + r * 0.05)) , gw = 0.10 + 0.12 * (r / 45);
    if (r > 9 && g < gw) p.blendPx(sx, sy, g < gw * 0.35 ? G[2] : g < gw * 0.7 ? G[1] : G[0], 0.9 * clamp((r - 9) / 8));
  });
  // 가운데 초승달
  p.each(-14, cy - 14, 14, cy + 14, (x, y, sx, sy) => {
    const d = Math.hypot(x, y - cy), d2 = Math.hypot(x - 4.2, y - cy + 2.2);
    if (d < 10 && d2 > 8.6) p.blendPx(sx, sy, d > 9 ? G[1] : G[2], 1);
    else if (d < 13) p.blendPx(sx, sy, WHITE, (1 - d / 13) * 0.5);
  });
  // 밖으로 흘러나오는 꽃잎과 별빛
  for (let i = 0; i < 18; i++) {
    const s = (k + ((i * 5) % 18) / 18) % 1, a = i * 2.399 + s * 1.5, r = 8 + 40 * s, x = Math.cos(a) * r, y = cy + Math.sin(a) * r * 0.9;
    if (Math.abs(x) > 39 || y < -74 || y > -1) continue;
    const z = 0.8 + 2 * s, al = Math.sin(s * Math.PI) ** 0.6, th = a + s * 5, ca = Math.cos(th), sa = Math.sin(th);
    if (i % 3 === 2) { p.disc(x, y, 0.5 + 0.6 * s, G[2], al); continue; }
    p.poly([[x + ca * z * 1.5, y + sa * z * 1.5], [x - sa * z * 0.8, y + ca * z * 0.8], [x - ca * z, y - sa * z], [x + sa * z * 0.8, y - ca * z * 0.8]], i % 2 ? K[0] : K[1], al);
  }
}
