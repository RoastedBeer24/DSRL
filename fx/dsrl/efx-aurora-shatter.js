// 오로라 빙하 성채: 수정이 깨진다. 하얀 금이 번쩍 가고, 각진 얼음 파편이 돌며 흩어지고,
// 옅은 서리 김이 남았다가 사라진다. 서리 결계가 깨질 때, 눈덩이가 부서질 때(흰 변형) 등. 0.55초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurora shatter", desc: "A crystal shatters: a white crack flash, angular ice shards tumbling outward, a thin frost mist that lingers and fades.",
  tags: ["dsrl", "aurora", "ice", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c2a4a", "#2f7fcc", "#7fd0f0", "#d8f4ff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  // 금: 여섯 갈래 하얀 금이 순간 번쩍
  if (t < 0.1) {
    const f = 1 - t / 0.1;
    for (let i = 0; i < 6; i++) {
      const a = i * Math.PI / 3 + R.range(-0.25, 0.25), L = R.range(5, 8);
      let x = 0, y = 0;
      for (let j = 0; j < L; j++) { x += Math.cos(a + (j % 2 ? 0.4 : -0.4)); y += Math.sin(a + (j % 2 ? 0.4 : -0.4)); p.blend(x, y, j < 3 ? WHITE : C[3], f); }
    }
    p.disc(0, 0, 3, WHITE, 0.9 * f);
    p.glow(0, 0, 12, C[2], 0.6 * f);
  }
  // 서리 김
  if (k > 0.05) p.disc(0, 0, 5 + 7 * k, C[3], 0.1 * (1 - k));
  // 파편: 삼각형, 돌며 흩어지고 감속
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2 + R.range(-0.3, 0.3), sp = R.range(10, 18), life = R.range(0.6, 1);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 2 + sp * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 3 * s * s;
    const th = R.range(0, 6) + R.range(-14, 14) * s * D, sz = R.range(2.6, 4) * (1 - 0.4 * s);
    const pts = [0, 2.1, 4.2].map((q) => [x + Math.cos(th + q) * sz * (q ? 0.7 : 1.4), y + Math.sin(th + q) * sz * (q ? 0.7 : 1.4)]);
    p.each(x - 5, y - 5, x + 5, y + 5, (lx, ly, sx, sy) => {
      let inside = true;
      for (let j = 0; j < 3; j++) {
        const [ax, ay] = pts[j], [bx, by] = pts[(j + 1) % 3];
        if ((bx - ax) * (ly - ay) - (by - ay) * (lx - ax) < 0) { inside = false; break; }
      }
      if (inside) p.blendPx(sx, sy, ly < y ? (s < 0.35 ? WHITE : C[3]) : C[2], 1 - ease.inQuad(s));
    });
    p.light(x, y, C[2], 0.2 * (1 - s));
  }
}
