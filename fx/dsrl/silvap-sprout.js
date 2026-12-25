// 실바(플레이어) 덩굴 포탑이 돋는 자리: 흙빛 빛이 들썩이며 덩굴 싹이 돌돌 말려 솟고, 잎 두 장이 퐁 펴지며
// 연두 빛가루가 튄다. 끝에 꽃봉오리 자리가 흰빛으로 번쩍. 0.5초. (색을 곱해 시들 때도 쓴다)
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva sprout", desc: "A vine sprout pops up: a glow heaves, a curling tendril rises and unrolls, two leaves snap open, lime motes fly, a white flick where the bud forms.",
  tags: ["dsrl", "forest", "plant", "spawn", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 48], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#16361a", "#2f6e22", "#5aa83a", "#a8e070", "#ffffff"], gold: ["#c86a10", "#ffb040", "#ffe8a0"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const fade = 1 - ease.inQuad(clamp((k - 0.55) / 0.42));
  // 바닥의 빛 고리 (들썩임)
  const rr = 3 + 9 * ease.outCubic(clamp(k / 0.6));
  p.each(-rr - 1, -3, rr + 1, 3, (x, y, sx, sy) => {
    const d = Math.hypot((x + 0.5) / rr, (y + 0.5) / (rr * 0.35));
    if (d > 1 || d < 0.7) return;
    p.blendPx(sx, sy, d < 0.82 ? C[3] : C[2], 0.8 * fade);
  });
  // 덩굴: 아래에서 위로 자라며 끝이 돌돌 말렸다가 펴진다
  const grow = ease.outBack(clamp(k / 0.45)), H = 16 * grow, curl = 2.6 * (1 - ease.outCubic(clamp((k - 0.2) / 0.4)));
  let px = 0, py = 0;
  const N = 28;
  for (let i = 0; i <= N; i++) {
    const u = i / N, y = -H * u, sway = Math.sin(u * 4 + 0.6) * 2.2 * u;
    let x = sway, yy = y;
    if (u > 0.7) {
      const cu = (u - 0.7) / 0.3, a = cu * curl * Math.PI;
      x += Math.sin(a) * 3 * cu; yy += (1 - Math.cos(a)) * 2 * cu;
    }
    const w = 1.6 * (1 - u * 0.6);
    for (let j = -w; j <= w; j += 0.5) p.blend(x + j, yy, Math.abs(j) > w - 0.6 ? C[0] : j < 0 ? C[3] : C[2], fade);
    if (i === Math.round(N * 0.45)) { px = x; py = yy; }
  }
  // 잎 두 장
  const lo = ease.outBack(clamp((k - 0.18) / 0.3));
  if (lo > 0) for (const s of [-1, 1]) {
    const L = 6.5 * lo, th = s > 0 ? -0.85 : Math.PI + 0.85;
    const cx = Math.cos(th), cy = Math.sin(th);
    p.each(px - L - 1, py - L - 1, px + L + 1, py + L + 1, (x, y, sx, sy) => {
      const dx = x + 0.5 - px, dy = y + 0.5 - py, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / (L * 0.42);
      if (u < 0 || u > 1) return;
      const half = Math.sin(Math.PI * u);
      if (Math.abs(v) > half) return;
      p.blendPx(sx, sy, Math.abs(v) < 0.15 ? C[2] : v * s < 0 ? C[3] : C[1], fade);
    });
  }
  // 봉오리 자리 번쩍
  if (k > 0.3 && k < 0.6) { const u = (k - 0.3) / 0.3; p.disc(0, -H - 1, 3.5 * (1 - u) + 0.5, (d) => (d < 0.5 ? WHITE : G[2]), 1 - u); }
  // 빛가루
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + R.range(-1.4, 1.4), v = R.range(8, 15), life = R.range(0.5, 0.9), u = clamp(k / life);
    if (u >= 1) continue;
    const d = 2 + v * ease.outQuad(u);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 6 * u * u - 2, u < 0.3 ? WHITE : i % 3 ? C[3] : G[2], 1 - u);
  }
}
