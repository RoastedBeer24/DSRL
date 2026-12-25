// 저승 등불 거리: 피의 연꽃 (나찰의 표식이 터져 꽃이 필 때). 하얀 꽃술 섬광 → 뾰족한 꽃잎 여덟 장이
// 바깥으로 활짝 벌어지고(가장자리 밝은 분홍, 속은 붉게), 끝에서부터 꽃잎이 흩날려 사라진다. 0.7초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL underworld lotus", desc: "A blood lotus blooms: a white heart flash, eight pointed petals open outward with bright rims and deep red hearts, then shed from the tips and drift away.",
  tags: ["dsrl", "flower", "blood", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0618", "#8a1a40", "#ff4a7a", "#ffb0d0", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), rot = R.range(0, 1);
  if (t < 0.08) {
    const f = 1 - t / 0.08;
    p.disc(0, 0, 4 + 2 * f, WHITE, 0.95);
    p.glow(0, 0, 14, C[3], 0.8 * f);
  }
  const open = ease.outBack ? ease.outBack(clamp(t / 0.25)) : ease.outCubic(clamp(t / 0.25));
  const shed = clamp((k - 0.4) / 0.55);
  // 꽃잎: 길쭉한 잎 모양. 두 겹(뒤 겹은 어긋나고 어둡다)
  for (let layer = 1; layer >= 0; layer--) {
    for (let i = 0; i < 8; i++) {
      const a = ((i + rot + layer * 0.5) / 8) * Math.PI * 2;
      const L = (layer ? 13 : 16) * open, Wd = (layer ? 3.2 : 3.8) * Math.min(1, open);
      const off = 3 + 8 * ease.outQuad(shed) * (1 + i % 3 * 0.3);      // 흩어지며 밀려난다
      const tw = 0.5 * shed * (i % 2 ? 1 : -1);
      const al = (1 - ease.inQuad(shed)) * (layer ? 0.5 : 0.82);
      if (al <= 0 || L < 1) continue;
      const ca = Math.cos(a + tw), sa = Math.sin(a + tw);
      p.each(-L - off - 2, -L - off - 2, L + off + 2, L + off + 2, (x, y, sx, sy) => {
        const u = x * ca + y * sa - off, v = -x * sa + y * ca;               // 꽃잎 좌표
        if (u < 0 || u > L) return;
        const half = Wd * Math.sin(Math.PI * Math.pow(u / L, 0.7));
        const e = Math.abs(v) / (half + 0.01);
        if (e > 1) return;
        const c = e > 0.7 || u > L * 0.85 ? (layer ? C[3] : WHITE) : e > 0.35 ? C[3] : C[2];
        p.blendPx(sx, sy, layer ? (c === WHITE ? C[3] : C[2]) : c, al * (e > 0.7 ? 1 : 0.7));
      });
    }
  }
  // 꽃술
  if (shed < 1) {
    p.disc(0, 0, 2.5 * (1 - shed), WHITE, 0.9 * (1 - shed));
    p.glow(0, 0, 10, C[2], 0.4 * (1 - shed));
  }
}
