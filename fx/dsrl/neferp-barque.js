// 네페르 강화 '태양의 배'(반복): 하늘을 건너는 작은 태양의 배(만제트). 양끝이 연꽃 봉오리처럼 말려 올라간 금빛 초승달 배,
// 배전에 청금석 줄무늬, 가운데 돛대 위에 태양 원반이 떠 빛살이 돈다. 배 밑으로 빛 물결이 흘러간다. 1초.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer sun barque", desc: "A small solar barque crossing the sky: a gold crescent hull with curled lotus ends, lapis stripes on the gunwale, a sun disc above the mast with turning rays, light ripples streaming beneath.",
  tags: ["dsrl", "sun", "loop", "summon"],
  size: [88, 64], density: 2, origin: [44, 36], duration: 1.0, loop: true, fps: 16, bg: "dark",
  options: { palette: ["#7a4008", "#d89018", "#ffd24a", "#fff0a0", "#2a3c9a", "#ff8a2a"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration, bob = Math.sin(k * TAU) * 0.8;
  // 빛 물결
  for (let i = 0; i < 3; i++) {
    const q = (k + i / 3) % 1, x0 = -12 + 24 * q;
    for (let x = x0 - 3; x <= x0 + 3; x += 0.5) p.blend(x, 7 + i * 0.5 + Math.sin(x * 0.8) * 0.5, C[3], 0.45 * (1 - q));
  }
  // 선체: 초승달
  p.each(-18, -4, 18, 6, (x, y, px, py) => {
    const xx = x + 0.5, yy = y + 0.5 - bob, u = xx / 16;
    if (Math.abs(u) > 1) return;
    const top = -1 + 3 * u * u * u * u * -1.2, bot = 4 * (1 - u * u);
    if (yy < top || yy > bot) return;
    const edge = yy < top + 1.2;
    p.blendPx(px, py, edge ? C[3] : (Math.floor(xx / 3) % 2 === 0 && yy < top + 2.6) ? C[4] : yy > bot - 1 ? C[0] : C[1], 1);
  });
  // 말려 오른 양끝 (연꽃 봉오리)
  for (const s of [-1, 1]) {
    for (let i = 0; i < 10; i++) { const a = i / 10 * 2.4; p.blend(s * (15 + Math.sin(a) * 2.5), -2 + bob - i * 0.7, C[2], 1); }
    p.disc(s * 16, -9 + bob, 1.4, C[2], 1);
  }
  // 돛대와 태양 원반
  for (let y = -2; y >= -6; y--) p.blend(0, y + bob, C[0], 1);
  const cy = -10 + bob;
  for (let i = 0; i < 8; i++) { const a = i * TAU / 8 + k * TAU / 4; for (let d = 5; d < 7.5; d += 0.5) p.blend(Math.cos(a) * d, cy + Math.sin(a) * d, C[2], 0.7 * (1 - (d - 5) / 2.5)); }
  p.disc(0, cy, 4, C[5], 1); p.disc(0, cy, 3, C[2], 1); p.disc(-0.5, cy - 0.5, 1.6, WHITE, 1);
  void clamp;
}
