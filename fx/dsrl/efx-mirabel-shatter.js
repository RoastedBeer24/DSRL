// 마법 왕국 미라벨: 거울이 깨진다. 가운데에서 하얀 금이 갈래갈래 번쩍 가고, 각진 유리 조각들이 돌며 흩어진다.
// 조각은 돌 때마다 면이 빛을 받아 은빛·흰빛으로 번쩍였다가 보랏빛 그림자로 어두워진다(거울 조각의 반짝임). 0.75초.
import { fit, ease, WHITE, Rng, clamp, hex, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 진짜 반투명 선 (p.line 의 알파는 망점이 되므로)
const seg = (p, ax, ay, bx, by, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(bx - ax), Math.abs(by - ay))));
  for (let i = 0; i <= n; i++) p.blend(ax + (bx - ax) * i / n, ay + (by - ay) * i / n, c, a);
};

export const meta = {
  name: "DSRL mirabel shatter", desc: "A mirror shatters: white cracks flash, angular glass shards tumble outward, each facet flashing silver-white as it turns to the light and dimming to violet.",
  tags: ["dsrl", "fantasy", "mirror", "glass", "one-shot"],
  size: [128, 132], density: 2, origin: [64, 62], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1e0e3a", "#5a3a9a", "#a884f0", "#e6dcff", "#ffffff"], seed: 4 },
};

const SIL = hex("#c8d0ec");

function inTri(pts, lx, ly) {
  let pos = 0, neg = 0;
  for (let j = 0; j < pts.length; j++) {
    const [ax, ay] = pts[j], [bx, by] = pts[(j + 1) % pts.length];
    const c = (bx - ax) * (ly - ay) - (by - ay) * (lx - ax);
    if (c > 0) pos++; else if (c < 0) neg++;
  }
  return pos === 0 || neg === 0;
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 금: 꺾인 하얀 금 일곱 갈래, 가지 하나씩 (처음 0.14초)
  const crack = [];
  for (let i = 0; i < 7; i++) {
    const a0 = i / 7 * Math.PI * 2 + R.range(-0.25, 0.25), len = R.range(8, 13);
    const pts = [[0, 0]];
    let x = 0, y = 0, a = a0;
    for (let s = 0; s < 4; s++) { a += R.range(-0.5, 0.5); x += Math.cos(a) * len / 4; y += Math.sin(a) * len / 4; pts.push([x, y]); }
    crack.push(pts);
  }
  if (t < 0.16) {
    const f = 1 - t / 0.16, grow = ease.outExpo(clamp(t / 0.05));
    for (const pts of crack) {
      const n = Math.max(1, Math.round((pts.length - 1) * grow));
      for (let s = 0; s < n; s++) seg(p, pts[s][0], pts[s][1], pts[s + 1][0], pts[s + 1][1], s < 2 ? WHITE : C[3]);
    }
    p.disc(0, 0, 4, WHITE, f);
    p.disc(0, 0, 8, C[3], 0.35 * f);
  }
  // 유리 조각
  for (let i = 0; i < 11; i++) {
    const a = i / 11 * Math.PI * 2 + R.range(-0.3, 0.3), sp = R.range(12, 24), life = R.range(0.6, 1), t0 = R.range(0, 0.06);
    const rot0 = R.range(0, 6), vr = R.range(7, 16) * (R.next() < 0.5 ? -1 : 1), sz = R.range(2.6, 4.6), quad = R.next() < 0.45;
    const s = clamp((k - t0) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 3 + sp * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 5 * s * s;
    const th = rot0 + vr * s * D;
    const shp = (quad ? [0, 1.4, 3.1, 4.6] : [0, 2.3, 4.0]).map((q, j) => {
      const rr = sz * (j === 0 ? 1.3 : 0.75) * (1 - 0.35 * s);
      return [x + Math.cos(th + q) * rr, y + Math.sin(th + q) * rr * 0.8];
    });
    // 면의 밝기: 돌면서 빛을 받으면 번쩍
    const face = Math.cos(th * 1.3 + i);
    const shine = face > 0.75 ? WHITE : face > 0.2 ? SIL : face > -0.4 ? C[2] : C[1];
    const al = 1 - ease.inQuad(s);
    p.each(x - 6, y - 6, x + 6, y + 6, (lx, ly, sx, sy) => {
      if (!inTri(shp, lx, ly)) return;
      p.blendPx(sx, sy, shine, al * (face > 0.2 ? 1 : 0.85));
    });
    // 날카로운 모서리 한 줄
    seg(p, shp[0][0], shp[0][1], shp[1][0], shp[1][1], face > -0.2 ? WHITE : C[3], al);
  }
  // 남는 반짝이: 조각이 지나간 자리에서 몇 번 깜빡
  for (let i = 0; i < 6; i++) {
    const t0 = 0.3 + 0.08 * i, s = (k - t0) / 0.22;
    if (s < 0 || s > 1) continue;
    const a = rand(i, o.seed) * 6.28, dd = 8 + 12 * rand(i + 20, o.seed), x = Math.round(Math.cos(a) * dd), y = Math.round(Math.sin(a) * dd), b = Math.sin(s * Math.PI);
    p.blend(x, y, WHITE, b);
    p.blend(x + 1, y, C[3], 0.5 * b); p.blend(x - 1, y, C[3], 0.5 * b); p.blend(x, y + 1, C[3], 0.5 * b); p.blend(x, y - 1, C[3], 0.5 * b);
  }
}
