// 시페르비아: 커다란 이슬이 고리로 터질 때 (0.5초). 원점이 이슬 가운데.
// 여섯 갈래 얼음꽃(눈 결정)이 확 피었다가 조각으로 흩어지고, 은빛 고리가 퍼진다.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia dew bloom", desc: "A six-armed frost flower blooms from the dew, shatters into shards and a silver ring spreads.",
  tags: ["dsrl", "ice", "burst", "one-shot"], size: [128, 128], density: 2, origin: [64, 64], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a2460", "#2a6ad0", "#6ab8ff", "#cfe0ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const g = ease.outCubic(clamp(k / 0.35)), sh = clamp((k - 0.35) / 0.65), a = 1 - ease.inQuad(sh);
  if (k < 0.25) p.glow(0, 0, 10, C[3], 0.9 * (1 - k / 0.25));
  for (let i = 0; i < 6; i++) {
    const th = i / 6 * TAU - Math.PI / 2, L = 16 * g;
    const cx = Math.cos(th), cy = Math.sin(th), off = sh * 10;
    for (let s = 0; s <= L; s++) {
      const x = cx * (s + off), y = cy * (s + off), tip = s > L - 2;
      p.blend(x, y, tip ? WHITE : s < 4 ? C[4] : C[3], a);
      // 가지
      if (s > 5 && s % 4 === 1) for (const sd of [-1, 1]) {
        const b = th + sd * 0.9;
        for (let q = 1; q <= 3 * g; q++) p.blend(x + Math.cos(b) * q, y + Math.sin(b) * q, C[2], 0.85 * a);
      }
    }
  }
  // 조각
  if (sh > 0) for (let i = 0; i < 16; i++) {
    const th = rand(i, 1) * TAU, r = 8 + sh * (18 + rand(i, 2) * 10);
    p.blend(Math.cos(th) * r, Math.sin(th) * r, rand(i, 3) < 0.4 ? WHITE : C[3], a);
  }
  p.ring(0, 0, 6 + 24 * ease.outCubic(k), 1, C[3], 0.7 * (1 - k));
}
