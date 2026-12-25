// 세계수의 숲 실바 '꽃바람': 꽃잎 회오리. 가운데서 꽃잎과 잎사귀가 소용돌이치며 바깥으로 흩날리고,
// 바람결 두 줄이 돌며 사라진다. 꽃잎 고리를 쏠 때. 계절마다 색 변형(여름 잎, 가을 단풍, 겨울 서리). 0.9초.
// 꽃잎은 진짜 알파의 작은 타원(밝은 면 + 그늘 면), 바람결은 옅은 호.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL forest petals", desc: "A petal whirl: petals and leaves spiral out from the center and drift away, two wind arcs turning and fading. Season variants by palette.",
  tags: ["dsrl", "forest", "nature", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0a20", "#c04a80", "#ff9ac8", "#ffe0ee", "#ffffff"], seed: 4 },
};

function petal(p, x, y, th, L, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th);
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx - x, dy = ly - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / (L * 0.55);
    const d = u * u + v * v;
    if (d > 1) return;
    p.blendPx(sx, sy, v < -0.2 ? C[3] : d > 0.6 ? C[1] : C[2], a);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.08) { p.disc(0, 0, 3, WHITE, 0.8 * (1 - t / 0.08)); p.glow(0, 0, 12, C[2], 0.5); }
  // 바람결: 두 줄이 돌면서 벌어진다
  for (let s = 0; s < 2; s++) {
    const u = clamp(k / 0.6);
    if (u >= 1) break;
    const r = 5 + 20 * ease.outCubic(u), a0 = s * Math.PI + u * 3;
    for (let j = 0; j < 22; j++) {
      const q = j / 22, a = a0 - q * 1.6;
      p.blend(Math.cos(a) * r * (1 - q * 0.2), Math.sin(a) * r * (1 - q * 0.2), q < 0.2 ? C[4] : C[3], (1 - q) * (1 - u) * 0.7);
    }
  }
  // 꽃잎: 나선으로 밀려나며 돌고, 살짝 내려앉는다
  for (let i = 0; i < 12; i++) {
    const a0 = (i / 12) * Math.PI * 2 + R.range(-0.2, 0.2), dist = R.range(14, 28), life = R.range(0.7, 1), spin = R.range(1.2, 2.2);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 3 + dist * ease.outCubic(s), a = a0 + spin * ease.outCubic(s);
    const x = Math.cos(a) * d, y = Math.sin(a) * d + 5 * s * s;
    petal(p, x, y, a + s * 8 + i, R.range(2.2, 3.2), C, 1 - ease.inQuad(s));
    if (s < 0.3) p.light(x, y, C[2], 0.25);
  }
}
