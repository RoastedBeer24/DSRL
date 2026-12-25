// 균열의 베드르폴니르 '간파': 내리꽂히는 발톱(한 번, 0.42초).
// 굽은 발톱 금 셋이 위에서 아래로 할퀴고 지나가고(흰 심지, 보라 가장자리), 찍힌 자리에서 고리와 조각이 튄다. 뒤에 먹빛 할퀸 자국이 남아 옅어진다.
import { fit, WHITE, clamp, ease, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir talon strike", desc: "Three curved talon rakes slash downward with white cores and violet edges, an impact ring and shards burst from the struck spot, and dark gouges linger and fade.",
  tags: ["dsrl", "rift", "impact", "one-shot"],
  size: [168, 168], density: 2, origin: [84, 84], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0f3a", "#5a2ea8", "#b47aff", "#e8dcff", "#ffffff"], seed: 4 },
};
const INK = "#0a0518";

// 끝자락: 남은 먹빛 자국만 옅어진다
function fadeInk(p, u) {
  const al = 0.7 * (1 - clamp((u - 0.5) / 0.48));
  for (let i = -1; i <= 1; i++) {
    const L = i === 0 ? 30 : 25;
    for (let s = 0; s <= 1; s += 0.016) {
      const yy = -L + 2 * L * s, xx = i * 9 + 7 * Math.sin((s - 0.5) * 2.4) + i * 3 * (s - 0.5);
      const w = (i === 0 ? 3.4 : 2.7) * Math.sin(Math.PI * clamp(s * 0.9 + 0.08)) ** 0.7 + 0.3;
      for (let v = -w; v <= w; v += 1) p.blend(Math.round(xx + v), Math.round(yy), INK, al * 0.5);
    }
  }
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  const head = ease.outQuart(clamp(u / 0.3));            // 발톱 끝이 내려온 정도
  const fade = 1 - clamp((u - 0.28) / 0.24);
  // 먹빛 자국을 먼저 깔고, 그 위에 빛을 올린다
  for (const pass of [0, 1]) for (let i = -1; i <= 1; i++) {
    const L = i === 0 ? 30 : 25;
    for (let s = 0; s <= head; s += 0.012) {
      const yy = -L + 2 * L * s, xx = i * 9 + 7 * Math.sin((s - 0.5) * 2.4) + i * 3 * (s - 0.5);
      const w = (i === 0 ? 3.4 : 2.7) * Math.sin(Math.PI * clamp(s * 0.9 + 0.08)) ** 0.7 + 0.3;
      const near = clamp(1 - (head - s) / 0.6);             // 끝에 가까울수록 밝다
      const al = fade * (0.6 + 0.4 * near);
      for (let v = -w; v <= w; v += 1) {
        const e = Math.abs(v) / w, px = Math.round(xx + v), py = Math.round(yy);
        if (pass === 0) p.px(px, py, INK);
        else if (al > 0.03) p.blend(px, py, e < 0.34 ? WHITE : e < 0.7 ? C[3] : C[2], Math.min(1, al * (e < 0.7 ? 1 : 0.8)));
      }
    }
  }
  if (u > 0.5) return fadeInk(p, u);
  // 찍힌 자리의 고리와 섬광
  const ik = clamp((u - 0.16) / 0.6);
  if (ik > 0 && ik < 1) {
    const r = 8 + 27 * ease.outCubic(ik);
    p.ring(0, 2, r, 2.4 * (1 - ik) + 0.6, C[2], 0.7 * (1 - ik));
    p.ring(0, 2, r, 1.0 * (1 - ik) + 0.3, WHITE, 0.9 * (1 - ik));
  }
  if (u > 0.14 && u < 0.4) { const f = 1 - (u - 0.14) / 0.26; p.glow(0, 2, 12 + 8 * f, C[3], 0.6 * f); p.disc(0, 2, 5 * f, WHITE, f); }
  // 튀는 조각
  for (let i = 0; i < 11; i++) {
    const a = R.range(0, TAU), sp = R.range(16, 36), s = clamp((u - 0.16) / R.range(0.5, 0.8));
    if (s <= 0 || s >= 1) continue;
    const d = 5 + sp * ease.outQuart(s), x = Math.cos(a) * d, y = 2 + Math.sin(a) * d;
    for (let j = 0; j < 3; j += 0.5) p.blend(x - Math.cos(a) * j, y - Math.sin(a) * j, j < 1 ? WHITE : C[2], (1 - s) * (1 - j / 4));
  }
}
