// 시페르비아: 손가락 튕김 (0.35초). 원점은 손끝. 하얀 십자 반짝임이 탁 튀고 작은 하늘빛 고리가 퍼진다.
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia finger flick", desc: "A white cross glint snaps out of the fingertip and a small sky-blue ring spreads.",
  tags: ["dsrl", "spark", "one-shot"], size: [64, 64], density: 2, origin: [32, 32], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a3a8a", "#6ab8ff", "#cfe0ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 1) return;
  const a = 1 - ease.inQuad(k);
  const L = 3 + 10 * ease.outBack(clamp(k / 0.3)) * (1 - k);
  for (let i = -L; i <= L; i++) {
    const f = 1 - Math.abs(i) / (L + 1);
    p.blend(i, 0, f > 0.6 ? WHITE : C[2], f * a); p.blend(0, i, f > 0.6 ? WHITE : C[2], f * a);
    if (Math.abs(i) < L * 0.5) { p.blend(i * 0.7, i * 0.7, C[1], f * a * 0.6); p.blend(i * 0.7, -i * 0.7, C[1], f * a * 0.6); }
  }
  p.glow(0, 0, 4, C[1], 0.6 * a);
  const r = 2 + 12 * ease.outCubic(k);
  p.ring(0, 0, r, 1, k < 0.5 ? C[2] : C[1], 0.8 * (1 - k));
}
