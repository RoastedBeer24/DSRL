// 스칼렛: 유령 앵무새 (반복 0.48초, 옆모습, 오른쪽으로 난다). 게임이 날아가는 길을 따라 그린다(왼쪽으로 갈 때는 뒤집어).
// 비쳐 보이는 청록 몸, 갈고리 부리(상아색), 하얗게 빛나는 눈, 머리 깃, 퍼덕이는 날개(깃 결이 보이는 부채꼴), 길게 늘어진 꼬리깃.
// 날개 끝과 꼬리에서 유령불이 흩어져 뒤로 흐른다. 색: ghost(어두운 → 밝은), beak
import { fit, WHITE, cycle, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL scarlet ghost parrot", desc: "A translucent teal ghost parrot flying right: hooked ivory beak, glowing white eye, crest, flapping feathered wings, long tail feathers, ghost wisps streaming behind.",
  tags: ["dsrl", "pirate", "ghost", "critter", "loop"],
  size: [104, 88], density: 2, origin: [52, 44], duration: 0.48, loop: true, fps: 25, bg: "dark",
  options: {
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
    beak: ["#8a6a30", "#f0dca0"], seed: 2,
  },
};

const inEll = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export function draw(p, t, o) {
  p = hd(p);
  const G = fit(o.ghost, 5), Bk = fit(o.beak, 2), ph = (t / meta.duration) * TAU;
  const bob = Math.round(Math.sin(ph) * 1.2);
  // ── 꼬리깃 (뒤로 길게, 셋)
  for (let i = 0; i < 3; i++) {
    const x1 = -23 + i * 2 + Math.sin(ph + i) * 0.8, y1 = 4 + i * 2 + bob * 0.5;
    lineB(p, -7, 2 + bob, x1, y1, (u) => (u < 0.4 ? G[3] : G[2]), (u) => 0.95 - u * 0.5);
    lineB(p, -7, 3 + bob, x1 + 1, y1 + 1, G[1], (u) => 0.6 - u * 0.4);
  }
  // ── 날개 (뒤쪽, 어깨에서 퍼덕인다): 깃 끝이 이루는 부채꼴을 반투명으로 채우고 깃 결을 긋는다
  const wa = Math.PI + 1.1 * Math.sin(ph) - 0.2;
  const sx0 = 2, sy0 = -1 + bob, L = 16;
  const tips = [];
  for (let i = 0; i < 6; i++) {
    const a = wa + (i - 2.5) * 0.15 * (1 + 0.35 * Math.cos(ph));
    const l = L - Math.abs(i - 1.5) * 1.8;
    tips.push([sx0 + Math.cos(a) * l, sy0 + Math.sin(a) * l]);
  }
  p.each(-20, -20, 20, 20, (x, y, sx, sy) => {
    // 어깨-깃끝 삼각형들 안이면 칠한다
    for (let i = 0; i < tips.length - 1; i++) {
      const [ax, ay] = tips[i], [bx, by] = tips[i + 1];
      const d1 = (ax - sx0) * (y - sy0) - (ay - sy0) * (x - sx0), d2 = (bx - ax) * (y - ay) - (by - ay) * (x - ax), d3 = (sx0 - bx) * (y - by) - (sy0 - by) * (x - bx);
      if ((d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0)) { p.blendPx(sx, sy, G[2], 0.45); return; }
    }
  });
  tips.forEach(([x, y], i) => lineB(p, sx0, sy0, x, y, (u) => (i === 0 && u > 0.6 ? WHITE : i === 0 ? G[4] : G[3]), (u) => (i === 0 ? 0.95 : 0.75 - u * 0.2)));
  // ── 몸통 + 머리 (반투명 청록, 위쪽이 밝다)
  p.each(-10, -9, 14, 8, (x, y, sx, sy) => {
    const yb = y - bob;
    const body = inEll(x, yb, -0.5, 1.5, 8.5, 4.6), head = inEll(x, yb, 8, -3, 4.3, 3.9);
    if (body > 1 && head > 1) return;
    const rim = (body > 0.6 && head > 0.52);
    const top = yb < (x > 4 ? -4 : -0.8);
    p.blendPx(sx, sy, rim ? (top ? G[4] : G[3]) : top ? G[3] : G[2], rim ? 0.95 : 0.7);
  });
  // 배 쪽 깃 결
  for (let i = 0; i < 3; i++) lineB(p, -4 + i * 3, 3 + bob, -1 + i * 3, 5 + bob, G[1], 0.6);
  // 머리 깃
  for (let i = 0; i < 3; i++) lineB(p, 7 - i * 1.4, -6 + bob, 4 - i * 2.4, -11 + i * 0.9 + bob + Math.sin(ph * 2 + i) * 0.5, (u) => (u > 0.7 ? WHITE : G[3]), 0.9);
  // 부리 (갈고리)
  const b = bob;
  for (const [x, y, c] of [[12, -4, 1], [13, -4, 1], [13, -3, 1], [14, -3, 1], [14, -2, 1], [14, -1, 0], [12, -2, 0], [13, -1, 0]]) p.px(x, y + b, Bk[c]);
  // 눈: 하얗게 빛난다
  p.px(10, -4 + b, WHITE); p.px(10, -5 + b, G[4]);
  p.light(10, -4 + b, G[3], 0.6);
  // ── 유령불: 날개 끝과 꼬리에서 흩어져 뒤로
  cycle(t, meta.duration, 12, o.seed, 0.42, (age, life, R, i) => {
    const k = age / life, fromTail = i % 2 === 0;
    const [tx, ty] = tips[0];
    const x0 = fromTail ? -21 + R.range(0, 3) : tx, y0 = fromTail ? 5 + R.range(0, 3) : ty;
    const x = x0 - k * R.range(6, 14), y = y0 + Math.sin(age * 15 + i) * 1 - k * 2;
    p.blend(x, y, k < 0.3 ? G[3] : G[2], (1 - k) * 0.85);
    if (k < 0.4) p.blend(x + 1, y, G[2], (1 - k) * 0.5);
  });
}
