// 태양의 사막: 스카라베가 갈라질 때. 하얀 딱 소리 같은 섬광 → 금빛 딱지 조각 두 장이 양옆으로 돌며 튀어 나가고,
// 모래 알갱이가 부채꼴로 흩뿌려진 뒤 가라앉는다. 0.4초. 탄과 헷갈리지 않게 조각은 각지고 짧게 산다.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL desert scarab", desc: "A scarab splits: a white crack, two golden wing-case shards spin away to the sides, a spray of sand grains that brakes and settles.",
  tags: ["dsrl", "scarab", "split", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a04", "#8a6210", "#ffc23a", "#fff0a0", "#ffffff"], seed: 7, sand: ["#5a3a14", "#c89050", "#f0d090"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), S = fit(o.sand, 3), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.95);
    // 딱지가 쪼개지는 금
    for (let j = -4; j <= 4; j++) p.blend(0, j, WHITE, f * (1 - Math.abs(j) / 5));
    p.glow(0, 0, 12, C[3], 0.7 * f);
  }
  // 딱지 조각: 반쪽 타원, 돌며 양옆으로
  for (const side of [-1, 1]) {
    const s = clamp(t / 0.36);
    if (s >= 1) continue;
    const d = 2 + 12 * ease.outQuart(s), spin = side * 4 * s, al = 1 - ease.inQuad(s);
    const cx = side * d, cy = -2 + 4 * s;
    const ca = Math.cos(spin), sa = Math.sin(spin);
    p.each(cx - 6, cy - 6, cx + 6, cy + 6, (x, y, sx, sy) => {
      const lx = (x - cx) * ca + (y - cy) * sa, ly = -(x - cx) * sa + (y - cy) * ca;
      const ux = lx * side;                                  // 0 이 갈라진 쪽, 양수가 바깥
      if (ux < -0.5 || ux > 3.2) return;
      const e = (ux / 3.2) ** 2 + (ly / 4.6) ** 2;
      if (e > 1) return;
      const c = e > 0.65 ? C[1] : ux < 1 && ly < 0 ? WHITE : ly < 0 ? C[3] : C[2];
      p.blendPx(sx, sy, c, al);
    });
    p.light(cx, cy, C[2], 0.2 * al);
  }
  // 모래 알갱이: 아래쪽 부채꼴로 흩어져 가라앉는다
  for (let i = 0; i < 14; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(8, 17), life = R.range(0.5, 0.95), st = R.range(0, 0.05);
    const s = clamp((k - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 2 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 3 * s * s;
    p.blend(x, y, s < 0.3 ? S[2] : S[1], 1 - s);
  }
}
