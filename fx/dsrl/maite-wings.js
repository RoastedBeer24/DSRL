// 마이트(스핑크스 판관): 매 날개를 활짝 편다 (1.4초, 최후의 심판의 시작). 원점은 등. 금빛 깃털 날개 둘이 몸 뒤에서 위로
// 펼쳐지며(0~0.35) 깃털 끝이 빛나고, 날갯짓 바람에 깃털 몇 장이 흩날리다, 날개는 빛으로 흐려진다
// 색: palette(금 깃털, 어두운 → 밝은), glyph(청금석 끝 깃)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite falcon wings", desc: "Two great golden falcon wings sweep open upward from behind, feather tips glowing, loose feathers flutter off in the gust, then the wings fade to light.",
  tags: ["dsrl", "desert", "holy", "one-shot"],
  size: [360, 220], density: 2, origin: [180, 132], duration: 1.4, loop: false, fps: 24, bg: "dark",
  options: {
    palette: ["#5a3a10", "#9a6a22", "#d8a840", "#ffd870", "#fff4c4"],
    glyph: ["#1a3a9a", "#4a7cff", "#8ad4ff", "#e0f4ff"], seed: 2,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.glyph, 4), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  const open = ease.outBack(clamp(t / 0.35)), fade = 1 - clamp((t - 0.8) / 0.55);
  for (const sd of [-1, 1]) {
    // 깃 14장: 어깨에서 바깥 위로 부채꼴. 바깥 깃이 길다
    for (let i = 0; i < 14; i++) {
      const u = i / 13;
      const ang = (-Math.PI / 2) + sd * (0.25 + 1.25 * u * open) - sd * 0.15 * (1 - open);
      const L = (26 + 52 * Math.sin(u * Math.PI * 0.55 + 0.2)) * (0.5 + 0.5 * open);
      const bx = sd * 6, by = -4;
      const n = Math.ceil(L);
      for (let d = 0; d <= n; d++) {
        const f = d / n;
        const w = 1 + 2.5 * Math.sin(f * Math.PI) * (0.6 + 0.4 * u);
        const x = bx + Math.cos(ang) * d + sd * 4 * f * f, y = by + Math.sin(ang) * d + 6 * f * f;
        const col = f > 0.88 ? (u > 0.6 ? G[2] : C[4]) : f > 0.6 ? C[3] : f > 0.3 ? C[2] : C[1];
        for (let k = -w; k <= w; k += 0.7) {
          const nx = -Math.sin(ang) * k, ny = Math.cos(ang) * k;
          p.blend(x + nx, y + ny, Math.abs(k) > w - 0.8 ? C[0] : col, 0.92 * fade);
        }
        if (f > 0.9 && t < 0.55) p.blend(x, y, WHITE, (1 - t / 0.55) * fade);
      }
    }
  }
  // 흩날리는 깃털
  for (let i = 0; i < 10; i++) {
    const sd = i % 2 ? 1 : -1, x0 = sd * R.range(30, 70), y0 = R.range(-60, -20), d = R.range(0.25, 0.5), life = R.range(0.6, 0.85);
    const u = clamp((t - d) / life);
    if (u <= 0 || u >= 1) continue;
    const x = x0 + sd * 20 * u + Math.sin(u * 8 + i) * 4, y = y0 + 34 * u;
    const a = Math.sin(u * 8 + i) * 0.8;
    for (let k = -3; k <= 3; k++) p.blend(x + Math.sin(a) * k, y + Math.cos(a) * k, Math.abs(k) == 3 ? C[2] : C[4], 0.9 * (1 - u));
  }
}
