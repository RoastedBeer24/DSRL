// 실바(플레이어) 기본 공격 꽃씨(반복): 오른쪽으로 날아가는 작은 꽃 한 송이.
// 분홍 꽃잎 다섯 장이 바람개비처럼 돌고(안쪽은 연분홍 → 흰빛), 가운데 호박빛 씨앗이 빛난다.
// 뒤로 연두 꽃받침과 짧은 줄기가 끌리고, 금빛 꽃가루가 흩어진다. 반투명은 진짜 알파.
import { fit, WHITE, clamp, cycle, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva flower seed", desc: "A tiny flying blossom, looping: five pink petals spinning like a pinwheel around a glowing amber seed, a green sepal and stem trailing behind, gold pollen falling off.",
  tags: ["dsrl", "forest", "flower", "projectile", "loop"],
  size: [56, 36], density: 2, origin: [36, 18], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], leaf: ["#2a5a1a", "#7ac84a", "#c8f08a"], core: ["#c86a10", "#ffb040", "#ffe8a0"] },
};

function petal(p, x, y, th, L, W, C) {
  const cx = Math.cos(th), cy = Math.sin(th);
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x, dy = ly + 0.5 - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / W;
    if (u < 0 || u > 1) return;
    const half = Math.sin(Math.PI * Math.pow(u, 0.8));     // 밑은 좁고 끝은 둥글다
    if (Math.abs(v) > half) return;
    const q = Math.abs(v) / half;
    const c = u < 0.3 ? C[3] : q > 0.75 ? C[1] : v < 0 ? C[3] : C[2];
    p.blendPx(sx, sy, c, q > 0.85 ? 0.75 : 1);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), L = fit(o.leaf, 3), S = fit(o.core, 3), ph = (t / meta.duration) * Math.PI * 2;
  // 줄기와 꽃받침: 뒤로 끌린다 (살짝 흔들림)
  for (let x = -11; x <= -2; x++) {
    const y = Math.round(Math.sin(ph + x * 0.5) * 0.6 * ((-x) / 11));
    p.blend(x, y, x > -5 ? L[1] : L[0], clamp((x + 12) / 6));
  }
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) p.blend(-2 - i, s * (0.5 + i * 0.5) + Math.sin(ph) * 0.3 * s, i < 2 ? L[2] : L[1], 1 - i * 0.18);
  // 꽃잎 다섯 장: 돈다
  for (let i = 0; i < 5; i++) petal(p, 0.5, 0, ph + i * (Math.PI * 2 / 5), 5.2, 2.5, C);
  // 씨앗
  p.disc(0.5, 0, 2.2, (d) => (d < 0.45 ? WHITE : d < 0.8 ? S[2] : S[1]), 1);
  p.blend(0, -1, WHITE, 1);
  // 꽃가루
  cycle(t, meta.duration, 5, 31, (g) => g.range(0.2, 0.34), (age, Ln, r) => {
    const u = age / Ln, x = -6 - 9 * u - r.range(0, 2), y = r.range(-4, 4) + u * r.range(-2, 2);
    p.blend(x, y, u < 0.3 ? WHITE : S[2], 0.9 * (1 - u));
  });
}
