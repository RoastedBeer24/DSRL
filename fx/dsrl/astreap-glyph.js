// 아스트레아 별 글자(반복): 금빛 흰 심지의 네 갈래 별(세로 빛살이 길다)이 반짝이고, 둘레를 보랏빛 작은 글자 획 셋이
// 천천히 돈다(별자리 자수의 바늘땀처럼). 바깥은 옅은 남보라 번짐. 중심은 판정점. 0.4초 반복.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea star glyph", desc: "A small four-point star with a white-gold core and long vertical rays, twinkling, with three tiny violet glyph strokes slowly orbiting it and a soft indigo halo.",
  tags: ["dsrl", "library", "star", "projectile", "loop"],
  size: [48, 48], density: 2, origin: [24, 24], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a3090", "#8a6ae0", "#c8b8ff", "#ffd060", "#fff0b0"] },
};

// 작은 글자 획 (2~3 칸): 룬 같은 꺾쇠·점·막대
const STROKES = [[[0, 0], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[0, 0], [1, 1], [2, 0]]];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const tw = 0.5 + 0.5 * Math.sin(ph);
  // 번짐 (부드러운 원)
  p.each(-7, -7, 7, 7, (x, y, sx, sy) => {
    const d = Math.hypot(x + 0.5, y + 0.5);
    if (d > 6.5) return;
    p.blendPx(sx, sy, C[0], 0.35 * (1 - d / 6.5));
  });
  // 빛살: 세로가 길고(별의 사서) 가로는 짧다. 대각은 아주 짧게
  const L = 5 + 2 * tw, S = 3 + tw;
  for (let i = 1; i <= L; i++) {
    const a = 1 - i / (L + 1);
    const c = i < 2 ? WHITE : i < 3 ? C[4] : C[3];
    p.blend(0, -i, c, a); p.blend(0, i, c, a * 0.9);
  }
  for (let i = 1; i <= S; i++) {
    const a = 1 - i / (S + 1);
    const c = i < 2 ? C[4] : C[2];
    p.blend(-i, 0, c, a); p.blend(i, 0, c, a);
  }
  for (const [dx, dy] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) p.blend(dx, dy, C[3], 0.55 + 0.3 * tw);
  // 심지
  p.blend(0, 0, WHITE, 1);
  // 둘레를 도는 보랏빛 글자 획 셋
  for (let k = 0; k < 3; k++) {
    const a = ph * 0.5 + k * (Math.PI * 2 / 3);
    const cx = Math.round(Math.cos(a) * 7.5), cy = Math.round(Math.sin(a) * 7.5);
    for (const [dx, dy] of STROKES[k]) p.blend(cx + dx - 1, cy + dy, mix(C[1], C[2], 0.4 + 0.3 * Math.sin(ph + k)), 0.85);
  }
}
