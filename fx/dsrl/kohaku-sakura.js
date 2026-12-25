// 코하쿠 대시 '벚꽃 순간이동': 사라지는 자리와 나타나는 자리에 터지는 벚꽃잎. 한 번 재생.
// 가운데 분홍 빛이 번쩍 오므라들고, 꽃잎 열두 장이 둥글게 흩어지며 돌다가 조금 가라앉고 진짜 알파로 옅어진다.
// 꽃잎은 흰 심지 → 연분홍 → 분홍 → 진분홍 테의 작은 물방울 모양. 무작위는 seed 로 고정한 rand 만 쓴다.
import { fit, ease, rand, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL kohaku sakura", desc: "A cherry blossom puff for a teleport: a soft pink flash pinches in while twelve petals scatter in a ring, tumble, sink a little and fade.",
  tags: ["dsrl", "nature", "one-shot"],
  size: [96, 96], origin: [48, 48], density: 2, duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a1f4f", "#d94f8a", "#ff8ab8", "#ffd3e6", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const N = 12;
  const petals = [];
  for (let i = 0; i < N; i++) {
    const a = (i / N) * Math.PI * 2 + (rand(o.seed, i, 1) - 0.5) * 0.5;
    const far = 11 + rand(o.seed, i, 2) * 9;
    const d = far * ease.outCubic(Math.min(1, k * 1.6));
    const sink = 5 * k * k;                                  // 흩어진 뒤 조금씩 가라앉는다
    const spin = a * 2 + k * (6 + rand(o.seed, i, 3) * 6) * (i % 2 ? 1 : -1);
    const size = 1.7 + rand(o.seed, i, 4) * 0.9;
    petals.push({ x: Math.cos(a) * d, y: Math.sin(a) * d * 0.85 + sink, spin, size });
  }
  const fade = k < 0.6 ? 1 : 1 - (k - 0.6) / 0.37;
  const flash = k < 0.14 ? 1 : 0;                // 가운데 빛: 처음에 크다가 오므라든다
  const fr = 9 * (1 - ease.inCubic(Math.min(1, k / 0.14)));
  paint(p, -24, -24, 24, 24, (x, y) => {
    let best = null;
    for (const q of petals) {
      // 꽃잎: spin 방향으로 길쭉한 물방울. 앞이 둥글고 끝이 갈라진다
      const dx = x - q.x, dy = y - q.y;
      const u = dx * Math.cos(q.spin) + dy * Math.sin(q.spin);
      const v = -dx * Math.sin(q.spin) + dy * Math.cos(q.spin);
      const L = q.size * 1.6, Wd = q.size;
      const e = (u / L) * (u / L) + (v / (Wd * (0.75 + 0.25 * (u / L + 1) / 2))) ** 2;
      if (e > 1.15) continue;
      if (u > L * 0.7 && Math.abs(v) < 0.5) continue;        // 꽃잎 끝의 갈라진 홈
      // 옅어질수록 한 단계씩 진한 분홍으로 내려 회색으로 바래 보이지 않게 한다
      const s = fade > 0.75 ? 0 : 1;
      const c = k < 0.3 && e < 0.15 ? C[4] : e < 0.35 ? C[3 - s] : e < 0.8 ? C[2 - s] : C[1 - s];
      if (!best || e < best[2]) best = [c, fade, e];
    }
    if (best) return [best[0], best[1]];
    if (flash > 0) {
      const r = Math.hypot(x, y * 1.1);
      if (r < fr) {
        const v = r / fr;
        return [v < 0.35 ? WHITE : v < 0.7 ? C[3] : C[2], 1];
      }
    }
  });
}
