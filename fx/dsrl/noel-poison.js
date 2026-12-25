// 노엘의 독 물약 웅덩이(반복): 납작한 타원 웅덩이에 초록 독이 고여 출렁이고, 테두리는 밝은 연두로 빛나며,
// 거품이 부풀었다 톡 터지고 옅은 독 김이 피어오른다. 게임이 웅덩이가 남아 있는 동안 반복해 그린다.
import { fit, WHITE, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL noel poison puddle", desc: "A poison puddle, looping: a flat ellipse of green poison sloshing, a bright lime rim, bubbles swelling and popping, faint toxic vapour rising.",
  tags: ["dsrl", "poison", "loop"],
  size: [120, 80], density: 2, origin: [60, 48], duration: 1.0, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a2a10", "#1a6a2a", "#4ad04a", "#b8ff6a"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = (t / meta.duration) * Math.PI * 2, rx = 22, ry = 8;
  p.each(-rx - 2, -ry - 2, rx + 2, ry + 2, (x, y, sx, sy) => {
    const a = Math.atan2(y / ry, x / rx), wob = 1 + 0.06 * Math.sin(a * 5 + ph) + 0.04 * Math.sin(a * 3 - ph * 2);
    const d = Math.hypot(x / rx, y / ry) / wob;
    if (d > 1) return;
    let c = C[1], al = 0.75;
    if (d > 0.88) { c = C[3]; al = 0.95; }
    else if (d > 0.72) { c = C[2]; al = 0.8; }
    else if (Math.sin(x * 0.5 + y * 1.3 + ph) > 0.85) { c = C[2]; al = 0.7; }
    p.blendPx(sx, sy, c, al);
  });
  // 거품
  cycle(t, meta.duration, 6, 4, 0.6, (age, L, r) => {
    const u = age / L, x = r.range(-16, 16), y = r.range(-4, 4), rr = 0.8 + 1.4 * u;
    if (u > 0.85) { p.blend(x - rr - 1, y - 1, C[3], 0.8); p.blend(x + rr + 1, y - 1, C[3], 0.8); return; }
    p.disc(x, y - rr * 0.5, rr, C[2], 0.85); p.blend(x - 0.5, y - rr, WHITE, 0.8);
  });
  // 김
  cycle(t, meta.duration, 5, 9, 0.9, (age, L, r) => {
    const u = age / L, x = r.range(-14, 14) + Math.sin(u * 5 + r.range(0, 6)) * 2, y = -2 - 16 * u;
    p.disc(x, y, 1.5 + 2.5 * u, C[2], 0.25 * Math.sin(Math.PI * u));
  });
}
