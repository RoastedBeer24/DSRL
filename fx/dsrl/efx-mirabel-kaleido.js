// 마법 왕국 미라벨 '만화경': 보스 발밑에 도는 여섯 겹 대칭 무늬 (반복). 바깥 마름모 꽃잎 여섯이 천천히 돌고,
// 안쪽 육망성이 반대로 돌며, 꽃잎 끝과 둘레 점이 차례로 반짝인다. 선과 빛으로만 그려 아래 배경이 비친다. 2.4초 반복.
import { fit, WHITE, TAU } from "../../core/index.js";

export const meta = {
  name: "DSRL mirabel kaleido", desc: "A kaleidoscope rosette under the boss: six rhombus petals turning slowly, an inner hexagram turning the other way, tips and outer dots twinkling in turn. Seamless loop.",
  tags: ["dsrl", "fantasy", "mirror", "magic-circle", "loop"],
  size: [100, 100], origin: [50, 50], duration: 2.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a1450", "#6a44b0", "#b48aff", "#e6dcff", "#ffffff"], seed: 5 },
};

const seg = (p, ax, ay, bx, by, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(bx - ax, by - ay) * 1.4));
  for (let i = 0; i <= n; i++) p.blend(ax + (bx - ax) * i / n, ay + (by - ay) * i / n, typeof c === "function" ? c(i / n) : c, a);
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = t / meta.duration;
  const rot = ph * TAU / 6, rot2 = -ph * TAU / 6;
  // 바깥 고리 둘 (가는 선)
  for (const [r, al] of [[46, 0.35], [43, 0.2]]) {
    const n = Math.round(r * 7);
    for (let i = 0; i < n; i++) { const a = i / n * TAU; p.blend(Math.cos(a) * r, Math.sin(a) * r, C[2], al); }
  }
  // 둘레 점 열둘: 차례로 반짝
  for (let i = 0; i < 12; i++) {
    const a = rot + i * TAU / 12 + TAU / 24, r = 46;
    const b = Math.max(0, Math.sin((ph * 2 - i / 12) * TAU)) ** 3;
    const x = Math.cos(a) * r, y = Math.sin(a) * r;
    p.blend(x, y, b > 0.5 ? WHITE : C[3], 0.45 + 0.55 * b);
    if (b > 0.3) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + dx, y + dy, C[3], 0.6 * b);
  }
  // 마름모 꽃잎 여섯
  for (let i = 0; i < 6; i++) {
    const a = rot + i * TAU / 6, ca = Math.cos(a), sa = Math.sin(a);
    const P = (u, v) => [ca * u - sa * v, sa * u + ca * v];
    const pts = [P(14, 0), P(27, -7), P(41, 0), P(27, 7)];
    for (let j = 0; j < 4; j++) seg(p, pts[j][0], pts[j][1], pts[(j + 1) % 4][0], pts[(j + 1) % 4][1], (u) => (j === 0 ? (u < 0.5 ? C[3] : C[2]) : C[2]), j === 0 ? 0.85 : 0.6);
    // 가운데 결 (밝은 선)
    const m0 = P(16, 0), m1 = P(39, 0);
    seg(p, m0[0], m0[1], m1[0], m1[1], (u) => (u > 0.75 ? WHITE : C[3]), 0.5);
    // 꽃잎 끝 반짝임
    const tip = P(41, 0), b = Math.max(0, Math.sin((ph * 2 + i / 6) * TAU)) ** 4;
    p.blend(tip[0], tip[1], WHITE, 0.5 + 0.5 * b);
    for (let j = 1; j <= 1 + 3 * b; j++) for (const [dx, dy] of [[j, 0], [-j, 0], [0, j], [0, -j]]) p.blend(tip[0] + dx, tip[1] + dy, C[3], (1 - j / 5) * b);
  }
  // 꽃잎 사이의 작은 삼각
  for (let i = 0; i < 6; i++) {
    const a = rot + (i + 0.5) * TAU / 6, ca = Math.cos(a), sa = Math.sin(a);
    const P = (u, v) => [ca * u - sa * v, sa * u + ca * v];
    const pts = [P(22, -4), P(33, 0), P(22, 4)];
    for (let j = 0; j < 3; j++) seg(p, pts[j][0], pts[j][1], pts[(j + 1) % 3][0], pts[(j + 1) % 3][1], C[1], 0.7);
  }
  // 안쪽 육망성 (반대로 돈다)
  for (const off of [0, TAU / 6]) {
    const v = [0, 1, 2].map((k) => { const a = rot2 + off + k * TAU / 3; return [Math.cos(a) * 15, Math.sin(a) * 15]; });
    for (let j = 0; j < 3; j++) seg(p, v[j][0], v[j][1], v[(j + 1) % 3][0], v[(j + 1) % 3][1], C[2], 0.65);
  }
  const n2 = 70;
  for (let i = 0; i < n2; i++) { const a = i / n2 * TAU; p.blend(Math.cos(a) * 10, Math.sin(a) * 10, C[3], 0.35); }
}
