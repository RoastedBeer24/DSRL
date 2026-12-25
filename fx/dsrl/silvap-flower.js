// 실바(플레이어) 버스트 '세계수 개화'의 꽃 한 송이(정면 위에서 본 꽃): 연두 싹이 맺히고, 꽃잎 다섯 장이 겹으로
// 피어나며(바깥 진분홍, 안쪽 연분홍), 호박빛 꽃술이 반짝인다. 활짝 핀 채 잠깐 머물다 꽃잎이 떨어지며 옅어진다. 1.2초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva blossom", desc: "One World Tree blossom: a green bud forms, five petals open in two layers, an amber stamen twinkles, it holds open, then petals drop and fade.",
  tags: ["dsrl", "forest", "flower", "one-shot"],
  size: [72, 80], density: 2, origin: [36, 36], duration: 1.2, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], gold: ["#c86a10", "#ffb040", "#ffe8a0"], leaf: ["#2f6e22", "#7ac84a", "#c8f08a"], seed: 11 },
};

function petal(p, x, y, th, L, W, C, a, inner) {
  const cx = Math.cos(th), cy = Math.sin(th);
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x, dy = ly + 0.5 - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / W;
    if (u < 0 || u > 1) return;
    const half = Math.sin(Math.PI * Math.pow(u, 0.65));
    if (Math.abs(v) > half) return;
    const q = Math.abs(v) / half;
    // 끝이 살짝 패인 벚꽃잎
    if (u > 0.88 && q < 0.22) return;
    const c = inner ? (q > 0.8 ? C[2] : u < 0.35 ? WHITE : C[3]) : (q > 0.8 ? C[0] : u < 0.3 ? C[3] : q > 0.5 ? C[1] : C[2]);
    p.blendPx(sx, sy, c, a);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), Lf = fit(o.leaf, 3), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const bud = clamp(t / 0.12), op = ease.outBack(clamp((t - 0.1) / 0.3)), drop = clamp((t - 0.75) / 0.4), fade = 1 - ease.inQuad(drop);
  // 싹 (꽃받침)
  if (op < 1) for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + i * Math.PI * 2 / 5;
    petal(p, 0, 0, a, 4 * bud, 2.2 * bud, [Lf[0], Lf[0], Lf[1], Lf[2], Lf[2]], 1 - op, false);
  }
  for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + i * Math.PI * 2 / 5 + 0.1 * Math.sin(t * 6 + i);
    const fall = ease.inQuad(clamp((drop - i * 0.06) / 0.8));
    const dx = Math.cos(a) * 9 * fall + Math.sin(i * 2.3) * 3 * fall, dy = Math.sin(a) * 4 * fall + 12 * fall * fall;
    petal(p, dx, dy, a + fall * 2 * (i % 2 ? 1 : -1), 11 * op * (1 - 0.3 * fall), 6.5 * op, C, fade, false);
  }
  for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + (i + 0.5) * Math.PI * 2 / 5;
    petal(p, 0, 0, a, 6.5 * op, 3.6 * op, C, fade * (1 - drop), true);
  }
  // 꽃술: 가운데 금빛과 둘레 점 (반짝임)
  if (op > 0.2) {
    p.disc(0, 0, 2.4 * op, (d) => (d < 0.45 ? WHITE : G[2]), fade);
    for (let i = 0; i < 8; i++) {
      const a = i * Math.PI / 4 + t * 2, d = 3.6 * op;
      p.blend(Math.cos(a) * d, Math.sin(a) * d, (i + Math.floor(t * 10)) % 3 ? G[1] : WHITE, fade);
    }
  }
  if (t > 0.1 && t < 0.26) { const u = (t - 0.1) / 0.16; p.disc(0, 0, 7 * (1 - u) + 1, (d) => (d < 0.5 ? WHITE : C[3]), 0.8 * (1 - u)); }
  // 꽃가루가 조금 떠오른다
  for (let i = 0; i < 6; i++) {
    const life = R.range(0.5, 0.8), st = R.range(0.2, 0.5), u = clamp((t - st) / life);
    if (u <= 0 || u >= 1) continue;
    p.blend(R.range(-6, 6) + Math.sin(u * 6 + i) * 2, -3 - 12 * u, u < 0.3 ? WHITE : G[2], 1 - u);
  }
}
