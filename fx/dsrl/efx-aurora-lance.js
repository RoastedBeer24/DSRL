// 오로라 빙하 성채 시그리 '빙창': 창을 내지르는 순간. 앞으로 길게 찢어지는 얼음 창날 섬광,
// 창끝 둘레의 서리 고리, 앞쪽 부채꼴로 튀는 얼음 조각. 오른쪽을 본다(게임이 광선 방향으로 돌린다). 0.45초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, cx, cy, r, w, c, a, sy = 1) => p.each(cx - r - w - 1, cy - r - w - 1, cx + r + w + 1, cy + r + w + 1, (x, y, sx, sy2) => {
  const d = Math.abs(Math.hypot(x - cx, (y - cy) / sy) - r);
  if (d < w) p.blendPx(sx, sy2, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL aurora lance", desc: "An ice lance thrust: a long crystal spear-flash tearing forward, a frost ring at the origin, ice shards sprayed in a forward cone. Faces right.",
  tags: ["dsrl", "aurora", "ice", "one-shot"],
  size: [160, 96], density: 2, origin: [32, 48], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c2a4a", "#2f7fcc", "#7fd0f0", "#d8f4ff", "#ffffff"], seed: 9 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  // 창날: 마름모가 앞으로 길게 늘어났다가 가늘어진다 (모서리가 딱딱한 얼음 결)
  const f = 1 - clamp(k / 0.55);
  if (f > 0) {
    const L = 10 + 46 * ease.outExpo(clamp(k / 0.2)), H = 2 + 4 * f;
    p.each(-4, -H - 1, L + 1, H + 1, (x, y, sx, sy) => {
      const e = (x < 0 ? -x / 4 : x / L) + Math.abs(y) / H;
      if (e > 1) return;
      const c = e < 0.3 ? WHITE : e < 0.62 ? C[3] : C[2];
      p.blendPx(sx, sy, c, (e < 0.62 ? 1 : 0.75) * Math.min(1, f * 1.6));
    });
    // 창날 가운데 결: 밝은 등줄기
    for (let x = 0; x <= L * 0.8; x++) p.blend(x, 0, WHITE, Math.min(1, f * 2) * (1 - x / (L * 0.8 + 1) * 0.5));
    p.glowLine(0, 0, L * 0.7, 0, 6, C[2], 0.5 * f);
  }
  // 서리 고리 (출발점), 살짝 납작하게
  if (k < 0.6) {
    const u = k / 0.6;
    sring(p, 0, 0, 3 + 11 * ease.outExpo(u), 1.1, u < 0.3 ? WHITE : C[3], 1 - u, 1.25);
  }
  // 얼음 조각: 앞쪽 부채꼴로 튀며 돌고 감속한다 (작은 마름모)
  for (let i = 0; i < 10; i++) {
    const a = R.range(-0.75, 0.75), sp = R.range(14, 34), life = R.range(0.55, 1), rot = R.range(0, 3), vr = R.range(-12, 12);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 4 + sp * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d;
    const th = rot + vr * s * D, len = 2.2 * (1 - s * 0.5);
    const cx = Math.cos(th), cy = Math.sin(th);
    for (let j = -len; j <= len; j += 0.5) p.blend(x + cx * j, y + cy * j, Math.abs(j) < 0.8 ? (s < 0.4 ? WHITE : C[3]) : C[2], 1 - s);
    p.light(x, y, C[2], 0.25 * (1 - s));
  }
}
