// 태엽 공중 도시: 증기 분출 (증기 기둥이 내리꽂힐 때 배관 끝과 닿는 곳에서). 하얀 쉿 소리 같은 짧은 분사 뒤
// 뭉게뭉게한 증기 덩이 여럿이 부풀며 퍼지고 위가 밝게 빛을 받으며 옅어진다. 망점 없이 진짜 알파. 0.9초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL clockwork steam", desc: "A steam burst: a hissing white jet, then billowing puffs that swell outward, lit on top, thinning away.",
  tags: ["dsrl", "steam", "smoke", "one-shot"],
  size: [128, 112], density: 2, origin: [64, 64], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a3028", "#7a6a5a", "#c8b8a0", "#f4ead8", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 분사 순간
  if (t < 0.1) {
    const f = 1 - t / 0.1;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.85 * f);
    p.glow(0, 0, 12, C[3], 0.4 * f);
  }
  // 증기 덩이: 여러 겹 옅은 원판이 겹쳐 뭉게구름이 된다. 위(빛 받는 쪽)가 밝다
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2 + R.range(-0.3, 0.3), v = R.range(1, 19), st = R.range(0, 0.15), r0 = R.range(2.5, 4.5), life = R.range(0.55, 0.85);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 2 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d - 5 * s;
    const r = r0 + 5 * ease.outCubic(s), al = (1 - ease.inQuad(s)) * 0.3;
    p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.3 && q > 0.4 ? C[3] : C[2]), (q) => al * (1 - q * q));
    if (s < 0.4) p.disc(x - 1, y - 1, r * 0.4, WHITE, al * (1 - s / 0.4));
  }
  // 가운데 짙은 김
  const c = clamp(t / 0.55);
  if (c < 1) p.disc(0, -3 * c, 5 + 6 * c, (q) => (q < 0.4 ? WHITE : C[3]), (q) => 0.55 * (1 - c) * (1 - q * q));
}
