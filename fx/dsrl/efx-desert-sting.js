// 태양의 사막: 전갈 독침 (독침이 나가는 순간, 보스에서). 오른쪽을 본다(게임이 조준 방향으로 돌린다).
// 꼬리 끝처럼 휜 독침의 빛이 앞으로 찌르듯 길게 뻗고(하얀 심지 → 붉은 날), 끝에서 독 방울이 튄다. 0.3초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL desert sting", desc: "A scorpion's sting facing right: a hooked needle of light thrusts forward, white core to red edge, venom droplets flick off the tip.",
  tags: ["dsrl", "sting", "thrust", "one-shot"],
  size: [136, 64], density: 2, origin: [20, 32], duration: 0.32, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0608", "#8a1a1a", "#ff5040", "#ffb0a0", "#ffffff"], seed: 4, venom: ["#2a5a10", "#7aef5a", "#d0ffb0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), V = fit(o.venom, 3), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  const L = 6 + 34 * ease.outExpo(clamp(t / 0.08)), fade = 1 - ease.inQuad(clamp((t - 0.06) / 0.22));
  // 독침: 뿌리는 굵고 끝은 바늘. 뿌리 쪽이 살짝 아래로 휜다(꼬리에서 나온 듯)
  p.each(-3, -6, L + 2, 6, (x, y, sx, sy) => {
    if (x < 0 || x > L) return;
    const q = x / L, mid = 2.5 * (1 - q) ** 2, half = 2.6 * (1 - q) + 0.3;
    const e = Math.abs(y - mid) / half;
    if (e > 1) return;
    p.blendPx(sx, sy, e < 0.35 && q < 0.85 ? WHITE : e < 0.7 ? C[3] : C[2], fade * (1 - q * 0.3));
  });
  // 끝의 반짝임
  const f = 1 - clamp(t / 0.14);
  if (f > 0) { p.disc(L, 0, 1.5 + f, WHITE, f); p.glow(L, 0, 8, C[3], 0.6 * f); }
  // 뿌리 고리
  const u = clamp(t / 0.2);
  if (u < 1) sring(p, 2 + 6 * ease.outExpo(u), 1, C[3], 0.8 * (1 - u));
  // 독 방울: 끝에서 앞쪽으로 튄다
  for (let i = 0; i < 5; i++) {
    const a = R.range(-0.6, 0.6), v = R.range(8, 15), st = 0.06 + R.range(0, 0.04);
    const s = clamp((t - st) / 0.22);
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outQuart(s), x = 40 + Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, s < 0.4 ? V[2] : V[1], 1 - s);
    p.blend(x - Math.cos(a), y - Math.sin(a), V[0], 0.5 * (1 - s));
  }
}
