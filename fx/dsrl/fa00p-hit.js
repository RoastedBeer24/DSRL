// FA-00(플레이어) 미사일 명중: 작고 단단한 청록 폭발. 첫 프레임은 흰 섬광, 바로 청록 고리가 퍼지며 가늘어지고,
// 짧은 불티 여섯이 감속하며 흩어진다. 반지름 9 안팎이라 적을 가리지 않는다. 바깥 번짐은 게임이 더한다.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL fa00p hit", desc: "A tiny crisp cyan detonation: one white flash frame, a thin ring snapping out, six braking sparks.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [48, 48], density: 2, origin: [24, 24], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  if (t < 0.05) { p.disc(0, 0, 3.2, WHITE, 1); p.disc(0, 0, 4.5, C[3], 0.6); }
  else if (t < 0.1) { p.disc(0, 0, 2.2, C[3], 0.9); }
  const u = Math.min(1, t / 0.22), rr = 2 + 7 * ease.outExpo(u);
  if (u < 1) sring(p, rr, u < 0.3 ? 1.4 : 1.0, u < 0.25 ? WHITE : C[3], Math.min(1, 1.2 - u * 1.2));
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.35, 0.35), v = R.range(6, 10), life = R.range(0.5, 0.9);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 2 + v * ease.outQuart(s), cx = Math.cos(a), cy = Math.sin(a);
    p.blend(cx * d, cy * d, s < 0.35 ? WHITE : C[3], 1 - s);
    p.blend(cx * (d - 1), cy * (d - 1), C[2], (1 - s) * 0.6);
  }
}
