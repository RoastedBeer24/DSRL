// 홍란(플레이어) '나와라'로 불러낸 도깨비불(반복): 둥근 밑동에서 위로 가늘게 너울대는 푸른 불꽃.
// 밑동 불덩이 속에 까만 눈 두 개가 깜빡인다(장난스러운 도깨비불). 흰 심지 → 밝은 청록 → 푸른 몸 → 보랏빛 가장자리(진짜 알파).
import { fit, WHITE, clamp, noise2 } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran dokkaebi fire", desc: "A summoned dokkaebi will-o'-wisp, looping: a round blue flame bulb with a flickering tapered tip, two little dark eyes in the bulb that blink, violet translucent edge.",
  tags: ["dsrl", "dokkaebi", "fire", "turret", "loop"],
  size: [40, 56], density: 2, origin: [20, 36], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a1a6a", "#2a4ac8", "#3ac8ff", "#a8fff4", "#140a24"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const H = 15 + 1.5 * Math.sin(ph * 2), W = 6.2;
  p.each(-9, -17, 9, 9, (x, y, sx, sy) => {
    const yy = (5 - (y + 0.5)) / (H + 5);                     // 0 밑동 아래 → 1 불끝
    if (yy < 0 || yy > 1) return;
    const sway = Math.sin(yy * 4.5 - ph) * 1.7 * yy + (noise2(yy * 3, t * 8, 5) - 0.5) * 1.6 * yy;
    const w = yy < 0.36 ? W * Math.sqrt(Math.max(0, 1 - Math.pow((yy - 0.36) / 0.38, 2))) : W * Math.pow((1 - yy) / 0.64, 1.25);
    const d = Math.abs(x + 0.5 - sway) / Math.max(w, 0.3);
    if (d > 1) return;
    const heat = (1 - d) * (1 - yy * 0.75) + (noise2(x * 0.35, y * 0.3 - t * 9, 9) - 0.5) * 0.12;
    const c = heat > 0.64 ? WHITE : heat > 0.44 ? C[3] : heat > 0.2 ? C[2] : C[1];
    p.blendPx(sx, sy, c, heat > 0.2 ? 0.96 : 0.4 + heat * 2);
  });
  // 눈: 밑동 불덩이 한가운데, 가끔 깜빡인다
  const blink = Math.sin(ph) > 0.93;
  for (const ex of [-2, 1]) {
    if (blink) p.blend(ex + 0.5, 1, C[4], 0.9);
    else { p.blend(ex + 0.5, 0, C[4], 0.95); p.blend(ex + 0.5, 1, C[4], 0.95); }
  }
  // 불티 하나가 위로
  const u = (t / meta.duration * 2) % 1;
  p.blend(Math.sin(u * 7) * 2, -H - 1 - u * 6, u < 0.4 ? C[3] : C[2], 1 - u);
}
