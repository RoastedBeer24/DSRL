// 메아리: 머리 장식 방울이 딸랑인다 (0.6초. 원점이 방울 고리). 겹 2 의 머리카락 발이 늘어지기 전에, 웃음 박자 예고에.
// 작은 금 방울이 좌우로 흔들리고, 양옆으로 소리 물결 호가 두 번 퍼진다.
// 색: bell(방울), palette(소리)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari bell", desc: "A small gold bell swinging side to side with two pairs of sound arcs spreading out.",
  tags: ["dsrl", "dokkaebi", "sound", "one-shot"],
  size: [68, 52], density: 2, origin: [34, 12], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"],
    bell: ["#6a5010", "#d8b050", "#fff0b0"], ink: "#2a2434",
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), B = fit(o.bell, 3), INK = fit([o.ink], 1)[0], k = t / meta.duration;
  if (k >= 0.99) return;
  const fade = 1 - clamp((k - 0.8) / 0.2);
  const sw = Math.sin(t * 22) * (1 - k) * 0.5;
  // 끈과 방울 (끈 끝에서 흔들린다)
  const bx = Math.sin(sw) * 6, by = Math.cos(sw) * 6;
  for (let s = 0; s <= 1; s += 0.2) p.blend(bx * s * 0.7, by * s * 0.7, INK, fade);
  p.each(bx - 4, by - 4, bx + 4, by + 4, (x, y, sx, sy) => {
    const dx = x - bx, dy = y - by, d = Math.hypot(dx, dy * 1.1);
    if (d > 3.4 || dy < -2.6) return;
    p.blendPx(sx, sy, dy < -1 && dx < 0.5 ? B[2] : (d > 2.6 ? B[0] : B[1]), fade);
  });
  for (let x = -2; x <= 2; x++) p.blend(bx + x, by + 1, INK, fade);
  // 소리 물결 호
  for (let r = 0; r < 2; r++) {
    const kk = clamp((k - r * 0.25) / 0.6);
    if (kk <= 0 || kk >= 1) continue;
    const R = 6 + 9 * ease.outCubic(kk), a = (1 - kk) * 0.95;
    p.each(-R - 1, -R - 1 + by, R + 1, R + 1 + by, (x, y, sx, sy) => {
      const dx = x, dy = y - by, ang = Math.atan2(dy, Math.abs(dx));
      if (Math.abs(ang) > 0.55) return;
      if (Math.abs(Math.hypot(dx, dy) - R) < 0.6) p.blendPx(sx, sy, r ? P[2] : WHITE, a);
    });
  }
}
