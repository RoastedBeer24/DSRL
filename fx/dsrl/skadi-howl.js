// 스카디: 늑대 울음 (0.8초. 원점이 입, 오른쪽으로 울린다). 입에서 얼음빛 서리 입김이 뿜어지고,
// 소리 물결(괄호 모양 호) 셋이 차례로 퍼지며 커지다 흐려진다. 호 끝에 하얀 서리 반짝임.
// 색: palette(얼음, 어두운 → 밝은)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi howl", desc: "A wolf's howl: an icy breath plume from the mouth and three sound-wave arcs spreading right one after another, fading with white frost glints at their tips.",
  tags: ["dsrl", "ice", "sound", "one-shot"],
  size: [120, 96], density: 2, origin: [20, 48], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.02) return;
  // 입김
  const bk = clamp(t / 0.5), br = 3 + 9 * ease.outCubic(bk);
  p.each(0, -br, br * 1.6, br, (x, y, sx, sy) => {
    const d = Math.hypot((x - br * 0.6) / (br * 0.9), y / (br * 0.6));
    if (d > 1) return;
    p.blendPx(sx, sy, C[3], (1 - d) * 0.45 * (1 - bk));
  });
  // 소리 물결 호 셋
  for (let i = 0; i < 3; i++) {
    const st = i * 0.12, k = clamp((t - st) / 0.55);
    if (k <= 0 || k >= 1) continue;
    const R = 6 + 40 * ease.outCubic(k), span = 0.55 + 0.2 * k, a = (1 - ease.inQuad(k)) * 0.95;
    p.each(-2, -R - 2, R + 2, R + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - R);
      const ang = Math.abs(Math.atan2(y, x));
      if (d > 1.2 || ang > span) return;
      p.blendPx(sx, sy, d < 0.5 ? (k < 0.3 ? WHITE : C[3]) : C[2], a * (1 - ang / span * 0.5));
    });
    for (const sd of [-1, 1]) p.blend(Math.cos(span) * R, sd * Math.sin(span) * R, WHITE, a);
  }
}
