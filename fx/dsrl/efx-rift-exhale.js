// 니힐: 들이쉰 공허를 하얀 조각으로 내쉴 때 (보스 몸에서). 하얀 섬광, 흰 테에서 보랏빛으로 식는 고리가 퍼지고,
// 가늘고 날카로운 빛 조각(쐐기)이 사방으로 튀어 나가 감속하며 돈다. 0.6초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL rift exhale", desc: "A void exhaled as white shards: a white flash, a ring cooling from white to violet, thin sharp slivers flung out, braking and spinning.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [184, 184], density: 2, origin: [92, 92], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#08000e", "#3a1470", "#b47aff", "#e6ccff", "#ffffff"], seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.08) {
    const f = 1 - t / 0.08;
    p.disc(0, 0, 5 + 4 * f, WHITE, 0.95);
    p.disc(0, 0, 10 + 3 * f, C[3], 0.4 * f);
  }
  const u = Math.min(1, t / 0.4);
  if (u < 1) {
    const rr = 5 + 30 * ease.outExpo(u);
    sring(p, rr, u < 0.25 ? 1.8 : 1.1, u < 0.2 ? WHITE : u < 0.5 ? C[3] : C[2], 0.9 * (1 - u));
    sring(p, rr - 3, 1.0, C[1], 0.4 * (1 - u));
  }
  // 쐐기 조각: 머리는 하얗고 꼬리로 가늘어지는 4~7px 빛 조각
  for (let i = 0; i < 14; i++) {
    const a = (i / 14) * Math.PI * 2 + R.range(-0.2, 0.2), v = R.range(20, 34), life = R.range(0.6, 1), sp = R.range(-6, 6), L = R.range(4, 7);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 5 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d, r = a + sp * s * s;
    const cx = Math.cos(r), cy = Math.sin(r);
    for (let j = 0; j <= L; j++) {
      const q = j / L;
      p.blend(x - cx * j, y - cy * j, q < 0.3 ? WHITE : q < 0.6 ? C[3] : C[2], Math.min(1, 1.5 * (1 - s)) * (1 - q * 0.6));
    }
    p.blend(x - cx + cy * 0.8, y - cy - cx * 0.8, C[3], 0.6 * (1 - s));
  }
}
