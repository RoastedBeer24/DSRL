// 네페르 순간이동(떠남): 몸이 금빛 빛기둥으로 하얗게 타오르다가 빛가루와 모래알로 흩어져 위로 흩날린다.
// 발밑에 짧은 빛살 고리가 한 번 번지고, 모래알은 아래로 사르르 떨어진다. 0.45초. 중심은 기체 판정점.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer sun scatter", desc: "The body flares into a white-gold light pillar, then bursts into light motes and sand that drift upward; a short ray ring at the feet, sand trickles down.",
  tags: ["dsrl", "teleport", "sun", "one-shot"],
  size: [88, 120], density: 2, origin: [44, 64], duration: 0.45, loop: false, fps: 30, bg: "dark",
  // 짙은 금, 금, 연금, 모래
  options: { palette: ["#b0600c", "#ffc030", "#fff0a0", "#e8b870"], seed: 21 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.98) return;
  // 빛기둥: 몸 모양의 타원이 하얗게 → 가늘어지며 사라진다
  const pk = clamp(1 - k / 0.35);
  if (pk > 0) {
    const w = 6 * (0.4 + 0.6 * pk), h = 16;
    p.each(-8, -18, 8, 16, (x, y, px, py) => {
      const q = Math.hypot((x + 0.5) / w, (y + 0.5) / h);
      if (q > 1) return;
      p.blendPx(px, py, q < 0.5 ? WHITE : q < 0.8 ? C[2] : C[1], pk * (q < 0.8 ? 1 : 0.6));
    });
  }
  // 발밑 빛살 고리
  const rk = ease.outCubic(clamp(k / 0.6));
  p.ring(0, 14, 4 + 14 * rk, 1, C[1], 0.7 * (1 - rk));
  for (let i = 0; i < 8; i++) {
    const a = i * TAU / 8, d0 = 5 + 12 * rk;
    for (let d = d0; d < d0 + 3; d += 0.5) p.blend(Math.cos(a) * d, 14 + Math.sin(a) * d * 0.4, C[2], 0.6 * (1 - rk));
  }
  // 빛가루·모래: 몸 자리에서 터져 위로
  for (let i = 0; i < 40; i++) {
    const sx = R.range(-6, 6), sy = R.range(-16, 14), sand = i % 3 === 0;
    const a = sand ? R.range(0.3, Math.PI - 0.3) : -Math.PI / 2 + R.range(-1.1, 1.1);
    const v = sand ? R.range(4, 10) : R.range(10, 26), delay = R.range(0, 0.25);
    const q = clamp((k - delay) / (1 - delay));
    if (q <= 0 || q >= 1) continue;
    const d = v * ease.outQuad(q), x = sx + Math.cos(a) * d + Math.sin(q * 8 + i) * 1.5 * q, y = sy + Math.sin(a) * d + (sand ? 10 * q * q : -4 * q);
    const c = q < 0.15 ? WHITE : sand ? C[3] : i % 2 ? C[2] : C[1];
    p.blend(x, y, c, 1 - q * q);
  }
}
