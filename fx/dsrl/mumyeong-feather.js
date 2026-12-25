// 무명객 기본 공격 '바람깃'(반복): 오른쪽으로 날아가는 흰 깃 한 장. 깃대는 희고 깃 가장자리로 갈수록 옥빛,
// 뒤쪽 깃가지는 바람에 갈라진다. 깃 뒤로 바람결 두 줄이 물결치며 흐르고 흰 가루가 떨어진다. 망점 없이 진짜 알파.
import { fit, WHITE, clamp, cycle, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mumyeong wind feather", desc: "A white feather riding the wind to the right, looping: white quill, vanes cooling to jade at the edge, barbs split at the back, two wind streaks rippling behind, pale dust falling off.",
  tags: ["dsrl", "wind", "feather", "projectile", "loop"],
  size: [72, 28], density: 2, origin: [48, 14], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  // 바람결: 깃 뒤로 벌어지며 물결친다 (앞은 밝고 뒤로 갈수록 옅다)
  for (let s = -1; s <= 1; s += 2) {
    for (let x = -22; x <= -5; x += 0.5) {
      const q = (-5 - x) / 17;
      const y = s * (1.8 + 2.4 * q) + Math.sin(ph + q * 5 + s * 1.3) * 1.2 * q;
      p.blend(x, y, q < 0.25 ? C[4] : q < 0.6 ? C[3] : C[2], 0.75 * (1 - q) ** 1.4);
    }
  }
  // 깃: 깃대(y≈0)를 가운데로 위가 넓고 아래가 좁은 날개꼴
  p.each(-11, -5, 11, 5, (x, y, sx, sy) => {
    const u = clamp((x + 11) / 21);                           // 0 뒤끝 → 1 앞끝
    const cy = 0.7 * Math.sin(Math.PI * u) - 0.35;
    const half = (y < cy ? 4.0 : 2.8) * Math.sin(Math.PI * Math.pow(u, 0.72)) + 0.25;
    const ay = Math.abs(y - cy);
    if (ay > half) return;
    const barb = ((x + ay * 1.4 + ph * 0.95) % 3.2 + 3.2) % 3.2;
    if (u < 0.42 && barb > 2.2 && ay > 1) return;             // 뒤쪽 깃가지가 갈라진다
    const q = ay / half;
    const c = u > 0.9 || q < 0.26 ? WHITE : q < 0.58 ? C[4] : q < 0.84 ? C[3] : C[2];
    p.blendPx(sx, sy, c, q > 0.84 ? 0.8 : 1);
  });
  // 깃대: 흰 줄이 뒤로 조금 빠져나온다
  for (let x = -13; x <= 10; x++) { const u = clamp((x + 11) / 21); p.blend(x, Math.round(0.7 * Math.sin(Math.PI * u) - 0.35), WHITE, 1); }
  // 흰 가루
  cycle(t, meta.duration, 5, o.seed + 19, (g) => g.range(0.18, 0.3), (age, L, r) => {
    const u = age / L, x = -9 - 10 * u - r.range(0, 3), y = r.range(-4, 4) + Math.sin(ph + r.range(0, 6)) * u * 1.5;
    p.blend(x, y, u < 0.4 ? WHITE : C[3], 0.9 * (1 - u));
  });
}
