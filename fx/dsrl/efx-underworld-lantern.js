// 저승 등불 거리: 종이 등롱이 터짐 (시오리 2구역 겹, 떠오른 등롱이 혼 고리로 풀려날 때).
// 주황 등롱이 한 번 부풀며 하얗게 달아오르고, 대나무 살을 따라 갈라져 종이 조각이 흩날린 뒤
// 속에 있던 푸른 혼불이 둥글게 퍼져 나간다. 0.6초. 따뜻한 주황(등롱)과 푸른 혼(팔레트)이 섞인다.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL underworld lantern", desc: "A paper lantern swells white-hot, splits along its ribs into fluttering paper flakes, and releases a ring of blue soul light.",
  tags: ["dsrl", "lantern", "ghost", "burst", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], warm: ["#3a1004", "#a8400c", "#ff8a2a", "#ffd090", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), Wm = fit(o.warm, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 등롱 몸: 처음 0.12초 부풀며 달아오른다
  const sw = clamp(t / 0.12), gone = clamp((t - 0.12) / 0.1);
  if (gone < 1) {
    // 부풀었다가 터지는 동안 안쪽으로 쪼그라든다 (하얀 심지만 남았다 사라짐)
    const sh = 1 - ease.inQuad(gone), rx = (5 + 2 * ease.outQuad(sw)) * sh, ry = (7 + 2 * ease.outQuad(sw)) * sh, a = 1;
    if (rx > 0.6) p.each(-rx - 1, -ry - 1, rx + 1, ry + 1, (x, y, sx, sy) => {
      const q = Math.hypot(x / rx, y / ry);
      if (q > 1) return;
      const rib = Math.abs(Math.sin((y / ry) * Math.PI * 2.5)) < 0.18;
      const hot = 0.45 + 0.35 * sw;
      const c = q < hot ? WHITE : rib && sw < 0.7 ? Wm[1] : q < hot + 0.25 ? Wm[3] : Wm[2];
      p.blendPx(sx, sy, c, a);
    });
    p.light(0, 0, Wm[2], 0.25 * a);
  }
  // 종이 조각: 살을 따라 갈라져 바깥으로 흩날리며 돈다
  for (let i = 0; i < 12; i++) {
    const a0 = (i / 12) * Math.PI * 2 + R.range(-0.2, 0.2), v = R.range(14, 24), sp = R.range(-8, 8);
    const s = clamp((t - 0.12) / 0.4);
    if (s <= 0 || s >= 1) continue;
    const d = 6 + v * ease.outCubic(s), x = Math.cos(a0) * d, y = Math.sin(a0) * d + 6 * s * s;
    const fl = Math.sin(t * 30 + i) > 0;
    p.blend(x, y, s < 0.25 ? WHITE : fl ? Wm[3] : Wm[2], 1 - s);
    if (fl) p.blend(x + Math.cos(sp), y + Math.sin(sp), Wm[2], 0.7 * (1 - s));
  }
  // 풀려나는 혼: 푸른 고리가 퍼지고 혼불 점이 고리를 탄다
  const u = clamp((t - 0.14) / 0.42);
  if (u > 0 && u < 1) {
    const r = 4 + 22 * ease.outCubic(u);
    sring(p, r, 2.2 * (1 - u) + 0.8, u < 0.2 ? WHITE : C[3], 0.95 * (1 - u));
    sring(p, r - 3, 1.0, C[2], 0.5 * (1 - u));
    for (let i = 0; i < 7; i++) {
      const a = (i / 7) * Math.PI * 2 - Math.PI / 2 + Math.PI / 7;
      p.blend(Math.cos(a) * r, Math.sin(a) * r, WHITE, 1 - u);
      p.light(Math.cos(a) * r, Math.sin(a) * r, C[3], 0.3 * (1 - u));
    }
  }
}
