// 방울 소리: 겹겹이 번지는 소리 고리. 가장자리에 잔물결과 방울 불티가 매달려 함께 퍼진다. 0.45초. 흰 바탕이라 게임이 금빛이나 천의 빛깔을 입힌다. 끝 반지름 60.
import { clamp, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL bari chime", desc: "Shaman-bell sound rings: a rippling double ring rolls outward carrying sparks shaped like tiny bells. White, tinted by the game.",
  tags: ["dsrl", "dokkaebi", "sound", "ring", "one-shot"],
  size: [268, 268], density: 2, origin: [134, 134], duration: 0.45, loop: false, fps: 24, bg: "dark", options: { seed: 6 },
};
export function draw(p, t, o) {
  p = hd(p);
  const k = clamp(t / meta.duration), R0 = 60 * (0.35 + 0.65 * ease.outQuad(k)), f = 1 - k, T = Math.PI * 2;
  p.each(-66, -66, 66, 66, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x), rip = 1.5 * Math.sin(a * 16 + k * 9) * f;
    const e = r - R0 - rip, w = 0.7 + 1.5 * f;
    if (Math.abs(e) < w) p.blendPx(sx, sy, WHITE, (1 - Math.abs(e) / w * 0.4) * Math.min(1, f * 1.8));
    else if (e < 0 && e > -11) p.blendPx(sx, sy, WHITE, (1 + e / 11) ** 2 * 0.34 * f);
    const e2 = Math.abs(r - R0 * 0.8 + rip);
    if (e2 < 0.6 + 0.4 * f) p.blendPx(sx, sy, WHITE, 0.65 * f);
  });
  const R = new Rng(o.seed);
  for (let i = 0; i < 12; i++) {
    const a = i / 12 * T + R.range(-0.12, 0.12) + k * 0.3, x = Math.cos(a) * R0, y = Math.sin(a) * R0, z = 2.6 * Math.min(1, f * 1.6);
    if (z < 0.3) continue;
    p.disc(x, y, z * 0.75, WHITE, 1);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.line(x, y, x + dx * z * 2, y + dy * z * 2, WHITE, 0.8 * f);
  }
}
