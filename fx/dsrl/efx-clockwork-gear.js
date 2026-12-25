// 태엽 공중 도시: 톱니바퀴 (톱니 고리를 뿌릴 때 보스 둘레). 톱니 여덟 개 달린 금빛 바퀴 윤곽이 돌며 커지고,
// 톱니 끝에서 불티가 튄 뒤 바퀴가 옅어진다. 안쪽 바퀴살이 반대로 돈다. 0.6초. 탄(톱니 탄)보다 훨씬 크고 옅게.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL clockwork gear", desc: "A cog flourish: an eight-toothed golden gear outline spins up and spreads, spokes turning the other way, sparks flicking off the teeth, then it fades.",
  tags: ["dsrl", "gear", "clockwork", "one-shot"],
  size: [152, 152], density: 2, origin: [76, 76], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5210", "#ffb347", "#ffe0a0", "#ffffff"], seed: 5, teeth: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, N = o.teeth;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const g = ease.outCubic(clamp(t / 0.3)), R0 = 8 + 16 * g, rot = 2.4 * ease.outQuad(k), al = 1 - ease.inQuad(clamp((k - 0.35) / 0.62));
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 4 + 2 * f, WHITE, 0.9);
    p.glow(0, 0, 14, C[3], 0.7 * f);
  }
  // 톱니 윤곽: 반지름이 톱니마다 사다리꼴로 솟는 테
  const prof = (a) => {
    let u = ((a - rot) / (Math.PI * 2)) * N;
    u -= Math.floor(u);
    const tooth = u < 0.07 ? u / 0.07 : u < 0.45 ? 1 : u < 0.52 ? 1 - (u - 0.45) / 0.07 : 0;   // 각진 톱니
    return R0 + 4 * tooth;
  };
  p.each(-R0 - 6, -R0 - 6, R0 + 6, R0 + 6, (x, y, sx, sy) => {
    const a = Math.atan2(y, x), d = Math.hypot(x, y), r = prof(a), e = Math.abs(d - r);
    if (e < 1.3) p.blendPx(sx, sy, Math.sin(a + 2.3) > 0.2 ? WHITE : C[3], al * (1 - e / 1.3));
    else if (d < r && d > r - 3) p.blendPx(sx, sy, C[2], al * 0.22);       // 테의 두께
    // 안쪽 바퀴 고리와 축
    const e2 = Math.abs(d - R0 * 0.42);
    if (e2 < 1) p.blendPx(sx, sy, C[3], al * 0.7 * (1 - e2));
  });
  // 바퀴살 넷: 반대로 돈다
  for (let i = 0; i < 4; i++) {
    const a = -rot * 0.8 + (i / 4) * Math.PI * 2;
    for (let d = R0 * 0.42; d < R0 - 2; d += 0.7) p.blend(Math.cos(a) * d, Math.sin(a) * d, C[2], al * 0.6);
  }
  p.disc(0, 0, 2.2, WHITE, al * 0.8);
  // 톱니 끝 불티
  for (let i = 0; i < N; i++) {
    const a0 = rot + ((i + 0.26) / N) * Math.PI * 2, st = 0.08 + R.range(0, 0.12), life = R.range(0.2, 0.32);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = R0 + 4 + 10 * ease.outQuart(s), a = a0 + 0.35 * s;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, s < 0.4 ? WHITE : C[3], 1 - s);
    p.blend(Math.cos(a - 0.08) * (d - 1.5), Math.sin(a - 0.08) * (d - 1.5), C[2], 0.6 * (1 - s));
    p.light(Math.cos(a) * d, Math.sin(a) * d, C[2], 0.2 * (1 - s));
  }
}
