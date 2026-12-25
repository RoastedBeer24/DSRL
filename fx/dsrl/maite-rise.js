// 마이트(스핑크스 판관): 상형문자 석판이 떠오르는 순간 (0.55초). 석판(가로 hw, 세로 hh 반 크기) 둘레에서 모래알이
// 소용돌이치며 빨려 들고, 금빛 선이 네 변을 따라 그어지며, 가운데에 청금석 빛이 한 번 고였다 퍼진다. 석판 몸은 게임이 그린다.
// 색: palette(모래, 어두운 → 밝은), glyph(기호 빛)
import { fit, ease, clamp, Rng, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite tablet rise", desc: "Sand motes spiral into a rectangle, gold light traces its four edges, a lapis glow gathers in the middle and blooms; the stone tablet itself is drawn by the game.",
  tags: ["dsrl", "desert", "spawn", "one-shot"],
  size: [112, 120], density: 2, origin: [56, 60], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a3a14", "#a87a3a", "#e8c470", "#fff0c0", "#ffffff"],
    glyph: ["#1a3a9a", "#4a7cff", "#8ad4ff", "#e0f4ff"], hw: 13, hh: 16, seed: 3,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.glyph, 4), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const R = new Rng(o.seed), hw = o.hw, hh = o.hh;
  // 빨려 드는 모래알
  for (let i = 0; i < 34; i++) {
    const a0 = R.range(0, TAU), r0 = R.range(18, 28), d = R.range(0, 0.25), life = R.range(0.25, 0.4);
    const u = clamp((t - d) / life);
    if (u <= 0 || u >= 1) continue;
    const a = a0 + 2.2 * ease.inQuad(u), r = r0 * (1 - ease.inQuad(u)) + 4;
    const x = Math.cos(a) * r * (hw / hh + 0.2), y = Math.sin(a) * r;
    p.blend(x, y, u > 0.7 ? C[3] : C[2], 0.9 * (1 - u * 0.4));
    p.blend(x - Math.cos(a + 1.6), y - Math.sin(a + 1.6), C[1], 0.5 * (1 - u));
  }
  // 네 변을 따라 그어지는 금빛 선 (위 가운데에서 시작해 양쪽으로)
  const s = clamp((t - 0.05) / 0.3);
  const fade = 1 - clamp((t - 0.38) / 0.17);
  if (s > 0 && fade > 0) {
    const per = 2 * (2 * hw + 2 * hh), L = per / 2 * ease.outCubic(s);
    const walk = (dir) => {
      let x = 0, y = -hh, left = L;
      const seq = dir > 0 ? [[hw, -hh], [hw, hh], [0, hh]] : [[-hw, -hh], [-hw, hh], [0, hh]];
      for (const [tx, ty] of seq) {
        const len = Math.hypot(tx - x, ty - y), n = Math.ceil(len);
        for (let j = 0; j <= n && left > 0; j++, left -= len / n) {
          const px = x + (tx - x) * j / n, py = y + (ty - y) * j / n;
          p.blend(px, py, left < 3 ? WHITE : C[3], 0.95 * fade);
          p.blend(px + Math.sign(px) * 0.6, py + Math.sign(py) * 0.6, C[2], 0.4 * fade);
        }
        x = tx; y = ty;
        if (left <= 0) break;
      }
    };
    walk(1); walk(-1);
  }
  // 가운데 청금석 빛: 고였다(0.15~0.35) 퍼진다
  const g = clamp((t - 0.12) / 0.25), b = clamp((t - 0.32) / 0.2);
  if (g > 0 && b < 1) {
    const r = 2 + 4 * ease.outQuad(g) + 10 * ease.outCubic(b);
    p.disc(0, 0, r, G[1], 0.35 * (1 - b));
    p.disc(0, 0, r * 0.55, G[2], 0.55 * (1 - b));
    p.disc(0, 0, r * 0.25, G[3], 0.8 * (1 - b));
    if (b > 0) p.ring(0, 0, r + 2, 1, G[2], 0.8 * (1 - b));
  }
}
