// 세계수의 숲 중간보스 버섯 지휘자: 작은 버섯이 자라 터진다. 흙이 들썩이며 줄기가 솟고, 흰 점박이 갓이 부풀며
// 통통 흔들리다가, 1.3초 째에 납작 눌렸다 '퐁' 하고 포자를 뿜으며 사라진다(그 자리에서 탄이 터진다). 1.7초.
// 갓·줄기는 불투명 도트(외곽선 있음), 포자와 빛은 진짜 알파.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL forest sprout", desc: "A little mushroom sprouts: soil heaves, a stem rises, a white-spotted cap swells and wobbles, then at 1.3 s it squashes and pops in a puff of spores.",
  tags: ["dsrl", "forest", "nature", "one-shot"],
  size: [96, 112], density: 2, origin: [48, 80], duration: 1.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a1a04", "#b86a10", "#f0b030", "#ffe890", "#ffffff"], seed: 2 },
};

const POP = 1.3, STEM = hex("#f0e6d0"), STEM2 = hex("#b8a888"), EDGE = hex("#2a1408"), SOIL = hex("#4a3420"), SOIL2 = hex("#2a1e12");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  // 흙더미
  const sf = 1 - clamp((t - POP) / 0.3);
  if (sf > 0) p.each(-7, -3, 7, 1, (x, y, sx, sy) => { const d = (x / 7) ** 2 + ((y + 0.5) / 2.5) ** 2; if (d <= 1) p.blendPx(sx, sy, y < -1 ? SOIL : SOIL2, sf); });
  if (t < POP) {
    const g = ease.outBack(clamp(t / 0.7)), wob = t > 0.6 ? Math.sin(t * 22) * 0.12 * (1 - clamp((t - 1.0) / 0.3)) : 0;
    const sq = t > 1.15 ? 1 - 0.3 * ease.inQuad(clamp((t - 1.15) / 0.15)) : 1;   // 터지기 전 납작
    const H = 10 * g * sq, cw = 9 * g * (1 + wob) * (2 - sq), ch = 6.5 * g * sq;
    // 줄기
    for (let y = 0; y > -H; y--) for (let x = -2; x <= 2; x++) p.put(p.cellX(x, y - 1), p.cellY(x, y - 1), Math.abs(x) === 2 ? EDGE : x > 0 ? STEM2 : STEM, 1);
    // 갓: 반타원, 외곽선 + 흰 점
    if (cw > 1) p.each(-cw - 1, -H - ch - 2, cw + 1, -H + 1, (x, y, sx, sy) => {
      const dx = x / cw, dy = (y + H) / ch, d = dx * dx + dy * dy;
      if (y > -H + 0.5 || d > 1.25) return;
      const spot = [[-0.45, -0.5], [0.3, -0.65], [0.55, -0.2], [-0.1, -0.2]].some(([a, b]) => (dx - a) ** 2 + (dy - b) ** 2 < 0.035 * 1.6);
      p.put(sx, sy, d > 0.85 ? EDGE : spot ? WHITE : dy < -0.6 ? C[3] : dx > 0.3 ? C[1] : C[2], 1);
    });
    p.glow(0, -H - 2, 8, C[2], 0.2 * g);
  } else {
    // 퐁: 섬광 + 포자 구름 + 튀는 포자
    const u = clamp((t - POP) / (D - POP));
    if (u < 0.15) { p.disc(0, -8, 6, WHITE, 0.9 * (1 - u / 0.15)); p.glow(0, -8, 16, C[3], 0.7); }
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2 + R.range(-0.3, 0.3), x = Math.cos(a) * 8 * ease.outQuart(u), y = -8 + Math.sin(a) * 6 * ease.outQuart(u) - 5 * u;
      p.disc(x, y, 3 + 3 * u, (dd, an) => (Math.sin(an) < -0.3 ? C[3] : C[2]), 0.55 * (1 - u));
    }
    for (let i = 0; i < 10; i++) {
      const a = R.range(0, Math.PI * 2), sp = R.range(8, 16), x = Math.cos(a) * sp * ease.outCubic(u), y = -8 + Math.sin(a) * sp * ease.outCubic(u) - 6 * u;
      p.blend(x, y, u < 0.3 ? WHITE : C[3], 1 - u);
      p.light(x, y, C[2], 0.25 * (1 - u));
    }
  }
}
