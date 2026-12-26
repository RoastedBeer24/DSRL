// 보리수 잎 표식: 은빛 잎이 등에 내려앉고, 둘레의 가시 고리가 조여 들며 붉게 물든다. 1.0초. 다 조인 순간 벤다.
import { fit, ease, clamp, mix, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild mark", desc: "A silver linden leaf brands the target; a thorned ring tightens around it and bleeds crimson.",
  tags: ["dsrl", "dragon", "telegraph", "one-shot"], size: [144, 144], density: 2, origin: [72, 72], duration: 1.0, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#3a0a18", "#c02040", "#ff5a70", "#e8f0f2", "#ffffff"] },
};
const leaf = (x, y) => { // 하트 모양 잎. 끝이 아래
  const a = Math.atan2(x, -y + 1.5), r = Math.hypot(x, -y + 1.5), n = 0.02 * Math.sin(a * 22);
  const e = 9.2 * (0.80 + 0.30 * Math.cos(Math.abs(a) - 0.75) - 0.34 * Math.exp(-(a * a) / 0.10) + (Math.abs(a) > 2.2 ? (Math.abs(a) - 2.2) * 0.42 : 0) + n);
  return r - e;
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = clamp(t / 0.95), inn = ease.outCubic(clamp(k / 0.2)), R = 32 - 16 * ease.inOutCubic(k), out = clamp((k - 0.94) / 0.06);
  if (t > 0.97) return;
  const red = clamp((k - 0.35) / 0.6), rot = k * 1.7, sc = 1.7 - 0.7 * inn;
  p.each(-35, -35, 35, 35, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x) + rot, q = ((a / TAU) * 10 % 1 + 1) % 1 - 0.5;
    const d = Math.abs(r - R), th = R - r;                                            // 안으로 돋은 가시
    if (d < 0.8) p.blendPx(sx, sy, mix(C[3], C[2], red), inn * 0.95);
    else if (th > 0 && th < 5.5 && Math.abs(q) * R * 0.62 < 1.9 * (1 - th / 5.5)) p.blendPx(sx, sy, th > 3 ? C[4] : C[2], inn);
    else if (r < R) p.blendPx(sx, sy, C[1], 0.05 + 0.16 * red * (r / R) ** 2);
    const e = leaf(x / sc, y / sc);
    if (e < 0) {
      const X = x / sc, Y = y / sc, vein = Math.abs(X) < 0.45 && Y > -6 || Math.abs(Math.abs(X) * 0.75 + ((Y + 40) % 4.2) - 3) < 0.36;
      p.blendPx(sx, sy, e > -0.8 ? mix(C[4], C[2], red) : vein ? mix(C[3], C[0], 0.35 + 0.4 * red) : mix(C[3], C[1], red * 0.85), inn * (0.92 - out * 0.4));
    } else if (e < 2.4) p.blendPx(sx, sy, mix(C[3], C[2], red), (1 - e / 2.4) ** 2 * 0.4 * inn);
  });
}
