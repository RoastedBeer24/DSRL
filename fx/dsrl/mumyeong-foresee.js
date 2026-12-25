// 무명객 고유 '예지': 베드르폴니르가 미리 보고 피해 준 순간(한 번, 0.55초). 맞을 뻔한 자리에 뜬다.
// 아몬드꼴 눈이 번쩍 뜨인다(위아래 눈꺼풀 선, 옥빛 홍채 고리, 네 갈래로 반짝이는 흰 눈동자, 눈 위 깃 속눈썹 셋).
// 눈에서 고리가 퍼지고 흰 깃이 사방으로 흩날린 뒤, 눈이 감기며 사라진다. 망점 없이 진짜 알파.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mumyeong foresight", desc: "The hawk's foresight: an almond eye snaps open (lid lines, jade iris ring, a four-point white glint for a pupil, three feather lashes), a ring spreads from it, white feathers scatter, the eye closes and fades.",
  tags: ["dsrl", "wind", "eye", "one-shot"],
  size: [152, 152], density: 2, origin: [76, 76], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 7 },
};

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 깃 하나: (x, y), 방향 th, 반길이 L
export function feather(p, x, y, th, L, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th), nx = -cy, ny = cx;
  for (let j = -L; j <= L; j += 0.5) {
    const w = 1.7 * Math.sin(Math.PI * (j + L) / (2 * L)) * (j > 0 ? 1 : 0.8);
    for (let v = -w; v <= w; v += 0.5) {
      const edge = Math.abs(v) > w - 0.6;
      p.blend(x + cx * j + nx * v, y + cy * j + ny * v, Math.abs(v) < 0.4 ? WHITE : edge ? C[2] : C[4], a * (edge ? 0.7 : 0.95));
    }
  }
  p.blend(x - cx * (L + 1), y - cy * (L + 1), WHITE, a * 0.8);
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  if (u >= 0.97) return;
  // 눈이 뜨이는 정도: 번쩍 떴다가(살짝 넘침) 머물고, 끝에 감긴다
  const open = ease.outBack(clamp(u / 0.16)) * (1 - ease.inQuad(clamp((u - 0.62) / 0.3)));
  const fa = 1 - clamp((u - 0.75) / 0.22);
  const W = 19, H = 8.5 * open;
  // 퍼지는 고리 둘
  for (const [t0, r1, w] of [[0.08, 34, 1.6], [0.2, 26, 1.1]]) {
    const k = clamp((u - t0) / 0.5);
    if (k > 0 && k < 1) { const r = 6 + (r1 - 6) * ease.outCubic(k); sring(p, r, w + 0.8, C[2], 0.5 * (1 - k)); sring(p, r, w * 0.6, C[4], 0.9 * (1 - k)); }
  }
  // 흩날리는 깃
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * Math.PI * 2 + R.range(-0.3, 0.3), sp = R.range(20, 31), life = R.range(0.7, 1), st = R.range(0.05, 0.14);
    const s = clamp((u - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 7 + sp * ease.outQuart(s);
    feather(p, Math.cos(a) * d, Math.sin(a) * d * 0.9 + 4 * s * s, a + Math.sin(s * 8 + i * 2) * 1.1, R.range(2.4, 3.4), C, 1 - ease.inQuad(s));
  }
  if (H > 0.4) {
    // 눈 안: 옅은 빛
    p.each(-W, -10, W, 10, (x, y, sx, sy) => {
      const lim = H * (1 - (x / W) ** 2);
      const ay = Math.abs(y);
      if (ay > lim + 0.9) return;
      const e = lim - ay;                                     // 눈꺼풀 선에서 안쪽으로의 거리
      if (e < 1.3) p.blendPx(sx, sy, e < 0.5 ? C[3] : WHITE, fa * (Math.abs(x) > W - 3 ? 0.8 : 1));
      else p.blendPx(sx, sy, C[1], 0.3 * fa);
    });
    // 홍채 고리와 눈동자의 반짝임
    const ir = Math.min(5.2, H * 0.78);
    if (ir > 1.5) { sring(p, ir, 1.3, C[2], 0.9 * fa); sring(p, ir, 0.7, C[4], fa); }
    const f = clamp(u / 0.12) * (1 - clamp((u - 0.3) / 0.4)) * 0.75 + 0.25;
    const arm = 2 + 6.5 * f * open;
    p.each(-arm - 1, -arm - 1, arm + 1, arm + 1, (x, y, sx, sy) => {
      const ax = Math.abs(x), ay = Math.abs(y);
      const e = Math.min(ax, ay) * 1.9 + Math.max(ax, ay) / arm;
      if (e < 1) p.blendPx(sx, sy, e < 0.45 ? WHITE : e < 0.75 ? C[4] : C[3], (1 - e * 0.5) * fa);
    });
    p.disc(0, 0, 1.6, WHITE, fa);
    // 깃 속눈썹 셋: 눈 위로 뻗는다
    for (let i = -1; i <= 1; i++) {
      const bx = i * 8, by = -H * (1 - (bx / W) ** 2) - 1.5, a = -Math.PI / 2 + i * 0.45;
      for (let j = 0; j <= 4.5 * open; j += 0.5) p.blend(bx + Math.cos(a) * j, by + Math.sin(a) * j, j > 3 ? C[3] : WHITE, fa * (1 - j / 7));
    }
  }
  // 뜨이는 순간의 섬광
  if (u < 0.14) { const f = 1 - u / 0.14; p.disc(0, 0, 5 + 9 * f, C[3], 0.45 * f); p.disc(0, 0, 3 + 4 * f, WHITE, 0.8 * f); }
}
