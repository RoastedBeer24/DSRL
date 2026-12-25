// 태엽 공중 도시: 쇠 불티 (렌치를 휘두르거나 톱니가 궤도에 들어설 때). 오른쪽을 본다(게임이 돌린다).
// 하얀 마찰 섬광 → 앞쪽 부채꼴로 쇳불티가 길게 늘어지며 튀고, 감속하며 아래로 처져 식는다(하양 → 금 → 주황).
// 0.45초. 색은 팔레트(어두운 → 밝은), 무작위는 시드로만.
import { fit, ease, WHITE, Rng, clamp, flyV, fly } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL clockwork sparks", desc: "Grinding sparks facing right: a white friction flash, a cone of stretched metal sparks that brake, droop and cool,.",
  tags: ["dsrl", "sparks", "metal", "one-shot"],
  size: [112, 104], density: 2, origin: [20, 44], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a4a10", "#ff9a3a", "#ffd890", "#ffffff"], seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 마찰 섬광: 앞으로 찢어진 별
  if (t < 0.09) {
    const f = 1 - t / 0.09;
    p.disc(0, 0, 2.5 + 2 * f, WHITE, 0.95);
    for (let j = 1; j <= 7 * f + 2; j++) p.blend(j, 0, j < 4 ? WHITE : C[3], 1 - j / (7 * f + 3));
    for (let j = 1; j <= 3 * f + 1; j++) { p.blend(0, j, C[3], 0.8 * f); p.blend(0, -j, C[3], 0.8 * f); }
    p.glow(2, 0, 12, C[3], 0.8 * f);
  }
  // 불티: 빠르게 튀어 나가 감속하고 아래로 처진다. 속도만큼 길게 늘어진다
  for (let i = 0; i < 18; i++) {
    const a = R.range(-0.85, 0.85), v = R.range(70, 170), st = R.range(0, 0.06), life = R.range(0.18, 0.38);
    const s = t - st;
    if (s <= 0 || s >= life) continue;
    const u = s / life, drag = 3, g = 130;
    const [x, y] = fly(0, 0, Math.cos(a) * v, Math.sin(a) * v, s, g, drag);
    const [vx, vy] = flyV(Math.cos(a) * v, Math.sin(a) * v, s, g, drag);
    const sp = Math.hypot(vx, vy), L = Math.min(9, sp * 0.05) + 1;
    const hc = u < 0.3 ? WHITE : u < 0.65 ? C[3] : C[2];
    for (let j = 0; j <= L; j++) {
      const q = j / (L + 1);
      p.blend(x - (vx / sp) * j, y - (vy / sp) * j, j === 0 ? hc : q < 0.5 ? C[3] : C[2], (1 - u * 0.7) * (1 - q));
    }
    p.light(x, y, C[2], 0.25 * (1 - u));
  }
}
