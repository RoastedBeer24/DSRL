// 실바(플레이어) 도약이 내려앉는 자리: 땅에 큰 꽃 한 송이가 활짝 핀다(위에서 본 꽃). 여덟 장 꽃잎이 겹겹이
// 펴지며 밀려나고, 가운데 호박빛 꽃술이 터지듯 빛나며, 꽃잎은 끝에서 흩날려 떨어진다. 바깥으로 연두 바람결 고리.
// 0.6초. 꽃이 터지는 반지름은 게임이 정한다(시트 반지름 약 24).
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva bloom", desc: "A flower blooms on landing, seen from above: eight petals unfold in layers, an amber stamen core bursts bright, petals scatter, a lime wind ring spreads.",
  tags: ["dsrl", "forest", "flower", "burst", "one-shot"],
  size: [124, 128], density: 2, origin: [62, 64], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], gold: ["#c86a10", "#ffb040", "#ffe8a0"], leaf: ["#2f6e22", "#7ac84a", "#c8f08a"], seed: 7 },
};

function petal(p, x, y, th, L, W, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th);
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x, dy = ly + 0.5 - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / W;
    if (u < 0 || u > 1) return;
    const half = Math.sin(Math.PI * Math.pow(u, 0.7));
    if (Math.abs(v) > half) return;
    const q = Math.abs(v) / half;
    p.blendPx(sx, sy, u < 0.25 ? C[3] : q > 0.78 ? C[1] : u > 0.8 && q < 0.4 ? C[3] : C[2], a);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), Lf = fit(o.leaf, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const open = ease.outBack(clamp(k / 0.35)), fade = 1 - ease.inQuad(clamp((k - 0.45) / 0.52));
  // 바람결 고리
  const wr = 6 + 22 * ease.outCubic(clamp(k / 0.7));
  for (let i = 0; i < 40; i++) {
    const a = i * Math.PI * 2 / 40;
    if ((i + Math.floor(k * 12)) % 5 === 0) continue;
    p.blend(Math.cos(a) * wr, Math.sin(a) * wr * 0.9, i % 2 ? Lf[2] : Lf[1], 0.8 * (1 - ease.inQuad(clamp(k / 0.8))));
  }
  // 바깥 꽃잎 8, 안쪽 꽃잎 8 (엇갈림)
  for (const [n, L, W, off, lag] of [[8, 13, 5.5, 0, 0], [8, 8.5, 4.2, Math.PI / 8, 0.06]]) {
    const op = ease.outBack(clamp((k - lag) / 0.33));
    if (op <= 0) continue;
    for (let i = 0; i < n; i++) {
      const a = off + i * Math.PI * 2 / n + k * 0.6;
      const scatter = clamp((k - 0.4) / 0.5), d = 1 + 16 * ease.inQuad(scatter) * (lag ? 0.6 : 1);
      petal(p, Math.cos(a) * d, Math.sin(a) * d, a + scatter * 2.5 * (i % 2 ? 1 : -1), L * op * (1 - 0.4 * scatter), W * op, C, fade);
    }
  }
  // 꽃술
  const cr = 3.5 * open * (1 - 0.5 * clamp((k - 0.5) / 0.4));
  if (cr > 0.4) p.disc(0, 0, cr, (d) => (d < 0.4 ? WHITE : d < 0.75 ? G[2] : G[1]), fade);
  for (let i = 0; i < 10; i++) {
    const a = i * Math.PI * 2 / 10 + 0.3, d = cr + 1.2;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, G[2], fade * 0.9);
  }
  if (k < 0.15) p.disc(0, 0, 9 * (1 - k / 0.15) + 1, (d) => (d < 0.5 ? WHITE : C[3]), 0.9 * (1 - k / 0.15));
  // 흩날리는 꽃가루
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(14, 24), life = R.range(0.6, 0.95), u = clamp((k - 0.1) / life);
    if (u <= 0 || u >= 1) continue;
    const d = 4 + v * ease.outQuad(u);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 5 * u * u, u < 0.3 ? WHITE : G[2], 1 - u);
  }
}
