// 니힐 1페이즈 '들이쉼': 공허를 들이쉬는 동안 몸 밑에 깔리는 소용돌이 (under, 2.4초 — 들이쉬고 내쉬는 사이와 같다).
// 세 갈래 나선 팔을 따라 보랏빛 티끌이 감겨 들어오고, 옅은 고리가 거듭 오그라들며, 가운데 공허의 눈이 점점 커진다.
// 끝(2.2초 ~)에 눈이 한 점으로 오므라들며 하얗게 번쩍인다(그때 하얀 조각을 내쉰다). 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL rift inhale", desc: "A void vortex under the caster: violet motes spiral in along three arms, faint rings keep tightening, a dark eye grows in the middle, then pinches to a point with a white flash.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [240, 240], density: 2, origin: [120, 120], duration: 2.4, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#08000e", "#3a1470", "#b47aff", "#e6ccff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.05) return;
  const R = new Rng(o.seed);
  const pinch = t > 2.15 ? ease.inCubic(Math.min(1, (t - 2.15) / 0.12)) : 0;
  const into = Math.min(1, t / 0.4);                             // 처음에 서서히
  // 오그라드는 고리: 0.6초마다 하나
  for (let i = 0; i < 4; i++) {
    const s = (t - i * 0.6) / 0.9;
    if (s <= 0 || s >= 1 || t > 2.2) continue;
    sring(p, 50 * (1 - ease.inQuad(s)) + 6, 1.1, s > 0.6 ? C[3] : C[2], 0.5 * Math.sin(Math.PI * s));
  }
  // 나선 티끌: 나서 0.9초 동안 감겨 든다. 태어나는 때는 0 ~ 1.9초
  for (let i = 0; i < 72; i++) {
    const born = R.range(0, 1.9), life = R.range(0.75, 1.0), arm = i % 3, r0 = R.range(40, 54), jit = R.range(-0.35, 0.35);
    const s = (t - born) / life;
    if (s <= 0 || s >= 1) continue;
    const r = r0 * (1 - ease.inQuad(s)) + 4;
    const a = arm * Math.PI * 2 / 3 + jit + 2.6 * ease.inQuad(s) + t * 0.6;
    const x = Math.cos(a) * r, y = Math.sin(a) * r;
    // 꼬리: 지나온 자리 (바깥, 뒤쪽 각도)
    const s2 = Math.max(0, s - 0.12), r2 = r0 * (1 - ease.inQuad(s2)) + 4, a2 = arm * Math.PI * 2 / 3 + jit + 2.6 * ease.inQuad(s2) + t * 0.6;
    const al = Math.min(1, s * 5) * into;
    const n = 7;
    for (let j = 1; j <= n; j++) {
      const q = j / n;
      p.blend(x + (Math.cos(a2) * r2 - x) * q, y + (Math.sin(a2) * r2 - y) * q, q < 0.4 ? C[2] : C[1], 0.9 * al * (1 - q));
    }
    p.blend(x, y, s > 0.7 ? WHITE : C[3], al);
  }
  // 공허의 눈: 커지다가 끝에 오므라든다. 테두리는 보랏빛
  const eye = (2 + 7 * ease.outCubic(Math.min(1, t / 2.0))) * (1 - pinch);
  if (eye > 0.5) {
    p.disc(0, 0, eye + 2.5, C[1], 0.45 * into);
    p.disc(0, 0, eye + 1.2, C[2], 0.8 * into);
    p.disc(0, 0, eye, C[0], 0.95);
  }
  if (t > 2.2) {
    const f = 1 - (t - 2.2) / 0.15;
    if (f > 0) { p.disc(0, 0, 3 + 3 * f, C[3], 0.6 * f); p.disc(0, 0, 2 + 2 * f, WHITE, f); }
  }
}
