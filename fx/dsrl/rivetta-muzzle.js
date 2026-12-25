// 리베타: 날개 기총 총구 섬광 (0.2초, 오른쪽이 앞 — 게임에서 rot 로 돌린다). 총구에서 흰 별꼴 불꽃이 '팍' 터지고
// 앞으로 뻗는 불혀 셋(가운데가 길다)이 금빛 → 주황으로 식으며 짧아진다. 놋쇠 탄피 하나가 옆으로 튀어 돌고, 작은 불티 셋이 앞으로 흩어진다.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rivetta muzzle flash", desc: "A wing machine-gun muzzle flash: a white star pop, three tongues of flame that cool from gold to orange, a spinning brass casing and a few sparks.",
  tags: ["dsrl", "steampunk", "gun", "one-shot"],
  size: [64, 44], density: 2, origin: [16, 22], duration: 0.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1408", "#c83a1a", "#ff8a2a", "#ffd86a", "#ffffff"], brass: ["#5a3a10", "#b07a2a", "#e8b84a", "#fff0b0", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), B = fit(o.brass, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 불혀: 가운데 길게, 위아래로 짧게 비스듬히
  const L = 1 - ease.inQuad(k);
  for (const [a, len, w] of [[0, 15, 2.2], [-0.55, 7, 1.4], [0.55, 7, 1.4]]) {
    const n = Math.max(1, Math.round(len * L));
    for (let i = 0; i <= n; i++) {
      const u = i / Math.max(1, n), x = Math.cos(a) * i, y = Math.sin(a) * i;
      const col = u < 0.25 && k < 0.5 ? WHITE : u < 0.55 ? (k < 0.4 ? C[3] : C[2]) : k < 0.5 ? C[2] : C[1];
      const ww = w * (1 - u * 0.7) * (0.6 + 0.4 * L);
      p.disc(x, y, ww, col, 0.95 * (1 - u * 0.5) * (k < 0.75 ? 1 : (1 - k) * 4));
    }
  }
  // 총구 별: 처음 두 칸은 하얗게 크게
  if (k < 0.45) {
    const s = 1 - k / 0.45, r = 2 + 3 * s;
    p.disc(0, 0, r, WHITE, 0.9 * s + 0.1);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) for (let i = 1; i <= Math.round(r + 2); i++) p.blend(dx * i, dy * i, i < r ? WHITE : C[3], 0.85 * s);
  }
  // 탄피: 위로 튀어 돌며 떨어진다
  const cx = -1 - 7 * ease.outCubic(k), cy = -3 - 9 * k + 14 * k * k, ca = k * 18;
  for (let i = -1; i <= 1; i++) p.blend(Math.round(cx + Math.cos(ca) * i), Math.round(cy + Math.sin(ca) * i), i === 1 ? B[3] : B[2], 0.95 * (1 - k * 0.6));
  // 불티
  for (let i = 0; i < 3; i++) {
    const a = R.range(-0.5, 0.5), v = R.range(14, 24), st = R.range(0, 0.04), s = clamp((t - st) / 0.15);
    if (s <= 0 || s >= 1) continue;
    const d = 6 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 3 * s * s;
    p.blend(Math.round(x), Math.round(y), s < 0.4 ? WHITE : C[3], 1 - s);
    p.blend(Math.round(x - Math.cos(a) * 2), Math.round(y - Math.sin(a) * 2), C[2], 0.6 * (1 - s));
  }
}
