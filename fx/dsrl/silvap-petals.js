// 실바(플레이어) 꽃잎 흩날림: 분홍·흰 꽃잎 열 장과 연두 잎 몇 장이 위로 솟구쳤다가 나풀나풀 돌며 흩어져 내려앉는다.
// 도약을 뛰어오를 때, 탄이 꽃잎이 되어 사라질 때. 0.7초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva petal flurry", desc: "A petal flurry: ten pink and white petals and a few green leaves burst up, then flutter and spin down as they scatter.",
  tags: ["dsrl", "forest", "flower", "one-shot"],
  size: [104, 96], density: 2, origin: [52, 52], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], leaf: ["#2f6e22", "#7ac84a", "#c8f08a"], seed: 9 },
};

function petal(p, x, y, th, L, flat, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th), W = L * 0.55 * flat;
  if (W < 0.3) { p.blend(x, y, C[3], a); return; }
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x, dy = ly + 0.5 - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / W;
    const d = u * u + v * v;
    if (d > 1) return;
    p.blendPx(sx, sy, v < -0.25 ? C[3] : d > 0.6 ? C[1] : C[2], a);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), Lf = fit(o.leaf, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (k < 0.12) p.disc(0, 0, 5 * (1 - k / 0.12) + 1, (d) => (d < 0.5 ? WHITE : C[3]), 0.8 * (1 - k / 0.12));
  for (let i = 0; i < 14; i++) {
    const leaf = i >= 10;
    const a = -Math.PI / 2 + R.range(-1.5, 1.5), v = R.range(14, 22), life = R.range(0.75, 1.0), sw = R.range(0, 6);
    const u = clamp(k / life);
    if (u >= 1) continue;
    const s = ease.outCubic(u);
    const x = Math.cos(a) * v * s + Math.sin(u * 7 + sw) * 2.5 * u;
    const y = Math.sin(a) * v * s + 14 * u * u;               // 솟았다가 내려앉는다
    const flat = Math.abs(Math.cos(u * 9 + sw));               // 나풀거림: 납작해졌다 넓어졌다
    const pal = leaf ? [Lf[0], Lf[0], Lf[1], Lf[2]] : C;
    petal(p, x, y, sw + u * 5, leaf ? 2.6 : R.range(2.2, 3.2), 0.35 + 0.65 * flat, pal, 1 - ease.inQuad(clamp((u - 0.3) / 0.7)));
  }
}
